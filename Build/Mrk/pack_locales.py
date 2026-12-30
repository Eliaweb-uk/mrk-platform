"""Assemble the reviewed build-time resources into native DNN language packs."""
import argparse
from copy import deepcopy
from io import BytesIO
import json
from pathlib import Path
import re
import shutil
import xml.etree.ElementTree as ET
from zipfile import ZipFile, ZIP_DEFLATED

parser=argparse.ArgumentParser()
for name in ('root','stage','locales','demo','exports'):
    parser.add_argument('--'+name,required=True,type=Path)
parser.add_argument('--deploy',action='store_true')
args=parser.parse_args()
here=Path(__file__).resolve().parent
release=json.loads((here/'upstream.json').read_text(encoding='utf8'))
brands=json.loads((here/'brand-locales.json').read_text(encoding='utf8'))
resx_names={'resmimetype':'text/microsoft-resx','version':'2.0',
            'reader':'System.Resources.ResXResourceReader, System.Windows.Forms, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089',
            'writer':'System.Resources.ResXResourceWriter, System.Windows.Forms, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089'}
directions={'ar-SA','fa-IR','he-IL','ur-PK','ps-AF'}
resources='Portals/_default'
countries=json.loads((here/'country-names.json').read_text(encoding='utf8'))
def set_value(doc,key,value):
    n=doc.find("data[@name='"+key+"']")
    if n is None:
        n=ET.SubElement(doc,'data',{'name':key,'{http://www.w3.org/XML/1998/namespace}space':'preserve'})
        ET.SubElement(n,'value')
    n.find('value').text=value
def latin_uzbek(text):
    chars={'а':'a','б':'b','в':'v','г':'g','д':'d','е':'e','ё':'yo','ж':'j','з':'z','и':'i','й':'y',
           'к':'k','л':'l','м':'m','н':'n','о':'o','п':'p','р':'r','с':'s','т':'t','у':'u','ф':'f','х':'x',
           'ц':'ts','ч':'ch','ш':'sh','щ':'shch','ъ':'ʼ','ы':'i','ь':'','э':'e','ю':'yu','я':'ya','ў':'oʻ','қ':'q','ғ':'gʻ','ҳ':'h'}
    def word(m):
        value=m[0];converted=[]
        for i,ch in enumerate(value):
            lower=ch.lower();out=chars.get(lower,ch)
            if lower=='е' and (i==0 or value[i-1].lower() in 'аеёиоуыэюяъь'):out='ye'
            if ch.isupper():out=out.upper() if value.isupper() else out.capitalize()
            converted.append(out)
        return ''.join(converted)
    return re.sub(r'[А-Яа-яЁёҚқҒғҲҳЎў]+',word,text)
def regional_english(text):
    spelling={'color':'colour','colors':'colours','colored':'coloured','favorite':'favourite','favorites':'favourites',
              'center':'centre','centers':'centres','customize':'customise','customized':'customised',
              'organize':'organise','organized':'organised','organization':'organisation','behavior':'behaviour',
              'localization':'localisation','localized':'localised','personalize':'personalise','personalized':'personalised'}
    def convert(m):
        s=m[0]
        if s.lower() not in spelling:return s
        out=spelling[s.lower()]
        return out.upper() if s.isupper() else out.capitalize() if s[0].isupper() else out
    return ''.join(s if i%2 else re.sub(r'\b[A-Za-z]+\b',convert,s) for i,s in enumerate(
        re.split(r'(<(?:code|pre|style|script)\b[^>]*>[\s\S]*?</(?:code|pre|style|script)>|<[^>]*>|\{[^{}]*\}|\[[^\]]*\]|https?://[^\s<>]+)',text,flags=re.I)))
def serialize(doc):
    if code in {'en-GB','en-AU'}:
        for val in doc.findall('data/value'):
            if val.text:val.text=regional_english(val.text)
    if code=='uz-Latn-UZ':
        for val in doc.findall('data/value'):
            if val.text:val.text=latin_uzbek(val.text)
    headers={n.get('name') for n in doc.findall('resheader')}
    for name,value in resx_names.items():
        if name not in headers:
            n=ET.Element('resheader',{'name':name});ET.SubElement(n,'value').text=value;doc.insert(0,n)
    return ET.tostring(doc,encoding='utf-8',xml_declaration=True)
def manifest(code):
    d=ET.Element('dotnetnuke',{'type':'Package','version':'5.0'})
    p=ET.SubElement(ET.SubElement(d,'packages'),'package',{'name':'Platform.Core.'+code,'type':'CoreLanguagePack','version':release['platformVersion']})
    ET.SubElement(p,'friendlyName').text='MRK Platform (DNN) · '+code
    ET.SubElement(p,'description').text='Eliaweb interface and starter content for DNN Platform '+release['platformVersion']+'.'
    o=ET.SubElement(p,'owner')
    ET.SubElement(o,'name').text='Eliaweb'
    ET.SubElement(o,'url').text='https://eliaweb.co.uk'
    c=ET.SubElement(ET.SubElement(p,'components'),'component',{'type':'CoreLanguage'})
    files=ET.SubElement(c,'languageFiles')
    ET.SubElement(files,'code').text=code
    ET.SubElement(files,'displayName').text=code
    ET.SubElement(files,'fallback').text='en-US'
    return d
args.exports.mkdir(parents=True,exist_ok=True)
install_resources=args.stage/'Install/App_LocalResources'
catalog=json.loads((here/'resource-catalog.json').read_text(encoding='utf8'))
counts={}
for code,tagline in brands.items():
    source=args.locales/code
    demo=args.demo/code/resources
    packfiles={}
    for p in sorted(source.rglob('*.resx')):
        relative=p.relative_to(source).as_posix()
        doc=ET.parse(p).getroot()
        if relative.startswith('Install/App_LocalResources/'):
            set_value(doc,'BrandTagline.Text',tagline)
        if relative.startswith('App_GlobalResources/List_Country.'):
            for n in doc.findall('data'):
                territory=n.get('name','').split('.')[0]
                if not n.findtext('value') and territory in countries[code]:
                    n.find('value').text=countries[code][territory]
        if doc.find("data[@name='DefaultStopwordGroup.Text']") is not None:
            stopwords=json.loads((here/'stopwords.json').read_text(encoding='utf8'))
            set_value(doc,'DefaultStopwordGroup.Text',stopwords[code.split('-')[0]])
        if code=='fa-IR':
            corrections={ 'Prompt_FlagIsRequired.Text':"گزینهٔ '[0]' الزامی است.",
                'PrivateConfirmationMessage.Text':'<strong>اطلاعات ثبت‌نام شما برای مدیر سایت ارسال شد. پس از تأیید، از طریق ایمیل مطلع می‌شوید. در این فاصله می‌توانید به مرور سایت ادامه دهید.</strong>',
                'ERROR_ConfigurationFormat.Text':'ساختار XML فایل پیکربندی معتبر نیست. قالب فایل را اصلاح کنید و دوباره تلاش کنید.' }
            for key,value in corrections.items():
                if doc.find("data[@name='"+key+"']") is not None: set_value(doc,key,value)
        data=serialize(doc)
        packfiles[relative]=data
        if args.deploy or relative.startswith('Install/App_LocalResources/'):
            dest=args.stage/relative
            dest.parent.mkdir(parents=True,exist_ok=True)
            dest.write_bytes(data)
    if code=='en-US':
        for p in install_resources.glob('*.aspx.resx'):
            doc=ET.parse(p).getroot()
            set_value(doc,'BrandTagline.Text',tagline);p.write_bytes(serialize(doc))
    else:
        expected={name[:-5]+'.'+code+'.resx' for name in catalog}
        if set(packfiles)!=expected:
            raise ValueError(f'{code}: UI resource mismatch: {set(packfiles)^expected}')
    for p in sorted(demo.glob('*.resx')):
        doc=ET.parse(p).getroot()
        if p.name.startswith('Default Website.'):
            intro=json.loads((here/'welcome.json').read_text(encoding='utf8'))[code]
            set_value(doc,'Tab.Home.BannerPane.Module.HomeBanner.Content.H2.Text',intro[0])
            set_value(doc,'Tab.Home.BannerPane.Module.HomeBanner.Content.Lead.Text',intro[1])
            set_value(doc,'Tab.Home.BannerPane.Module.HomeBanner.Content.H5.Text',tagline)
            set_value(doc,'MRK.Home.Language.Text',code)
            set_value(doc,'MRK.Home.Direction.Text','rtl' if code in directions else 'ltr')
        set_value(doc,'Setting.DefaultLanguage.Text',code)
        data=serialize(doc)
        relative=resources+'/'+p.name
        (args.stage/relative).write_bytes(data)
        packfiles[relative]=data
    if len(list(demo.glob('*.resx')))!=2:
        raise ValueError('Missing starter content '+code)
    counts[code]=len(packfiles)
    if code=='en-US' or args.deploy:continue
    pkg=args.stage/'Install/Language'/('Platform.Core.'+code+'.resources')
    doc=manifest(code)
    extras={}
    if pkg.is_file():
        with ZipFile(pkg) as existing:
            entry=next(n for n in existing.namelist() if n.lower().endswith('.dnn'))
            doc=ET.fromstring(existing.read(entry))
            # Preserve any licensed resources and notices which ship in the original language pack.
            original={n.casefold():n for n in packfiles}
            for n in existing.namelist():
                if n!=entry and n.casefold() not in original:
                    extras[n]=existing.read(n)
    p=doc.find('.//package')
    p.set('version',release['platformVersion'])
    p.find('description').text='MRK Platform (DNN) language resources, including administration, setup and starter content.'
    files=doc.find('.//languageFiles')
    registered={((x.findtext('path','').replace(chr(92),'/').strip('/')+'/'+x.findtext('name','')).strip('/')).casefold() for x in files.findall('languageFile')}
    for name in packfiles:
        if name.casefold() not in registered:
            item=ET.SubElement(files,'languageFile')
            ET.SubElement(item,'path').text=str(Path(name).parent).replace('/',chr(92))
            ET.SubElement(item,'name').text=Path(name).name
    with ZipFile(pkg,'w',ZIP_DEFLATED,compresslevel=6) as z:
        z.writestr('Platform.Core.'+code+'.dnn',ET.tostring(doc,encoding='utf-8',xml_declaration=True))
        for n,b in {**extras,**packfiles}.items():z.writestr(n,b)
    shutil.copyfile(pkg,args.exports/('MRK_Language_'+code+'_'+release['fileVersion']+'.zip'))
print('Localised resource files by culture:',counts)

