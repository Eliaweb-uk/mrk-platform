"""Check shipping archives and emulate DNN's template import for every selectable culture."""
import argparse
from collections import Counter
from io import BytesIO
import json
from pathlib import Path
import re
from xml.etree import ElementTree as ET
from zipfile import ZipFile

p=argparse.ArgumentParser()
p.add_argument('archive',type=Path);p.add_argument('--preflight', action='store_true')
a=p.parse_args()
brands=json.loads((Path(__file__).with_name('brand-locales.json')).read_text(encoding='utf8'))
expected_rtl={'fa-IR','he-IL','ar-SA','ur-PK','ps-AF'}
def values(b):
    d=ET.fromstring(b)
    return {n.get('name'):n.findtext('value','') for n in d.findall('data')}
with ZipFile(a.archive) as z:
    assert z.testzip() is None
    entries={n.casefold():n for n in z.namelist()}
    def read(n):return z.read(entries[n.casefold()])
    assert all('bin/'+n in entries for n in ['system.web.http.dll','system.web.http.webhost.dll','system.net.http.formatting.dll'])
    assert len(read('favicon.ico'))<20000
    assert 'eliaweb-logo.png' in read('Portals/_default/Default Website.template').decode('utf-8-sig')
    source=read('Portals/_default/Default Website.template').decode('utf-8-sig')
    neutral=values(read('Portals/_default/Default Website.template.en-US.resx'))
    token=re.compile(r'\[([\w.]+\.Text)\]')
    for code,tag in brands.items():
        res=values(read('Portals/_default/Default Website.template.'+code+'.resx'))
        assert all(not base or res.get(k) for k,base in neutral.items()),code
        assert res['Setting.DefaultLanguage.Text']==code
        assert res['Tab.Home.BannerPane.Module.HomeBanner.Content.H5.Text']==tag
        assert res['MRK.Home.Direction.Text']==('rtl' if code in expected_rtl else 'ltr')
        xml=token.sub(lambda m:res[m[1]],source)
        portal=ET.fromstring(xml)
        blocks=[n.text for n in portal.iter('content') if n.text and 'aperture' in n.text and '&lt;htmltext' in n.text]
        assert len(blocks)==3,code
        assert all('text-align:start' in s and code in s for s in blocks),code
        for wizard in ['Installwizard','UpgradeWizard']:
            suffix='' if code=='en-US' else '.'+code
            v=values(read('Install/App_LocalResources/'+wizard+'.aspx'+suffix+'.resx'))
            assert v['BrandTagline.Text']==tag,(code,wizard)
        if code!='en-US':
            pack=ZipFile(BytesIO(read('Install/Language/Platform.Core.'+code+'.resources')))
            assert pack.testzip() is None
            manifest=ET.fromstring(pack.read(next(n for n in pack.namelist() if n.lower().endswith('.dnn'))))
            names={n.replace(chr(92),'/').casefold() for n in pack.namelist()}
            assert manifest.findtext('.//languageFiles/code')==code
            assert len(names)>=161,(code,len(names))
            for f in manifest.findall('.//languageFile'):
                name=(f.findtext('path','')+'/'+f.findtext('name','')).replace(chr(92),'/').strip('/').casefold()
                assert name in names,(code,name)
        print(code,'PASS',len(res),'template keys;',len(blocks),'HTML modules')

