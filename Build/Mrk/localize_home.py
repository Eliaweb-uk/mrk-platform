"""Prepare the portal template before packaging. No translation work runs on a page request."""
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET

stage, root = map(Path, sys.argv[1:])
website = root / "DNN Platform/Website"
relative = Path("Portals/_default/Default Website.template")
template = stage / relative
template.parent.mkdir(parents=True, exist_ok=True)
source = (website / relative).read_text(encoding="utf-8-sig")
# Each HTML module has a different level of entity escaping inside its CDATA.
def wrap_module(match):
    prefix, markup = match.group(1, 2)
    quote = prefix.replace("lt;", "quot;")
    end = prefix.replace("lt;", "gt;")
    if "Tab.Home.BannerPane." not in markup:
        markup = markup.replace(prefix+"img ",prefix+"img loading="+quote+"lazy"+quote+" decoding="+quote+"async"+quote+" ")
    start = prefix + "div lang=" + quote + "[MRK.Home.Language.Text]" + quote
    start += " dir=" + quote + "[MRK.Home.Direction.Text]" + quote
    start += " style=" + quote + "text-align:start" + quote + end
    return "&lt;![CDATA[" + start + prefix + markup + prefix + "/div" + end
source = re.sub(r"&lt;!\[CDATA\[(&(?:amp;)?lt;)(div class=&(?:amp;)?quot;aperture[\s\S]*?)(?=\]\]&gt;&lt;/content&gt;)", wrap_module, source)
if source.count("[MRK.Home.Language.Text]") != 3:
    raise ValueError("Expected three starter HTML modules")
template.write_text(source, encoding="utf-8")


