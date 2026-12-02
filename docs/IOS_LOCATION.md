# 可选：Windows 上测试 iPhone 系统位置

这部分与 Tailscale/VPS 完全独立。它使用
[`pymobiledevice3`](https://github.com/doronz88/pymobiledevice3) 官方 CLI，通过
iOS developer service 临时设置系统位置。

## 先理解边界

- 它不是 VPN，不改变公网 IP。
- 它不改变 Apple 账户地区、SIM、时区或语言。
- 只有已获定位权限的 App 才能读取位置。
- App 可以识别或拒绝模拟定位。
- 定位会话依赖电脑与手机之间的 developer service；使用后要主动恢复真实位置。
- 只用于开发、测试和个人演示，并遵守 App 与服务条款。

## 前置条件

- Windows 10/11 与 Python 3.12；
- 从 Apple 官方渠道安装 Apple Devices，或安装包含 Apple Mobile Device Support 的
  iTunes；
- iPhone 通过 USB 连接、解锁并信任电脑；
- iPhone 已开启 Developer Mode（设置 → 隐私与安全性 → Developer Mode）；
- iOS 17.4+ 最适合默认 userspace tunnel。旧版支持情况以 pymobiledevice3 官方文档为准。

## 安装

在仓库根目录的 PowerShell 中运行：

```powershell
.\windows\Setup-iPhoneLocation.ps1
```

脚本会在仓库的 `.venv` 中从 PyPI 安装已验证版本，不会把 pymobiledevice3 源码或
二进制提交进本仓库。

## 开始定位测试

坐标使用十进制度数，由使用者自己确认：

```powershell
.\windows\Start-iPhoneLocation.ps1 `
  -Latitude 40.690008 `
  -Longitude -74.045843 `
  -Name "Liberty Island"
```

保持窗口打开。先在 Apple Maps 验收，再测试真正需要的 App。

## 恢复真实位置

结束启动窗口后，再运行：

```powershell
.\windows\Restore-RealLocation.ps1
```

如果清除失败，保持手机解锁和 USB 连接后重试。仍未恢复时，停止相关命令、断开
USB 并重启 iPhone，然后重新检查 Apple Maps。

## 依赖与许可证

pymobiledevice3 使用 GPL-3.0-or-later。本仓库通过命令行调用它，并未复制或修改其
源码。安装、升级与兼容性问题请优先查阅其
[官方文档](https://doronz88.github.io/pymobiledevice3/)。
