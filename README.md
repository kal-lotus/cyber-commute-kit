# Cyber Commute Kit｜赛博通勤工具箱

把一台 Ubuntu VPS 变成两样东西：

1. **Tailscale Exit Node**：让手机或电脑按需使用 VPS 的公网出口。
2. **VPS 内置浏览器**：Chrome 真正在 VPS 上运行，本机只通过 SSH 隧道查看和操作画面。

另附一个完全可选的 Windows + iPhone 定位测试流程。它使用
[`pymobiledevice3`](https://github.com/doronz88/pymobiledevice3) 的官方 CLI，
不安装手机 VPN、证书或描述文件。

> 这不是“完全隐身”工具，也不会替你绕过网站规则。IP、GPS、时区、账号地区、
> 浏览器指纹和 Cookie 是不同信号；本项目只明确改变它实际配置的那一层。

## 最省事的使用方式

把这个仓库交给你信任的本机 coding agent，让它完整阅读
[`AGENT_SETUP.md`](AGENT_SETUP.md)，然后告诉它：

> 按 AGENT_SETUP.md 帮我部署。任何登录、验证码、授权和云控制台确认都停下来让我亲自完成。

agent 会先询问 VPS 地址、SSH 用户名和需要启用的模块。不要把 SSH 私钥、密码、
Tailscale auth key、验证码或网站 Cookie 发进聊天。

## 手动路线

### A. 部署 VPS

当前公开版面向：

- Ubuntu 22.04 / 24.04 LTS
- x86-64 VPS，建议至少 2 vCPU / 4 GB RAM
- 已配置 SSH **密钥登录**的普通 sudo 用户
- Windows 10/11 本机

将 `server/` 上传到 VPS 后执行：

```bash
sudo CYBER_ADMIN_USER="$USER" bash server/install.sh
```

脚本会安装 Ubuntu 官方图形组件、Google Chrome、Tailscale、Fail2ban 和 vnStat，
但不会替你登录 Tailscale，也不会公开 VNC/noVNC 端口。

随后按屏幕提示：

```bash
sudo tailscale up
sudo tailscale set --advertise-exit-node
sudo bash server/verify.sh
```

再到 Tailscale 管理后台批准这台机器作为 Exit Node。

### B. 打开 VPS 浏览器

在 Windows PowerShell 中：

```powershell
.\windows\Open-CyberBrowser.ps1 -VpsHost "你的VPS地址" -SshUser "ubuntu"
```

浏览器会在 VPS 上按需启动，默认 45 分钟后自动停止。本机只访问
`127.0.0.1` 上的 SSH 转发端口；**不要**在云防火墙或 UFW 中开放
`15901`、`16081`。

关闭时运行：

```powershell
.\windows\Close-CyberBrowser.ps1 -VpsHost "你的VPS地址" -SshUser "ubuntu"
```

### C. 让手机使用 Exit Node

在 iPhone 安装 Tailscale、登录同一个 tailnet，然后在 Exit Node 列表选择 VPS。
访问 `https://api.ipify.org`，应显示 VPS 的公网 IP。

可选的 iPhone 定位测试见 [`docs/IOS_LOCATION.md`](docs/IOS_LOCATION.md)。

## 它会改变什么

| 项目 | Exit Node | VPS 浏览器 | iPhone 定位测试 |
|---|---:|---:|---:|
| 网站看到的公网 IP | 是 | 是 | 否 |
| 网页实际运行设备 | 否 | 是，运行在 VPS | 否 |
| 手机系统 GPS | 否 | 否 | 是，临时 |
| Apple/Google 账号地区 | 否 | 否 | 否 |
| 系统时区与语言 | 否 | 否 | 否 |
| 浏览器 Cookie/指纹 | 否 | 使用独立 VPS Profile | 否 |

更多边界见 [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)。

## 安全设计

- noVNC 与 VNC 只监听 `127.0.0.1`，仅通过 SSH 隧道访问。
- Chrome 使用独立的低权限 Linux 用户和独立 Profile。
- 不使用 `--no-sandbox`，不开放 Chrome 调试端口。
- 浏览器按需启动并自动停止。
- 安装脚本不修改 SSH 登录方式，不会擅自关闭密码登录而把你锁在门外。
- Fail2ban、vnStat 与验收脚本用于基础防护和流量观察。

完整说明见 [`SECURITY.md`](SECURITY.md)。

## 官方参考

- [Tailscale：配置 Exit Node](https://tailscale.com/docs/features/exit-nodes/how-to/setup)
- [Tailscale：Linux 安装](https://tailscale.com/docs/install/linux)
- [Google Chrome：Linux 安装与系统要求](https://support.google.com/chrome/answer/95346)
- [pymobiledevice3：官方仓库](https://github.com/doronz88/pymobiledevice3)

## 项目状态与许可

这是由 Kally × Lotus 完成语法、安全边界与隐私审计的首个公开版。

本项目采用 [MIT License](LICENSE) 开源。欢迎学习、使用、修改与分享；
转载或再分发时请保留原版权声明与许可证文本。
