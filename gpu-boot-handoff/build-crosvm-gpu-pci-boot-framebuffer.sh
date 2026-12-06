#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "$0")" && pwd)"
build_tree="${CROSVM_BUILD_TREE:-/root/droidvm-tpm-build}"
output="$(realpath -m -- "${1:-$script_dir/crosvm-android-arm64-gpu-bar2-shim}")"
cd -- "$build_tree"

ninja=prebuilts/build-tools/linux-x86/bin/ninja
graph=out/soong/build.aosp_arm64.ninja
target=out/soong/.intermediates/external/crosvm/crosvm_device_only/crosvm_device_only_bin/android_arm64_armv8-a/crosvm

grep -q 'GPU-BOOT-BAR: queued BAR2 tail' external/crosvm/aarch64/src/lib.rs
build_tree="$(pwd)"
android_rust="$build_tree/prebuilts/rust/linux-x86/1.88.0"
shim_rust="${DROIDVM_SHIM_RUSTC:-/root/droidvm-shim-rust-1.88/bin/rustc}"
objcopy="$build_tree/prebuilts/clang/host/linux-x86/clang-r563880c/bin/llvm-objcopy"
shim="external/crosvm/hypervisor/src/gunyah/shim.bin"
shim_image="$(mktemp)"
trap 'rm -f -- "$shim_image"' EXIT
(
    cd external/crosvm/droidvm-shim
    RUSTC="$shim_rust" "$android_rust/bin/cargo" build --offline --release
    "$objcopy" -O binary target/aarch64-unknown-none-softfloat/release/droidvm-shim "$shim_image"
)
if ! cmp -s "$shim_image" "$shim"; then
    install -m 0644 -- "$shim_image" "$shim"
fi
"$ninja" -f "$graph" -j "${JOBS:-4}" "$target"
if [[ "$output" != "$(realpath -m -- "$target")" ]]; then
    install -D -m 0755 -- "$target" "$output"
fi
sha256sum -- "$output"
