#!/usr/bin/env python3
"""Basic ARM64 APK packaging checks, not an Android or game runtime test."""
import argparse
import importlib.util
from pathlib import Path
import sys
from zipfile import ZipFile, BadZipFile

spec = importlib.util.spec_from_file_location('check_elf', Path(__file__).with_name('check-elf.py'))
elf = importlib.util.module_from_spec(spec)
spec.loader.exec_module(elf)
REQUIRED = ('libwinlator.so', 'libvirglrenderer.so', 'libmidihandler.so',
            'libvortekrenderer.so', 'libgladiorenderer.so', 'liboboe.so')


def check(path):
    with ZipFile(path) as apk:
        names = apk.namelist()
        if len(names) != len(set(names)):
            raise ValueError('APK contains duplicate paths')
        if 'AndroidManifest.xml' not in names or 'assets/rootfs.tzst' not in names:
            raise ValueError('APK missing manifest or bundled rootfs')
        libs = [name for name in names if name.startswith('lib/') and name.endswith('.so')]
        if not libs or any(not name.startswith('lib/arm64-v8a/') for name in libs):
            raise ValueError('Expected ARM64-only APK native libraries')
        missing = [name for name in REQUIRED if 'lib/arm64-v8a/' + name not in libs]
        if missing:
            raise ValueError('Missing required native libraries: ' + ', '.join(missing))
        for name in libs:
            with apk.open(name) as source:
                elf.check_header(source.read(64), 'arm64', name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('apk')
    args = parser.parse_args()
    try:
        check(args.apk)
    except (OSError, ValueError, BadZipFile) as exc:
        print(exc, file=sys.stderr)
        return 1
    print('ARM64 packaging checks passed. On-device behavior remains untested.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
