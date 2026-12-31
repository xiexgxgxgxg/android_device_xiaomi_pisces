"""Offline tests using synthetic identifiers only. Run with Python 3."""
import struct
import tempfile
import unittest
import zipfile
from pathlib import Path
from zlib import crc32

from make_layout_zips import package
from pisces_gpt import BASIC_DATA, MERGED, NAMES, NEW, OLD, STARTS, convert, validate


def reseal(data):
    for pos in (512, 1024):
        count = struct.unpack_from('<I', data, pos + 80)[0]
        crc = crc32(data[1536:1536 + 128 * count])
        struct.pack_into('<I', data, pos + 88, crc)
        struct.pack_into('<I', data, pos + 16, 0)
        struct.pack_into('<I', data, pos + 16, crc32(data[pos:pos + 92]))
    return bytes(data)


def fixture(layout):
    data = bytearray(5120)
    data[510:512] = b'\x55\xaa'
    parts = [(name, STARTS[i], STARTS[i + 1] - 1)
             for i, name in enumerate(NAMES)] + layout
    for pos, lba, alt, table in [(512, 1, 30777343, 2), (1024, 30777343, 1, 30777311)]:
        struct.pack_into('<8s4I4Q16sQ3I', data, pos, b'EFI PART', 65536, 92, 0, 0,
                         lba, alt, 4096, 30646271, b'test disk', table, len(parts), 128, 0)
    for i, (name, start, end) in enumerate(parts):
        struct.pack_into('<16s16sQQQ72s', data, 1536 + i * 128, BASIC_DATA,
                         (i + 1).to_bytes(16, 'little'), start, end, 0, name.encode('utf-16le'))
    return reseal(data)


class TestPisces(unittest.TestCase):
    def test_both_layouts(self):
        for layout in (OLD, MERGED):
            src = fixture(layout)
            dst = convert(src)
            validate(dst, NEW)
            self.assertEqual(src[1536:1536 + 23 * 128], dst[1536:1536 + 23 * 128])
            for i in range(27):
                pos = 1536 + i * 128
                self.assertEqual(src[pos:pos + 32], dst[pos:pos + 32])
            for pos in (512, 1024):
                self.assertEqual(src[pos + 56:pos + 88], dst[pos + 56:pos + 88])
            with tempfile.TemporaryDirectory() as tmp:
                path = Path(tmp) / 'restore.zip'
                package(path, 'example', dst, src, layout)
                with zipfile.ZipFile(path) as z:
                    script = z.read('META-INF/com/google/android/update-binary').decode()
                self.assertIn('format_partition 25 system1', script)
                self.assertEqual('format_partition 28 storage' in script, layout == OLD)
                self.assertEqual('stale STO' in script, layout == MERGED)

    def test_reject_damage_and_unrecognized_layouts(self):
        for layout in (OLD, MERGED):
            src = fixture(layout)
            for pos in (510, 528, 1040, 1536, 5119):
                corrupt = bytearray(src)
                corrupt[pos] ^= 1
                self.assertRaises(ValueError, convert, corrupt)
            self.assertRaises(ValueError, convert, convert(src))
            # Same names and contiguous partitions, but a moved boundary.
            for i in (9, 23):
                changed = bytearray(src)
                pos = 1536 + i * 128
                end = struct.unpack_from('<Q', changed, pos + 40)[0]
                struct.pack_into('<Q', changed, pos + 40, end + 1)
                struct.pack_into('<Q', changed, pos + 128 + 32, end + 2)
                self.assertRaises(ValueError, convert, reseal(changed))


if __name__ == '__main__':
    unittest.main()
