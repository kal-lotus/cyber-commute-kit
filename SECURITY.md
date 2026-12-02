# Security notes

## 必须保持的安全条件

1. VPS 使用普通 sudo 用户和 SSH 密钥；禁止把私钥复制进仓库。
2. `15901` 与 `16081` 只能监听 `127.0.0.1`/`::1`。
3. 云防火墙与 UFW 不开放 VNC/noVNC 端口。
4. Chrome Profile、日志、截图、验证码、Cookie 与 OAuth code 不提交 Git。
5. 网站登录与多因素认证由用户本人完成。
6. 系统与浏览器持续安装安全更新。

## 威胁模型

本项目主要防止：

- 把无密码 noVNC/VNC 暴露给公网；
- 浏览器以 root 身份运行；
- 远程浏览器长期空闲常驻；
- SSH 暴力尝试没有任何自动限制；
- 把真实主机信息和凭据硬编码进分享脚本。

本项目不防止：

- VPS 提供商、Tailscale 控制平面或目标网站按各自权限观察元数据；
- 恶意网站、钓鱼页面、浏览器零日漏洞；
- 用户主动泄露验证码、Cookie 或私钥；
- 网站通过多种信号关联账号或设备；
- 第三方 IP 地理数据库标注错误。

## SSH 加固

安装脚本故意不自动关闭密码或 root 登录，因为在密钥尚未验证时修改 SSH 可能导致
永久锁定。推荐在**独立新连接**验证密钥登录后，再由管理员完成：

```text
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
PubkeyAuthentication yes
MaxAuthTries 3
LoginGraceTime 30
```

每次修改前备份配置，运行 `sudo sshd -t`，重载后立刻用第二条 SSH 连接验收；
原连接保持打开直到验收完成。

## 报告安全问题

公开仓库发布后，请通过 GitHub Security Advisory 私下报告可导致公网暴露、权限提升
或凭据泄露的问题；不要在公开 issue 中粘贴真实 IP、日志、Cookie 或密钥。
