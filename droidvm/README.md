# DroidVM source changes

This branch collects work from the battery integration onward. Each patch targets its own source tree.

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

The EDID build script uses the existing Android ARM64 Soong graph in WSL. The collection has not been rebuilt from fresh checkouts. Automatic rotation and the GPU-only Windows display list are still under investigation.
