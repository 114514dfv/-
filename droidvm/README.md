# DroidVM source changes

This branch collects work from the battery integration onward. Each patch targets its own source tree.

## 功能说明

- **电池与时间同步**：把 Android 的电量、充电状态和可用的电池容量数据传给虚拟机，通过 ACPI 电池与电源设备供 Windows 读取。固件 RTC 同步宿主时间。
- **虚拟机固件**：包含 ARM64 Gunyah 的 TPM、UEFI 安全启动、PCIe ECAM 和 SMBIOS 改动。CPU 与主板型号根据宿主信息填充，虚拟机机箱类型报告为笔记本。
- **Windows ARM64 安装向导**：使用用户提供的 WinPE 和 Windows ISO 创建虚拟磁盘并部署系统，可选驱动包。驱动注入和手机上的首次启动仍待验证。
- **显示与触控**：同步 Windows 的显示尺寸和方向到 Android 显示界面，更新窗口内触控区域。GPU 单屏时按实际配置的扫描输出数上报，修复 Windows 显示器列表为空或显示「显示器 -1」。EDID 补充频率范围、最大像素时钟和序列号。
- **方向传感器**：把手机加速度和方向作为 USB HID 传给 Windows。已观察到 Windows 收到方向变化，桌面自动旋转仍待实机验证。
- **WinGPU 和 D3D11**：包含 GPU 上下文回收、虚拟显示模式和 D3D11 用户态驱动改动。D3D11 硬件创建设备已通过测试，长时间稳定性仍待验证。
- **drm2kgsl**：收录每个 GPU 上下文使用 4 GiB 虚拟地址空间的相关配置和渲染器源码。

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
