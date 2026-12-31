#!/usr/bin/env python3
"""Build the three portable TWRP packages from a LineageOS 18.1 checkout."""
from hashlib import sha256
from pathlib import Path
import argparse
import subprocess
import tempfile
import zipfile

HERE = Path(__file__).resolve().parent


def build(top, output):
    host = 'linux-x86'
    clang = top / 'prebuilts/clang/host' / host / 'clang-r383902b1/bin/clang'
    lib = top / 'prebuilts/ndk/r21/platforms/android-21/arch-arm/usr/lib'
    gcc = (top / 'prebuilts/gcc' / host / 'arm/arm-linux-androideabi-4.9'
           / 'lib/gcc/arm-linux-androideabi/4.9.x/armv7-a/libgcc.a')
    inc = top / 'bionic/libc'
    with tempfile.TemporaryDirectory() as tmp:
        exe = Path(tmp) / 'plan'
        subprocess.run([clang, '--target=armv7a-linux-androideabi21', '-Os', '-std=c11',
                        '-Wall', '-Wextra', '-Werror', '-static', '-nostdlib', '-fuse-ld=lld',
                        '-Wl,--gc-sections,-s', '-isystem', inc/'include',
                        '-isystem', inc/'kernel/uapi', '-isystem', inc/'kernel/uapi/asm-arm',
                        '-isystem', inc/'kernel/android/uapi', lib/'crtbegin_static.o',
                        HERE/'plan.c', '-Wl,--start-group', lib/'libc.a', lib/'libm.a', gcc,
                        '-Wl,--end-group', lib/'crtend_android.o', '-o', exe], check=True)
        planner = exe.read_bytes()
    output.mkdir(parents=True, exist_ok=True)
    for op, title in [('check','check-ONLY'), ('expand','expand-4GiB-WIPE'),
                      ('restore','restore-stock-28-WIPE')]:
        script = (HERE/'install.sh.in').read_text()
        if op == 'check':
            script = script.split('# WRITE STAGE')[0] + 'exit 1\n'
        script = script.replace('@OP@', op).replace('@DIGEST@', sha256(planner).hexdigest())
        subprocess.run(['sh','-n'], input=script.encode(), check=True)
        path = output / f'pisces-universal-{title}.zip'
        with zipfile.ZipFile(path, 'w') as z:
            for item, data, mode in [('META-INF/com/google/android/update-binary', script, 0o755),
                                     ('META-INF/com/google/android/updater-script', '# TWRP\n', 0o644),
                                     ('plan', planner, 0o755)]:
                entry = zipfile.ZipInfo(item)
                entry.external_attr = (0o100000 | mode) << 16
                z.writestr(entry, data, compress_type=zipfile.ZIP_DEFLATED)
        print(sha256(path.read_bytes()).hexdigest(), path.name)


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('android_top', type=Path)
    ap.add_argument('output', type=Path)
    args = ap.parse_args()
    build(args.android_top.resolve(), args.output)
