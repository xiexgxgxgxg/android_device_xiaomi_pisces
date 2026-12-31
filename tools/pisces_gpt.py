#!/usr/bin/env python3
"""Build a 4 GiB APP layout from a known 16 GB pisces sgdisk backup."""
import argparse
import struct
from pathlib import Path
from zlib import crc32

OLD = [('APP',524288,1835007), ('AP1',1835008,3145727),
       ('CAC',3145728,3932159), ('UDA',3932160,11272191),
       ('STO',11272192,30646271)]
MERGED = OLD[:3] + [('UDA',3932160,30646271)]
NEW = [('APP',524288,8912895), ('AP1',8912896,8929279),
       ('CAC',8929280,9715711), ('UDA',9715712,30646271)]
NAMES = 'NVC RMB EBT RBL DFI EKS MSC BKA USP MDM MLO MRO BKB MDA LOG MRW BKC BKD LNX LN1 SOS BKE PST'.split()
STARTS = (4096,8192,12288,28672,45056,53248,57344,65536,86016,
          131072,139264,147456,155648,229376,245760,262144,270336,
          327680,393216,425984,458752,491520,499712,524288)
BASIC_DATA = bytes.fromhex('a2a0d0ebe5b9334487c068b6b72699c7')

def check(ok, why):
    if not ok:
        raise ValueError(why)

def validate(data, layout):
    check(len(data) == 5120 and data[510:512] == b'\x55\xaa', 'unexpected backup format')
    count = struct.unpack_from('<I',data,512+80)[0]
    check(count in (27,28) and count >= 23+len(layout), 'unexpected GPT entry count')
    # Both tables occupy seven sectors. CRC excludes padding for 27 entries.
    table_crc = crc32(data[1536:1536+count*128])
    for pos, lba, alt, entries in [(512,1,30777343,2),(1024,30777343,1,30777311)]:
        h = bytearray(data[pos:pos+92])
        check(struct.unpack_from('<8sII', h) == (b'EFI PART',65536,92), 'bad header')
        saved = struct.unpack_from('<I',h,16)[0]
        struct.pack_into('<I',h,16,0)
        check(crc32(h) == saved, 'bad header CRC')
        check(struct.unpack_from('<QQQQ',h,24) == (lba,alt,4096,30646271), 'unexpected device')
        check(struct.unpack_from('<QIII',h,72) == (entries,count,128,table_crc), 'bad table')
    check(any(data[568:584]) and data[568:584] == data[1080:1096], 'invalid disk IDs')
    ids = set()
    last = 4095
    for i in range(28):
        entry = data[1536+i*128:1664+i*128]
        if i >= 23+len(layout):
            check(not any(entry), 'extra partition')
            continue
        name = entry[56:].decode('utf-16-le').rstrip('\0')
        guid = bytes(entry[16:32])
        check(entry[:16] == BASIC_DATA and any(guid) and guid not in ids, 'invalid partition IDs')
        ids.add(guid)
        start,end = struct.unpack_from('<QQ',entry,32)
        check(start == last+1 and start <= end, 'gap or overlap')
        expected = (NAMES[i],STARTS[i],STARTS[i+1]-1) if i < 23 else layout[i-23]
        check((name,start,end) == expected and not any(entry[48:56]), 'unexpected p%d'%(i+1))
        last = end

def source_layout(src):
    check(len(src) == 5120, 'unexpected backup format')
    layout = MERGED if struct.unpack_from('<I',src,512+80)[0] == 27 else OLD
    validate(src,layout)
    return layout

def convert(src):
    source_layout(src)
    data = bytearray(src)
    for i,(_,start,end) in enumerate(NEW,23):
        struct.pack_into('<QQ',data,1536+128*i+32,start,end)
    data[-128:] = bytes(128)
    count = struct.unpack_from('<I',data,512+80)[0]
    for pos in (512,1024):
        struct.pack_into('<I',data,pos+88,crc32(data[1536:1536+count*128]))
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
