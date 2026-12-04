#!/usr/bin/env bash
# Build the Linux ARMv7 hard-float translator; this is not an Android APK.
set -euo pipefail
readonly REVISION=ec278bd7843252d7bfc6e5e91d7074f9c0310de7 # Box86 v0.3.8
out=${1:-"$PWD/artifacts/box86-armhf"}
for tool in git cmake make arm-linux-gnueabihf-gcc arm-linux-gnueabihf-readelf python3; do
    command -v "$tool" >/dev/null || { echo "Missing required tool: $tool" >&2; exit 1; }
done
mkdir -p "$(dirname "$out")"
out="$(cd "$(dirname "$out")" && pwd)/$(basename "$out")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git init -q "$work/source"
git -C "$work/source" remote add origin https://github.com/ptitSeb/box86.git
git -C "$work/source" fetch -q --depth 1 origin "$REVISION"
git -C "$work/source" checkout -q --detach FETCH_HEAD
[[ $(git -C "$work/source" rev-parse HEAD) == "$REVISION" ]]
# GCC 5 does not recognize armv7-a+simd; the explicit -mfpu=neon already
# enables the required SIMD instructions. Keep the source change local.
python3 - "$work/source/CMakeLists.txt" <<'PYCODE'
import pathlib, sys
path = pathlib.Path(sys.argv[1])
text = path.read_text()
old = 'set(CMAKE_ASM_FLAGS  "-pipe -march=armv7-a+simd -mfpu=neon")'
assert text.count(old) == 1, 'unexpected Box86 CMake source'
path.write_text(text.replace(old, 'set(CMAKE_ASM_FLAGS  "-pipe -march=armv7-a -mfpu=neon")'))
# ARM GCC 5 lacks these FPSCR builtins; use their equivalent VFP instructions.
path = path.parent / 'src/emu/x86emu.c'
text = path.read_text()
old = '''    uint64_t fpscr = __builtin_arm_get_fpscr();
    fpscr &= ~(1<<24);                     // clear bit FZ (24)
    fpscr |= (emu->mxcsr.f.MXCSR_FZ)<<24;  // set FZ as mxcsr FZ
    __builtin_arm_set_fpscr(fpscr);'''
new = '''    uint32_t fpscr;
    __asm__ volatile ("vmrs %0, fpscr" : "=r"(fpscr));
    fpscr &= ~(1u<<24);
    fpscr |= (emu->mxcsr.f.MXCSR_FZ)<<24;
    __asm__ volatile ("vmsr fpscr, %0" : : "r"(fpscr));'''
assert text.count(old) == 1, 'unexpected Box86 FPSCR code'
path.write_text(text.replace(old, new))
PYCODE
cmake -S "$work/source" -B "$work/build" \
  -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=arm \
  -DCMAKE_C_COMPILER=arm-linux-gnueabihf-gcc \
  -DCMAKE_ASM_COMPILER=arm-linux-gnueabihf-gcc \
  -DCMAKE_C_FLAGS='-march=armv7-a -mfpu=neon -mfloat-abi=hard' \
  -DARM_DYNAREC=ON -DBAD_SIGNAL=ON -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build "$work/build" --parallel "${JOBS:-2}"
# Validate both class and machine; don't distribute a host-architecture build.
python3 "$(dirname "$0")/check-elf.py" "$work/build/box86" armhf
install -m 755 "$work/build/box86" "$out"
arm-linux-gnueabihf-readelf -l "$out" | grep -E 'interpreter|Requesting' || true
echo "Built $out (Linux armhf; needs a compatible rootfs)."
