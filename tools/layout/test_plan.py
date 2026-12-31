"""Compile the portable planner for the host and exercise synthetic disks only."""
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest
import zlib

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from pisces_gpt import MERGED, OLD, NEW
from test_pisces_gpt import fixture


def disk(layout, size, backup_offset=33):
    gpt = fixture(layout)
    data = bytearray(gpt[512:1024] + gpt[1536:] + bytes(32*512) + gpt[1024:1536])
    end = size - 131073
    struct.pack_into('<Q', data, 32, size-1)
    struct.pack_into('<Q', data, len(data)-512+24, size-1)
    struct.pack_into('<Q', data, len(data)-512+72, size-backup_offset)
    for header in (0,len(data)-512):
        struct.pack_into('<Q', data, header+48, end)
    struct.pack_into('<Q',data,512+(22+len(layout))*128+40,end)
    return seal(data)


def seal(data):
    buf = bytearray(data)
    count = struct.unpack_from('<I',buf,80)[0]
    size = struct.unpack_from('<Q',buf,32)[0]+1
    secondary = struct.unpack_from('<Q',buf,len(buf)-512+72)[0]
    pos = len(buf)-(size-secondary)*512
    buf[pos:pos+3584] = buf[512:4096]
    for h in (0,len(buf)-512):
        struct.pack_into('<I',buf,h+88,zlib.crc32(buf[512:512+128*count]))
        struct.pack_into('<I',buf,h+16,0)
        struct.pack_into('<I',buf,h+16,zlib.crc32(buf[h:h+92]))
    return bytes(buf)


class TestPlan(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.folder = Path(cls.tmp.name)
        subprocess.run(['cc','-std=c11','-Wall','-Wextra','-Werror',HERE/'plan.c',
                        '-o',cls.folder/'plan'],check=True)

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def plan(self, src, op, size, reject=False):
        (self.folder/'current').write_bytes(src)
        result = subprocess.run(['./plan',op,str(size)], cwd=self.folder,
                                capture_output=True,text=True)
        if reject:
            self.assertNotEqual(result.returncode,0)
            return
        self.assertEqual(result.returncode,0,result.stderr)
        dst = (self.folder/'expected').read_bytes()
        self.assertEqual(seal(dst),dst)
        self.assertEqual(dst[56:72],src[56:72])
        self.assertEqual(dst[512:512+23*128],src[512:512+23*128])
        for n in range(27):
            start = 512+n*128
            self.assertEqual(dst[start:start+32],src[start:start+32])
        return result.stdout.split()[0],dst

    def test_cycles(self):
        legacy = [('APP',524288,4718591), ('AP1',4718592,4734975),
                  ('CAC',4734976,5521407), ('UDA',5521408,30646271)]
        for size in (30777344,122142720):
            for offset in (8,33):
                for layout,state in ((MERGED,'MERGED'),(OLD,'SPLIT'),(legacy,'LEGACY'),(NEW,'READY')):
                    src = disk(layout,size,offset)
                    self.assertEqual(self.plan(src,'check',size),(state,src))
                    tag,expanded = self.plan(src,'expand',size)
                    self.assertEqual(tag,state)
                    self.assertEqual(self.plan(expanded,'expand',size),('READY',expanded))
                    _,stock = self.plan(expanded,'restore',size)
                    self.assertEqual(self.plan(stock,'restore',size),('SPLIT',stock))
                    self.assertEqual(struct.unpack_from('<I', stock,80)[0],28)
                    self.assertEqual(stock[512+27*128+56:512+27*128+62], 'STO'.encode('utf-16le'))
                    _,final = self.plan(stock,'expand',size)
                    self.assertEqual(self.plan(final,'check',size),('READY',final))

    def test_refuse_invalid(self):
        size = 30777344
        src = disk(MERGED,size)
        for pos in (16,512,4096,-512):
            corrupt = bytearray(src)
            corrupt[pos] ^= 1
            self.plan(corrupt,'expand',size,True)
        for pos in (512+56,512+9*128+40,512+23*128+48,512+26*128+56):
            changed = bytearray(src)
            changed[pos] ^= 1
            self.plan(seal(changed),'restore',size,True)
        self.plan(src,'expand',size+2048,True)
        self.plan(src[:-1],'expand',size,True)


if __name__=='__main__':
    unittest.main()
