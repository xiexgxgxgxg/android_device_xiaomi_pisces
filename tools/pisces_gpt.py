#!/usr/bin/env python3
"""Prepare a 4 GiB APP layout offline from a pisces 28-entry sgdisk backup."""
import argparse
import struct
from pathlib import Path
from zlib import crc32

OLD = [('APP',524288,1835007), ('AP1',1835008,3145727),
       ('CAC',3145728,3932159), ('UDA',3932160,11272191),
       ('STO',11272192,30646271)]
NEW = [('APP',524288,8912895), ('AP1',8912896,8929279),
       ('CAC',8929280,9715711), ('UDA',9715712,30646271)]
NAMES = 'NVC RMB EBT RBL DFI EKS MSC BKA USP MDM MLO MRO BKB MDA LOG MRW BKC BKD LNX LN1 SOS BKE PST'.split()

def check(ok, why):
    if not ok:
        raise ValueError(why)

def validate(data, layout):
    check(len(data) == 5120 and data[510:512] == b'\x55\xaa', 'unexpected backup format')
    for pos, lba, alt, entries in [(512,1,30777343,2),(1024,30777343,1,30777311)]:
        h = bytearray(data[pos:pos+92])
        check(struct.unpack_from('<8sII', h) == (b'EFI PART',65536,92), 'bad header')
        saved = struct.unpack_from('<I',h,16)[0]
        struct.pack_into('<I',h,16,0)
        check(crc32(h) == saved, 'bad header CRC')
        check(struct.unpack_from('<QQQQ',h,24) == (lba,alt,4096,30646271), 'unexpected device')
        check(struct.unpack_from('<QIII',h,72) == (entries,28,128,crc32(data[1536:])), 'bad table')
    check(data[568:584] == data[1080:1096], 'different disk IDs')
    last = 4095
    for i in range(28):
        entry = data[1536+i*128:1664+i*128]
        if i >= 23+len(layout):
            check(not any(entry), 'extra partition')
            continue
        name = entry[56:].decode('utf-16-le').rstrip('\0')
        start,end = struct.unpack_from('<QQ',entry,32)
        check(start == last+1 and start <= end and any(entry[:16]), 'gap or overlap')
        check(name == NAMES[i] if i < 23 else (name,start,end) == layout[i-23], 'unexpected p%d'%(i+1))
        last = end

def convert(src):
    validate(src,OLD)
    data = bytearray(src)
    for i,(_,start,end) in enumerate(NEW,23):
        struct.pack_into('<QQ',data,1536+128*i+32,start,end)
    data[-128:] = bytes(128)
    for pos in (512,1024):
        struct.pack_into('<I',data,pos+88,crc32(data[1536:]))
        struct.pack_into('<I',data,pos+16,0)
        struct.pack_into('<I',data,pos+16,crc32(data[pos:pos+92]))
    validate(data,NEW)
    check(data[1536:1536+23*128] == src[1536:1536+23*128], 'protected partition changed')
    return data

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('backup',type=Path)
    parser.add_argument('output',type=Path)
    args = parser.parse_args()
    out = convert(args.backup.read_bytes())
    with args.output.open('xb') as f:
        f.write(out)
