# DroidVM 功能补丁

## 功能说明

- **电池与时间同步**：把 Android 的电量、充电状态和可用的电池容量数据传给虚拟机，通过 ACPI 电池与电源设备供 Windows 读取。固件 RTC 同步宿主时间。
- **虚拟机固件**：包含 ARM64 Gunyah 的 TPM、UEFI 安全启动、PCIe ECAM 和 SMBIOS 改动。CPU 与主板型号根据宿主信息填充，虚拟机机箱类型报告为笔记本。
- **Windows ARM64 安装向导**：使用用户提供的 WinPE 和 Windows ISO 创建虚拟磁盘并部署系统，可选驱动包。驱动注入和手机上的首次启动仍待验证。
- **显示与触控**：同步 Windows 的显示尺寸和方向到 Android 显示界面，更新窗口内触控区域。GPU 单屏时按实际配置的扫描输出数上报，修复 Windows 显示器列表为空或显示「显示器 -1」。EDID 补充频率范围、最大像素时钟和序列号。
- **方向传感器**：把手机加速度和方向作为 USB HID 传给 Windows。已实测 Windows 自动切换横竖屏，Android 收到四个旋转角度。部分持机方向曾出现画面倒置，180° 传感器校正仍待配套复测。 [自动旋转源码与编译说明](auto-rotation/README.md)
- **WinGPU 和 D3D11**：包含 GPU 上下文回收、虚拟显示模式和 D3D11 用户态驱动改动。D3D11 硬件创建设备已通过测试，长时间稳定性仍待验证。
- **双 USB 摄像头与 VPU**：支持在同一虚拟机里配置两路 UVC 摄像头，源码也包含 virtio-media 的 V4L2 硬件编解码接入。
- **drm2kgsl**：收录每个 GPU 上下文使用 4 GiB 虚拟地址空间的相关配置和渲染器源码。

[源码基线与授权说明](droidvm/README.md) · [补丁目录](droidvm/patches) · [EDID 编译脚本](droidvm/build-crosvm-edid.sh)

## GPU 单屏启动与显示接管

在 Gunyah 伪非保护模式下，启动 shim 接收 GPU BAR2 帧缓冲，EDK2 用它提供 UEFI 启动画面，并在绑定 GOP 后开启 VirtIO GPU 的 PCI 内存解码，供 Windows 显卡驱动接管。

已在 Windows ARM64 虚拟机上冷启动验证。关闭独立 FB 后，Windows 只枚举到一块 `CrosvmDisplay`，VirtIO GPU 正常启动，Code 43 消失。WinGPU 读到的启动显示宽度为 2376，扫描输出数为 1。

2026-12-07 在 VM 2 复测时，启用「GPU 启动帧缓冲」，crosvm 以 `pci-bar-size=4294967296` 启动。EDK2 串口确认 PCI 内存解码开启成功，BAR2 为 4 GiB。Windows Boot Manager 正常加载，手机画面从 UEFI 显示到 Windows 登录页，crosvm 也记录到 DRM/KGSL 扫描输出接管。

[固定 GPU PCI BAR 为 4 GiB 的 daemon 补丁](gpu-boot-handoff/droidvm-fix-gpu-pci-bar-4g.patch)会在现有传递 `pci-bar-size` 的 GPU 模式下统一传入 4 GiB。上面的实机验证使用已有的 4 GiB 配置，daemon 补丁本身仍待构建和部署验证。

crosvm 和 EDK2 需配套使用。源码、基线要求和 WSL 构建说明见 [GPU 启动显示目录](gpu-boot-handoff/README.md)，也可直接查看 [并行编译脚本](gpu-boot-handoff/build-droidvm-bar2.sh)。

## 双 UVC 摄像头改动说明

一个 VM 里可以出现两台模拟 USB 摄像头（UVC 1.1 / MJPEG），彼此独立：各自一个采集线程、
各自一个 host camera（后置 0 / 前置 1），Windows 免驱识别为两台 USB Video Device。

### crosvm

* `devices/src/usb/backend/uvc_backend/camera.rs`
  * `CAMERA_SLOTS = 2`；`LATEST_FRAME` / `FRAME_SEQ` / `STREAM_WANTED` / `LAST_ACTIVITY`
    由单例改为按槽位的数组；
  * `take_latest_frame` / `store_frame` / `clear_frame` / `set_streaming` /
    `touch_activity` / `streaming_wanted` 增加 `camera_slot`；
  * `start_capture(slot, requested)` / `spawn_camera(slot, requested)` /
    `stream_once(slot, …)`；线程名 `uvc-camera-N`，首帧转储 `frame1-N.jpg`；
  * 摄像头选择：`""` 按槽位取第 N 台，`back`/`front`，字面 id，纯数字下标。
* `devices/src/usb/backend/uvc_backend/uvc_device.rs`
  * `UvcDevice` 增加 `camera_slot`；`new()` / `attach_virtual_camera()` 接收 slot 与 camera id；
  * `handle_control` / `handle_class_request` / `handle_bulk_in` 传入 slot（三者都是无 `self`
    的关联函数）。
* `devices/src/usb/backend/uvc_backend/descriptors.rs`
  * `pub const fn device_descriptor(slot) -> [u8; 18]`，`bcdDevice = 1.<slot>`，两台设备描述符不同。
* `devices/src/usb/backend/device_provider.rs`
  * `attach_virtual_camera()` 按列表逐台创建；
  * `uvc_camera_index_list()` 取值顺序：`--uvc-camera`（`set_uvc_cameras` 写入的 `OnceLock`）
    → `/data/local/tmp/droidvm-uvc-cameras`（每行一个）→ 默认 `["0"]`。
* `src/crosvm/cmdline.rs`
  * 新增 `--uvc-camera <ID>`（可重复），在原有 media 配置块里交给 `device_provider`。

### app

* `PeripheralType.VIRTIO_CAMERA` 由不可用改为可用，类型名改为「USB 摄像头（UVC）」，
  红字「功能待实现」随之消失（`tv_peripheral_unavailable` 由 `isAvailable()` 控制）。
* `CrosvmBackendInstance.buildPeripheralCommand()` 每个摄像头外设输出一条
  `--uvc-camera <id>`；未指定主机摄像头时传该行序号（0、1…），
  所以两个默认行会落到两台不同摄像头上。
* 字符串：en `USB camera (UVC)`、zh-rCN `USB 摄像头（UVC）`、zh-rTW `USB 攝影機（UVC）`。

### 已验证

* 两台摄像头各自打开成功：`camera 0 → "0"`、`camera 1 → "1"`（`/data/local/tmp/camprobe.log`）。
* 手工回退方式（不经 app）：`printf '0\n1\n' > /data/local/tmp/droidvm-uvc-cameras`。

## DroidVM feature sources

Snapshot of the sources changed for the virtual USB camera, the TPM/Secure Boot
firmware support and the VPU (V4L2) passthrough hook.

### crosvm

#### Virtual UVC camera (`devices/src/usb/backend/uvc_backend/`)
* `uvc_backend` is a USB Video Class 1.1 MJPEG camera fed by the phone's Camera2
  stack, attached to crosvm's xHCI emulation (`device_provider.rs`,
  `xhci/device_slot.rs` register it alongside the FIDO/host backends).
* `descriptors.rs` - device/configuration descriptors: 1080p/720p/VGA frame
  descriptors, 30 and 60 fps intervals, bulk IN endpoint in streaming alternate
  setting 0 (Windows `usbvideo` rolls back `SET_INTERFACE(1)` on this backend, so
  the endpoint has to live in alt 0), optional SuperSpeed layout, and
  `MAX_PAYLOAD_TRANSFER_SIZE` used for the probe/commit payload size.
* `uvc_device.rs` - control request handling (UVC probe/commit, class specific
  descriptors, BOS), bulk IN delivery of the newest frame, status endpoint.
* `camera.rs` - Camera2/NDK bridge: opens the camera on demand, streams into an
  `AImageReader` (HAL JPEG when available, YUV otherwise), strips the EXIF
  payload, keeps only the newest frame and releases the camera as soon as the
  guest stops streaming. Camera selection and frame-rate cap can be overridden
  with `/data/local/tmp/droidvm-uvc-camera` and `.../droidvm-uvc-fps`.
* `jpeg.rs` - software MJPEG encoder (YUV420 -> baseline JPEG) used when the HAL
  JPEG path is unavailable, plus the EXIF stripping helper.
* `mediacodec.rs` - optional MediaCodec JPEG encoder attempt (this device has no
  hardware JPEG encoder, so it falls back to the HAL path).

#### VPU passthrough (`src/crosvm/cmdline.rs`)
* `cfg.v4l2_proxy` already exists in crosvm (virtio-media V4L2 passthrough).
  This fork additionally reads `/data/local/tmp/droidvm-vpu` and appends the
  path listed there, so the app can expose a hardware codec node
  (`/dev/video32`, Qualcomm msm_vidc) to the guest without changing its crosvm
  command line. Empty/absent file keeps the old behaviour.

#### aarch64 (`aarch64/src/lib.rs`)
* TPM TIS window placed at 0x7000 (`AARCH64_TIS_TPM_ADDR`) so it matches the
  Oct-18 firmware; the CPPC mailbox device was removed because its 0x8000 page
  collides with the TIS window.

### edk2 GunyahPkg

* `Drivers/DroidVMTpmAcpiDxe` - reads the `google,goldfish-tpm` device tree node,
  installs an SSDT with `_HID/_CID = "MSFT0101"`, the TIS `_CRS` window and the
  PPI `_DSM` methods, and publishes a TPM 2.0 ACPI table (revision 4,
  StartMethod = TIS).
* `Drivers/GunyahSecureBootVars` - publishes `SecureBoot`/`SetupMode` from the
  `droidvm,secureboot` device tree node and appends the db authority
  measurement into PCR7 (EV_EFI_VARIABLE_AUTHORITY). Both variables are written
  as non-volatile so they exist before `Tcg2Dxe` measures PCR7, and the driver
  is ordered before `Tcg2Dxe` in the FV for the same reason.
* `GunyahKernel.dsc` / `GunyahFvMain.fdf.inc` - TCG2 stack (Tcg2Dxe,
  Tpm2DeviceLibDTpm, DxeTcg2PhysicalPresenceLib, HashLibTpm2), TPM base address
  PCD, battery driver and the Secure Boot variable driver.
