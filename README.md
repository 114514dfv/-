# DroidVM 功能补丁

## 功能说明

- **电池与时间同步**：把 Android 的电量、充电状态和可用的电池容量数据传给虚拟机，通过 ACPI 电池与电源设备供 Windows 读取。固件 RTC 同步宿主时间。
- **虚拟机固件**：包含 ARM64 Gunyah 的 TPM、UEFI 安全启动、PCIe ECAM 和 SMBIOS 改动。CPU 与主板型号根据宿主信息填充，虚拟机机箱类型报告为笔记本。
- **Windows ARM64 安装向导**：使用用户提供的 WinPE 和 Windows ISO 创建虚拟磁盘并部署系统，可选驱动包。驱动注入和手机上的首次启动仍待验证。
- **显示与触控**：同步 Windows 的显示尺寸和方向到 Android 显示界面，更新窗口内触控区域。GPU 单屏时按实际配置的扫描输出数上报，修复 Windows 显示器列表为空或显示「显示器 -1」。EDID 补充频率范围、最大像素时钟和序列号。
- **方向传感器**：把手机加速度和方向作为 USB HID 传给 Windows。已观察到 Windows 收到方向变化，桌面自动旋转仍待实机验证。
- **WinGPU 和 D3D11**：包含 GPU 上下文回收、虚拟显示模式和 D3D11 用户态驱动改动。D3D11 硬件创建设备已通过测试，长时间稳定性仍待验证。
- **drm2kgsl**：收录每个 GPU 上下文使用 4 GiB 虚拟地址空间的相关配置和渲染器源码。

[源码基线与授权说明](droidvm/README.md) · [补丁目录](droidvm/patches) · [EDID 编译脚本](droidvm/build-crosvm-edid.sh)
