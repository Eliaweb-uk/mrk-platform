"""Translate the shipped DNN UI at build time using a local MADLAD-400 CTranslate2 model."""
import argparse
from collections import Counter
import json
import os
from pathlib import Path
import re
import sqlite3
import time
import xml.etree.ElementTree as ET

ap = argparse.ArgumentParser()
for arg in ("site", "website", "output", "model"):
    ap.add_argument("--" + arg, required=True, type=Path)
ap.add_argument('--demo-only',action='store_true')
ap.add_argument('--refresh',action='store_true')
ap.add_argument('--overrides',type=Path)
args = ap.parse_args()
if os.name == "nt" and os.getenv("CUDA_PATH"):
    cuda_libs = os.add_dll_directory(os.environ["CUDA_PATH"])
import ctranslate2
from tokenizers import Tokenizer

args.output.mkdir(parents=True, exist_ok=True)
db = sqlite3.connect(args.output / 'translation-cache.sqlite')
db.execute('CREATE TABLE IF NOT EXISTS translations (code TEXT,source TEXT,translation TEXT NOT NULL,PRIMARY KEY(code,source))')
locales = [n.get('key') for n in ET.parse(args.website/'Install/App_LocalResources/Locales.xml').findall('language')]
culture_suffix = re.compile(r'\.[a-z]{2,3}(?:-[A-Za-z]{2,8})+\.resx$', re.I)
# Preserve code, HTML attributes, resource/format tokens, addresses and application namespaces.
protected = re.compile(r'(<!--[\s\S]*?-->|<(?:style|script)\b[^>]*>[\s\S]*?</(?:style|script)\s*>|</?[a-z][a-z0-9:-]*(?:\s+(?:[^>"\']|"[^"]*"|\'[^\']*\')*)?\s*/?>|\{[^{}]*\}|\[[^\]\n]*\]|https?://[^\s<>"\']+|&(?:#\d+|#x[0-9a-f]+|\w+);|\b[\w.+-]+@[\w.-]+\.\w+\b|\r?\n)', re.I)
invariant = re.compile(r'^(?:[A-Z0-9_./\\:+-]{1,18}|[\s\W\d_]+|[\w.-]+\.(?:dll|css|js|ascx|aspx|zip|png|gif|svg|jpg|xml|resx)|~/\S+)$')
special = {'DNN','Dnn','DotNetNuke','Eliaweb','MRK Platform (DNN)','MRK Platform','Built on DNN and developed by Eliaweb','GitHub','Google','Facebook','Microsoft','Twitter','LinkedIn','Slack','Discord','PayPal','Azure','JavaScript','HTML','SQL Server','OAuth','OAuth2'}
def translate_part(s):
    return bool(re.search('[a-zA-Z]',s) and not invariant.fullmatch(s) and s not in special
                and not re.fullmatch(r"(?:[a-z]+-[\w-]+|[a-z]{1,4}\.[\w.]+|[a-z]+(?:[A-Z][a-zA-Z]*)+)",s))
def parts(value):
    # Split into bounded sentences to preserve all source text even for long help articles.
    out = []
    # Keep documentation examples, markup declarations, product names and command literals verbatim.
    extra=re.compile(r'(<!DOCTYPE[^>]+>|<\?[^>]+\?>|<(?:pre|code|kbd)\b[^>]*>[\s\S]*?</(?:pre|code|kbd)\s*>|\\[nrt]|\b(?:www\.[\w.-]+(?:/[\w./-]+)?|localhost(?:/[\w./-]+)?|(?:get|set|new|list|delete|add|remove|update)-[a-z][\w-]*)\b)',re.I)
    split=[]
    for j,section in enumerate(extra.split(value)):
        if j%2:
            split.append((True,section))
        else:
            split.extend((i%2,part) for i,part in enumerate(protected.split(section)))
    for fixed,part in split:
        if fixed or not part.strip():
            out.append((False,part))
            continue
        for chunk in re.split(r'(?<=[.!?])(?=\s+[A-Z])',part):
            leading = chunk[:len(chunk)-len(chunk.lstrip())]
            trailing = chunk[len(chunk.rstrip()):]
            s = chunk.strip()
            if not s:
                out.append((False,chunk))
            else:
                out.extend(((False,leading),(translate_part(s),s),(False,trailing)))
    return out
def resource(path):
    if not path.is_file():
        return {}
    return {n.get('name'):n.findtext('value','') for n in ET.parse(path).findall('data')
            if n.get('name') and n.get('type') is None and n.get('mimetype') is None}
files = {}
for base in [args.site, args.website]:
    for folder in (['App_GlobalResources','admin','controls','DesktopModules','Providers','Install'] if base==args.site else ['Install/App_LocalResources']):
        for p in (base/folder).rglob('*.resx'):
            if not culture_suffix.search(p.name) and ('App_LocalResources' in p.parts or 'App_GlobalResources' in p.parts):
                files[p.relative_to(base).as_posix()] = p
def priority(item):
    k=item[0].lower()
    return (0 if k.startswith("install/") else 1 if k.endswith('/personabar.resx') else 2 if k.endswith('/editbar.resx') else 3 if k.startswith('app_globalresources/') else 4,k)
if args.demo_only:
    portal_dir=args.website/'Portals/_default'
    files={p.relative_to(args.website).as_posix():p for p in portal_dir.glob('*.template.en-US.resx')}
files = sorted(files.items(),key=priority)
tokenizer=Tokenizer.from_file(str(args.model/'tokenizer.json'))
engine=ctranslate2.Translator(str(args.model),device='cuda',compute_type='int8_float16')
started=time.monotonic()
def generate(code,sources,memory):
    lang={'nb':'no','he':'he','zh':'zh'}.get(code.split('-')[0],code.split('-')[0])
    needs = sorted({s for s in sources if s not in memory},key=len)
    for offset in range(0,len(needs),64):
        batch=needs[offset:offset+64]
        encoded=tokenizer.encode_batch(['<2'+lang+'> '+s for s in batch])
        if max(map(lambda x:len(x.tokens),encoded))>1800:
            raise ValueError('Unexpectedly long UI resource sentence')
        result=engine.translate_batch([x.tokens for x in encoded],beam_size=1,max_batch_size=64,
            max_input_length=0,max_decoding_length=min(1800,max(len(x.tokens) for x in encoded)*3+30),
            repetition_penalty=1.05,no_repeat_ngram_size=4)
        entries=[]
        for s,res in zip(batch,result):
            out=tokenizer.decode([tokenizer.token_to_id(t) for t in res.hypotheses[0]]).strip()
            # These delimiters have a runtime meaning. Never introduce untrusted template or HTML tags.
            if not out or re.search(r'<[/!a-zA-Z]|[\x00-\x08\x0b\x0c\x0e-\x1f]',out):
                retry=engine.translate_batch([tokenizer.encode('<2'+lang+'> '+s).tokens],beam_size=4,min_decoding_length=2,max_decoding_length=max(40,len(s)*2))[0]
                out=tokenizer.decode([tokenizer.token_to_id(t) for t in retry.hypotheses[0]]).strip()
                if not out or re.search(r'<[/!a-zA-Z]|[\x00-\x08\x0b\x0c\x0e-\x1f]',out):
                    with (args.output/'review.jsonl').open('a',encoding='utf8') as log:
                        log.write(json.dumps({'code':code,'source':s},ensure_ascii=False)+'\n')
                    out=s
            memory[s]=out
            entries.append((code,s,out))
        db.executemany('INSERT OR REPLACE INTO translations VALUES (?,?,?)',entries)
        db.commit()
def technical(key, value):
    return (not value.strip() or key.lower().endswith(('.regex','.pattern','.resourcename','.url','.divid.text','.cssclass'))
            or re.match(r'^(?:add|copy|create|delete|edit|export|get|import|list|new|purge|remove|restore|set|update)-[a-z-]+(?:\s|$)',value.strip())
            or value.lstrip().startswith(('^','<%@','javascript:','data:')) or '\\w' in value or '\\d' in value)
memories={c:dict(db.execute('SELECT source,translation FROM translations WHERE code=?',(c,))) for c in locales}
if args.overrides:
    for culture,mapping in json.loads(args.overrides.read_text(encoding='utf8')).items():
        memories[culture].update(mapping)
for index,(relative,basefile) in enumerate(files):
    data=resource(basefile)
    editorial={}
    if args.demo_only and basefile.name.startswith('Default Website.'):
        editorial=json.loads(Path(__file__).with_name('starter-copy.json').read_text(encoding='utf-8'))
        for key,(english,persian) in editorial.items():
            if key not in data: raise ValueError('Unknown starter key '+key)
            data[key]=english
    for code in locales:
        if code=='en-US' and not args.demo_only:
            continue
        name=basefile.name.replace('.en-US.resx','.'+code+'.resx') if args.demo_only else basefile.stem+'.'+code+'.resx'
        output=args.output/'resources'/code/Path(relative).with_name(name)
        if output.is_file() and not args.refresh:continue
        localized=resource(basefile.with_name(name))
        if not localized:
            localized=resource((args.site/relative).with_name(name))
        if args.demo_only and code=='fa-IR':
            localized=resource(args.website.parents[1]/'10.4.1/Localization/fa-IR/Resources'/Path(relative).with_name(name))
        segments={}
        values=localized.copy()
        for key,(english,persian) in editorial.items():
            values.pop(key,None)
            if code=='fa-IR': values[key]=persian
        for key,value in data.items():
            if values.get(key) and values[key]!=value:continue
            if key=='Setting.DefaultLanguage.Text':
                values[key]=code
                continue
            if technical(key,value) or code.startswith('en-') or key.endswith('.Url.Text') or value.startswith('/#'):
                values[key]=value
            else:
                segments[key]=parts(value)
        memory=memories[code]
        generate(code,(s for row in segments.values() for yes,s in row if yes),memory)
        for key,row in segments.items():
            values[key]=''.join(memory[s] if yes else s for yes,s in row)
        tree=ET.Element('root')
        for h in ET.parse(basefile).findall('resheader'):
            tree.append(h)
        for key,value in values.items():
            d=ET.SubElement(tree,'data',{'name':key,'{http://www.w3.org/XML/1998/namespace}space':'preserve'})
            ET.SubElement(d,'value').text=value
        output.parent.mkdir(parents=True,exist_ok=True)
        tmp=output.with_suffix('.tmp')
        ET.ElementTree(tree).write(tmp,encoding='utf-8',xml_declaration=True)
        tmp.replace(output)
    print(f'{index+1}/{len(files)} {relative} ({time.monotonic()-started:.0f}s)',flush=True)

