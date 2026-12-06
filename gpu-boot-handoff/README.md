# DroidVM GPU boot display handoff

This directory contains the changes tested on DroidVM with Windows ARM64 and Gunyah in pseudo-unprotected mode.

- `crosvm-bar2-handoff.patch` is the source delta from the local DroidVM crosvm baseline `ec6e0ac` through `cc1f08c`. Apply it from the matching crosvm source root.
- `edk2-overlay/GunyahPkg` contains the affected source files from the tested DroidVM EDK2 tree. Use them with the corresponding GunyahPkg baseline. `edk2-bar2-handoff.patch` is the smaller final delta for an EDK2 tree that already has the earlier BAR2 firmware changes. Use either the overlay or the final delta for that tree.
- Run `bash build-droidvm-bar2.sh [output-directory]` in WSL with the existing Android ARM64 crosvm build tree, the Gunyah EDK2 tree, and Rust 1.88 with the `aarch64-unknown-none-softfloat` target for the shim. The script accepts `CROSVM_BUILD_TREE`, `DROIDVM_SHIM_RUSTC`, and `EDK2_SOURCE_TREE` to select those paths.

Cold boot verification showed one CrosvmDisplay, one GPU scanout, VirtIO GPU problem code 0, and PostDisplayWidth 2376. Both the host and firmware changes are required for the tested boot display handoff.
