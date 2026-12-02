# 架构与边界

## 三条彼此独立的路径

```text
手机/电脑 ── Tailscale 加密隧道 ──> VPS Exit Node ──> Internet

本机浏览器 ── HTTP 到 127.0.0.1 ── SSH 隧道 ──> noVNC ──> VPS Chrome ──> Internet

Windows ── USB developer service ──> iPhone 临时模拟 GPS
```

第一条改变设备的网络出口；第二条让网页真正运行在 VPS；第三条只改变 iPhone
提供给已获定位权限 App 的系统位置。它们互不替代。

## 为什么 VPS 浏览器仍要独立 Profile

同一公网 IP 不会让两个浏览器变成同一设备。网站还可能看到 Cookie、登录历史、
User-Agent、语言、时区、屏幕尺寸和其他浏览器特征。VPS Chrome 使用单独的 Linux
用户与 Profile，是为了隔离网页状态，不是为了伪装成手机。

需要测试另一个网站账号时，继续在 VPS Chrome 内新建 Chrome Profile 或使用访客
模式，不要在同一个 Profile 中反复登出、登录多个账号。

## 哪些东西不会自动变化

- Apple/Google/网站账户注册地区；
- SIM 与手机号归属地；
- 系统时区、语言和区域格式；
- 付款方式及账单地址；
- 已经存在的网站 Cookie 和历史风控记录；
- 设备硬件和浏览器指纹。

## IP 地理位置不是 GPS

IP 定位来自第三方数据库，结果可能落在机房城市、运营商注册地址甚至错误城市。
换 VPS 前应先索取测试 IP，在多个数据库中检查。即便 IP 与 GPS 指向同一城市，
也不能保证某个网站接受或信任该环境。
