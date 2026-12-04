#!/usr/bin/env bash
# Build the custom Winlator Wine as Linux x86; this is NOT an Android APK.
set -euo pipefail
readonly REVISION=2b9afc38d9531d384f038bbaaf3f637e515fb297
root=$(cd "$(dirname "$0")/.." && pwd)
out=${1:-"$root/artifacts/wine-x86.tar.gz"}
for tool in git gcc g++ make bison flex pkg-config i686-w64-mingw32-gcc tar python3; do
    command -v "$tool" >/dev/null || { echo "Missing required tool: $tool" >&2; exit 1; }
done
mkdir -p "$(dirname "$out")"
out="$(cd "$(dirname "$out")" && pwd)/$(basename "$out")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# This checks the compiler *and linker*, not just that gcc accepts -m32.
printf 'int main(void){return 0;}\n' | gcc -m32 -x c - -o "$work/check32" || {
    echo 'A working x86 multilib compiler and 32-bit libc development files are required.' >&2; exit 1;
}
python3 "$root/scripts/check-elf.py" "$work/check32" x86
# Restrict pkg-config to 32-bit libraries. Override for a non-Debian sysroot.
export PKG_CONFIG_LIBDIR=${PKG_CONFIG_LIBDIR:-/usr/lib/i386-linux-gnu/pkgconfig:/usr/share/pkgconfig}
unset PKG_CONFIG_PATH
for module in x11 freetype2 fontconfig gnutls alsa gl; do
    pkg-config --exists "$module" || { echo "Missing 32-bit development package: $module" >&2; exit 1; }
done

git init -q "$work/source"
git -C "$work/source" remote add origin https://github.com/brunodev85/wine-10.10-custom.git
git -C "$work/source" fetch -q --depth 1 origin "$REVISION"
git -C "$work/source" checkout -q --detach FETCH_HEAD
[[ $(git -C "$work/source" rev-parse HEAD) == "$REVISION" ]]
mkdir "$work/build" "$work/install"
cd "$work/build"
# On x86_64 configure selects -m32 when --enable-win64/--enable-archs are absent.
# Explicit --with flags fail instead of silently dropping the graphics/TLS stack.
"$work/source/configure" --prefix=/opt/wine --with-x --with-opengl \
    --with-freetype --with-fontconfig --with-gnutls --with-alsa \
    --without-vulkan --without-wayland
make -j"${JOBS:-2}"
make install DESTDIR="$work/install"
wine="$work/install/opt/wine/bin/wine"
server="$work/install/opt/wine/bin/wineserver"
[[ -x "$wine" && -x "$server" ]] || { echo 'Wine or wineserver missing from staged install' >&2; exit 1; }
python3 "$root/scripts/check-elf.py" "$wine" x86
python3 "$root/scripts/check-elf.py" "$server" x86
python3 "$root/scripts/check-elf.py" "$work/install/opt/wine/lib/wine/i386-unix/ntdll.so" x86
python3 "$root/scripts/check-pe.py" "$work/install/opt/wine/lib/wine/i386-windows/kernel32.dll"
# Version is only a host-loader smoke test; it does not exercise Wine apps.
"$wine" --version
tar -C "$work/install" -czf "$out" opt/wine
echo "Built $out (Linux x86 Wine only; not integrated with an ARM rootfs)."
