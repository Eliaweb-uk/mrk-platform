"""Build a native DNN Library maintenance package for the current platform line."""
from pathlib import Path
from io import BytesIO
from xml.etree import ElementTree as ET
from zipfile import ZipFile, ZIP_DEFLATED

import json
import sys

artifacts=Path(sys.argv[1])
here=Path(__file__).resolve().parent
release=json.loads((here/"upstream.json").read_text(encoding="utf8"))
version=release["fileVersion"]
prefix="MRK_Platform_DNN_"+version+"_Eliaweb_"
output=artifacts/(prefix+"PanelUpdate.zip")
codes=json.loads((here/"brand-locales.json").read_text(encoding="utf8"))
catalog=json.loads((here/"resource-catalog.json").read_text(encoding="utf8"))
select={n[:-5]+"."+c+".resx" for n in catalog for c in codes if c!="en-US"}
select.update({"App_Data/MRK-release.json","Install/MrkWizard.css","Install/fonts/Inter-Variable.woff2","Install/fonts/Inter-OFL.txt","Install/fonts/Vazirmatn-Arabic.woff2","Install/fonts/Vazirmatn-OFL.txt","Install/fonts/web.config","Install/UpgradeWizard.aspx","images/eliaweb-site.ico","Portals/_default/Default Website.template","Install/App_LocalResources/UpgradeWizard.aspx.resx","Portals/_default/Skins/Aperture/partials/_includes.ascx"})
for code in codes:
    for template in ("Default Website","Blank Website"):
        select.add("Portals/_default/"+template+".template."+code+".resx")
select.add("Portals/_default/Skins/Aperture/css/skin.min.css")
# R5: base English text for the breached-password message (PasswordBreached.Text).
select.add("App_GlobalResources/SharedResources.resx")
select.add("DesktopModules/Admin/Dnn.PersonaBar/index.html")
# Base English texts of the Prompt help.
select.add("App_GlobalResources/Prompt.resx")
select.add("admin/Modules/Modulesettings.ascx")
select={n.casefold() for n in select}
doc=ET.Element("dotnetnuke",{"type":"Package","version":"5.0"})
# The package version must be the four-part file version. DNN stores only three parts (10.4.1), and an installer that
# does not set RepairInstall runs the components only if the package version is higher than the stored one.
p=ET.SubElement(ET.SubElement(doc,"packages"),"package",{"name":"Eliaweb.MRK.Platform","version":version,"type":"Library","isSystem":"true"})
ET.SubElement(p,"friendlyName").text="MRK Platform (DNN) · Eliaweb R"+str(release["editionRevision"])
ET.SubElement(p,"description").text="Maintenance update for an existing MRK Platform (DNN) "+release["platformVersion"]+" site."
owner=ET.SubElement(p,"owner")
ET.SubElement(owner,"name").text="Eliaweb"
ET.SubElement(owner,"url").text="https://eliaweb.co.uk"
ET.SubElement(p,"license",{"src":"License.txt"})
ET.SubElement(p,"releaseNotes").text="Built on DNN and developed by Eliaweb. DNN "+release["platformVersion"]+", maintenance revision "+str(release["editionRevision"])+"."
deps=ET.SubElement(p,"dependencies")
ET.SubElement(deps,"dependency",{"type":"CoreVersion"}).text=release["platformVersion"]
components=ET.SubElement(p,"components")
resources=ET.SubElement(ET.SubElement(components,"component",{"type":"ResourceFile"}),"resourceFiles")
ET.SubElement(ET.SubElement(resources,"resourceFile"),"name").text="MRK.Platform.Resources.zip"
# DNN registers assemblies with three-part versions, so the Assembly component skips 10.4.1.x over 10.4.1.y (without
# RepairInstall). The File component copies the platform's own DLLs on every install route; the Assembly component after
# it keeps the registration. Microsoft's Web API DLLs stay out of it, so a newer copy on the site is never replaced.
forced=ET.SubElement(ET.SubElement(components,"component",{"type":"File"}),"files")
assemblies=ET.SubElement(ET.SubElement(components,"component",{"type":"Assembly"}),"assemblies")
# DNN registers package versions for CKEditor and three-part file versions for platform libraries.
registered={"DotNetNuke":version,"DotNetNuke.Web":version,"DotNetNuke.HttpModules":version,"DotNetNuke.Website":version,"Dnn.PersonaBar.Extensions":version,"Dnn.PersonaBar.Library":version,
            "DotNetNuke.WebControls":"10.2.3","DotNetNuke.WebUtility":"4.2.1",
            "DNNConnect.CKEditorProvider":release["platformVersion"],"System.Web.Http":"5.3.61130",
            "System.Web.Http.WebHost":"5.3.61130","System.Net.Http.Formatting":"6.0.61130",
            "Mrk.Security.Membership":"1.0.0"}
tmp=output.with_suffix(".tmp")
with ZipFile(artifacts/(prefix+"Upgrade.zip")) as source, ZipFile(tmp,"w",ZIP_DEFLATED) as package:
    payload=BytesIO()
    with ZipFile(payload,"w",ZIP_DEFLATED) as files:
        for name in source.namelist():
            key=name.casefold()
            if key in select or (key.startswith("desktopmodules/admin/dnn.personabar") and (key.endswith((".css","eliaweb-mark.png","mrk-eliaweb.svg","/scripts/mrk-pbt.js")) or key.startswith("desktopmodules/admin/dnn.personabar/modules/mrk.eliaweb/"))) or (key.startswith("licenses/") and key.endswith(".txt")):
                files.writestr(name,source.read(name))
                select.discard(key)
        # The Persona Bar copy of the Prompt texts exists only inside the nested extensions package.
        nested=[n for n in source.namelist() if n.casefold().startswith("install/") and Path(n).name.startswith("Dnn.PersonaBar.Extensions_")]
        if len(nested)!=1:raise ValueError("Persona Bar extensions package: "+str(nested))
        with ZipFile(BytesIO(source.read(nested[0]))) as outer:
            inner=next(n for n in outer.namelist() if Path(n).name.casefold()=="resources.zip")
            with ZipFile(BytesIO(outer.read(inner))) as extension:
                files.writestr("DesktopModules/Admin/Dnn.PersonaBar/Modules/Dnn.Prompt/App_LocalResources/Prompt.resx",extension.read("Dnn.Prompt/App_LocalResources/Prompt.resx"))
    if select:raise ValueError("Missing resources: "+str(sorted(select)))
    package.writestr("MRK.Platform.Resources.zip",payload.getvalue())
    package.writestr("License.txt",source.read("LICENSE"))
    package.writestr("NOTICE.md",source.read("NOTICE.md"))
    for name,v in registered.items():
        filename=name+".dll"
        node=ET.SubElement(assemblies,"assembly")
        for tag,text in (("name",filename),("path","bin"),("version",v)):
            ET.SubElement(node,tag).text=text
        if not name.startswith("System."):
            node=ET.SubElement(forced,"file")
            for tag,text in (("path","bin"),("name",filename),("version",v)):
                ET.SubElement(node,tag).text=text
        package.writestr("bin/"+filename,source.read("bin/"+filename))
    # Switch the site to the Argon2id membership provider after the assemblies are in bin.
    # Existing SHA hashes keep working and are upgraded at each user's next sign-in.
    provider="/configuration/system.web/membership/providers/add[@name='AspNetSqlMembershipProvider']"
    cfg=ET.SubElement(ET.SubElement(components,"component",{"type":"Config"}),"config")
    ET.SubElement(cfg,"configFile").text="web.config"
    install=ET.SubElement(cfg,"install")
    nodes=ET.SubElement(ET.SubElement(install,"configuration"),"nodes")
    ET.SubElement(nodes,"node",{"path":provider,"action":"updateattribute","name":"type",
        "value":"Mrk.Security.Membership.Argon2SqlMembershipProvider, Mrk.Security.Membership"})
    # R5 (PECR): stop the 70-day .ASPXANONYMOUS cookie that was set before consent. Nothing in MRK reads AnonymousID.
    ET.SubElement(nodes,"node",{"path":"/configuration/system.web/anonymousIdentification","action":"updateattribute","name":"enabled","value":"false"})
    # Never switch back on uninstall: users already on Argon2id could not sign in with the stock provider.
    ET.SubElement(ET.SubElement(ET.SubElement(cfg,"uninstall"),"configuration"),"nodes")
    package.writestr("Eliaweb.MRK.Platform.dnn",ET.tostring(doc,encoding="utf-8",xml_declaration=True))
tmp.replace(output)
print(output.name,output.stat().st_size)

