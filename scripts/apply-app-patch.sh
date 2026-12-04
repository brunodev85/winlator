#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
revision=a030f552f452158a2db64fdb32b490fa19c0b48d
if [[ $(git -C "$root/app" rev-parse HEAD 2>/dev/null || true) != "$revision" ]]; then
    echo 'Initialize the app submodule at the recorded revision first: git submodule update --init --recursive' >&2
    exit 1
fi
patch="$root/patches/winlator-landscape.patch"
if git -C "$root/app" apply --reverse --check "$patch" 2>/dev/null; then
    echo 'Landscape patch is already applied.'
elif git -C "$root/app" apply --check "$patch"; then
    git -C "$root/app" apply "$patch"
    echo 'Applied landscape patch.'
else
    echo 'The patch cannot be applied cleanly; inspect app submodule changes.' >&2
    exit 1
fi
