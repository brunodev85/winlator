#!/usr/bin/env python3
"""Compare prebuilt Android JNI libraries and validate an ARMv7 candidate set.

This checks filenames and ELF headers only. It cannot prove runtime dependency,
API-level, C++ ABI, loader, JNI-symbol or GPU-driver compatibility.
"""
import argparse
import importlib.util
from pathlib import Path
import sys

spec = importlib.util.spec_from_file_location('check_elf', Path(__file__).with_name('check-elf.py'))
check_elf = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check_elf)


def audit(reference, candidate):
    reference = Path(reference)
    candidate = Path(candidate)
    expected = sorted(reference.glob('*.so'))
    if not expected:
        raise ValueError(f'{reference}: no reference .so files found')
    problems = []
    for library in expected:
        target = candidate / library.name
        if not target.is_file():
            problems.append(f'missing: {target}')
            continue
        try:
            check_elf.check(target, 'arm32')
        except (OSError, ValueError) as exc:
            problems.append(str(exc))
    return problems


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('reference', help='existing arm64-v8a jniLibs directory')
    parser.add_argument('candidate', help='proposed armeabi-v7a jniLibs directory')
    args = parser.parse_args()
    try:
        problems = audit(args.reference, args.candidate)
    except (OSError, ValueError) as exc:
        print(exc, file=sys.stderr)
        return 1
    if problems:
        print('\n'.join(problems), file=sys.stderr)
        print(f'{len(problems)} problems; ARMv7 JNI set is incomplete.', file=sys.stderr)
        return 1
    print('Matching ARM32 ELF files found; full runtime compatibility is NOT established.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
