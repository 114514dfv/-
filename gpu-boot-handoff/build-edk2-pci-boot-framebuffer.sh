#!/usr/bin/env bash
# Build DroidVM EDK2 with the linear boot framebuffer on the VirtIO GPU.
set -eo pipefail

if (( $# > 2 )); then
    echo "Usage: $0 [EDK2_SOURCE_TREE] [OUTPUT_FD]" >&2
    exit 2
fi

script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
source_dir=/root/droidvm-edk2-secureboot
trace=${DROIDVM_GPU_BOOT_TRACE:-FALSE}
case "$trace" in
    TRUE) output="$script_dir/edk2-gunyah-pci-boot-framebuffer-trace.fd" ;;
    FALSE) output="$script_dir/edk2-gunyah-pci-boot-framebuffer.fd" ;;
    *) echo "DROIDVM_GPU_BOOT_TRACE must be TRUE or FALSE." >&2; exit 2 ;;
esac
if (( $# >= 1 )); then source_dir=$1; fi
if (( $# >= 2 )); then output=$2; fi
source_dir=$(realpath -- "$source_dir")
output=$(realpath -m -- "$output")

cd -- "$source_dir"
if ! grep -q 'DEFINE GPU_PCI_BOOT_FRAMEBUFFER' GunyahPkg/GunyahKernel.dsc; then
    echo "The DroidVM PCI boot-framebuffer source change is missing." >&2
    exit 1
fi

export WORKSPACE="$source_dir/build"
export PACKAGES_PATH="$source_dir/edk2:$source_dir"
export EDK_TOOLS_PATH="$source_dir/edk2/BaseTools"
export CONF_PATH="$source_dir/edk2/Conf"
export GCC_AARCH64_PREFIX=aarch64-linux-gnu-
export PYTHON_COMMAND=python3

mkdir -p -- "$WORKSPACE" "$(dirname -- "$output")"
cd -- "$source_dir/edk2"
set --
source edksetup.sh
cd -- "$WORKSPACE"

build -p GunyahPkg/GunyahKernel.dsc -a AARCH64 -t GCC -b RELEASE -n "${EDK2_JOBS:-6}" \
    -D PCI_CAM_MODE=FALSE \
    -D SIMPLEFB_BLT_ONLY=FALSE \
    -D GPU_PCI_BOOT_FRAMEBUFFER=TRUE \
    -D GPU_PCI_BOOT_FRAMEBUFFER_TRACE="$trace"

image="$WORKSPACE/Build/GunyahKernel-AARCH64/RELEASE_GCC/FV/GUNYAH_EFI.fd"
if [[ ! -f "$image" || "$(stat -c %s -- "$image")" != 4194304 ]]; then
    echo "Expected a 4 MiB GUNYAH_EFI.fd." >&2
    exit 1
fi

if [[ "$(realpath -- "$image")" != "$output" ]]; then
    cp -- "$image" "$output"
fi
sha256sum -- "$output"
