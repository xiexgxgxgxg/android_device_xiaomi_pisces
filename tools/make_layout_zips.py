#!/usr/bin/env python3
"""Create paired, handset-specific TWRP installers. Never publish generated ZIPs."""
from base64 import b64encode
from hashlib import sha256
from pathlib import Path
import argparse, re, zipfile
from pisces_gpt import OLD, NEW, check, convert, source_layout

def blocks(gpt):
    return gpt[512:1024]+gpt[1536:],gpt[1536:]+gpt[1024:1536]

def package(path,serial,old,new,layout):
    head,tail=blocks(new)
    oh,ot=blocks(old)
    script=Path(__file__).with_name('pisces-layout.sh.in').read_text()
    checks=[f'check_part {i} {a} {b-a+1} {n}' for i,(n,a,b) in enumerate(layout,24)]
    formats=['format_partition 24 system','format_partition 26 cache','format_partition 27 userdata']
    if len(layout)==4:
        checks.append('[ ! -e /sys/class/block/mmcblk0p28 ] || fail "stale STO"')
    if layout!=NEW:
        formats.append('format_partition 25 system1')
    if layout==OLD:
        formats.append('format_partition 28 storage')
    for k,v in dict(SERIAL=serial,TITLE=path.stem,NEWT=sha256(tail).hexdigest(),
                    NEWH=sha256(head).hexdigest(),OLDH=sha256(oh).hexdigest(),OLDT=sha256(ot).hexdigest(),
                    HEAD=b64encode(head).decode(),TAIL=b64encode(tail).decode(),
                    CHECK='\n'.join(checks),FORMAT='\n'.join(formats)).items():
        script=script.replace('@'+k+'@',v)
    check(not re.search('@[A-Z]+@',script),'template error')
    with zipfile.ZipFile(path,'x',zipfile.ZIP_DEFLATED) as z:
        name='META-INF/com/google/android/'
        entry=zipfile.ZipInfo(name+'update-binary')
        entry.external_attr=0o100755<<16
        z.writestr(entry,script)
        z.writestr(name+'updater-script','# Handled by the recovery shell installer.\n')

if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('backup',type=Path)
    ap.add_argument('serial')
    ap.add_argument('output',type=Path)
    a=ap.parse_args()
    check(re.fullmatch('[a-zA-Z0-9]+',a.serial),'invalid serial')
    src=a.backup.read_bytes()
    layout=source_layout(src)
    dst=convert(src)
    restore='stock-28' if layout==OLD else 'merged-27'
    package(a.output/f'pisces-{a.serial}-expand-4GiB-WIPE.zip',a.serial,src,dst,NEW)
    package(a.output/f'pisces-{a.serial}-restore-{restore}-WIPE.zip',a.serial,dst,src,layout)
