#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
output_dir=$(realpath -m -- "${1:-$script_dir}")
mkdir -p -- "$output_dir"

JOBS="${CROSVM_JOBS:-2}" bash "$script_dir/build-crosvm-gpu-pci-boot-framebuffer.sh" \
    "$output_dir/crosvm-android-arm64-gpu-bar2-shim" >"$output_dir/crosvm-bar2-build.log" 2>&1 &
crosvm_pid=$!

DROIDVM_GPU_BOOT_TRACE=TRUE EDK2_JOBS="${EDK2_JOBS:-2}" \
    bash "$script_dir/build-edk2-pci-boot-framebuffer.sh" \
    "${EDK2_SOURCE_TREE:-/root/droidvm-edk2-secureboot}" \
    "$output_dir/edk2-gunyah-gpu-bar2-early-fb.fd" >"$output_dir/edk2-bar2-build.log" 2>&1 &
edk2_pid=$!

status=0
if ! wait "$crosvm_pid"; then
    tail -n 25 "$output_dir/crosvm-bar2-build.log" >&2
    status=1
fi
if ! wait "$edk2_pid"; then
    tail -n 25 "$output_dir/edk2-bar2-build.log" >&2
    status=1
fi
if (( status != 0 )); then
    exit "$status"
fi
sha256sum -- "$output_dir/crosvm-android-arm64-gpu-bar2-shim" "$output_dir/edk2-gunyah-gpu-bar2-early-fb.fd"
