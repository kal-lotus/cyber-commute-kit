# 给部署 Agent 的执行说明

你正在部署一个个人 VPS Exit Node 和仅经 SSH 隧道访问的远程浏览器。
先完整阅读本文件、`README.md` 与 `SECURITY.md`，再执行任何命令。

## 0. 不可越过的边界

- 不索要、回显、保存或提交密码、私钥、验证码、OAuth code、Cookie、auth key。
- 不把 VNC/noVNC、Chrome DevTools 或管理面板开放到公网。
- 不擅自修改 SSH 认证方式。只有在新密钥连接已独立验证、用户明确同意且有回滚
  路径时，才讨论关闭密码登录。
- 不自动完成 Tailscale、Apple、Google、Claude 等账号登录；停下来让用户操作。
- 不承诺匿名、不可追踪或规避风控。
- 不把真实 VPS IP、邮箱、设备名、tailnet 名称或定位坐标提交到 Git。
- 不碰同一 VPS 上与本项目无关的容器、服务、数据库和防火墙规则。

## 1. 先向用户确认

只询问下面这些非秘密信息：

1. VPS 主机名或 IP（仅用于本次部署，不写入仓库）。
2. SSH 用户名。
3. VPS 是否为 Ubuntu 22.04/24.04 x86-64，内存是否至少约 4 GB。
4. 本机是否为 Windows 10/11，是否已能通过 SSH 密钥无交互登录。
5. 是否启用可选 iPhone 定位测试；默认不启用。

让用户在自己的终端验证：

```powershell
ssh -o BatchMode=yes 用户名@VPS地址 "echo key-login-ok"
```

未成功时先帮助用户建立密钥登录，不要继续自动部署。

## 2. 记录只读基线

在 VPS 上读取并向用户概括，不要把输出写进仓库：

```bash
uname -a
cat /etc/os-release
free -h
df -h /
sudo ss -ltnup
sudo ufw status verbose || true
systemctl --failed --no-pager
```

若 `15901` 或 `16081` 已被其他服务使用，停止并让用户选择其他端口；不要覆盖。

## 3. 上传并安装服务器组件

从仓库根目录执行，临时目录名称可变，但不要覆盖远端已有目录：

```powershell
scp -r .\server 用户名@VPS地址:/tmp/cyber-commute-server
ssh 用户名@VPS地址 "sudo CYBER_ADMIN_USER=用户名 bash /tmp/cyber-commute-server/install.sh"
```

安装脚本应完成后再继续。失败时读取明确错误，不要用 `curl | sh` 之外的随机修复脚本。

## 4. Tailscale 登录与 Exit Node 批准

在用户可见的 VPS 终端运行：

```bash
sudo tailscale up
```

把官方登录 URL 交给用户本人打开。登录完成后运行：

```bash
sudo tailscale set --advertise-exit-node
```

让用户进入 Tailscale 管理后台，在该设备的 Route settings 中勾选
`Use as exit node`。如果 tailnet 使用自定义 ACL/grants，确认允许
`autogroup:internet`；不要擅自放宽其他 ACL。

## 5. 验收服务器

```bash
sudo bash /tmp/cyber-commute-server/verify.sh
```

必须确认：

- `net.ipv4.ip_forward=1` 与 IPv6 forwarding 已开启；
- Tailscale 正在广播 `0.0.0.0/0` 和 `::/0`；
- 浏览器服务默认未常驻；
- 启动浏览器后，`15901`、`16081` 仅监听 loopback；
- Fail2ban 与 vnStat active；
- 云防火墙/UFW 没有开放 VNC/noVNC 端口。

## 6. 配置 Windows 启动器

不要把 VPS 信息硬编码进脚本。让用户用参数启动：

```powershell
.\windows\Open-CyberBrowser.ps1 -VpsHost "VPS地址" -SshUser "用户名"
```

首次启动时观察：

1. SSH 隧道建立成功；
2. 本机打开 `http://127.0.0.1:16081/vnc.html?...`；
3. 远程画面出现 Chrome；
4. VPS 上 `ss -ltn` 仍没有公网 VNC/noVNC 监听。

登录网站、输入验证码或授权时，把控制权交还用户。

## 7. 验收 Exit Node

让用户在 iPhone 的 Tailscale 中选择新 Exit Node，再在 Safari 打开：

```text
https://api.ipify.org
```

它应等于 VPS 公网 IP。随后可用 IP leak 检查页观察 DNS/WebRTC，但要解释：
看到 VPS IP 说明出口生效，不等于匿名，也不代表 GPS、时区和账号地区已经改变。

## 8. 可选 iPhone 定位测试

仅在用户明确选择后，完整阅读 `docs/IOS_LOCATION.md`。先运行：

```powershell
.\windows\Setup-iPhoneLocation.ps1
```

坐标必须由用户提供或确认。启动前提醒用户：保持手机解锁、USB 连接、已信任电脑，
并准备好恢复脚本。任何 App 都可能识别模拟定位；没有定位权限的 App 仍读不到定位。

## 9. 最终交付

最终报告只包含：

- 完成了哪些模块；
- 哪些人工批准仍未完成；
- Exit Node 和 loopback 监听验收结果；
- 如何打开、关闭和回滚。

不得把登录 URL、IP、邮箱、设备名、token、Cookie 或验证码写入报告文件或 Git。
