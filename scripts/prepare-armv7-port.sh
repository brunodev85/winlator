#!/usr/bin/env bash
# Fetch the pinned community ARMv7 port into an empty build directory.
# This is a separate source tree; it never changes the main app submodule.
set -euo pipefail
readonly REVISION=4bb18f892a400247a8f02dee78735d3fb114a633
root=$(cd "$(dirname "$0")/.." && pwd)
out=${1:-"$PWD/artifacts/armv7-port"}
if [[ -e "$out" ]]; then
    echo "Destination already exists: $out (use an empty, new path)" >&2
    exit 1
fi
mkdir -p "$(dirname "$out")"
git init -q "$out"
git -C "$out" remote add origin https://github.com/Spektralnerd/winlator-app.git
git -C "$out" fetch -q --depth 1 origin "$REVISION"
git -C "$out" checkout -q --detach FETCH_HEAD
[[ $(git -C "$out" rev-parse HEAD) == "$REVISION" ]] || { echo 'Unexpected port revision' >&2; exit 1; }
patch="$root/patches/armv7-fragment-restoration.patch"
git -C "$out" apply --check "$patch"
git -C "$out" apply "$patch"
patch="$root/patches/armv7-controls-presets.patch"
git -C "$out" apply --check "$patch"
git -C "$out" apply "$patch"
echo "Prepared ARMv7 source at $out (commit $REVISION, fragment fix and controls/presets applied)."
