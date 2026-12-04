#!/usr/bin/env python3
"""Check the ELF class and machine of an extracted native binary."""
import argparse
import struct
import sys
from pathlib import Path


def check(path, architecture):
    with Path(path).open('rb') as source:
        check_header(source.read(64), architecture, str(path))


def check_header(header, architecture, path='<memory>'):
    if len(header) < 20 or header[:4] != b'\x7fELF':
        raise ValueError(f'{path}: not a complete ELF header')
    if header[4] not in (1, 2) or len(header) < (52 if header[4] == 1 else 64):
        raise ValueError(f'{path}: incomplete or invalid ELF header')
    if header[5] not in (1, 2):
        raise ValueError(f'{path}: invalid ELF byte order')
    endian = '<' if header[5] == 1 else '>'
    machine = struct.unpack_from(endian + 'H', header, 18)[0]
    expected = {'arm32': (1, 40), 'armhf': (1, 40), 'arm64': (2, 183), 'x86': (1, 3)}[architecture]
    if (header[4], machine) != expected:
        raise ValueError(f'{path}: expected {architecture}, got ELF class {header[4]}, machine {machine}')
    if architecture == 'x86' and header[5] != 1:
        raise ValueError(f'{path}: x86 ELF must be little-endian')
    if architecture == 'armhf':
        flags = struct.unpack_from(endian + 'I', header, 36)[0]
        if header[5] != 1 or not flags & 0x400 or flags & 0x200:
            raise ValueError(f'{path}: expected little-endian ARM hard-float ABI (flags 0x{flags:x})')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('file')
    parser.add_argument('architecture', choices=('arm32', 'armhf', 'arm64', 'x86'))
    args = parser.parse_args()
    try:
        check(args.file, args.architecture)
    except (OSError, ValueError) as exc:
        print(exc, file=sys.stderr)
        return 1
    print(f'{args.file}: {args.architecture} ELF header OK')
    return 0


if __name__ == '__main__':
    sys.exit(main())
