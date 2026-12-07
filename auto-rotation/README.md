# DroidVM 自动旋转

- `crosvm-hid-orientation-180.patch` 基于 crosvm `cc1f08c`，对应本地提交 `56e1ab8`。在已有 HID 传感器及 BAR2 启动显示改动的源码树中应用。
- `wingpu-1285-rotation.patch` 基于 WinGPU `27d651a`，包含 1285 所用的显示接管和单屏旋转改动。它把旋转角度经 VirtIO GPU 传给支持 DroidVM 旋转扩展的 crosvm。
- `build-droidvm-four-way-rotation.sh` 在已有旋转联动的 Android 源码树应用四方向窗口修复并编译 ARM64 APK。可传入当前 APK 以复用其底层组件。

在对应源码根目录运行 `git apply --check <补丁路径>` 后再应用。Android 版可在 WSL 中运行 `bash build-droidvm-four-way-rotation.sh <源码目录> <输出.apk> <当前.apk>`。

实测已观察到 Windows 自动切换横竖屏，DroidVM 收到四个角度。部分持机方向曾出现倒置，四方向与触控仍需配套复测。
