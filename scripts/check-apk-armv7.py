#!/usr/bin/env python3
"""Check ARMv7 APK packaging and staged asset identity, not device operation."""
import argparse
import hashlib
import importlib.util
from pathlib import Path
import sys
from zipfile import ZipFile, BadZipFile

spec = importlib.util.spec_from_file_location('check_elf', Path(__file__).with_name('check-elf.py'))
elf = importlib.util.module_from_spec(spec)
spec.loader.exec_module(elf)
REQUIRED_LIBS = ('libwinlator.so', 'libvirglrenderer.so', 'libvortekrenderer.so',
                 'libgladiorenderer.so', 'libmidihandler.so', 'libfluidsynth.so')
REQUIRED_ASSETS = ('rootfs.tzst', 'rootfs_patches.tzst', 'container_pattern.tzst',
                   'common_dlls.json', 'box86/box86-0.3.9.tzst')


def digest(source):
    sha = hashlib.sha256()
    for block in iter(lambda: source.read(1024 * 1024), b''):
        sha.update(block)
    return sha.digest()


def check(path, asset_directory):
    with ZipFile(path) as apk:
        names = apk.namelist()
        if len(names) != len(set(names)):
            raise ValueError('APK contains duplicate paths')
        if 'AndroidManifest.xml' not in names:
            raise ValueError('APK missing manifest')
        libs = [name for name in names if name.startswith('lib/') and name.endswith('.so')]
        if not libs or any(not name.startswith('lib/armeabi-v7a/') for name in libs):
            raise ValueError('Expected ARMv7-only APK native libraries')
        for lib in REQUIRED_LIBS:
            if 'lib/armeabi-v7a/' + lib not in libs:
                raise ValueError(f'Missing required Android native library: {lib}')
        for name in libs:
            with apk.open(name) as source:
                elf.check_header(source.read(64), 'arm32', name)
        for item in REQUIRED_ASSETS:
            name = 'assets/' + item
            if name not in names:
                raise ValueError(f'Missing ARMv7 asset: {name}')
            with apk.open(name) as source, (Path(asset_directory) / item).open('rb') as staged:
                if digest(source) != digest(staged):
                    raise ValueError(f'APK asset differs from ARMv7 staging: {name}')
        if any(name.startswith('assets/box64/') for name in names):
            raise ValueError('ARM64 Box64 assets unexpectedly included')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('apk')
    parser.add_argument('assets', help='armv7 assets staged before the build')
    args = parser.parse_args()
    try:
        check(args.apk, args.assets)
    except (OSError, ValueError, BadZipFile) as exc:
        print(exc, file=sys.stderr)
        return 1
    print('ARMv7 packaging checks passed. Phone, Wine, graphics and browser tests still required.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
