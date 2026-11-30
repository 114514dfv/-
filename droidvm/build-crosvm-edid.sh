#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_tree="${CROSVM_BUILD_TREE:-/root/droidvm-tpm-build}"
jobs="${JOBS:-4}"
output="${1:-$script_dir/crosvm-android-arm64-edid}"
output="$(realpath -m -- "$output")"

cd -- "$build_tree"
ninja=prebuilts/build-tools/linux-x86/bin/ninja
graph=out/soong/build.aosp_arm64.ninja
source=external/crosvm/devices/src/virtio/gpu/edid.rs
target=out/soong/.intermediates/external/crosvm/crosvm_device_only/crosvm_device_only_bin/android_arm64_armv8-a/crosvm

if [[ ! -x "$ninja" || ! -f "$graph" ]]; then
    printf 'Missing Android ARM64 build graph in %s\n' "$build_tree" >&2
    exit 1
fi
if ! grep -q 'populate_range_limits(&mut edid' "$source" ||
   ! grep -q 'populate_serial_number(&mut edid' "$source"; then
    printf 'The EDID descriptor changes are missing from %s\n' "$source" >&2
    exit 1
fi
if [[ "$output" == "$(realpath -m -- "$target")" ]]; then
    printf 'Choose an output path outside the ninja build target.\n' >&2
    exit 1
fi

"$ninja" -f "$graph" -j "$jobs" "$target"
install -D -m 0755 -- "$target" "$output"
sha256sum -- "$output"
