"""Audit visible text coverage and report suspect structural changes before packaging."""
import argparse, json, re
from pathlib import Path
from collections import Counter
from xml.etree import ElementTree as ET

def res(path):
    return {n.get('name'):n.findtext('value','') for n in ET.parse(path).findall('data') if not n.get('type') and not n.get('mimetype')}
p=argparse.ArgumentParser();p.add_argument('resources',type=Path);p.add_argument('base',type=Path);p.add_argument('report',type=Path);a=p.parse_args()
rows=[]
for folder in sorted(a.resources.iterdir()):
    for file in folder.rglob('*.resx'):
        locale=folder.name
        neutral=a.base/file.relative_to(folder).with_name(file.name.replace('.'+locale+'.resx','.resx'))
        if not neutral.is_file():continue
        original=res(neutral);target=res(file)
        for key,src in original.items():
            out=target.get(key,'')
            issue=''
            if src.strip() and not out.strip():
                issue='missing'
            elif set(re.findall(r'\{(\d+)(?:[,}:])',out))-set(re.findall(r'\{(\d+)(?:[,}:])',src)):
                issue='extra-argument'
            elif re.search(r'(.{2,14})\1{5,}',out) and not re.search(r'(.{2,14})\1{5,}',src):
                issue='repetition'
            elif re.search(r'[A-Za-z]{2,}',src) and re.fullmatch(r'[\s.,:;!?0-9-]+',out):
                issue='lost-letters'
            if issue:rows.append({'locale':locale,'resource':file.relative_to(folder).as_posix(),'key':key,'source':src,'target':out,'issue':issue})
a.report.write_text(json.dumps(rows,ensure_ascii=False,indent=2),encoding='utf8')
print(dict(Counter(r['issue'] for r in rows)))

