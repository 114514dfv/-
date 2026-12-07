# DroidVM GPU boot display handoff

This directory contains the changes tested on DroidVM with Windows ARM64 and Gunyah in pseudo-unprotected mode.

- `crosvm-bar2-handoff.patch` is the source delta from the local DroidVM crosvm baseline `ec6e0ac` through `cc1f08c`. Apply it from the matching crosvm source root.
- `edk2-overlay/GunyahPkg` contains the affected source files from the tested DroidVM EDK2 tree. Use them with the corresponding GunyahPkg baseline. `edk2-bar2-handoff.patch` is the smaller final delta for an EDK2 tree that already has the earlier BAR2 firmware changes. Use either the overlay or the final delta for that tree.
- Run `bash build-droidvm-bar2.sh [output-directory]` in WSL with the existing Android ARM64 crosvm build tree, the Gunyah EDK2 tree, and Rust 1.88 with the `aarch64-unknown-none-softfloat` target for the shim. The script accepts `CROSVM_BUILD_TREE`, `DROIDVM_SHIM_RUSTC`, and `EDK2_SOURCE_TREE` to select those paths.

Cold boot verification showed one CrosvmDisplay, one GPU scanout, VirtIO GPU problem code 0, and PostDisplayWidth 2376. Both the host and firmware changes are required for the tested boot display handoff.

## December 7, 2026 verification

With the GPU boot framebuffer enabled, the firmware reported successful PCI memory decode, BAR2 at `0x200000000` with a size of `0x100000000`, and GOP backed by the BAR2 alias at `0x2ff000000`. The phone displayed UEFI and the Windows sign-in screen in the same boot. crosvm logged DRM/KGSL scanout at 2376 × 1080.

| Tested file | SHA-256 |
| --- | --- |
| `crosvm-android-arm64-gpu-bar2-shim` | `fcb3f65aaf44471c70e3ff428a71394f98d6bf0a7deb38d6247423be954447b9` |
| `edk2-gunyah-bar2-pci-decode.fd` | `632f4c9b40ddaca8475b262389425f0971d7b3231e3cc23a200bd2c10dc564a0` |

The firmware was built with `DROIDVM_GPU_BOOT_TRACE=TRUE` using `build-edk2-pci-boot-framebuffer.sh` and the EDK2 overlay's PCI memory decode change.

## Fixed GPU PCI aperture

Apply [the daemon patch](droidvm-fix-gpu-pci-bar-4g.patch) from the DroidVM daemon source root. It pins the launch argument to `pci-bar-size=4294967296` for the existing Gfxstream, native DRM, and Venus paths. The device test above used the existing 4 GiB launch setting. The daemon patch itself has yet to be built and deployed.
