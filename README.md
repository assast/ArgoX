# 【ArgoX】 = Argo + Xray

中文 | [English](README_EN.md)

* * *

# 目录

- [更新信息](README.md#更新信息)
- [项目特点](README.md#项目特点)
- [交互式运行脚本](README.md#交互式运行脚本)
- [无交互极速安装](README.md#无交互极速安装)
- [Argo Json 的获取](README.md#argo-json-的获取)
- [Argo Token 的获取](README.md#argo-token-的获取)
- [使用 Cloudflare API 自动创建 Argo](README.md#使用-cloudflare-api-自动创建-argo)
- [各种场景下 xray outbound 和 routing 模板的说明](README.md#各种场景下-xray-outbound-和-routing-模板的说明)
- [主体目录文件及说明](README.md#主体目录文件及说明)
- [感谢赞助商](README.md#感谢赞助商)
- [免责声明](README.md#免责声明)

* * *
## 更新信息
2026.12.05 v2.0.33 优选地址输入更友好：输错（如误输入中文）不再直接终止脚本，而是提示格式要求并让你重新输入，连续 8 次非法才会退出；安装时如果只选了一个直连协议（例如只装 SOCKS5），端口提示改为直接询问该协议端口，直接回车使用默认 `55023`，WARP 端口自动顺延；内部重解析补上 IPv6 方括号，自定义 `[IPv6]:端口` 不会再被判格式错误

2026.12.02 v2.0.29 服务守护支持 Alpine：没有 systemd 时改用 OpenRC 常驻服务（`/etc/init.d/argox-watchdog` + 循环检查脚本），检查间隔同样可选 1/5/10/30/60 分钟，菜单第 16 项在 Alpine 上也会显示；非 systemd 也非 OpenRC 的环境仍会提示不支持

2026.12.02 v2.0.28 WARP 保活间隔由 30s 调整为 25s（`WARP_KEEPALIVE`，默认值同步调整），降低 NAT / Cloudflare 边缘映射被判空闲、进而导致 WARP 隧道静默失效的概率；保活只能缓解，真出现“节点能连但流量不通”仍需重启 Xray

2026.12.02 v2.0.27 协议菜单精简：交互式安装与 `argox -r` 只显示 **VLESS + WS**、**SOCKS5 Direct** 两种协议，其余协议保留完整实现但不再出现在选择列表（`argox.sh` 中 `SELECTABLE_PROTOCOLS='em'`，置空可恢复全部）；隐藏协议仍可在 `config.conf` 里按字母直接指定

2026.12.02 v2.0.26 端口分段：VLESS + WS / VMess + WS / Trojan + WS / Shadowsocks + WS / VLESS + XHTTP CDN 只监听 `127.0.0.1`，本地端口改为自动分配（默认从 20000 起），不再占用起始端口段；起始端口只分给直连协议，因此「VLESS + WS + SOCKS5」组合下 SOCKS5 直接使用默认 55023。`argox -d` 改起始端口时只平移直连端口，内部端口与新范围冲突时会自动迁移

2026.12.02 v2.0.25 新增 SOCKS5 Direct 协议（`m`）：公网端口 + 用户名/密码认证（用户名固定 `argox`，密码复用 UUID），支持原生与 WARP 双出口；安装时可勾选，也可用 `argox -r` 随时增删，节点信息输出 Clash / Shadowrocket / v2rayN / Throne / sing-box 的 socks5 链接

2026.12.02 v2.0.24 WARP endpoint 改为按主机能力选择：有可用 IPv6 出口时用官方域名 `engage.cloudflareclient.com:2408`（交给 Cloudflare 调度），纯 IPv4 主机回落 IP 字面量。背景：Xray 解析 peer 域名时不看 `domainStrategy`，只要 DNS 有 AAAA 就一定走 IPv6，纯 IPv4 主机会 `sendto: network is unreachable`，WARP 节点全挂；v2.0.22 一律锁 IP 过于粗暴，这里改为按能力分流

2026.12.02 v2.0.23 1. 修复 unit 加固逻辑的副作用：无变化时不再重写 `/etc/systemd/system/{argo,xray}.service`，避免每次运行 `argox` 都刷新 mtime、让 systemd 一直提示 “unit file changed on disk, run daemon-reload”；2. 域名 endpoint 迁移改用默认 anycast IP（`162.159.192.1:2408`），候选池里存在不回包的地址，随机挑选可能换到坏端点

2026.12.02 v2.0.22 修复纯 IPv4 主机上 WARP 节点全部不可用：`warpEndpoint` 强制使用 IP 字面量。原因是从候选池兜底选到了 `engage.cloudflareclient.com:2408`，Xray 会把它解析成 AAAA（IPv6），机器没有 IPv6 路由时 wireguard 握手包直接发不出去（`sendto: network is unreachable`），表现为直连节点正常、WARP 节点全挂；已装环境运行任意 `argox` 命令会自动把域名 endpoint 换成 IP 并重写 outbound

2026.12.02 v2.0.21 1. 修复 Argo/Xray 崩溃几次后不再自动拉起：`StartLimitIntervalSec` / `StartLimitBurst` 归位到 `[Unit]` 段（写在 `[Service]` 里部分 systemd 版本会忽略，触发默认启动限速后服务进入 `failed` 且不再重启），已装环境运行任意 `argox` 命令自动迁移；2. 更换隧道/协议/升级二进制时改为只 `stop` 不 `disable`，避免中途 Ctrl+C 或报错退出后服务停留在停用状态，重启机器也不自启；3. 新增菜单第 16 项「服务守护 (watchdog)」，用 systemd timer 定时检查 argo/xray，可选 1 / 5 / 10 / 30 / 60 分钟检查间隔，只拉起"已启用但没在跑"的服务（尊重 `argox -a` 的主动停用），卸载时自动移除

2026.07.26 v2.0.20 一键本地 socks 探测直连/WARP 出口（菜单第 10 项 / `argox -s`；改完 IP 优先后也可立即探测）

2026.07.25 v2.0.19 真正的 IPv6/IPv4 优先改回 `UseIPv6v4` / `UseIPv4v6`（`dialerProxy` 下 Happy Eyeballs 无效，会表现为 IPv4 only）

2026.07.25 v2.0.18 直连/WARP 的 IPv6 优先改用 Happy Eyeballs 连接级回落，修复 WARP 选 IPv6 后节点不通

2026.07.25 v2.0.17 直连与 WARP 出站 IP 优先策略可分开设置（菜单 / `argox -i`）

2026.07.25 v2.0.16 出站 IP 改为软优先（IPv6/IPv4 可回落），修复切 IPv6 后直连与 WARP 节点均不通

2026.07.25 v2.0.15 菜单 / `argox -i` 可切换出站 IP 优先：自动 / IPv4 优先 / IPv6 优先（写入 `custom` 并重写 `outbound.json`）

2026.07.24 v2.0.14 1. 查看节点时多轮自动拉起 Argo/Xray，并输出失败诊断；2. 服务起不来时仍从本地配置生成节点信息（不再只显示缓存）；3. Try 隧道先确保 Nginx 在跑

2026.07.24 v2.0.13 1. Argo/Xray systemd 改为 `Restart=always` 并取消启动限速，崩溃后自动拉起；2. 查看节点信息时自动启动未运行服务，无需再按 y；3. 启动失败时回退显示缓存节点信息；4. 已安装环境自动迁移 unit 配置

2026.07.14 v2.0.12 尽量换到不同 WARP 出口 IP：扩大 Endpoint 候选池、`argox -p` 支持随机换端点、`argox -w` 多轮「重注册+轮换 Endpoint」并探测出口 IP（`WARP_REREG_TRIES` 可调，默认 3）

2026.07.14 v2.0.11 WARP 操作拆分：`argox -p` 更换 Endpoint（轻）；`argox -w` 重新注册账号（重）

2026.07.14 v2.0.10 菜单 / `argox -w` 支持重新注册 free WARP 账号并刷新出口 IP；修复 `WARP_FORCE_REREG=1` 对已有独立账号不生效的问题

2026.07.13 v2.0.9 每台 VPS 自动注册独立 free WARP 账号；endpoint 优先使用 IP；MTU 默认 1200 改善 CDN+WARP 双跳稳定性；已安装环境自动从公共账号迁移

2026.07.13 v2.0.8 每个协议同时生成 2 个节点：原生出口 IP + 套 WARP 出口 IP（服务端 inboundTag 分流）

2026.06.04 v2.0.7 1. 使用 Throne 替代 Nekobox 进行客户端输出; 2. 独立生成 v2rayN 配置; 3. 安全升级：移除 insecure=true，启用 TLS 证书指纹校验

2026.04.21 v2.0.6 1. 保持 CDN 下的 XHTTP 继续走 Nginx 反代链路，并由 Nginx 负责基于路径的分流; 2. 增加适配 Clash Mihomo 的 XHTTP 客户端输出，在固定隧道下覆盖 HTTP/1.1 CDN 与 HTTP/3 Direct

2026.04.18 v2.0.5 1. 将 CDN 下的 XHTTP 从 Nginx 反代链路移出，改为由 cloudflared ingress 直接转发到本地 Xray inbound; 2. 增加适配 Clash Mihomo 的 XHTTP 客户端输出，同时覆盖 HTTP/2 CDN 与 HTTP/3 Direct

<details>
    <summary>历史更新 history（点击即可展开或收起）</summary>
<br>

>2026.04.11 v2.0.4 1. 优选地址支持非 443 端口（IPv4 / IPv6 / 域名）; 2. 移除安装前 UFW 强制校验，inactive 自动回退 iptables; 3. 优选地址 / 带宽 / 端口跳跃修改不再重启 xray
>
>2026.04.10 v2.0.3 1. 自动检测 UFW 并切换规则管理方式; 2. [argox -d] 支持修改起始端口并自动同步防火墙; 3. 新增 Hysteria2 带宽配置入口
>
>2026.04.04 v2.0.2 新增 Trojan Direct 和 Shadowsocks 2022 Direct，并在更换 TLS 域名时同步重新生成自签证书
>
>2026.04.01 v2.0.1 新增使用 CDN 的 VLESS/XHTTP 和 XHTTP HTTP/3 直连支持
>
>2026.03.30 v2.0.0 将 ArgoX 重构为模块化协议架构，新增 Hysteria2 和 VLESS/XHTTP 支持，实现协议的自定义安装与管理
>
>2025.12.15 v1.6.13 Argo 隧道新增通过 API 创建 --- 自动完成：创建隧道 > DNS 配置 > 回源设置。感谢热心网友 [zmlu] 提供的方法: https://raw.githubusercontent.com/zmlu/sba/main/tunnel.sh
>
>2025.12.09 v1.6.12 极速安装模式：新增一键安装功能，所有参数自动填充，简化部署流程。中文用户使用 `-l` 或 `-L`，英文用户使用 `-k` 或 `-K`，大小写均支持，操作更灵活
>
>2025.11.08 v1.6.11 在 AI 帮助下，完善主流客户端 shadowsocks + v2ray-plugin 的设置与 URI
>
>2025.09.01 v1.6.10 1. 适配 xray 25.8.31 reality 公私钥生成方式; 2. 更换 Github 代理
>
>2025.04.26 v1.6.9 新增使用 [argox -d] 在线更换 CDN 功能
>
>2025.04.25 v1.6.8 1. 更改 GitHub 代理; 2. 处理 CentOS 防火墙端口管理; 3. 优化代码
>
>2025.04.21 v1.6.7 在 Alpine 系统中使用 OpenRC 取代兼容 Python3 的 systemctl 实现
>
>2024.12.24 v1.6.6 根据 lmc999 的检测解锁脚本，重构了检测 chatGPT 方法
>
>2024.5.20 v1.6.5 1. 添加 Github 加速 CDN; 2. 去掉订阅模板2
>
>2024.3.26 v1.6.4 感谢 UUb 兄弟的官改编译，依赖 jq, qrencode 从 apt 安装改为下载二进制文件，缩减安装时间约15秒，贯彻项目轻量化的定位，尽最大可能安装最少的系统依赖
>
>2024.3.24 v1.6.3 1. 适配 CentOS 7,8,9; 2. 去掉默认的 Github 加速网
>
>2024.3.13 v1.6.2 1. 在线订阅改为可选项，如不需要，不安装 nginx 和 qrcode; 2. 如自身支持解锁 chatGPT，则使用原生 IP，否则使用 warp 链式代理解锁
>
>2024.3.10 v1.6.1 1. 为保护节点数据安全，在 api 转订阅时，使用虚假信息; 2. 自适应以上的客户端，https://\<argo tunnel url\>/\<uuid\>/\<auto | auto2\>
>
>2024.3.2 v1.6 1. 增加 V2rayN / Throne / Clash / sing-box / Shadowrocket 订阅，https://\<argo tunnel url\>/\<uuid\>/\<base64 | clash | sing-box-pc | sing-box-phone | proxies | qr\>， 所有订阅的索引: https://\<argo tunnel url\>/\<uuid\>/，需要重新安装; 2. 自适应以上的客户端，https://\<argo tunnel url\>/\<uuid\>/\<auto | auto2\>
>
>2024.2.6 V1.5 Argo 运行的协议使用默认值，而不是 http2。默认值为 auto，将自动配置 quic 协议。如果 cloudflared 无法建立 UDP 连接，它将回落到使用 http2 协议。
>
>2023.10.25 V1.4 1. 支持 Reality-Vison and Reality-gRPC，两个均为直连方案; 2. 临时隧道通过 API 查动态域名; 3. 安装后，增加 [argox] 的快捷运行方式; 4. 输出 Sing-box Client 的配置
>
>2023.10.16 V1.3 1. 支持 Alpine; 2. 菜单中增加 sing-box 内存占用显示; 3. 去掉使用 warp 回国的选项
>
>2023.10.11 V1.2 1. 增加禁止归国选项; 2. 增加线上收录的若干优质 cdn 3. 使用 Warp IPv6 访问 chatGPT
>
>2023.6.23 V1.1 为了更好的在各种情景下分流，把 `config.json` 拆分为 `inbound.json` 和 `outbound.json`
>
>2023.4.13 1.0 正式版
>
>2023.3.11 beta6 1. 用户可以通过配套的功能网轻松获取固定域名隧道的 json, https://fscarmen.cloudflare.now.cc;  2. 改掉敏感路径名; 3. 下载增加 CDN
>
>2023.3.4 beta5 1. 把对所有的网络地址监听改为只对 Argo 隧道作定向监听，以增加安全性; 2. Argo 隧道支持双栈
>
>2023.3.2 beta4 把对所有的网络地址监听改为只对 Argo 隧道作定向监听，以增加安全性
>
>2023.2.24 beta3 1. 简化转换 Argo 隧道的方法; 2. 全局用 wget 替代 cURL
>
>2023.2.17 beta2 1.极速安装模式，[-f] 后带参数文件路径；2.安装后，支持三种argo隧道随意切换；3.随时同步Argo 和 Xray到最新版本；4.优化代码，达到提速的目的。
>
>2023.2.16 beta1 Argo + Xray for vps

</details>


## 项目特点:

* 在 VPS 中部署 Xray，采用的方案为 Argo + Xray + Reality / Hysteria2 / Argo + Xray + WebSocket + TLS / XHTTP / 直连 TLS；
* 正常用 CF 是访问机房回源，Argo 则是每次创建两个反向链接到两个就近机房，然后回源是通过源服务器就近机房回源，其中用户访问机房到源服务器连接的就近机房之间是 CF 自己的黑盒线路；
* 使用 CloudFlare 的 Argo 隧道，使用 TLS 加密通信，可以将应用程序流量安全地传输到 Cloudflare 网络，提高了应用程序的安全性和可靠性。此外，Argo Tunnel 也可以防止 IP 泄露和 DDoS 攻击等网络威胁；
* Argo 是内网穿透的隧道，既 Xray 的 inbound 不对外暴露端口增加安全性，也不用做伪装网浪费资源，还支持 Cloudflare 的全部端口，不会死守 443 被封，同时服务端输出 Argo Ws 数据流，大大简化数据处理流程，提高响应，tls 由 cf 提供，避免多重 tls；
* Argo 隧道既支持临时隧道，又支持通过 Token 或者 cloudflared Cli 方式申请的固定域名，直接优选 + 隧道，不需要申请域名证书，并可以在安装后随时转换；
* **安装时可按需多选协议**：内置 12 种协议实现（VLESS + Reality Vision、Hysteria2、VLESS + Reality gRPC、VLESS + WS、VMess + WS、Trojan + WS、Shadowsocks + WS、VLESS + XHTTP、VLESS + XHTTP Direct、Trojan Direct、Shadowsocks 2022 Direct、SOCKS5 Direct），交互菜单默认只显示 **VLESS + WS** 与 **SOCKS5 Direct**，其余协议隐藏；安装后支持随时增删协议（`argox -r`）；
* Hysteria2、VLESS + XHTTP Direct、Trojan Direct 使用自签证书直连；更换 TLS 域名时会自动同步重新生成自签证书；
* Nginx 作为 WS/XHTTP 协议的统一对外分流入口，Reality、Hysteria2、Trojan Direct、Shadowsocks 2022 Direct、SOCKS5 Direct 与 XHTTP Direct 可按各自模式直连，架构简洁；
* WS/XHTTP 入站只监听 `127.0.0.1`，本地端口自动分配，不占用对外起始端口段；起始端口只分配给 Reality / Hysteria2 / Trojan Direct / Shadowsocks / SOCKS5 等直连协议，安装时不再为 WS 协议填写端口；
* 内置 warp 链式代理解锁 chatGPT；选择任一协议时会同时生成 **原生出口** 与 **套 WARP 出口** 两个节点（节点名带 `-warp` 后缀）；安装时自动注册独立 free WARP 账号并持久化，重启后出口 IP 通常不变；需要尝试换出口时可用 `argox -p` 换 Endpoint（轻，支持随机）或 `argox -w` 多轮重注册并轮换 Endpoint（重，默认最多 3 轮并探测出口 IP）；
* 节点信息输出到 V2rayN / Clash Meta / 小火箭 / Throne / Sing-box (SFI, SFA, SFM)，订阅自动适配客户端，一个订阅 url 走天下；
* 极速安装，即可交互式安装，也可像 docker compose 一样的非交互式安装，提前把所有的参数放到一个配置文件，全程不到 5 秒。


## 交互式运行脚本

```
bash <(wget -qO- https://raw.githubusercontent.com/assast/ArgoX/main/argox.sh)
```

  | 参数 | 说明 |
  | ------ | ------ |
  | 无参数 | 交互式菜单 |
  | -c / -C | 强制使用中文 |
  | -e / -E | 强制使用英文 |
  | -k / -K | 极速安装（英文）|
  | -l / -L | 极速安装（中文）|
  | -n / -N | 查看节点信息 |
  | -t / -T | 更换 Argo 隧道 |
  | -d / -D | 更换优选域名 / SNI / 节点信息 |
  | -r / -R | 增加 / 删除协议 |
  | -p / -P | 更换 WARP Endpoint（轻，不换账号；选 0 随机） |
  | -w / -W | 重新注册 WARP 账号（重；多轮重注册+轮换 Endpoint，尽量换出口） |
  | -u / -U | 卸载 |
  | -v / -V | 同步最新版本 |
  | -b / -B | BBR 加速（内置，无需换内核）/ 内核升级 / DD |
  | -a / -A | 开启 / 关闭 Argo |
  | -x / -X | 开启 / 关闭 Xray |
  | -f / -F | 非交互安装，后接参数文件路径 |


## 无交互极速安装

### 中文
```
bash <(wget -qO- https://raw.githubusercontent.com/assast/ArgoX/main/argox.sh) -l
```

### 英文
```
bash <(wget -qO- https://raw.githubusercontent.com/assast/ArgoX/main/argox.sh) -k
```


## Argo Json 的获取

用户可以通过 Cloudflare Json 生成网轻松获取: https://fscarmen.cloudflare.now.cc

![image](https://user-images.githubusercontent.com/62703343/224388718-6adf22d0-01d3-46a0-8063-bc0a2210795f.png)

如想手动，可以参考，以 Debian 为例，需要用到的命令，[Deron Cheng - CloudFlare Argo Tunnel 试用](https://zhengweidong.com/try-cloudflare-argo-tunnel)


## Argo Token 的获取

详细教程: [群晖套件：Cloudflare Tunnel 内网穿透中文教程 支持DSM6、7](https://imnks.com/5984.html)

<img width="1409" alt="image" src="https://user-images.githubusercontent.com/92626977/218253461-c079cddd-3f4c-4278-a109-95229f1eb299.png">

<img width="1619" alt="image" src="https://user-images.githubusercontent.com/92626977/218253838-aa73b63d-1e8a-430e-b601-0b88730d03b0.png">

<img width="1155" alt="image" src="https://user-images.githubusercontent.com/92626977/218253971-60f11bbf-9de9-4082-9e46-12cd2aad79a1.png">


## 使用 Cloudflare API 自动创建 Argo

1. 访问 https://dash.cloudflare.com/profile/api-tokens
2. API 令牌 > 创建令牌 > 创建自定义令牌
3. 添加以下权限:
   - 帐户 > Cloudflare One连接器: Cloudflared > 编辑
   - 区域 > DNS > 编辑
4. 账户资源 > 包括 > 所需账户
5. 区域资源 > 包括 > 特定区域 > 所需域名

<img width="1366" height="646" alt="image" src="https://github.com/user-attachments/assets/207bfee1-583d-4a28-acfc-1041555ecf35" />


## 各种场景下 xray outbound 和 routing 模板的说明

* 域名分类中包含的各具体域名: https://github.com/v2fly/domain-list-community/blob/master/data
* Routing 路由说明: https://www.v2fly.org/config/routing.html
* 修改 `/etc/argox/outbound.json`，注意: 请先备份好原 `outbound.json` 文件，修改的 json 做到 https://www.json.cn/ 查看格式
* 修改后运行 `systemctl restart xray; sleep 1; systemctl is-active xray` ，反显 active 即生效，如为 failed 即为失败，请检查配置文件格式

| 说明 | 模板示例 |
| --- | ------ |
| chatGPT 使用链式 warp 代理，不需要本地安装 warp，其余流量走 vps 默认的网络出口 | [warp](https://gitlab.com/fscarmen/warp#通过-warp-解锁-chatgpt-的方法) |
| 指定流量走本机指定的网络接口，对于双栈能区分 IPv4 或 IPv6，其余流量走 vps 默认的网络出口 | [interface](https://gitlab.com/fscarmen/warp#指定网站分流到-interface-的-xray-配置模板适用于-warp-client-warp-和-warp-warp-go-非全局) |
| 指定流量走本机指定的socks5代理，对于双栈能区分 IPv4 或 IPv6，其余流量走 vps 默认的网络出口 | [socks5](https://gitlab.com/fscarmen/warp#指定网站分流到-socks5-的-xray-配置模板-适用于-warp-client-proxy-和-wireproxy) |


## 主体目录文件及说明

```
/etc/argox                    # 项目主体目录
├── subscribe                 # 订阅文件目录
│   ├── v2rayn                # V2rayN 订阅文件
│   ├── throne                # Throne 订阅文件
│   ├── clash                 # Clash 订阅文件
│   ├── proxies               # Clash proxy provider 订阅文件
│   ├── shadowrocket          # Shadowrocket 订阅文件
│   └── sing-box              # SFI / SFA / SFM 订阅文件
├── cert                      # 自签证书目录
│   ├── cert.pem              # 证书文件
│   └── private.key           # 私钥文件
├── cloudflared               # argo tunnel 主程序
├── custom                    # 用户自定义持久化配置文件（serverIp / cdn / language 等）
├── geoip.dat                 # 用于根据 IP 地址来进行地理位置策略或访问控制
├── geosite.dat               # 用于基于域名或网站分类来进行访问控制、内容过滤或安全策略
├── inbound.json              # 按已选协议动态生成的入站配置文件
├── list                      # 节点信息列表
├── nginx.conf                # Nginx 配置文件（安装 WS/XHTTP 协议或启用订阅功能时生成）
├── outbound.json             # 出站和路由：*-warp 入站走 WARP，其余 direct；OpenAI 域名规则优先
├── xray                      # xray 主程序
├── ax.sh                     # 快捷方式脚本文件
├── jq                        # 命令行 JSON 处理器
└── qrencode                  # QR 码编码二进制文件
```


## 感谢赞助商

### 感谢 vps.town 对本项目的支持和赞助

<a href="https://vps.town" align="left">
  <img src="https://vps.town/static/images/sponsor.png" alt="Sponsor" width="30%">
</a>

体验 VPS.Town 的速度、稳定性和安全性一体化云计算解决方案 - 专为推动您的业务创新而设计。

#### ✨ 服务优势

* 安全的记忆。您值得信赖的伙伴

* 坚如磐石的数据中心。高枕无忧


## 免责声明:
* 本程序仅供学习了解, 非盈利目的，请于下载后 24 小时内删除, 不得用作任何商业用途, 文字、数据及图片均有所属版权, 如转载须注明来源。
* 使用本程序必循遵守部署免责声明。使用本程序必循遵守部署服务器所在地、所在国家和用户所在国家的法律法规, 程序作者不对使用者任何不当行为负责。