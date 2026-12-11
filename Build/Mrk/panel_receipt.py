from hashlib import sha256
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile
import json,sys
package=Path(sys.argv[1]);site=Path(sys.argv[2])
def verify(z,n):
    target=site/n
    if not target.is_file():return "missing"
    return "different" if sha256(target.read_bytes()).digest()!=sha256(z.read(n)).digest() else ""
errors=[]; count=0
with ZipFile(package) as z,ZipFile(BytesIO(z.read('MRK.Platform.Resources.zip'))) as resources:
    for archive,names in [(z,[n for n in z.namelist() if n.startswith('bin/')]),(resources,resources.namelist())]:
        for n in names:
            count+=1
            status=verify(archive,n)
            if status:errors.append([n,status])
print(json.dumps({'files':count,'errors':len(errors),'examples':errors[:8]}))
if errors:sys.exit(1)

