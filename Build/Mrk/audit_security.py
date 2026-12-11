"""Validate the distributable configuration and path boundaries without starting the website."""
from pathlib import Path, PurePosixPath
from zipfile import ZipFile
import argparse
import hashlib
import json
import xml.etree.ElementTree as ET

parser = argparse.ArgumentParser()
parser.add_argument("artifacts", type=Path)
args = parser.parse_args()
records = {}
for row in (args.artifacts/"SHA256SUMS.txt").read_text().splitlines():
    digest, name = row.split()
    path = args.artifacts/name
    with path.open("rb") as source:
        assert hashlib.file_digest(source,"sha256").hexdigest().lower() == digest.lower(), name
    with ZipFile(path) as archive:
        assert archive.testzip() is None, name
        entries = {n.replace("\\","/").casefold(): n for n in archive.namelist()}
        for entry in entries:
            parts = PurePosixPath(entry)
            assert not parts.is_absolute() and ".." not in parts.parts and ":" not in entry, entry
            if name.endswith("_Install.zip") and entry=="app_data/database.mdf":
                # The clean SQL Express starter shipped by the pinned DNN v10.4.1 release.
                assert hashlib.sha256(archive.read(entries[entry])).hexdigest()=="768d16d884c6425a4053e2629a8cb9ddbfffcc98206c0ea4dbeb6a97b26d0e4a"
            else:
                assert not entry.endswith((".pfx",".p12",".pem",".mdf",".ldf",".bak",".user",".log")), entry
            assert not entry.endswith(("/verify-date.aspx","/applicationhost.config")), entry
        if name.endswith("_Install.zip"):
            doc = ET.fromstring(archive.read(entries["web.config"]))
            web = doc.find("system.web")
            assert web.find("compilation").get("debug","false").lower() == "false"
            assert web.find("customErrors").get("mode").lower() in {"remoteonly","on"}
            key = web.find("machineKey")
            assert all(key.get(n)=="AutoGenerate,IsolateApps" for n in ("decryptionKey","validationKey"))
            assert (key.get("decryption"),key.get("validation"))==("AES","HMACSHA256")
            instruction = ET.fromstring(archive.read(entries["install/dotnetnuke.install.config.resources"]))
            assert all(not (n.text or "").strip() for n in instruction.iter("password"))
            assert "install/dotnetnuke.install.config" not in entries
        elif name.endswith("_Upgrade.zip") or name.endswith("_ManualHotfix.zip"):
            assert "web.config" not in entries and "install/dotnetnuke.install.config" not in entries
        records[name] = {"sha256":digest.lower(),"files":len(entries)}
assert len(records)==5
print(json.dumps(records,indent=2))

