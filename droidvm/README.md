# DroidVM source changes

This branch collects work from the battery integration onward. Each patch targets its own source tree.

[功能说明](../README.md#功能说明)

## 声明 / Notice

本分支由 114514dfv 整理和维护，收录基于下列上游项目的补丁与源码片段。原有代码的版权归各自权利人，相关文件继续适用其原有许可证和版权声明。使用或再分发时，请查阅对应上游版本的 `LICENSE`、`COPYING` 或文件头，并遵守适用条款。本分支为独立维护的实验性补丁集，测试状态见下文。

This branch is an independently maintained, experimental patch collection assembled by 114514dfv. Copyright in the original code remains with its respective holders. Existing license terms and copyright notices continue to apply. Consult the corresponding upstream revision's `LICENSE`, `COPYING`, or file headers before use or redistribution.

| Patch | Baseline or scope |
|---|---|
| android.patch | Droid-VM/DroidVM at 4016cede13fc7e8b2ffd93be8c9c27463f9acd8f |
| crosvm.patch | Droid-VM/crosvm at f50d1bad780487721632731ad14d23a482894f32, compared with the Android build tree |
| daemon.patch | Droid-VM/DroidVM-Daemon at 9c3d2656fc4779c98149b672330e158783c5a285, compared with the Android build tree |
| daemon-worktree.patch | Other local daemon changes against the same base. Review overlapping changes before combining with daemon.patch. |
| firmware.patch | Droid-VM/edk2-gunyah at 90c4d52c7d11485318bbb4fb9291a15ea1550ab2 |
| wingpu.patch | Droid-VM/virtio-drivers-windows-rs at 27d651a |
| d3d11.patch | User-mode D3D11 source changes against the local upstream source archive |
| android-runtime.patch | Source snapshots of drm2kgsl and the Android display backend under snapshot/ |

The EDID build script uses the existing Android ARM64 Soong graph in WSL. The collection has not been rebuilt from fresh checkouts. The crosvm patch includes the fix for the empty Windows display list and “Display -1” in GPU-only configurations. It reports the number of configured scanouts, capped at the device limit. Automatic rotation still needs end-to-end verification.
