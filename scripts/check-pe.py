#!/usr/bin/env python3
"""Verify a Windows executable or DLL has a valid i386 PE signature."""
import argparse
from pathlib import Path
import struct
import sys


def check(path):
    with Path(path).open('rb') as source:
        dos = source.read(64)
        if len(dos) != 64 or dos[:2] != b'MZ':
            raise ValueError(f'{path}: missing DOS/PE header')
        offset = struct.unpack_from('<I', dos, 0x3c)[0]
        # A PE offset below the DOS header or outside the file is invalid.
        if offset < 64 or offset > source.seek(0, 2) - 6:
            raise ValueError(f'{path}: invalid PE header offset')
        source.seek(offset)
        signature = source.read(6)
        if signature[:4] != b'PE\0\0' or struct.unpack('<H', signature[4:])[0] != 0x14c:
            raise ValueError(f'{path}: expected i386 PE')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('file')
    args = parser.parse_args()
    try:
        check(args.file)
    except (OSError, ValueError) as exc:
        print(exc, file=sys.stderr)
        return 1
    print(f'{args.file}: i386 PE signature OK')
    return 0


if __name__ == '__main__':
    sys.exit(main())
