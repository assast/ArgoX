#!/usr/bin/env bash

# 当前脚本版本号
VERSION='2.0.34 (2026.12.19)'

# Github 反代加速代理
GITHUB_PROXY=('https://hub.glowp.xyz/' 'https://proxy.vvvv.ee/')

# 协议列表和对应的节点标签，顺序必须一一对应
PROTOCOL_LIST=("VLESS + Reality Vision" "Hysteria2" "VLESS + Reality gRPC" "VLESS + WS" "VMess + WS" "Trojan + WS" "Shadowsocks + WS" "VLESS + XHTTP HTTP/1.1 CDN" "VLESS + XHTTP HTTP/3 Direct" "Trojan Direct" "Shadowsocks 2022 Direct" "SOCKS5 Direct")
NODE_TAG=(     "reality-vision"         "hysteria2" "reality-grpc"         "vless-ws"   "vmess-ws"   "trojan-ws"   "ss-ws"            "xhttp-h1.1-cdn"             "xhttp-h3-direct"             "trojan-direct" "ss2022-direct"        "socks5-direct")

# 交互菜单中开放的协议（字母），其余协议实现保留但不在安装/新增列表中显示
# 留空表示全部开放；e = VLESS + WS，m = SOCKS5 Direct
SELECTABLE_PROTOCOLS='em'

# 端口范围限制
MIN_PORT=100
MAX_PORT=65520
MIN_HOPPING_PORT=10000
MAX_HOPPING_PORT=65535

# 各变量默认值
WS_PATH_DEFAULT='argox'
# SOCKS5 固定用户名，密码复用 UUID（修改 UUID 时同步更新）
SOCKS5_USER='argox'
WORK_DIR='/etc/argox'
TEMP_DIR='/tmp/argox'
CUSTOM_FILE="$WORK_DIR/custom"
FIREWALL_STATE_DIR="${WORK_DIR}/firewall"
SERVICE_FIREWALL_STATE_FILE="${FIREWALL_STATE_DIR}/service_ports.list"
TLS_SERVER='addons.mozilla.org'
START_PORT_DEFAULT='55023'  # 直连协议对外端口起始值
NGINX_PORT_DEFAULT='8001'   # Nginx 默认端口，可交互修改
# WS/XHTTP-CDN 只监听 127.0.0.1，由 Nginx 反代，不占用对外起始端口段
INTERNAL_PORT_BASE_DEFAULT='20000'
CDN_DOMAIN=("skk.moe" "ip.sb" "time.is" "cfip.xxxxxxxx.tk" "bestcf.top" "cdn.2020111.xyz" "xn--b6gac.eu.org" "cf.090227.xyz")
SUBSCRIBE_TEMPLATE="https://raw.githubusercontent.com/fscarmen/client_template/main"
DEFAULT_XRAY_VERSION='26.2.6'

# WARP WireGuard 默认参数（独立账号注册；公共 key 仅作注册失败回退）
WARP_PEER_PUBLIC_KEY='bmXOC+F1FxEMF9dyiK2H5/1SUtzH0JuVo51h2wPfgyo='
WARP_SHARED_SECRET_KEY='YFYOAdbw1bKTHlNNi+aEjBM3BO7unuFC5rOkMRAz9XY='
WARP_SHARED_RESERVED='78,135,76'
WARP_SHARED_ADDR_V4='172.16.0.2/32'
WARP_SHARED_ADDR_V6='2606:4700:110:8a36:df92:102a:9602:fa18/128'
WARP_MTU_DEFAULT=1200
WARP_KEEPALIVE_DEFAULT=25
WARP_ENDPOINT_DEFAULT='162.159.192.1:2408'
# 重新注册时最多尝试轮数（每轮：新账号 + 不同 Endpoint），尽量拿到不同出口 IP
WARP_REREG_TRIES_DEFAULT=3
# Cloudflare WARP Anycast 候选（IP 优先；同 IP 不同端口也可能落到不同 PoP）
WARP_ENDPOINT_CANDIDATES=(
  '162.159.192.1:2408'
  '162.159.193.1:2408'
  '162.159.195.1:2408'
  '162.159.192.2:2408'
  '162.159.193.2:2408'
  '162.159.195.2:2408'
  '162.159.192.3:2408'
  '162.159.193.3:2408'
  '188.114.96.1:2408'
  '188.114.97.1:2408'
  '188.114.98.1:2408'
  '188.114.99.1:2408'
  '162.159.192.1:500'
  '162.159.192.1:1701'
  '162.159.192.1:4500'
  '162.159.193.1:500'
  '162.159.193.1:1701'
  '162.159.193.1:4500'
)

export DEBIAN_FRONTEND=noninteractive

cleanup_temp() {
  rm -rf "$TEMP_DIR"
}

trap cleanup_temp EXIT
trap 'cleanup_temp; echo -e '\''\n'\''; exit 1' INT QUIT TERM

mkdir -p "$TEMP_DIR"

E[0]="Language:\n 1. English (default) \n 2. 简体中文"
C[0]="${E[0]}"
E[1]="v2.0.34: cloudflared disables auto-update in token/config modes; OpenRC watchdog uses restart so crashed argo/xray is recovered"
C[1]="v2.0.34: cloudflared 在 token/json 模式下禁用自动更新；OpenRC watchdog 改用 restart，可拉起 crashed 状态的 argo/xray"
E[2]="Project to create Argo tunnels and Xray specifically for VPS, detailed:[https://github.com/fscarmen/argox]\n Features:\n\t • Allows the creation of Argo tunnels via Token, Json and ad hoc methods. User can easily obtain the json at https://fscarmen.cloudflare.now.cc .\n\t • Extremely fast installation method, saving users time.\n\t • Support system: Ubuntu, Debian, CentOS, Alpine and Arch Linux 3.\n\t • Support architecture: AMD,ARM and s390x\n"
C[2]="本项目专为 VPS 添加 Argo 隧道及 Xray,详细说明: [https://github.com/fscarmen/argox]\n 脚本特点:\n\t • 允许通过 Token, Json 及 临时方式来创建 Argo 隧道,用户通过以下网站轻松获取 json: https://fscarmen.cloudflare.now.cc\n\t • 极速安装方式,大大节省用户时间\n\t • 智能判断操作系统: Ubuntu 、Debian 、CentOS 、Alpine 和 Arch Linux,请务必选择 LTS 系统\n\t • 支持硬件结构类型: AMD 和 ARM\n"
E[3]="Input errors up to 5 times.The script is aborted."
C[3]="输入错误达5次,脚本退出"
E[4]="UUID should be 36 characters, please re-enter (\${a} times remaining)"
C[4]="UUID 应为36位字符,请重新输入 (剩余\${a}次)"
E[5]="The script supports Debian, Ubuntu, CentOS, Alpine, Armbian or Arch systems only. Feedback: [https://github.com/fscarmen/argox/issues]"
C[5]="本脚本只支持 Debian、Ubuntu、CentOS、Alpine、Armbian 或 Arch 系统，问题反馈:[https://github.com/fscarmen/argox/issues]"
E[6]="Port Hopping range (current: \${_val}) [leave blank to disable]"
C[6]="端口跳跃范围 (当前：\${_val}) [留空则禁用]"
E[7]="Install dependence-list:"
C[7]="安装依赖列表:"
E[8]="All dependencies already exist and do not need to be installed additionally."
C[8]="所有依赖已存在，不需要额外安装"
E[9]="To upgrade, press [y]. No upgrade by default:"
C[9]="升级请按 [y]，默认不升级:"
E[10]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }Please enter Argo Domain (Default is temporary domain if left blank):"
C[10]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }请输入 Argo 域名 (如果没有，可以跳过以使用 Argo 临时域名):"
E[11]="Please enter Argo Token, Argo Json or Cloudflare API\n\n [*] Token: Visit https://dash.cloudflare.com/ , Zero Trust > Networks > Connectors > Create a tunnel > Select Cloudflared\n\n [*] Json: Users can easily obtain it through the following website: https://fscarmen.cloudflare.now.cc\n\n [*] Cloudflare API: Visit https://dash.cloudflare.com/profile/api-tokens > Create Token > Create Custom Token > Add the following permissions:\n - Account > Cloudflare One Connectors: cloudflared > Edit\n - Zone > DNS > Edit\n\n - Account Resources: Include > Required Account\n - Zone Resources: Include > Specific zone > Argo Root Domain"
C[11]="请输入 Argo Token, Argo Json 或者 Cloudflare API\n\n [*] Token: 访问 https://dash.cloudflare.com/ ，Zero Trust > 网络 > 连接器 > 创建隧道 > 选择 Cloudflared\n\n [*] Json: 用户通过以下网站轻松获取: https://fscarmen.cloudflare.now.cc\n\n [*] Cloudflare API: 访问 https://dash.cloudflare.com/profile/api-tokens > 创建令牌 > 创建自定义令牌 > 添加以下权限:\n - 帐户 > Cloudflare One连接器: Cloudflared > 编辑\n - 区域 > DNS > 编辑\n\n - 帐户资源: 包括 > 所需账户\n - 区域资源: 包括 > 特定区域 > 所需域名"
E[12]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }Please enter Xray UUID (Default is \${UUID_DEFAULT}):"
C[12]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }请输入 Xray UUID (默认为 \${UUID_DEFAULT}):"
E[13]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }Please enter Xray WS Path (Default is \${WS_PATH_DEFAULT}):"
C[13]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }请输入 Xray WS 路径 (默认为 \${WS_PATH_DEFAULT}):"
E[14]="Xray WS Path only allow uppercase and lowercase letters, numeric characters, hyphens, underscores, dots and @, please re-enter (\${a} times remaining):"
C[14]="Xray WS 路径只允许英文大小写、数字、连字符、下划线、点和@字符，请重新输入 (剩余\${a}次):"
E[15]="ArgoX script has not been installed yet."
C[15]="ArgoX 脚本还没有安装"
E[16]="ArgoX is completely uninstalled."
C[16]="ArgoX 已彻底卸载"
E[17]="Version"
C[17]="脚本版本"
E[18]="New features"
C[18]="功能新增"
E[19]="System infomation"
C[19]="系统信息"
E[20]="Operating System"
C[20]="当前操作系统"
E[21]="Kernel"
C[21]="内核"
E[22]="Architecture"
C[22]="处理器架构"
E[23]="Virtualization"
C[23]="虚拟化"
E[24]="Choose:"
C[24]="请选择:"
E[25]="Curren architecture \$(uname -m) is not supported. Feedback: [https://github.com/fscarmen/argox/issues]"
C[25]="当前架构 \$(uname -m) 暂不支持,问题反馈:[https://github.com/fscarmen/argox/issues]"
E[26]="Not install"
C[26]="未安装"
E[27]="close"
C[27]="关闭"
E[28]="open"
C[28]="开启"
E[29]="View links (argox -n)"
C[29]="查看节点信息 (argox -n)"
E[30]="Change the Argo tunnel (argox -t)"
C[30]="更换 Argo 隧道 (argox -t)"
E[31]="Sync Argo and Xray to the latest version (argox -v)"
C[31]="同步 Argo 和 Xray 至最新版本 (argox -v)"
E[32]="BBR acceleration / kernel upgrade / DD system (argox -b)"
C[32]="BBR 加速、内核升级、DD 脚本 (argox -b)"
E[33]="Uninstall (argox -u)"
C[33]="卸载 (argox -u)"
E[34]="Install ArgoX script (argo + xray)"
C[34]="安装 ArgoX 脚本 (argo + xray)"
E[35]="Exit"
C[35]="退出"
E[36]="Please enter the correct number"
C[36]="请输入正确数字"
E[37]="successful"
C[37]="成功"
E[38]="failed"
C[38]="失败"
E[39]="ArgoX is not installed."
C[39]="ArgoX 未安装"
E[40]="Argo tunnel is: \${ARGO_TYPE}\\\n The domain is: \${ARGO_DOMAIN}"
C[40]="Argo 隧道类型为: \${ARGO_TYPE}\\\n 域名是: \${ARGO_DOMAIN}"
E[41]="Argo tunnel type:\n 1. Try (VLESS + XHTTP not supported)\n 2. Token or Json"
C[41]="Argo 隧道类型:\n 1. Try（不支持 VLESS + XHTTP）\n 2. Token 或者 Json"
E[42]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }Please select or enter the preferred address (domain / IPv4 / [IPv6], optional :port), the default is \${CDN_DOMAIN[0]}:"
C[42]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }请选择或者填入优选地址（域名 / IPv4 / [IPv6]，可选 :端口），默认为 \${CDN_DOMAIN[0]}:"
E[43]="\${APP} local version: \${LOCAL}.\\\t The newest version: \${ONLINE}"
C[43]="\${APP} 本地版本: \${LOCAL}.\\\t 最新版本: \${ONLINE}"
E[44]="No upgrade required."
C[44]="不需要升级"
E[45]="Argo authentication message does not match the rules, neither Token nor Json, script exits. Feedback:[https://github.com/fscarmen/argox/issues]"
C[45]="Argo 认证信息不符合规则，既不是 Token，也是不是 Json，脚本退出，问题反馈:[https://github.com/fscarmen/argox/issues]"
E[46]="Connect"
C[46]="连接"
E[47]="The script must be run as root, you can enter sudo -i and then download and run again. Feedback:[https://github.com/fscarmen/argox/issues]"
C[47]="必须以root方式运行脚本，可以输入 sudo -i 后重新下载运行，问题反馈:[https://github.com/fscarmen/argox/issues]"
E[48]="Downloading the latest version \${APP} failed, script exits. Feedback:[https://github.com/fscarmen/argox/issues]"
C[48]="下载最新版本 \${APP} 失败，脚本退出，问题反馈:[https://github.com/fscarmen/argox/issues]"
E[49]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }Please enter the node name. (Default is \${NODE_NAME_DEFAULT}):"
C[49]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }请输入节点名称 (默认为 \${NODE_NAME_DEFAULT}):"
E[50]="\${APP[*]} services are not running. Auto-starting..."
C[50]="\${APP[*]} 服务未开启，正在自动启动..."
E[51]="Install Sing-box multi-protocol scripts [https://github.com/fscarmen/sing-box]"
C[51]="安装 Sing-box 协议全家桶脚本 [https://github.com/fscarmen/sing-box]"
E[52]="Memory Usage"
C[52]="内存占用"
E[53]="The xray service is detected to be installed. Script exits."
C[53]="检测到已安装 xray 服务，脚本退出!"
E[54]="Warp / warp-go was detected to be running. Please enter the correct server IP:"
C[54]="检测到 warp / warp-go 正在运行，请输入确认的服务器 IP:"
E[55]="The script runs today: \${TODAY}. Total: \${TOTAL}"
C[55]="脚本当天运行次数: \${TODAY}，累计运行次数: \${TOTAL}"
E[56]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }Please enter the starting port for direct-connect protocols. Must be \${MIN_PORT}-\${MAX_PORT}, need \${NUM} consecutive free ports (WS/XHTTP local ports are auto-assigned; Default: \${START_PORT_DEFAULT}):"
C[56]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }请输入直连协议的起始端口，必须是 \${MIN_PORT}-\${MAX_PORT}，需要 \${NUM} 个连续空闲端口（WS/XHTTP 本地端口自动分配，默认为 \${START_PORT_DEFAULT}):"
E[57]="Install sba scripts (argo + sing-box) [https://github.com/fscarmen/sba]"
C[57]="安装 sba 脚本 (argo + sing-box) [https://github.com/fscarmen/sba]"
E[58]="No server ip, script exits. Feedback:[https://github.com/fscarmen/sing-box/issues]"
C[58]="没有 server ip，脚本退出，问题反馈:[https://github.com/fscarmen/sing-box/issues]"
E[59]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }Please enter VPS IP (Default is: \${SERVER_IP_DEFAULT}):"
C[59]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }请输入 VPS IP (默认为: \${SERVER_IP_DEFAULT}):"
E[60]="Please enter new value (press Enter to skip):"
C[60]="请输入新值 (回车跳过):"
E[61]="Port already in use:"
C[61]="端口已被占用:"
E[62]="Create shortcut [ argox ] successfully."
C[62]="创建快捷 [ argox ] 指令成功!"
E[63]="The full template can be found at:\n https://github.com/chika0801/sing-box-examples/tree/main/Tun"
C[63]="完整模板可参照:\n https://github.com/chika0801/sing-box-examples/tree/main/Tun"
E[64]="subscribe"
C[64]="订阅"
E[65]="To uninstall Nginx press [y], it is not uninstalled by default:"
C[65]="如要卸载 Nginx 请按 [y]，默认不卸载:"
E[66]="Adaptive Clash / V2rayN / NekoBox / ShadowRocket / SFI / SFA / SFM Clients"
C[66]="自适应 Clash / V2rayN / NekoBox / ShadowRocket / SFI / SFA / SFM 客户端"
E[67]="not set"
C[67]="未设置"
E[68]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }Nginx is used for subscription, QR code output, and WS/XHTTP protocol proxying. Please enter the port number, must be \${MIN_PORT}-\${MAX_PORT} (Default: \${NGINX_PORT_DEFAULT}):"
C[68]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }Nginx 用于订阅输出、二维码生成以及 WS/XHTTP 协议的反代分流，请输入端口号，必须是 \${MIN_PORT}-\${MAX_PORT}(默认为 \${NGINX_PORT_DEFAULT}):"
E[69]="Set SElinux: enforcing --> disabled"
C[69]="设置 SElinux: enforcing --> disabled"
E[70]="ArgoX is not installed and cannot change the CDN."
C[70]="ArgoX 未安装，不能更换 CDN"
E[71]="Current CDN is: \${CDN_NOW}"
C[71]="当前 CDN 为: \${CDN_NOW}"
E[72]="Please select or enter a new preferred address (domain / IPv4 / [IPv6], optional :port; press Enter to keep the current one):"
C[72]="请选择或输入新的优选地址（域名 / IPv4 / [IPv6]，可选 :端口；回车保持当前值）:"
E[73]="CDN has been changed from \${CDN_NOW} to \${CDN_NEW}"
C[73]="CDN 已从 \${CDN_NOW} 更改为 \${CDN_NEW}"
E[74]="Unable to access api.github.com. This may be due to IP restrictions (HTTP/1.1 403 Rate Limit Exceeded). Please try again later"
C[74]="无法访问 api.github.com，可能是由于 IP 限制导致的（HTTP/1.1 403 Rate Limit Exceeded），请稍后重试"
E[75]=""
C[75]=""
E[76]="Change preferred domain / SNI (Reality & Hysteria2 TLS) / node info (argox -d)"
C[76]="更换优选域名 / SNI（Reality 和 Hysteria2 TLS 共用）/ 节点信息 (argox -d)"
E[77]="Quick install mode (argox -k)"
C[77]="极速安装模式 (argox -l)"
E[78]="Using Cloudflare API to create Tunnel and handle DNS config..."
C[78]="使用 Cloudflare API 创建 Tunnel 和处理 DNS 配置..."
E[79]="Found existing tunnel with the same name. Tunnel ID: \$EXISTING_TUNNEL_ID. Status: \$EXISTING_TUNNEL_STATUS. Overwrite? [y/N] (default y):"
C[79]="发现同名隧道已创建，隧道 ID: \$EXISTING_TUNNEL_ID，状态: \$EXISTING_TUNNEL_STATUS。是否覆盖? [y/N] (默认为 y):"
E[80]="Continue with quick fast tunnel"
C[80]="使用临时隧道继续"
E[81]="Invalid access token. Please roll at https://dash.cloudflare.com/profile/api-tokens to re-generate."
C[81]="Token 访问令牌无效。请在 https://dash.cloudflare.com/profile/api-tokens 轮转，以重新获取"
E[82]="Network request URL structure is wrong. Missing Zone ID"
C[82]="网络请求地址（URL）结构不对，缺少 Zone ID"
E[83]="Token zone resource failed. The tunnel root domain and the authorized domain of the token are inconsistent. Please go to https://dash.cloudflare.com/profile/api-tokens to re-authorize."
C[83]="Token 区域资源获取失败，隧道的根域名和 Token 授权的域名不一致，请到 https://dash.cloudflare.com/profile/api-tokens 检查"
E[84]="API execution failed. Response: \$RESPONSE"
C[84]="执行 API 失败，返回: \$RESPONSE"
E[85]="API does not have enough permissions. Please check at https://dash.cloudflare.com/profile/api-tokens\n\n [*] Token: Visit https://dash.cloudflare.com/ , Zero Trust > Networks > Connectors > Create a tunnel > Select Cloudflared\n\n [*] Json: Users can easily obtain it through the following website: https://fscarmen.cloudflare.now.cc\n\n [*] Cloudflare API: Visit https://dash.cloudflare.com/profile/api-tokens > Create Token > Create Custom Token > Add the following permissions:\n - Account > Cloudflare One Connectors: cloudflared > Edit\n - Zone > DNS > Edit\n\n - Account Resources: Include > Required Account\n - Zone Resources: Include > Specific zone > Argo Root Domain"
C[85]="API 没有足够权限，请在 https://dash.cloudflare.com/profile/api-tokens 检查 Token 权限配置\n\n [*] Token: 访问 https://dash.cloudflare.com/ ，Zero Trust > 网络 > 连接器 > 创建隧道 > 选择 Cloudflared\n\n [*] Json: 用户通过以下网站轻松获取: https://fscarmen.cloudflare.now.cc\n\n [*] Cloudflare API: 访问 https://dash.cloudflare.com/profile/api-tokens > 创建令牌 > 创建自定义令牌 > 添加以下权限:\n - 帐户 > Cloudflare One连接器: Cloudflared > 编辑\n - 区域 > DNS > 编辑\n\n - 帐户资源: 包括 > 所需账户\n - 区域资源: 包括 > 特定区域 > 所需域名"
E[86]="Please enter [Token, Json, API] value:"
C[86]="请输入 [Token, Json, API] 的值:"
E[87]="(\${STEP_NUM}/\${TOTAL_STEPS:-?}) Select protocols to install (e.g. \${SELECTABLE_PROTOCOLS:-bdf}). a = all, empty = e VLESS + WS (default):"
C[87]="(\${STEP_NUM}/\${TOTAL_STEPS:-?}) 选择要安装的协议（如 \${SELECTABLE_PROTOCOLS:-bdf}），a = 全部，回车默认 e (VLESS + WS):"
E[88]="Installed protocols."
C[88]="已安装的协议"
E[89]="Please select protocols to remove (multiple allowed, Enter to skip):"
C[89]="请选择需要删除的协议（可多选，回车跳过）:"
E[90]="Uninstalled protocols."
C[90]="未安装的协议"
E[91]="Please select protocols to add (multiple allowed, Enter to skip):"
C[91]="请选择需要增加的协议（可多选，回车跳过）:"
E[92]="Confirm all protocols for reloading."
C[92]="确认重装的所有协议"
E[93]="Press [n] if there is an error, other keys to continue:"
C[93]="如有错误请按 [n]，其他键继续:"
E[94]="No protocols left. Use [ argox -u ] to uninstall all."
C[94]="没有协议剩下，如确定请重新执行 [ argox -u ] 卸载所有"
E[95]="Add / Remove protocols (argox -r)"
C[95]="增加 / 删除协议 (argox -r)"
E[96]="Keep protocols"
C[96]="保留协议"
E[97]="Add protocols"
C[97]="新增协议"
E[98]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }Please enter the Reality privateKey, skip to generate randomly (Default is random):"
C[98]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }请输入 Reality 的密钥(privateKey)，跳过则随机生成 (默认为随机生成):"
E[99]="Invalid Reality privateKey, generating randomly..."
C[99]="Reality 私钥无效，随机生成中..."
E[100]=" a. all"
C[100]=" a. 全部"
E[101]="${PROTOCOL_LIST[7]} (Temporary tunnel NOT supported)"
C[101]="${PROTOCOL_LIST[7]}（临时隧道不支持）"
E[102]="Cannot get quicktunnel domain."
C[102]="获取临时隧道域名失败"
E[103]="No change was made."
C[103]="未做任何修改"
E[104]="Port Hopping: ISPs sometimes block or throttle persistent UDP on a single port. Port hopping works around this by forwarding a range of ports to the Hysteria2 listen port via iptables NAT.\n Tip1: Recommended ~1000 ports, min: \$MIN_HOPPING_PORT, max: \$MAX_HOPPING_PORT.\n Tip2: NAT machines have very few open ports (20-30); use with caution.\n Leave blank to disable."
C[104]="端口跳跃介绍：运营商有时会阻断或限速单个 UDP 端口的持续连接，端口跳跃通过 iptables NAT 将端口段转发到 Hysteria2 监听端口来解决这个问题。\n Tip1: 推荐约 1000 个端口，最小值：\$MIN_HOPPING_PORT，最大值：\$MAX_HOPPING_PORT。\n Tip2: NAT 机器可开放端口很少（20-30 个），请谨慎使用。\n 留空则禁用该功能。"
E[105]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }Enter port range for Hysteria2 port hopping (e.g. 50000:51000). Leave blank to disable:"
C[105]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }请输入 Hysteria2 端口跳跃范围（如 50000:51000），留空禁用:"
E[106]="Please select what to modify:"
C[106]="请选择修改项目:"
E[107]="Preferred address (current: \${_val})"
C[107]="优选地址 (当前：\${_val})"
E[108]="SNI / TLS domain (current: \${_val}) [Reality & Hysteria2]"
C[108]="SNI / TLS 域名 (当前：\${_val}) [Reality 和 Hysteria2 共用]"
E[109]="Node name (current: \${_val})"
C[109]="节点名称 (当前：\${_val})"
E[110]="UUID / Password (current: \${_val})"
C[110]="UUID / 密码 (当前：\${_val})"
E[111]="Server IP (current: \${_val})"
C[111]="服务器 IP (当前：\${_val})"
E[112]="Invalid IP address format"
C[112]="IP 地址格式错误"
E[113]="(VLESS + XHTTP not supported)"
C[113]="（不支持 VLESS + XHTTP）"
E[114]="Port range out of bounds. Start must be \${MIN_HOPPING_PORT}–\${MAX_HOPPING_PORT}, end must be \${MIN_HOPPING_PORT}–\${MAX_HOPPING_PORT}, and start < end."
C[114]="端口范围超界。起始端口必须在 \${MIN_HOPPING_PORT}–\${MAX_HOPPING_PORT} 之间，结束端口同理，且起始 < 结束。"
E[115]="UFW was detected. Firewall rules will be managed by UFW, and iptables / netfilter-persistent will not be installed."
C[115]="检测到 UFW。防火墙规则将由 UFW 管理，不再安装 iptables / netfilter-persistent"
E[116]="UFW is not active. Firewall rules were written, but you should manually enable UFW to make sure the policy is applied."
C[116]="UFW 未处于激活状态。防火墙规则已写入，但建议手动启用 UFW 以确保策略生效"
E[117]="Failed to update UFW firewall rules. Please check UFW configuration files manually."
C[117]="更新 UFW 防火墙规则失败，请手动检查 UFW 配置文件"
E[118]="Invalid preferred address format. Please enter a domain, IPv4, or [IPv6], optionally with :port."
C[118]="优选地址格式错误。请输入域名、IPv4 或 [IPv6]，并可选附带 :端口。"
E[119]="xray listen ports  (current: \${_val})"
C[119]="xray 监听端口  (当前：\${_val})"
E[120]="Hysteria2 bandwidth  (current: up \${HY2_UP_NOW} Mbps, down \${HY2_DOWN_NOW} Mbps)"
C[120]="Hysteria2 带宽  (当前: 上行 \${HY2_UP_NOW} Mbps, 下行 \${HY2_DOWN_NOW} Mbps)"
E[121]="Please enter Hysteria2 client upload speed in Mbps (e.g. 200):"
C[121]="请输入 Hysteria2 客户端上行速率 Mbps（纯数字，如 200）:"
E[122]="Please enter Hysteria2 client download speed in Mbps (e.g. 1000):"
C[122]="请输入 Hysteria2 客户端下行速率 Mbps（纯数字，如 1000）:"
E[123]="Invalid input, please enter a positive integer."
C[123]="输入无效，请输入正整数。"
E[124]="The order of the selected protocols and ports is as follows:"
C[124]="选择的协议及端口次序如下:"
E[125]="Registering independent free WARP account for this VPS..."
C[125]="正在为本机注册独立 free WARP 账号..."
E[126]="WARP free registration failed; fell back to shared account (may be unstable)."
C[126]="WARP 免费账号注册失败，已回退公共账号（可能不稳定）。"
E[127]="WARP credentials ready (independent free account)."
C[127]="WARP 凭证已就绪（独立 free 账号）。"
E[128]="Change WARP endpoint (argox -p)"
C[128]="更换 WARP Endpoint (argox -p)"
E[129]="This will register a new free WARP account and rewrite outbound. Exit IP may change. Continue? [y/N]:"
C[129]="将重新注册 free WARP 账号并重写 outbound，出口 IP 可能变化。继续？ [y/N]:"
E[130]="WARP account re-registered: \${_kind}. Restarting Xray to apply."
C[130]="WARP 账号已重新注册：\${_kind}。正在重启 Xray 使配置生效。"
E[131]="WARP re-registration aborted."
C[131]="已取消重新注册 WARP。"
E[132]="Re-register WARP free account (argox -w)"
C[132]="重新注册 WARP 免费账号 (argox -w)"
E[133]="Current WARP endpoint: \${_cur}"
C[133]="当前 WARP Endpoint: \${_cur}"
E[134]="Select a candidate or enter host:port (press Enter to keep current):"
C[134]="选择候选或输入 host:port（回车保持当前）:"
E[135]="Invalid endpoint. Use host:port or [IPv6]:port."
C[135]="Endpoint 格式无效，请使用 host:port 或 [IPv6]:port。"
E[136]="WARP endpoint updated: \${_old} -> \${_new}. Restarting Xray to apply."
C[136]="WARP Endpoint 已更新：\${_old} -> \${_new}。正在重启 Xray 使配置生效。"
E[137]="WARP endpoint unchanged."
C[137]="WARP Endpoint 未变更。"
E[138]="Probing WARP exit IP..."
C[138]="正在探测 WARP 出口 IP..."
E[139]="WARP exit IP: \${_old_ip} -> \${_new_ip}"
C[139]="WARP 出口 IP：\${_old_ip} -> \${_new_ip}"
E[140]="Exit IP still the same after \${_tries} attempt(s). Free WARP often shares a PoP CGNAT pool; try again later or pick another endpoint."
C[140]="\${_tries} 轮后出口 IP 仍相同。免费 WARP 常共享同一 PoP 的 CGNAT 池，可稍后再试或换 Endpoint。"
E[141]="0. Random different endpoint (recommended)"
C[141]="0. 随机更换不同 Endpoint（推荐）"
E[142]="Attempt \${_i}/\${_tries}: re-register + rotate endpoint..."
C[142]="第 \${_i}/\${_tries} 轮：重新注册并轮换 Endpoint..."
E[143]="Rotated WARP endpoint: \${_old} -> \${_new}"
C[143]="已轮换 WARP Endpoint：\${_old} -> \${_new}"
E[144]="Could not probe WARP exit IP (account/endpoint still applied)."
C[144]="无法探测 WARP 出口 IP（账号/Endpoint 仍已生效）。"
E[145]="This will re-register free WARP, rotate endpoint, and retry up to \${_tries} time(s) for a different exit IP. Continue? [y/N]:"
C[145]="将重新注册 free WARP、轮换 Endpoint，最多尝试 \${_tries} 轮以尽量换出口 IP。继续？ [y/N]:"
E[146]="\${APP[*]} still not running after auto-start. Showing last cached node list (may be outdated):"
C[146]="\${APP[*]} 自动启动后仍未运行，改显示上次缓存的节点信息（可能过期）:"
E[147]="\${APP[*]} still not running after auto-start, and no cached node list found."
C[147]="\${APP[*]} 自动启动后仍未运行，且没有可用的缓存节点信息。"
E[148]="\${APP[*]} still not running after auto-start. Continue exporting nodes from local config; CDN/Argo links may be offline."
C[148]="\${APP[*]} 自动启动后仍未运行。继续根据本地配置输出节点；走 CDN/Argo 的链路可能暂时不可用。"
E[149]="Service diagnostics (\${_app}):"
C[149]="服务诊断信息 (\${_app}):"
E[150]="Hint: check binary, unit ExecStart, tunnel token/json, and whether Nginx is listening for Try tunnel."
C[150]="提示：请检查二进制、unit 的 ExecStart、隧道 Token/Json，以及 Try 隧道所需的 Nginx 是否在监听。"
E[151]="Change outbound IP preference (argox -i)"
C[151]="切换出站 IP 优先 (argox -i)"
E[152]="Current: direct=\${_cur_direct} | WARP=\${_cur_warp}"
C[152]="当前：直连=\${_cur_direct} | WARP=\${_cur_warp}"
E[153]="Auto (system default)"
C[153]="自动（系统默认）"
E[154]="Prefer IPv4"
C[154]="IPv4 优先"
E[155]="Prefer IPv6"
C[155]="IPv6 优先"
E[156]="Select IP preference:"
C[156]="请选择 IP 优先策略:"
E[157]="Outbound IP preference updated (\${_scope}): \${_old} -> \${_new}. Restarting Xray to apply."
C[157]="出站 IP 优先已更新（\${_scope}）：\${_old} -> \${_new}。正在重启 Xray 使配置生效。"
E[158]="Outbound IP preference unchanged."
C[158]="出站 IP 优先未变更。"
E[159]="No working public IPv6 detected on this VPS. Prefer IPv6 for direct may fall back to IPv4 or fail for some sites."
C[159]="未检测到可用的公网 IPv6。直连选 IPv6 优先时部分站点可能回落 IPv4 或仍失败。"
E[160]="Select target to change:"
C[160]="请选择要修改的目标:"
E[161]="Direct nodes (native exit)"
C[161]="直连节点（原生出口）"
E[162]="WARP nodes (via WARP)"
C[162]="WARP 节点（经 WARP 出口）"
E[163]="Both direct and WARP"
C[163]="直连与 WARP 同时设置"
E[164]="Direct"
C[164]="直连"
E[165]="WARP"
C[165]="WARP"
E[166]="Direct+WARP"
C[166]="直连+WARP"
E[167]="Probe outbound exit via local socks (argox -s)"
C[167]="一键探测出站出口 (argox -s)"
E[168]="Probing outbound via temporary local socks (not VPS native curl -6)..."
C[168]="正在通过临时本地 socks 探测出站（不是 VPS 本机 curl -6）..."
E[169]="Config: direct prefer=\${_cur_direct} (\${_ds_direct}) | WARP prefer=\${_cur_warp} (\${_ds_warp})"
C[169]="配置：直连优先=\${_cur_direct} (\${_ds_direct}) | WARP 优先=\${_cur_warp} (\${_ds_warp})"
E[170]="Native VPS IPv4: \${_ip}"
C[170]="VPS 原生 IPv4：\${_ip}"
E[171]="Native VPS IPv6: \${_ip}"
C[171]="VPS 原生 IPv6：\${_ip}"
E[172]="Native VPS IPv6: unavailable (this does NOT mean WARP IPv6 prefer failed)"
C[172]="VPS 原生 IPv6：不可用（这不代表 WARP IPv6 优先失败）"
E[173]="Via WARP dual-stack site: \${_ip}"
C[173]="经 WARP 双栈站出口：\${_ip}"
E[174]="Via WARP IPv6-only site: \${_ip}"
C[174]="经 WARP 纯 IPv6 站：\${_ip}"
E[175]="Via direct dual-stack site: \${_ip}"
C[175]="经直连双栈站出口：\${_ip}"
E[176]="Via direct IPv6-only site: \${_ip}"
C[176]="经直连纯 IPv6 站：\${_ip}"
E[177]="Probe failed: \${_what}"
C[177]="探测失败：\${_what}"
E[178]="Hint: dual-stack success + IPv6-only fail means path is up but target IPv6 is weak; try WARP auto/IPv4 prefer for stability."
C[178]="提示：双栈成功但纯 IPv6 失败 = 链路可用但目标 IPv6 不稳；可把 WARP 改回自动/IPv4 优先以求稳定。"
E[179]="Hint: all WARP probes failed — check account/endpoint (argox -p / argox -w), not just IP preference."
C[179]="提示：WARP 探测全失败 — 请检查账号/Endpoint（argox -p / argox -w），不只是 IP 优先策略。"
E[180]="Probe finished."
C[180]="探测完成。"
E[181]="Run outbound probe now? [y/N]:"
C[181]="是否立即探测出站出口？ [y/N]:"
E[182]="Service watchdog (argox menu)"
C[182]="服务守护 (watchdog)"
E[183]="Watchdog: not enabled"
C[183]="服务守护：未启用"
E[184]="Enable watchdog? It brings argo/xray back when they stop unexpectedly, and restarts xray when the WARP outbound keeps failing. [y/N]:"
C[184]="是否启用服务守护？argo/xray 异常停止时自动拉起；WARP 出站连续探测失败时自动重启 xray。 [y/N]:"
E[185]="Watchdog: enabled, every \${_wd_min} minute(s)"
C[185]="服务守护：已启用，每 \${_wd_min} 分钟检查一次"
E[186]=" 1. 1 minute\n 2. 5 minutes\n 3. 10 minutes\n 4. 30 minutes\n 5. 60 minutes"
C[186]=" 1. 1 分钟\n 2. 5 分钟\n 3. 10 分钟\n 4. 30 分钟\n 5. 60 分钟"
E[187]="Enter the number (default 1):"
C[187]="请输入序号（默认 1）:"
E[188]="Watchdog enabled: checks every \${_wd_min} minute(s)."
C[188]="已启用服务守护：每 \${_wd_min} 分钟检查一次。"
E[189]="Watchdog disabled."
C[189]="已关闭服务守护。"
E[190]="Watchdog needs systemd, or OpenRC on Alpine; neither is available on this system."
C[190]="服务守护需要 systemd（Alpine 用 OpenRC），当前系统两者都不可用。"
E[191]=" 1. Disable\n 2. Change interval\n 0. Back"
C[191]=" 1. 关闭\n 2. 修改检查间隔\n 0. 返回"
E[192]="Choose:"
C[192]="请选择:"
E[193]="Watchdog interval unchanged."
C[193]="服务守护检查间隔未变更。"
E[194]="Cancelled."
C[194]="已取消。"
E[195]="Failed to allocate local ports for WS/XHTTP protocols. Please free some ports and retry."
C[195]="为 WS/XHTTP 协议分配本地端口失败，请释放部分端口后重试"
E[196]="WS/XHTTP protocols only listen on 127.0.0.1 and are proxied by Nginx; their local ports are auto-assigned and do not consume the direct-connect port range."
C[196]="WS/XHTTP 协议仅监听 127.0.0.1，由 Nginx 反代，本地端口自动分配，不占用直连端口段"
E[211]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }Enter the \${PROTO_NAME} port (\${MIN_PORT}-\${MAX_PORT}). Press Enter to keep the default \${START_PORT_DEFAULT}; the WARP port follows right after it:"
C[211]="\${TOTAL_STEPS:+(\${STEP_NUM}/\${TOTAL_STEPS}) }请输入 \${PROTO_NAME} 端口（\${MIN_PORT}-\${MAX_PORT}），直接回车使用默认 \${START_PORT_DEFAULT}，WARP 端口自动顺延:"
E[197]="No direct-connect ports to expose (only WS/XHTTP local ports), nothing to change."
C[197]="当前没有需要对外暴露的直连端口（仅 WS/XHTTP 本地端口），无需修改"
E[198]="BBR acceleration (built-in, no kernel upgrade needed)"
C[198]="BBR 加速（内置实现，无需升级内核）"
E[199]="Kernel: \${_bbr_kern}  |  Congestion control: \${BBR_CC}  |  Queue discipline: \${BBR_QDISC}  |  \${_bbr_state}"
C[199]="内核: \${_bbr_kern}  |  拥塞控制: \${BBR_CC}  |  队列算法: \${BBR_QDISC}  |  \${_bbr_state}"
E[200]="BBR is already enabled, nothing to do."
C[200]="BBR 已经是开启状态，无需操作"
E[201]="The current kernel does not provide the bbr algorithm. Use option 3 to install a kernel with BBR."
C[201]="当前内核不提供 bbr 拥塞控制算法，可选 3 进入原脚本安装带 BBR 的内核"
E[202]="BBR enabled: bbr + fq (persisted in \${BBR_CONF_FILE})"
C[202]="BBR 已开启: bbr + fq（已写入 \${BBR_CONF_FILE} 持久化）"
E[203]="BBR enable failed. Check the sysctl output above."
C[203]="BBR 开启失败，请检查上面的 sysctl 输出"
E[204]="BBR disabled: cubic + fq_codel"
C[204]="BBR 已关闭: cubic + fq_codel"
E[205]="Enable BBR + FQ (recommended)"
C[205]="开启 BBR + FQ 加速（推荐）"
E[206]="Disable BBR (restore cubic + fq_codel)"
C[206]="关闭 BBR（恢复 cubic + fq_codel）"
E[207]="Legacy script: upgrade kernel / BBRplus / Lotserver / DD system"
C[207]="原脚本: 升级内核 / BBRplus / 锐速 / DD 系统"
E[208]="enabled"
C[208]="已开启"
E[209]="not enabled"
C[209]="未开启"
E[210]="Press Enter to continue..."
C[210]="按回车继续..."

# 自定义字体彩色，read 函数
warning() { echo -e "\033[31m\033[01m$*\033[0m"; }         # 红色
error() { echo -e "\033[31m\033[01m$*\033[0m" && exit 1; } # 红色
info() { echo -e "\033[32m\033[01m$*\033[0m"; }            # 绿色
hint() { echo -e "\033[33m\033[01m$*\033[0m"; }            # 黄色
reading() { read -rp "$(info "$1")" "$2"; }

# 标记哪些文本需要 eval
declare -A TEXT_NEEDS_EVAL
for _text_i in "${!E[@]}"; do
  [[ "${E[${_text_i}]}" == *'$'* || "${C[${_text_i}]}" == *'$'* ]] && TEXT_NEEDS_EVAL[${_text_i}]=1
done
unset _text_i

text() {
  local -n _text_arr="${L}"        # nameref 指向 E 或 C，零子进程
  local _text_val="${_text_arr[$*]}"
  if [[ -n "${TEXT_NEEDS_EVAL[$*]}" ]]; then
    eval "printf '%s' \"${_text_val}\""
  else
    printf '%s' "${_text_val}"
  fi
}

# 转换字母和 ASCII 码之间的关系，支持单个字符和数字的双向转换，第二个参数可选 '++' 表示字母加一
asc() {
  if [[ "$1" = [a-z] ]]; then
    [ "$2" = '++' ] && printf "\\$(printf '%03o' "$(( $(printf "%d" "'$1'") + 1 ))")" || printf "%d" "'$1'"
  else
    [[ "$1" =~ ^[0-9]+$ ]] && printf "\\$(printf '%03o' "$1")"
  fi
}

# 判断协议字母是否对外开放选择
is_protocol_selectable() {
  [ -z "$SELECTABLE_PROTOCOLS" ] && return 0
  [[ "$SELECTABLE_PROTOCOLS" == *"$1"* ]]
}

# 输出所有开放选择的协议字母（按协议顺序，空格分隔）
selectable_protocol_letters() {
  local _i _letter _out=''
  for _i in "${!PROTOCOL_LIST[@]}"; do
    _letter=$(asc $((98 + _i)))
    is_protocol_selectable "$_letter" && _out+="$_letter "
  done
  # 配置异常导致没有可选协议时退回全部，避免菜单为空
  [ -z "$_out" ] && for _i in "${!PROTOCOL_LIST[@]}"; do _out+="$(asc $((98 + _i))) "; done
  printf '%s' "${_out% }"
}

# 过滤用户输入的协议字母：去除重复与无效字符，仅保留开放选择的协议
filter_protocol_letters() {
  local _in="$1" _out='' _ch _idx
  while IFS= read -r -n1 _ch; do
    [ -z "$_ch" ] && continue
    [[ "$_ch" =~ ^[a-z]$ ]] || continue
    _idx=$(( $(asc "$_ch") - 98 ))
    [ "$_idx" -ge 0 ] && [ "$_idx" -lt "${#PROTOCOL_LIST[@]}" ] || continue
    is_protocol_selectable "$_ch" || continue
    [[ "$_out" == *"$_ch"* ]] && continue
    _out+="$_ch"
  done <<< "$_in"
  printf '%s' "$_out"
}

# 检查端口占用，ss 命令输出格式较复杂且不稳定，使用全局变量 PORT_SNAPSHOT 来存储快照，避免多次调用 ss 导致性能问题
refresh_port_snapshot() {
  PORT_SNAPSHOT=$(ss -nltup 2>/dev/null)
}

# 判断端口是否被占用，使用预先获取的 PORT_SNAPSHOT 进行匹配，避免多次调用 ss 导致性能问题
is_port_in_use() {
  local _PORT="$1"
  grep -qE "(^|[[:space:]])[^[:space:]]*:${_PORT}([[:space:]]|$)" <<< "$PORT_SNAPSHOT"
}

# 检测是否启用 Github CDN
check_cdn() {
  local PROXY CODE PID CMD
  local _WAIT_COUNT=120
  local PIDS=()
  local RAW_URL='https://raw.githubusercontent.com/assast/ArgoX/main/argox.sh'

  # 确定下载工具：优先 wget，次选 curl
  if command -v wget >/dev/null 2>&1; then
    CMD='wget'
  elif command -v curl >/dev/null 2>&1; then
    CMD='curl'
  else
    GH_PROXY=''
    return
  fi

  # 获取 HTTP 状态码的函数
  get_code() {
    local url=$1
    if [ "$CMD" = 'wget' ]; then
      wget -qT5 -O /dev/null --server-response "$url" 2>&1 | awk '/HTTP\//{code=$2} END{print code}'
    else
      curl -skL -w "%{http_code}" "$url" -o /dev/null
    fi
  }

  # 直连检测
  CODE=$(get_code "$RAW_URL")
  if [ "$CODE" = '200' ]; then
    GH_PROXY=''
    return
  fi

  # 并发探测代理
  for PROXY in "${GITHUB_PROXY[@]}"; do
    {
      CODE=$(get_code "${PROXY}${RAW_URL}")
      [ "$CODE" = '200' ] && [ ! -e "${TEMP_DIR}/cdn_proxy" ] && printf '%s' "$PROXY" > "${TEMP_DIR}/cdn_proxy"
    } &
    PIDS+=("$!")
  done

  # 等待探测结果或超时
  while [ ! -e "${TEMP_DIR}/cdn_proxy" ] && [ "$_WAIT_COUNT" -gt 0 ]; do
    sleep 0.05
    (( _WAIT_COUNT-- )) || true
  done

  [ -e "${TEMP_DIR}/cdn_proxy" ] && GH_PROXY=$(cat "${TEMP_DIR}/cdn_proxy") || GH_PROXY=''

  # 清理后台任务和临时文件
  for PID in "${PIDS[@]}"; do kill "$PID" >/dev/null 2>&1 || true; done
  for PID in "${PIDS[@]}"; do wait "$PID" 2>/dev/null || true; done
  rm -f "${TEMP_DIR}/cdn_proxy"
}

# 检测是否解锁 chatGPT，以决定是否使用 warp 链式代理或者是 direct out，此处判断改编自 https://github.com/lmc999/RegionRestrictionCheck
check_chatgpt() {
  local CHECK_STACK=$1
  local UA_BROWSER="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36"
  local UA_SEC_CH_UA='"Google Chrome";v="125", "Chromium";v="125", "Not.A/Brand";v="24"'
  wget --help | grep -q -- '--ciphers' && local IS_CIPHERS=is_ciphers

  local CHECK_RESULT1=$(wget --timeout=2 --tries=2 --retry-connrefused --waitretry=5 ${CHECK_STACK} -qO- --content-on-error --header='authority: api.openai.com' --header='accept: */*' --header='accept-language: en-US,en;q=0.9' --header='authorization: Bearer null' --header='content-type: application/json' --header='origin: https://platform.openai.com' --header='referer: https://platform.openai.com/' --header="sec-ch-ua: ${UA_SEC_CH_UA}" --header='sec-ch-ua-mobile: ?0' --header='sec-ch-ua-platform: "Windows"' --header='sec-fetch-dest: empty' --header='sec-fetch-mode: cors' --header='sec-fetch-site: same-site' --user-agent="${UA_BROWSER}" 'https://api.openai.com/compliance/cookie_requirements')

  grep -q "^$" <<< "$CHECK_RESULT1" && grep -qw is_ciphers <<< "$IS_CIPHERS" && local CHECK_RESULT1=$(wget --timeout=2 --tries=2 --retry-connrefused --waitretry=5 ${CHECK_STACK} --ciphers=DEFAULT@SECLEVEL=1 --no-check-certificate -qO- --content-on-error --header='authority: api.openai.com' --header='accept: */*' --header='accept-language: en-US,en;q=0.9' --header='authorization: Bearer null' --header='content-type: application/json' --header='origin: https://platform.openai.com' --header='referer: https://platform.openai.com/' --header="sec-ch-ua: ${UA_SEC_CH_UA}" --header='sec-ch-ua-mobile: ?0' --header='sec-ch-ua-platform: "Windows"' --header='sec-fetch-dest: empty' --header='sec-fetch-mode: cors' --header='sec-fetch-site: same-site' --user-agent="${UA_BROWSER}" 'https://api.openai.com/compliance/cookie_requirements')

  if grep -q "^$" <<< "$CHECK_RESULT1" || grep -qi 'unsupported_country' <<< "$CHECK_RESULT1"; then
    echo "ban"
    return
  fi

  local CHECK_RESULT2=$(wget --timeout=2 --tries=2 --retry-connrefused --waitretry=5 ${CHECK_STACK} -qO- --content-on-error --header='authority: ios.chat.openai.com' --header='accept: */*;q=0.8,application/signed-exchange;v=b3;q=0.7' --header='accept-language: en-US,en;q=0.9' --header="sec-ch-ua: ${UA_SEC_CH_UA}" --header='sec-ch-ua-mobile: ?0' --header='sec-ch-ua-platform: "Windows"' --header='sec-fetch-dest: document' --header='sec-fetch-mode: navigate' --header='sec-fetch-site: none' --header='sec-fetch-user: ?1' --header='upgrade-insecure-requests: 1' --user-agent="${UA_BROWSER}" https://ios.chat.openai.com/)

  [ -z "$CHECK_RESULT2" ] && grep -qw is_ciphers <<< "$IS_CIPHERS" && local CHECK_RESULT2=$(wget --timeout=2 --tries=2 --retry-connrefused --waitretry=5 ${CHECK_STACK} --ciphers=DEFAULT@SECLEVEL=1 --no-check-certificate -qO- --content-on-error --header='authority: ios.chat.openai.com' --header='accept: */*;q=0.8,application/signed-exchange;v=b3;q=0.7' --header='accept-language: en-US,en;q=0.9' --header="sec-ch-ua: ${UA_SEC_CH_UA}" --header='sec-ch-ua-mobile: ?0' --header='sec-ch-ua-platform: "Windows"' --header='sec-fetch-dest: document' --header='sec-fetch-mode: navigate' --header='sec-fetch-site: none' --header='sec-fetch-user: ?1' --header='upgrade-insecure-requests: 1' --user-agent="${UA_BROWSER}" https://ios.chat.openai.com/)

  if [ -z "$CHECK_RESULT2" ] || grep -qi 'VPN' <<< "$CHECK_RESULT2"; then
    echo "ban"
  else
    echo "unlock"
  fi
}

# 脚本当天及累计运行次数统计
statistics_of_run-times() {
  local UPDATE_OR_GET=$1
  local SCRIPT=$2
  if grep -q 'update' <<< "$UPDATE_OR_GET"; then
    { wget --no-check-certificate -qO- --timeout=3 "https://stat.cloudflare.now.cc/updateStats?script=${SCRIPT}" > $TEMP_DIR/statistics 2>/dev/null || true; }&
  elif grep -q 'get' <<< "$UPDATE_OR_GET"; then
    [ -s $TEMP_DIR/statistics ] && [[ $(cat $TEMP_DIR/statistics) =~ \"todayCount\":([0-9]+),\"totalCount\":([0-9]+) ]] && local TODAY="${BASH_REMATCH[1]}" && local TOTAL="${BASH_REMATCH[2]}" && rm -f $TEMP_DIR/statistics
    hint "\n*******************************************\n\n $(text 55) \n"
  fi
}

# 从 inbound.json 实时解析已安装协议列表，grep pattern 由 NODE_TAG 数组自动构建
# 新增协议只需在顶部 NODE_TAG 数组里追加，此处无需手动维护
# 每个协议有普通 + -warp 两套 inbound，此处归一化后去重
get_installed_protocols() {
  [ -s $WORK_DIR/inbound.json ] || return
  local _TAG_PATTERN _JQ
  _TAG_PATTERN=$(IFS='|'; echo "${NODE_TAG[*]}")
  _JQ=$WORK_DIR/jq
  [ -x "$_JQ" ] || _JQ=$TEMP_DIR/jq
  [ -x "$_JQ" ] || return
  "$_JQ" -r '.inbounds[].tag | split(" ")[-1] | sub("-warp$";"")' $WORK_DIR/inbound.json 2>/dev/null \
    | grep -E "^($_TAG_PATTERN)$" | awk '!seen[$0]++'
}

# 定位 jq 二进制（安装中可能还在 TEMP_DIR）
_jq_bin() {
  if [ -x "$WORK_DIR/jq" ]; then
    echo "$WORK_DIR/jq"
  elif [ -x "$TEMP_DIR/jq" ]; then
    echo "$TEMP_DIR/jq"
  else
    return 1
  fi
}

# 根据普通 inbound JSON 生成套 WARP 的变体：改 tag/port，WS/XHTTP path 与 gRPC serviceName 追加 -warp
# 用法: make_warp_inbound <block_json> <base_tag> <warp_port>
make_warp_inbound() {
  local _block="$1" _base_tag="$2" _warp_port="$3" _jq
  _jq=$(_jq_bin) || return 1
  printf '%s' "$_block" | "$_jq" -c --arg tag "${NODE_NAME} ${_base_tag}-warp" --argjson port "$_warp_port" '
    .tag = $tag
    | .port = $port
    | if (.streamSettings.wsSettings.path // null) != null then
        .streamSettings.wsSettings.path = (.streamSettings.wsSettings.path + "-warp")
      else . end
    | if (.streamSettings.xhttpSettings.path // null) != null then
        .streamSettings.xhttpSettings.path = (.streamSettings.xhttpSettings.path + "-warp")
      else . end
    | if (.streamSettings.grpcSettings.serviceName // null) != null then
        .streamSettings.grpcSettings.serviceName = (.streamSettings.grpcSettings.serviceName + "-warp")
      else . end
  '
}

# 把普通 inbound 与 warp inbound 追加到 INBOUNDS_JSON（pretty 缩进）
# 用法: append_inbound_pair <block_json> <base_tag> <warp_port>
append_inbound_pair() {
  local _block="$1" _base_tag="$2" _warp_port="$3" _warp_block _jq _pretty
  _jq=$(_jq_bin) || return 1
  _pretty=$(printf '%s' "$_block" | "$_jq" .) || return 1
  _warp_block=$(make_warp_inbound "$_block" "$_base_tag" "$_warp_port") || return 1
  _warp_block=$(printf '%s' "$_warp_block" | "$_jq" .) || return 1
  if [ "$FIRST" = true ]; then
    INBOUNDS_JSON+="$_pretty"
    FIRST=false
  else
    INBOUNDS_JSON+=$',\n'
    INBOUNDS_JSON+="$_pretty"
  fi
  INBOUNDS_JSON+=$',\n'
  INBOUNDS_JSON+="$_warp_block"
}

# ── WARP 独立账号：生成密钥 / 注册 / 持久化 / 写 outbound ──────────────────
# 生成 WireGuard X25519 密钥对（标准 base64，非 Reality 的 URL-safe）
warp_gen_x25519_keypair() {
  local _pem _priv _pub
  command -v openssl >/dev/null 2>&1 || return 1
  _pem=$(openssl genpkey -algorithm X25519 2>/dev/null) || return 1
  [ -z "$_pem" ] && return 1
  _priv=$(printf '%s\n' "$_pem" | openssl pkey -outform DER 2>/dev/null | tail -c 32 | base64 2>/dev/null | tr -d '\n')
  _pub=$(printf '%s\n' "$_pem" | openssl pkey -pubout -outform DER 2>/dev/null | tail -c 32 | base64 2>/dev/null | tr -d '\n')
  [[ -n "$_priv" && -n "$_pub" ]] || return 1
  WARP_GEN_PRIVATE="$_priv"
  WARP_GEN_PUBLIC="$_pub"
}

# client_id (base64) → reserved "a,b,c"
warp_client_id_to_reserved() {
  local _cid="$1" _raw _b1 _b2 _b3
  [ -n "$_cid" ] || return 1
  _raw=$(printf '%s' "$_cid" | base64 -d 2>/dev/null | od -An -tu1 2>/dev/null | tr -s '[:space:]' ' ')
  set -- $_raw
  _b1=$1; _b2=$2; _b3=$3
  [[ -n "$_b1" && -n "$_b2" && -n "$_b3" ]] || return 1
  printf '%s,%s,%s' "$_b1" "$_b2" "$_b3"
}

# 生成随机 install_id（尽量让每次注册身份更独立）
warp_random_install_id() {
  local _id
  if command -v uuidgen >/dev/null 2>&1; then
    _id=$(uuidgen 2>/dev/null | tr '[:upper:]' '[:lower:]')
  elif [ -r /proc/sys/kernel/random/uuid ]; then
    _id=$(cat /proc/sys/kernel/random/uuid 2>/dev/null)
  else
    _id=$(od -An -N16 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n')
    [ -n "$_id" ] && _id="${_id:0:8}-${_id:8:4}-${_id:12:4}-${_id:16:4}-${_id:20:12}"
  fi
  printf '%s' "${_id:-argox-$(date +%s)}"
}

# 向 Cloudflare 注册 free WARP，成功则设置 WARP_* 全局变量
register_warp_free() {
  local _priv _pub _body _tos _resp _api _jq _cid _v4 _v6 _rsv _iid _model _models
  warp_gen_x25519_keypair || return 1
  _priv="$WARP_GEN_PRIVATE"
  _pub="$WARP_GEN_PUBLIC"
  _tos=$(date -u +"%Y-%m-%dT%H:%M:%S.000Z" 2>/dev/null || date -u +"%Y-%m-%dT%H:%M:%SZ")
  _iid=$(warp_random_install_id)
  _models=("argox" "PC" "Android" "iOS" "linux")
  _model="${_models[$((RANDOM % ${#_models[@]}))]}"
  _body=$(printf '{"key":"%s","install_id":"%s","fcm_token":"%s","tos":"%s","model":"%s","serial_number":"","locale":"en_US"}' \
    "$_pub" "$_iid" "$_iid" "$_tos" "$_model")
  _resp=''
  for _api in \
    'https://api.cloudflareclient.com/v0a2158/reg' \
    'https://api.cloudflareclient.com/v0a1922/reg' \
    'https://api.cloudflareclient.com/v0a2471/reg'; do
    _resp=$(wget --no-check-certificate -qO- --timeout=15 --tries=2 \
      --header='Content-Type: application/json' \
      --header='CF-Client-Version: a-6.10-2158' \
      --header='User-Agent: okhttp/3.12.1' \
      --post-data="$_body" \
      "$_api" 2>/dev/null) || _resp=''
    if [ -z "$_resp" ] && command -v curl >/dev/null 2>&1; then
      _resp=$(curl -sL --connect-timeout 10 --max-time 20 \
        -H 'Content-Type: application/json' \
        -H 'CF-Client-Version: a-6.10-2158' \
        -H 'User-Agent: okhttp/3.12.1' \
        -d "$_body" \
        "$_api" 2>/dev/null) || _resp=''
    fi
    echo "$_resp" | grep -q 'client_id' && break
    _resp=''
  done
  [ -n "$_resp" ] || return 1

  _jq=$(_jq_bin 2>/dev/null) || true
  if [ -n "$_jq" ] && [ -x "$_jq" ]; then
    _cid=$("$_jq" -r '.config.client_id // empty' <<< "$_resp" 2>/dev/null)
    _v4=$("$_jq" -r '.config.interface.addresses.v4 // empty' <<< "$_resp" 2>/dev/null)
    _v6=$("$_jq" -r '.config.interface.addresses.v6 // empty' <<< "$_resp" 2>/dev/null)
  else
    _cid=$(printf '%s' "$_resp" | sed -n 's/.*"client_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)
    _v4=$(printf '%s' "$_resp" | sed -n 's/.*"v4"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)
    _v6=$(printf '%s' "$_resp" | sed -n 's/.*"v6"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)
  fi
  [ -n "$_cid" ] || return 1
  _rsv=$(warp_client_id_to_reserved "$_cid") || return 1
  _v4=${_v4:-172.16.0.2}
  [[ "$_v4" == */* ]] || _v4="${_v4}/32"
  if [ -n "$_v6" ]; then
    [[ "$_v6" == */* ]] || _v6="${_v6}/128"
  else
    _v6="$WARP_SHARED_ADDR_V6"
  fi

  WARP_SECRET_KEY="$_priv"
  WARP_ADDR_V4="$_v4"
  WARP_ADDR_V6="$_v6"
  WARP_RESERVED="$_rsv"
  return 0
}

# 简单连通性探测（TCP，仅作粗筛；WARP 实际是 UDP）
warp_endpoint_reachable() {
  local _ep="$1" _host _port
  [ -n "$_ep" ] || return 1
  if [[ "$_ep" =~ ^\[.+\]:[0-9]+$ ]]; then
    _host="${_ep%]*}"
    _host="${_host#[}"
    _port="${_ep##*:}"
  else
    _host=${_ep%:*}
    _port=${_ep##*:}
  fi
  # IPv6 跳过 /dev/tcp 粗测，视为可用
  [[ "$_host" == *:* ]] && return 0
  if command -v timeout >/dev/null 2>&1; then
    timeout 1 bash -c "echo >/dev/tcp/${_host}/${_port}" 2>/dev/null && return 0
  else
    (bash -c "echo >/dev/tcp/${_host}/${_port}") >/dev/null 2>&1 && return 0
  fi
  return 1
}

# endpoint 是否为 IP 字面量
# 域名形式在纯 IPv4 主机上会被 Xray 解析成 AAAA，握手包直接发不出去
# （wireguard 日志: sendto: network is unreachable），WARP 节点因此全挂
warp_endpoint_is_ip() {
  local _ep="${1:-}" _host
  [ -n "$_ep" ] || return 1
  [[ "$_ep" =~ ^\[.+\]:[0-9]+$ ]] && return 0
  _host=${_ep%:*}
  [[ "$_host" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]] && return 0
  return 1
}

# 本机是否有可用 IPv6 出口（有全局地址且默认路由可达）
# 域名 endpoint 只有在有 IPv6 时才是安全的：Xray 解析 peer 域名时不看
# domainStrategy，有 AAAA 就一定走 IPv6
has_ipv6() {
  ip -6 addr show scope global 2>/dev/null | grep -q 'inet6' || return 1
  ip -6 route get 2606:4700:4700::1111 2>/dev/null | grep -q 'via' || return 1
  return 0
}

# WARP 官方域名 endpoint（有 IPv6 时优先用它，交给 Cloudflare 调度）
WARP_ENDPOINT_DOMAIN='engage.cloudflareclient.com:2408'

# 选择 WireGuard endpoint：自定义 > custom 文件 > 候选 IP 连通性探测 > 域名(仅 IPv6) > 默认
pick_warp_endpoint() {
  local _ep _c
  if [ -n "${WARP_ENDPOINT:-}" ] && { warp_endpoint_is_ip "$WARP_ENDPOINT" || has_ipv6; }; then
    printf '%s' "$WARP_ENDPOINT"
    return
  fi
  if [ -s "$CUSTOM_FILE" ]; then
    _ep=$(awk -F= '/^warpEndpoint=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
    [ -n "$_ep" ] && { warp_endpoint_is_ip "$_ep" || has_ipv6; } && { printf '%s' "$_ep"; return; }
  fi
  for _c in "${WARP_ENDPOINT_CANDIDATES[@]}"; do
    warp_endpoint_reachable "$_c" && { printf '%s' "$_c"; return; }
  done
  has_ipv6 && { printf '%s' "$WARP_ENDPOINT_DOMAIN"; return; }
  printf '%s' "${WARP_ENDPOINT_DEFAULT}"
}

# 解析最终使用的 endpoint：内存值 > 传入候选 > 候选池，且必须是 IP 字面量
resolve_warp_endpoint() {
  local _cand="${1:-}"
  if [ -n "${WARP_ENDPOINT:-}" ] && { warp_endpoint_is_ip "$WARP_ENDPOINT" || has_ipv6; }; then
    printf '%s' "$WARP_ENDPOINT"
    return
  fi
  if [ -n "$_cand" ] && { warp_endpoint_is_ip "$_cand" || has_ipv6; }; then
    printf '%s' "$_cand"
    return
  fi
  pick_warp_endpoint
}

# 随机挑一个与 exclude 不同的 Endpoint
# 注意：WARP 走 UDP，不依赖 TCP 粗测（避免误过滤）
# 用法: pick_random_warp_endpoint [exclude_endpoint]
pick_random_warp_endpoint() {
  local _exclude="${1:-}" _c _pool=() _i _n
  for _c in "${WARP_ENDPOINT_CANDIDATES[@]}"; do
    [ -n "$_exclude" ] && [ "$_c" = "$_exclude" ] && continue
    _pool+=("$_c")
  done
  [ "${#_pool[@]}" -eq 0 ] && _pool=("${WARP_ENDPOINT_CANDIDATES[@]}")
  _n=${#_pool[@]}
  _i=$((RANDOM % _n))
  printf '%s' "${_pool[$_i]}"
}

# 强制切换到与当前不同的 Endpoint，并写入 custom / 内存
# 用法: rotate_warp_endpoint [exclude]
# 成功时设置 ROTATED_WARP_ENDPOINT
rotate_warp_endpoint() {
  local _old _new
  _old="${1:-$(get_current_warp_endpoint 2>/dev/null || true)}"
  _new=$(pick_random_warp_endpoint "$_old")
  [ -n "$_new" ] || return 1
  WARP_ENDPOINT="$_new"
  write_custom 'warpEndpoint' "$_new" 2>/dev/null || true
  ROTATED_WARP_ENDPOINT="$_new"
  return 0
}

# 将 WARP 凭证写入 custom（安装/迁移后可复用）
# 第二个参数可选：independent | shared
save_warp_credentials() {
  local _kind="${1:-independent}"
  [ -n "${WARP_SECRET_KEY:-}" ] || return 1
  mkdir -p "$WORK_DIR" 2>/dev/null || true
  write_custom 'warpSecretKey' "${WARP_SECRET_KEY}"
  write_custom 'warpAddrV4' "${WARP_ADDR_V4}"
  write_custom 'warpAddrV6' "${WARP_ADDR_V6}"
  write_custom 'warpReserved' "${WARP_RESERVED}"
  write_custom 'warpEndpoint' "${WARP_ENDPOINT:-$(pick_warp_endpoint)}"
  write_custom 'warpMtu' "${WARP_MTU:-$WARP_MTU_DEFAULT}"
  write_custom 'warpAccount' "$_kind"
}

# 从 custom / 现有 outbound 加载；必要时注册独立账号；失败回退公共账号
# 设 WARP_FORCE_REREG=1 可强制重新注册（跳过已有凭证缓存）
ensure_warp_credentials() {
  local _jq _sk _v4 _v6 _rsv _ep _mtu _acct _force_rereg

  _force_rereg=false
  [ "${WARP_FORCE_REREG:-0}" = "1" ] && _force_rereg=true

  # 1) 环境变量 / config.conf 已注入（非空）；强制重注册时忽略
  if ! $_force_rereg && [ -n "${WARP_SECRET_KEY:-}" ] && [ -n "${WARP_RESERVED:-}" ]; then
    WARP_ADDR_V4=${WARP_ADDR_V4:-$WARP_SHARED_ADDR_V4}
    WARP_ADDR_V6=${WARP_ADDR_V6:-$WARP_SHARED_ADDR_V6}
    WARP_ENDPOINT=$(resolve_warp_endpoint)
    WARP_MTU=${WARP_MTU:-$WARP_MTU_DEFAULT}
    return 0
  fi

  # 2) custom 持久化（强制重注册时跳过，走重新注册）
  if ! $_force_rereg && [ -s "$CUSTOM_FILE" ]; then
    _sk=$(awk -F= '/^warpSecretKey=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
    _v4=$(awk -F= '/^warpAddrV4=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
    _v6=$(awk -F= '/^warpAddrV6=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
    _rsv=$(awk -F= '/^warpReserved=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
    _ep=$(awk -F= '/^warpEndpoint=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
    _mtu=$(awk -F= '/^warpMtu=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
    _acct=$(awk -F= '/^warpAccount=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
    if [ -n "$_sk" ] && [ -n "$_rsv" ] && [ "$_sk" != "$WARP_SHARED_SECRET_KEY" ]; then
      WARP_SECRET_KEY="$_sk"
      WARP_ADDR_V4=${_v4:-$WARP_SHARED_ADDR_V4}
      WARP_ADDR_V6=${_v6:-$WARP_SHARED_ADDR_V6}
      WARP_RESERVED="$_rsv"
      WARP_ENDPOINT=$(resolve_warp_endpoint "$_ep")
      WARP_MTU=${WARP_MTU:-${_mtu:-$WARP_MTU_DEFAULT}}
      return 0
    fi
    # 已标记 shared → 直接用公共账号，避免每次菜单打 API
    if [ "$_acct" = "shared" ]; then
      WARP_SECRET_KEY="$WARP_SHARED_SECRET_KEY"
      WARP_ADDR_V4=${_v4:-$WARP_SHARED_ADDR_V4}
      WARP_ADDR_V6=${_v6:-$WARP_SHARED_ADDR_V6}
      WARP_RESERVED=${_rsv:-$WARP_SHARED_RESERVED}
      WARP_ENDPOINT=$(resolve_warp_endpoint "$_ep")
      WARP_MTU=${WARP_MTU:-${_mtu:-$WARP_MTU_DEFAULT}}
      return 0
    fi
  fi

  # 3) 现有 outbound.json 中的非公共账号（强制重注册时跳过）
  if ! $_force_rereg && [ -s "$WORK_DIR/outbound.json" ]; then
    _jq=$(_jq_bin 2>/dev/null) || true
    if [ -n "$_jq" ] && [ -x "$_jq" ]; then
      _sk=$("$_jq" -r '.outbounds[]? | select(.tag=="wireguard") | .settings.secretKey // empty' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
      if [ -n "$_sk" ] && [ "$_sk" != "$WARP_SHARED_SECRET_KEY" ]; then
        _v4=$("$_jq" -r '.outbounds[]? | select(.tag=="wireguard") | .settings.address[0] // empty' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
        _v6=$("$_jq" -r '.outbounds[]? | select(.tag=="wireguard") | .settings.address[1] // empty' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
        _rsv=$("$_jq" -r '.outbounds[]? | select(.tag=="wireguard") | (.settings.reserved // []) | map(tostring) | join(",")' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
        _ep=$("$_jq" -r '.outbounds[]? | select(.tag=="wireguard") | .settings.peers[0].endpoint // empty' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
        _mtu=$("$_jq" -r '.outbounds[]? | select(.tag=="wireguard") | .settings.mtu // empty' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
        if [ -n "$_rsv" ] && [ "$_rsv" != "null" ]; then
          WARP_SECRET_KEY="$_sk"
          WARP_ADDR_V4=${_v4:-$WARP_SHARED_ADDR_V4}
          WARP_ADDR_V6=${_v6:-$WARP_SHARED_ADDR_V6}
          WARP_RESERVED="$_rsv"
          WARP_ENDPOINT=$(resolve_warp_endpoint "$_ep")
          WARP_MTU=${WARP_MTU:-${_mtu:-$WARP_MTU_DEFAULT}}
          save_warp_credentials independent 2>/dev/null || true
          return 0
        fi
      fi
    fi
  fi

  # 强制重注册时清空内存中的旧凭证，避免回落到旧值
  if $_force_rereg; then
    unset WARP_SECRET_KEY WARP_ADDR_V4 WARP_ADDR_V6 WARP_RESERVED
    # endpoint / mtu 若用户在 custom 中自定义则保留
    if [ -s "$CUSTOM_FILE" ]; then
      _ep=$(awk -F= '/^warpEndpoint=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
      _mtu=$(awk -F= '/^warpMtu=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
      [ -n "$_ep" ] && { warp_endpoint_is_ip "$_ep" || has_ipv6; } && WARP_ENDPOINT="$_ep"
      [ -n "$_mtu" ] && WARP_MTU="$_mtu"
    fi
  fi

  # 4) 注册独立 free 账号
  if [ -n "${L:-}" ]; then
    hint " $(text 125) "
  else
    hint " Registering independent free WARP account... / 正在注册独立 free WARP 账号... "
  fi
  if register_warp_free; then
    WARP_ENDPOINT=$(resolve_warp_endpoint)
    WARP_MTU=${WARP_MTU:-$WARP_MTU_DEFAULT}
    save_warp_credentials independent 2>/dev/null || true
    if [ -n "${L:-}" ]; then
      info " $(text 127) "
    else
      info " WARP credentials ready (independent free account). / WARP 凭证已就绪。 "
    fi
    return 0
  fi

  # 5) 回退公共账号（保证安装不中断；标记 shared 避免反复打 API）
  WARP_SECRET_KEY="$WARP_SHARED_SECRET_KEY"
  WARP_ADDR_V4="$WARP_SHARED_ADDR_V4"
  WARP_ADDR_V6="$WARP_SHARED_ADDR_V6"
  WARP_RESERVED="$WARP_SHARED_RESERVED"
  WARP_ENDPOINT=$(resolve_warp_endpoint)
  WARP_MTU=${WARP_MTU:-$WARP_MTU_DEFAULT}
  save_warp_credentials shared 2>/dev/null || true
  if [ -n "${L:-}" ]; then
    warning " $(text 126) "
  else
    warning " WARP free registration failed; fell back to shared account. / 注册失败，已回退公共账号。 "
  fi
  return 0
}

# 校验 WARP endpoint：host:port 或 [IPv6]:port
is_valid_warp_endpoint() {
  local _ep="$1"
  [[ "$_ep" =~ ^\[[0-9a-fA-F:]+\]:[0-9]{1,5}$ ]] && return 0
  [[ "$_ep" =~ ^[A-Za-z0-9._-]+:[0-9]{1,5}$ ]] && return 0
  return 1
}

# 读取当前 WARP endpoint（custom > outbound > 默认探测）
get_current_warp_endpoint() {
  local _jq _ep
  if [ -n "${WARP_ENDPOINT:-}" ]; then
    printf '%s' "$WARP_ENDPOINT"
    return
  fi
  if [ -s "$CUSTOM_FILE" ]; then
    _ep=$(awk -F= '/^warpEndpoint=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
    [ -n "$_ep" ] && { printf '%s' "$_ep"; return; }
  fi
  if [ -s "$WORK_DIR/outbound.json" ]; then
    _jq=$(_jq_bin 2>/dev/null) || true
    if [ -n "$_jq" ] && [ -x "$_jq" ]; then
      _ep=$("$_jq" -r '.outbounds[]? | select(.tag=="wireguard") | .settings.peers[0].endpoint // empty' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
      [ -n "$_ep" ] && [ "$_ep" != "null" ] && { printf '%s' "$_ep"; return; }
    fi
  fi
  pick_warp_endpoint
}

# 通过临时 Xray socks 探测当前 WARP 出口公网 IP（依赖已写入的 outbound.json）
# 结果写入 PROBED_WARP_EXIT_IP；失败返回 1
probe_warp_exit_ip() {
  local _jq _xray _cfg _port _pid _ip _url _socks
  local -a _urls
  PROBED_WARP_EXIT_IP=''
  _jq=$(_jq_bin 2>/dev/null) || return 1
  _xray=''
  [ -x "$WORK_DIR/xray" ] && _xray="$WORK_DIR/xray"
  [ -z "$_xray" ] && [ -x "$TEMP_DIR/xray" ] && _xray="$TEMP_DIR/xray"
  [ -n "$_xray" ] || return 1
  [ -s "$WORK_DIR/outbound.json" ] || return 1

  mkdir -p "$TEMP_DIR" 2>/dev/null || true
  _port=$((18000 + RANDOM % 1000))
  _cfg="$TEMP_DIR/warp-probe-$$.json"
  # 合并 wireguard + warp-IPv4 出站，挂一个本地 socks 入站
  "$_jq" -n \
    --slurpfile ob "$WORK_DIR/outbound.json" \
    --argjson port "$_port" '
    ($ob[0].outbounds // []) as $outs
    | {
        log: {loglevel: "none"},
        inbounds: [{
          listen: "127.0.0.1",
          port: $port,
          protocol: "socks",
          settings: {udp: true, auth: "noauth"},
          tag: "probe-in"
        }],
        outbounds: (
          [ $outs[] | select(.tag == "wireguard" or .tag == "warp-IPv4") ]
          + [{protocol:"freedom", tag:"direct"}]
        ),
        routing: {
          domainStrategy: "AsIs",
          rules: [{type:"field", inboundTag:["probe-in"], outboundTag:"warp-IPv4"}]
        }
      }
  ' > "$_cfg" 2>/dev/null || return 1

  "$_xray" run -c "$_cfg" >/dev/null 2>&1 &
  _pid=$!
  sleep 1
  if ! kill -0 "$_pid" 2>/dev/null; then
    rm -f "$_cfg"
    return 1
  fi

  _socks="127.0.0.1:${_port}"
  _urls=(
    'https://api.ipify.org'
    'https://ipv4.icanhazip.com'
    'https://ifconfig.me/ip'
    'https://ip.sb'
  )
  _ip=''
  for _url in "${_urls[@]}"; do
    if command -v curl >/dev/null 2>&1; then
      _ip=$(curl -sS --max-time 8 --proxy "socks5h://${_socks}" "$_url" 2>/dev/null | tr -d '[:space:]')
    else
      _ip=$(wget -qO- --timeout=8 -e "use_proxy=yes" -e "https_proxy=socks5h://${_socks}" "$_url" 2>/dev/null | tr -d '[:space:]')
    fi
    # 粗校验 IPv4
    if [[ "$_ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      break
    fi
    _ip=''
  done

  kill "$_pid" 2>/dev/null || true
  wait "$_pid" 2>/dev/null || true
  rm -f "$_cfg"
  [ -n "$_ip" ] || return 1
  PROBED_WARP_EXIT_IP="$_ip"
  return 0
}

# 通过临时 socks 探测指定 outbound 标签对 URL 列表的可达性
# $1=outboundTag  $2...=urls；成功把 IP/响应写入 PROBED_OUTBOUND_IP 并返回 0
_probe_via_socks_tag() {
  local _tag="$1"; shift
  local _jq _xray _cfg _port _pid _url _socks _ip _resp
  local -a _urls=("$@")
  PROBED_OUTBOUND_IP=''
  _jq=$(_jq_bin 2>/dev/null) || return 1
  _xray=''
  [ -x "$WORK_DIR/xray" ] && _xray="$WORK_DIR/xray"
  [ -z "$_xray" ] && [ -x "$TEMP_DIR/xray" ] && _xray="$TEMP_DIR/xray"
  [ -n "$_xray" ] || return 1
  [ -s "$WORK_DIR/outbound.json" ] || return 1
  [ -n "$_tag" ] || return 1

  mkdir -p "$TEMP_DIR" 2>/dev/null || true
  _port=$((18000 + RANDOM % 1000))
  _cfg="$TEMP_DIR/ob-probe-$$-${_tag}.json"
  "$_jq" -n \
    --slurpfile ob "$WORK_DIR/outbound.json" \
    --argjson port "$_port" \
    --arg tag "$_tag" '
    ($ob[0].outbounds // []) as $outs
    | {
        log: {loglevel: "none"},
        inbounds: [{
          listen: "127.0.0.1",
          port: $port,
          protocol: "socks",
          settings: {udp: true, auth: "noauth"},
          tag: "probe-in"
        }],
        outbounds: (
          if $tag == "direct" then
            [ $outs[] | select(.tag == "direct") ]
            + [{protocol:"freedom", tag:"direct-fallback"}]
          else
            [ $outs[] | select(.tag == "wireguard" or .tag == $tag) ]
            + [{protocol:"freedom", tag:"direct"}]
          end
        ),
        routing: {
          domainStrategy: "AsIs",
          rules: [{type:"field", inboundTag:["probe-in"], outboundTag:$tag}]
        }
      }
  ' > "$_cfg" 2>/dev/null || return 1

  "$_xray" run -c "$_cfg" >/dev/null 2>&1 &
  _pid=$!
  sleep 1
  if ! kill -0 "$_pid" 2>/dev/null; then
    rm -f "$_cfg"
    return 1
  fi

  _socks="127.0.0.1:${_port}"
  _ip=''
  for _url in "${_urls[@]}"; do
    _resp=''
    if command -v curl >/dev/null 2>&1; then
      _resp=$(curl -sS --max-time 10 --proxy "socks5h://${_socks}" "$_url" 2>/dev/null | tr -d '[:space:]')
    else
      _resp=$(wget -qO- --timeout=10 -e "use_proxy=yes" -e "https_proxy=socks5h://${_socks}" "$_url" 2>/dev/null | tr -d '[:space:]')
    fi
    # IPv4 / IPv6 粗校验
    if [[ "$_resp" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] \
       || [[ "$_resp" =~ ^[0-9a-fA-F:]+$ && "$_resp" == *:* ]]; then
      _ip="$_resp"
      break
    fi
  done

  kill "$_pid" 2>/dev/null || true
  wait "$_pid" 2>/dev/null || true
  rm -f "$_cfg"
  [ -n "$_ip" ] || return 1
  PROBED_OUTBOUND_IP="$_ip"
  return 0
}

# 一键方案 B：本地临时 socks 探测直连/WARP 出口（与 VPS 本机 curl -6 无关）
probe_outbound_exit() {
  local _jq _cur_direct _cur_warp _ds_direct _ds_warp _ip _what
  local -a _dual_urls _v6_urls

  [ ! -d "$WORK_DIR" ] && error " $(text 39) "
  [ ! -s "$WORK_DIR/outbound.json" ] && error " $(text 39) "
  _jq=$(_jq_bin) || error " $(text 39) "

  _cur_direct=$(outbound_prefer_label "$(get_outbound_prefer direct)")
  _cur_warp=$(outbound_prefer_label "$(get_outbound_prefer warp)")
  _ds_direct=$("$_jq" -r '.outbounds[]? | select(.tag=="direct") | .settings.domainStrategy // "AsIs(default)"' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
  _ds_warp=$("$_jq" -r '.outbounds[]? | select(.tag=="warp-IPv4") | .settings.domainStrategy // "AsIs(default)"' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
  _ds_direct=${_ds_direct:-AsIs(default)}
  _ds_warp=${_ds_warp:-AsIs(default)}

  info "\n $(text 168) "
  info " $(text 169) "

  # 1) 本机原生（帮助区分 curl -6 失败）
  _ip=''
  if command -v curl >/dev/null 2>&1; then
    _ip=$(curl -4 -sS --max-time 5 https://api.ipify.org 2>/dev/null | tr -d '[:space:]')
  else
    _ip=$(wget -4 -qO- --timeout=5 https://api.ipify.org 2>/dev/null | tr -d '[:space:]')
  fi
  if [ -n "$_ip" ]; then
    info " $(text 170) "
  else
    _what='native IPv4' && warning " $(text 177) "
  fi

  _ip=''
  if command -v curl >/dev/null 2>&1; then
    _ip=$(curl -6 -sS --max-time 5 https://api64.ipify.org 2>/dev/null | tr -d '[:space:]')
  else
    _ip=$(wget -6 -qO- --timeout=5 https://api64.ipify.org 2>/dev/null | tr -d '[:space:]')
  fi
  if [ -n "$_ip" ]; then
    info " $(text 171) "
  else
    warning " $(text 172) "
  fi

  _dual_urls=(
    'https://api64.ipify.org'
    'https://ifconfig.co/ip'
    'https://api.ipify.org'
  )
  _v6_urls=(
    'https://ipv6.icanhazip.com'
    'https://api6.ipify.org'
  )

  # 2) 经 WARP（warp-IPv4 标签，策略已含 UseIPv6v4 等）
  local _warp_dual_ok=false _warp_v6_ok=false
  if _probe_via_socks_tag 'warp-IPv4' "${_dual_urls[@]}"; then
    _ip="$PROBED_OUTBOUND_IP"
    info " $(text 173) "
    _warp_dual_ok=true
  else
    _what='WARP dual-stack' && warning " $(text 177) "
  fi
  if _probe_via_socks_tag 'warp-IPv4' "${_v6_urls[@]}"; then
    _ip="$PROBED_OUTBOUND_IP"
    info " $(text 174) "
    _warp_v6_ok=true
  else
    _what='WARP IPv6-only' && warning " $(text 177) "
  fi

  # 3) 经直连
  local _dir_dual_ok=false _dir_v6_ok=false
  if _probe_via_socks_tag 'direct' "${_dual_urls[@]}"; then
    _ip="$PROBED_OUTBOUND_IP"
    info " $(text 175) "
    _dir_dual_ok=true
  else
    _what='direct dual-stack' && warning " $(text 177) "
  fi
  if _probe_via_socks_tag 'direct' "${_v6_urls[@]}"; then
    _ip="$PROBED_OUTBOUND_IP"
    info " $(text 176) "
    _dir_v6_ok=true
  else
    _what='direct IPv6-only' && warning " $(text 177) "
  fi

  if $_warp_dual_ok && ! $_warp_v6_ok; then
    hint " $(text 178) "
  fi
  if ! $_warp_dual_ok && ! $_warp_v6_ok; then
    hint " $(text 179) "
  fi
  info " $(text 180) \n"
}

# 更换 WARP Endpoint（不换账号；有时会换出口 PoP，不保证）
change_warp_endpoint() {
  local _jq _cur _input _new _old _i _old_ip _new_ip

  [ ! -d "$WORK_DIR" ] && error " $(text 39) "
  [ ! -s "$WORK_DIR/inbound.json" ] && error " $(text 39) "
  _jq=$(_jq_bin) || error " $(text 39) "

  _cur=$(get_current_warp_endpoint)
  _old="$_cur"
  hint "\n $(text 133) \n"
  hint " $(text 141) "
  for _i in "${!WARP_ENDPOINT_CANDIDATES[@]}"; do
    hint " $((_i + 1)). ${WARP_ENDPOINT_CANDIDATES[_i]} "
  done
  reading "\n $(text 134) " _input
  [ -z "$_input" ] && info " $(text 137) " && return 0

  if [ "$_input" = "0" ]; then
    _new=$(pick_random_warp_endpoint "$_old")
  elif [[ "$_input" =~ ^[1-9][0-9]*$ ]] && [ "$_input" -le "${#WARP_ENDPOINT_CANDIDATES[@]}" ]; then
    _new="${WARP_ENDPOINT_CANDIDATES[$((_input - 1))]}"
  else
    _new="$_input"
  fi
  is_valid_warp_endpoint "$_new" || error " $(text 135) "
  if [ "$_new" = "$_old" ]; then
    info " $(text 137) "
    return 0
  fi

  # 换前探测（失败忽略）
  _old_ip=''
  if probe_warp_exit_ip; then
    _old_ip="$PROBED_WARP_EXIT_IP"
  fi

  WARP_ENDPOINT="$_new"
  write_custom 'warpEndpoint' "$_new"
  # 复用已有账号凭证，只改 endpoint 后重写 outbound
  unset WARP_SECRET_KEY WARP_ADDR_V4 WARP_ADDR_V6 WARP_RESERVED
  write_outbound_json || error " $(text 38) "

  info " $(text 136) "
  cmd_systemctl restart xray
  sleep 2
  if cmd_systemctl status xray &>/dev/null; then
    info "\n Xray $(text 28) $(text 37) \n"
  else
    warning "\n Xray $(text 27) $(text 38) \n"
  fi

  # 换后探测
  if probe_warp_exit_ip; then
    _new_ip="$PROBED_WARP_EXIT_IP"
    _old_ip=${_old_ip:-(unknown)}
    info " $(text 139) "
  else
    warning " $(text 144) "
  fi
}

# 单次：清凭证 → 可选轮换 endpoint → 强制重注册 → 写 outbound
# 成功返回 0；设置 RENEW_WARP_KIND
_renew_warp_account_once() {
  local _rotate="${1:-1}" _old_sk _new_sk _jq _old_ep _new_ep _old _new
  _jq=$(_jq_bin) || return 1

  _old_sk=''
  if [ -s "$WORK_DIR/outbound.json" ]; then
    _old_sk=$("$_jq" -r '.outbounds[]? | select(.tag=="wireguard") | .settings.secretKey // empty' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
  fi
  [ -z "$_old_sk" ] && [ -s "$CUSTOM_FILE" ] && \
    _old_sk=$(awk -F= '/^warpSecretKey=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)

  # 清掉 custom 中的旧凭证；endpoint 由 rotate 决定是否保留
  if [ -s "$CUSTOM_FILE" ]; then
    sed -i '/^warpSecretKey=/d;/^warpAddrV4=/d;/^warpAddrV6=/d;/^warpReserved=/d;/^warpAccount=/d' "$CUSTOM_FILE" 2>/dev/null || true
  fi
  unset WARP_SECRET_KEY WARP_ADDR_V4 WARP_ADDR_V6 WARP_RESERVED

  if [ "$_rotate" = "1" ]; then
    _old_ep=$(get_current_warp_endpoint 2>/dev/null || true)
    # 清除内存/custom 锁定的 endpoint，再随机换一个
    unset WARP_ENDPOINT
    if [ -s "$CUSTOM_FILE" ]; then
      sed -i '/^warpEndpoint=/d' "$CUSTOM_FILE" 2>/dev/null || true
    fi
    rotate_warp_endpoint "$_old_ep" || true
    _new_ep="${ROTATED_WARP_ENDPOINT:-$(pick_warp_endpoint)}"
    if [ -n "$_old_ep" ] && [ -n "$_new_ep" ] && [ "$_old_ep" != "$_new_ep" ]; then
      _old="$_old_ep"; _new="$_new_ep"
      hint " $(text 143) "
    fi
  fi

  WARP_FORCE_REREG=1
  write_outbound_json || { unset WARP_FORCE_REREG; return 1; }
  unset WARP_FORCE_REREG

  _new_sk=$("$_jq" -r '.outbounds[]? | select(.tag=="wireguard") | .settings.secretKey // empty' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
  RENEW_WARP_KIND=$(awk -F= '/^warpAccount=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
  RENEW_WARP_KIND=${RENEW_WARP_KIND:-unknown}
  if [ -n "$_new_sk" ] && [ "$_new_sk" = "$WARP_SHARED_SECRET_KEY" ]; then
    RENEW_WARP_KIND='shared'
  elif [ -n "$_new_sk" ] && [ "$_new_sk" != "$_old_sk" ]; then
    RENEW_WARP_KIND='independent'
  fi
  return 0
}

# 重新注册 free WARP 账号并重写 outbound（换身份 + 轮换 Endpoint，尽量换出口 IP）
# 用法: renew_warp_account [force]
#   force: 跳过确认（CLI 非交互场景可传）
# 环境变量:
#   WARP_REREG_TRIES=N  最多尝试轮数（默认 3）
renew_warp_account() {
  local _force="${1:-}" _confirm _kind _jq _tries _i _old_ip _new_ip _changed

  [ ! -d "$WORK_DIR" ] && error " $(text 39) "
  [ ! -s "$WORK_DIR/inbound.json" ] && error " $(text 39) "
  _jq=$(_jq_bin) || error " $(text 39) "

  _tries=${WARP_REREG_TRIES:-$WARP_REREG_TRIES_DEFAULT}
  [[ "$_tries" =~ ^[1-9][0-9]*$ ]] || _tries=$WARP_REREG_TRIES_DEFAULT
  [ "$_tries" -gt 8 ] && _tries=8

  if [ "$_force" != "force" ]; then
    reading " $(text 145) " _confirm
    [[ ! "${_confirm,,}" =~ ^y(es)?$ ]] && info " $(text 131) " && return 0
  fi

  # 换前探测旧出口（失败忽略）
  _old_ip=''
  hint " $(text 138) "
  if probe_warp_exit_ip; then
    _old_ip="$PROBED_WARP_EXIT_IP"
    hint "  (current: ${_old_ip}) "
  fi

  _changed=false
  _new_ip=''
  _kind='unknown'
  for ((_i=1; _i<=_tries; _i++)); do
    hint " $(text 142) "
    _renew_warp_account_once 1 || continue
    _kind="$RENEW_WARP_KIND"

    cmd_systemctl restart xray
    sleep 2
    if ! cmd_systemctl status xray &>/dev/null; then
      warning "\n Xray $(text 27) $(text 38) \n"
      continue
    fi

    # 无旧 IP 时：至少完成 1 轮即结束；有旧 IP 时尽量换到不同
    if probe_warp_exit_ip; then
      _new_ip="$PROBED_WARP_EXIT_IP"
      if [ -z "$_old_ip" ] || [ "$_new_ip" != "$_old_ip" ]; then
        _changed=true
        break
      fi
    else
      # 探测失败但账号已换：首轮即可结束，避免死循环
      if [ "$_i" -ge "$_tries" ] || [ -z "$_old_ip" ]; then
        break
      fi
    fi
    # 轮间稍等，降低 API 限流概率
    [ "$_i" -lt "$_tries" ] && sleep 2
  done

  info " $(text 130) "
  if cmd_systemctl status xray &>/dev/null; then
    info "\n Xray $(text 28) $(text 37) \n"
  else
    warning "\n Xray $(text 27) $(text 38) \n"
  fi

  if [ -n "$_new_ip" ]; then
    _old_ip=${_old_ip:-(unknown)}
    info " $(text 139) "
    if [ "$_changed" = false ] && [ "$_old_ip" = "$_new_ip" ]; then
      warning " $(text 140) "
    fi
  elif [ -n "$_old_ip" ]; then
    warning " $(text 144) "
  fi
}

# 归一化出站 IP 优先策略：auto | ipv4 | ipv6
_normalize_outbound_prefer() {
  case "${1,,}" in
    ipv4|v4|4) printf '%s' 'ipv4' ;;
    ipv6|v6|6) printf '%s' 'ipv6' ;;
    *) printf '%s' 'auto' ;;
  esac
}

# 读取出站 IP 优先：$1 = direct | warp
# 优先独立键；兼容旧版 outboundPrefer / OUTBOUND_PREFER
get_outbound_prefer() {
  local _scope="${1:-direct}" _p=''
  case "$_scope" in
    warp)
      if [ -n "${OUTBOUND_PREFER_WARP:-}" ]; then
        _p="$OUTBOUND_PREFER_WARP"
      elif [ -s "$CUSTOM_FILE" ]; then
        _p=$(awk -F= '/^outboundPreferWarp=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
      fi
      ;;
    *)
      if [ -n "${OUTBOUND_PREFER_DIRECT:-}" ]; then
        _p="$OUTBOUND_PREFER_DIRECT"
      elif [ -s "$CUSTOM_FILE" ]; then
        _p=$(awk -F= '/^outboundPreferDirect=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
      fi
      ;;
  esac
  # 兼容旧版统一键
  if [ -z "$_p" ]; then
    if [ -n "${OUTBOUND_PREFER:-}" ]; then
      _p="$OUTBOUND_PREFER"
    elif [ -s "$CUSTOM_FILE" ]; then
      _p=$(awk -F= '/^outboundPrefer=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
    fi
  fi
  _normalize_outbound_prefer "$_p"
}

# 策略显示名
outbound_prefer_label() {
  case "${1:-auto}" in
    ipv4) text 154 ;;
    ipv6) text 155 ;;
    *) text 153 ;;
  esac
}

# 根据 prefer 得到 freedom domainStrategy
# ipv6 → UseIPv6v4：有 AAAA 则只用 IPv6，没有才回落 IPv4（真正的 v6 优先）
# ipv4 → UseIPv4v6：对称
# auto+warp → UseIPv4（历史默认，最稳）
# auto+direct → 空（不写，系统默认）
# 注意：WARP 出站带 dialerProxy，Xray 会禁用 Happy Eyeballs，且 UseIP 会在双栈结果里随机选 IP，
# 所以不能靠 HE / UseIP 实现「优先」，必须用 UseIPv6v4 / UseIPv4v6。
_prefer_to_domain_strategy() {
  local _p="$1" _mode="${2:-direct}"
  case "$_p" in
    ipv6) printf '%s' 'UseIPv6v4' ;;
    ipv4) printf '%s' 'UseIPv4v6' ;;
    *)
      if [ "$_mode" = 'warp' ]; then
        printf '%s' 'UseIPv4'
      else
        printf '%s' ''
      fi
      ;;
  esac
}

# 根据当前 inbound.json 重写 outbound.json（独立 WARP + inboundTag 分流）
write_outbound_json() {
  local _jq _out4 _out6 _rules _rsv1 _rsv2 _rsv3 _ep _mtu _ka
  local _prefer_direct _prefer_warp _direct_settings _direct_ds _warp_main_ds _warp6_ds
  _jq=$(_jq_bin) || return 1

  ensure_warp_credentials || true
  WARP_SECRET_KEY=${WARP_SECRET_KEY:-$WARP_SHARED_SECRET_KEY}
  WARP_ADDR_V4=${WARP_ADDR_V4:-$WARP_SHARED_ADDR_V4}
  WARP_ADDR_V6=${WARP_ADDR_V6:-$WARP_SHARED_ADDR_V6}
  WARP_RESERVED=${WARP_RESERVED:-$WARP_SHARED_RESERVED}
  _ep=${WARP_ENDPOINT:-$(pick_warp_endpoint)}
  _mtu=${WARP_MTU:-$WARP_MTU_DEFAULT}
  _ka=${WARP_KEEPALIVE:-$WARP_KEEPALIVE_DEFAULT}
  IFS=',' read -r _rsv1 _rsv2 _rsv3 <<< "${WARP_RESERVED}"
  _rsv1=${_rsv1:-78}; _rsv2=${_rsv2:-135}; _rsv3=${_rsv3:-76}

  # 直连 / WARP 出站 IP 优先独立控制（UseIPv6v4 / UseIPv4v6，解析级优先+无记录回落）
  _prefer_direct=$(get_outbound_prefer direct)
  _prefer_warp=$(get_outbound_prefer warp)
  _direct_ds=$(_prefer_to_domain_strategy "$_prefer_direct" direct)
  _warp_main_ds=$(_prefer_to_domain_strategy "$_prefer_warp" warp)
  # warp-IPv6 标签：供 OpenAI 等显式规则；prefer 时与主策略一致，auto 时强制 v6
  case "$_prefer_warp" in
    ipv6) _warp6_ds='UseIPv6v4' ;;
    ipv4) _warp6_ds='UseIPv4v6' ;;
    *) _warp6_ds='UseIPv6' ;;
  esac
  if [ -n "$_direct_ds" ]; then
    _direct_settings=$'            "settings": {\n                "domainStrategy": "'"${_direct_ds}"$'"\n            },'
  else
    _direct_settings=""
  fi

  _out4="${CHAT_GPT_OUT_V4:-}"
  _out6="${CHAT_GPT_OUT_V6:-}"
  # 已安装场景：若未设置，沿用现有 outbound 的 OpenAI 路由；否则默认 direct
  if [ -z "$_out4" ] || [ -z "$_out6" ]; then
    if [ -s "$WORK_DIR/outbound.json" ]; then
      [ -z "$_out4" ] && _out4=$("$_jq" -r '[.routing.rules[]? | select(.domain[]? == "api.openai.com") | .outboundTag] | .[0] // empty' "$WORK_DIR/outbound.json" 2>/dev/null)
      [ -z "$_out6" ] && _out6=$("$_jq" -r '[.routing.rules[]? | select((.domain // []) | index("geosite:openai")) | .outboundTag] | .[0] // empty' "$WORK_DIR/outbound.json" 2>/dev/null)
    fi
  fi
  _out4=${_out4:-direct}
  _out6=${_out6:-direct}
  # *-warp 始终走 warp-IPv4 标签（domainStrategy 由 WARP 优先策略控制）
  _rules=$("$_jq" -c --arg out4 "$_out4" --arg out6 "$_out6" '
    [
      {type:"field", domain:["api.openai.com"], outboundTag:$out4},
      {type:"field", domain:["geosite:openai"], outboundTag:$out6}
    ]
    + [.inbounds[]
        | select((.tag | split(" ")[-1]) | endswith("-warp"))
        | {type:"field", inboundTag:[.tag], outboundTag:"warp-IPv4"}]
    + [.inbounds[]
        | select((.tag | split(" ")[-1]) | endswith("-warp") | not)
        | {type:"field", inboundTag:[.tag], outboundTag:"direct"}]
  ' "$WORK_DIR/inbound.json" 2>/dev/null)
  [ -z "$_rules" ] && _rules="[{\"type\":\"field\",\"domain\":[\"api.openai.com\"],\"outboundTag\":\"${_out4}\"},{\"type\":\"field\",\"domain\":[\"geosite:openai\"],\"outboundTag\":\"${_out6}\"}]"

  cat > $WORK_DIR/outbound.json << EOF
{
    "outbounds": [
        {
            "protocol": "freedom",
${_direct_settings}
            "tag": "direct"
        },
        {
            "protocol": "blackhole",
            "settings": {

            },
            "tag": "block"
        },
        {
            "protocol": "wireguard",
            "tag": "wireguard",
            "settings": {
                "secretKey": "${WARP_SECRET_KEY}",
                "address": [
                    "${WARP_ADDR_V4}",
                    "${WARP_ADDR_V6}"
                ],
                "peers": [
                    {
                        "publicKey": "${WARP_PEER_PUBLIC_KEY}",
                        "allowedIPs": [
                            "0.0.0.0/0",
                            "::/0"
                        ],
                        "endpoint": "${_ep}",
                        "keepAlive": ${_ka}
                    }
                ],
                "reserved": [
                    ${_rsv1},
                    ${_rsv2},
                    ${_rsv3}
                ],
                "mtu": ${_mtu},
                "domainStrategy": "ForceIPv4",
                "noKernelTun": true
            }
        },
        {
            "protocol": "freedom",
            "tag": "warp-IPv4",
            "settings": {
                "domainStrategy": "${_warp_main_ds}"
            },
            "streamSettings": {
                "sockopt": {
                    "dialerProxy": "wireguard"
                }
            }
        },
        {
            "protocol": "freedom",
            "tag": "warp-IPv6",
            "settings": {
                "domainStrategy": "${_warp6_ds}"
            },
            "streamSettings": {
                "sockopt": {
                    "dialerProxy": "wireguard"
                }
            }
        }
    ],
    "routing": {
        "domainStrategy": "AsIs",
        "rules": ${_rules}
    }
}
EOF
}

# 菜单 / argox -i：直连与 WARP 出站 IP 优先可分开设置
change_outbound_prefer() {
  local _old_d _old_w _new _new_d _new_w _input _target
  local _cur_direct _cur_warp _old _new_label _scope

  [ ! -d "$WORK_DIR" ] && error " $(text 39) "
  [ ! -s "$WORK_DIR/inbound.json" ] && error " $(text 39) "

  _old_d=$(get_outbound_prefer direct)
  _old_w=$(get_outbound_prefer warp)
  _cur_direct=$(outbound_prefer_label "$_old_d")
  _cur_warp=$(outbound_prefer_label "$_old_w")
  hint "\n $(text 152) \n"
  hint " 1. $(text 161) "
  hint " 2. $(text 162) "
  hint " 3. $(text 163) "
  reading "\n $(text 160) " _target

  case "$_target" in
    1|direct|d) _target=direct ;;
    2|warp|w) _target=warp ;;
    3|both|all|a) _target=both ;;
    '') info " $(text 158) "; return 0 ;;
    *) info " $(text 158) "; return 0 ;;
  esac

  hint "\n 1. $(text 153) "
  hint " 2. $(text 154) "
  hint " 3. $(text 155) "
  reading "\n $(text 156) " _input

  case "$_input" in
    1) _new=auto ;;
    2) _new=ipv4 ;;
    3) _new=ipv6 ;;
    '') info " $(text 158) "; return 0 ;;
    *)
      case "${_input,,}" in
        auto|0) _new=auto ;;
        ipv4|v4|4) _new=ipv4 ;;
        ipv6|v6|6) _new=ipv6 ;;
        *) info " $(text 158) "; return 0 ;;
      esac
      ;;
  esac

  _new_d="$_old_d"
  _new_w="$_old_w"
  case "$_target" in
    direct) _new_d="$_new" ;;
    warp) _new_w="$_new" ;;
    both) _new_d="$_new"; _new_w="$_new" ;;
  esac

  if [ "$_new_d" = "$_old_d" ] && [ "$_new_w" = "$_old_w" ]; then
    info " $(text 158) "
    return 0
  fi

  # 仅直连选 IPv6 时提示本机公网 IPv6（WARP 走隧道，不依赖 VPS 公网 v6）
  if [ "$_new_d" = "ipv6" ] && [ "$_new_d" != "$_old_d" ]; then
    if [ -z "${WAN6:-}" ]; then
      if command -v ip >/dev/null 2>&1; then
        ip -6 route show default >/dev/null 2>&1 || warning " $(text 159) "
      else
        warning " $(text 159) "
      fi
    fi
  fi

  OUTBOUND_PREFER_DIRECT="$_new_d"
  OUTBOUND_PREFER_WARP="$_new_w"
  # 清理旧统一键，避免覆盖新独立键
  if [ -s "$CUSTOM_FILE" ]; then
    sed -i '/^outboundPrefer=/d' "$CUSTOM_FILE" 2>/dev/null || true
  fi
  unset OUTBOUND_PREFER
  write_custom 'outboundPreferDirect' "$_new_d"
  write_custom 'outboundPreferWarp' "$_new_w"
  write_outbound_json || error " $(text 38) "

  case "$_target" in
    direct)
      _scope=$(text 164)
      _old=$(outbound_prefer_label "$_old_d")
      _new_label=$(outbound_prefer_label "$_new_d")
      ;;
    warp)
      _scope=$(text 165)
      _old=$(outbound_prefer_label "$_old_w")
      _new_label=$(outbound_prefer_label "$_new_w")
      ;;
    both)
      _scope=$(text 166)
      _old="$(outbound_prefer_label "$_old_d") / $(outbound_prefer_label "$_old_w")"
      _new_label="$(outbound_prefer_label "$_new_d") / $(outbound_prefer_label "$_new_w")"
      ;;
  esac
  _new="$_new_label"
  info " $(text 157) "
  cmd_systemctl restart xray
  sleep 2
  if cmd_systemctl status xray &>/dev/null; then
    info "\n Xray $(text 28) $(text 37) \n"
  else
    warning "\n Xray $(text 27) $(text 38) \n"
    return 0
  fi
  local _probe_now
  reading " $(text 181) " _probe_now
  [[ "${_probe_now,,}" =~ ^y(es)?$ ]] && probe_outbound_exit
}

# 读取或更新 custom 文件中的 key=value（可用 . $CUSTOM_FILE 批量加载）
write_custom() {
  local _KEY="$1" _VAL="$2"
  if [ -s "$CUSTOM_FILE" ] && grep -q "^${_KEY}=" "$CUSTOM_FILE"; then
    sed -i "s|^${_KEY}=.*|${_KEY}=${_VAL}|" "$CUSTOM_FILE"
  else
    echo "${_KEY}=${_VAL}" >> "$CUSTOM_FILE"
  fi
}

# 选择中英语言
select_language() {
  if [ -z "$L" ]; then
    local _LANG_IN_CUSTOM
    [ -s "$CUSTOM_FILE" ] && _LANG_IN_CUSTOM=$(awk -F= '/^language=/{print $2}' "$CUSTOM_FILE")
    case "${_LANG_IN_CUSTOM,,}" in
      e|english ) L=E ;;
      c|chinese ) L=C ;;
      * ) [ -z "$L" ] && L=E && ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL" && hint "\n $(text 0) \n" && reading " $(text 24) " LANGUAGE
      [ "$LANGUAGE" = 2 ] && L=C ;;
    esac
  fi
}

# 只允许 root 用户安装脚本
check_root() {
  [ "$(id -u)" != 0 ] && error "\n $(text 47) \n"
}

# 判断处理器架构
check_arch() {
  case $(uname -m) in
    aarch64|arm64 )
      ARGO_ARCH=arm64; XRAY_ARCH=arm64-v8a; JQ_ARCH=arm64; QRENCODE_ARCH=arm64
      ;;
    x86_64|amd64 )
      ARGO_ARCH=amd64; XRAY_ARCH=64; JQ_ARCH=amd64; QRENCODE_ARCH=amd64
      ;;
    armv7l )
      ARGO_ARCH=arm; XRAY_ARCH=arm32-v7a; JQ_ARCH=armhf; QRENCODE_ARCH=arm
      ;;
    * )
      error " $(text 25) "
  esac
}

# 进程兜底判断服务是否在跑（systemctl 短暂 inactive / failed 时仍可能已有进程）
is_process_running() {
  case "$1" in
    argo) pgrep -f "$WORK_DIR/cloudflared" >/dev/null 2>&1 ;;
    xray) pgrep -f "$WORK_DIR/xray" >/dev/null 2>&1 ;;
    *) return 1 ;;
  esac
}

# 多轮拉起服务：处理 failed 状态、Try 隧道依赖 Nginx、短暂启动延迟
ensure_service_running() {
  local _app="$1"
  local _tries="${2:-3}"
  local _i _bin

  for ((_i=1; _i<=_tries; _i++)); do
    if cmd_systemctl status "$_app" &>/dev/null || is_process_running "$_app"; then
      return 0
    fi

    if [ "$_app" = 'argo' ]; then
      _bin="$WORK_DIR/cloudflared"
      [ ! -x "$_bin" ] && return 1
      # Try 隧道回源到本机 Nginx，先确保 Nginx 在跑
      if [ -s "$WORK_DIR/nginx.conf" ] && ! pgrep -f "nginx: master process" >/dev/null 2>&1; then
        $(command -v nginx) -c "$WORK_DIR/nginx.conf" >/dev/null 2>&1 || true
      fi
      # Json 隧道依赖 tunnel.yml / tunnel.json
      if grep -qs "${DAEMON_RUN_PATTERN}.*--config" "${ARGO_DAEMON_FILE}" 2>/dev/null; then
        [ ! -s "$WORK_DIR/tunnel.yml" ] && [ -s "$WORK_DIR/tunnel.json" ] && json_argo
        [ ! -s "$WORK_DIR/tunnel.yml" ] && return 1
      fi
    elif [ "$_app" = 'xray' ]; then
      _bin="$WORK_DIR/xray"
      [ ! -x "$_bin" ] && return 1
      [ ! -s "$WORK_DIR/inbound.json" ] && return 1
    fi

    if [ "$_i" -eq 1 ]; then
      cmd_systemctl enable "$_app"
    else
      cmd_systemctl restart "$_app"
    fi
    sleep $((_i + 1))
  done

  cmd_systemctl status "$_app" &>/dev/null || is_process_running "$_app"
}

# 输出服务启动失败诊断，便于定位 cloudflared/xray 起不来的原因
show_service_diag() {
  local _app="$1"
  local _unit_file _log_file _lines
  warning "\n $(text 149) "
  hint " $(text 150) "

  if [ "$_app" = 'argo' ]; then
    _unit_file="${ARGO_DAEMON_FILE}"
    _log_file="$WORK_DIR/argo.log"
    if [ -x "$WORK_DIR/cloudflared" ]; then
      hint " cloudflared: $($WORK_DIR/cloudflared -v 2>/dev/null | head -1)"
    else
      warning " cloudflared binary missing/not executable: $WORK_DIR/cloudflared"
    fi
  else
    _unit_file="${XRAY_DAEMON_FILE}"
    _log_file="$WORK_DIR/xray.log"
    if [ -x "$WORK_DIR/xray" ]; then
      hint " xray: $($WORK_DIR/xray version 2>/dev/null | head -1)"
    else
      warning " xray binary missing/not executable: $WORK_DIR/xray"
    fi
  fi

  if [ -s "$_unit_file" ]; then
    hint " unit: $_unit_file"
    grep -E "^(ExecStart|command=|command_args=|Restart=)" "$_unit_file" 2>/dev/null | sed 's/^/  /'
  fi

  if [ "$SYSTEM" != 'Alpine' ] && command -v systemctl >/dev/null 2>&1; then
    systemctl status "$_app" --no-pager -l 2>/dev/null | sed -n '1,20p' | sed 's/^/  /'
    _lines=$(journalctl -u "$_app" -n 20 --no-pager 2>/dev/null)
    [ -n "$_lines" ] && printf '%s\n' "$_lines" | sed 's/^/  /'
  elif [ -s "$_log_file" ]; then
    tail -n 20 "$_log_file" 2>/dev/null | sed 's/^/  /'
  fi
}

# 查安装及运行状态，下标0: argo，下标1: xray，下标2: nginx；状态码: 26 未安装， 27 已安装未运行， 28 运行中
check_install() {
  [ -s $WORK_DIR/nginx.conf ] && IS_NGINX=is_nginx || IS_NGINX=no_nginx
  STATUS[0]=$(text 26)

  if [ -s ${ARGO_DAEMON_FILE} ]; then
    STATUS[0]=$(text 27)
    if cmd_systemctl status argo &>/dev/null || is_process_running argo; then
      STATUS[0]=$(text 28)
    fi
  fi
  STATUS[1]=$(text 26)
  if [ -s ${XRAY_DAEMON_FILE} ]; then
    ! grep -q "$WORK_DIR" ${XRAY_DAEMON_FILE} && error " $(text 53)\n $(grep "${DAEMON_RUN_PATTERN}" ${XRAY_DAEMON_FILE}) "
    STATUS[1]=$(text 27)
    if cmd_systemctl status xray &>/dev/null || is_process_running xray; then
      STATUS[1]=$(text 28)
    fi
  fi
  STATUS[2]=$(text 26)
  if [ "$IS_NGINX" = 'is_nginx' ]; then
    local _NGINX_PID=$(pgrep -f "nginx: master process" 2>/dev/null)
    [ -n "$_NGINX_PID" ] && STATUS[2]=$(text 28) || STATUS[2]=$(text 27)
  fi

  {
    wget --no-check-certificate --continue -qO $TEMP_DIR/clash ${GH_PROXY}${SUBSCRIBE_TEMPLATE}/clash 2>/dev/null &
    wget --no-check-certificate --continue -qO $TEMP_DIR/sing-box ${GH_PROXY}${SUBSCRIBE_TEMPLATE}/sing-box 2>/dev/null &
    wait
  } &

  mapfile -t CURRENT_PROTOCOLS < <(get_installed_protocols)

  [[ ${STATUS[0]} = "$(text 26)" ]] && [ ! -s $WORK_DIR/cloudflared ] && { wget --no-check-certificate -qO $TEMP_DIR/cloudflared ${GH_PROXY}https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-$ARGO_ARCH >/dev/null 2>&1 && chmod +x $TEMP_DIR/cloudflared >/dev/null 2>&1; }&
  [[ ${STATUS[1]} = "$(text 26)" ]] && [ ! -s $WORK_DIR/xray ] && { wget --no-check-certificate -qO $TEMP_DIR/Xray.zip ${GH_PROXY}https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-$XRAY_ARCH.zip >/dev/null 2>&1; unzip -qo $TEMP_DIR/Xray.zip xray *.dat -d $TEMP_DIR >/dev/null 2>&1; }&
  [ ! -s $WORK_DIR/jq ] && { wget --no-check-certificate --continue -qO $TEMP_DIR/jq ${GH_PROXY}https://github.com/jqlang/jq/releases/download/jq-1.7.1/jq-linux-$JQ_ARCH >/dev/null 2>&1 && chmod +x $TEMP_DIR/jq >/dev/null 2>&1; }&
  [ ! -s $WORK_DIR/qrencode ] && { wget --no-check-certificate --continue -qO $TEMP_DIR/qrencode ${GH_PROXY}https://github.com/fscarmen/client_template/raw/main/qrencode-go/qrencode-go-linux-$QRENCODE_ARCH >/dev/null 2>&1 && chmod +x $TEMP_DIR/qrencode >/dev/null 2>&1; }&
}

# 为了适配 alpine，定义 cmd_systemctl 的函数
cmd_systemctl() {
  nginx_run() {
    $(command -v nginx) -c $WORK_DIR/nginx.conf
  }

  nginx_stop() {
    local NGINX_PID=$(ps -eo pid,args | awk -v work_dir="$WORK_DIR" '$0~(work_dir"/nginx.conf"){print $1;exit}')
    ss -nltp | awk -v p="$NGINX_PID" '$0 ~ "pid=" p "," {print $6}' | tr ',' '\n' | awk -F= '/^pid=/{print $2}' | sort -u | xargs -r kill -9 >/dev/null 2>&1
  }

  [ -s $WORK_DIR/nginx.conf ] && local IS_NGINX=is_nginx || local IS_NGINX=no_nginx
  local ENABLE_DISABLE=$1
  local APP=$2
  if [ "$ENABLE_DISABLE" = 'enable' ]; then
    if [ "$SYSTEM" = 'Alpine' ]; then
      rc-service $APP start >/dev/null 2>&1
      rc-update add $APP default >/dev/null 2>&1
    elif [ "$IS_CENTOS" = 'CentOS7' ]; then
      systemctl daemon-reload
      systemctl reset-failed $APP >/dev/null 2>&1 || true
      systemctl enable --now $APP >/dev/null 2>&1
      [[ "$APP" = 'xray' && "$IS_NGINX" = 'is_nginx' ]] && [ -s $WORK_DIR/nginx.conf ] && nginx_run
    else
      systemctl daemon-reload
      systemctl reset-failed $APP >/dev/null 2>&1 || true
      systemctl enable --now $APP >/dev/null 2>&1
    fi

  elif [ "$ENABLE_DISABLE" = 'stop' ]; then
    # 只停服务、保留开机自启；用于改写配置/换二进制的临时停服，
    # 避免中途 Ctrl+C 或报错退出后服务停留在 disabled 状态
    if [ "$SYSTEM" = 'Alpine' ]; then
      rc-service $APP stop >/dev/null 2>&1
    elif [ "$IS_CENTOS" = 'CentOS7' ]; then
      systemctl stop $APP >/dev/null 2>&1
      [[ "$APP" = 'xray' && "$IS_NGINX" = 'is_nginx' ]] && [ -s $WORK_DIR/nginx.conf ] && nginx_stop
    else
      systemctl stop $APP >/dev/null 2>&1
    fi
  elif [ "$ENABLE_DISABLE" = 'disable' ]; then
    if [ "$SYSTEM" = 'Alpine' ]; then
      rc-service $APP stop >/dev/null 2>&1
      rc-update del $APP default >/dev/null 2>&1
    elif [ "$IS_CENTOS" = 'CentOS7' ]; then
      systemctl disable --now $APP >/dev/null 2>&1
      [[ "$APP" = 'xray' && "$IS_NGINX" = 'is_nginx' ]] && [ -s $WORK_DIR/nginx.conf ] && nginx_stop
    else
      systemctl disable --now $APP >/dev/null 2>&1
    fi
  elif [ "$ENABLE_DISABLE" = 'restart' ]; then
    if [ "$SYSTEM" = 'Alpine' ]; then
      rc-service $APP restart >/dev/null 2>&1
    elif [ "$IS_CENTOS" = 'CentOS7' ]; then
      systemctl daemon-reload
      systemctl reset-failed $APP >/dev/null 2>&1 || true
      systemctl restart $APP >/dev/null 2>&1
      [[ "$APP" = 'xray' && "$IS_NGINX" = 'is_nginx' ]] && [ -s $WORK_DIR/nginx.conf ] && nginx_run
    else
      systemctl daemon-reload
      systemctl reset-failed $APP >/dev/null 2>&1 || true
      systemctl restart $APP >/dev/null 2>&1
    fi
  elif [ "$ENABLE_DISABLE" = 'status' ]; then
    if [ "$SYSTEM" = 'Alpine' ]; then
      rc-service $APP status
    else
      systemctl is-active $APP
    fi
  fi
}

# 服务守护：systemd 用 timer，Alpine 用 OpenRC 常驻服务，定时检查 argo/xray，已启用但没在跑就拉起
# 只在服务仍是启用状态时动作，尊重 argox -a / 菜单里的主动停用
WATCHDOG_SCRIPT="$WORK_DIR/watchdog.sh"
WATCHDOG_SERVICE='/etc/systemd/system/argox-watchdog.service'
WATCHDOG_TIMER='/etc/systemd/system/argox-watchdog.timer'
WATCHDOG_OPENRC='/etc/init.d/argox-watchdog'
WATCHDOG_INTERVALS=(1 5 10 30 60)
# 出站探活：用运行中服务的 socks 入站探测 warp 出站，连续失败达阈值时重启 xray
# （wireguard 会话会静默死亡，进程仍是 active，单靠 systemctl is-active 看不出来）
WATCHDOG_PROBE="$WORK_DIR/warp-probe.sh"
WATCHDOG_FAIL_FILE="$WORK_DIR/watchdog.warp.fails"
WATCHDOG_LAST_FILE="$WORK_DIR/watchdog.warp.last"
WATCHDOG_PROBE_MAX_FAILS=3

# 输出当前检查间隔（分钟），未启用输出 0
watchdog_status() {
  local _min=''
  if [ "$SYSTEM" = 'Alpine' ]; then
    [ -s "$WATCHDOG_OPENRC" ] && [ -s "$WATCHDOG_SCRIPT" ] || { printf '0'; return; }
    rc-update show default 2>/dev/null | grep -qw 'argox-watchdog' || { printf '0'; return; }
    _min=$(awk -F'=' '/^INTERVAL=/{print int($2 / 60); exit}' "$WATCHDOG_SCRIPT" 2>/dev/null)
    printf '%s' "${_min:-1}"
    return
  fi
  command -v systemctl >/dev/null 2>&1 || { printf '0'; return; }
  [ -s "$WATCHDOG_TIMER" ] || { printf '0'; return; }
  systemctl is-enabled --quiet argox-watchdog.timer 2>/dev/null || { printf '0'; return; }
  _min=$(awk -F'=' '/^OnUnitActiveSec=/{gsub(/[^0-9]/, "", $2); print $2; exit}' "$WATCHDOG_TIMER" 2>/dev/null)
  printf '%s' "${_min:-1}"
}

watchdog_install() {
  local _min="${1:-1}"
  rm -f "$WATCHDOG_FAIL_FILE"

  # 出站探活脚本：借运行中服务的 socks 入站探测 warp 出站，不另起 xray 进程
  # （另起进程会用同一个 wireguard 私钥新建会话，探不出主服务会话已死，还会干扰主服务）
  # 退出码: 0=正常或未达阈值  1=连续失败达阈值，调用方应重启 xray  2=不适用
  cat > "$WATCHDOG_PROBE" << 'PROBE_EOF'
#!/bin/bash
# ArgoX 出站探活：用运行中 xray 服务的 socks 入站探测 warp 出站是否可用
WORK_DIR='__WORK_DIR__'
FAIL_FILE="$WORK_DIR/watchdog.warp.fails"
MAX_FAILS=__MAX_FAILS__
PROBE_URL='https://api.ipify.org'

JQ="$WORK_DIR/jq"
[ -x "$JQ" ] || exit 2
command -v curl >/dev/null 2>&1 || exit 2
[ -s "$WORK_DIR/inbound.json" ] && [ -s "$WORK_DIR/outbound.json" ] || exit 2

# 1) 路由里指向 warp 出站的入站标签
_tags=$("$JQ" -r '[.routing.rules[]? | select((.outboundTag // "") | test("warp")) | .inboundTag[]?] | unique | .[]' "$WORK_DIR/outbound.json" 2>/dev/null)
[ -n "$_tags" ] || exit 2

# 2) 挑一个对应的 socks 入站（只有 socks 能被 curl 直接使用）
_conn=''
while IFS= read -r _t; do
  [ -n "$_t" ] || continue
  _conn=$("$JQ" -r --arg t "$_t" '
    [.inbounds[]? | select(.tag == $t and .protocol == "socks")][0]
    | if . == null then "" else "\(.port)\t\(.settings.accounts[0].user // "")\t\(.settings.accounts[0].pass // "")" end
  ' "$WORK_DIR/inbound.json" 2>/dev/null)
  [ -n "$_conn" ] && break
done <<< "$_tags"
[ -n "$_conn" ] || exit 2

_port=$(printf '%s' "$_conn" | cut -f1)
_user=$(printf '%s' "$_conn" | cut -f2)
_pass=$(printf '%s' "$_conn" | cut -f3)
if [ -n "$_user" ]; then
  _proxy="socks5h://${_user}:${_pass}@127.0.0.1:${_port}"
else
  _proxy="socks5h://127.0.0.1:${_port}"
fi

_ip=$(curl -sS --max-time 10 --proxy "$_proxy" "$PROBE_URL" 2>/dev/null | tr -d '[:space:]')

_ok=0
if [[ "$_ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
  _ok=1
  # 出口仍等于本机 IP，说明 warp 出站没生效（回落到了 direct），同样算异常
  _srv=$(awk -F= '/^serverIp=/{print $2; exit}' "$WORK_DIR/custom" 2>/dev/null | tr -d '[:space:]')
  [ -n "$_srv" ] && [ "$_ip" = "$_srv" ] && _ok=0
fi

if [ "$_ok" = '1' ]; then
  rm -f "$FAIL_FILE"
  exit 0
fi

_fails=$(cat "$FAIL_FILE" 2>/dev/null || printf '0')
[[ "$_fails" =~ ^[0-9]+$ ]] || _fails=0
_fails=$((_fails + 1))
printf '%s' "$_fails" > "$FAIL_FILE"
if [ "$_fails" -ge "$MAX_FAILS" ]; then
  # 冷却：重启后 10 分钟内不再重复触发，避免 WARP 长期不可用时把 xray 重启成循环
  _last=$(cat "$WORK_DIR/watchdog.warp.last" 2>/dev/null || printf '0')
  [[ "$_last" =~ ^[0-9]+$ ]] || _last=0
  if [ "$_last" -gt 0 ] && [ $(( $(date +%s) - _last )) -lt 600 ]; then
    exit 0
  fi
  echo "argox-watchdog: warp 出站连续探测失败 ${_fails} 次（出口=[${_ip}]），准备重启 xray"
  exit 1
fi
exit 0
PROBE_EOF
  sed -i "s|__WORK_DIR__|${WORK_DIR}|; s|__MAX_FAILS__|${WATCHDOG_PROBE_MAX_FAILS}|" "$WATCHDOG_PROBE"
  chmod +x "$WATCHDOG_PROBE"

  if [ "$SYSTEM" = 'Alpine' ]; then
    local _secs=$(( _min * 60 ))
    cat > "$WATCHDOG_SCRIPT" << 'EOF'
#!/bin/sh
# ArgoX 服务守护（OpenRC）：服务仍加入 default 运行级（未被 argox -a 主动停用）却没在跑时拉起；
# 再探活 warp 出站，连续失败达阈值时重启 xray（wireguard 会话静默死亡时进程仍是 active）
INTERVAL=__INTERVAL__
while :; do
  sleep "$INTERVAL"
  _started=0
  for app in argo xray; do
    [ -x "/etc/init.d/$app" ] || continue
    rc-update show default 2>/dev/null | grep -qw "$app" || continue
    rc-service "$app" status >/dev/null 2>&1 && continue
    rc-service "$app" restart >/dev/null 2>&1 && [ "$app" = 'xray' ] && _started=1
  done
  # 刚拉起 xray 时跳过本次探活，给 wireguard 握手留时间
  [ "$_started" = '1' ] && continue
  rc-service xray status >/dev/null 2>&1 || continue
  [ -x __PROBE__ ] || continue
  __PROBE__
  [ $? -eq 1 ] || continue
  rc-service xray restart >/dev/null 2>&1
  rm -f __FAILFILE__
  date +%s > __LASTFILE__
done
EOF
    sed -i "s/__INTERVAL__/${_secs}/; s|__PROBE__|${WATCHDOG_PROBE}|g; s|__FAILFILE__|${WATCHDOG_FAIL_FILE}|; s|__LASTFILE__|${WATCHDOG_LAST_FILE}|" "$WATCHDOG_SCRIPT"
    cat > "$WATCHDOG_OPENRC" << EOF
#!/sbin/openrc-run
description="ArgoX service watchdog"
command="$WATCHDOG_SCRIPT"
command_background="true"
pidfile="/run/argox-watchdog.pid"
EOF
    chmod +x "$WATCHDOG_SCRIPT" "$WATCHDOG_OPENRC"
    rc-update add argox-watchdog default >/dev/null 2>&1
    rc-service argox-watchdog stop >/dev/null 2>&1 || true
    rc-service argox-watchdog start >/dev/null 2>&1
    return 0
  fi
  cat > "$WATCHDOG_SCRIPT" << 'EOF'
#!/bin/sh
# ArgoX 服务守护：服务已启用（未被 argox -a 主动停用）却没在跑时拉起；
# 再探活 warp 出站，连续失败达阈值时重启 xray（wireguard 会话静默死亡时进程仍是 active）
_started=0
for app in argo xray; do
  systemctl is-enabled --quiet "$app" 2>/dev/null || continue
  systemctl is-active --quiet "$app" && continue
  systemctl reset-failed "$app" >/dev/null 2>&1
  systemctl start "$app" >/dev/null 2>&1 && [ "$app" = 'xray' ] && _started=1
done
# 刚拉起 xray 时跳过本次探活，给 wireguard 握手留时间
[ "$_started" = '1' ] && exit 0
systemctl is-active --quiet xray || exit 0
[ -x __PROBE__ ] || exit 0
__PROBE__
[ $? -eq 1 ] || exit 0
systemctl restart xray >/dev/null 2>&1
rm -f __FAILFILE__
date +%s > __LASTFILE__
EOF
  sed -i "s|__PROBE__|${WATCHDOG_PROBE}|g; s|__FAILFILE__|${WATCHDOG_FAIL_FILE}|; s|__LASTFILE__|${WATCHDOG_LAST_FILE}|" "$WATCHDOG_SCRIPT"
  chmod +x "$WATCHDOG_SCRIPT"

  cat > "$WATCHDOG_SERVICE" << EOF
[Unit]
Description=ArgoX service watchdog

[Service]
Type=oneshot
ExecStart=$WATCHDOG_SCRIPT
EOF

  cat > "$WATCHDOG_TIMER" << EOF
[Unit]
Description=ArgoX service watchdog timer

[Timer]
OnBootSec=2min
OnUnitActiveSec=${_min}min
AccuracySec=10s
Unit=argox-watchdog.service

[Install]
WantedBy=timers.target
EOF

  systemctl daemon-reload >/dev/null 2>&1
  systemctl enable argox-watchdog.timer >/dev/null 2>&1
  systemctl restart argox-watchdog.timer >/dev/null 2>&1
}

watchdog_remove() {
  if [ "$SYSTEM" = 'Alpine' ]; then
    rc-service argox-watchdog stop >/dev/null 2>&1
    rc-update del argox-watchdog default >/dev/null 2>&1
    rm -f "$WATCHDOG_OPENRC" "$WATCHDOG_SCRIPT" "$WATCHDOG_PROBE" "$WATCHDOG_FAIL_FILE" "$WATCHDOG_LAST_FILE" /run/argox-watchdog.pid
    return 0
  fi
  if command -v systemctl >/dev/null 2>&1; then
    systemctl disable --now argox-watchdog.timer >/dev/null 2>&1
    systemctl stop argox-watchdog.service >/dev/null 2>&1
  fi
  rm -f "$WATCHDOG_TIMER" "$WATCHDOG_SERVICE" "$WATCHDOG_SCRIPT" "$WATCHDOG_PROBE" "$WATCHDOG_FAIL_FILE" "$WATCHDOG_LAST_FILE"
  if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload >/dev/null 2>&1
  fi
  return 0
}

# 菜单开关：启用/关闭服务守护，或修改检查间隔
change_watchdog() {
  check_install
  if [ "$SYSTEM" != 'Alpine' ] && ! command -v systemctl >/dev/null 2>&1; then
    error " $(text 190) "
  fi

  local _wd_min _choice _idx
  _wd_min=$(watchdog_status)

  if [ "$_wd_min" = '0' ]; then
    hint "\n $(text 183) \n"
    reading "\n $(text 184) " _choice
    [[ "${_choice,,}" =~ ^y ]] || { info " $(text 194) "; return 0; }
    hint "\n $(text 186) "
    reading "\n $(text 187) " _idx
    [[ "$_idx" =~ ^[1-5]$ ]] || _idx=1
    _wd_min=${WATCHDOG_INTERVALS[$((_idx - 1))]}
    watchdog_install "$_wd_min"
    info "\n $(text 188) \n"
    return 0
  fi

  hint "\n $(text 185) \n"
  hint " $(text 191) "
  reading "\n $(text 192) " _choice
  case "$_choice" in
    1)
      watchdog_remove
      info "\n $(text 189) \n"
      ;;
    2)
      hint "\n $(text 186) "
      reading "\n $(text 187) " _idx
      [[ "$_idx" =~ ^[1-5]$ ]] || { info " $(text 193) "; return 0; }
      _wd_min=${WATCHDOG_INTERVALS[$((_idx - 1))]}
      watchdog_install "$_wd_min"
      info "\n $(text 188) \n"
      ;;
    *) info " $(text 194) " ;;
  esac
}

check_system_info() {
  [ -s /etc/os-release ] && SYS="$(awk -F '"' 'tolower($0) ~ /pretty_name/{print $2}' /etc/os-release)"
  [ -s /etc/os-release ] && OS_ID="$(awk -F '=' 'tolower($1) == "id" {gsub(/"/, "", $2); print tolower($2)}' /etc/os-release)"
  [ -s /etc/os-release ] && OS_LIKE="$(awk -F '=' 'tolower($1) == "id_like" {gsub(/"/, "", $2); print tolower($2)}' /etc/os-release)"
  [[ -z "$SYS" ]] && command -v hostnamectl >/dev/null 2>&1 && SYS="$(hostnamectl | awk -F ': ' 'tolower($0) ~ /operating system/{print $2}')"
  [[ -z "$SYS" ]] && command -v lsb_release >/dev/null 2>&1 && SYS="$(lsb_release -sd)"
  [[ -z "$SYS" && -s /etc/lsb-release ]] && SYS="$(awk -F '"' 'tolower($0) ~ /distrib_description/{print $2}' /etc/lsb-release)"
  [[ -z "$SYS" && -s /etc/redhat-release ]] && SYS="$(cat /etc/redhat-release)"
  [[ -z "$SYS" && -s /etc/issue ]] && SYS="$(sed -E '/^$|^\\/d' /etc/issue | awk -F '\\' '{print $1}' | sed 's/[ ]*$//g')"

  REGEX=("debian" "ubuntu" "centos|red hat|kernel|alma|rocky" "arch linux" "alpine" "fedora")
  RELEASE=("Debian" "Ubuntu" "CentOS" "Arch" "Alpine" "Fedora")
  PACKAGE_UPDATE=("apt -y update" "apt -y update" "yum -y update" "pacman -Sy" "apk update -f" "dnf -y update")
  PACKAGE_INSTALL=("apt -y install" "apt -y install" "yum -y install" "pacman -S --noconfirm" "apk add --no-cache" "dnf -y install")
  PACKAGE_UNINSTALL=("apt -y autoremove" "apt -y autoremove" "yum -y autoremove" "pacman -Rcnsu --noconfirm" "apk del -f" "dnf -y autoremove")

  if [ "$OS_ID" = 'armbian' ]; then
    if [[ "$OS_LIKE" =~ ubuntu ]]; then
      SYSTEM='Ubuntu'
      int=1
    else
      SYSTEM='Debian'
      int=0
    fi
    SYS="${SYS:-Armbian}"
  else
    for int in "${!REGEX[@]}"; do
      [[ "${SYS,,}" =~ ${REGEX[int]} ]] && SYSTEM="${RELEASE[int]}" && break
    done
  fi
  if [ -z "$SYSTEM" ]; then
    command -v yum >/dev/null 2>&1 && int=2 && SYSTEM='CentOS' || error " $(text 5) "
  fi

  ARGO_DAEMON_FILE='/etc/systemd/system/argo.service'; XRAY_DAEMON_FILE='/etc/systemd/system/xray.service'; DAEMON_RUN_PATTERN="ExecStart="
  if [ "$SYSTEM" = 'CentOS' ]; then
    IS_CENTOS="CentOS$(echo "$SYS" | sed "s/[^0-9.]//g" | cut -d. -f1)"
  elif [ "$SYSTEM" = 'Alpine' ]; then
    ARGO_DAEMON_FILE='/etc/init.d/argo'; XRAY_DAEMON_FILE='/etc/init.d/xray'; DAEMON_RUN_PATTERN="command_args="
  fi

  if command -v systemd-detect-virt >/dev/null 2>&1; then
    VIRT=$(systemd-detect-virt)
  elif grep -qa container= /proc/1/environ 2>/dev/null; then
    VIRT=$(tr '\0' '\n' </proc/1/environ | awk -F= '/container=/{print $2; exit}')
  elif grep -Eq '(lxc|docker|kubepods|containerd)' /proc/1/cgroup 2>/dev/null; then
    VIRT=$(grep -Eo '(lxc|docker|kubepods|containerd)' /proc/1/cgroup | sed -n 1p)
  elif command -v hostnamectl >/dev/null 2>&1; then
    VIRT=$(hostnamectl | awk '/Virtualization/{print $NF}')
  else
    command -v virt-what >/dev/null 2>&1 && ${PACKAGE_INSTALL[int]} virt-what >/dev/null 2>&1
    command -v virt-what >/dev/null 2>&1 && VIRT=$(virt-what | sed -n 1p) || VIRT=unknown
  fi
}

# 纯文本 IP 接口兜底，依次尝试直到拿到合法 IP
# $1=4|6，成功时输出 IP 并返回 0
_wan_ip_plain() {
  local _fam="$1" _ip _url
  local -a _urls=()
  if [ "$_fam" = '4' ]; then
    _urls=(
      'https://api.ipify.org'
      'https://ipv4.icanhazip.com'
      'https://ifconfig.me/ip'
      'https://ipinfo.io/ip'
      'https://ip.sb'
    )
  else
    _urls=(
      'https://api6.ipify.org'
      'https://ipv6.icanhazip.com'
      'https://ifconfig.co/ip'
    )
  fi
  for _url in "${_urls[@]}"; do
    if command -v curl >/dev/null 2>&1; then
      _ip=$(curl -"${_fam}" -sS --max-time 6 "$_url" 2>/dev/null | tr -d '[:space:]')
    else
      _ip=$(wget -"${_fam}" -qO- --no-check-certificate --tries=1 --timeout=6 "$_url" 2>/dev/null | tr -d '[:space:]')
    fi
    if [ "$_fam" = '4' ]; then
      [[ "$_ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] && { printf '%s' "$_ip"; return 0; }
    else
      [[ "$_ip" == *:* ]] && [[ "$_ip" =~ ^[0-9a-fA-F:]+$ ]] && { printf '%s' "$_ip"; return 0; }
    fi
  done
  return 1
}

# 检测 IPv4 IPv6 信息
check_system_ip() {
  [ "$L" = 'C' ] && local IS_CHINESE='?lang=zh-CN'
  local BIND_ADDRESS4='' BIND_ADDRESS6=''
  local DEFAULT_LOCAL_INTERFACE4=$(ip -4 route show default | awk '/default/ {for (i=0; i<NF; i++) if ($i=="dev") {print $(i+1); exit}}')
  local DEFAULT_LOCAL_INTERFACE6=$(ip -6 route show default | awk '/default/ {for (i=0; i<NF; i++) if ($i=="dev") {print $(i+1); exit}}')
  if [ -n "${DEFAULT_LOCAL_INTERFACE4}${DEFAULT_LOCAL_INTERFACE6}" ]; then
    local DEFAULT_LOCAL_IP4=$(ip -4 addr show $DEFAULT_LOCAL_INTERFACE4 | sed -n 's#.*inet \([^/]\+\)/[0-9]\+.*global.*#\1#gp')
    local DEFAULT_LOCAL_IP6=$(ip -6 addr show $DEFAULT_LOCAL_INTERFACE6 | sed -n 's#.*inet6 \([^/]\+\)/[0-9]\+.*global.*#\1#gp')
    [ -n "$DEFAULT_LOCAL_IP4" ] && local BIND_ADDRESS4="--bind-address=$DEFAULT_LOCAL_IP4"
    [ -n "$DEFAULT_LOCAL_IP6" ] && local BIND_ADDRESS6="--bind-address=$DEFAULT_LOCAL_IP6"
  fi

  # 主接口 ip.cloudflare.now.cc 偶发故障（例如返回 530 / error code 1033），
  # 因此依次尝试备用 JSON 接口，任意一个返回 "ip" 字段即停止。
  # 备用接口没有 emoji / isp 字段时，对应变量留空即可。
  {
    local _src _json
    for _src in 'https://ip.cloudflare.now.cc' 'https://ipinfo.io/json'; do
      if [[ "$_src" == *cloudflare* ]]; then
        _json=$(wget $BIND_ADDRESS4 -4 -qO- --no-check-certificate --tries=1 --timeout=4 "${_src}${IS_CHINESE}" 2>/dev/null)
      else
        _json=$(wget $BIND_ADDRESS4 -4 -qO- --no-check-certificate --tries=1 --timeout=4 "$_src" 2>/dev/null)
      fi
      grep -q '"ip"' <<< "$_json" && { echo "$_json" > $TEMP_DIR/ip4.json; break; }
    done
  }&

  {
    local _src6 _json6
    for _src6 in 'https://ip.cloudflare.now.cc' 'https://ipinfo.io/json'; do
      if [[ "$_src6" == *cloudflare* ]]; then
        _json6=$(wget $BIND_ADDRESS6 -6 -qO- --no-check-certificate --tries=1 --timeout=4 "${_src6}${IS_CHINESE}" 2>/dev/null)
      else
        _json6=$(wget $BIND_ADDRESS6 -6 -qO- --no-check-certificate --tries=1 --timeout=4 "$_src6" 2>/dev/null)
      fi
      grep -q '"ip"' <<< "$_json6" && { echo "$_json6" > $TEMP_DIR/ip6.json; break; }
    done
  }&

  wait

  if [ -s $TEMP_DIR/ip4.json ]; then
    local IP4_DATA=$(cat $TEMP_DIR/ip4.json)
    WAN4=$(awk -F '"' '/"ip"/{print $4}' <<< "$IP4_DATA")
    COUNTRY4=$(awk -F '"' '/"country"/{print $4}' <<< "$IP4_DATA")
    EMOJI4=$(awk -F '"' '/"emoji"/{print $4}' <<< "$IP4_DATA")
    ASNORG4=$(awk -F '"' '/"isp"/{print $4}' <<< "$IP4_DATA")
    # ipinfo.io 用 org 而不是 isp
    [ -n "$ASNORG4" ] || ASNORG4=$(awk -F '"' '/"org"/{print $4}' <<< "$IP4_DATA")
    rm -f $TEMP_DIR/ip4.json
  fi

  if [ -s $TEMP_DIR/ip6.json ]; then
    local IP6_DATA=$(cat $TEMP_DIR/ip6.json)
    WAN6=$(awk -F '"' '/"ip"/{print $4}' <<< "$IP6_DATA")
    COUNTRY6=$(awk -F '"' '/"country"/{print $4}' <<< "$IP6_DATA")
    EMOJI6=$(awk -F '"' '/"emoji"/{print $4}' <<< "$IP6_DATA")
    ASNORG6=$(awk -F '"' '/"isp"/{print $4}' <<< "$IP6_DATA")
    [ -n "$ASNORG6" ] || ASNORG6=$(awk -F '"' '/"org"/{print $4}' <<< "$IP6_DATA")
    rm -f $TEMP_DIR/ip6.json
  fi

  # 所有 JSON 接口都不可用时，用纯文本接口兜底：只保证拿到 IP，国家 / ASN 留空
  [ -n "$WAN4" ] || WAN4=$(_wan_ip_plain 4)
  [ -n "$WAN6" ] || WAN6=$(_wan_ip_plain 6)

  if grep -qi 'cloudflare' <<< "$ASNORG4$ASNORG6"; then
    if grep -qi 'cloudflare' <<< "$ASNORG6" && [ -n "$WAN4" ] && ! grep -qi 'cloudflare' <<< "$ASNORG4"; then
      SERVER_IP_DEFAULT=$WAN4
    elif grep -qi 'cloudflare' <<< "$ASNORG4" && [ -n "$WAN6" ] && ! grep -qi 'cloudflare' <<< "$ASNORG6"; then
      SERVER_IP_DEFAULT=$WAN6
    elif [ -s "$CUSTOM_FILE" ]; then
      local a=6
      until [ -n "$SERVER_IP" ]; do
        ((a--)) || true
        [ "$a" = 0 ] && error "\n $(text 3) \n"
        reading "\n $(text 54) " SERVER_IP
      done
    fi
  elif [ -n "$WAN4" ]; then
    SERVER_IP_DEFAULT=$WAN4
  elif [ -n "$WAN6" ]; then
    SERVER_IP_DEFAULT=$WAN6
  fi
}

# ---------------- BBR 加速管理（内置实现，不依赖内核版本） ----------------
# 旧版 argox -b 直接调用 ylx2016/Linux-NetSpeed 的 tcp.sh，该脚本只识别 4.9 / 5.x / 6.x 内核，
# 在 7.x 内核上会误报「未安装加速内核」并引导用户升级内核；ARM / Oracle 上换内核有开不了机的风险。
# bbr 自 4.9 起就是内核内置算法，检测与开启只需要 sysctl，无需换内核。
BBR_CONF_FILE='/etc/sysctl.d/99-bbr.conf'

# 读取当前拥塞控制 / 队列算法
bbr_probe() {
  BBR_CC=$(awk '{print $1}' /proc/sys/net/ipv4/tcp_congestion_control 2>/dev/null)
  BBR_QDISC=$(awk '{print $1}' /proc/sys/net/core/default_qdisc 2>/dev/null)
  [ -n "$BBR_CC" ] || BBR_CC='unknown'
  [ -n "$BBR_QDISC" ] || BBR_QDISC='unknown'
}

# 内核是否提供 bbr（内置或可加载模块）
bbr_supported() {
  grep -qw 'bbr' /proc/sys/net/ipv4/tcp_available_congestion_control 2>/dev/null && return 0
  modprobe tcp_bbr >/dev/null 2>&1
  grep -qw 'bbr' /proc/sys/net/ipv4/tcp_available_congestion_control 2>/dev/null
}

# 开启 bbr + fq 并持久化
bbr_enable() {
  bbr_probe
  if [ "$BBR_CC" = 'bbr' ] && [ "$BBR_QDISC" = 'fq' ]; then
    info "\n $(text 200) "
    return 0
  fi
  if ! bbr_supported; then
    warning "\n $(text 201) "
    return 1
  fi
  mkdir -p "$(dirname "$BBR_CONF_FILE")" 2>/dev/null
  {
    echo 'net.core.default_qdisc = fq'
    echo 'net.ipv4.tcp_congestion_control = bbr'
  } > "$BBR_CONF_FILE"
  sysctl --system >/dev/null 2>&1 || sysctl -p "$BBR_CONF_FILE" >/dev/null 2>&1
  # 兜底立即生效（精简系统 / 容器里 sysctl --system 可能不可用）
  sysctl -w net.core.default_qdisc=fq >/dev/null 2>&1
  sysctl -w net.ipv4.tcp_congestion_control=bbr >/dev/null 2>&1
  bbr_probe
  if [ "$BBR_CC" = 'bbr' ]; then
    info "\n $(text 202) "
    return 0
  fi
  warning "\n $(text 203) "
  return 1
}

# 关闭 bbr，恢复 cubic + fq_codel
bbr_disable() {
  rm -f "$BBR_CONF_FILE" 2>/dev/null
  # 清掉其它 sysctl 文件里的同类配置，避免重启后被重新拉起
  sed -i '/^[[:space:]]*net\.ipv4\.tcp_congestion_control[[:space:]]*=/d; /^[[:space:]]*net\.core\.default_qdisc[[:space:]]*=/d' \
    /etc/sysctl.conf /etc/sysctl.d/*.conf 2>/dev/null
  sysctl -w net.ipv4.tcp_congestion_control=cubic >/dev/null 2>&1
  sysctl -w net.core.default_qdisc=fq_codel >/dev/null 2>&1
  bbr_probe
  info "\n $(text 204) "
}

# BBR 菜单：内置开关 + 可选进入原脚本（升级内核 / BBRplus / 锐速 / DD）
bbr_menu() {
  local _choose _pause _bbr_kern _bbr_state
  check_root
  while :; do
    clear
    bbr_probe
    _bbr_kern=$(uname -r)
    if [ "$BBR_CC" = 'bbr' ]; then _bbr_state=$(text 208); else _bbr_state=$(text 209); fi
    echo -e "======================================================================================================================\n"
    info " $(text 198) "
    info " $(text 199) "
    echo -e "\n======================================================================================================================\n"
    hint " 1. $(text 205) "
    hint " 2. $(text 206) "
    hint " 3. $(text 207) "
    hint " 0. $(text 35) "
    reading "\n $(text 24) " _choose
    case "$_choose" in
      1) bbr_enable; reading "\n $(text 210) " _pause ;;
      2) bbr_disable; reading "\n $(text 210) " _pause ;;
      3) bash <(wget --no-check-certificate -qO- "${GH_PROXY}https://raw.githubusercontent.com/ylx2016/Linux-NetSpeed/master/tcp.sh"); exit ;;
      0) exit 0 ;;
      *) warning " $(text 36) " && sleep 1 ;;
    esac
  done
}

# 定义 Argo 变量（协议选择已在 xray_variable 中完成，此处只处理隧道配置）
argo_variable() {
  [ "${INSTALL_NGINX,,}" != 'n' ] && {
    if ! command -v nginx >/dev/null 2>&1; then
      info "\n $(text 7) nginx \n"
      ${PACKAGE_INSTALL[int]} nginx >/dev/null 2>&1
      [ "$SYSTEM" != 'Alpine' ] && systemctl disable --now nginx >/dev/null 2>&1
    fi
  } >/dev/null 2>&1 &
  NGINX_PORT=${NGINX_PORT:-"$NGINX_PORT_DEFAULT"}

  if [ -z "$SERVER_IP" ]; then
    check_system_ip
    SERVER_IP="$SERVER_IP_DEFAULT"
  fi

  if [ ! -d $WORK_DIR ]; then
    [ -z "$SERVER_IP" ] && error " $(text 58) "

    [[ "$SERVER_IP" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] && CHATGPT_STACK='-4' || CHATGPT_STACK='-6'
    if [ "$(check_chatgpt ${CHATGPT_STACK})" = 'unlock' ]; then
      CHAT_GPT_OUT_V4=direct && CHAT_GPT_OUT_V6=direct
    else
      CHAT_GPT_OUT_V4=warp-IPv4 && CHAT_GPT_OUT_V6=warp-IPv6
    fi
  fi

  ARGO_DOMAIN=$(sed 's/[ ]*//g; s/:[ ]*//' <<< "$ARGO_DOMAIN")

  if [[ "$ARGO_AUTH" =~ TunnelSecret ]]; then
    ARGO_JSON=${ARGO_AUTH//[ ]/}
  elif [[ "$ARGO_AUTH" =~ [A-Z0-9a-z=]{120,250}$ ]]; then
    ARGO_TOKEN=$(awk '{print $NF}' <<< "$ARGO_AUTH")
  elif [[ "${#ARGO_AUTH}" =~ ^[3-6][0-9]$ ]]; then
    hint "\n $(text 78) \n "
    create_argo_tunnel "${ARGO_AUTH}" "${ARGO_DOMAIN}" "${NGINX_PORT}"
    if [[ ! "$ARGO_JSON" =~ TunnelSecret ]]; then
      hint "\n $(text 80) \n "
      unset ARGO_DOMAIN
    fi
  fi
}

# 定义 Xray 变量（含协议选择交互）
# 根据 INSTALL_PROTOCOLS 计算安装流程总步骤数
calc_install_steps() {
  local _total=6  # 固定步骤：协议选择、Nginx端口、VPS IP、Argo域名、UUID、节点名
  local _has_reality=false _has_ws_xhttp=false _has_hy2=false _has_public=false
  for _p in "${INSTALL_PROTOCOLS[@]}"; do
    [[ "$_p" =~ ^[bd]$ ]] && _has_reality=true
    [[ "$_p" =~ ^[efghi]$ ]] && _has_ws_xhttp=true
    [[ "$_p" == 'c' ]] && _has_hy2=true
    is_public_protocol "$_p" && _has_public=true
  done
  grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL" && (( _total-- ))  # 非交互安装时不单独询问 VPS IP
  $_has_public && (( _total++ ))       # 直连协议起始端口
  $_has_reality && (( _total++ ))      # Reality 密钥
  $_has_ws_xhttp && (( _total += 2 ))  # CDN 域名 + WS 路径
  $_has_hy2 && (( _total++ ))          # 端口跳跃
  TOTAL_STEPS=$_total
}

# 生成 Reality 密钥对
generate_reality_keypair() {
  local KEYPAIR
  local _XRAY_BIN="$TEMP_DIR/xray"
  [ ! -x "$_XRAY_BIN" ] && _XRAY_BIN="$WORK_DIR/xray"

  # 如果 xray 二进制文件尚不可用（如非交互式安装且下载未完成），则回退到 openssl 生成
  if [ -x "$_XRAY_BIN" ]; then
    KEYPAIR=$($_XRAY_BIN x25519)
    REALITY_PRIVATE=$(awk '/Private/{print $NF}' <<< "$KEYPAIR")
    REALITY_PUBLIC=$(awk '/Public/{print $NF}' <<< "$KEYPAIR")
  else
    # 回退逻辑：使用 openssl 生成私钥并派生公钥
    ! command -v openssl >/dev/null 2>&1 && return
    REALITY_PRIVATE=$(openssl genpkey -algorithm x25519 -outform DER 2>/dev/null | tail -c 32 | base64 | tr '/+' '_-' | tr -d '=')
    REALITY_PUBLIC=''
  fi
}

# 定义 Xray 相关变量，包含协议选择交互和相关配置
xray_variable() {
  local STEP_NUM=0
  local TOTAL_STEPS=''
  # Pre-calculate the maximum step count with all selectable protocols for prompt display.
  local _saved_protocols=("${INSTALL_PROTOCOLS[@]}")
  local _all_protocol_letters
  _all_protocol_letters=$(selectable_protocol_letters)
  read -r -a INSTALL_PROTOCOLS <<< "$_all_protocol_letters"
  calc_install_steps
  INSTALL_PROTOCOLS=("${_saved_protocols[@]}")
  # 兼容 config.conf 字符串写法：INSTALL_PROTOCOLS='bcef' → 拆成 (b c e f)
  if [[ "${#INSTALL_PROTOCOLS[@]}" -eq 1 && ! "${INSTALL_PROTOCOLS[0]}" =~ ^[[:space:]]*$ ]]; then
    local _proto_str="${INSTALL_PROTOCOLS[0]}"
    if [[ "$_proto_str" =~ ^[aA]$ ]]; then
      read -r -a INSTALL_PROTOCOLS <<< "$_all_protocol_letters"
    elif [[ "${#_proto_str}" -gt 1 ]]; then
      INSTALL_PROTOCOLS=()
      while IFS= read -r -n1 _ch; do
        [ -n "$_ch" ] && INSTALL_PROTOCOLS+=("$_ch")
      done <<< "$_proto_str"
    fi
  fi
  (( STEP_NUM++ )) || true
  if ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL" && [ -z "${INSTALL_PROTOCOLS[*]}" ]; then
    hint "\n $(text 87)"
    hint "$(text 100)"
    for p in "${!PROTOCOL_LIST[@]}"; do
      local letter=$(asc $((p + 98)))
      is_protocol_selectable "$letter" || continue
      local p_name="${PROTOCOL_LIST[p]}"
      [ "$letter" = "i" ] && p_name=$(text 101)
      hint " ${letter}. ${p_name}"
    done
    reading "\n $(text 24) " CHOOSE_PROTOCOLS
  fi

  if [ -z "${INSTALL_PROTOCOLS[*]}" ]; then
    if [[ -z "$CHOOSE_PROTOCOLS" ]]; then
      INSTALL_PROTOCOLS=(e)
    elif [[ "${CHOOSE_PROTOCOLS,,}" =~ ^a$ ]]; then
      read -r -a INSTALL_PROTOCOLS <<< "$_all_protocol_letters"
    else
      local filtered
      filtered=$(filter_protocol_letters "${CHOOSE_PROTOCOLS,,}")
      [ -z "$filtered" ] && INSTALL_PROTOCOLS=(e) || {
        INSTALL_PROTOCOLS=()
        while IFS= read -r -n1 ch; do
          [ -n "$ch" ] && INSTALL_PROTOCOLS+=("$ch")
        done <<< "$filtered"
      }
    fi
  fi

  # 协议已确定，计算总步骤数
  calc_install_steps

  # 显示选择协议及其次序，输入开始端口号
  if ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL" && [ -z "$START_PORT" ]; then
    hint "\n $(text 124) "
    for w in "${!INSTALL_PROTOCOLS[@]}"; do
      local _proto_idx=$(($(asc ${INSTALL_PROTOCOLS[w]}) - 98))
      local _proto_name="${PROTOCOL_LIST[$_proto_idx]}"
      [ "$w" -ge 9 ] && hint " $(( w+1 )). ${_proto_name} " || hint " $(( w+1 )) . ${_proto_name} "
    done
  fi

  local NUM=${#INSTALL_PROTOCOLS[@]}
  local PUBLIC_NUM=0 _proto
  for _proto in "${INSTALL_PROTOCOLS[@]}"; do
    is_public_protocol "$_proto" && (( PUBLIC_NUM++ )) || true
  done
  # 只有直连协议需要对外端口；每个直连协议仍生成普通 + WARP 两个入站
  local PORT_NEED=$(( PUBLIC_NUM * 2 ))

  # Nginx 端口需要先确定，内部协议分配本地端口时要避开它
  INSTALL_NGINX="y"
  if ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL" && [ -z "$NGINX_PORT" ]; then
    (( STEP_NUM++ )) || true
    input_nginx_port
  fi
  NGINX_PORT=${NGINX_PORT:-"$NGINX_PORT_DEFAULT"}

  if [ "$PUBLIC_NUM" -lt "$NUM" ] && ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL"; then
    hint "\n $(text 196) "
  fi

  if [ "$PORT_NEED" -gt 0 ] && ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL" && [ -z "$START_PORT" ]; then
    (( STEP_NUM++ )) || true
    local PROTO_NAME=''
    if [ "$PUBLIC_NUM" -eq 1 ]; then
      # 只有一个直连协议：直接问该协议端口，回车留空即用默认值
      for _proto in "${INSTALL_PROTOCOLS[@]}"; do
        is_public_protocol "$_proto" && PROTO_NAME="${PROTOCOL_LIST[$(( $(asc "$_proto") - 98 ))]}" && break
      done
      input_start_port "$PORT_NEED" 211
    else
      input_start_port "$PORT_NEED"
    fi
  fi
  START_PORT=${START_PORT:-"$START_PORT_DEFAULT"}

  assign_protocol_ports "${INSTALL_PROTOCOLS[@]}" || error " $(text 195) "

  grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL" && SERVER_IP=${SERVER_IP:-"$SERVER_IP_DEFAULT"}
  TLS_SERVER=${TLS_SERVER:-"addons.mozilla.org"}

  if ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL"; then
    (( STEP_NUM++ )) || true
    reading "\n $(text 59) " SERVER_IP
  fi
  SERVER_IP=${SERVER_IP:-"$SERVER_IP_DEFAULT"}

  if ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL"; then
    if [ -z "$ARGO_DOMAIN" ]; then
      (( STEP_NUM++ )) || true
      reading "\n $(text 10) " ARGO_DOMAIN
    fi
    if [[ -n "$ARGO_DOMAIN" && ! "$ARGO_DOMAIN" =~ trycloudflare\.com$ && -z "$ARGO_AUTH" ]]; then
      hint "\n $(text 11)"
      reading "\n $(text 86) " ARGO_AUTH
    fi
  fi

  local HAS_REALITY=false
  for p in "${INSTALL_PROTOCOLS[@]}"; do [[ "$p" =~ ^[bd]$ ]] && HAS_REALITY=true && break; done
  if $HAS_REALITY; then
    if [ -z "$REALITY_PRIVATE" ] && [ -s "$CUSTOM_FILE" ]; then
      local _pk_in_custom
      _pk_in_custom=$(awk -F= '/^privateKey=/{print $2}' "$CUSTOM_FILE")
      [[ -n "$_pk_in_custom" && "$_pk_in_custom" != '__KEY_UNSET__' ]] && REALITY_PRIVATE="$_pk_in_custom"
      [[ -n "$REALITY_PRIVATE" && "$REALITY_PRIVATE" != '__KEY_UNSET__' ]] && REALITY_PUBLIC=$(awk -F= '/^publicKey=/{print $2}' "$CUSTOM_FILE")
    fi
    [[ "$REALITY_PRIVATE" == '__KEY_UNSET__' ]] && REALITY_PRIVATE=''
    [[ "$REALITY_PUBLIC" == '__KEY_UNSET__' ]] && REALITY_PUBLIC=''
    if [ -z "$REALITY_PRIVATE" ]; then
      if ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL"; then
        (( STEP_NUM++ )) || true
        reading "\n $(text 98) " REALITY_PRIVATE
      fi
      if [ -z "$REALITY_PRIVATE" ]; then
        generate_reality_keypair
      else
        # 从私钥生成公钥：优先使用 OpenSSL 本地生成，回退使用远程 API
        if command -v xxd >/dev/null 2>&1; then
          local B64 MOD PREFIX_HEX PRIV_HEX PRIV_LEN
          B64=$(printf '%s' "$REALITY_PRIVATE" | tr '_-' '/+')
          MOD=$(( ${#B64} % 4 ))
          if [ "$MOD" -eq 2 ]; then
            B64="${B64}=="
          elif [ "$MOD" -eq 3 ]; then
            B64="${B64}="
          elif [ "$MOD" -ne 0 ]; then
            B64=''
          fi

          if [ -n "$B64" ] && echo "$B64" | base64 -d > "$TEMP_DIR/_X25519_PRIV_RAW" 2>/dev/null; then
            PRIV_LEN=$(stat -c%s "$TEMP_DIR/_X25519_PRIV_RAW" 2>/dev/null || stat -f%z "$TEMP_DIR/_X25519_PRIV_RAW")
            if [ "$PRIV_LEN" -eq 32 ]; then
              PREFIX_HEX="302e020100300506032b656e04220420"
              PRIV_HEX=$(xxd -p -c 256 "$TEMP_DIR/_X25519_PRIV_RAW" | tr -d '\n')
              printf "%s%s" "$PREFIX_HEX" "$PRIV_HEX" | xxd -r -p > "$TEMP_DIR/_X25519_PRIV_DER"
              if openssl pkcs8 -inform DER -in "$TEMP_DIR/_X25519_PRIV_DER" -nocrypt -out "$TEMP_DIR/_X25519_PRIV_PEM" 2>/dev/null && \
                 openssl pkey -in "$TEMP_DIR/_X25519_PRIV_PEM" -pubout -outform DER > "$TEMP_DIR/_X25519_PUB_DER" 2>/dev/null; then
                tail -c 32 "$TEMP_DIR/_X25519_PUB_DER" > "$TEMP_DIR/_X25519_PUB_RAW"
                REALITY_PUBLIC=$(base64 -w0 "$TEMP_DIR/_X25519_PUB_RAW" | tr '+/' '-_' | sed -E 's/=+$//')
              fi
            fi
          fi
        fi

        # 方法 1 失败，尝试方法 2：远程 API
        if [ -z "$REALITY_PUBLIC" ]; then
          REALITY_PUBLIC=$(wget --no-check-certificate -qO- --tries=3 --timeout=2 \
            "https://realitykey.cloudflare.now.cc/?privateKey=$REALITY_PRIVATE" \
            | awk -F '"' '/publicKey/{print $4}')
        fi

        # 都失败，生成随机密钥对
        if [ -z "$REALITY_PUBLIC" ]; then
          warning " $(text 99) "
          generate_reality_keypair
        fi
      fi
    fi
  fi

  local _HAS_WS_XHTTP=false _HAS_XHTTP_DIRECT=false
  for p in "${INSTALL_PROTOCOLS[@]}"; do
    [[ "$p" =~ ^[efghi]$ ]] && _HAS_WS_XHTTP=true && break
  done
  for p in "${INSTALL_PROTOCOLS[@]}"; do
    [[ "$p" == 'j' ]] && _HAS_XHTTP_DIRECT=true && break
  done

  if [ -z "$SERVER" ]; then
    if $_HAS_WS_XHTTP; then
      if ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL"; then
        (( STEP_NUM++ )) || true
        echo ""
        for c in "${!CDN_DOMAIN[@]}"; do
          hint " $((c+1)). ${CDN_DOMAIN[c]} "
        done
        # 非法输入会重新询问，不会中断安装
        input_preferred_addr 42 default || error " $(text 118) "
        SERVER="$PREFERRED_ADDR"
        SERVER_PORT="$PREFERRED_PORT"
      else
        SERVER="${CDN_DOMAIN[0]}"
        SERVER_PORT=443
      fi
    else
      SERVER='__CDN_UNSET__'
      SERVER_PORT=443
    fi
  fi

  if [[ -n "$SERVER" && "$SERVER" != '__CDN_UNSET__' ]]; then
    parse_preferred_addr "$(preferred_endpoint "$SERVER" "${SERVER_PORT:-443}")" || error " $(text 118) "
    SERVER="$PREFERRED_ADDR"
    SERVER_PORT="$PREFERRED_PORT"
    SERVER_DISPLAY="$PREFERRED_DISPLAY"
  fi

  if [[ " ${INSTALL_PROTOCOLS[*]} " =~ " c " ]]; then
    if ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL"; then
      (( STEP_NUM++ )) || true
      input_hopping_port
    elif [ -n "$PORT_HOPPING_RANGE" ]; then
      # 非交互模式：config.conf 填了 PORT_HOPPING_RANGE，直接解析
      local _R=${PORT_HOPPING_RANGE//-/:}
      PORT_HOPPING_RANGE=$_R
      PORT_HOPPING_START=${_R%:*}
      PORT_HOPPING_END=${_R#*:}
      IS_HOPPING=is_hopping
    fi
    IS_HOPPING=${IS_HOPPING:-no_hopping}
  fi

  if $_HAS_WS_XHTTP; then
    if ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL" && [ -z "$WS_PATH" ]; then
      (( STEP_NUM++ )) || true
      reading "\n $(text 13) " WS_PATH
    fi
    local a=5
    until [[ -z "$WS_PATH" || "$WS_PATH" =~ ^[A-Za-z0-9_.@-]+$ ]]; do
      (( a-- )) || true
      [ "$a" = 0 ] && error " $(text 3) " || reading " $(text 14) " WS_PATH
    done
    WS_PATH=${WS_PATH:-"$WS_PATH_DEFAULT"}
  fi

  if $_HAS_XHTTP_DIRECT && [[ ! " ${INSTALL_PROTOCOLS[*]} " =~ " c " ]]; then
    info "\n XHTTP Direct TLS certificate: ${WORK_DIR}/cert/cert.pem \n"
  fi

  input_uuid

  local EMOJI_VAL="${EMOJI4:-$EMOJI6}"
  if [ -z "$NODE_NAME" ]; then
    if command -v hostname >/dev/null 2>&1; then
      local HOST_NAME=$(hostname)
    elif [ -s /etc/hostname ]; then
      local HOST_NAME=$(cat /etc/hostname)
    else
      local HOST_NAME="ArgoX"
    fi
    NODE_NAME_DEFAULT="${EMOJI_VAL}${EMOJI_VAL:+ }${HOST_NAME}"
    if ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL"; then
      (( STEP_NUM++ )) || true
      reading "\n $(text 49) " NODE_NAME
    fi
    NODE_NAME=${NODE_NAME:-"$HOST_NAME"}
  fi
  grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL" || NODE_NAME="${EMOJI_VAL}${EMOJI_VAL:+ }${NODE_NAME}"
}

# 快速安装变量初始化
fast_install_variables() {
  # 默认只装 e (VLESS + WS)；若已通过 config/环境变量指定则沿用
  if [ -z "${INSTALL_PROTOCOLS[*]}" ]; then
    INSTALL_PROTOCOLS=(e)
  elif [[ "${#INSTALL_PROTOCOLS[@]}" -eq 1 && "${INSTALL_PROTOCOLS[0],,}" =~ ^a$ ]]; then
    read -r -a INSTALL_PROTOCOLS <<< "$(selectable_protocol_letters)"
  elif [[ "${#INSTALL_PROTOCOLS[@]}" -eq 1 && "${#INSTALL_PROTOCOLS[0]}" -gt 1 ]]; then
    local _proto_str="${INSTALL_PROTOCOLS[0]}"
    INSTALL_PROTOCOLS=()
    while IFS= read -r -n1 _ch; do
      [ -n "$_ch" ] && INSTALL_PROTOCOLS+=("$_ch")
    done <<< "$_proto_str"
  fi

  START_PORT=${START_PORT:-"$START_PORT_DEFAULT"}
  NGINX_PORT=${NGINX_PORT:-"$NGINX_PORT_DEFAULT"}
  assign_protocol_ports "${INSTALL_PROTOCOLS[@]}" || error " $(text 195) "

  # 极速安装模式：如果填了 PORT_HOPPING_RANGE，自动解析并启用端口跳跃
  if [ -z "$IS_HOPPING" ] && [ -n "$PORT_HOPPING_RANGE" ]; then
    local _R=${PORT_HOPPING_RANGE//-/:}
    PORT_HOPPING_RANGE=$_R
    PORT_HOPPING_START=${_R%:*}
    PORT_HOPPING_END=${_R#*:}
    IS_HOPPING=is_hopping
  fi
  IS_HOPPING=${IS_HOPPING:-no_hopping}

  SERVER=${SERVER:-"${CDN_DOMAIN[0]}"}
  SERVER_PORT=${SERVER_PORT:-${cdnPort:-443}}
  if [ "$SERVER" != '__CDN_UNSET__' ]; then
    parse_preferred_addr "$(preferred_endpoint "$SERVER" "$SERVER_PORT")" || error " $(text 118) "
    SERVER="$PREFERRED_ADDR"
    SERVER_PORT="$PREFERRED_PORT"
    SERVER_DISPLAY="$PREFERRED_DISPLAY"
  fi
  UUID=${UUID:-$(cat /proc/sys/kernel/random/uuid)}
  WS_PATH=${WS_PATH:-"$WS_PATH_DEFAULT"}

  check_system_ip
  SERVER_IP=${SERVER_IP:-$SERVER_IP_DEFAULT}
  local EMOJI_VAL="${EMOJI4:-$EMOJI6}"
  if command -v hostname >/dev/null 2>&1; then
    local HOST_NAME=$(hostname)
  elif [ -s /etc/hostname ]; then
    local HOST_NAME=$(cat /etc/hostname)
  else
    local HOST_NAME="ArgoX"
  fi
  NODE_NAME="${EMOJI_VAL}${EMOJI_VAL:+ }${HOST_NAME}"
}

# 检测并安装依赖，Alpine 额外处理 BusyBox wget 和 openrc，其他系统补充 iproute2 和 systemctl
check_dependencies() {
  local DEPS_CHECK=() DEPS_INSTALL=() TO_INSTALL=()

  # 1. 基础通用依赖 (所有系统都需要)
  DEPS_CHECK=(  "wget" "bash" "ss"       "nginx" "unzip" "openssl")
  DEPS_INSTALL=("wget" "bash" "iproute2" "nginx" "unzip" "openssl")

  # 2. 根据系统差异补充初始化系统依赖（不含防火墙，防火墙仅端口跳跃时按需安装）
  if [ "$SYSTEM" = 'Alpine' ]; then
    # Alpine 特有处理：检查 BusyBox wget
    local CHECK_WGET=$(wget 2>&1 | sed -n 1p)
    grep -qi 'busybox' <<< "$CHECK_WGET" && TO_INSTALL+=("wget")

    DEPS_CHECK+=("rc-update")
    DEPS_INSTALL+=("openrc")
  else
    DEPS_CHECK+=("systemctl")
    DEPS_INSTALL+=("systemctl")
  fi

  # 3. 统一循环检查
  for i in "${!DEPS_CHECK[@]}"; do
    ! command -v "${DEPS_CHECK[i]}" >/dev/null 2>&1 && TO_INSTALL+=("${DEPS_INSTALL[i]}")
  done

  # 4. 数组去重并执行安装
  if [ "${#TO_INSTALL[@]}" -gt 0 ]; then
    # 去重处理
    TO_INSTALL=($(printf "%s\n" "${TO_INSTALL[@]}" | sort -u))

    info "\n $(text 7) $(sed "s/ /,&/g" <<< "${TO_INSTALL[*]}") \n"

    # CentOS 通常不需要频繁 update，节省时间
    [ "$SYSTEM" != 'CentOS' ] && ${PACKAGE_UPDATE[int]} >/dev/null 2>&1
    ${PACKAGE_INSTALL[int]} "${TO_INSTALL[@]}" >/dev/null 2>&1
  else
    info "\n $(text 8) \n"
  fi

  # 5. 后置处理: 禁用 nginx 默认自启 (防止端口冲突)
  if command -v nginx >/dev/null 2>&1; then
    if [ "$SYSTEM" = 'Alpine' ]; then
      rc-update del nginx default >/dev/null 2>&1 || true
    else
      cmd_systemctl disable nginx >/dev/null 2>&1 || true
    fi
  fi
}

# 输入 uuid
input_uuid() {
  local _uuid_step_done=false
  local a=6
  until [[ "${UUID,,}" =~ ^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$ ]]; do
    (( a-- )) || true
    [ "$a" = 0 ] && error "\n $(text 3) \n"
    UUID_DEFAULT=$(cat /proc/sys/kernel/random/uuid)
    if ! grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL"; then
      $_uuid_step_done || { (( STEP_NUM++ )) || true; _uuid_step_done=true; }
      reading "\n $(text 12) " UUID
    fi
    UUID=${UUID:-"$UUID_DEFAULT"}
    [[ ! "${UUID,,}" =~ ^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$ ]] && warning "\n $(text 4) "
  done
}

# 输入直连协议起始端口，连续 NUM 个端口逐一检测是否被占用
# PORT_CHECK_IGNORE 中的端口不参与占用检测（改端口时忽略当前服务自身占用的端口）
PORT_CHECK_IGNORE=()
input_start_port() {
  local NUM=$1
  local PTEXT="${2:-56}"
  local PORT_ERROR_TIME=6
  while true; do
    [ "$PORT_ERROR_TIME" -lt 6 ] && unset IN_USED START_PORT
    (( PORT_ERROR_TIME-- )) || true
    if [ "$PORT_ERROR_TIME" = 0 ]; then
      error "\n $(text 3) \n"
    else
      [ -z "$START_PORT" ] && reading "\n $(text "$PTEXT") " START_PORT
    fi
    START_PORT=${START_PORT:-"$START_PORT_DEFAULT"}
    if [[ "$START_PORT" =~ ^[1-9][0-9]{2,4}$ && "$START_PORT" -ge "$MIN_PORT" && "$START_PORT" -le $(( MAX_PORT - NUM + 1 )) ]]; then
      local IN_USED=()
      local port
      refresh_port_snapshot
      for ((port=START_PORT; port<START_PORT+NUM; port++)); do
        if [ "$port" = "$NGINX_PORT" ]; then
          IN_USED+=("$port")
        elif is_port_in_use "$port" && ! _in_list "$port" "${PORT_CHECK_IGNORE[@]}"; then
          IN_USED+=("$port")
        fi
      done
      [ "${#IN_USED[@]}" -eq 0 ] && break || warning "\n $(text 61) ${IN_USED[*]} \n"
    fi
  done
}

# 判断协议是否直连（端口需要对外暴露）
is_public_protocol() {
  [[ "$1" =~ ^[bcdjklm]$ ]]
}

# 判断 inbound tag 是否属于 Argo/Nginx 内部协议（只监听 127.0.0.1）
# 支持传入完整 tag（"节点名 vless-ws"）或协议 tag（"vless-ws"）
is_internal_tag() {
  local _t="${1##* }"
  case "${_t%-warp}" in
    vless-ws|vmess-ws|trojan-ws|ss-ws|xhttp-h1.1-cdn) return 0 ;;
  esac
  return 1
}

# 判断值是否在参数列表中
_in_list() {
  local _needle="$1"; shift
  local _item
  for _item in "$@"; do
    [ "$_item" = "$_needle" ] && return 0
  done
  return 1
}

# 为内部协议寻找一段连续空闲的本地端口
# 用法: alloc_internal_port_base <需要数量> [公网起始] [公网数量] [需排除的端口...]
alloc_internal_port_base() {
  local _need=$1 _pub_start=${2:-} _pub_count=${3:-0}
  if [ "$#" -ge 3 ]; then shift 3; else shift "$#"; fi
  local _excludes=("$@")
  local _base=$INTERNAL_PORT_BASE_DEFAULT _p _ok
  [[ "$_need" =~ ^[0-9]+$ ]] && [ "$_need" -gt 0 ] || return 1
  refresh_port_snapshot
  while [ "$_base" -le $(( MAX_PORT - _need + 1 )) ]; do
    _ok=true
    for (( _p = _base; _p < _base + _need; _p++ )); do
      # 避开直连端口段、Nginx 端口、已占用端口
      if [ -n "$_pub_start" ] && [ "$_pub_count" -gt 0 ] \
         && [ "$_p" -ge "$_pub_start" ] && [ "$_p" -lt $(( _pub_start + _pub_count )) ]; then
        _ok=false; break
      fi
      [ "$_p" = "$NGINX_PORT" ] && { _ok=false; break; }
      _in_list "$_p" "${_excludes[@]}" && { _ok=false; break; }
      is_port_in_use "$_p" && { _ok=false; break; }
    done
    if $_ok; then
      printf '%s' "$_base"
      return 0
    fi
    (( _base++ )) || true
  done
  return 1
}

# 按协议列表分配端口：直连协议占用 START_PORT 起的连续段，内部协议自动分配本地端口
assign_protocol_ports() {
  local _list=("$@")
  local _num=${#_list[@]} _pub_num=0 _int_num=0 _pub_i=0 _int_i=0
  local _p _base='' _port _warp
  for _p in "${_list[@]}"; do
    if is_public_protocol "$_p"; then (( _pub_num++ )) || true; else (( _int_num++ )) || true; fi
  done
  if [ "$_int_num" -gt 0 ]; then
    _base=$(alloc_internal_port_base $(( _int_num * 2 )) "${START_PORT:-$START_PORT_DEFAULT}" $(( _pub_num * 2 ))) || return 1
  fi
  for _p in "${_list[@]}"; do
    if is_public_protocol "$_p"; then
      _port=$(( START_PORT + _pub_i ))
      _warp=$(( START_PORT + _pub_num + _pub_i ))
      (( _pub_i++ )) || true
    else
      _port=$(( _base + _int_i ))
      _warp=$(( _base + _int_num + _int_i ))
      (( _int_i++ )) || true
    fi
    case "$_p" in
      b) REALITY_PORT=$_port; REALITY_WARP_PORT=$_warp ;;
      c) HY2_PORT=$_port; HY2_WARP_PORT=$_warp ;;
      d) GRPC_PORT=$_port; GRPC_WARP_PORT=$_warp ;;
      e) VLESS_WS_PORT=$_port; VLESS_WS_WARP_PORT=$_warp ;;
      f) VMESS_WS_PORT=$_port; VMESS_WS_WARP_PORT=$_warp ;;
      g) TROJAN_WS_PORT=$_port; TROJAN_WS_WARP_PORT=$_warp ;;
      h) SS_WS_PORT=$_port; SS_WS_WARP_PORT=$_warp ;;
      i) VLESS_XHTTP_PORT=$_port; VLESS_XHTTP_WARP_PORT=$_warp ;;
      j) XHTTP_PORT=$_port; XHTTP_WARP_PORT=$_warp ;;
      k) TROJAN_PORT=$_port; TROJAN_WARP_PORT=$_warp ;;
      l) SS2022_PORT=$_port; SS2022_WARP_PORT=$_warp ;;
      m) SOCKS5_PORT=$_port; SOCKS5_WARP_PORT=$_warp ;;
    esac
  done
}

# 输入 Nginx 端口
input_nginx_port() {
  local PORT_ERROR_TIME=6
  grep -q 'noninteractive_install' <<< "$NONINTERACTIVE_INSTALL" && NGINX_PORT=${NGINX_PORT:-"$NGINX_PORT_DEFAULT"}
  while true; do
    [ "$PORT_ERROR_TIME" -lt 6 ] && unset NGINX_PORT
    (( PORT_ERROR_TIME-- )) || true
    if [ "$PORT_ERROR_TIME" = 0 ]; then
      error "\n $(text 3) \n"
    else
      [ -z "$NGINX_PORT" ] && reading "\n $(text 68) " NGINX_PORT
    fi
    NGINX_PORT=${NGINX_PORT:-"$NGINX_PORT_DEFAULT"}
    if [[ "$NGINX_PORT" =~ ^[1-9][0-9]{1,4}$ && "$NGINX_PORT" -ge "$MIN_PORT" && "$NGINX_PORT" -le "$MAX_PORT" ]]; then
      refresh_port_snapshot
      is_port_in_use "$NGINX_PORT" && warning "\n $(text 61) $NGINX_PORT \n" || break
    fi
  done
}

# 拼接 host:port，IPv6 自动补方括号，避免解析失败
preferred_endpoint() {
  local _h="${1:-}" _p="${2:-443}"
  if [[ "$_h" == *:* && "$_h" != \[* ]]; then
    printf '[%s]:%s' "$_h" "$_p"
  else
    printf '%s:%s' "$_h" "$_p"
  fi
}

parse_preferred_addr() {
  local _raw="$1" _host='' _port='443'
  _raw=$(printf '%s' "$_raw" | sed 's/[[:space:]]//g; s/：/:/g; s/。/./g; s/【/[/g; s/】/]/g')
  [ -z "$_raw" ] && return 1

  if [[ "$_raw" =~ ^\[([0-9A-Fa-f:]+)\](:([0-9]{1,5}))?$ ]]; then
    _host="${BASH_REMATCH[1]}"
    [ -n "${BASH_REMATCH[3]}" ] && _port="${BASH_REMATCH[3]}"
  elif [[ "$_raw" =~ ^((([0-9]{1,3})\.){3}([0-9]{1,3}))(:([0-9]{1,5}))?$ ]]; then
    _host="${BASH_REMATCH[1]}"
    [ -n "${BASH_REMATCH[6]}" ] && _port="${BASH_REMATCH[6]}"
    IFS='.' read -r _o1 _o2 _o3 _o4 <<< "$_host"
    for _oct in "$_o1" "$_o2" "$_o3" "$_o4"; do
      [[ "$_oct" =~ ^[0-9]+$ ]] || return 1
      [ "$_oct" -gt 255 ] && return 1
    done
  elif [[ "$_raw" =~ ^([A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?(\.([A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?))+)(:([0-9]{1,5}))?$ ]]; then
    _host="${BASH_REMATCH[1]}"
    [ -n "${BASH_REMATCH[7]}" ] && _port="${BASH_REMATCH[7]}"
  else
    return 1
  fi

  [[ "$_port" =~ ^[0-9]+$ ]] || return 1
  [ "$_port" -lt 1 ] || [ "$_port" -gt 65535 ] && return 1

  PREFERRED_ADDR="$_host"
  PREFERRED_PORT="$_port"
  if [[ "$_host" == *:* ]]; then
    PREFERRED_DISPLAY="[$_host]:$_port"
  else
    PREFERRED_DISPLAY="$_host:$_port"
  fi
  return 0
}

# 交互读取优选地址，输入非法时提示并重新输入，不会直接退出脚本
# 用法: input_preferred_addr <提示文本编号> [empty]
#   empty=default（默认）：空输入使用 CDN_DOMAIN[0]:443
#   empty=cancel         ：空输入返回 1，由调用方保持原值 / 取消
# 成功返回 0，并写入 PREFERRED_ADDR / PREFERRED_PORT / PREFERRED_DISPLAY
# 返回 1 = 空输入取消；返回 2 = 连续多次非法输入
input_preferred_addr() {
  local _tid="${1:-42}" _empty="${2:-default}" _input _tries=0
  while :; do
    _input=''
    reading "\n $(text "$_tid") " _input
    _input="${_input#"${_input%%[![:space:]]*}"}"
    _input="${_input%"${_input##*[![:space:]]}"}"
    # 序号选择（1..CDN_DOMAIN 数量）
    if [[ "$_input" =~ ^[0-9]{1,2}$ ]] && [ "$_input" -ge 1 ] && [ "$_input" -le "${#CDN_DOMAIN[@]}" ]; then
      PREFERRED_ADDR="${CDN_DOMAIN[$((_input-1))]}"
      PREFERRED_PORT=443
      PREFERRED_DISPLAY="${PREFERRED_ADDR}:443"
      return 0
    fi
    # 空输入：使用默认值或取消
    if [ -z "$_input" ]; then
      [ "$_empty" = 'cancel' ] && return 1
      PREFERRED_ADDR="${CDN_DOMAIN[0]}"
      PREFERRED_PORT=443
      PREFERRED_DISPLAY="${CDN_DOMAIN[0]}:443"
      return 0
    fi
    # 域名 / IPv4 / [IPv6]，可带 :端口
    parse_preferred_addr "$_input" && return 0
    (( _tries++ )) || true
    warning "\n $(text 118) \n"
    [ "$_tries" -ge 8 ] && return 2
  done
}

# 从已安装的 inbound.json / protocols 等配置文件中读取各参数，供 export_list / change_protocols 复用
fetch_nodes_value() {
  unset SERVER_IP REALITY_PORT REALITY_WARP_PORT REALITY_PUBLIC REALITY_PRIVATE TLS_SERVER SERVER SERVER_PORT SERVER_DISPLAY UUID WS_PATH NODE_NAME SS_WS_METHOD SS_DIRECT_METHOD SS2022_PASSWORD GRPC_PORT GRPC_WARP_PORT HY2_PORT HY2_WARP_PORT VLESS_WS_PORT VLESS_WS_WARP_PORT VMESS_WS_PORT VMESS_WS_WARP_PORT TROJAN_WS_PORT TROJAN_WS_WARP_PORT SS_WS_PORT SS_WS_WARP_PORT VLESS_XHTTP_PORT VLESS_XHTTP_WARP_PORT XHTTP_PORT XHTTP_WARP_PORT TROJAN_PORT TROJAN_WARP_PORT SS2022_PORT SS2022_WARP_PORT SOCKS5_PORT SOCKS5_WARP_PORT SERVER_IP_1 SERVER_IP_2 HY2_UP_NOW HY2_DOWN_NOW

  [ -s "$CUSTOM_FILE" ] && . "$CUSTOM_FILE"
  SERVER_IP="${serverIp:-}"
  REALITY_PRIVATE="${privateKey:-}"
  REALITY_PUBLIC="${publicKey:-}"
  SERVER="${cdn:-}"
  SERVER_PORT="${cdnPort:-443}"
  unset serverIp privateKey publicKey cdn cdnPort language

  local JSON
  JSON=$(grep -v '^//' $WORK_DIR/inbound.json 2>/dev/null)
  [ -z "$JSON" ] && [ ! -s "$CUSTOM_FILE" ] && return 1
  [ -z "$JSON" ] && return 0

  REALITY_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "reality-vision") | .port] | .[0] // empty' 2>/dev/null)
  REALITY_WARP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "reality-vision-warp") | .port] | .[0] // empty' 2>/dev/null)
  TLS_SERVER=$(echo "$JSON" | $WORK_DIR/jq -r '.inbounds[] | select(.streamSettings.security=="reality") | .streamSettings.realitySettings.serverNames[0]' 2>/dev/null | head -1)
  UUID=$(echo "$JSON" | $WORK_DIR/jq -r '.inbounds[0].settings.clients[0].id // .inbounds[0].settings.clients[0].password // .inbounds[0].settings.clients[0].auth // .inbounds[0].settings.accounts[0].pass // empty')
  WS_PATH=$(echo "$JSON" | $WORK_DIR/jq -r '.inbounds[] | select(.streamSettings.network=="ws") | .streamSettings.wsSettings.path' 2>/dev/null | head -1 | sed 's|/||; s|-vl$||; s|-vm$||; s|-tr$||; s|-sh$||; s|-xh$||; s|-warp$||')
  NODE_NAME=$(echo "$JSON" | $WORK_DIR/jq -r '.inbounds[0].tag // empty' | sed -E 's/ (reality-vision|hysteria2|reality-grpc|vless-ws|vmess-ws|trojan-ws|ss-ws|xhttp-h1\.1-cdn|xhttp-h3-direct|trojan-direct|ss2022-direct|socks5-direct)(-warp)?$//')
  SS_WS_METHOD=$(echo "$JSON" | $WORK_DIR/jq -r '.inbounds[] | select((.tag | split(" ")[-1]) | test("^ss-ws(-warp)?$")) | .settings.clients[0].method // empty' 2>/dev/null | head -1)
  SS2022_PASSWORD=$(echo "$JSON" | $WORK_DIR/jq -r '.inbounds[] | select((.tag | split(" ")[-1]) | test("^ss2022-direct(-warp)?$")) | .settings.password // empty' 2>/dev/null | head -1)
  [ -z "$SS2022_PASSWORD" ] && SS2022_PASSWORD=$(echo "$JSON" | $WORK_DIR/jq -r '.inbounds[] | select((.tag | split(" ")[-1]) | test("^ss2022-direct(-warp)?$")) | .settings.clients[0].password // empty' 2>/dev/null | head -1)
  SS_DIRECT_METHOD=$(echo "$JSON" | $WORK_DIR/jq -r --arg tag "${NODE_TAG[10]}" '.inbounds[] | select((.tag | split(" ")[-1]) | test("^" + $tag + "(-warp)?$")) | .settings.method | select(. != null)' | head -1)
  GRPC_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "reality-grpc") | .port] | .[0] // empty' 2>/dev/null)
  GRPC_WARP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "reality-grpc-warp") | .port] | .[0] // empty' 2>/dev/null)
  HY2_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "hysteria2") | .port] | .[0] // empty' 2>/dev/null)
  HY2_WARP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "hysteria2-warp") | .port] | .[0] // empty' 2>/dev/null)
  VLESS_WS_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "vless-ws") | .port] | .[0] // empty' 2>/dev/null)
  VLESS_WS_WARP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "vless-ws-warp") | .port] | .[0] // empty' 2>/dev/null)
  VMESS_WS_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "vmess-ws") | .port] | .[0] // empty' 2>/dev/null)
  VMESS_WS_WARP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "vmess-ws-warp") | .port] | .[0] // empty' 2>/dev/null)
  TROJAN_WS_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "trojan-ws") | .port] | .[0] // empty' 2>/dev/null)
  TROJAN_WS_WARP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "trojan-ws-warp") | .port] | .[0] // empty' 2>/dev/null)
  SS_WS_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "ss-ws") | .port] | .[0] // empty' 2>/dev/null)
  SS_WS_WARP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "ss-ws-warp") | .port] | .[0] // empty' 2>/dev/null)
  VLESS_XHTTP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "xhttp-h1.1-cdn") | .port] | .[0] // empty' 2>/dev/null)
  VLESS_XHTTP_WARP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "xhttp-h1.1-cdn-warp") | .port] | .[0] // empty' 2>/dev/null)
  XHTTP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "xhttp-h3-direct") | .port] | .[0] // empty' 2>/dev/null)
  XHTTP_WARP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "xhttp-h3-direct-warp") | .port] | .[0] // empty' 2>/dev/null)
  [ -z "$TLS_SERVER" ] && TLS_SERVER=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.streamSettings.network=="hysteria") | .streamSettings.tlsSettings.serverNames[0]] | .[0] // empty' 2>/dev/null)
  [ -z "$TLS_SERVER" ] && TLS_SERVER=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select((.tag | split(" ")[-1]) | test("^trojan-direct(-warp)?$")) | .streamSettings.tlsSettings.serverName // .streamSettings.tlsSettings.serverNames[0]] | .[0] // empty' 2>/dev/null)
  [ -z "$TLS_SERVER" ] && [ -s "$WORK_DIR/cert/cert.pem" ] && TLS_SERVER=$(openssl x509 -noout -ext subjectAltName -in "$WORK_DIR/cert/cert.pem" 2>/dev/null | awk -F 'DNS:' '/DNS:/{gsub(/,.*/,"",$2);print $2; exit}')
  [ -z "$SS2022_PASSWORD" ] && SS2022_PASSWORD="$(openssl rand -base64 16)"
  TROJAN_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "trojan-direct") | .port] | .[0] // empty' 2>/dev/null)
  TROJAN_WARP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "trojan-direct-warp") | .port] | .[0] // empty' 2>/dev/null)
  SS2022_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "ss2022-direct") | .port] | .[0] // empty' 2>/dev/null)
  SS2022_WARP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "ss2022-direct-warp") | .port] | .[0] // empty' 2>/dev/null)
  SOCKS5_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "socks5-direct") | .port] | .[0] // empty' 2>/dev/null)
  SOCKS5_WARP_PORT=$(echo "$JSON" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "socks5-direct-warp") | .port] | .[0] // empty' 2>/dev/null)

  [ -z "$WS_PATH" ] && WS_PATH="$WS_PATH_DEFAULT"
  [ -z "$NODE_NAME" ] && NODE_NAME="ArgoX"
  if [[ -z "$SERVER" || "$SERVER" == '__CDN_UNSET__' ]]; then
    SERVER='__CDN_UNSET__'
    SERVER_PORT=443
    SERVER_DISPLAY='__CDN_UNSET__'
  elif parse_preferred_addr "$(preferred_endpoint "$SERVER" "$SERVER_PORT")"; then
    SERVER="$PREFERRED_ADDR"
    SERVER_PORT="$PREFERRED_PORT"
    SERVER_DISPLAY="$PREFERRED_DISPLAY"
  else
    SERVER_PORT=443
    SERVER_DISPLAY="$SERVER"
  fi

  if [[ "$SERVER_IP" =~ : ]]; then
    SERVER_IP_1="[$SERVER_IP]"
    SERVER_IP_2="[[$SERVER_IP]]"
  else
    SERVER_IP_1="$SERVER_IP"
    SERVER_IP_2="$SERVER_IP"
  fi

  # 读取 Hysteria2 带宽参数（从订阅文件 proxies 中解析）
  if [ -n "$HY2_PORT" ] && [ -s "${WORK_DIR}/subscribe/proxies" ]; then
    local HY2_LINE=$(grep 'type: hysteria2' ${WORK_DIR}/subscribe/proxies)
    if [[ "$HY2_LINE" =~ up:[[:space:]]*\"([0-9]+)[[:space:]]*Mbps\".*down:[[:space:]]*\"([0-9]+)[[:space:]]*Mbps\" ]]; then
      HY2_UP_NOW="${BASH_REMATCH[1]}"
      HY2_DOWN_NOW="${BASH_REMATCH[2]}"
    elif [[ "$HY2_LINE" =~ down:[[:space:]]*\"([0-9]+)[[:space:]]*Mbps\".*up:[[:space:]]*\"([0-9]+)[[:space:]]*Mbps\" ]]; then
      HY2_DOWN_NOW="${BASH_REMATCH[1]}"
      HY2_UP_NOW="${BASH_REMATCH[2]}"
    fi
    HY2_UP_NOW=${HY2_UP_NOW:-200}
    HY2_DOWN_NOW=${HY2_DOWN_NOW:-1000}
  fi

  [ -n "$HY2_PORT" ] && check_port_hopping_nat
  return 0
}

# 获取 Argo 隧道域名，通过传参选择获取方式：
#   quick  - 临时隧道，查询 cloudflared metrics /quicktunnel 端点
#   config - Json/Token 隧道，查询 /config 端点，同时解析出 NGINX_PORT
# 成功解析到域名时写入 custom；失败时保留已有 ARGO_DOMAIN（避免 Token 安装后被清空）
fetch_tunnel_domain() {
  local _MODE="${1:-quick}"
  local _CF_PID _METRICS_ADDR _SAVED_DOMAIN="$ARGO_DOMAIN" _FOUND_DOMAIN=''
  _CF_PID=$(ps -eo pid,args | awk -v d="$WORK_DIR" '$0~(d"/cloudflared"){print $1;exit}')
  [[ "$_CF_PID" =~ ^[0-9]+$ ]] && _METRICS_ADDR=$(ss -nltp | awk -v pid="$_CF_PID" '$0 ~ "pid="pid"," {print $4; exit}' | sed 's/^\*/127.0.0.1/; s/^0\.0\.0\.0/127.0.0.1/')

  if [ "$_MODE" = 'config' ]; then
    [ -z "$_METRICS_ADDR" ] && { [ -n "$_SAVED_DOMAIN" ] && ARGO_DOMAIN="$_SAVED_DOMAIN"; return 1; }
    local _CONFIG_JSON
    _CONFIG_JSON=$(wget -qO- "http://${_METRICS_ADDR}/config" 2>/dev/null)
    if [ -z "$_CONFIG_JSON" ]; then
      [ -n "$_SAVED_DOMAIN" ] && ARGO_DOMAIN="$_SAVED_DOMAIN"
      return 1
    fi
    [ -z "$NGINX_PORT" ] && [ -s "$WORK_DIR/nginx.conf" ] && NGINX_PORT=$(awk '/listen[[:space:]]/{gsub(/;/,""); print $2; exit}' "$WORK_DIR/nginx.conf")
    # 优先匹配 nginx 端口；Token 隧道 dashboard 可能写成 127.0.0.1 / localhost，再回退取首个有效 hostname
    if [ -x "$WORK_DIR/jq" ]; then
      _FOUND_DOMAIN=$($WORK_DIR/jq -r --arg port "${NGINX_PORT:-}" '
        (.config.ingress // []) as $ing
        | first(
            ($ing[] | select(($port | length) > 0 and ((.service // "") | test("^(https?://)?(localhost|127\\.0\\.0\\.1):" + $port + "/?$"))) | .hostname // empty),
            ($ing[] | select((.hostname // "") != "" and (.hostname // "") != "*") | .hostname)
          ) // empty
        ' <<< "$_CONFIG_JSON" 2>/dev/null | head -1)
    fi
    if [ -n "$_FOUND_DOMAIN" ] && [ "$_FOUND_DOMAIN" != 'null' ]; then
      ARGO_DOMAIN="$_FOUND_DOMAIN"
      write_custom 'argoDomain' "$ARGO_DOMAIN"
      return 0
    fi
    [ -n "$_SAVED_DOMAIN" ] && ARGO_DOMAIN="$_SAVED_DOMAIN"
    return 1
  else
    local _ERROR_TIME=20
    until [ -n "$_FOUND_DOMAIN" ]; do
      if [ -z "$_METRICS_ADDR" ]; then
        _CF_PID=$(ps -eo pid,args | awk -v d="$WORK_DIR" '$0~(d"/cloudflared"){print $1;exit}')
        [[ "$_CF_PID" =~ ^[0-9]+$ ]] && \
          _METRICS_ADDR=$(ss -nltp | awk -v pid="$_CF_PID" '$0 ~ "pid="pid"," {print $4; exit}' \
            | sed 's/^\*/127.0.0.1/; s/^0\.0\.0\.0/127.0.0.1/')
      fi
      [ -n "$_METRICS_ADDR" ] && _FOUND_DOMAIN=$(wget -qO- "http://${_METRICS_ADDR}/quicktunnel" | awk -F '"' '{print $4}')
      if [[ ! "$_FOUND_DOMAIN" =~ trycloudflare\.com$ ]]; then
        unset _FOUND_DOMAIN
        (( _ERROR_TIME-- )) || true
        if [ "$_ERROR_TIME" = 0 ]; then
          warning "\n $(text 102) \n"
          [ -n "$_SAVED_DOMAIN" ] && ARGO_DOMAIN="$_SAVED_DOMAIN"
          return 1
        fi
        sleep 2
      else
        break
      fi
    done
    ARGO_DOMAIN="$_FOUND_DOMAIN"
    write_custom 'argoDomain' "$ARGO_DOMAIN"
  fi
}

# 检查并安装 nginx
# 生成100年自签证书（供 Hysteria2 使用）
ssl_certificate() {
  local TLS_SRV="${1:-$TLS_SERVER}"
  [ ! -d ${WORK_DIR}/cert ] && mkdir -p ${WORK_DIR}/cert
  openssl ecparam -genkey -name prime256v1 -out ${WORK_DIR}/cert/private.key 2>/dev/null
  cat > ${WORK_DIR}/cert/cert.conf << EOF
[req]
distinguished_name = req_distinguished_name
x509_extensions = v3_req
prompt = no

[req_distinguished_name]
CN = $(awk -F . '{print $(NF-1)"."$NF}' <<< "$TLS_SRV")

[v3_req]
subjectAltName = @alt_names

[alt_names]
DNS = ${TLS_SRV}
EOF
  openssl req -new -x509 -days 36500 \
    -key ${WORK_DIR}/cert/private.key \
    -out ${WORK_DIR}/cert/cert.pem \
    -config ${WORK_DIR}/cert/cert.conf \
    -subj "/CN=${TLS_SRV}" \
    -extensions v3_req 2>/dev/null
  rm -f ${WORK_DIR}/cert/cert.conf
}

# 生成 UFW PortHopping 备注
# 向指定的 UFW 规则文件写入 PortHopping NAT 规则块
add_port_hopping_ufw_block() {
  local RULES_FILE="$1" BLOCK_BEGIN="$2" BLOCK_END="$3" PORT_HOPPING_START="$4" PORT_HOPPING_END="$5" PORT_HOPPING_TARGET="$6" COMMENT="$7"
  [ ! -e "$RULES_FILE" ] && return 0
  [ -z "$PORT_HOPPING_START" ] || [ -z "$PORT_HOPPING_END" ] || [ -z "$PORT_HOPPING_TARGET" ] || [ -z "$COMMENT" ] && return 1
  awk -v begin="$BLOCK_BEGIN" -v end="$BLOCK_END" -v start="$PORT_HOPPING_START" -v finish="$PORT_HOPPING_END" -v target="$PORT_HOPPING_TARGET" -v comment="$COMMENT" '
    BEGIN { inserted=0 }
    {
      if ($0 ~ /^\*filter/ && inserted==0) {
        print begin
        print "*nat"
        print ":PREROUTING ACCEPT [0:0]"
        print "-A PREROUTING -p udp --dport " start ":" finish " -m comment --comment \"" comment "\" -j DNAT --to-destination :" target
        print "COMMIT"
        print end
        inserted=1
      }
      print
    }
    END {
      if (inserted==0) {
        print begin
        print "*nat"
        print ":PREROUTING ACCEPT [0:0]"
        print "-A PREROUTING -p udp --dport " start ":" finish " -m comment --comment \"" comment "\" -j DNAT --to-destination :" target
        print "COMMIT"
        print end
      }
    }
  ' "$RULES_FILE" > "${TEMP_DIR}/$(basename "$RULES_FILE")" && mv "${TEMP_DIR}/$(basename "$RULES_FILE")" "$RULES_FILE"
}

# 删除指定 UFW 规则文件中的 PortHopping NAT 规则块
del_port_hopping_ufw_block() {
  local RULES_FILE=$1
  local IP_VERSION=$2
  local TEMP_RULES_FILE

  [ ! -e "$RULES_FILE" ] && return 0

  TEMP_RULES_FILE="${TEMP_DIR}/$(basename "$RULES_FILE")"

  awk -v ip_version="$IP_VERSION" '
    BEGIN { in_block=0 }
    {
      if ($0 ~ "^# ArgoX UFW NAT .* " ip_version " BEGIN$") {
        in_block=1
        next
      }
      if (in_block==1 && $0 ~ "^# ArgoX UFW NAT .* " ip_version " END$") {
        in_block=0
        next
      }
      if (in_block==0) print
    }
  ' "$RULES_FILE" > "$TEMP_RULES_FILE" && mv "$TEMP_RULES_FILE" "$RULES_FILE"
}

# 写入 UFW PortHopping NAT 规则
add_port_hopping_ufw_rules() {
  local PH_START=$1 PH_END=$2 TARGET_PORT=$3 COMMENT
  COMMENT="ArgoX UFW NAT ${PH_START}:${PH_END} -> ${TARGET_PORT}"
  [ -z "$PH_START" ] || [ -z "$PH_END" ] || [ -z "$TARGET_PORT" ] && return 1
  local UFW_BEFORE_RULES='/etc/ufw/before.rules'
  local UFW_BEFORE6_RULES='/etc/ufw/before6.rules'
  local UFW_IPV4_BLOCK_BEGIN="# ${COMMENT} IPv4 BEGIN"
  local UFW_IPV4_BLOCK_END="# ${COMMENT} IPv4 END"
  local UFW_IPV6_BLOCK_BEGIN="# ${COMMENT} IPv6 BEGIN"
  local UFW_IPV6_BLOCK_END="# ${COMMENT} IPv6 END"

  del_port_hopping_ufw_rules >/dev/null 2>&1
  add_port_hopping_ufw_block "$UFW_BEFORE_RULES" "$UFW_IPV4_BLOCK_BEGIN" "$UFW_IPV4_BLOCK_END" "$PH_START" "$PH_END" "$TARGET_PORT" "$COMMENT" || return 1
  add_port_hopping_ufw_block "$UFW_BEFORE6_RULES" "$UFW_IPV6_BLOCK_BEGIN" "$UFW_IPV6_BLOCK_END" "$PH_START" "$PH_END" "$TARGET_PORT" "$COMMENT" || return 1
  ufw delete allow ${PH_START}:${PH_END}/udp >/dev/null 2>&1 || true
  ufw allow ${PH_START}:${PH_END}/udp comment "$COMMENT" >/dev/null 2>&1 || return 1
  ufw reload >/dev/null 2>&1 || return 1
  [ "$(ufw status 2>/dev/null | awk '/^Status/{print $NF; exit}')" != 'active' ] && warning "\n $(text 116) \n"
  return 0
}

# 删除 UFW PortHopping NAT 规则
# 同时清理 allow 与 numbered 规则，避免重复残留
del_port_hopping_ufw_rules() {
  local UFW_BEFORE_RULES='/etc/ufw/before.rules'
  local UFW_BEFORE6_RULES='/etc/ufw/before6.rules'
  local COMMENT_PREFIX='ArgoX UFW NAT'
  local RULE_NUM OLD_START OLD_END
  check_port_hopping_ufw_rules
  OLD_START="$PORT_HOPPING_START"
  OLD_END="$PORT_HOPPING_END"
  del_port_hopping_ufw_block "$UFW_BEFORE_RULES" "IPv4" >/dev/null 2>&1
  del_port_hopping_ufw_block "$UFW_BEFORE6_RULES" "IPv6" >/dev/null 2>&1
  if [ -n "$OLD_START" ] && [ -n "$OLD_END" ]; then
    ufw delete allow ${OLD_START}:${OLD_END}/udp >/dev/null 2>&1 || true
  fi
  while read -r RULE_NUM; do
    [ -n "$RULE_NUM" ] && ufw --force delete "$RULE_NUM" >/dev/null 2>&1 || true
  done < <(ufw status numbered 2>/dev/null | grep "$COMMENT_PREFIX" | awk -F'[][]' '{print $2}' | sort -rn)
  ufw reload >/dev/null 2>&1 || return 1
  unset PORT_HOPPING_START PORT_HOPPING_END PORT_HOPPING_RANGE
  return 0
}

# 检查 UFW PortHopping NAT 规则
check_port_hopping_ufw_rules() {
  unset PORT_HOPPING_START PORT_HOPPING_END PORT_HOPPING_RANGE
  local DETECTED_TARGET
  local UFW_BEFORE_RULES='/etc/ufw/before.rules'
  local UFW_BEFORE6_RULES='/etc/ufw/before6.rules'
  local UFW_RULE=''

  [ -s $WORK_DIR/inbound.json ] && DETECTED_TARGET=$($WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "hysteria2") | .port] | .[0] // empty' $WORK_DIR/inbound.json 2>/dev/null)

  if [ -s "$UFW_BEFORE_RULES" ]; then
    UFW_RULE=$(awk '/ArgoX UFW NAT .* IPv4 BEGIN/ { in_block=1; next } /ArgoX UFW NAT .* IPv4 END/ { in_block=0 } in_block && /-A PREROUTING -p udp/ { print; exit }' "$UFW_BEFORE_RULES")
  fi
  if [ -z "$UFW_RULE" ] && [ -s "$UFW_BEFORE6_RULES" ]; then
    UFW_RULE=$(awk '/ArgoX UFW NAT .* IPv6 BEGIN/ { in_block=1; next } /ArgoX UFW NAT .* IPv6 END/ { in_block=0 } in_block && /-A PREROUTING -p udp/ { print; exit }' "$UFW_BEFORE6_RULES")
  fi

  [ -z "$UFW_RULE" ] && {
    PORT_HOPPING_TARGET="$DETECTED_TARGET"
    return 0
  }

  if [[ "$UFW_RULE" =~ --dport[[:space:]]+([0-9]+):([0-9]+) ]]; then
    PORT_HOPPING_START="${BASH_REMATCH[1]}"
    PORT_HOPPING_END="${BASH_REMATCH[2]}"
    PORT_HOPPING_RANGE="${PORT_HOPPING_START}:${PORT_HOPPING_END}"
  fi
  if [[ "$UFW_RULE" =~ --to-destination[[:space:]]+:([0-9]+) ]]; then
    PORT_HOPPING_TARGET="${BASH_REMATCH[1]}"
  else
    PORT_HOPPING_TARGET="$DETECTED_TARGET"
  fi
}

# 检测防火墙后端
check_firewall_backend() {
  local UFW_STATUS
  if command -v ufw >/dev/null 2>&1; then
    UFW_STATUS=$(ufw status 2>/dev/null | awk '/^Status/{print $NF; exit}')
    [ "$UFW_STATUS" = 'active' ] && { echo 'ufw'; return; }
  fi
  if [ "$SYSTEM" = 'Alpine' ]; then
    echo 'alpine-iptables'
  elif command -v firewall-cmd >/dev/null 2>&1 || [ "$SYSTEM" = 'CentOS' ]; then
    echo 'firewalld'
  else
    echo 'iptables'
  fi
}

# 初始化防火墙状态目录
init_firewall_state_dir() {
  [ ! -d "$FIREWALL_STATE_DIR" ] && mkdir -p "$FIREWALL_STATE_DIR"
}

# 读取上一次由脚本管理的普通端口规则
# 写入本次由脚本管理的普通端口规则
# 端口数组去重追加
append_unique_port() {
  local ARRAY_NAME=$1 PORT=$2
  local -n ARRAY_REF="$ARRAY_NAME"
  [ -z "$PORT" ] && return 0
  [[ ! "$PORT" =~ ^[0-9]+$ ]] && return 0
  local ITEM
  for ITEM in "${ARRAY_REF[@]}"; do [ "$ITEM" = "$PORT" ] && return 0; done
  ARRAY_REF+=("$PORT")
}

# 收集当前应该对外开放的普通端口
add_service_port_rule_ufw() { local COMMENT="ArgoX UFW PORT $1 $2"; [ -z "$1" ] || [ -z "$2" ] && return 1; ufw allow $2/$1 comment "$COMMENT" >/dev/null 2>&1; }
del_service_port_rule_ufw() {
  local RULE_NUM COMMENT_PREFIX='ArgoX UFW PORT'
  [ -z "$1" ] || [ -z "$2" ] && return 0
  ufw --force delete allow $2/$1 >/dev/null 2>&1 || true
  while read -r RULE_NUM; do [ -n "$RULE_NUM" ] && ufw --force delete "$RULE_NUM" >/dev/null 2>&1 || true; done < <(ufw status numbered 2>/dev/null | grep "$COMMENT_PREFIX $1 $2" | awk -F'[][]' '{print $2}' | sort -rn)
}
add_service_port_rule_firewalld() { [ -z "$1" ] || [ -z "$2" ] && return 1; firewall-cmd --zone=public --add-port=$2/$1 --permanent >/dev/null 2>&1; }
del_service_port_rule_firewalld() { [ -z "$1" ] || [ -z "$2" ] && return 0; firewall-cmd --zone=public --remove-port=$2/$1 --permanent >/dev/null 2>&1; }
service_port_iptables_comment() { echo "ArgoX PORT $1 $2"; }
add_service_port_rule_iptables() {
  local COMMENT; COMMENT=$(service_port_iptables_comment "$1" "$2")
  [ -z "$1" ] || [ -z "$2" ] && return 1
  iptables -C INPUT -p $1 --dport $2 -m comment --comment "$COMMENT" -j ACCEPT >/dev/null 2>&1 || iptables -A INPUT -p $1 --dport $2 -m comment --comment "$COMMENT" -j ACCEPT >/dev/null 2>&1
  ip6tables -C INPUT -p $1 --dport $2 -m comment --comment "$COMMENT" -j ACCEPT >/dev/null 2>&1 || ip6tables -A INPUT -p $1 --dport $2 -m comment --comment "$COMMENT" -j ACCEPT >/dev/null 2>&1
}
del_service_port_rule_iptables() {
  local COMMENT; COMMENT=$(service_port_iptables_comment "$1" "$2")
  [ -z "$1" ] || [ -z "$2" ] && return 0
  iptables -D INPUT -p $1 --dport $2 -m comment --comment "$COMMENT" -j ACCEPT >/dev/null 2>&1 || true
  ip6tables -D INPUT -p $1 --dport $2 -m comment --comment "$COMMENT" -j ACCEPT >/dev/null 2>&1 || true
}

# 将 iptables/ip6tables 规则持久化到文件，并创建多路径恢复钩子（兼容 OpenVZ）
# 调用顺序：1) 直接 iptables-save 写文件（最可靠）2) netfilter-persistent save（如果有）
save_iptables_rules() {
  # 确保目录存在
  mkdir -p /etc/iptables 2>/dev/null || true
  # 直接写文件——这是最可靠的持久化方式，不依赖 netfilter-persistent 是否正常工作
  iptables-save  > /etc/iptables/rules.v4  2>/dev/null || true
  ip6tables-save > /etc/iptables/rules.v6  2>/dev/null || true
  # 额外调用 netfilter-persistent save（如果可用）
  command -v netfilter-persistent >/dev/null 2>&1 && netfilter-persistent save >/dev/null 2>&1 || true
  # 安装 if-pre-up.d 钩子（OpenVZ / 无 systemd-networkd 场景的 fallback）
  install_iptables_restore_hooks
}

# 安装 iptables 规则恢复钩子，兼容 OpenVZ / 普通 Debian-Ubuntu 环境
# 路径优先级：/etc/network/if-pre-up.d > /etc/rc.local > systemd oneshot service
install_iptables_restore_hooks() {
  local HOOK_DIR='/etc/network/if-pre-up.d'
  local HOOK_FILE="${HOOK_DIR}/argox-iptables-restore"
  local RC_LOCAL='/etc/rc.local'

  # 1) if-pre-up.d 钩子（网络接口 UP 之前执行，OpenVZ 下最可靠）
  if [ -d "$HOOK_DIR" ]; then
    cat > "$HOOK_FILE" << 'EOF'
#!/bin/sh
# ArgoX iptables 规则恢复钩子（由 argox 脚本自动写入，勿手动删除）
[ -f /etc/iptables/rules.v4 ] && iptables-restore  < /etc/iptables/rules.v4  2>/dev/null || true
[ -f /etc/iptables/rules.v6 ] && ip6tables-restore < /etc/iptables/rules.v6  2>/dev/null || true
exit 0
EOF
    chmod +x "$HOOK_FILE" 2>/dev/null || true
  fi

  # 2) /etc/rc.local fallback（OpenVZ 常见引导方式）
  if [ -f "$RC_LOCAL" ]; then
    # 如果 rc.local 里已有 argox restore 行，不重复写
    if ! grep -q 'argox-iptables-restore\|argox iptables restore' "$RC_LOCAL" 2>/dev/null; then
      # 在 exit 0 之前插入恢复命令
      sed -i '/^exit 0/i # ArgoX iptables restore\n[ -f /etc/iptables/rules.v4 ] \&\& iptables-restore  < /etc/iptables/rules.v4  2>\/dev\/null || true\n[ -f /etc/iptables/rules.v6 ] \&\& ip6tables-restore < /etc/iptables/rules.v6  2>\/dev\/null || true' "$RC_LOCAL" 2>/dev/null || true
    fi
  else
    # rc.local 不存在时创建
    cat > "$RC_LOCAL" << 'EOF'
#!/bin/sh -e
# ArgoX iptables restore (auto-generated, do not remove)
[ -f /etc/iptables/rules.v4 ] && iptables-restore  < /etc/iptables/rules.v4  2>/dev/null || true
[ -f /etc/iptables/rules.v6 ] && ip6tables-restore < /etc/iptables/rules.v6  2>/dev/null || true
exit 0
EOF
    chmod +x "$RC_LOCAL" 2>/dev/null || true
    # 让 systemd 知道 rc.local 可执行
    systemctl enable rc-local >/dev/null 2>&1 || true
  fi
}

# 按后端保存 / 重载防火墙规则
reload_or_save_firewall_rules() {
  local FW_BACKEND
  FW_BACKEND=$(check_firewall_backend)
  case "$FW_BACKEND" in
    ufw ) ufw reload >/dev/null 2>&1 || true ;;
    firewalld ) firewall-cmd --reload >/dev/null 2>&1 || true ;;
    alpine-iptables ) rc-service iptables save >/dev/null 2>&1 || true; rc-service ip6tables save >/dev/null 2>&1 || true ;;
    * ) save_iptables_rules ;;
  esac
}

# 清理上一次由脚本管理的普通端口规则
purge_service_firewall_rules() {
  local FW_BACKEND PORT
  FW_BACKEND=$(check_firewall_backend)
  init_firewall_state_dir
  MANAGED_TCP_PORTS=()
  MANAGED_UDP_PORTS=()
  if [ -s "$SERVICE_FIREWALL_STATE_FILE" ]; then
    while read -r PROTO PORT; do
      case "$PROTO" in
        tcp ) MANAGED_TCP_PORTS+=("$PORT") ;;
        udp ) MANAGED_UDP_PORTS+=("$PORT") ;;
      esac
    done < "$SERVICE_FIREWALL_STATE_FILE"
  fi
  case "$FW_BACKEND" in
    ufw )
      while read -r RULE_NUM; do [ -n "$RULE_NUM" ] && ufw --force delete "$RULE_NUM" >/dev/null 2>&1 || true; done < <(ufw status numbered 2>/dev/null | grep 'ArgoX UFW PORT' | awk -F'[][]' '{print $2}' | sort -rn)
      ufw reload >/dev/null 2>&1 || true
      ;;
    firewalld )
      for PORT in "${MANAGED_TCP_PORTS[@]}"; do del_service_port_rule_firewalld tcp "$PORT"; done
      for PORT in "${MANAGED_UDP_PORTS[@]}"; do del_service_port_rule_firewalld udp "$PORT"; done
      ;;
    alpine-iptables|iptables )
      for PORT in "${MANAGED_TCP_PORTS[@]}"; do del_service_port_rule_iptables tcp "$PORT"; done
      for PORT in "${MANAGED_UDP_PORTS[@]}"; do del_service_port_rule_iptables udp "$PORT"; done
      ;;
  esac
  : > "$SERVICE_FIREWALL_STATE_FILE"
  reload_or_save_firewall_rules
}

# 同步普通服务端口规则
sync_service_firewall_rules() {
  local FW_BACKEND PORT TAG NGINX_PORT_NOW HAS_NGINX=false
  EXPOSED_TCP_PORTS=()
  EXPOSED_UDP_PORTS=()
  if [ -s "$WORK_DIR/inbound.json" ]; then
    [ -s "$WORK_DIR/nginx.conf" ] && HAS_NGINX=true
    while IFS=$'	' read -r TAG PORT; do
      [ -z "$TAG" ] || [ -z "$PORT" ] && continue
      TAG=${TAG##* }
      TAG=${TAG%-warp}
      case "$TAG" in
        hysteria2) append_unique_port EXPOSED_UDP_PORTS "$PORT" ;;
        vless-ws|vmess-ws|trojan-ws|ss-ws|xhttp-h1.1-cdn) ;;  # 仅监听 127.0.0.1，由 Nginx 反代，不对外放行
        xhttp-h3-direct) append_unique_port EXPOSED_UDP_PORTS "$PORT" ;;
        ss2022-direct) append_unique_port EXPOSED_TCP_PORTS "$PORT"; append_unique_port EXPOSED_UDP_PORTS "$PORT" ;;
        socks5-direct) append_unique_port EXPOSED_TCP_PORTS "$PORT"; append_unique_port EXPOSED_UDP_PORTS "$PORT" ;;
        *) append_unique_port EXPOSED_TCP_PORTS "$PORT" ;;
      esac
    done < <($WORK_DIR/jq -r '.inbounds[] | [.tag, .port] | @tsv' "$WORK_DIR/inbound.json" 2>/dev/null)
    if [ "$HAS_NGINX" = true ]; then
      NGINX_PORT_NOW=$(awk '/listen[[:space:]]+[0-9]+[[:space:]]*;/{gsub(/;/, "", $2); print $2; exit}' "$WORK_DIR/nginx.conf")
      append_unique_port EXPOSED_TCP_PORTS "$NGINX_PORT_NOW"
    fi
  fi
  FW_BACKEND=$(check_firewall_backend)
  purge_service_firewall_rules
  case "$FW_BACKEND" in
    ufw )
      for PORT in "${EXPOSED_TCP_PORTS[@]}"; do add_service_port_rule_ufw tcp "$PORT"; done
      for PORT in "${EXPOSED_UDP_PORTS[@]}"; do add_service_port_rule_ufw udp "$PORT"; done
      ;;
    firewalld )
      for PORT in "${EXPOSED_TCP_PORTS[@]}"; do add_service_port_rule_firewalld tcp "$PORT"; done
      for PORT in "${EXPOSED_UDP_PORTS[@]}"; do add_service_port_rule_firewalld udp "$PORT"; done
      ;;
    alpine-iptables|iptables )
      for PORT in "${EXPOSED_TCP_PORTS[@]}"; do add_service_port_rule_iptables tcp "$PORT"; done
      for PORT in "${EXPOSED_UDP_PORTS[@]}"; do add_service_port_rule_iptables udp "$PORT"; done
      ;;
  esac
  init_firewall_state_dir
  : > "$SERVICE_FIREWALL_STATE_FILE"
  for PORT in "${EXPOSED_TCP_PORTS[@]}"; do [ -n "$PORT" ] && echo "tcp $PORT" >> "$SERVICE_FIREWALL_STATE_FILE"; done
  for PORT in "${EXPOSED_UDP_PORTS[@]}"; do [ -n "$PORT" ] && echo "udp $PORT" >> "$SERVICE_FIREWALL_STATE_FILE"; done
  reload_or_save_firewall_rules
}

# 同步 Hysteria2 端口跳跃规则
sync_port_hopping_firewall_rules() {
  local HY2_TARGET DESIRED_START DESIRED_END EXISTING_START EXISTING_END EXISTING_TARGET
  HY2_TARGET=$($WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "hysteria2") | .port] | .[0] // empty' "$WORK_DIR/inbound.json" 2>/dev/null)
  check_port_hopping_nat
  EXISTING_START="$PORT_HOPPING_START"
  EXISTING_END="$PORT_HOPPING_END"
  EXISTING_TARGET="$PORT_HOPPING_TARGET"
  DESIRED_START="${PORT_HOPPING_START:-$EXISTING_START}"
  DESIRED_END="${PORT_HOPPING_END:-$EXISTING_END}"
  if [ -z "$HY2_TARGET" ]; then
    [ -n "$EXISTING_START" ] && [ -n "$EXISTING_END" ] && del_port_hopping_nat
    unset PORT_HOPPING_START PORT_HOPPING_END PORT_HOPPING_RANGE PORT_HOPPING_TARGET
    return 0
  fi
  if [ -z "$DESIRED_START" ] || [ -z "$DESIRED_END" ]; then
    [ -n "$EXISTING_START" ] && [ -n "$EXISTING_END" ] && del_port_hopping_nat
    unset PORT_HOPPING_START PORT_HOPPING_END PORT_HOPPING_RANGE
    PORT_HOPPING_TARGET="$HY2_TARGET"
    return 0
  fi
  if [ "$EXISTING_START" != "$DESIRED_START" ] || [ "$EXISTING_END" != "$DESIRED_END" ] || [ "$EXISTING_TARGET" != "$HY2_TARGET" ]; then
    [ -n "$EXISTING_START" ] && [ -n "$EXISTING_END" ] && del_port_hopping_nat
    PORT_HOPPING_START="$DESIRED_START"
    PORT_HOPPING_END="$DESIRED_END"
    PORT_HOPPING_RANGE="${DESIRED_START}:${DESIRED_END}"
    PORT_HOPPING_TARGET="$HY2_TARGET"
    add_port_hopping_nat "$PORT_HOPPING_START" "$PORT_HOPPING_END" "$PORT_HOPPING_TARGET"
  fi
}

# 同步所有防火墙规则
sync_firewall_rules() {
  sync_service_firewall_rules
  sync_port_hopping_firewall_rules
}

# 清理所有由脚本管理的防火墙规则
purge_managed_firewall_rules() {
  local FW_BACKEND
  FW_BACKEND=$(check_firewall_backend)
  purge_service_firewall_rules
  case "$FW_BACKEND" in
    ufw )
      del_port_hopping_ufw_rules >/dev/null 2>&1 || true
      ;;
    * )
      del_port_hopping_nat >/dev/null 2>&1 || true
      ;;
  esac
}

# 按需安装端口跳跃所需的防火墙依赖
# 策略：UFW → 不安装 iptables / netfilter-persistent；Alpine → iptables；CentOS 或已装 firewalld → firewalld；其他 → iptables + netfilter-persistent
install_firewall_deps() {
  local FW_BACKEND FW_CHECK=() FW_INSTALL=() FW_TO_INSTALL=()
  FW_BACKEND=$(check_firewall_backend)
  case "$FW_BACKEND" in
    ufw )
      [ "$FIREWALL_SILENT" = '1' ] || info "\n $(text 115) \n"
      return 0
      ;;
    alpine-iptables )
      command -v iptables >/dev/null 2>&1 || FW_TO_INSTALL+=("iptables")
      ;;
    firewalld )
      command -v firewall-cmd >/dev/null 2>&1 || FW_TO_INSTALL+=("firewalld")
      ;;
    * )
      command -v iptables >/dev/null 2>&1 || FW_TO_INSTALL+=("iptables")
      if ! command -v netfilter-persistent >/dev/null 2>&1 ||
         ! dpkg -s iptables-persistent >/dev/null 2>&1; then
        FW_TO_INSTALL+=("iptables-persistent")
      fi
      ;;
  esac

  if [ "${#FW_TO_INSTALL[@]}" -gt 0 ]; then
    FW_TO_INSTALL=($(printf "%s\n" "${FW_TO_INSTALL[@]}" | sort -u))
    info "\n $(text 7) $(sed "s/ /,&/g" <<< "${FW_TO_INSTALL[*]}") \n"
    [ "$SYSTEM" != 'CentOS' ] && ${PACKAGE_UPDATE[int]} >/dev/null 2>&1
    ${PACKAGE_INSTALL[int]} "${FW_TO_INSTALL[@]}" >/dev/null 2>&1
  fi
  if [ "$FW_BACKEND" = 'firewalld' ]; then
    [ "$(systemctl is-active firewalld 2>/dev/null)" != 'active' ] && cmd_systemctl enable firewalld >/dev/null 2>&1
    [ "$(firewall-cmd --zone=public --get-target 2>/dev/null)" != 'ACCEPT' ] && firewall-cmd --zone=public --set-target=ACCEPT --permanent >/dev/null 2>&1
    firewall-cmd --reload >/dev/null 2>&1
  elif [ "$FW_BACKEND" != 'ufw' ] && [ "$FW_BACKEND" != 'alpine-iptables' ]; then
    # 普通 iptables 后端：
    # 1) 确保 netfilter-persistent 开机自启（主路径）
    # 2) 安装 if-pre-up.d / rc.local 恢复钩子（OpenVZ fallback）
    if command -v netfilter-persistent >/dev/null 2>&1; then
      systemctl enable netfilter-persistent >/dev/null 2>&1 || true
    fi
    install_iptables_restore_hooks
  fi
}

# 添加端口跳跃 NAT 规则
add_port_hopping_nat() {
  local HOP_START=$1 HOP_END=$2 HOP_TARGET=$3 FW_BACKEND COMMENT
  [[ -z "$HOP_START" || -z "$HOP_END" || -z "$HOP_TARGET" ]] && return 1
  install_firewall_deps
  FW_BACKEND=$(check_firewall_backend)
  COMMENT="NAT ${HOP_START}:${HOP_END} to ${HOP_TARGET} (ArgoX)"
  case "$FW_BACKEND" in
    ufw )
      add_port_hopping_ufw_rules "$HOP_START" "$HOP_END" "$HOP_TARGET" || warning "\n $(text 117) \n"
      ;;
    alpine-iptables )
      iptables --table nat -A PREROUTING -p udp --dport ${HOP_START}:${HOP_END} -m comment --comment "$COMMENT" -j DNAT --to-destination :${HOP_TARGET} 2>/dev/null
      ip6tables --table nat -A PREROUTING -p udp --dport ${HOP_START}:${HOP_END} -m comment --comment "$COMMENT" -j DNAT --to-destination :${HOP_TARGET} 2>/dev/null
      rc-update show default | grep -q 'iptables' || rc-update add iptables >/dev/null 2>&1
      rc-update show default | grep -q 'ip6tables' || rc-update add ip6tables >/dev/null 2>&1
      rc-service iptables save >/dev/null 2>&1
      rc-service ip6tables save >/dev/null 2>&1
      ;;
    firewalld )
      [ "$(firewall-cmd --zone=public --query-masquerade --permanent 2>/dev/null)" != 'yes' ] && firewall-cmd --zone=public --add-masquerade --permanent >/dev/null 2>&1
      firewall-cmd --zone=public --add-forward-port=port=${HOP_START}-${HOP_END}:proto=udp:toport=${HOP_TARGET} --permanent >/dev/null 2>&1
      firewall-cmd --reload >/dev/null 2>&1
      ;;
    * )
      iptables --table nat -A PREROUTING -p udp --dport ${HOP_START}:${HOP_END} -m comment --comment "$COMMENT" -j DNAT --to-destination :${HOP_TARGET} 2>/dev/null
      ip6tables --table nat -A PREROUTING -p udp --dport ${HOP_START}:${HOP_END} -m comment --comment "$COMMENT" -j DNAT --to-destination :${HOP_TARGET} 2>/dev/null
      save_iptables_rules
      ;;
  esac
}

# 删除端口跳跃 NAT 规则
del_port_hopping_nat() {
  check_port_hopping_nat
  [ -z "$PORT_HOPPING_START" ] && return
  local FW_BACKEND COMMENT
  FW_BACKEND=$(check_firewall_backend)
  COMMENT="NAT ${PORT_HOPPING_START}:${PORT_HOPPING_END} to ${PORT_HOPPING_TARGET} (ArgoX)"
  case "$FW_BACKEND" in
    ufw )
      del_port_hopping_ufw_rules || warning "\n $(text 117) \n"
      ;;
    alpine-iptables )
      iptables --table nat -D PREROUTING -p udp --dport ${PORT_HOPPING_START}:${PORT_HOPPING_END} -m comment --comment "$COMMENT" -j DNAT --to-destination :${PORT_HOPPING_TARGET} 2>/dev/null
      ip6tables --table nat -D PREROUTING -p udp --dport ${PORT_HOPPING_START}:${PORT_HOPPING_END} -m comment --comment "$COMMENT" -j DNAT --to-destination :${PORT_HOPPING_TARGET} 2>/dev/null
      ;;
    firewalld )
      firewall-cmd --zone=public --permanent --remove-forward-port=port=${PORT_HOPPING_START}-${PORT_HOPPING_END}:proto=udp:toport=${PORT_HOPPING_TARGET} >/dev/null 2>&1
      firewall-cmd --reload >/dev/null 2>&1
      ;;
    * )
      iptables --table nat -D PREROUTING -p udp --dport ${PORT_HOPPING_START}:${PORT_HOPPING_END} -m comment --comment "$COMMENT" -j DNAT --to-destination :${PORT_HOPPING_TARGET} 2>/dev/null
      ip6tables --table nat -D PREROUTING -p udp --dport ${PORT_HOPPING_START}:${PORT_HOPPING_END} -m comment --comment "$COMMENT" -j DNAT --to-destination :${PORT_HOPPING_TARGET} 2>/dev/null
      save_iptables_rules
      ;;
  esac
}

# 检查端口跳跃 NAT 规则（读取当前 UFW / iptables / firewalld）
check_port_hopping_nat() {
  local FW_BACKEND LIST
  FW_BACKEND=$(check_firewall_backend)
  unset PORT_HOPPING_START PORT_HOPPING_END PORT_HOPPING_RANGE PORT_HOPPING_TARGET
  [ -s $WORK_DIR/inbound.json ] && PORT_HOPPING_TARGET=$($WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "hysteria2") | .port] | .[0] // empty' $WORK_DIR/inbound.json 2>/dev/null)
  [ -z "$PORT_HOPPING_TARGET" ] && return
  case "$FW_BACKEND" in
    ufw )
      check_port_hopping_ufw_rules
      # 若 UFW 规则已被清空，仍保留当前 Hysteria2 监听端口，方便后续重新启用端口跳跃
      [ -z "$PORT_HOPPING_TARGET" ] && PORT_HOPPING_TARGET=$($WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "hysteria2") | .port] | .[0] // empty' $WORK_DIR/inbound.json 2>/dev/null)
      ;;
    alpine-iptables|iptables )
      LIST=$(iptables --table nat --list-rules PREROUTING 2>/dev/null | grep 'ArgoX')
      [ -n "$LIST" ] && PORT_HOPPING_RANGE=$(awk '{for(i=0;i<NF;i++) if($i=="--dport"){print $(i+1);exit}}' <<< "$LIST") && PORT_HOPPING_TARGET=$(awk '{for(i=0;i<NF;i++) if($i=="to"){print $(i+1);exit}}' <<< "$LIST")
      ;;
    firewalld )
      LIST=$(firewall-cmd --zone=public --list-all --permanent 2>/dev/null | grep "toport=${PORT_HOPPING_TARGET}")
      [ -n "$LIST" ] && PORT_HOPPING_START=$(sed "s/.*port=\([^-]\+\)-.*toport.*/\1/" <<< "$LIST") && PORT_HOPPING_END=$(sed "s/.*port=${PORT_HOPPING_START}-\([^:]\+\):.*/\1/" <<< "$LIST")
      ;;
  esac
  [ -n "$PORT_HOPPING_RANGE" ] && PORT_HOPPING_START=${PORT_HOPPING_RANGE%:*} && PORT_HOPPING_END=${PORT_HOPPING_RANGE#*:}
}

# 输入 Hysteria2 端口跳跃范围
input_hopping_port() {
  local HOPPING_ERROR_TIME=6
  until [ -n "$IS_HOPPING" ]; do
    if [ -z "$PORT_HOPPING_RANGE" ]; then
      (( HOPPING_ERROR_TIME-- )) || true
      case "$HOPPING_ERROR_TIME" in
        0 ) error "\n $(text 3) \n" ;;
        5 ) hint "\n $(text 104) \n" && reading " $(text 105) " PORT_HOPPING_RANGE ;;
        * ) reading " $(text 105) " PORT_HOPPING_RANGE ;;
      esac
    fi
    # 预处理：全角冒号/破折号统一换半角，再过滤非法字符
    PORT_HOPPING_RANGE=$(echo "$PORT_HOPPING_RANGE" | sed 's/：/:/g; s/[－—]/-/g' | tr -cd '0-9:-')
    local _R=${PORT_HOPPING_RANGE//-/:}
    if [[ "$_R" =~ ^[0-9]{4,5}:[0-9]{4,5}$ ]]; then
      PORT_HOPPING_RANGE=$_R
      PORT_HOPPING_START=${_R%:*}
      PORT_HOPPING_END=${_R#*:}
      if [[ "$PORT_HOPPING_START" -lt "$PORT_HOPPING_END" && \
            "$PORT_HOPPING_START" -ge "$MIN_HOPPING_PORT" && \
            "$PORT_HOPPING_END" -le "$MAX_HOPPING_PORT" ]]; then
        IS_HOPPING=is_hopping
      else
        warning "\n $(text 114) " && unset PORT_HOPPING_RANGE
      fi
    elif [[ -z "$PORT_HOPPING_RANGE" || "${PORT_HOPPING_RANGE,,}" =~ ^(n|no)$ ]]; then
      IS_HOPPING=no_hopping
    else
      warning "\n $(text 36) " && unset PORT_HOPPING_RANGE
    fi
  done
}

# 处理防火墙规则

# Nginx 配置文件（新架构：Nginx 作为唯一对外分流入口，按已安装协议动态生成 location）
json_nginx() {
  local PROTOCOLS_NOW
  PROTOCOLS_NOW=$(get_installed_protocols | tr '\n' ' ')
  if [ -z "$WS_PATH" ] && [ -s $WORK_DIR/inbound.json ]; then
    WS_PATH=$(grep -v '^//' $WORK_DIR/inbound.json | $WORK_DIR/jq -r '.inbounds[] | select(.streamSettings.network=="ws") | .streamSettings.wsSettings.path' | head -1 | sed 's|/||; s|-vl$||; s|-vm$||; s|-tr$||; s|-sh$||; s|-xh$||')
  fi
  [ -z "$WS_PATH" ] && WS_PATH="$WS_PATH_DEFAULT"
  if [ -z "$UUID" ] && [ -s $WORK_DIR/inbound.json ]; then
    UUID=$(grep -v '^//' $WORK_DIR/inbound.json | $WORK_DIR/jq -r '.inbounds[0].settings.clients[0].id // .inbounds[0].settings.clients[0].password // .inbounds[0].settings.accounts[0].pass // empty')
  fi
  if [ -z "$NGINX_PORT" ]; then
    if [ -s $WORK_DIR/nginx.conf ]; then
      NGINX_PORT=$(awk '/listen/{print $2; exit}' $WORK_DIR/nginx.conf | tr -d ';')
    fi
    NGINX_PORT=${NGINX_PORT:-"$NGINX_PORT_DEFAULT"}
  fi

  # 必须用 $ 锚定：否则 ^/argox-vl 会抢先匹配 /argox-vl-warp，导致 WARP 节点走普通入站
  _ws_location() {
    local path=$1 port=$2
    printf '    location ~ ^%s$ {\n' "$path"
    printf '      proxy_pass          http://127.0.0.1:%s;\n' "$port"
    printf '      proxy_http_version  1.1;\n'
    printf '      proxy_set_header    Upgrade $http_upgrade;\n'
    printf '      proxy_set_header    Connection "upgrade";\n'
    printf '      proxy_set_header    X-Real-IP $remote_addr;\n'
    printf '      proxy_set_header    X-Forwarded-For $proxy_add_x_forwarded_for;\n'
    printf '      proxy_set_header    Host $host;\n'
    printf '      proxy_redirect      off;\n'
    printf '      proxy_buffering     off;\n'
    printf '      proxy_read_timeout  1h;\n'
    printf '      proxy_send_timeout  1h;\n'
    printf '    }\n'
  }

  _xhttp_location() {
    local path=$1 port=$2
    printf '    location ~ ^%s$ {\n' "$path"
    printf '      proxy_pass                  http://127.0.0.1:%s;\n' "$port"
    printf '      proxy_http_version          1.1;\n'
    printf '      proxy_set_header            Host $host;\n'
    printf '      proxy_set_header            X-Real-IP $remote_addr;\n'
    printf '      proxy_set_header            X-Forwarded-For $proxy_add_x_forwarded_for;\n'
    printf '      proxy_set_header            X-Forwarded-Proto $scheme;\n'
    printf '      proxy_redirect              off;\n'
    printf '      proxy_buffering             off;\n'
    printf '      proxy_request_buffering     off;\n'
    printf '      proxy_max_temp_file_size    0;\n'
    printf '      chunked_transfer_encoding   on;\n'
    printf '      tcp_nodelay                 on;\n'
    printf '      proxy_read_timeout          1h;\n'
    printf '      proxy_send_timeout          1h;\n'
    printf '      client_max_body_size        0;\n'
    printf '      client_body_timeout         1h;\n'
    printf '    }\n'
  }

  local SERVER_BLOCK=''

  local _PORT_VL _PORT_VM _PORT_TR _PORT_SH _PORT_XH
  local _PORT_VL_W _PORT_VM_W _PORT_TR_W _PORT_SH_W _PORT_XH_W
  if [ -s $WORK_DIR/inbound.json ] && [ -x $WORK_DIR/jq ]; then
    local JSON_CLEAN=$(grep -v '^//' $WORK_DIR/inbound.json)
    _PORT_VL=$(echo "$JSON_CLEAN" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "vless-ws") | .port] | .[0] // empty' 2>/dev/null)
    _PORT_VL_W=$(echo "$JSON_CLEAN" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "vless-ws-warp") | .port] | .[0] // empty' 2>/dev/null)
    _PORT_VM=$(echo "$JSON_CLEAN" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "vmess-ws") | .port] | .[0] // empty' 2>/dev/null)
    _PORT_VM_W=$(echo "$JSON_CLEAN" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "vmess-ws-warp") | .port] | .[0] // empty' 2>/dev/null)
    _PORT_TR=$(echo "$JSON_CLEAN" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "trojan-ws") | .port] | .[0] // empty' 2>/dev/null)
    _PORT_TR_W=$(echo "$JSON_CLEAN" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "trojan-ws-warp") | .port] | .[0] // empty' 2>/dev/null)
    _PORT_SH=$(echo "$JSON_CLEAN" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "ss-ws") | .port] | .[0] // empty' 2>/dev/null)
    _PORT_SH_W=$(echo "$JSON_CLEAN" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "ss-ws-warp") | .port] | .[0] // empty' 2>/dev/null)
    _PORT_XH=$(echo "$JSON_CLEAN" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "xhttp-h1.1-cdn") | .port] | .[0] // empty' 2>/dev/null)
    _PORT_XH_W=$(echo "$JSON_CLEAN" | $WORK_DIR/jq -r '[.inbounds[] | select(.tag | split(" ")[-1] == "xhttp-h1.1-cdn-warp") | .port] | .[0] // empty' 2>/dev/null)
  fi
  _PORT_VL=${_PORT_VL:-${VLESS_WS_PORT}}
  _PORT_VL_W=${_PORT_VL_W:-${VLESS_WS_WARP_PORT}}
  _PORT_VM=${_PORT_VM:-${VMESS_WS_PORT}}
  _PORT_VM_W=${_PORT_VM_W:-${VMESS_WS_WARP_PORT}}
  _PORT_TR=${_PORT_TR:-${TROJAN_WS_PORT}}
  _PORT_TR_W=${_PORT_TR_W:-${TROJAN_WS_WARP_PORT}}
  _PORT_SH=${_PORT_SH:-${SS_WS_PORT}}
  _PORT_SH_W=${_PORT_SH_W:-${SS_WS_WARP_PORT}}
  _PORT_XH=${_PORT_XH:-${VLESS_XHTTP_PORT}}
  _PORT_XH_W=${_PORT_XH_W:-${VLESS_XHTTP_WARP_PORT}}

  _add_location() { SERVER_BLOCK+="$1"; SERVER_BLOCK+=$'\n\n'; }
  # 先写 -warp 再写普通路径，避免历史配置/误改正则时被前缀抢匹配
  grep -q 'vless-ws' <<< "$PROTOCOLS_NOW" && {
    [ -n "$_PORT_VL_W" ] && _add_location "$(_ws_location "/${WS_PATH}-vl-warp" "$_PORT_VL_W")"
    _add_location "$(_ws_location "/${WS_PATH}-vl" "$_PORT_VL")"
  }
  grep -q 'vmess-ws' <<< "$PROTOCOLS_NOW" && {
    [ -n "$_PORT_VM_W" ] && _add_location "$(_ws_location "/${WS_PATH}-vm-warp" "$_PORT_VM_W")"
    _add_location "$(_ws_location "/${WS_PATH}-vm" "$_PORT_VM")"
  }
  grep -q 'trojan-ws' <<< "$PROTOCOLS_NOW" && {
    [ -n "$_PORT_TR_W" ] && _add_location "$(_ws_location "/${WS_PATH}-tr-warp" "$_PORT_TR_W")"
    _add_location "$(_ws_location "/${WS_PATH}-tr" "$_PORT_TR")"
  }
  grep -qw 'ss-ws' <<< "$PROTOCOLS_NOW" && {
    [ -n "$_PORT_SH_W" ] && _add_location "$(_ws_location "/${WS_PATH}-sh-warp" "$_PORT_SH_W")"
    _add_location "$(_ws_location "/${WS_PATH}-sh" "$_PORT_SH")"
  }
  grep -q 'xhttp-h1.1-cdn' <<< "$PROTOCOLS_NOW" && {
    [ -n "$_PORT_XH_W" ] && _add_location "$(_xhttp_location "/${WS_PATH}-xh-warp" "${_PORT_XH_W}")"
    _add_location "$(_xhttp_location "/${WS_PATH}-xh" "${_PORT_XH}")"
  }
  local SUB_BLOCK
  SUB_BLOCK=$(printf '    location ~ ^/%s/auto {
      default_type  text/plain;
      alias         %s/subscribe/$path;
    }

    location ~ ^/%s/(.*) {
      autoindex     on;
      default_type  text/plain;
      alias         %s/subscribe/$1;
    }\n' "$UUID" "$WORK_DIR" "$UUID" "$WORK_DIR")
  SERVER_BLOCK+="$SUB_BLOCK"

  cat > $WORK_DIR/nginx.conf << EOF
user  root;
worker_processes  auto;

error_log  /dev/null;
pid        /var/run/nginx.pid;

events {
  worker_connections  1024;
}

http {
  map \$http_user_agent \$path {
    default               /;
    ~*v2rayN              /v2rayn;
    ~*Throne|Neko         /throne;
    ~*clash               /clash;
    ~*ShadowRocket        /shadowrocket;
    ~*SFM|SFI|SFA         /sing-box;
  }

  include           /etc/nginx/mime.types;
  default_type      application/octet-stream;
  access_log        /dev/null;
  sendfile          on;
  keepalive_timeout 65;

  server {
    listen      ${NGINX_PORT};
    server_name localhost;

${SERVER_BLOCK}
  }
}
EOF
}

# xhttp-h1.1-cdn 统一由 Nginx 分流，Tunnel 层不再直连本地 Xray inbound
use_tunnel_direct_xhttp() {
  return 1
}


# Json 生成两个配置文件
json_argo() {
  [ -z "$ARGO_JSON" ] && [ -s "$WORK_DIR/tunnel.json" ] && ARGO_JSON=$(tr -d '
' < "$WORK_DIR/tunnel.json")
  [ ! -s "$WORK_DIR/tunnel.json" ] && [ -n "$ARGO_JSON" ] && echo "$ARGO_JSON" > "$WORK_DIR/tunnel.json"

  [ -z "$ARGO_DOMAIN" ] && [ -s "$WORK_DIR/tunnel.yml" ] && ARGO_DOMAIN=$(awk '/^[[:space:]]*- hostname:/{print $3; exit}' "$WORK_DIR/tunnel.yml" 2>/dev/null)
  [ -z "$ARGO_DOMAIN" ] && fetch_tunnel_domain config >/dev/null 2>&1 || true
  [ -z "$ARGO_DOMAIN" ] && [ -s "$WORK_DIR/list" ] && ARGO_DOMAIN=$(grep -m1 '^vless.*host=.*' "$WORK_DIR/list" | sed 's@.*host=\([^&]*\).*@@')
  [ -z "$ARGO_DOMAIN" ] && return 1

  [ -z "$NGINX_PORT" ] && [ -s "$WORK_DIR/nginx.conf" ] && NGINX_PORT=$(awk '/listen[[:space:]]/{gsub(/;/, "", $2); print $2; exit}' "$WORK_DIR/nginx.conf")
  NGINX_PORT="${NGINX_PORT:-$NGINX_PORT_DEFAULT}"

  cat > $WORK_DIR/tunnel.yml << EOF
tunnel: $(cut -d\" -f12 <<< $ARGO_JSON)
credentials-file: $WORK_DIR/tunnel.json

ingress:
  - hostname: ${ARGO_DOMAIN}
    service: http://localhost:${NGINX_PORT}

  - service: http_status:404
EOF
}
# 创建 Argo Tunnel API
create_argo_tunnel() {
  [ -s "$WORK_DIR/inbound.json" ] && [ -x "$WORK_DIR/jq" ] && WS_PATH=$(grep -v '^//' "$WORK_DIR/inbound.json" | $WORK_DIR/jq -r '[.inbounds[] | select((.tag | split(" ")[-1]) == "xhttp-h1.1-cdn") | .streamSettings.xhttpSettings.path] | .[0] // empty' 2>/dev/null | sed 's|^/||; s|-xh$||')
  WS_PATH="${WS_PATH:-$WS_PATH_DEFAULT}"
  local CLOUDFLARE_API_TOKEN="$1"
  local ARGO_DOMAIN="$2"
  local SERVICE_PORT="$3"
  local TUNNEL_NAME=${ARGO_DOMAIN%%.*}
  local ROOT_DOMAIN=${ARGO_DOMAIN#*.}

  api_error() {
    local RESPONSE="$1"
    local CHECK_ZONE_ID="$2"

    if grep -q '"code":9109,' <<< "$RESPONSE"; then
      warning " $(text 81) " && sleep 2 && return 2
    elif grep -q '"code":7003,' <<< "$RESPONSE"; then
      warning " $(text 82) " && sleep 2 && return 3
    elif grep -q 'check_zone_id' <<< "$CHECK_ZONE_ID" && grep -q '"count":0,' <<< "$RESPONSE"; then
      warning " $(text 83) " && sleep 2 && return 4
    elif grep -q '"code":10000,' <<< "$RESPONSE"; then
      warning " $(text 85) " && sleep 2 && return 1
    elif grep -q '"success":true' <<< "$RESPONSE"; then
      return 0
    else
      warning " $(text 84) " && sleep 2 && return 5
    fi
  }

  local ZONE_RESPONSE=$(wget --no-check-certificate -qO- --content-on-error \
    --header="Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
    --header="Content-Type: application/json" \
    "https://api.cloudflare.com/client/v4/zones?name=${ROOT_DOMAIN}")

  api_error "$ZONE_RESPONSE" 'check_zone_id' || return $?

  [[ "$ZONE_RESPONSE" =~ \"id\":\"([^\"]+)\".*\"account\":\{\"id\":\"([^\"]+)\" ]] && local ZONE_ID="${BASH_REMATCH[1]}" ACCOUNT_ID="${BASH_REMATCH[2]}" || \
  return 5

  local TUNNEL_LIST=$(wget --no-check-certificate -qO- --content-on-error \
    --header="Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
    --header="Content-Type: application/json" \
    "https://api.cloudflare.com/client/v4/accounts/${ACCOUNT_ID}/cfd_tunnel?is_deleted=false")

  api_error "$TUNNEL_LIST" || return $?

  local TUNNEL_LIST_SPLIT=$(awk 'BEGIN{RS="";FS=""}{s=substr($0,index($0,"\"result\":[")+10);d=0;b="";for(i=1;i<=length(s);i++){c=substr(s,i,1);if(c=="{")d++;if(d>0)b=b c;if(c=="}"){d--;if(d==0){print b;b=""}}}}' <<< "$TUNNEL_LIST")

  while true; do
    unset TUNNEL_CHECK EXISTING_TUNNEL_ID EXISTING_TUNNEL_STATUS
    local TUNNEL_CHECK=$(grep '\"name\":\"'$TUNNEL_NAME'\"' <<< "$TUNNEL_LIST_SPLIT")
    if [[ "$TUNNEL_CHECK" =~ \"id\":\"([^\"]+)\".*\"status\":\"([^\"]+)\" ]]; then
      local EXISTING_TUNNEL_ID=${BASH_REMATCH[1]} EXISTING_TUNNEL_STATUS=${BASH_REMATCH[2]}
      grep -qw 'C' <<< "$L" && EXISTING_TUNNEL_STATUS=$(sed 's/inactive/停用（未激活）/; s/down/离线/; s/healthy/连接中/; s/degraded/降级/ ' <<< "$EXISTING_TUNNEL_STATUS")
      reading "\n $(text 79) " OVERWRITE
      if grep -qw 'n' <<< "${OVERWRITE,,}"; then
        unset ARGO_DOMAIN
        reading "\n $(text 10) " ARGO_DOMAIN
        ! grep -q '\.' <<< "$ARGO_DOMAIN" && return 5
        TUNNEL_NAME=${ARGO_DOMAIN%%.*}
        ROOT_DOMAIN=${ARGO_DOMAIN#*.}
      else
        break
      fi
    else
      unset TUNNEL_CHECK EXISTING_TUNNEL_ID EXISTING_TUNNEL_STATUS
      break
    fi
  done

  if [ -z "$EXISTING_TUNNEL_ID" ]; then
    local TUNNEL_SECRET=$(openssl rand -base64 32)

    local CREATE_RESPONSE=$(wget --no-check-certificate -qO- --content-on-error \
      --header="Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
      --header="Content-Type: application/json" \
      --post-data="{
        \"name\": \"$TUNNEL_NAME\",
        \"config_src\": \"cloudflare\",
        \"tunnel_secret\": \"$TUNNEL_SECRET\"
      }" \
      "https://api.cloudflare.com/client/v4/accounts/${ACCOUNT_ID}/cfd_tunnel")

    api_error "$CREATE_RESPONSE" || return $?

    [[ $CREATE_RESPONSE =~ \"id\":\"([^\"]+)\".*\"token\":\"([^\"]+)\" ]] && \
    local TUNNEL_ID=${BASH_REMATCH[1]} TUNNEL_TOKEN=${BASH_REMATCH[2]} || \
    return 5
  else
    local EXISTING_TUNNEL_TOKEN=$(wget -qO- --content-on-error \
      --header="Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
      --header="Content-Type: application/json" \
      "https://api.cloudflare.com/client/v4/accounts/${ACCOUNT_ID}/cfd_tunnel/${EXISTING_TUNNEL_ID}/token")

    api_error "$EXISTING_TUNNEL_TOKEN" || return $?

    local TUNNEL_ID=$EXISTING_TUNNEL_ID \
    TUNNEL_TOKEN=$(sed -n 's/.*"result":"\([^"]\+\)".*/\1/p' <<< "$EXISTING_TUNNEL_TOKEN") && \
    TUNNEL_SECRET=$(base64 -d <<< "$TUNNEL_TOKEN" | sed 's/.*"s":"\([^"]\+\)".*/\1/') || \
    return 5
  fi

  local CONFIG_RESPONSE=$(wget --no-check-certificate -qO- --content-on-error \
    --method=PUT \
    --header="Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
    --header="Content-Type: application/json" \
    --body-data="{
      \"config\": {
        \"ingress\": [
          {
            \"service\": \"http://localhost:${SERVICE_PORT}\",
            \"hostname\": \"${ARGO_DOMAIN}\"
          },
          {
            \"service\": \"http_status:404\"
          }
        ],
        \"warp-routing\": {
          \"enabled\": false
        }
      }
    }" \
    "https://api.cloudflare.com/client/v4/accounts/${ACCOUNT_ID}/cfd_tunnel/${TUNNEL_ID}/configurations")

  api_error "$CONFIG_RESPONSE" || return $?

  local DNS_PAYLOAD="{
    \"name\": \"${ARGO_DOMAIN}\",
    \"type\": \"CNAME\",
    \"content\": \"${TUNNEL_ID}.cfargotunnel.com\",
    \"proxied\": true,
    \"settings\": {
      \"flatten_cname\": false
    }
  }"

  local DNS_LIST=$(wget --no-check-certificate -qO- --content-on-error \
    --header="Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
    --header="Content-Type: application/json" \
    "https://api.cloudflare.com/client/v4/zones/${ZONE_ID}/dns_records?type=CNAME&name=${ARGO_DOMAIN}")

  api_error "$DNS_LIST" || return $?

  if [[ "$DNS_LIST" =~ \"id\":\"([^\"]+)\".*\"$ARGO_DOMAIN\".*\"content\":\"([^\"]+)\" ]]; then
    local EXISTING_DNS_ID="${BASH_REMATCH[1]}" EXISTED_DNS_CONTENT="${BASH_REMATCH[2]}"

    if ! grep -qw "$EXISTING_TUNNEL_ID" <<< "${EXISTED_DNS_CONTENT%%.*}"; then
      local DNS_RESPONSE=$(wget --no-check-certificate -qO- --content-on-error \
        --method=PATCH \
        --header="Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
        --header="Content-Type: application/json" \
        --body-data="$DNS_PAYLOAD" \
        "https://api.cloudflare.com/client/v4/zones/${ZONE_ID}/dns_records/${EXISTING_DNS_ID}")

      api_error "$DNS_RESPONSE" || return $?
    fi
  else
    local DNS_RESPONSE=$(wget --no-check-certificate -qO- --content-on-error \
      --method=POST \
      --header="Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
      --header="Content-Type: application/json" \
      --body-data="$DNS_PAYLOAD" \
      "https://api.cloudflare.com/client/v4/zones/${ZONE_ID}/dns_records")

    api_error "$DNS_RESPONSE" || return $?
  fi

  ARGO_JSON="{\"AccountTag\":\"$ACCOUNT_ID\",\"TunnelSecret\":\"$TUNNEL_SECRET\",\"TunnelID\":\"$TUNNEL_ID\",\"Endpoint\":\"\"}"
}

install_argox() {
  xray_variable
  argo_variable

  wait
  local _HAS_REALITY_INSTALL=false
  for _p in "${INSTALL_PROTOCOLS[@]}"; do [[ "$_p" =~ ^[bd]$ ]] && _HAS_REALITY_INSTALL=true && break; done
  if $_HAS_REALITY_INSTALL; then
    if [ -n "$REALITY_PRIVATE" ] && [ -z "$REALITY_PUBLIC" ]; then
      # 有私钥无公钥（如 config.conf 只填了私钥）→ xray 已就位，从私钥推导公钥
      REALITY_PUBLIC=$($TEMP_DIR/xray x25519 -i "$REALITY_PRIVATE" | awk '/Public/{print $NF}')
      if [ -z "$REALITY_PUBLIC" ]; then
        warning " $(text 99) "
        REALITY_KEYPAIR=$($TEMP_DIR/xray x25519)
        REALITY_PRIVATE=$(awk '/Private/{print $NF}' <<< "$REALITY_KEYPAIR")
        REALITY_PUBLIC=$(awk '/Public|Password/{print $NF}' <<< "$REALITY_KEYPAIR")
      fi
    elif [ -z "$REALITY_PRIVATE" ]; then
      # 私钥也为空 → 随机生成一对
      REALITY_KEYPAIR=$($TEMP_DIR/xray x25519)
      REALITY_PRIVATE=$(awk '/Private/{print $NF}' <<< "$REALITY_KEYPAIR")
      REALITY_PUBLIC=$(awk '/Public|Password/{print $NF}' <<< "$REALITY_KEYPAIR")
    fi
  fi

  [ ! -d /etc/systemd/system ] && mkdir -p /etc/systemd/system
  mkdir -p $WORK_DIR/subscribe
  [ "$L" = 'C' ] && write_custom 'language' 'Chinese' || write_custom 'language' 'English'
  write_custom 'serverIp' "${SERVER_IP}"
  write_custom 'privateKey' "${REALITY_PRIVATE:-__KEY_UNSET__}"
  write_custom 'publicKey' "${REALITY_PUBLIC:-__KEY_UNSET__}"
  write_custom 'cdn' "${SERVER:-__CDN_UNSET__}"
  write_custom 'cdnPort' "${SERVER_PORT:-443}"
  write_custom 'outboundPreferDirect' "$(get_outbound_prefer direct)"
  write_custom 'outboundPreferWarp' "$(get_outbound_prefer warp)"
  [ -n "$ARGO_DOMAIN" ] && write_custom 'argoDomain' "$ARGO_DOMAIN"
  [ -s "$VARIABLE_FILE" ] && cp $VARIABLE_FILE $WORK_DIR/

  wait
  [[ ! -s $WORK_DIR/cloudflared && -x $TEMP_DIR/cloudflared ]] && mv $TEMP_DIR/cloudflared $WORK_DIR
  [[ ! -s $WORK_DIR/jq && -x $TEMP_DIR/jq ]] && mv $TEMP_DIR/jq $WORK_DIR
  [[ "$INSTALL_NGINX" != 'n' && ! -s $WORK_DIR/qrencode && -x $TEMP_DIR/qrencode ]] && mv $TEMP_DIR/qrencode $WORK_DIR
  if [[ -n "${ARGO_JSON}" && -n "${ARGO_DOMAIN}" ]]; then
    ARGO_RUNS="$WORK_DIR/cloudflared tunnel --edge-ip-version auto --no-autoupdate --config $WORK_DIR/tunnel.yml run"
    json_argo
  elif [[ -n "${ARGO_TOKEN}" && -n "${ARGO_DOMAIN}" ]]; then
    ARGO_RUNS="$WORK_DIR/cloudflared tunnel --edge-ip-version auto --no-autoupdate run --token ${ARGO_TOKEN}"
  else
    ARGO_RUNS="$WORK_DIR/cloudflared tunnel --edge-ip-version auto --no-autoupdate --url http://localhost:${NGINX_PORT}"
  fi

  if [ "$SYSTEM" = 'Alpine' ]; then
    local COMMAND=${ARGO_RUNS%% --*}
    local ARGS=${ARGO_RUNS#$COMMAND }

    cat > ${ARGO_DAEMON_FILE} << EOF
#!/sbin/openrc-run

name="argo"
description="Cloudflare Tunnel"

command="${COMMAND}"
command_args="${ARGS}"

pidfile="/run/\${RC_SVCNAME}.pid"
command_background="yes"

output_log="${WORK_DIR}/argo.log"
error_log="${WORK_DIR}/argo.log"

depend() {
    need net
    after firewall
}

start_pre() {
    mkdir -p ${WORK_DIR} /run
    rm -f "\$pidfile"
}

stop() {
    ebegin "Stopping \${RC_SVCNAME}"
    start-stop-daemon --stop --quiet --pidfile "\$pidfile" --retry 5
    local CF_PIDS
    CF_PIDS="\$(ps -eo pid,args | awk '\$0~/\/etc\/argox\/cloudflared/{print \$1}')"
    if [ -n "\$CF_PIDS" ]; then
        einfo "Force killing cloudflared: \$CF_PIDS"
        kill -9 \$CF_PIDS 2>/dev/null
    fi
    rm -f "\$pidfile"
    eend 0
    return 0
}
EOF
    chmod +x ${ARGO_DAEMON_FILE}

    cat > ${XRAY_DAEMON_FILE} << EOF
#!/sbin/openrc-run

name="xray"
description="Xray Service"

command="${WORK_DIR}/xray"
command_args="run -c ${WORK_DIR}/inbound.json -c ${WORK_DIR}/outbound.json"

pidfile="/run/\${RC_SVCNAME}.pid"
command_background="yes"

output_log="${WORK_DIR}/xray.log"
error_log="${WORK_DIR}/xray.log"

depend() {
    need net
    after firewall
}

start_pre() {
    mkdir -p ${WORK_DIR} /run
    chmod 755 ${WORK_DIR}
    rm -f "\$pidfile"
    if [ -s ${WORK_DIR}/nginx.conf ] && command -v /usr/sbin/nginx >/dev/null 2>&1; then
        pgrep -f "nginx.*${WORK_DIR}/nginx.conf" >/dev/null 2>&1 || /usr/sbin/nginx -c ${WORK_DIR}/nginx.conf
    fi
    return 0
}

stop() {
    ebegin "Stopping \${RC_SVCNAME}"
    start-stop-daemon --stop --quiet --pidfile "\$pidfile" --retry 5
    local RETVAL=\$?
    if [ \$RETVAL -ne 0 ]; then
        local XRAY_PIDS
        XRAY_PIDS="\$(ps -eo pid,args | awk -v work_dir="\$WORK_DIR" '\$0~(work_dir"/xray run"){print \$1;exit}')"
        if [ -n "\$XRAY_PIDS" ]; then
            for pid in \$XRAY_PIDS; do
                kill -9 "\$pid" 2>/dev/null
            done
        fi
    fi
    if [ -s ${WORK_DIR}/nginx.conf ] && command -v /usr/sbin/nginx >/dev/null 2>&1; then
        /usr/sbin/nginx -c ${WORK_DIR}/nginx.conf -s stop 2>/dev/null
        sleep 1
        local NGINX_REMAINING
        NGINX_REMAINING="\$(ps -eo pid,args | awk '\$0~/nginx.*\/etc\/argox\/nginx.conf/{print \$1}')"
        [ -n "\$NGINX_REMAINING" ] && kill -9 \$NGINX_REMAINING 2>/dev/null
    fi
    rm -f "\$pidfile"
    eend 0
}
EOF
    chmod +x ${XRAY_DAEMON_FILE}
  else
    local ARGO_SERVER="[Unit]
Description=Cloudflare Tunnel
After=network-online.target
Wants=network-online.target
StartLimitIntervalSec=0
StartLimitBurst=0

[Service]
Type=simple
NoNewPrivileges=yes
TimeoutStartSec=0
ExecStart=$ARGO_RUNS
Restart=always
RestartSec=3s

[Install]
WantedBy=multi-user.target"

    echo "$ARGO_SERVER" > ${ARGO_DAEMON_FILE}

    local XRAY_SERVICE="[Unit]
Description=Xray Service
Documentation=https://github.com/XTLS/Xray-core
After=network-online.target
Wants=network-online.target
StartLimitIntervalSec=0
StartLimitBurst=0

[Service]
User=root"
    [[ "$INSTALL_NGINX" != 'n' && "$IS_CENTOS" != 'CentOS7' ]] && XRAY_SERVICE+="
ExecStartPre=/bin/bash -c 'nginx -c $WORK_DIR/nginx.conf -s reload 2>/dev/null || nginx -c $WORK_DIR/nginx.conf'"
    XRAY_SERVICE+="
ExecStart=$WORK_DIR/xray run -c $WORK_DIR/inbound.json -c $WORK_DIR/outbound.json
Restart=always
RestartSec=3s
RestartPreventExitStatus=23

[Install]
WantedBy=multi-user.target"
    echo "$XRAY_SERVICE" > ${XRAY_DAEMON_FILE}
  fi

  local i=1
  [ ! -s $WORK_DIR/xray ] && wait && while [ "$i" -le 20 ]; do [[ -s $TEMP_DIR/xray && -s $TEMP_DIR/geoip.dat && -s $TEMP_DIR/geosite.dat ]] && mv $TEMP_DIR/xray $TEMP_DIR/geo*.dat $WORK_DIR && break; ((i++)); sleep 2; done
  [ "$i" -ge 20 ] && local APP=Xray && error "\n $(text 48) "

  if [[ " ${INSTALL_PROTOCOLS[*]} " =~ " c " ]] || [[ " ${INSTALL_PROTOCOLS[*]} " =~ " j " ]] || [[ " ${INSTALL_PROTOCOLS[*]} " =~ " k " ]]; then
    ssl_certificate "${TLS_SERVER}"
  fi
  if [[ " ${INSTALL_PROTOCOLS[*]} " =~ " c " ]]; then
    [ "$IS_HOPPING" = 'is_hopping' ] && add_port_hopping_nat "$PORT_HOPPING_START" "$PORT_HOPPING_END" "$HY2_PORT"
  fi

  local INBOUNDS_JSON=''
  local FIRST=true

  local SS2022_PASSWORD=${SS2022_PASSWORD:-"$(openssl rand -base64 16)"}
  for proto in "${INSTALL_PROTOCOLS[@]}"; do
    local BLOCK=''
    case "$proto" in
      b)
        BLOCK=$(cat << JSONEOF
    {
      "tag": "${NODE_NAME} ${NODE_TAG[0]}",
      "protocol": "vless",
      "port": ${REALITY_PORT},
      "settings": {
        "clients": [
          {
            "id": "${UUID}",
            "flow": "xtls-rprx-vision"
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "tcp",
        "security": "reality",
        "realitySettings": {
          "show": false,
          "dest": "${TLS_SERVER}:443",
          "serverNames": [
            "${TLS_SERVER}"
          ],
          "privateKey": "${REALITY_PRIVATE}",
          "publicKey": "${REALITY_PUBLIC}",
          "shortIds": [
            ""
          ]
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls"
        ]
      }
    }
JSONEOF
)
        ;;
      c)
        BLOCK=$(cat << JSONEOF
    {
      "tag": "${NODE_NAME} ${NODE_TAG[1]}",
      "protocol": "hysteria",
      "port": ${HY2_PORT},
      "settings": {
        "version": 2,
        "clients": [
          {
            "auth": "${UUID}"
          }
        ]
      },
      "streamSettings": {
        "network": "hysteria",
        "security": "tls",
        "tlsSettings": {
          "serverNames": [
            "${TLS_SERVER}"
          ],
          "alpn": [
            "h3"
          ],
          "certificates": [
            {
              "certificateFile": "${WORK_DIR}/cert/cert.pem",
              "keyFile": "${WORK_DIR}/cert/private.key"
            }
          ]
        }
      }
    }
JSONEOF
)
        ;;
      d)
        BLOCK=$(cat << JSONEOF
    {
      "tag": "${NODE_NAME} ${NODE_TAG[2]}",
      "protocol": "vless",
      "port": ${GRPC_PORT},
      "settings": {
        "clients": [
          {
            "id": "${UUID}",
            "flow": ""
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "grpc",
        "security": "reality",
        "realitySettings": {
          "show": false,
          "dest": "${TLS_SERVER}:443",
          "xver": 0,
          "serverNames": [
            "${TLS_SERVER}"
          ],
          "privateKey": "${REALITY_PRIVATE}",
          "publicKey": "${REALITY_PUBLIC}",
          "shortIds": [
            ""
          ]
        },
        "grpcSettings": {
          "serviceName": "grpc",
          "multiMode": true
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls"
        ]
      }
    }
JSONEOF
)
        ;;
      e)
        BLOCK=$(cat << JSONEOF
    {
      "tag": "${NODE_NAME} ${NODE_TAG[3]}",
      "protocol": "vless",
      "port": ${VLESS_WS_PORT},
      "listen": "127.0.0.1",
      "settings": {
        "clients": [
          {
            "id": "${UUID}",
            "level": 0
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "ws",
        "security": "none",
        "wsSettings": {
          "path": "/${WS_PATH}-vl"
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls",
          "quic"
        ],
        "metadataOnly": false
      }
    }
JSONEOF
)
        ;;
      f)
        BLOCK=$(cat << JSONEOF
    {
      "tag": "${NODE_NAME} ${NODE_TAG[4]}",
      "protocol": "vmess",
      "port": ${VMESS_WS_PORT},
      "listen": "127.0.0.1",
      "settings": {
        "clients": [
          {
            "id": "${UUID}",
            "alterId": 0
          }
        ]
      },
      "streamSettings": {
        "network": "ws",
        "wsSettings": {
          "path": "/${WS_PATH}-vm"
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls",
          "quic"
        ],
        "metadataOnly": false
      }
    }
JSONEOF
)
        ;;
      g)
        BLOCK=$(cat << JSONEOF
    {
      "tag": "${NODE_NAME} ${NODE_TAG[5]}",
      "protocol": "trojan",
      "port": ${TROJAN_WS_PORT},
      "listen": "127.0.0.1",
      "settings": {
        "clients": [
          {
            "password": "${UUID}"
          }
        ]
      },
      "streamSettings": {
        "network": "ws",
        "security": "none",
        "wsSettings": {
          "path": "/${WS_PATH}-tr"
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls",
          "quic"
        ],
        "metadataOnly": false
      }
    }
JSONEOF
)
        ;;
      h)
        BLOCK=$(cat << JSONEOF
    {
      "tag": "${NODE_NAME} ${NODE_TAG[6]}",
      "protocol": "shadowsocks",
      "port": ${SS_WS_PORT},
      "listen": "127.0.0.1",
      "settings": {
        "clients": [
          {
            "method": "chacha20-ietf-poly1305",
            "password": "${UUID}"
          }
        ],
        "network": "tcp,udp"
      },
      "streamSettings": {
        "network": "ws",
        "wsSettings": {
          "path": "/${WS_PATH}-sh"
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls",
          "quic"
        ],
        "metadataOnly": false
      }
    }
JSONEOF
)
        ;;
      i)
        BLOCK=$(cat << JSONEOF
    {
      "tag": "${NODE_NAME} ${NODE_TAG[7]}",
      "protocol": "vless",
      "port": ${VLESS_XHTTP_PORT},
      "listen": "127.0.0.1",
      "settings": {
        "clients": [
          {
            "id": "${UUID}"
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "xhttp",
        "security": "none",
        "xhttpSettings": {
          "mode": "auto",
          "path": "/${WS_PATH}-xh"
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls",
          "quic"
        ],
        "metadataOnly": false
      }
    }
JSONEOF
)
        ;;
      j)
        BLOCK=$(cat << JSONEOF
    {
      "tag": "${NODE_NAME} ${NODE_TAG[8]}",
      "port": ${XHTTP_PORT},
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "${UUID}"
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "xhttp",
        "security": "tls",
        "xhttpSettings": {
          "mode": "stream-up",
          "extra": {
            "alpn": [
              "h3"
            ]
          },
          "path": "/${WS_PATH}-xh3"
        },
        "tlsSettings": {
          "serverName": "${TLS_SERVER}",
          "alpn": [
            "h3"
          ],
          "certificates": [
            {
              "certificateFile": "${WORK_DIR}/cert/cert.pem",
              "keyFile": "${WORK_DIR}/cert/private.key"
            }
          ]
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls",
          "quic"
        ]
      }
    }
JSONEOF
)
        ;;
      k)
        BLOCK=$(cat << JSONEOF
    {
      "tag": "${NODE_NAME} ${NODE_TAG[9]}",
      "protocol": "trojan",
      "port": ${TROJAN_PORT},
      "settings": {
        "clients": [
          {
            "password": "${UUID}"
          }
        ]
      },
      "streamSettings": {
        "network": "tcp",
        "security": "tls",
        "tlsSettings": {
          "serverName": "${TLS_SERVER}",
          "certificates": [
            {
              "certificateFile": "${WORK_DIR}/cert/cert.pem",
              "keyFile": "${WORK_DIR}/cert/private.key"
            }
          ]
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls",
          "quic"
        ],
        "metadataOnly": false
      }
    }
JSONEOF
)
        ;;
      l)
        BLOCK=$(cat << JSONEOF
    {
      "tag": "${NODE_NAME} ${NODE_TAG[10]}",
      "protocol": "shadowsocks",
      "port": ${SS2022_PORT},
      "settings": {
        "method": "2022-blake3-aes-128-gcm",
        "password": "${SS2022_PASSWORD}",
        "network": "tcp,udp"
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls",
          "quic"
        ],
        "metadataOnly": false
      }
    }
JSONEOF
)
        ;;
      m)
        BLOCK=$(cat << JSONEOF
    {
      "tag": "${NODE_NAME} ${NODE_TAG[11]}",
      "protocol": "socks",
      "port": ${SOCKS5_PORT},
      "settings": {
        "auth": "password",
        "accounts": [
          {
            "user": "${SOCKS5_USER}",
            "pass": "${UUID}"
          }
        ],
        "udp": true
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls",
          "quic"
        ],
        "metadataOnly": false
      }
    }
JSONEOF
)
        ;;
    esac
    if [ -n "$BLOCK" ]; then
      local _BASE_TAG='' _WARP_PORT=''
      case "$proto" in
        b) _BASE_TAG="${NODE_TAG[0]}"; _WARP_PORT="$REALITY_WARP_PORT" ;;
        c) _BASE_TAG="${NODE_TAG[1]}"; _WARP_PORT="$HY2_WARP_PORT" ;;
        d) _BASE_TAG="${NODE_TAG[2]}"; _WARP_PORT="$GRPC_WARP_PORT" ;;
        e) _BASE_TAG="${NODE_TAG[3]}"; _WARP_PORT="$VLESS_WS_WARP_PORT" ;;
        f) _BASE_TAG="${NODE_TAG[4]}"; _WARP_PORT="$VMESS_WS_WARP_PORT" ;;
        g) _BASE_TAG="${NODE_TAG[5]}"; _WARP_PORT="$TROJAN_WS_WARP_PORT" ;;
        h) _BASE_TAG="${NODE_TAG[6]}"; _WARP_PORT="$SS_WS_WARP_PORT" ;;
        i) _BASE_TAG="${NODE_TAG[7]}"; _WARP_PORT="$VLESS_XHTTP_WARP_PORT" ;;
        j) _BASE_TAG="${NODE_TAG[8]}"; _WARP_PORT="$XHTTP_WARP_PORT" ;;
        k) _BASE_TAG="${NODE_TAG[9]}"; _WARP_PORT="$TROJAN_WARP_PORT" ;;
        l) _BASE_TAG="${NODE_TAG[10]}"; _WARP_PORT="$SS2022_WARP_PORT" ;;
        m) _BASE_TAG="${NODE_TAG[11]}"; _WARP_PORT="$SOCKS5_WARP_PORT" ;;
      esac
      append_inbound_pair "$BLOCK" "$_BASE_TAG" "$_WARP_PORT" || {
        # jq 不可用时回退：仅写入普通 inbound
        $FIRST || INBOUNDS_JSON+=$',\n'
        INBOUNDS_JSON+="$BLOCK"
        FIRST=false
      }
    fi
  done

  cat > $WORK_DIR/inbound.json << EOF
{
  "log": {
    "access": "/dev/null",
    "error": "/dev/null",
    "loglevel": "none"
  },
  "inbounds": [
${INBOUNDS_JSON}
  ],
  "dns": {
    "servers": [
      "https+local://8.8.8.8/dns-query"
    ]
  }
}
EOF

  write_outbound_json

  [ "$INSTALL_NGINX" != 'n' ] && json_nginx

  check_install
  case "${STATUS[0]}" in
    "$(text 26)" )
      warning "\n Argo $(text 28) $(text 38) \n"
      ;;
    "$(text 27)" )
      cmd_systemctl enable argo
      cmd_systemctl status argo &>/dev/null && info "\n Argo $(text 28) $(text 37) \n" || warning "\n Argo $(text 28) $(text 38) \n"
      ;;
    "$(text 28)" )
      info "\n Argo $(text 28) $(text 37) \n"
  esac

  case "${STATUS[1]}" in
    "$(text 26)" )
      warning "\n Xray $(text 28) $(text 38) \n"
      ;;
    "$(text 27)" )
      cmd_systemctl enable xray
      cmd_systemctl status xray &>/dev/null && info "\n Xray $(text 28) $(text 37) \n" || warning "\n Xray $(text 28) $(text 38) \n"
      ;;
    "$(text 28)" )
      info "\n Xray $(text 28) $(text 37) \n"
  esac
  sync_firewall_rules
}

# 创建快捷方式
create_shortcut() {
  cat > $WORK_DIR/ax.sh << EOF
#!/usr/bin/env bash

bash <(wget --no-check-certificate -qO- ${GH_PROXY}https://raw.githubusercontent.com/assast/ArgoX/main/argox.sh) \$1
EOF
  chmod +x $WORK_DIR/ax.sh
  ln -sf $WORK_DIR/ax.sh /usr/bin/argox

  if [[ ! ":$PATH:" == *":/usr/bin:"* ]]; then
    echo 'export PATH=$PATH:/usr/bin' >> ~/.bashrc
    source ~/.bashrc
  fi

  [ -s /usr/bin/argox ] && hint "\n $(text 62) "
}

export_list() {
  check_arch
  check_system_info
  check_system_ip
  check_install

  local ARGO_MEM='' XRAY_MEM='' NGINX_MEM=''
  local ARGO_PID=$(pgrep -f "$WORK_DIR/cloudflared")
  [ -n "$ARGO_PID" ] && ARGO_MEM="$(awk '/VmRSS/{printf "%.1f", $2/1024}' /proc/${ARGO_PID%% *}/status 2>/dev/null) MB"
  local XRAY_PID=$(pgrep -f "$WORK_DIR/xray")
  [ -n "$XRAY_PID" ] && XRAY_MEM="$(awk '/VmRSS/{printf "%.1f", $2/1024}' /proc/${XRAY_PID%% *}/status 2>/dev/null) MB"
  if [ "$IS_NGINX" = 'is_nginx' ]; then
    local NGINX_PID=$(pgrep -f "nginx: master process")
    [ -n "$NGINX_PID" ] && NGINX_MEM="$(awk '/VmRSS/{printf "%.1f", $2/1024}' /proc/${NGINX_PID%% *}/status 2>/dev/null) MB"
  fi

  local APP
  [ "${STATUS[0]}" != "$(text 28)" ] && APP+=(Argo)
  [ "${STATUS[1]}" != "$(text 28)" ] && APP+=(Xray)
  if [ "${#APP[@]}" -gt 0 ]; then
    hint "\n $(text 50) "
    [ "${STATUS[0]}" != "$(text 28)" ] && ensure_service_running argo 3 || true
    [ "${STATUS[1]}" != "$(text 28)" ] && ensure_service_running xray 3 || true
    check_install
    APP=()
    [ "${STATUS[0]}" != "$(text 28)" ] && APP+=(Argo)
    [ "${STATUS[1]}" != "$(text 28)" ] && APP+=(Xray)
    if [ "${#APP[@]}" -gt 0 ]; then
      # 服务起不来时仍继续从本地配置输出节点；仅在配置缺失时才回退缓存
      warning "\n $(text 148) "
      [[ " ${APP[*]} " == *" Argo "* ]] && show_service_diag argo
      [[ " ${APP[*]} " == *" Xray "* ]] && show_service_diag xray
    fi
    ARGO_PID=$(pgrep -f "$WORK_DIR/cloudflared")
    [ -n "$ARGO_PID" ] && ARGO_MEM="$(awk '/VmRSS/{printf "%.1f", $2/1024}' /proc/${ARGO_PID%% *}/status 2>/dev/null) MB"
    XRAY_PID=$(pgrep -f "$WORK_DIR/xray")
    [ -n "$XRAY_PID" ] && XRAY_MEM="$(awk '/VmRSS/{printf "%.1f", $2/1024}' /proc/${XRAY_PID%% *}/status 2>/dev/null) MB"
  fi

  # Token 模式不会写 tunnel.yml，优先从 custom 恢复安装时保存的域名，再尝试 metrics / 已有 list
  [ -z "$ARGO_DOMAIN" ] && [ -s "$CUSTOM_FILE" ] && ARGO_DOMAIN=$(awk -F= '/^argoDomain=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
  if [ -s "${ARGO_DAEMON_FILE}" ]; then
    if grep -qs "^${DAEMON_RUN_PATTERN}.*--url" ${ARGO_DAEMON_FILE}; then
      # Try 隧道只有 cloudflared 在跑时域名才可靠；失败则保留 custom/list 缓存域名
      if is_process_running argo || cmd_systemctl status argo &>/dev/null; then
        fetch_tunnel_domain quick || true
      fi
    else
      if is_process_running argo || cmd_systemctl status argo &>/dev/null; then
        fetch_tunnel_domain config >/dev/null 2>&1 || true
      fi
      [ -z "$ARGO_DOMAIN" ] && [ -s "$WORK_DIR/tunnel.yml" ] && ARGO_DOMAIN=$(awk '/^[[:space:]]*-[[:space:]]*hostname:/{print $3; exit}' "$WORK_DIR/tunnel.yml" 2>/dev/null)
    fi
  fi
  [ -z "$ARGO_DOMAIN" ] && [ -s "$CUSTOM_FILE" ] && ARGO_DOMAIN=$(awk -F= '/^argoDomain=/{print $2; exit}' "$CUSTOM_FILE" 2>/dev/null)
  [ -z "$ARGO_DOMAIN" ] && ARGO_DOMAIN=$(grep -m1 '^vless.*host=.*' $WORK_DIR/list 2>/dev/null | sed "s@.*host=\(.*\)&.*@\1@g")
  [ -n "$ARGO_DOMAIN" ] && write_custom 'argoDomain' "$ARGO_DOMAIN"

  if ! fetch_nodes_value; then
    if [ -s "$WORK_DIR/list" ]; then
      warning "\n $(text 146) "
      cat "$WORK_DIR/list"
      return 0
    fi
    error "\n $(text 147) "
  fi

  local _SUB_SCHEME='https'

  local PROTOS_NOW
  PROTOS_NOW=$(get_installed_protocols | tr '
' ' ')

  local FP_SHA256='' FP_BASE64='' CERT_SNI="${TLS_SERVER:-addons.mozilla.org}" CERT_URL_1="" CERT_URL_2=""
  if grep -Eq 'hysteria2|xhttp-h3-direct|trojan-direct' <<< "$PROTOS_NOW" && [ -s ${WORK_DIR}/cert/cert.pem ]; then
    FP_SHA256=$(openssl x509 -fingerprint -noout -sha256 -in ${WORK_DIR}/cert/cert.pem 2>/dev/null | awk -F= '{print $NF}')
    FP_BASE64=$(openssl x509 -in ${WORK_DIR}/cert/cert.pem -pubkey -noout | openssl pkey -pubin -outform der | openssl dgst -sha256 -binary | openssl enc -base64 2>/dev/null)
    CERT_URL_1=$(awk '{printf "%s,", $0}' ${WORK_DIR}/cert/cert.pem | sed 's/ /%20/g; s/,$//')
    CERT_URL_2=$(awk '{printf "%s\\r\\n", $0}' ${WORK_DIR}/cert/cert.pem)
    local _csni=$(openssl x509 -noout -ext subjectAltName -in ${WORK_DIR}/cert/cert.pem 2>/dev/null | awk -F 'DNS:' '/DNS:/{gsub(/,.*/,"",$2);print $2}')
    [ -n "$_csni" ] && CERT_SNI="$_csni"
  fi

  # 统一生成所有客户端订阅
  local SERVER_PORT_NOW=${SERVER_PORT:-443}
  local CLASH='proxies:' SHADOWROCKET_SUBSCRIBE='' V2RAYN_SUBSCRIBE='' THRONE_SUBSCRIBE='' SHADOWROCKET_DISPLAY='' V2RAYN_DISPLAY='' THRONE_DISPLAY=''
  local SINGBOX_OUTBOUNDS='' SINGBOX_TAGS='' SINGBOX_SEP=''
  _sb_add() { SINGBOX_OUTBOUNDS+="${SINGBOX_SEP}$1"; SINGBOX_TAGS+="${SINGBOX_SEP}$2"; SINGBOX_SEP=', '; }
  _add() {
    local clash="$1" shadowrocket="$2" v2rayn="$3" singbox="$4" throne="$5" tag="$6"
    [ -n "$clash" ] && CLASH+="\n  - $clash"
    [ -n "$shadowrocket" ] && { SHADOWROCKET_SUBSCRIBE+="$shadowrocket"$'\n'; SHADOWROCKET_DISPLAY+="$shadowrocket\n\n"; }
    [ -n "$v2rayn" ] && { V2RAYN_SUBSCRIBE+="$v2rayn"$'\n'; V2RAYN_DISPLAY+="$v2rayn\n\n"; }
    [ -n "$throne" ] && { THRONE_SUBSCRIBE+="$throne"$'\n'; THRONE_DISPLAY+="$throne\n\n"; }
    [ -n "$singbox" ] && _sb_add "$singbox" "\"$tag\""
  }

  # 每个协议生成 2 个节点：原生出口 + 套 WARP 出口
  # reality-vision
  if grep -q 'reality-vision' <<< "$PROTOS_NOW"; then
    local _tag0="${NODE_TAG[0]}"
    _add \
      "{name: \"${NODE_NAME} ${_tag0}\", type: vless, server: ${SERVER_IP}, port: ${REALITY_PORT}, uuid: ${UUID}, network: tcp, udp: true, tls: true, servername: ${TLS_SERVER}, flow: xtls-rprx-vision, client-fingerprint: chrome, reality-opts: {public-key: ${REALITY_PUBLIC}, short-id: \"\"} }" \
      "vless://$(echo -n "auto:${UUID}@${SERVER_IP_2}:${REALITY_PORT}" | base64 -w0)?remarks=${NODE_NAME// /%20}%20${_tag0}&obfs=none&tls=1&peer=${TLS_SERVER}&xtls=2&pbk=${REALITY_PUBLIC}" \
      "vless://${UUID}@${SERVER_IP_1}:${REALITY_PORT}?encryption=none&flow=xtls-rprx-vision&security=reality&sni=${TLS_SERVER}&fp=chrome&pbk=${REALITY_PUBLIC}&type=tcp&headerType=none#${NODE_NAME// /%20}%20${_tag0}" \
      "{ \"type\":\"vless\", \"tag\":\"${NODE_NAME} ${_tag0}\", \"server\":\"${SERVER_IP}\", \"server_port\": ${REALITY_PORT}, \"uuid\":\"${UUID}\", \"flow\":\"xtls-rprx-vision\", \"packet_encoding\":\"xudp\", \"tls\":{ \"enabled\":true, \"server_name\":\"${TLS_SERVER}\", \"utls\":{ \"enabled\":true, \"fingerprint\":\"chrome\" }, \"reality\":{ \"enabled\":true, \"public_key\":\"${REALITY_PUBLIC}\", \"short_id\":\"\" } } }" \
      "vless://${UUID}@${SERVER_IP_1}:${REALITY_PORT}?security=reality&sni=${TLS_SERVER}&fp=firefox&pbk=${REALITY_PUBLIC}&type=tcp&flow=xtls-rprx-vision&encryption=none#${NODE_NAME// /%20}%20${_tag0}" \
      "${NODE_NAME} ${_tag0}"
    if [ -n "$REALITY_WARP_PORT" ]; then
      local _tag0w="${_tag0}-warp"
      _add \
        "{name: \"${NODE_NAME} ${_tag0w}\", type: vless, server: ${SERVER_IP}, port: ${REALITY_WARP_PORT}, uuid: ${UUID}, network: tcp, udp: true, tls: true, servername: ${TLS_SERVER}, flow: xtls-rprx-vision, client-fingerprint: chrome, reality-opts: {public-key: ${REALITY_PUBLIC}, short-id: \"\"} }" \
        "vless://$(echo -n "auto:${UUID}@${SERVER_IP_2}:${REALITY_WARP_PORT}" | base64 -w0)?remarks=${NODE_NAME// /%20}%20${_tag0w}&obfs=none&tls=1&peer=${TLS_SERVER}&xtls=2&pbk=${REALITY_PUBLIC}" \
        "vless://${UUID}@${SERVER_IP_1}:${REALITY_WARP_PORT}?encryption=none&flow=xtls-rprx-vision&security=reality&sni=${TLS_SERVER}&fp=chrome&pbk=${REALITY_PUBLIC}&type=tcp&headerType=none#${NODE_NAME// /%20}%20${_tag0w}" \
        "{ \"type\":\"vless\", \"tag\":\"${NODE_NAME} ${_tag0w}\", \"server\":\"${SERVER_IP}\", \"server_port\": ${REALITY_WARP_PORT}, \"uuid\":\"${UUID}\", \"flow\":\"xtls-rprx-vision\", \"packet_encoding\":\"xudp\", \"tls\":{ \"enabled\":true, \"server_name\":\"${TLS_SERVER}\", \"utls\":{ \"enabled\":true, \"fingerprint\":\"chrome\" }, \"reality\":{ \"enabled\":true, \"public_key\":\"${REALITY_PUBLIC}\", \"short_id\":\"\" } } }" \
        "vless://${UUID}@${SERVER_IP_1}:${REALITY_WARP_PORT}?security=reality&sni=${TLS_SERVER}&fp=firefox&pbk=${REALITY_PUBLIC}&type=tcp&flow=xtls-rprx-vision&encryption=none#${NODE_NAME// /%20}%20${_tag0w}" \
        "${NODE_NAME} ${_tag0w}"
    fi
  fi

  # hysteria2（端口跳跃仅挂在普通节点；WARP 节点走独立端口）
  if grep -q 'hysteria2' <<< "$PROTOS_NOW"; then
    local _chop='' _srhop='' _v2hop='' _sbhp='' _thop=''
    if [[ -n "$PORT_HOPPING_START" && -n "$PORT_HOPPING_END" ]]; then
      _srhop="&keepalive=30&mport=${HY2_PORT},${PORT_HOPPING_START}-${PORT_HOPPING_END}"
      _v2hop=",\"Ports\":\"${PORT_HOPPING_START}-${PORT_HOPPING_END}\",\"HopInterval\":\"30s\""
      _sbhp=",\"server_ports\":[\"${PORT_HOPPING_START}:${PORT_HOPPING_END}\"], \"hop_interval\": \"30s\", \"hop_interval_max\": \"60s\""
      _chop="ports: ${PORT_HOPPING_START}-${PORT_HOPPING_END}, hop-interval: 30, "
      _thop="&mport=${PORT_HOPPING_START}-${PORT_HOPPING_END}&hop_interval=30s"
    fi
    local _hy2_up="${HY2_UP_NOW:-200}"
    local _hy2_down="${HY2_DOWN_NOW:-1000}"
    local _tag1="${NODE_TAG[1]}"
    _add \
      "{name: \"${NODE_NAME} ${_tag1}\", type: hysteria2, server: ${SERVER_IP}, port: ${HY2_PORT}, ${_chop}up: \"${_hy2_up} Mbps\", down: \"${_hy2_down} Mbps\", password: ${UUID}, sni: ${CERT_SNI}, skip-cert-verify: false, fingerprint: ${FP_SHA256}}" \
      "hysteria2://${UUID}@${SERVER_IP_1}:${HY2_PORT}?peer=${CERT_SNI}&hpkp=${FP_SHA256}&obfs=none&upmbps=${_hy2_up}&downmbps=${_hy2_down}${_srhop}#${NODE_NAME// /%20}%20${_tag1}" \
      "v2rayn://hysteria2/$(echo -n "{\"ConfigType\":7,\"ConfigVersion\":4,\"Remarks\":\"${NODE_NAME} ${_tag1}\",\"Address\":\"${SERVER_IP}\",\"Port\":${HY2_PORT},\"Password\":\"${UUID}\",\"StreamSecurity\":\"tls\",\"AllowInsecure\":\"false\",\"Sni\":\"${TLS_SERVER}\",\"Cert\":\"${CERT_URL_2}\",\"ProtoExtraObj\":{\"UpMbps\":${_hy2_up},\"DownMbps\":${_hy2_down}${_v2hop}}}" | base64 -w0 | tr '+/' '-_' | tr -d '=')" \
      "{ \"type\": \"hysteria2\", \"tag\": \"${NODE_NAME} ${_tag1}\", \"server\": \"${SERVER_IP}\", \"server_port\": ${HY2_PORT}${_sbhp}, \"up_mbps\": ${_hy2_up}, \"down_mbps\": ${_hy2_down}, \"password\": \"${UUID}\", \"tls\": { \"enabled\": true, \"server_name\": \"${CERT_SNI}\", \"certificate_public_key_sha256\": [\"${FP_BASE64}\"], \"alpn\": [ \"h3\" ] } }" \
      "hysteria2://${UUID}@${SERVER_IP_1}:${HY2_PORT}?allowInsecure=false&alpn&security=tls&sni=${TLS_SERVER}&upmbps=${_hy2_up}&downmbps=${_hy2_down}&security=tls&tls_certificate=${CERT_URL_1}${_thop}&fp=chrome#${NODE_NAME// /%20}%20${_tag1}" \
      "${NODE_NAME} ${_tag1}"
    if [ -n "$HY2_WARP_PORT" ]; then
      local _tag1w="${_tag1}-warp"
      _add \
        "{name: \"${NODE_NAME} ${_tag1w}\", type: hysteria2, server: ${SERVER_IP}, port: ${HY2_WARP_PORT}, up: \"${_hy2_up} Mbps\", down: \"${_hy2_down} Mbps\", password: ${UUID}, sni: ${CERT_SNI}, skip-cert-verify: false, fingerprint: ${FP_SHA256}}" \
        "hysteria2://${UUID}@${SERVER_IP_1}:${HY2_WARP_PORT}?peer=${CERT_SNI}&hpkp=${FP_SHA256}&obfs=none&upmbps=${_hy2_up}&downmbps=${_hy2_down}#${NODE_NAME// /%20}%20${_tag1w}" \
        "v2rayn://hysteria2/$(echo -n "{\"ConfigType\":7,\"ConfigVersion\":4,\"Remarks\":\"${NODE_NAME} ${_tag1w}\",\"Address\":\"${SERVER_IP}\",\"Port\":${HY2_WARP_PORT},\"Password\":\"${UUID}\",\"StreamSecurity\":\"tls\",\"AllowInsecure\":\"false\",\"Sni\":\"${TLS_SERVER}\",\"Cert\":\"${CERT_URL_2}\",\"ProtoExtraObj\":{\"UpMbps\":${_hy2_up},\"DownMbps\":${_hy2_down}}}" | base64 -w0 | tr '+/' '-_' | tr -d '=')" \
        "{ \"type\": \"hysteria2\", \"tag\": \"${NODE_NAME} ${_tag1w}\", \"server\": \"${SERVER_IP}\", \"server_port\": ${HY2_WARP_PORT}, \"up_mbps\": ${_hy2_up}, \"down_mbps\": ${_hy2_down}, \"password\": \"${UUID}\", \"tls\": { \"enabled\": true, \"server_name\": \"${CERT_SNI}\", \"certificate_public_key_sha256\": [\"${FP_BASE64}\"], \"alpn\": [ \"h3\" ] } }" \
        "hysteria2://${UUID}@${SERVER_IP_1}:${HY2_WARP_PORT}?allowInsecure=false&alpn&security=tls&sni=${TLS_SERVER}&upmbps=${_hy2_up}&downmbps=${_hy2_down}&security=tls&tls_certificate=${CERT_URL_1}&fp=chrome#${NODE_NAME// /%20}%20${_tag1w}" \
        "${NODE_NAME} ${_tag1w}"
    fi
  fi

  # reality-grpc
  if grep -q 'reality-grpc' <<< "$PROTOS_NOW"; then
    local _tag2="${NODE_TAG[2]}"
    _add \
      "{name: \"${NODE_NAME} ${_tag2}\", type: vless, server: ${SERVER_IP}, port: ${GRPC_PORT}, uuid: ${UUID}, network: grpc, udp: true, tls: true, servername: ${TLS_SERVER}, flow: , client-fingerprint: chrome, reality-opts: {public-key: ${REALITY_PUBLIC}, short-id: \"\"}, grpc-opts: {grpc-service-name: \"grpc\"} }" \
      "vless://$(echo -n "auto:${UUID}@${SERVER_IP_2}:${GRPC_PORT}" | base64 -w0)?remarks=${NODE_NAME// /%20}%20${_tag2}&path=grpc&obfs=grpc&tls=1&peer=${TLS_SERVER}&pbk=${REALITY_PUBLIC}" \
      "vless://${UUID}@${SERVER_IP_1}:${GRPC_PORT}?security=reality&sni=${TLS_SERVER}&fp=chrome&pbk=${REALITY_PUBLIC}&type=grpc&serviceName=grpc&encryption=none#${NODE_NAME// /%20}%20${_tag2}" \
      "{ \"type\": \"vless\", \"tag\":\"${NODE_NAME} ${_tag2}\", \"server\": \"${SERVER_IP}\", \"server_port\": ${GRPC_PORT}, \"uuid\": \"${UUID}\", \"packet_encoding\":\"xudp\", \"tls\": { \"enabled\": true, \"server_name\": \"${TLS_SERVER}\", \"utls\": { \"enabled\": true, \"fingerprint\": \"chrome\" }, \"reality\": { \"enabled\": true, \"public_key\": \"${REALITY_PUBLIC}\", \"short_id\": \"\" } }, \"transport\": { \"type\": \"grpc\", \"service_name\": \"grpc\" } }" \
      "vless://${UUID}@${SERVER_IP_1}:${GRPC_PORT}?encryption=none&security=reality&sni=${TLS_SERVER}&fp=chrome&pbk=${REALITY_PUBLIC}&sid&type=grpc&serviceName=grpc&packetEncoding=xudp#${NODE_NAME// /%20}%20${_tag2}" \
      "${NODE_NAME} ${_tag2}"
    if [ -n "$GRPC_WARP_PORT" ]; then
      local _tag2w="${_tag2}-warp"
      _add \
        "{name: \"${NODE_NAME} ${_tag2w}\", type: vless, server: ${SERVER_IP}, port: ${GRPC_WARP_PORT}, uuid: ${UUID}, network: grpc, udp: true, tls: true, servername: ${TLS_SERVER}, flow: , client-fingerprint: chrome, reality-opts: {public-key: ${REALITY_PUBLIC}, short-id: \"\"}, grpc-opts: {grpc-service-name: \"grpc-warp\"} }" \
        "vless://$(echo -n "auto:${UUID}@${SERVER_IP_2}:${GRPC_WARP_PORT}" | base64 -w0)?remarks=${NODE_NAME// /%20}%20${_tag2w}&path=grpc-warp&obfs=grpc&tls=1&peer=${TLS_SERVER}&pbk=${REALITY_PUBLIC}" \
        "vless://${UUID}@${SERVER_IP_1}:${GRPC_WARP_PORT}?security=reality&sni=${TLS_SERVER}&fp=chrome&pbk=${REALITY_PUBLIC}&type=grpc&serviceName=grpc-warp&encryption=none#${NODE_NAME// /%20}%20${_tag2w}" \
        "{ \"type\": \"vless\", \"tag\":\"${NODE_NAME} ${_tag2w}\", \"server\": \"${SERVER_IP}\", \"server_port\": ${GRPC_WARP_PORT}, \"uuid\": \"${UUID}\", \"packet_encoding\":\"xudp\", \"tls\": { \"enabled\": true, \"server_name\": \"${TLS_SERVER}\", \"utls\": { \"enabled\": true, \"fingerprint\": \"chrome\" }, \"reality\": { \"enabled\": true, \"public_key\": \"${REALITY_PUBLIC}\", \"short_id\": \"\" } }, \"transport\": { \"type\": \"grpc\", \"service_name\": \"grpc-warp\" } }" \
        "vless://${UUID}@${SERVER_IP_1}:${GRPC_WARP_PORT}?encryption=none&security=reality&sni=${TLS_SERVER}&fp=chrome&pbk=${REALITY_PUBLIC}&sid&type=grpc&serviceName=grpc-warp&packetEncoding=xudp#${NODE_NAME// /%20}%20${_tag2w}" \
        "${NODE_NAME} ${_tag2w}"
    fi
  fi

  # vless-ws
  if grep -q 'vless-ws' <<< "$PROTOS_NOW"; then
    local _tag3="${NODE_TAG[3]}"
    _add \
      "{name: \"${NODE_NAME} ${_tag3}\", type: vless, server: ${SERVER}, port: ${SERVER_PORT_NOW}, uuid: ${UUID}, udp: true, tls: true, servername: ${ARGO_DOMAIN}, skip-cert-verify: false, network: ws, ws-opts: {path: \"/${WS_PATH}-vl\", headers: {Host: ${ARGO_DOMAIN}}, \"max_early_data\":2560, \"early_data_header_name\":\"Sec-WebSocket-Protocol\"} }" \
      "vless://${UUID}@${SERVER}:${SERVER_PORT_NOW}?encryption=none&security=tls&type=ws&host=${ARGO_DOMAIN}&path=/${WS_PATH}-vl?ed=2560&sni=${ARGO_DOMAIN}#${NODE_NAME// /%20}%20${_tag3}" \
      "vless://${UUID}@${SERVER}:${SERVER_PORT_NOW}?encryption=none&security=tls&sni=${ARGO_DOMAIN}&type=ws&host=${ARGO_DOMAIN}&path=%2F${WS_PATH}-vl%3Fed%3D2560#${NODE_NAME// /%20}%20${_tag3}" \
      "{ \"type\":\"vless\", \"tag\":\"${NODE_NAME} ${_tag3}\", \"server\":\"${SERVER}\", \"server_port\":${SERVER_PORT_NOW}, \"uuid\":\"${UUID}\", \"tls\": { \"enabled\":true, \"server_name\":\"${ARGO_DOMAIN}\", \"utls\": { \"enabled\":true, \"fingerprint\":\"chrome\" } }, \"transport\": { \"type\":\"ws\", \"path\":\"/${WS_PATH}-vl\", \"headers\": { \"Host\": \"${ARGO_DOMAIN}\" }, \"max_early_data\":2560, \"early_data_header_name\":\"Sec-WebSocket-Protocol\" } }" \
      "vless://${UUID}@${SERVER}:${SERVER_PORT_NOW}?encryption=none&security=tls&sni=${ARGO_DOMAIN}&alpn&fp=chrome&type=ws&host=${ARGO_DOMAIN}&path=/${WS_PATH}-vl&max_early_data=2560&early_data_header_name=Sec-WebSocket-Protocol&packetEncoding=xudp#${NODE_NAME// /%20}%20${_tag3}" \
      "${NODE_NAME} ${_tag3}"
    local _tag3w="${_tag3}-warp"
    _add \
      "{name: \"${NODE_NAME} ${_tag3w}\", type: vless, server: ${SERVER}, port: ${SERVER_PORT_NOW}, uuid: ${UUID}, udp: true, tls: true, servername: ${ARGO_DOMAIN}, skip-cert-verify: false, network: ws, ws-opts: {path: \"/${WS_PATH}-vl-warp\", headers: {Host: ${ARGO_DOMAIN}}, \"max_early_data\":2560, \"early_data_header_name\":\"Sec-WebSocket-Protocol\"} }" \
      "vless://${UUID}@${SERVER}:${SERVER_PORT_NOW}?encryption=none&security=tls&type=ws&host=${ARGO_DOMAIN}&path=/${WS_PATH}-vl-warp?ed=2560&sni=${ARGO_DOMAIN}#${NODE_NAME// /%20}%20${_tag3w}" \
      "vless://${UUID}@${SERVER}:${SERVER_PORT_NOW}?encryption=none&security=tls&sni=${ARGO_DOMAIN}&type=ws&host=${ARGO_DOMAIN}&path=%2F${WS_PATH}-vl-warp%3Fed%3D2560#${NODE_NAME// /%20}%20${_tag3w}" \
      "{ \"type\":\"vless\", \"tag\":\"${NODE_NAME} ${_tag3w}\", \"server\":\"${SERVER}\", \"server_port\":${SERVER_PORT_NOW}, \"uuid\":\"${UUID}\", \"tls\": { \"enabled\":true, \"server_name\":\"${ARGO_DOMAIN}\", \"utls\": { \"enabled\":true, \"fingerprint\":\"chrome\" } }, \"transport\": { \"type\":\"ws\", \"path\":\"/${WS_PATH}-vl-warp\", \"headers\": { \"Host\": \"${ARGO_DOMAIN}\" }, \"max_early_data\":2560, \"early_data_header_name\":\"Sec-WebSocket-Protocol\" } }" \
      "vless://${UUID}@${SERVER}:${SERVER_PORT_NOW}?encryption=none&security=tls&sni=${ARGO_DOMAIN}&alpn&fp=chrome&type=ws&host=${ARGO_DOMAIN}&path=/${WS_PATH}-vl-warp&max_early_data=2560&early_data_header_name=Sec-WebSocket-Protocol&packetEncoding=xudp#${NODE_NAME// /%20}%20${_tag3w}" \
      "${NODE_NAME} ${_tag3w}"
  fi

  # vmess-ws
  if grep -q 'vmess-ws' <<< "$PROTOS_NOW"; then
    local _tag4="${NODE_TAG[4]}"
    _add \
      "{name: \"${NODE_NAME} ${_tag4}\", type: vmess, server: ${SERVER}, port: ${SERVER_PORT_NOW}, uuid: ${UUID}, udp: true, alterId: 0, cipher: none, tls: true, servername: ${ARGO_DOMAIN}, skip-cert-verify: false, network: ws, ws-opts: {path: \"/${WS_PATH}-vm\", headers: {Host: ${ARGO_DOMAIN}}, \"max_early_data\":2560, \"early_data_header_name\":\"Sec-WebSocket-Protocol\"}}" \
      "vmess://$(echo -n "none:${UUID}@${SERVER}:${SERVER_PORT_NOW}" | base64 -w0)?remarks=${NODE_NAME// /%20}%20${_tag4}&obfsParam=${ARGO_DOMAIN}&path=/${WS_PATH}-vm?ed=2560&obfs=websocket&tls=1&peer=${ARGO_DOMAIN}&alterId=0" \
      "vmess://$(echo -n "{ \"v\": \"2\", \"ps\": \"${NODE_NAME} ${_tag4}\", \"add\": \"${SERVER}\", \"port\": \"443\", \"id\": \"${UUID}\", \"aid\": \"0\", \"scy\": \"none\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"${ARGO_DOMAIN}\", \"path\": \"/${WS_PATH}-vm?ed=2560\", \"tls\": \"tls\", \"sni\": \"${ARGO_DOMAIN}\", \"alpn\": \"\" }" | base64 -w0)" \
      "{ \"type\":\"vmess\", \"tag\":\"${NODE_NAME} ${_tag4}\", \"server\":\"${SERVER}\", \"server_port\":${SERVER_PORT_NOW}, \"uuid\":\"${UUID}\", \"tls\": { \"enabled\":true, \"server_name\":\"${ARGO_DOMAIN}\", \"utls\": { \"enabled\":true, \"fingerprint\":\"chrome\" } }, \"transport\": { \"type\":\"ws\", \"path\":\"/${WS_PATH}-vm\", \"headers\": { \"Host\": \"${ARGO_DOMAIN}\" }, \"max_early_data\":2560, \"early_data_header_name\":\"Sec-WebSocket-Protocol\" } }" \
      "vmess://${UUID}@${SERVER}:${SERVER_PORT_NOW}?encryption=none&security=tls&sni=${ARGO_DOMAIN}&type=ws&host=${ARGO_DOMAIN}&path=/${WS_PATH}-vm&max_early_data=2560&early_data_header_name=Sec-WebSocket-Protocol#${NODE_NAME// /%20}%20${_tag4}" \
      "${NODE_NAME} ${_tag4}"
    local _tag4w="${_tag4}-warp"
    _add \
      "{name: \"${NODE_NAME} ${_tag4w}\", type: vmess, server: ${SERVER}, port: ${SERVER_PORT_NOW}, uuid: ${UUID}, udp: true, alterId: 0, cipher: none, tls: true, servername: ${ARGO_DOMAIN}, skip-cert-verify: false, network: ws, ws-opts: {path: \"/${WS_PATH}-vm-warp\", headers: {Host: ${ARGO_DOMAIN}}, \"max_early_data\":2560, \"early_data_header_name\":\"Sec-WebSocket-Protocol\"}}" \
      "vmess://$(echo -n "none:${UUID}@${SERVER}:${SERVER_PORT_NOW}" | base64 -w0)?remarks=${NODE_NAME// /%20}%20${_tag4w}&obfsParam=${ARGO_DOMAIN}&path=/${WS_PATH}-vm-warp?ed=2560&obfs=websocket&tls=1&peer=${ARGO_DOMAIN}&alterId=0" \
      "vmess://$(echo -n "{ \"v\": \"2\", \"ps\": \"${NODE_NAME} ${_tag4w}\", \"add\": \"${SERVER}\", \"port\": \"443\", \"id\": \"${UUID}\", \"aid\": \"0\", \"scy\": \"none\", \"net\": \"ws\", \"type\": \"none\", \"host\": \"${ARGO_DOMAIN}\", \"path\": \"/${WS_PATH}-vm-warp?ed=2560\", \"tls\": \"tls\", \"sni\": \"${ARGO_DOMAIN}\", \"alpn\": \"\" }" | base64 -w0)" \
      "{ \"type\":\"vmess\", \"tag\":\"${NODE_NAME} ${_tag4w}\", \"server\":\"${SERVER}\", \"server_port\":${SERVER_PORT_NOW}, \"uuid\":\"${UUID}\", \"tls\": { \"enabled\":true, \"server_name\":\"${ARGO_DOMAIN}\", \"utls\": { \"enabled\":true, \"fingerprint\":\"chrome\" } }, \"transport\": { \"type\":\"ws\", \"path\":\"/${WS_PATH}-vm-warp\", \"headers\": { \"Host\": \"${ARGO_DOMAIN}\" }, \"max_early_data\":2560, \"early_data_header_name\":\"Sec-WebSocket-Protocol\" } }" \
      "vmess://${UUID}@${SERVER}:${SERVER_PORT_NOW}?encryption=none&security=tls&sni=${ARGO_DOMAIN}&type=ws&host=${ARGO_DOMAIN}&path=/${WS_PATH}-vm-warp&max_early_data=2560&early_data_header_name=Sec-WebSocket-Protocol#${NODE_NAME// /%20}%20${_tag4w}" \
      "${NODE_NAME} ${_tag4w}"
  fi

  # trojan-ws
  if grep -q 'trojan-ws' <<< "$PROTOS_NOW"; then
    local _tag5="${NODE_TAG[5]}"
    _add \
      "{name: \"${NODE_NAME} ${_tag5}\", type: trojan, server: ${SERVER}, port: ${SERVER_PORT_NOW}, password: ${UUID}, udp: true, tls: true, servername: ${ARGO_DOMAIN}, sni: ${ARGO_DOMAIN}, skip-cert-verify: false, network: ws, ws-opts: {path: \"/${WS_PATH}-tr\", headers: {Host: ${ARGO_DOMAIN}}, \"max_early_data\":2560, \"early_data_header_name\":\"Sec-WebSocket-Protocol\" } }" \
      "trojan://${UUID}@${SERVER}:${SERVER_PORT_NOW}?peer=${ARGO_DOMAIN}&plugin=obfs-local;obfs=websocket;obfs-host=${ARGO_DOMAIN};obfs-uri=/${WS_PATH}-tr?ed=2560#${NODE_NAME// /%20}%20${_tag5}" \
      "trojan://${UUID}@${SERVER}:${SERVER_PORT_NOW}?security=tls&sni=${ARGO_DOMAIN}&fp=chrome&insecure=0&allowInsecure=0&type=ws&host=${ARGO_DOMAIN}&path=/${WS_PATH}-tr?ed%3D2560#${NODE_NAME// /%20}%20${_tag5}" \
      "{ \"type\":\"trojan\", \"tag\":\"${NODE_NAME} ${_tag5}\", \"server\": \"${SERVER}\", \"server_port\": ${SERVER_PORT_NOW}, \"password\": \"${UUID}\", \"tls\": { \"enabled\":true, \"server_name\":\"${ARGO_DOMAIN}\", \"utls\": { \"enabled\":true, \"fingerprint\":\"chrome\" } }, \"transport\": { \"type\":\"ws\", \"path\":\"/${WS_PATH}-tr\", \"headers\": { \"Host\": \"${ARGO_DOMAIN}\" }, \"max_early_data\":2560, \"early_data_header_name\":\"Sec-WebSocket-Protocol\" } }" \
      "trojan://${UUID}@${SERVER}:${SERVER_PORT_NOW}?security=tls&sni=${ARGO_DOMAIN}&alpn&fp=chrome&type=ws&host=${ARGO_DOMAIN}&path=/${WS_PATH}-tr#${NODE_NAME// /%20}%20${_tag5}" \
      "${NODE_NAME} ${_tag5}"
    local _tag5w="${_tag5}-warp"
    _add \
      "{name: \"${NODE_NAME} ${_tag5w}\", type: trojan, server: ${SERVER}, port: ${SERVER_PORT_NOW}, password: ${UUID}, udp: true, tls: true, servername: ${ARGO_DOMAIN}, sni: ${ARGO_DOMAIN}, skip-cert-verify: false, network: ws, ws-opts: {path: \"/${WS_PATH}-tr-warp\", headers: {Host: ${ARGO_DOMAIN}}, \"max_early_data\":2560, \"early_data_header_name\":\"Sec-WebSocket-Protocol\" } }" \
      "trojan://${UUID}@${SERVER}:${SERVER_PORT_NOW}?peer=${ARGO_DOMAIN}&plugin=obfs-local;obfs=websocket;obfs-host=${ARGO_DOMAIN};obfs-uri=/${WS_PATH}-tr-warp?ed=2560#${NODE_NAME// /%20}%20${_tag5w}" \
      "trojan://${UUID}@${SERVER}:${SERVER_PORT_NOW}?security=tls&sni=${ARGO_DOMAIN}&fp=chrome&insecure=0&allowInsecure=0&type=ws&host=${ARGO_DOMAIN}&path=/${WS_PATH}-tr-warp?ed%3D2560#${NODE_NAME// /%20}%20${_tag5w}" \
      "{ \"type\":\"trojan\", \"tag\":\"${NODE_NAME} ${_tag5w}\", \"server\": \"${SERVER}\", \"server_port\": ${SERVER_PORT_NOW}, \"password\": \"${UUID}\", \"tls\": { \"enabled\":true, \"server_name\":\"${ARGO_DOMAIN}\", \"utls\": { \"enabled\":true, \"fingerprint\":\"chrome\" } }, \"transport\": { \"type\":\"ws\", \"path\":\"/${WS_PATH}-tr-warp\", \"headers\": { \"Host\": \"${ARGO_DOMAIN}\" }, \"max_early_data\":2560, \"early_data_header_name\":\"Sec-WebSocket-Protocol\" } }" \
      "trojan://${UUID}@${SERVER}:${SERVER_PORT_NOW}?security=tls&sni=${ARGO_DOMAIN}&alpn&fp=chrome&type=ws&host=${ARGO_DOMAIN}&path=/${WS_PATH}-tr-warp#${NODE_NAME// /%20}%20${_tag5w}" \
      "${NODE_NAME} ${_tag5w}"
  fi

  # ss-ws
  if grep -qw 'ss-ws' <<< "$PROTOS_NOW"; then
    local _tag6="${NODE_TAG[6]}"
    _add \
      "{name: \"${NODE_NAME} ${_tag6}\", type: ss, server: ${SERVER}, port: ${SERVER_PORT_NOW}, cipher: ${SS_WS_METHOD}, password: ${UUID}, udp: true, plugin: v2ray-plugin, plugin-opts: { mode: websocket, host: ${ARGO_DOMAIN}, path: \"/${WS_PATH}-sh\", tls: true, servername: ${ARGO_DOMAIN}, skip-cert-verify: false, mux: false } }" \
      "ss://$(echo -n "${SS_WS_METHOD}:${UUID}@${SERVER}:${SERVER_PORT_NOW}" | base64 -w0)?uot=2&v2ray-plugin=$(echo -n "{\"peer\":\"${ARGO_DOMAIN}\",\"mux\":false,\"path\":\"\\/${WS_PATH}-sh\",\"host\":\"${ARGO_DOMAIN}\",\"mode\":\"websocket\",\"tls\":true}" | base64 -w0)#${NODE_NAME// /%20}%20${_tag6}" \
      "v2rayn://shadowsocks/$(echo -n "{\"ConfigType\":3,\"ConfigVersion\":4,\"Remarks\":\"${NODE_NAME} ${_tag6}\",\"Address\":\"${SERVER}\",\"Port\":${SERVER_PORT_NOW},\"Password\":\"${UUID}\",\"Network\":\"ws\",\"StreamSecurity\":\"tls\",\"AllowInsecure\":\"false\",\"Sni\":\"${ARGO_DOMAIN}\",\"Fingerprint\":\"chrome\",\"AlterId\":0,\"ProtoExtraObj\":{\"SsMethod\":\"${SS_WS_METHOD}\"},\"TransportExtraObj\":{\"Host\":\"${ARGO_DOMAIN}\",\"Path\":\"/${WS_PATH}-sh\"}}" | base64 -w0 | tr '+/' '-_' | tr -d '=')" \
      "{ \"type\": \"shadowsocks\", \"tag\": \"${NODE_NAME} ${_tag6}\", \"server\": \"${SERVER}\", \"server_port\": ${SERVER_PORT_NOW}, \"method\": \"${SS_WS_METHOD}\", \"password\": \"${UUID}\", \"udp_over_tcp\": {\"enabled\": true,\"version\": 2}, \"plugin\": \"v2ray-plugin\", \"plugin_opts\": \"mode=websocket;host=${ARGO_DOMAIN};path=/${WS_PATH}-sh;tls=true;servername=${ARGO_DOMAIN};skip-cert-verify=false;mux=0\"}" \
      "ss://$(echo -n "${SS_WS_METHOD}:${UUID}" | base64 -w0)@${SERVER}:${SERVER_PORT_NOW}?plugin=v2ray-plugin%3Bmode%3Dwebsocket%3Bhost%3D${ARGO_DOMAIN}%3Bpath%3D%2F${WS_PATH}-sh%3Btls%3Dtrue%3Bservername%3D${ARGO_DOMAIN}%3Bskip-cert-verify%3Dfalse%3Bmux%3D0&uot=1#${NODE_NAME// /%20}%20${_tag6}" \
      "${NODE_NAME} ${_tag6}"
    local _tag6w="${_tag6}-warp"
    _add \
      "{name: \"${NODE_NAME} ${_tag6w}\", type: ss, server: ${SERVER}, port: ${SERVER_PORT_NOW}, cipher: ${SS_WS_METHOD}, password: ${UUID}, udp: true, plugin: v2ray-plugin, plugin-opts: { mode: websocket, host: ${ARGO_DOMAIN}, path: \"/${WS_PATH}-sh-warp\", tls: true, servername: ${ARGO_DOMAIN}, skip-cert-verify: false, mux: false } }" \
      "ss://$(echo -n "${SS_WS_METHOD}:${UUID}@${SERVER}:${SERVER_PORT_NOW}" | base64 -w0)?uot=2&v2ray-plugin=$(echo -n "{\"peer\":\"${ARGO_DOMAIN}\",\"mux\":false,\"path\":\"\\/${WS_PATH}-sh-warp\",\"host\":\"${ARGO_DOMAIN}\",\"mode\":\"websocket\",\"tls\":true}" | base64 -w0)#${NODE_NAME// /%20}%20${_tag6w}" \
      "v2rayn://shadowsocks/$(echo -n "{\"ConfigType\":3,\"ConfigVersion\":4,\"Remarks\":\"${NODE_NAME} ${_tag6w}\",\"Address\":\"${SERVER}\",\"Port\":${SERVER_PORT_NOW},\"Password\":\"${UUID}\",\"Network\":\"ws\",\"StreamSecurity\":\"tls\",\"AllowInsecure\":\"false\",\"Sni\":\"${ARGO_DOMAIN}\",\"Fingerprint\":\"chrome\",\"AlterId\":0,\"ProtoExtraObj\":{\"SsMethod\":\"${SS_WS_METHOD}\"},\"TransportExtraObj\":{\"Host\":\"${ARGO_DOMAIN}\",\"Path\":\"/${WS_PATH}-sh-warp\"}}" | base64 -w0 | tr '+/' '-_' | tr -d '=')" \
      "{ \"type\": \"shadowsocks\", \"tag\": \"${NODE_NAME} ${_tag6w}\", \"server\": \"${SERVER}\", \"server_port\": ${SERVER_PORT_NOW}, \"method\": \"${SS_WS_METHOD}\", \"password\": \"${UUID}\", \"udp_over_tcp\": {\"enabled\": true,\"version\": 2}, \"plugin\": \"v2ray-plugin\", \"plugin_opts\": \"mode=websocket;host=${ARGO_DOMAIN};path=/${WS_PATH}-sh-warp;tls=true;servername=${ARGO_DOMAIN};skip-cert-verify=false;mux=0\"}" \
      "ss://$(echo -n "${SS_WS_METHOD}:${UUID}" | base64 -w0)@${SERVER}:${SERVER_PORT_NOW}?plugin=v2ray-plugin%3Bmode%3Dwebsocket%3Bhost%3D${ARGO_DOMAIN}%3Bpath%3D%2F${WS_PATH}-sh-warp%3Btls%3Dtrue%3Bservername%3D${ARGO_DOMAIN}%3Bskip-cert-verify%3Dfalse%3Bmux%3D0&uot=1#${NODE_NAME// /%20}%20${_tag6w}" \
      "${NODE_NAME} ${_tag6w}"
  fi

  # xhttp-h1.1-cdn（固定隧道下输出，使用 HTTP/1.1）
  if grep -q 'xhttp-h1.1-cdn' <<< "$PROTOS_NOW" && ! grep -q 'trycloudflare\.com$' <<< "${ARGO_DOMAIN}"; then
    local _tag7="${NODE_TAG[7]}"
    _add \
      "{name: \"${NODE_NAME} ${_tag7}\", type: vless, server: ${SERVER}, port: ${SERVER_PORT_NOW}, uuid: ${UUID}, udp: true, tls: true, network: xhttp, alpn: [h2,http/1.1], servername: ${ARGO_DOMAIN}, client-fingerprint: chrome, encryption: \"\", xhttp-opts: {path: \"/${WS_PATH}-xh\", host: ${ARGO_DOMAIN}, mode: auto} }" \
      "vless://$(echo -n ":${UUID}@${SERVER}:${SERVER_PORT_NOW}" | base64 -w0)?path=/${WS_PATH}-xh&remarks=${NODE_NAME// /%20}%20${_tag7}&obfsParam=%7B%22Host%22:%22${ARGO_DOMAIN}%22%7D&obfs=xhttp&tls=1&peer=${ARGO_DOMAIN}&alpn=h2,http/1.1&h2=1&mode=auto" \
      "vless://${UUID}@${SERVER}:${SERVER_PORT_NOW}?encryption=none&security=tls&sni=${ARGO_DOMAIN}&fp=chrome&alpn=h2%2Chttp%2F1.1&type=xhttp&host=${ARGO_DOMAIN}&path=%2F${WS_PATH}-xh&mode=auto#${NODE_NAME// /%20}%20${_tag7}" \
      "" \
      "vless://${UUID}@${SERVER}:${SERVER_PORT_NOW}?encryption=none&security=tls&sni=${ARGO_DOMAIN}&fp=chrome&alpn=h2%2Chttp%2F1.1&type=xhttp&host=${ARGO_DOMAIN}&path=%2F${WS_PATH}-xh&mode=auto#${NODE_NAME// /%20}%20${_tag7}" \
      ""
    local _tag7w="${_tag7}-warp"
    _add \
      "{name: \"${NODE_NAME} ${_tag7w}\", type: vless, server: ${SERVER}, port: ${SERVER_PORT_NOW}, uuid: ${UUID}, udp: true, tls: true, network: xhttp, alpn: [h2,http/1.1], servername: ${ARGO_DOMAIN}, client-fingerprint: chrome, encryption: \"\", xhttp-opts: {path: \"/${WS_PATH}-xh-warp\", host: ${ARGO_DOMAIN}, mode: auto} }" \
      "vless://$(echo -n ":${UUID}@${SERVER}:${SERVER_PORT_NOW}" | base64 -w0)?path=/${WS_PATH}-xh-warp&remarks=${NODE_NAME// /%20}%20${_tag7w}&obfsParam=%7B%22Host%22:%22${ARGO_DOMAIN}%22%7D&obfs=xhttp&tls=1&peer=${ARGO_DOMAIN}&alpn=h2,http/1.1&h2=1&mode=auto" \
      "vless://${UUID}@${SERVER}:${SERVER_PORT_NOW}?encryption=none&security=tls&sni=${ARGO_DOMAIN}&fp=chrome&alpn=h2%2Chttp%2F1.1&type=xhttp&host=${ARGO_DOMAIN}&path=%2F${WS_PATH}-xh-warp&mode=auto#${NODE_NAME// /%20}%20${_tag7w}" \
      "" \
      "vless://${UUID}@${SERVER}:${SERVER_PORT_NOW}?encryption=none&security=tls&sni=${ARGO_DOMAIN}&fp=chrome&alpn=h2%2Chttp%2F1.1&type=xhttp&host=${ARGO_DOMAIN}&path=%2F${WS_PATH}-xh-warp&mode=auto#${NODE_NAME// /%20}%20${_tag7w}" \
      ""
  fi

  # xhttp-h3-direct
  if grep -q 'xhttp-h3-direct' <<< "$PROTOS_NOW"; then
    local _tag8="${NODE_TAG[8]}"
    _add \
      "{name: \"${NODE_NAME} ${_tag8}\", type: vless, server: ${SERVER_IP}, port: ${XHTTP_PORT}, uuid: ${UUID}, udp: true, tls: true, network: xhttp, alpn: [h3], servername: ${CERT_SNI}, client-fingerprint: chrome, skip-cert-verify: false, fingerprint: ${FP_SHA256}, xhttp-opts: {path: \"/${WS_PATH}-xh3\", mode: stream-up} }" \
      "vless://$(echo -n \"auto:${UUID}@${SERVER_IP_1}:${XHTTP_PORT}\" | base64 -w0)?path=/${WS_PATH}-xh3&remarks=${NODE_NAME// /%20}%20${_tag8}&obfs=xhttp&tls=1&peer=${CERT_SNI}&alpn=h3&mode=stream-up&hpkp=${FP_SHA256}" \
      "v2rayn://vless/$(echo -n "{\"ConfigType\":5,\"ConfigVersion\":4,\"Remarks\":\"${NODE_NAME} ${_tag8}\",\"Address\":\"${SERVER_IP}\",\"Port\":${XHTTP_PORT},\"Password\":\"${UUID}\",\"Network\":\"xhttp\",\"StreamSecurity\":\"tls\",\"AllowInsecure\":\"false\",\"Sni\":\"${CERT_SNI}\",\"Alpn\":\"h3\",\"Fingerprint\":\"chrome\",\"Cert\":\"${CERT_URL_2}\",\"TransportExtraObj\":{\"Path\":\"/${WS_PATH}-xh3\",\"XhttpMode\":\"stream-up\"}}" | base64 -w0 | tr '+/' '-_' | tr -d '=')" \
      "" \
      "vless://${UUID}@${SERVER_IP_1}:${XHTTP_PORT}?encryption=none&security=tls&sni=${CERT_SNI}&fp=chrome&alpn=h3&pcs=${FP_SHA256//:/}&type=xhttp&path=%2F${WS_PATH}-xh3&mode=stream-up#${NODE_NAME// /%20}%20${_tag8}" \
      ""
    if [ -n "$XHTTP_WARP_PORT" ]; then
      local _tag8w="${_tag8}-warp"
      _add \
        "{name: \"${NODE_NAME} ${_tag8w}\", type: vless, server: ${SERVER_IP}, port: ${XHTTP_WARP_PORT}, uuid: ${UUID}, udp: true, tls: true, network: xhttp, alpn: [h3], servername: ${CERT_SNI}, client-fingerprint: chrome, skip-cert-verify: false, fingerprint: ${FP_SHA256}, xhttp-opts: {path: \"/${WS_PATH}-xh3-warp\", mode: stream-up} }" \
        "vless://$(echo -n \"auto:${UUID}@${SERVER_IP_1}:${XHTTP_WARP_PORT}\" | base64 -w0)?path=/${WS_PATH}-xh3-warp&remarks=${NODE_NAME// /%20}%20${_tag8w}&obfs=xhttp&tls=1&peer=${CERT_SNI}&alpn=h3&mode=stream-up&hpkp=${FP_SHA256}" \
        "v2rayn://vless/$(echo -n "{\"ConfigType\":5,\"ConfigVersion\":4,\"Remarks\":\"${NODE_NAME} ${_tag8w}\",\"Address\":\"${SERVER_IP}\",\"Port\":${XHTTP_WARP_PORT},\"Password\":\"${UUID}\",\"Network\":\"xhttp\",\"StreamSecurity\":\"tls\",\"AllowInsecure\":\"false\",\"Sni\":\"${CERT_SNI}\",\"Alpn\":\"h3\",\"Fingerprint\":\"chrome\",\"Cert\":\"${CERT_URL_2}\",\"TransportExtraObj\":{\"Path\":\"/${WS_PATH}-xh3-warp\",\"XhttpMode\":\"stream-up\"}}" | base64 -w0 | tr '+/' '-_' | tr -d '=')" \
        "" \
        "vless://${UUID}@${SERVER_IP_1}:${XHTTP_WARP_PORT}?encryption=none&security=tls&sni=${CERT_SNI}&fp=chrome&alpn=h3&pcs=${FP_SHA256//:/}&type=xhttp&path=%2F${WS_PATH}-xh3-warp&mode=stream-up#${NODE_NAME// /%20}%20${_tag8w}" \
        ""
    fi
  fi

  # trojan-direct
  if grep -q 'trojan-direct' <<< "$PROTOS_NOW"; then
    local _tag9="${NODE_TAG[9]}"
    _add \
      "{name: \"${NODE_NAME} ${_tag9}\", type: trojan, server: ${SERVER_IP}, port: ${TROJAN_PORT}, password: ${UUID}, udp: true, tls: true, sni: ${CERT_SNI}, servername: ${CERT_SNI}, skip-cert-verify: false, fingerprint: ${FP_SHA256} }" \
      "trojan://${UUID}@${SERVER_IP_1}:${TROJAN_PORT}?peer=${CERT_SNI}&tls=1&allowInsecure=0&sni=${CERT_SNI}&hpkp=${FP_SHA256}#${NODE_NAME// /%20}%20${_tag9}" \
      "v2rayn://trojan/$(echo -n "{\"ConfigType\":6,\"ConfigVersion\":4,\"Remarks\":\"${NODE_NAME} ${_tag9}\",\"Address\":\"${SERVER_IP}\",\"Port\":${TROJAN_PORT},\"Password\":\"${UUID}\",\"Network\":\"raw\",\"StreamSecurity\":\"tls\",\"AllowInsecure\":\"false\",\"Sni\":\"${CERT_SNI}\",\"Fingerprint\":\"chrome\",\"Cert\":\"${CERT_URL_2}\"}" | base64 -w0 | tr '+/' '-_' | tr -d '=')" \
      "{ \"type\":\"trojan\", \"tag\":\"${NODE_NAME} ${_tag9}\", \"server\": \"${SERVER_IP}\", \"server_port\": ${TROJAN_PORT}, \"password\": \"${UUID}\", \"tls\": { \"enabled\": true, \"server_name\": \"${CERT_SNI}\", \"certificate_public_key_sha256\": [\"${FP_BASE64}\"] } }" \
      "trojan://${UUID}@${SERVER_IP_1}:${TROJAN_PORT}?security=tls&sni=${TLS_SERVER}&tls_certificate=${CERT_URL_1}&fp=chrome#${NODE_NAME// /%20}%20${_tag9}" \
      "${NODE_NAME} ${_tag9}"
    if [ -n "$TROJAN_WARP_PORT" ]; then
      local _tag9w="${_tag9}-warp"
      _add \
        "{name: \"${NODE_NAME} ${_tag9w}\", type: trojan, server: ${SERVER_IP}, port: ${TROJAN_WARP_PORT}, password: ${UUID}, udp: true, tls: true, sni: ${CERT_SNI}, servername: ${CERT_SNI}, skip-cert-verify: false, fingerprint: ${FP_SHA256} }" \
        "trojan://${UUID}@${SERVER_IP_1}:${TROJAN_WARP_PORT}?peer=${CERT_SNI}&tls=1&allowInsecure=0&sni=${CERT_SNI}&hpkp=${FP_SHA256}#${NODE_NAME// /%20}%20${_tag9w}" \
        "v2rayn://trojan/$(echo -n "{\"ConfigType\":6,\"ConfigVersion\":4,\"Remarks\":\"${NODE_NAME} ${_tag9w}\",\"Address\":\"${SERVER_IP}\",\"Port\":${TROJAN_WARP_PORT},\"Password\":\"${UUID}\",\"Network\":\"raw\",\"StreamSecurity\":\"tls\",\"AllowInsecure\":\"false\",\"Sni\":\"${CERT_SNI}\",\"Fingerprint\":\"chrome\",\"Cert\":\"${CERT_URL_2}\"}" | base64 -w0 | tr '+/' '-_' | tr -d '=')" \
        "{ \"type\":\"trojan\", \"tag\":\"${NODE_NAME} ${_tag9w}\", \"server\": \"${SERVER_IP}\", \"server_port\": ${TROJAN_WARP_PORT}, \"password\": \"${UUID}\", \"tls\": { \"enabled\": true, \"server_name\": \"${CERT_SNI}\", \"certificate_public_key_sha256\": [\"${FP_BASE64}\"] } }" \
        "trojan://${UUID}@${SERVER_IP_1}:${TROJAN_WARP_PORT}?security=tls&sni=${TLS_SERVER}&tls_certificate=${CERT_URL_1}&fp=chrome#${NODE_NAME// /%20}%20${_tag9w}" \
        "${NODE_NAME} ${_tag9w}"
    fi
  fi

  # ss2022-direct
  if grep -q 'ss2022-direct' <<< "$PROTOS_NOW"; then
    local _tag10="${NODE_TAG[10]}"
    _add \
      "{name: \"${NODE_NAME} ${_tag10}\", type: ss, server: ${SERVER_IP}, port: ${SS2022_PORT}, cipher: ${SS_DIRECT_METHOD}, password: ${SS2022_PASSWORD}, udp: true }" \
      "ss://$(echo -n "${SS_DIRECT_METHOD}:${SS2022_PASSWORD}@${SERVER_IP_1}:${SS2022_PORT}" | base64 -w0)#$(echo -n "${NODE_NAME# }" | sed 's/ /%20/g')%20${_tag10}" \
      "ss://$(echo -n "${SS_DIRECT_METHOD}:${SS2022_PASSWORD}" | base64 -w0)@${SERVER_IP_1}:${SS2022_PORT}#${NODE_NAME// /%20}%20${_tag10}" \
      "{ \"type\": \"shadowsocks\", \"tag\": \"${NODE_NAME} ${_tag10}\", \"server\": \"${SERVER_IP}\", \"server_port\": ${SS2022_PORT}, \"method\": \"${SS_DIRECT_METHOD}\", \"password\": \"${SS2022_PASSWORD}\" }" \
      "ss://${SS_DIRECT_METHOD}:${SS2022_PASSWORD}@${SERVER_IP_1}:${SS2022_PORT}#${NODE_NAME// /%20}%20${_tag10}" \
      "${NODE_NAME} ${_tag10}"
    if [ -n "$SS2022_WARP_PORT" ]; then
      local _tag10w="${_tag10}-warp"
      _add \
        "{name: \"${NODE_NAME} ${_tag10w}\", type: ss, server: ${SERVER_IP}, port: ${SS2022_WARP_PORT}, cipher: ${SS_DIRECT_METHOD}, password: ${SS2022_PASSWORD}, udp: true }" \
        "ss://$(echo -n "${SS_DIRECT_METHOD}:${SS2022_PASSWORD}@${SERVER_IP_1}:${SS2022_WARP_PORT}" | base64 -w0)#$(echo -n "${NODE_NAME# }" | sed 's/ /%20/g')%20${_tag10w}" \
        "ss://$(echo -n "${SS_DIRECT_METHOD}:${SS2022_PASSWORD}" | base64 -w0)@${SERVER_IP_1}:${SS2022_WARP_PORT}#${NODE_NAME// /%20}%20${_tag10w}" \
        "{ \"type\": \"shadowsocks\", \"tag\": \"${NODE_NAME} ${_tag10w}\", \"server\": \"${SERVER_IP}\", \"server_port\": ${SS2022_WARP_PORT}, \"method\": \"${SS_DIRECT_METHOD}\", \"password\": \"${SS2022_PASSWORD}\" }" \
        "ss://${SS_DIRECT_METHOD}:${SS2022_PASSWORD}@${SERVER_IP_1}:${SS2022_WARP_PORT}#${NODE_NAME// /%20}%20${_tag10w}" \
        "${NODE_NAME} ${_tag10w}"
    fi
  fi

  # socks5-direct
  if grep -q 'socks5-direct' <<< "$PROTOS_NOW"; then
    local _tag11="${NODE_TAG[11]}"
    _add \
      "{name: \"${NODE_NAME} ${_tag11}\", type: socks5, server: ${SERVER_IP}, port: ${SOCKS5_PORT}, username: ${SOCKS5_USER}, password: ${UUID}, udp: true }" \
      "socks5://${SOCKS5_USER}:${UUID}@${SERVER_IP_1}:${SOCKS5_PORT}#${NODE_NAME// /%20}%20${_tag11}" \
      "socks://${SOCKS5_USER}:${UUID}@${SERVER_IP_1}:${SOCKS5_PORT}#${NODE_NAME// /%20}%20${_tag11}" \
      "{ \"type\": \"socks\", \"tag\": \"${NODE_NAME} ${_tag11}\", \"server\": \"${SERVER_IP}\", \"server_port\": ${SOCKS5_PORT}, \"version\": \"5\", \"username\": \"${SOCKS5_USER}\", \"password\": \"${UUID}\" }" \
      "socks://${SOCKS5_USER}:${UUID}@${SERVER_IP_1}:${SOCKS5_PORT}#${NODE_NAME// /%20}%20${_tag11}" \
      "${NODE_NAME} ${_tag11}"
    if [ -n "$SOCKS5_WARP_PORT" ]; then
      local _tag11w="${_tag11}-warp"
      _add \
        "{name: \"${NODE_NAME} ${_tag11w}\", type: socks5, server: ${SERVER_IP}, port: ${SOCKS5_WARP_PORT}, username: ${SOCKS5_USER}, password: ${UUID}, udp: true }" \
        "socks5://${SOCKS5_USER}:${UUID}@${SERVER_IP_1}:${SOCKS5_WARP_PORT}#${NODE_NAME// /%20}%20${_tag11w}" \
        "socks://${SOCKS5_USER}:${UUID}@${SERVER_IP_1}:${SOCKS5_WARP_PORT}#${NODE_NAME// /%20}%20${_tag11w}" \
        "{ \"type\": \"socks\", \"tag\": \"${NODE_NAME} ${_tag11w}\", \"server\": \"${SERVER_IP}\", \"server_port\": ${SOCKS5_WARP_PORT}, \"version\": \"5\", \"username\": \"${SOCKS5_USER}\", \"password\": \"${UUID}\" }" \
        "socks://${SOCKS5_USER}:${UUID}@${SERVER_IP_1}:${SOCKS5_WARP_PORT}#${NODE_NAME// /%20}%20${_tag11w}" \
        "${NODE_NAME} ${_tag11w}"
    fi
  fi

  # 写入订阅文件
  echo -e "$CLASH" > $WORK_DIR/subscribe/proxies
  wget --no-check-certificate -qO- --tries=3 --timeout=2 ${SUBSCRIBE_TEMPLATE}/clash | sed "s#NODE_NAME#${NODE_NAME}#g; s#PROXY_PROVIDERS_URL#http://${ARGO_DOMAIN}/${UUID}/proxies#" > $WORK_DIR/subscribe/clash
  echo -n "$SHADOWROCKET_SUBSCRIBE" | sed -E '/^[ ]*#|^--/d' | sed '/^$/d' | base64 -w0 > $WORK_DIR/subscribe/shadowrocket
  echo -n "$V2RAYN_SUBSCRIBE" | sed -E '/^[ ]*#|^--/d' | sed '/^$/d' | base64 -w0 > $WORK_DIR/subscribe/v2rayn
  echo -n "$THRONE_SUBSCRIBE" | sed -E '/^[ ]*#|^--/d' | sed '/^$/d' | base64 -w0 > $WORK_DIR/subscribe/throne

  # sing-box 订阅：纯 xhttp 场景直接跳过；其余场景仅在确实生成了 sing-box outbound 时才处理
  local SINGBOX_DISPLAY='' SINGBOX_BLOCK='' SINGBOX_LINK_BLOCK=''
  if ! grep -Eq '^[[:space:]]*(xhttp-h1\.1-cdn|xhttp-h3-direct)[[:space:]]*$' <<< "$PROTOS_NOW" || grep -Eq '(^|[[:space:]])(reality-vision|hysteria2|reality-grpc|vless-ws|vmess-ws|trojan-ws|ss-ws|trojan-direct|ss2022-direct|socks5-direct)([[:space:]]|$)' <<< "$PROTOS_NOW"; then
    if [ -n "$SINGBOX_OUTBOUNDS" ]; then
    local SING_BOX_JSON=$(wget --no-check-certificate -qO- --tries=3 --timeout=2 ${SUBSCRIBE_TEMPLATE}/sing-box)
    echo "$SING_BOX_JSON" | sed "s#\"<OUTBOUND_REPLACE>\"#${SINGBOX_OUTBOUNDS}#; s#\"<NODE_REPLACE>\"#${SINGBOX_TAGS}#g" | $WORK_DIR/jq > $WORK_DIR/subscribe/sing-box
    SINGBOX_DISPLAY=$(echo "{ \"outbounds\":[ ${SINGBOX_OUTBOUNDS} ] }" | $WORK_DIR/jq 2>/dev/null)
    SINGBOX_BLOCK="*******************************************
┌────────────────┐
│                │
│    $(warning "Sing-box")    │
│                │
└────────────────┘
----------------------------

$(info "${SINGBOX_DISPLAY}")

$(hint "$(text 63)")"
    SINGBOX_LINK_BLOCK="

sing-box $(text 64):
${_SUB_SCHEME}://${ARGO_DOMAIN}/${UUID}/sing-box"
    else
      rm -f $WORK_DIR/subscribe/sing-box >/dev/null 2>&1 || true
    fi
  else
    rm -f $WORK_DIR/subscribe/sing-box >/dev/null 2>&1 || true
  fi

  # 显示用变量
  local CLASH_DISPLAY=$(echo -e "$CLASH" | sed '1d')

  check_system_info
  local ARGO_V=$($WORK_DIR/cloudflared -v | awk '{print $3}')
  local XRAY_V=$($WORK_DIR/xray version | awk 'NR==1 {print $2}')
  local NGINX_V=$(nginx -v 2>&1 | sed "s#.*/##")
  local SYS_INFO=" $(text 19):\n\t $(text 20): $SYS\n\t $(text 21): $(uname -r)\n\t $(text 22): $ARGO_ARCH\n\t $(text 23): $VIRT\n\t IPv4: $WAN4 $COUNTRY4 $ASNORG4\n\t IPv6: $WAN6 $COUNTRY6 $ASNORG6\n\t Argo: ${STATUS[0]}\t Version: ${ARGO_V}\t $(text 52): ${ARGO_MEM}\n\t Xray: ${STATUS[1]}\t Version: ${XRAY_V}\t $(text 52): ${XRAY_MEM}"
  [ "$IS_NGINX" = 'is_nginx' ] && SYS_INFO+="\n\t Nginx: ${STATUS[2]}\t Version: ${NGINX_V}\t $(text 52): ${NGINX_MEM}"

  EXPORT_LIST_FILE="*******************************************
┌────────────────┐
│                │
│     $(warning "V2rayN")     │
│                │
└────────────────┘
----------------------------
$(info "$(echo -e "${V2RAYN_DISPLAY}")")

*******************************************
┌────────────────┐
│                │
│  $(warning "Shadowrocket")  │
│                │
└────────────────┘
----------------------------

$(hint "$(echo -e "${SHADOWROCKET_DISPLAY}")")

*******************************************
┌────────────────┐
│                │
│  $(warning "Clash Verge")   │
│                │
└────────────────┘
----------------------------

$(info "${CLASH_DISPLAY}")

*******************************************
┌────────────────┐
│                │
│     $(warning "Throne")     │
│                │
└────────────────┘
----------------------------
$(hint "$(echo -e "${THRONE_DISPLAY}")")

${SINGBOX_BLOCK}

*******************************************

$(hint "Index:
${_SUB_SCHEME}://${ARGO_DOMAIN}/${UUID}/

QR code:
${_SUB_SCHEME}://${ARGO_DOMAIN}/${UUID}/qr

V2rayN $(text 64):
${_SUB_SCHEME}://${ARGO_DOMAIN}/${UUID}/v2rayn

Throne $(text 64):
${_SUB_SCHEME}://${ARGO_DOMAIN}/${UUID}/throne

Clash $(text 64):
${_SUB_SCHEME}://${ARGO_DOMAIN}/${UUID}/clash${SINGBOX_LINK_BLOCK}

Shadowrocket $(text 64):
${_SUB_SCHEME}://${ARGO_DOMAIN}/${UUID}/shadowrocket")

*******************************************

$(info " $(text 66):
${_SUB_SCHEME}://${ARGO_DOMAIN}/${UUID}/auto

 $(text 64) QRcode:
https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=${_SUB_SCHEME}://${ARGO_DOMAIN}/${UUID}/auto")

$($WORK_DIR/qrencode ${_SUB_SCHEME}://${ARGO_DOMAIN}/${UUID}/auto)
"

  echo "$EXPORT_LIST_FILE" > $WORK_DIR/list
  cat $WORK_DIR/list

  statistics_of_run-times get
}


# 增加或删除协议
change_protocols() {
  check_install
  [ "${STATUS[1]}" = "$(text 26)" ] && error "\n $(text 39) \n"

  check_system_ip

  local EXISTED_PROTOCOLS=() NOT_EXISTED_PROTOCOLS=()
  for tag in "${CURRENT_PROTOCOLS[@]}"; do
    for idx in "${!NODE_TAG[@]}"; do
      if [ "${NODE_TAG[$idx]}" = "$tag" ]; then
        local p_name="${PROTOCOL_LIST[$idx]}"
        [ "$idx" = '7' ] && p_name=$(text 101)
        EXISTED_PROTOCOLS+=("${p_name}")
        break
      fi
    done
  done
  for idx in "${!PROTOCOL_LIST[@]}"; do
    local found=false
    for tag in "${CURRENT_PROTOCOLS[@]}"; do
      [ "${NODE_TAG[$idx]}" = "$tag" ] && found=true && break
    done
    if ! $found; then
      is_protocol_selectable "$(asc $((idx + 98)))" || continue
      local p_name="${PROTOCOL_LIST[$idx]}"
      [ "$idx" = '7' ] && p_name=$(text 101)
      NOT_EXISTED_PROTOCOLS+=("${p_name}")
    fi
  done

  hint "\n $(text 88) (${#EXISTED_PROTOCOLS[@]})"
  for h in "${!EXISTED_PROTOCOLS[@]}"; do
    hint " $(printf "\\$(printf '%03o' $((h+97)))"). ${EXISTED_PROTOCOLS[h]}"
  done
  reading "\n $(text 89) " REMOVE_SELECT

  local REMOVE_PROTOCOLS=() KEEP_PROTOCOLS=()
  REMOVE_SELECT=$(echo "${REMOVE_SELECT,,}" | grep -o . | grep -E "^[a-z]$" | awk '!seen[$0]++' | tr -d '\n')
  for ((j=0; j<${#REMOVE_SELECT}; j++)); do
    local ch="${REMOVE_SELECT:$j:1}"
    local ridx=$(( $(printf "%d" "'$ch") - 97 ))
    [ $ridx -lt ${#EXISTED_PROTOCOLS[@]} ] && REMOVE_PROTOCOLS+=("${EXISTED_PROTOCOLS[$ridx]}")
  done
  for p in "${EXISTED_PROTOCOLS[@]}"; do
    local in_remove=false
    for r in "${REMOVE_PROTOCOLS[@]}"; do [ "$p" = "$r" ] && in_remove=true && break; done
    $in_remove || KEEP_PROTOCOLS+=("$p")
  done

  local ADD_PROTOCOLS=()
  if [ "${#NOT_EXISTED_PROTOCOLS[@]}" -gt 0 ]; then
    hint "\n $(text 90) (${#NOT_EXISTED_PROTOCOLS[@]})"
    for i in "${!NOT_EXISTED_PROTOCOLS[@]}"; do
      hint " $(printf "\\$(printf '%03o' $((i+97)))"). ${NOT_EXISTED_PROTOCOLS[i]}"
    done
    reading "\n $(text 91) " ADD_SELECT
    ADD_SELECT=$(echo "${ADD_SELECT,,}" | grep -o . | grep -E "^[a-z]$" | awk '!seen[$0]++' | tr -d '\n')
    for ((l=0; l<${#ADD_SELECT}; l++)); do
      local ch="${ADD_SELECT:$l:1}"
      local aidx=$(( $(printf "%d" "'$ch") - 97 ))
      [ $aidx -lt ${#NOT_EXISTED_PROTOCOLS[@]} ] && ADD_PROTOCOLS+=("${NOT_EXISTED_PROTOCOLS[$aidx]}")
    done
  fi

  local REINSTALL_PROTOCOLS=("${KEEP_PROTOCOLS[@]}" "${ADD_PROTOCOLS[@]}")
  [ "${#REINSTALL_PROTOCOLS[@]}" = 0 ] && error "\n $(text 94) \n"

  hint "\n $(text 92) (${#REINSTALL_PROTOCOLS[@]})"
  [ "${#KEEP_PROTOCOLS[@]}" -gt 0 ] && hint "\n $(text 96) (${#KEEP_PROTOCOLS[@]})"
  for r in "${!KEEP_PROTOCOLS[@]}"; do hint "  $((r+1)). ${KEEP_PROTOCOLS[r]}"; done
  [ "${#ADD_PROTOCOLS[@]}" -gt 0 ] && hint "\n $(text 97) (${#ADD_PROTOCOLS[@]})"
  for r in "${!ADD_PROTOCOLS[@]}"; do hint "  $((r+1)). ${ADD_PROTOCOLS[r]}"; done
  reading "\n $(text 93) " CONFIRM
  [ "${CONFIRM,,}" = 'n' ] && exit 0

  local REINSTALL_TAGS=() REMOVE_TAGS=() ADD_TAGS=()
  for idx in "${!NODE_TAG[@]}"; do
    local tag="${NODE_TAG[$idx]}"
    local pname="${PROTOCOL_LIST[$idx]}"
    for p in "${REINSTALL_PROTOCOLS[@]}"; do
      if [ "$p" = "$pname" ] || [ "$tag" = "${NODE_TAG[7]}" -a "$p" = "$(text 101)" ]; then
        REINSTALL_TAGS+=("$tag")
        break
      fi
    done
  done

  for pname in "${REMOVE_PROTOCOLS[@]}"; do
    for idx in "${!PROTOCOL_LIST[@]}"; do
      [[ "${PROTOCOL_LIST[$idx]}" = "$pname" || ( "$idx" = '7' && "$pname" = "$(text 101)" ) ]] && REMOVE_TAGS+=("${NODE_TAG[$idx]}") && break
    done
  done
  for pname in "${ADD_PROTOCOLS[@]}"; do
    for idx in "${!PROTOCOL_LIST[@]}"; do
      [[ "${PROTOCOL_LIST[$idx]}" = "$pname" || ( "$idx" = '7' && "$pname" = "$(text 101)" ) ]] && ADD_TAGS+=("${NODE_TAG[$idx]}") && break
    done
  done

  cmd_systemctl stop xray

  local _HAS_HY2_ADD=false _HAS_HY2_KEEP=false
  for t in "${ADD_TAGS[@]}"; do [ "$t" = 'hysteria2' ] && _HAS_HY2_ADD=true && break; done
  for t in "${REINSTALL_TAGS[@]}"; do [ "$t" = 'hysteria2' ] && _HAS_HY2_KEEP=true && break; done
  if $_HAS_HY2_ADD; then
    ssl_certificate "${TLS_SERVER}"
    # 先收集端口跳跃范围，再写 NAT 规则（原逻辑顺序颠倒，NAT 参数为空）
    unset IS_HOPPING PORT_HOPPING_RANGE PORT_HOPPING_START PORT_HOPPING_END
    input_hopping_port
  fi

  local _HAS_XHTTP_DIRECT_ADD=false
  for _t in "${ADD_TAGS[@]}"; do [ "$_t" = 'xhttp-h3-direct' ] && _HAS_XHTTP_DIRECT_ADD=true && break; done
  if $_HAS_XHTTP_DIRECT_ADD; then
    ssl_certificate "${TLS_SERVER}"
  fi

  local _HAS_TROJAN_DIRECT_ADD=false
  for _t in "${ADD_TAGS[@]}"; do [ "$_t" = 'trojan-direct' ] && _HAS_TROJAN_DIRECT_ADD=true && break; done
  if $_HAS_TROJAN_DIRECT_ADD; then
    ssl_certificate "${TLS_SERVER}"
  fi

  local _HAS_REALITY_ADD=false
  for _t in "${ADD_TAGS[@]}"; do [[ "$_t" =~ ^(reality-vision|reality-grpc)$ ]] && _HAS_REALITY_ADD=true && break; done
  if $_HAS_REALITY_ADD; then
    if [ -z "$REALITY_PRIVATE" ] && [ -s "$CUSTOM_FILE" ]; then
      local _pk_cp
      _pk_cp=$(awk -F= '/^privateKey=/{print $2}' "$CUSTOM_FILE")
      [[ -n "$_pk_cp" && "$_pk_cp" != '__KEY_UNSET__' ]] && REALITY_PRIVATE="$_pk_cp"
      [[ -n "$REALITY_PRIVATE" && "$REALITY_PRIVATE" != '__KEY_UNSET__' ]] && REALITY_PUBLIC=$(awk -F= '/^publicKey=/{print $2}' "$CUSTOM_FILE")
    fi
    [[ "$REALITY_PRIVATE" == '__KEY_UNSET__' ]] && REALITY_PRIVATE=''
    [[ "$REALITY_PUBLIC" == '__KEY_UNSET__' ]] && REALITY_PUBLIC=''
    if [ -z "$REALITY_PRIVATE" ]; then
      reading "\n $(text 98) " REALITY_PRIVATE
      if [ -z "$REALITY_PRIVATE" ]; then
        generate_reality_keypair
      else
        REALITY_PUBLIC=$($WORK_DIR/xray x25519 -i "$REALITY_PRIVATE" | awk '/Public/{print $NF}')
        if [ -z "$REALITY_PUBLIC" ]; then
          warning " $(text 99) "
          generate_reality_keypair
        fi
      fi
    fi
  fi

  for tag in "${REMOVE_TAGS[@]}"; do
    [ "$tag" = 'hysteria2' ] && del_port_hopping_nat
    if [ -x "$WORK_DIR/jq" ]; then
      grep -v '^//' $WORK_DIR/inbound.json > $TEMP_DIR/inbound_clean.json
      # 同时删除普通与 -warp 两套 inbound
      $WORK_DIR/jq "del(.inbounds[] | select((.tag | split(\" \")[-1]) == \"$tag\" or (.tag | split(\" \")[-1]) == \"${tag}-warp\"))" \
        $TEMP_DIR/inbound_clean.json > $TEMP_DIR/inbound_tmp.json \
      && mv $TEMP_DIR/inbound_tmp.json $WORK_DIR/inbound.json
    fi
  done

  local _SAVED_PRIVATE="$REALITY_PRIVATE" _SAVED_PUBLIC="$REALITY_PUBLIC"
  # 保存 HY2 端口跳跃状态，防止 fetch_nodes_value 内的 check_port_hopping_nat 清空
  local _SAVED_IS_HOPPING="$IS_HOPPING" _SAVED_HOP_START="$PORT_HOPPING_START" _SAVED_HOP_END="$PORT_HOPPING_END"
  fetch_nodes_value
  # 恢复端口跳跃状态（仅当新增 HY2 时有效）
  if $_HAS_HY2_ADD; then
    IS_HOPPING="$_SAVED_IS_HOPPING"
    PORT_HOPPING_START="$_SAVED_HOP_START"
    PORT_HOPPING_END="$_SAVED_HOP_END"
  fi
  [[ -n "$_SAVED_PRIVATE" && "$_SAVED_PRIVATE" != '__KEY_UNSET__' ]] && REALITY_PRIVATE="$_SAVED_PRIVATE"
  [[ -n "$_SAVED_PUBLIC" && "$_SAVED_PUBLIC" != '__KEY_UNSET__' ]] && REALITY_PUBLIC="$_SAVED_PUBLIC"
  [[ "$REALITY_PRIVATE" == '__KEY_UNSET__' ]] && REALITY_PRIVATE=''
  [[ "$REALITY_PUBLIC" == '__KEY_UNSET__' ]] && REALITY_PUBLIC=''
  [ -z "$UUID" ] && input_uuid

  local _JSON_CLEAN
  _JSON_CLEAN=$(grep -v '^//' $WORK_DIR/inbound.json 2>/dev/null)

  local _USED_PORTS=()
  for tag in "${REINSTALL_TAGS[@]}"; do
    local _EXIST_PORT _EXIST_WARP_PORT
    _EXIST_PORT=$(echo "$_JSON_CLEAN" | $WORK_DIR/jq -r "[.inbounds[] | select(.tag | split(\" \")[-1] == \"$tag\") | .port] | .[0] // empty" 2>/dev/null)
    _EXIST_WARP_PORT=$(echo "$_JSON_CLEAN" | $WORK_DIR/jq -r "[.inbounds[] | select(.tag | split(\" \")[-1] == \"${tag}-warp\") | .port] | .[0] // empty" 2>/dev/null)
    if [ -n "$_EXIST_PORT" ]; then
      _USED_PORTS+=("$_EXIST_PORT")
      [ -n "$_EXIST_WARP_PORT" ] && _USED_PORTS+=("$_EXIST_WARP_PORT")
      case "$tag" in
        reality-vision) REALITY_PORT=$_EXIST_PORT; REALITY_WARP_PORT=${_EXIST_WARP_PORT:-} ;;
        hysteria2) HY2_PORT=$_EXIST_PORT; HY2_WARP_PORT=${_EXIST_WARP_PORT:-} ;;
        reality-grpc) GRPC_PORT=$_EXIST_PORT; GRPC_WARP_PORT=${_EXIST_WARP_PORT:-} ;;
        vless-ws) VLESS_WS_PORT=$_EXIST_PORT; VLESS_WS_WARP_PORT=${_EXIST_WARP_PORT:-} ;;
        vmess-ws) VMESS_WS_PORT=$_EXIST_PORT; VMESS_WS_WARP_PORT=${_EXIST_WARP_PORT:-} ;;
        trojan-ws) TROJAN_WS_PORT=$_EXIST_PORT; TROJAN_WS_WARP_PORT=${_EXIST_WARP_PORT:-} ;;
        ss-ws) SS_WS_PORT=$_EXIST_PORT; SS_WS_WARP_PORT=${_EXIST_WARP_PORT:-} ;;
        xhttp-h1.1-cdn) VLESS_XHTTP_PORT=$_EXIST_PORT; VLESS_XHTTP_WARP_PORT=${_EXIST_WARP_PORT:-} ;;
        xhttp-h3-direct) XHTTP_PORT=$_EXIST_PORT; XHTTP_WARP_PORT=${_EXIST_WARP_PORT:-} ;;
        trojan-direct) TROJAN_PORT=$_EXIST_PORT; TROJAN_WARP_PORT=${_EXIST_WARP_PORT:-} ;;
        ss2022-direct) SS2022_PORT=$_EXIST_PORT; SS2022_WARP_PORT=${_EXIST_WARP_PORT:-} ;;
        socks5-direct) SOCKS5_PORT=$_EXIST_PORT; SOCKS5_WARP_PORT=${_EXIST_WARP_PORT:-} ;;
      esac
    fi
  done

  [ -z "$NGINX_PORT" ] && [ -s "$WORK_DIR/nginx.conf" ] && NGINX_PORT=$(awk '/listen[[:space:]]+[0-9]+[[:space:]]*;/{gsub(/;/, "", $2); print $2; exit}' "$WORK_DIR/nginx.conf")
  NGINX_PORT=${NGINX_PORT:-"$NGINX_PORT_DEFAULT"}

  # 直连协议与内部协议各用一套端口池，避免新增协议落进对方的段
  local _PUB_SCAN_PORT _INT_SCAN_PORT
  _PUB_SCAN_PORT=$(echo "$_JSON_CLEAN" | $WORK_DIR/jq -r '[.inbounds[] | select((.tag | split(" ")[-1] | sub("-warp$"; "")) as $t | (["vless-ws", "vmess-ws", "trojan-ws", "ss-ws", "xhttp-h1.1-cdn"] | index($t)) == null) | .port] | max // empty' 2>/dev/null)
  _INT_SCAN_PORT=$(echo "$_JSON_CLEAN" | $WORK_DIR/jq -r '[.inbounds[] | select((.tag | split(" ")[-1] | sub("-warp$"; "")) as $t | (["vless-ws", "vmess-ws", "trojan-ws", "ss-ws", "xhttp-h1.1-cdn"] | index($t)) != null) | .port] | max // empty' 2>/dev/null)
  if [ -n "$_PUB_SCAN_PORT" ]; then
    (( _PUB_SCAN_PORT++ ))
  else
    _PUB_SCAN_PORT=${START_PORT:-$START_PORT_DEFAULT}
  fi
  if [ -n "$_INT_SCAN_PORT" ]; then
    (( _INT_SCAN_PORT++ ))
  else
    _INT_SCAN_PORT=$INTERNAL_PORT_BASE_DEFAULT
  fi

  # 为每个协议分配普通端口 + WARP 端口（缺失则补齐）
  for tag in "${REINSTALL_TAGS[@]}"; do
    local _EXIST_PORT _EXIST_WARP_PORT _NEW_PORT _NEW_WARP_PORT _SCAN_PORT
    if is_internal_tag "$tag"; then
      _SCAN_PORT=$_INT_SCAN_PORT
    else
      _SCAN_PORT=$_PUB_SCAN_PORT
    fi
    _EXIST_PORT=$(echo "$_JSON_CLEAN" | $WORK_DIR/jq -r "[.inbounds[] | select(.tag | split(\" \")[-1] == \"$tag\") | .port] | .[0] // empty" 2>/dev/null)
    _EXIST_WARP_PORT=$(echo "$_JSON_CLEAN" | $WORK_DIR/jq -r "[.inbounds[] | select(.tag | split(\" \")[-1] == \"${tag}-warp\") | .port] | .[0] // empty" 2>/dev/null)
    if [ -z "$_EXIST_PORT" ]; then
      while printf '%s\n' "${_USED_PORTS[@]}" | grep -qx "$_SCAN_PORT" || [ "$_SCAN_PORT" = "$NGINX_PORT" ]; do
        (( _SCAN_PORT++ ))
      done
      _NEW_PORT=$_SCAN_PORT
      _USED_PORTS+=("$_SCAN_PORT")
      (( _SCAN_PORT++ ))
      while printf '%s\n' "${_USED_PORTS[@]}" | grep -qx "$_SCAN_PORT" || [ "$_SCAN_PORT" = "$NGINX_PORT" ]; do
        (( _SCAN_PORT++ ))
      done
      _NEW_WARP_PORT=$_SCAN_PORT
      _USED_PORTS+=("$_SCAN_PORT")
      (( _SCAN_PORT++ ))
      case "$tag" in
        reality-vision) REALITY_PORT=$_NEW_PORT; REALITY_WARP_PORT=$_NEW_WARP_PORT ;;
        hysteria2) HY2_PORT=$_NEW_PORT; HY2_WARP_PORT=$_NEW_WARP_PORT ;;
        reality-grpc) GRPC_PORT=$_NEW_PORT; GRPC_WARP_PORT=$_NEW_WARP_PORT ;;
        vless-ws) VLESS_WS_PORT=$_NEW_PORT; VLESS_WS_WARP_PORT=$_NEW_WARP_PORT ;;
        vmess-ws) VMESS_WS_PORT=$_NEW_PORT; VMESS_WS_WARP_PORT=$_NEW_WARP_PORT ;;
        trojan-ws) TROJAN_WS_PORT=$_NEW_PORT; TROJAN_WS_WARP_PORT=$_NEW_WARP_PORT ;;
        ss-ws) SS_WS_PORT=$_NEW_PORT; SS_WS_WARP_PORT=$_NEW_WARP_PORT ;;
        xhttp-h1.1-cdn) VLESS_XHTTP_PORT=$_NEW_PORT; VLESS_XHTTP_WARP_PORT=$_NEW_WARP_PORT ;;
        xhttp-h3-direct) XHTTP_PORT=$_NEW_PORT; XHTTP_WARP_PORT=$_NEW_WARP_PORT ;;
        trojan-direct) TROJAN_PORT=$_NEW_PORT; TROJAN_WARP_PORT=$_NEW_WARP_PORT ;;
        ss2022-direct) SS2022_PORT=$_NEW_PORT; SS2022_WARP_PORT=$_NEW_WARP_PORT ;;
        socks5-direct) SOCKS5_PORT=$_NEW_PORT; SOCKS5_WARP_PORT=$_NEW_WARP_PORT ;;
      esac
      if is_internal_tag "$tag"; then _INT_SCAN_PORT=$_SCAN_PORT; else _PUB_SCAN_PORT=$_SCAN_PORT; fi
    elif [ -z "$_EXIST_WARP_PORT" ]; then
      # 旧版只有普通 inbound：补齐 WARP 端口
      while printf '%s\n' "${_USED_PORTS[@]}" | grep -qx "$_SCAN_PORT" || [ "$_SCAN_PORT" = "$NGINX_PORT" ]; do
        (( _SCAN_PORT++ ))
      done
      _NEW_WARP_PORT=$_SCAN_PORT
      _USED_PORTS+=("$_SCAN_PORT")
      (( _SCAN_PORT++ ))
      case "$tag" in
        reality-vision) REALITY_WARP_PORT=$_NEW_WARP_PORT ;;
        hysteria2) HY2_WARP_PORT=$_NEW_WARP_PORT ;;
        reality-grpc) GRPC_WARP_PORT=$_NEW_WARP_PORT ;;
        vless-ws) VLESS_WS_WARP_PORT=$_NEW_WARP_PORT ;;
        vmess-ws) VMESS_WS_WARP_PORT=$_NEW_WARP_PORT ;;
        trojan-ws) TROJAN_WS_WARP_PORT=$_NEW_WARP_PORT ;;
        ss-ws) SS_WS_WARP_PORT=$_NEW_WARP_PORT ;;
        xhttp-h1.1-cdn) VLESS_XHTTP_WARP_PORT=$_NEW_WARP_PORT ;;
        xhttp-h3-direct) XHTTP_WARP_PORT=$_NEW_WARP_PORT ;;
        trojan-direct) TROJAN_WARP_PORT=$_NEW_WARP_PORT ;;
        ss2022-direct) SS2022_WARP_PORT=$_NEW_WARP_PORT ;;
        socks5-direct) SOCKS5_WARP_PORT=$_NEW_WARP_PORT ;;
      esac
      if is_internal_tag "$tag"; then _INT_SCAN_PORT=$_SCAN_PORT; else _PUB_SCAN_PORT=$_SCAN_PORT; fi
    fi
  done

  # 新增 HY2：input_hopping_port 已在上方 ssl_certificate 之后调用，此处直接写 NAT
  if $_HAS_HY2_ADD; then
    [ "$IS_HOPPING" = 'is_hopping' ] && add_port_hopping_nat "$PORT_HOPPING_START" "$PORT_HOPPING_END" "$HY2_PORT"
  elif $_HAS_HY2_KEEP; then
    # 保留 HY2：只检查现有规则状态，不重复写入，避免 iptables 规则叠加
    check_port_hopping_nat
  fi

  local _HAS_WS_XHTTP_ADD=false
  for _t in "${ADD_TAGS[@]}"; do
    [[ "$_t" =~ ^(vless-ws|vmess-ws|trojan-ws|ss-ws|xhttp-h1.1-cdn)$ ]] && _HAS_WS_XHTTP_ADD=true && break
  done

  if $_HAS_WS_XHTTP_ADD && [[ -z "$SERVER" || "$SERVER" == '__CDN_UNSET__' ]]; then
    echo ""
    for _c in "${!CDN_DOMAIN[@]}"; do
      hint " $((_c+1)). ${CDN_DOMAIN[_c]} "
    done
    input_preferred_addr 42 default || error " $(text 118) "
    SERVER="$PREFERRED_ADDR"
    SERVER_PORT="$PREFERRED_PORT"
  fi

  # 若最终协议列表中不含任何 Reality 协议，清除公私钥
  local _HAS_REALITY_FINAL=false
  for _t in "${REINSTALL_TAGS[@]}"; do
    [[ "$_t" =~ ^(reality-vision|reality-grpc)$ ]] && _HAS_REALITY_FINAL=true && break
  done
  $_HAS_REALITY_FINAL || { REALITY_PRIVATE='__KEY_UNSET__'; REALITY_PUBLIC='__KEY_UNSET__'; }

  # 若最终协议列表中不含任何 WS/XHTTP 协议，清除 CDN
  local _HAS_WS_XHTTP_FINAL=false
  for _t in "${REINSTALL_TAGS[@]}"; do
    [[ "$_t" =~ ^(vless-ws|vmess-ws|trojan-ws|ss-ws|xhttp-h1.1-cdn)$ ]] && _HAS_WS_XHTTP_FINAL=true && break
  done
  $_HAS_WS_XHTTP_FINAL || SERVER='__CDN_UNSET__'

  local _XHTTP_TLS_SERVER_NAME="$ARGO_DOMAIN"
  if printf '%s
' "${REINSTALL_TAGS[@]}" | grep -qx 'xhttp-h1.1-cdn'; then
    if [ -z "$_XHTTP_TLS_SERVER_NAME" ]; then
      case $(grep "${DAEMON_RUN_PATTERN}" ${ARGO_DAEMON_FILE} 2>/dev/null) in
        *--config* ) fetch_tunnel_domain config >/dev/null 2>&1 || true ;;
        *--token* ) fetch_tunnel_domain config >/dev/null 2>&1 || true ;;
        * ) fetch_tunnel_domain quick >/dev/null 2>&1 || true ;;
      esac
      _XHTTP_TLS_SERVER_NAME="$ARGO_DOMAIN"
    fi
    [ -z "$_XHTTP_TLS_SERVER_NAME" ] && _XHTTP_TLS_SERVER_NAME="$TLS_SERVER"
  fi

  write_custom 'serverIp' "${SERVER_IP}"
  write_custom 'privateKey' "${REALITY_PRIVATE:-__KEY_UNSET__}"
  write_custom 'publicKey' "${REALITY_PUBLIC:-__KEY_UNSET__}"
  write_custom 'cdn' "${SERVER:-__CDN_UNSET__}"
  write_custom 'cdnPort' "${SERVER_PORT:-443}"

  cat > $WORK_DIR/inbound.json << EOF
{
  "log": {
    "access": "/dev/null",
    "error": "/dev/null",
    "loglevel": "none"
  },
  "inbounds": [],
  "dns": {
    "servers": [
      "https+local://8.8.8.8/dns-query"
    ]
  }
}
EOF

  for tag in "${REINSTALL_TAGS[@]}"; do
    local NEW_BLOCK='' _WARP_PORT=''
    case "$tag" in
      hysteria2) NEW_BLOCK="{\"tag\":\"${NODE_NAME} ${NODE_TAG[1]}\",\"protocol\":\"hysteria\",\"port\":${HY2_PORT},\"settings\":{\"version\":2,\"clients\":[{\"auth\":\"${UUID}\"}]},\"streamSettings\":{\"network\":\"hysteria\",\"security\":\"tls\",\"tlsSettings\":{\"serverNames\":[\"${TLS_SERVER}\"],\"alpn\":[\"h3\"],\"certificates\":[{\"certificateFile\":\"${WORK_DIR}/cert/cert.pem\",\"keyFile\":\"${WORK_DIR}/cert/private.key\"}]}}}"; _WARP_PORT="$HY2_WARP_PORT" ;;
      vless-ws) NEW_BLOCK="{\"port\":${VLESS_WS_PORT},\"listen\":\"127.0.0.1\",\"protocol\":\"vless\",\"tag\":\"${NODE_NAME} ${NODE_TAG[3]}\",\"settings\":{\"clients\":[{\"id\":\"${UUID}\",\"level\":0}],\"decryption\":\"none\"},\"streamSettings\":{\"network\":\"ws\",\"security\":\"none\",\"wsSettings\":{\"path\":\"/${WS_PATH}-vl\"}},\"sniffing\":{\"enabled\":true,\"destOverride\":[\"http\",\"tls\",\"quic\"],\"metadataOnly\":false}}"; _WARP_PORT="$VLESS_WS_WARP_PORT" ;;
      vmess-ws) NEW_BLOCK="{\"port\":${VMESS_WS_PORT},\"listen\":\"127.0.0.1\",\"protocol\":\"vmess\",\"tag\":\"${NODE_NAME} ${NODE_TAG[4]}\",\"settings\":{\"clients\":[{\"id\":\"${UUID}\",\"alterId\":0}]},\"streamSettings\":{\"network\":\"ws\",\"wsSettings\":{\"path\":\"/${WS_PATH}-vm\"}},\"sniffing\":{\"enabled\":true,\"destOverride\":[\"http\",\"tls\",\"quic\"],\"metadataOnly\":false}}"; _WARP_PORT="$VMESS_WS_WARP_PORT" ;;
      trojan-ws) NEW_BLOCK="{\"port\":${TROJAN_WS_PORT},\"listen\":\"127.0.0.1\",\"protocol\":\"trojan\",\"tag\":\"${NODE_NAME} ${NODE_TAG[5]}\",\"settings\":{\"clients\":[{\"password\":\"${UUID}\"}]},\"streamSettings\":{\"network\":\"ws\",\"security\":\"none\",\"wsSettings\":{\"path\":\"/${WS_PATH}-tr\"}},\"sniffing\":{\"enabled\":true,\"destOverride\":[\"http\",\"tls\",\"quic\"],\"metadataOnly\":false}}"; _WARP_PORT="$TROJAN_WS_WARP_PORT" ;;
      ss-ws) NEW_BLOCK="{\"port\":${SS_WS_PORT},\"listen\":\"127.0.0.1\",\"protocol\":\"shadowsocks\",\"tag\":\"${NODE_NAME} ${NODE_TAG[6]}\",\"settings\":{\"clients\":[{\"method\":\"${SS_WS_METHOD}\",\"password\":\"${UUID}\"}],\"network\":\"tcp,udp\"},\"streamSettings\":{\"network\":\"ws\",\"wsSettings\":{\"path\":\"/${WS_PATH}-sh\"}},\"sniffing\":{\"enabled\":true,\"destOverride\":[\"http\",\"tls\",\"quic\"],\"metadataOnly\":false}}"; _WARP_PORT="$SS_WS_WARP_PORT" ;;
      xhttp-h1.1-cdn) NEW_BLOCK="{\"port\":${VLESS_XHTTP_PORT},\"listen\":\"127.0.0.1\",\"protocol\":\"vless\",\"tag\":\"${NODE_NAME} ${NODE_TAG[7]}\",\"settings\":{\"clients\":[{\"id\":\"${UUID}\",\"level\":0}],\"decryption\":\"none\"},\"streamSettings\":{\"network\":\"xhttp\",\"security\":\"none\",\"xhttpSettings\":{\"path\":\"/${WS_PATH}-xh\",\"mode\":\"auto\"}},\"sniffing\":{\"enabled\":true,\"destOverride\":[\"http\",\"tls\",\"quic\"],\"metadataOnly\":false}}"; _WARP_PORT="$VLESS_XHTTP_WARP_PORT" ;;
      xhttp-h3-direct) NEW_BLOCK="{\"tag\":\"${NODE_NAME} ${NODE_TAG[8]}\",\"port\":${XHTTP_PORT},\"protocol\":\"vless\",\"settings\":{\"clients\":[{\"id\":\"${UUID}\"}],\"decryption\":\"none\"},\"streamSettings\":{\"network\":\"xhttp\",\"security\":\"tls\",\"xhttpSettings\":{\"mode\":\"stream-up\",\"extra\":{\"alpn\":[\"h3\"]},\"path\":\"/${WS_PATH}-xh3\"},\"tlsSettings\":{\"serverName\":\"${TLS_SERVER}\",\"alpn\":[\"h3\"],\"certificates\":[{\"certificateFile\":\"${WORK_DIR}/cert/cert.pem\",\"keyFile\":\"${WORK_DIR}/cert/private.key\"}]}},\"sniffing\":{\"enabled\":true,\"destOverride\":[\"http\",\"tls\",\"quic\"]}}"; _WARP_PORT="$XHTTP_WARP_PORT" ;;
      trojan-direct) NEW_BLOCK="{\"port\":${TROJAN_PORT},\"protocol\":\"trojan\",\"tag\":\"${NODE_NAME} ${NODE_TAG[9]}\",\"settings\":{\"clients\":[{\"password\":\"${UUID}\"}]},\"streamSettings\":{\"network\":\"tcp\",\"security\":\"tls\",\"tlsSettings\":{\"serverName\":\"${TLS_SERVER}\",\"certificates\":[{\"certificateFile\":\"${WORK_DIR}/cert/cert.pem\",\"keyFile\":\"${WORK_DIR}/cert/private.key\"}]}},\"sniffing\":{\"enabled\":true,\"destOverride\":[\"http\",\"tls\",\"quic\"],\"metadataOnly\":false}}"; _WARP_PORT="$TROJAN_WARP_PORT" ;;
      ss2022-direct) NEW_BLOCK="{\"port\":${SS2022_PORT},\"protocol\":\"shadowsocks\",\"tag\":\"${NODE_NAME} ${NODE_TAG[10]}\",\"settings\":{\"method\":\"${SS_DIRECT_METHOD}\",\"password\":\"${SS2022_PASSWORD}\",\"network\":\"tcp,udp\"},\"sniffing\":{\"enabled\":true,\"destOverride\":[\"http\",\"tls\",\"quic\"],\"metadataOnly\":false}}"; _WARP_PORT="$SS2022_WARP_PORT" ;;
      socks5-direct) NEW_BLOCK="{\"port\":${SOCKS5_PORT},\"protocol\":\"socks\",\"tag\":\"${NODE_NAME} ${NODE_TAG[11]}\",\"settings\":{\"auth\":\"password\",\"accounts\":[{\"user\":\"${SOCKS5_USER}\",\"pass\":\"${UUID}\"}],\"udp\":true},\"sniffing\":{\"enabled\":true,\"destOverride\":[\"http\",\"tls\",\"quic\"],\"metadataOnly\":false}}"; _WARP_PORT="$SOCKS5_WARP_PORT" ;;
      reality-vision) NEW_BLOCK="{\"tag\":\"${NODE_NAME} ${NODE_TAG[0]}\",\"protocol\":\"vless\",\"port\":${REALITY_PORT},\"settings\":{\"clients\":[{\"id\":\"${UUID}\",\"flow\":\"xtls-rprx-vision\"}],\"decryption\":\"none\"},\"streamSettings\":{\"network\":\"tcp\",\"security\":\"reality\",\"realitySettings\":{\"show\":false,\"dest\":\"${TLS_SERVER}:443\",\"xver\":0,\"serverNames\":[\"${TLS_SERVER}\"],\"privateKey\":\"${REALITY_PRIVATE}\",\"publicKey\":\"${REALITY_PUBLIC}\",\"shortIds\":[\"\"]}},\"sniffing\":{\"enabled\":true,\"destOverride\":[\"http\",\"tls\"]}}"; _WARP_PORT="$REALITY_WARP_PORT" ;;
      reality-grpc) NEW_BLOCK="{\"port\":${GRPC_PORT},\"protocol\":\"vless\",\"tag\":\"${NODE_NAME} ${NODE_TAG[2]}\",\"settings\":{\"clients\":[{\"id\":\"${UUID}\",\"flow\":\"\"}],\"decryption\":\"none\"},\"streamSettings\":{\"network\":\"grpc\",\"security\":\"reality\",\"realitySettings\":{\"show\":false,\"dest\":\"${TLS_SERVER}:443\",\"xver\":0,\"serverNames\":[\"${TLS_SERVER}\"],\"privateKey\":\"${REALITY_PRIVATE}\",\"publicKey\":\"${REALITY_PUBLIC}\",\"shortIds\":[\"\"]},\"grpcSettings\":{\"serviceName\":\"grpc\",\"multiMode\":true}},\"sniffing\":{\"enabled\":true,\"destOverride\":[\"http\",\"tls\"]}}"; _WARP_PORT="$GRPC_WARP_PORT" ;;
    esac
    if [ -n "$NEW_BLOCK" ] && [ -x "$WORK_DIR/jq" ]; then
      local WARP_BLOCK=''
      [ -n "$_WARP_PORT" ] && WARP_BLOCK=$(make_warp_inbound "$NEW_BLOCK" "$tag" "$_WARP_PORT")
      if [ -n "$WARP_BLOCK" ]; then
        $WORK_DIR/jq --argjson block "$NEW_BLOCK" --argjson wblock "$WARP_BLOCK" '.inbounds += [$block, $wblock]' \
          $WORK_DIR/inbound.json > $TEMP_DIR/inbound_tmp.json \
          && mv $TEMP_DIR/inbound_tmp.json $WORK_DIR/inbound.json
      else
        $WORK_DIR/jq --argjson block "$NEW_BLOCK" '.inbounds += [$block]' \
          $WORK_DIR/inbound.json > $TEMP_DIR/inbound_tmp.json \
          && mv $TEMP_DIR/inbound_tmp.json $WORK_DIR/inbound.json
      fi
    fi

  done

  mapfile -t CURRENT_PROTOCOLS < <(get_installed_protocols)

  write_outbound_json
  json_nginx
  [ -s "$WORK_DIR/tunnel.json" ] && json_argo
  local _NGINX_PID=$(pgrep -f "nginx: master process" 2>/dev/null)
  if [ -n "$_NGINX_PID" ]; then
    nginx -c $WORK_DIR/nginx.conf -s reload >/dev/null 2>&1 || true
  else
    $(command -v nginx) -c $WORK_DIR/nginx.conf >/dev/null 2>&1 || true
  fi

  if [ ! -s "${ARGO_DAEMON_FILE}" ]; then
    argo_variable
  elif [ -s "$WORK_DIR/tunnel.json" ]; then
    cmd_systemctl restart argo
  fi

  cmd_systemctl enable xray
  sleep 2
  check_install
  cmd_systemctl status xray &>/dev/null \
    && info "\n Xray $(text 28) $(text 37) \n" \
    || warning "\n Xray $(text 28) $(text 38) \n"
  export_list
  sync_firewall_rules
}

# 更换 Argo 隧道类型
change_argo() {
  check_install
  [[ ${STATUS[0]} = "$(text 26)" ]] && error " $(text 39) "

  case $(grep "${DAEMON_RUN_PATTERN}" ${ARGO_DAEMON_FILE}) in
    *--config* )
      ARGO_TYPE='Json'
      ;;
    *--token* )
      ARGO_TYPE='Token'
      ;;
    * )
      ARGO_TYPE='Try'
      cmd_systemctl enable argo && sleep 2 && cmd_systemctl status argo &>/dev/null && fetch_tunnel_domain quick
  esac

  # 若 Try 隧道且已安装 xhttp-h1.1-cdn，在类型后附加提示
  local ARGO_TYPE="$ARGO_TYPE"
  if [ "$ARGO_TYPE" = 'Try' ] && get_installed_protocols | grep -q 'xhttp-h1.1-cdn'; then
    ARGO_TYPE="Try $(text 113)"
  fi

  # 获取当前隧道域名用于显示（Json/Token 走 /config，Try 已在上方获取）
  [ -z "$NGINX_PORT" ] && [ -s "$WORK_DIR/nginx.conf" ] && NGINX_PORT=$(awk '/listen[[:space:]]/{gsub(/;/,""); print $2; exit}' "$WORK_DIR/nginx.conf")
  [ -z "$ARGO_DOMAIN" ] && { [[ "$ARGO_TYPE" =~ ^Try ]] && fetch_tunnel_domain quick || fetch_tunnel_domain config; }
  hint "\n $(text 40) \n"
  unset ARGO_DOMAIN
  hint " $(text 41) \n" && reading " $(text 24) " CHANGE_TO
  # 切换前确保 NGINX_PORT 有值（优先从 nginx.conf 读取，兜底默认值）
  case "$CHANGE_TO" in
    1 )
      cmd_systemctl stop argo
      [ -s $WORK_DIR/tunnel.json ] && rm -f $WORK_DIR/tunnel.{json,yml}
      if [ "$SYSTEM" = 'Alpine' ]; then
        local ARGS="--edge-ip-version auto --no-autoupdate --url http://localhost:${NGINX_PORT}"
        sed -i "s@^command_args=.*@command_args=\"$ARGS\"@g" ${ARGO_DAEMON_FILE}
      else
        sed -i "s@ExecStart=.*@ExecStart=$WORK_DIR/cloudflared tunnel --edge-ip-version auto --no-autoupdate --url http://localhost:${NGINX_PORT}@g" ${ARGO_DAEMON_FILE}
      fi
      ;;
    2 )
      SERVER_IP=$(awk -F= '/^serverIp=/{print $2}' "$CUSTOM_FILE" 2>/dev/null)
      local TOTAL_STEPS=''
      [ -z "$ARGO_DOMAIN" ] && reading "\n $(text 10) " ARGO_DOMAIN
      if [[ -n "$ARGO_DOMAIN" && ! "$ARGO_DOMAIN" =~ trycloudflare\.com$ && -z "$ARGO_AUTH" ]]; then
        hint "\n $(text 11)"
        reading "\n $(text 86) " ARGO_AUTH
      fi
      argo_variable
      cmd_systemctl stop argo
      if [ -n "$ARGO_TOKEN" ]; then
        [ -s $WORK_DIR/tunnel.json ] && rm -f $WORK_DIR/tunnel.{json,yml}
        if [ "$SYSTEM" = 'Alpine' ]; then
          local ARGS="--edge-ip-version auto --no-autoupdate run --token ${ARGO_TOKEN}"
          sed -i "s@^command_args=.*@command_args=\"$ARGS\"@g" ${ARGO_DAEMON_FILE}
        else
          sed -i "s@ExecStart=.*@ExecStart=$WORK_DIR/cloudflared tunnel --edge-ip-version auto --no-autoupdate run --token ${ARGO_TOKEN}@g" ${ARGO_DAEMON_FILE}
        fi
      elif [ -n "$ARGO_JSON" ]; then
        [ -s $WORK_DIR/tunnel.json ] && rm -f $WORK_DIR/tunnel.{json,yml}
        json_argo
        if [ "$SYSTEM" = 'Alpine' ]; then
          local ARGS="--edge-ip-version auto --no-autoupdate --config $WORK_DIR/tunnel.yml run"
          sed -i "s@^command_args=.*@command_args=\"$ARGS\"@g" ${ARGO_DAEMON_FILE}
        else
          sed -i "s@ExecStart=.*@ExecStart=$WORK_DIR/cloudflared tunnel --edge-ip-version auto --no-autoupdate --config $WORK_DIR/tunnel.yml run@g" ${ARGO_DAEMON_FILE}
        fi
      fi
      [ -n "$ARGO_DOMAIN" ] && write_custom 'argoDomain' "$ARGO_DOMAIN"
      ;;
    * )
      exit 0
  esac

  [ "$IS_NGINX" = 'is_nginx' ] && json_nginx
  [ -s "$WORK_DIR/tunnel.json" ] && json_argo
  cmd_systemctl enable argo
  export_list
}

# 更换优选域名 / Reality SNI / 节点信息
change_start_port() {
  local _json _tag _port
  local _pub_ports=() _int_ports=()
  local _STEP_NUM_BAK="${STEP_NUM-}" _TOTAL_STEPS_BAK="${TOTAL_STEPS-}"
  [ ! -s "$WORK_DIR/inbound.json" ] && error " $(text 70) "
  _json=$(grep -v '^//' "$WORK_DIR/inbound.json")
  [ -z "$_json" ] && error " $(text 70) "

  # 只有直连协议的端口需要对外，内部协议端口由脚本自动管理
  while IFS=$'\t' read -r _tag _port; do
    [ -z "$_tag" ] || [ -z "$_port" ] && continue
    if is_internal_tag "$_tag"; then
      _int_ports+=("$_port")
    else
      _pub_ports+=("$_port")
    fi
  done < <($WORK_DIR/jq -r '.inbounds[] | [.tag, .port] | @tsv' <<< "$_json" 2>/dev/null)

  [ "${#_pub_ports[@]}" -eq 0 ] && info " $(text 197) " && return

  local OLD_START_PORT=$(printf '%s\n' "${_pub_ports[@]}" | sort -n | head -1)
  local OLD_CONSECUTIVE_PORTS=${#_pub_ports[@]}
  unset STEP_NUM TOTAL_STEPS
  START_PORT=''
  # 当前服务自身占用的端口不参与占用检测，允许整体平移
  PORT_CHECK_IGNORE=("${_pub_ports[@]}" "${_int_ports[@]}")
  input_start_port "$OLD_CONSECUTIVE_PORTS"
  PORT_CHECK_IGNORE=()
  STEP_NUM="$_STEP_NUM_BAK"
  TOTAL_STEPS="$_TOTAL_STEPS_BAK"
  [ -z "$START_PORT" ] && info " $(text 103) " && return
  [ "$START_PORT" = "$OLD_START_PORT" ] && info " $(text 103) " && return

  [ -z "$NGINX_PORT" ] && [ -s "$WORK_DIR/nginx.conf" ] && NGINX_PORT=$(awk '/listen[[:space:]]+[0-9]+[[:space:]]*;/{gsub(/;/, "", $2); print $2; exit}' "$WORK_DIR/nginx.conf")
  NGINX_PORT=${NGINX_PORT:-"$NGINX_PORT_DEFAULT"}

  # 公网端口按原端口升序重映射，保持普通 / WARP 的先后关系
  declare -A _new_port_map=()
  local _sorted_pub_ports=($(printf '%s\n' "${_pub_ports[@]}" | sort -n))
  local _i=0
  for _port in "${_sorted_pub_ports[@]}"; do
    _new_port_map["$_port"]=$(( START_PORT + _i ))
    (( _i++ )) || true
  done

  # 内部端口若落入新的公网段，整体迁到本地端口池，避免端口冲突
  local _need_realloc_int=false
  for _port in "${_int_ports[@]}"; do
    if [ "$_port" -ge "$START_PORT" ] && [ "$_port" -lt $(( START_PORT + OLD_CONSECUTIVE_PORTS )) ]; then
      _need_realloc_int=true
      break
    fi
  done
  if $_need_realloc_int && [ "${#_int_ports[@]}" -gt 0 ]; then
    local _new_int_base
    _new_int_base=$(alloc_internal_port_base "${#_int_ports[@]}" "$START_PORT" "$OLD_CONSECUTIVE_PORTS" "${_pub_ports[@]}" "${_int_ports[@]}") \
      || error " $(text 195) "
    local _sorted_int_ports=($(printf '%s\n' "${_int_ports[@]}" | sort -n))
    local _j=0
    for _port in "${_sorted_int_ports[@]}"; do
      _new_port_map["$_port"]=$(( _new_int_base + _j ))
      (( _j++ )) || true
    done
  fi

  # 应用端口映射（键为旧端口，值为新端口）
  local _map_json="$TEMP_DIR/port_map.json"
  for _port in "${!_new_port_map[@]}"; do
    printf '%s\t%s\n' "$_port" "${_new_port_map[$_port]}"
  done | $WORK_DIR/jq -R -s 'split("\n") | map(select(length > 0) | split("\t") | {(.[0]): (.[1] | tonumber)}) | add // {}' > "$_map_json" \
    || error " $(text 38) "
  $WORK_DIR/jq --slurpfile m "$_map_json" '.inbounds |= map(.port = ($m[0][(.port | tostring)] // .port))' <<< "$_json" > "$TEMP_DIR/inbound_tmp.json" \
    && mv "$TEMP_DIR/inbound_tmp.json" "$WORK_DIR/inbound.json" || error " $(text 38) "
  rm -f "$_map_json"

  fetch_nodes_value
  [ -s "$WORK_DIR/nginx.conf" ] && json_nginx
  [ -s "$WORK_DIR/tunnel.json" ] && json_argo
  cmd_systemctl restart xray
  FIREWALL_SILENT=1 sync_firewall_rules >/dev/null 2>&1 || true
  [ -s "$WORK_DIR/tunnel.json" ] && cmd_systemctl restart argo
  sleep 2
  export_list
  cmd_systemctl status xray &>/dev/null && info "
 Xray $(text 28) $(text 37)
" || warning "
 Xray $(text 27) $(text 38)
"
}

change_config() {
  [ ! -d "${WORK_DIR}" ] && error " $(text 70) "

  fetch_nodes_value || error " $(text 70) "

  local MENU_IDX=() MENU_KEY=() MENU_VAL=()

  [[ -n "$SERVER" && "$SERVER" != '__CDN_UNSET__' ]] && MENU_IDX+=(107) && MENU_KEY+=(cdn) && MENU_VAL+=("${SERVER_DISPLAY:-$SERVER}")
  [ -n "$TLS_SERVER" ] && MENU_IDX+=(108) && MENU_KEY+=(sni) && MENU_VAL+=("$TLS_SERVER")
  # 只统计直连协议的对外端口，WS/XHTTP 内部端口不在这里修改
  local PORTS_NOW=$(grep -v '^//' "$WORK_DIR/inbound.json" 2>/dev/null | $WORK_DIR/jq -r '.inbounds[] | select((.tag | split(" ")[-1] | sub("-warp$"; "")) as $t | (["vless-ws", "vmess-ws", "trojan-ws", "ss-ws", "xhttp-h1.1-cdn"] | index($t)) == null) | .port' 2>/dev/null)
  if [ -n "$PORTS_NOW" ]; then
    local PORTS_NOW_START=$(awk 'NR == 1 { min = $0 } { if ($0 < min) min = $0 } END {print min}' <<< "$PORTS_NOW")
    local PORTS_NOW_END=$(awk 'NR == 1 { max = $0 } { if ($0 > max) max = $0 } END {print max}' <<< "$PORTS_NOW")
    MENU_IDX+=(119) && MENU_KEY+=(ports) && MENU_VAL+=("${PORTS_NOW_START} - ${PORTS_NOW_END}")
  fi
  [ -n "$NODE_NAME" ] && MENU_IDX+=(109) && MENU_KEY+=(name) && MENU_VAL+=("$NODE_NAME")
  [ -n "$UUID" ] && MENU_IDX+=(110) && MENU_KEY+=(uuid) && MENU_VAL+=("$UUID")
  [ -n "$SERVER_IP" ] && MENU_IDX+=(111) && MENU_KEY+=(serverip) && MENU_VAL+=("$SERVER_IP")

  # Hysteria2 带宽和端口跳跃（仅在 Hysteria2 已安装时显示）
  if [ -n "$HY2_PORT" ]; then
    # Hysteria2 带宽参数（一定有，默认 200/1000）
    HY2_UP_NOW=${HY2_UP_NOW:-200}
    HY2_DOWN_NOW=${HY2_DOWN_NOW:-1000}
    MENU_IDX+=(120) && MENU_KEY+=(hy2bw) && MENU_VAL+=("${HY2_UP_NOW}/${HY2_DOWN_NOW}")

    # 端口跳跃选项；是否已启用由 PORT_HOPPING_START/END 决定
    MENU_IDX+=(6) && MENU_KEY+=(hopping)
    if [ -n "$PORT_HOPPING_START" ]; then
      MENU_VAL+=("${PORT_HOPPING_START}:${PORT_HOPPING_END}")
    else
      MENU_VAL+=("$(text 67)")
    fi
  fi

  [ "${#MENU_IDX[@]}" -eq 0 ] && error " $(text 70) "

  hint "\n $(text 106)\n"
  for _i in "${!MENU_IDX[@]}"; do
    local _val="${MENU_VAL[_i]}"
    local _raw
    eval "_raw=\"\${${L}[${MENU_IDX[_i]}]}\""
    eval "hint \" $(( _i+1 )). ${_raw}\""
  done
  hint ""
  reading " $(text 24) " CHOOSE_NODE_INFO

  if ! [[ "$CHOOSE_NODE_INFO" =~ ^[0-9]+$ ]] || \
     [ "$CHOOSE_NODE_INFO" -lt 1 ] || \
     [ "$CHOOSE_NODE_INFO" -gt "${#MENU_IDX[@]}" ]; then
    info " $(text 103) " && return
  fi

  local IDX=$(( CHOOSE_NODE_INFO - 1 ))
  local KEY="${MENU_KEY[IDX]}"
  local OLD="${MENU_VAL[IDX]}"

  # 特殊操作路由（不走通用 reading/sed 替换）
  if [ "$KEY" = "ports" ]; then
    change_start_port
    return
  elif [ "$KEY" = "hy2bw" ]; then
    # 修改 Hysteria2 带宽 - 内联实现
    local HY2_UP HY2_DOWN
    while true; do
      reading " $(text 121) " HY2_UP
      [[ "$HY2_UP" =~ ^[1-9][0-9]*$ ]] && break
      warning " $(text 123) "
    done
    while true; do
      reading " $(text 122) " HY2_DOWN
      [[ "$HY2_DOWN" =~ ^[1-9][0-9]*$ ]] && break
      warning " $(text 123) "
    done
    sed -i -E "s/(up: \")([0-9]+)( Mbps\")/\1${HY2_UP}\3/g; s/(down: \")([0-9]+)( Mbps\")/\1${HY2_DOWN}\3/g" ${WORK_DIR}/subscribe/proxies
    export_list
    return
  elif [ "$KEY" = "hopping" ]; then
    # 保存旧状态，留空禁用时需要正确判断“是禁用成功”还是“本来就没开”
    local _OLD_HOP_START="$PORT_HOPPING_START" _OLD_HOP_END="$PORT_HOPPING_END" _OLD_HOP_RANGE="$OLD"
    # 提前保存 TARGET，del_port_hopping_nat / sync_firewall_rules 内部检查可能会重置相关变量
    local _HOP_TARGET="${PORT_HOPPING_TARGET:-$HY2_PORT}"
    unset IS_HOPPING PORT_HOPPING_RANGE PORT_HOPPING_START PORT_HOPPING_END
    input_hopping_port
    # 保存用户输入的起止端口，后续删除旧规则时内部检测可能会清空
    local _NEW_HOP_START="$PORT_HOPPING_START" _NEW_HOP_END="$PORT_HOPPING_END"
    # 先删除旧规则（无论原来是否有）
    del_port_hopping_nat
    if [ "$IS_HOPPING" = 'is_hopping' ]; then
      PORT_HOPPING_START="$_NEW_HOP_START"
      PORT_HOPPING_END="$_NEW_HOP_END"
      PORT_HOPPING_RANGE="${_NEW_HOP_START}:${_NEW_HOP_END}"
      PORT_HOPPING_TARGET="$_HOP_TARGET"
      FIREWALL_SILENT=1 add_port_hopping_nat "$PORT_HOPPING_START" "$PORT_HOPPING_END" "$PORT_HOPPING_TARGET" >/dev/null 2>&1
    else
      unset PORT_HOPPING_START PORT_HOPPING_END PORT_HOPPING_RANGE
      PORT_HOPPING_TARGET="$_HOP_TARGET"
      # 只有在未做任何修改时才提示
      if [ -z "$_NEW_HOP_START" ] && [ -z "$_OLD_HOP_START" ]; then
        info "
 $(text 103)
"
        return
      fi
    fi
    FIREWALL_SILENT=1 sync_firewall_rules >/dev/null 2>&1 || true
    export_list
    return
  fi

  hint ""
  if [ "$KEY" = "cdn" ]; then
    local NEW_PORT NEW_DISPLAY _pref_rc=0
    for _c in "${!CDN_DOMAIN[@]}"; do
      hint " $((_c+1)). ${CDN_DOMAIN[_c]} "
    done
    # 空输入取消；非法输入会重新询问
    input_preferred_addr 72 cancel || _pref_rc=$?
    if [ "$_pref_rc" -eq 1 ]; then
      info " $(text 103) "
      return
    fi
    [ "$_pref_rc" -ne 0 ] && error " $(text 118) "
    NEW_VAL="$PREFERRED_ADDR"
    NEW_PORT="$PREFERRED_PORT"
    NEW_DISPLAY="$PREFERRED_DISPLAY"
  else
    reading " $(text 60) " NEW_VAL
    [ -z "$NEW_VAL" ] && info " $(text 103) " && return
  fi

  if [ "$KEY" = "uuid" ]; then
    [[ ! "${NEW_VAL,,}" =~ ^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$ ]] && error " $(text 3) "
  elif [ "$KEY" = "sni" ]; then
    ssl_certificate "$NEW_VAL"
  elif [ "$KEY" = "serverip" ]; then
    [[ ! "$NEW_VAL" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] && [[ ! "$NEW_VAL" =~ ^[0-9a-fA-F:]+$ ]] && error " $(text 112) "
  fi

  # 按字段定点更新，不再全目录暴力 sed 替换
  local _IB="$WORK_DIR/inbound.json"
  local _IB_TMP="$TEMP_DIR/inbound_tmp.json"
  case "$KEY" in
    cdn)
      write_custom 'cdn' "${NEW_VAL}"
      write_custom 'cdnPort' "${NEW_PORT:-443}"
      SERVER_PORT="${NEW_PORT:-443}"
      SERVER_DISPLAY="${NEW_DISPLAY:-$NEW_VAL}"
      export_list
      return
      ;;
    serverip)
      write_custom 'serverIp' "${NEW_VAL}"
      ;;
    name)
      # 更新 inbound.json 所有 inbound 的 tag（"OLD_NAME proto" → "NEW_NAME proto"）
      if [ -s "$_IB" ] && [ -x "$WORK_DIR/jq" ]; then
        grep -v '^//' "$_IB" \
          | $WORK_DIR/jq --arg old "$OLD" --arg new "$NEW_VAL" \
              '(.inbounds[].tag) |= if startswith($old + " ") then ($new + " " + (ltrimstr($old + " "))) else . end' \
          > "$_IB_TMP" && mv "$_IB_TMP" "$_IB"
      fi
      ;;
    uuid)
      # 精确更新 inbound.json 中各协议的认证字段
      if [ -s "$_IB" ] && [ -x "$WORK_DIR/jq" ]; then
        grep -v '^//' "$_IB" \
          | $WORK_DIR/jq --arg old "$OLD" --arg new "$NEW_VAL" \
              '((.inbounds[].settings.clients[]? | (.id, .password, .auth) | select(. == $old)) = $new)
               | ((.inbounds[].settings.accounts[]? | .pass | select(. == $old)) = $new)' \
          > "$_IB_TMP" && mv "$_IB_TMP" "$_IB"
      fi
      # UUID 用于 nginx.conf 的 location 路径，需重新生成 nginx.conf
      UUID="$NEW_VAL"
      json_nginx
      local _NGINX_PID
      _NGINX_PID=$(ps -eo pid,args | awk -v d="$WORK_DIR" '$0~(d"/nginx.conf"){print $1;exit}')
      if [ -n "$_NGINX_PID" ]; then
        nginx -c "$WORK_DIR/nginx.conf" -s reload >/dev/null 2>&1 || true
      fi
      ;;
    sni)
      # TLS_SERVER 存储在 inbound.json，精确更新所有 serverNames/serverName 字段
      if [ -s "$_IB" ] && [ -x "$WORK_DIR/jq" ]; then
        grep -v '^//' "$_IB" \
          | $WORK_DIR/jq --arg old "$OLD" --arg new "$NEW_VAL" \
              'walk(if type == "object" then
                (if has("serverNames") then .serverNames |= map(if . == $old then $new else . end) else . end) |
                (if has("serverName")  then .serverName  |= if . == $old then $new else . end else . end)
              else . end)' \
          > "$_IB_TMP" && mv "$_IB_TMP" "$_IB"
      fi
      ;;
  esac

  cmd_systemctl restart xray
  sleep 2
  cmd_systemctl status xray &>/dev/null && \
    info "\n Xray $(text 28) $(text 37) \n" || \
    warning "\n Xray $(text 27) $(text 38) \n"

  FIREWALL_SILENT=1 sync_firewall_rules >/dev/null 2>&1 || true
  export_list
}

# 卸载 ArgoX
uninstall() {
  if [ -d $WORK_DIR ]; then
    cmd_systemctl disable argo >/dev/null 2>&1
    cmd_systemctl disable xray >/dev/null 2>&1
    watchdog_remove
    purge_managed_firewall_rules >/dev/null 2>&1 || true
    local _NGINX_MASTER
    _NGINX_MASTER=$(ps -eo pid,args | awk '/nginx: master process.*\/etc\/argox\/nginx.conf/{print $1;exit}')
    if [ -n "$_NGINX_MASTER" ]; then
      kill -QUIT "$_NGINX_MASTER" 2>/dev/null
      sleep 1
      kill -9 "$_NGINX_MASTER" 2>/dev/null || true
    fi
    reading "\n $(text 65) " REMOVE_NGINX
    [ "${REMOVE_NGINX,,}" = 'y' ] && ${PACKAGE_UNINSTALL[int]} nginx >/dev/null 2>&1
    [ "$SYSTEM" = 'Alpine' ] && rm -rf $WORK_DIR $TEMP_DIR /etc/init.d/{xray,argo} /usr/bin/argox || rm -rf $WORK_DIR $TEMP_DIR /etc/systemd/system/{xray,argo}.service /usr/bin/argox
    info "\n $(text 16) \n"
  else
    error "\n $(text 15) \n"
  fi
}

# Argo 与 Xray 的最新版本
version() {
  local ONLINE=$(wget --no-check-certificate -qO- "${GH_PROXY}https://api.github.com/repos/cloudflare/cloudflared/releases/latest" | grep "tag_name" | cut -d \" -f4)
  [ -z "$ONLINE" ] && error " $(text 74) "
  local LOCAL=$($WORK_DIR/cloudflared -v | awk '{for (i=0; i<NF; i++) if ($i=="version") {print $(i+1)}}')
  local APP=ARGO && info "\n $(text 43) "
  [[ -n "$ONLINE" && "$ONLINE" != "$LOCAL" ]] && reading "\n $(text 9) " UPDATE[0] || info " $(text 44) "

  ONLINE=$(wget --no-check-certificate -qO- "${GH_PROXY}https://api.github.com/repos/XTLS/Xray-core/releases/latest" | grep "tag_name" | sed "s@.*\"v\(.*\)\",@\1@g")
  [ -z "$ONLINE" ] && error " $(text 74) "
  LOCAL=$($WORK_DIR/xray version | awk '{for (i=0; i<NF; i++) if ($i=="Xray") {print $(i+1)}}')
  local APP=Xray && info "\n $(text 43) "
  [[ -n "$ONLINE" && "$ONLINE" != "$LOCAL" ]] && reading "\n $(text 9) " UPDATE[1] || info " $(text 44) "

  [[ "${UPDATE[*],,}" =~ y ]] && check_system_info
  if [ "${UPDATE[0],,}" = 'y' ]; then
    wget --no-check-certificate -O $TEMP_DIR/cloudflared ${GH_PROXY}https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-$ARGO_ARCH
    if [ -s $TEMP_DIR/cloudflared ]; then
      cmd_systemctl stop argo
      chmod +x $TEMP_DIR/cloudflared && mv $TEMP_DIR/cloudflared $WORK_DIR/cloudflared
      cmd_systemctl enable argo
      cmd_systemctl status argo &>/dev/null && info " Argo $(text 28) $(text 37)" || error " Argo $(text 28) $(text 38) "
    else
      local APP=ARGO && error "\n $(text 48) "
    fi
  fi
  if [ "${UPDATE[1],,}" = 'y' ]; then
    wget --no-check-certificate -O $TEMP_DIR/Xray-linux-$XRAY_ARCH.zip ${GH_PROXY}https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-$XRAY_ARCH.zip
    if [ -s $TEMP_DIR/Xray-linux-$XRAY_ARCH.zip ]; then
      cmd_systemctl stop xray
      unzip -qo $TEMP_DIR/Xray-linux-$XRAY_ARCH.zip xray *.dat -d $WORK_DIR; rm -f $TEMP_DIR/Xray*.zip
      cmd_systemctl enable xray
      cmd_systemctl status xray &>/dev/null && info " Xray $(text 28) $(text 37)" || error " Xray $(text 28) $(text 38) "
    else
      local APP=Xray && error "\n $(text 48) "
    fi
  fi
}

# 判断当前 Argo-X 的运行状态，并对应的给菜单和动作赋值
menu_setting() {
  local PS_LIST=$(ps -eo pid,args | grep -E "$WORK_DIR.*([x]ray|[c]loudflared|[n]ginx)" | sed 's/^[ ]\+//g')
  if [[ "${STATUS[*]}" =~ $(text 27)|$(text 28) ]]; then
    if [ -s $WORK_DIR/cloudflared ]; then
      ARGO_VERSION=$($WORK_DIR/cloudflared -v | awk '{print $3}' | sed "s@^@Version: &@g")
      local ARGO_PID=$(awk '/cloudflared/{print $1}' <<< "$PS_LIST")
      local REALTIME_METRICS_PORT=$(ss -nltp | awk -v pid=${ARGO_PID} '$0 ~ "pid="pid"," {split($4, a, ":"); print a[length(a)]}')
      ss -nltp | grep -q "cloudflared.*pid=${ARGO_PID}," && ARGO_CHECKHEALTH="$(text 46): $(wget -qO- http://localhost:${REALTIME_METRICS_PORT}/healthcheck | sed "s/OK/$(text 37)/")"
    fi
    [ -s $WORK_DIR/xray ] && XRAY_VERSION=$($WORK_DIR/xray version | awk 'NR==1 {print $2}' | sed "s@^@Version: &@g")
    [ "$IS_NGINX" = 'is_nginx' ] && NGINX_VERSION=$(nginx -v 2>&1 | sed "s#.*/##; s/ (.*)//" | sed "s@^@Version: &@g")

    OPTION[1]="1 .  $(text 29)"
    if [ "${STATUS[0]}" = "$(text 28)" ]; then
      local ARGO_PID=$(pgrep -f "$WORK_DIR/cloudflared")
      [ -n "$ARGO_PID" ] && ARGO_MEMORY="$(text 52): $(awk '/VmRSS/{printf "%.1f", $2/1024}' /proc/${ARGO_PID%% *}/status 2>/dev/null) MB"
      OPTION[2]="2 .  $(text 27) Argo (argox -a)"
    else
      OPTION[2]="2 .  $(text 28) Argo (argox -a)"
    fi
    if [ "$IS_NGINX" = 'is_nginx' ]; then
      local NGINX_PID=$(pgrep -f "nginx: master process")
      [ -n "$NGINX_PID" ] && NGINX_MEMORY="$(text 52): $(awk '/VmRSS/{printf "%.1f", $2/1024}' /proc/${NGINX_PID%% *}/status 2>/dev/null) MB"
    fi
    if [ "${STATUS[1]}" = "$(text 28)" ]; then
      local XRAY_PID=$(pgrep -f "$WORK_DIR/xray")
      [ -n "$XRAY_PID" ] && XRAY_MEMORY="$(text 52): $(awk '/VmRSS/{printf "%.1f", $2/1024}' /proc/${XRAY_PID%% *}/status 2>/dev/null) MB"
      OPTION[3]="3 .  $(text 27) Xray (argox -x)"
    else
      OPTION[3]="3 .  $(text 28) Xray (argox -x)"
    fi
    OPTION[4]="4 .  $(text 30)"
    OPTION[5]="5 .  $(text 76)"
    OPTION[6]="6 .  $(text 95)"
    OPTION[7]="7 .  $(text 128)"
    OPTION[8]="8 .  $(text 132)"
    OPTION[9]="9 .  $(text 151)"
    OPTION[10]="10.  $(text 167)"
    OPTION[11]="11.  $(text 31)"
    OPTION[12]="12.  $(text 32)"
    OPTION[13]="13.  $(text 33)"
    OPTION[14]="14.  $(text 51)"
    OPTION[15]="15.  $(text 57)"
    if [ "$SYSTEM" = 'Alpine' ] || command -v systemctl >/dev/null 2>&1; then
      local _WD_NOW=$(watchdog_status)
      [ "$_WD_NOW" = '0' ] && OPTION[16]="16.  $(text 182)" || OPTION[16]="16.  $(text 182) [${_WD_NOW} min]"
    fi

    ACTION[1]() { export_list; exit 0; }
    [[ ${STATUS[0]} = "$(text 28)" ]] &&
    ACTION[2]() {
      cmd_systemctl disable argo
      cmd_systemctl status argo &>/dev/null && error " Argo $(text 27) $(text 38) " || info "\n Argo $(text 27) $(text 37)"
    } ||
    ACTION[2]() {
      cmd_systemctl enable argo
      sleep 2
      cmd_systemctl status argo &>/dev/null && info "\n Argo $(text 28) $(text 37)" || error " Argo $(text 28) $(text 38) "
      grep -qs "^${DAEMON_RUN_PATTERN}.*--url" ${ARGO_DAEMON_FILE} && fetch_tunnel_domain quick && export_list
    }

    [[ ${STATUS[1]} = "$(text 28)" ]] &&
    ACTION[3]() {
      cmd_systemctl disable xray
      cmd_systemctl status xray &>/dev/null && error " Xray $(text 27) $(text 38) " || info "\n Xray $(text 27) $(text 37)"
    } ||
    ACTION[3]() {
      cmd_systemctl enable xray
      sleep 2
      cmd_systemctl status xray &>/dev/null && info "\n Xray $(text 28) $(text 37)" || error " Xray $(text 28) $(text 38) "
    }
    ACTION[4]() { change_argo; exit; }
    ACTION[5]() { change_config; exit; }
    ACTION[6]() { change_protocols; exit; }
    ACTION[7]() { change_warp_endpoint; exit; }
    ACTION[8]() { renew_warp_account; exit; }
    ACTION[9]() { change_outbound_prefer; exit; }
    ACTION[10]() { probe_outbound_exit; exit; }
    ACTION[11]() { version; exit; }
    ACTION[12]() { bbr_menu; exit; }
    ACTION[13]() { uninstall; exit; }
    ACTION[14]() { bash <(wget --no-check-certificate -qO- ${GH_PROXY}https://raw.githubusercontent.com/fscarmen/sing-box/main/sing-box.sh) -$L; exit; }
    ACTION[15]() { bash <(wget --no-check-certificate -qO- ${GH_PROXY}https://raw.githubusercontent.com/fscarmen/sba/main/sba.sh) -$L; exit; }
    ACTION[16]() { change_watchdog; exit; }

  else
    OPTION[1]="1.  $(text 77)"
    OPTION[2]="2.  $(text 34)"
    OPTION[3]="3.  $(text 32)"
    OPTION[4]="4.  $(text 51)"
    OPTION[5]="5.  $(text 57)"

    ACTION[1]() { NONINTERACTIVE_INSTALL='noninteractive_install'; fast_install_variables; install_argox; export_list; create_shortcut; exit;}
    ACTION[2]() { install_argox; export_list; create_shortcut; exit; }
    ACTION[3]() { bbr_menu; exit; }
    ACTION[4]() { bash <(wget --no-check-certificate -qO- ${GH_PROXY}https://raw.githubusercontent.com/fscarmen/sing-box/main/sing-box.sh) -$L; exit; }
    ACTION[5]() { bash <(wget --no-check-certificate -qO- ${GH_PROXY}https://raw.githubusercontent.com/fscarmen/sba/main/sba.sh) -$L; exit; }
  fi

  [ "${#OPTION[@]}" -ge '10' ] && OPTION[0]="0 .  $(text 35)" || OPTION[0]="0.  $(text 35)"
  ACTION[0]() { exit; }
}

menu() {
  clear
  echo -e "======================================================================================================================\n"
  info " $(text 17): $VERSION\n $(text 18): $(text 1)\n $(text 19):\n\t $(text 20): $SYS\n\t $(text 21): $(uname -r)\n\t $(text 22): $ARGO_ARCH\n\t $(text 23): $VIRT "
  info "\t IPv4:  $WAN4 $COUNTRY4 $ASNORG4 "
  info "\t IPv6:  $WAN6 $COUNTRY6 $ASNORG6 "
  bbr_probe
  local _bbr_state
  if [ "$BBR_CC" = 'bbr' ]; then _bbr_state=$(text 208); else _bbr_state=$(text 209); fi
  info "\t BBR:   ${BBR_CC} + ${BBR_QDISC} ${_bbr_state} "
  _sv() {
    local s="$1"
    if [ "$L" = 'C' ]; then
      [ "${#s}" -le 2 ] && printf '%s  ' "$s" || printf '%s' "$s"
    else
      printf '%-11s' "$s"
    fi
  }
  local _AV; printf -v _AV '%-26s' "$ARGO_VERSION"
  local _XV; printf -v _XV '%-26s' "$XRAY_VERSION"
  local _NV; printf -v _NV '%-26s' "$NGINX_VERSION"
  info "\t Argo:  $(_sv "${STATUS[0]}")  ${_AV}${ARGO_MEMORY}\t ${ARGO_CHECKHEALTH}\n\t Xray:  $(_sv "${STATUS[1]}")  ${_XV}${XRAY_MEMORY}"
  [ "$IS_NGINX" = 'is_nginx' ] && info "\t Nginx: $(_sv "${STATUS[2]}")  ${_NV}${NGINX_MEMORY}"
  echo -e "\n======================================================================================================================\n"
  for ((b=1;b<${#OPTION[*]};b++)); do hint " ${OPTION[b]} "; done
  hint " ${OPTION[0]} "
  reading "\n $(text 24) " CHOOSE

  if grep -qE "^[0-9]+$" <<< "$CHOOSE" && [ "$CHOOSE" -lt "${#OPTION[*]}" ]; then
    ACTION[$CHOOSE]
  else
    warning " $(text 36) [0-$((${#OPTION[*]}-1))] " && sleep 1 && menu
  fi
}

check_cdn
statistics_of_run-times update argox.sh 2>/dev/null

###### 为了把 tag 后缀从 vless-xhttp 改为 xhttp-h1.1-cdn 做的处理，将于 2026年9月30日移除
if ls $WORK_DIR/inbound.json >/dev/null 2>&1 && grep -q 'vless-xhttp",' $WORK_DIR/inbound.json && [[ "$(date +%Y%m%d)" < "20260930" ]]; then
  sed -i "s/vless-xhttp\",$/${NODE_TAG[7]}\",/g" $WORK_DIR/inbound.json
  base64 -d $WORK_DIR/subscribe/base64 | sed "s/vless-xhttp$/${NODE_TAG[7]}/g" | base64 -w0 > $WORK_DIR/subscribe/base64
  sed -i "s/vless-xhttp\",/${NODE_TAG[7]}\",/g" $WORK_DIR/subscribe/proxies
  base64 -d $WORK_DIR/subscribe/shadowrocket | sed "s/vless-xhttp&obfsParam=/${NODE_TAG[7]}\&obfsParam=/g" | base64 -w0 > $WORK_DIR/subscribe/shadowrocket
fi

###### 为了把原来的 nekobox/v2rayN 合并在一起的内容拆分做的处理，将于 2026年9月30日移除
if [ -s $WORK_DIR/nginx.conf ] && grep -q 'v2rayN|Neko|Throne' $WORK_DIR/nginx.conf; then
  sed -i '/~\*v2rayN|Neko|Throne/s#~\*v2rayN|Neko|Throne[[:space:]]*/base64;#~*v2rayN              /v2rayn;\n    ~*Throne|Neko         /throne;#' /etc/argox/nginx.conf
  [ -s $WORK_DIR/subscribe/base64 ] && rm -f $WORK_DIR/subscribe/base64
  cmd_systemctl restart xray
  export_list >/dev/null 2>&1
fi

# 已安装环境迁移（放在 getopts 前，argox -n / 菜单均会执行）
# 1) nginx: ^/path 会抢匹配 /path-warp → 加 $ 锚定
# 2) outbound: WARP 改用 sockopt.dialerProxy，并加固 wireguard
# 3) 公共 WARP 账号 / 旧 MTU / 域名 endpoint → 注册独立账号并重写 outbound
# 4) systemd unit: Restart=always + StartLimit* 放 [Unit]，避免偶发崩溃后不拉起

# 规范化 systemd unit，返回 0 表示有改动，1 表示无需改动
# 关键点: StartLimitIntervalSec= / StartLimitBurst= 属于 [Unit] 段，写在 [Service] 里
#         在部分 systemd 版本会被忽略，云隧断线/崩溃重启几次后就会进入 failed 且不再拉起
harden_systemd_unit() {
  local _unit="$1" _restart_sec="${2:-3s}" _tmp
  [ -s "$_unit" ] || return 1
  grep -q '^\[Unit\]' "$_unit" || return 1
  _tmp=$(mktemp 2>/dev/null) || return 1
  cp -f "$_unit" "$_tmp" 2>/dev/null || { rm -f "$_tmp"; return 1; }

  # 所有改写都在副本上做，内容没变就不碰原文件
  # （否则 sed -i 会刷新 mtime，systemd 会一直提示 unit 已变更、需 daemon-reload）

  # Restart 策略: 一律 always + 固定间隔
  sed -i -E 's/^Restart=(no|on-failure|on-abnormal|on-abort)$/Restart=always/' "$_tmp"
  grep -qE '^Restart=' "$_tmp" || sed -i '/^\[Service\]/a Restart=always' "$_tmp"
  grep -qE '^RestartSec=' "$_tmp" || sed -i "/^Restart=always/a RestartSec=${_restart_sec}" "$_tmp"

  # 启动限速: 清掉所有段里的旧写法，统一在 [Unit] 段末尾声明为不限制
  # （StartLimit* 属于 [Unit] 段，写在 [Service] 里部分 systemd 版本会忽略）
  if awk '
    /^\[/ {
      if (_in_unit && !_done) { print "StartLimitIntervalSec=0"; print "StartLimitBurst=0"; _done=1 }
      for (_i = 0; _i < _blank; _i++) print ""
      _blank = 0
      _in_unit = ($0 ~ /^\[Unit\][[:space:]]*$/) ? 1 : 0
      print; next
    }
    /^StartLimit(IntervalSec|Burst)=/ { next }
    /^[[:space:]]*$/ { _blank++; next }
    {
      for (_i = 0; _i < _blank; _i++) print ""
      _blank = 0
      print
    }
    END {
      if (_in_unit && !_done) { print "StartLimitIntervalSec=0"; print "StartLimitBurst=0" }
      for (_i = 0; _i < _blank; _i++) print ""
    }
  ' "$_tmp" > "${_tmp}.h" && [ -s "${_tmp}.h" ]; then
    mv -f "${_tmp}.h" "$_tmp"
  else
    rm -f "${_tmp}.h"
  fi

  # 网络就绪依赖
  grep -qE '^After=network-online\.target' "$_tmp" || sed -i 's/^After=network\.target/After=network-online.target/' "$_tmp"
  grep -qE '^After=network-online\.target' "$_tmp" || sed -i '/^\[Unit\]/a After=network-online.target' "$_tmp"
  grep -qE '^Wants=network-online\.target' "$_tmp" || sed -i '/^After=network-online\.target/a Wants=network-online.target' "$_tmp"

  if cmp -s "$_unit" "$_tmp"; then
    rm -f "$_tmp"
    return 1
  fi
  # 用 cat 覆盖写回，保留原文件 inode / 权限 / SELinux 上下文
  cat "$_tmp" > "$_unit"
  rm -f "$_tmp"
  return 0
}

_NEED_RESTART_XRAY=false
_NEED_RESTART_ARGO=false
_NEED_RELOAD_NGINX=false
_NEED_DAEMON_RELOAD=false
if [ -s /etc/systemd/system/argo.service ]; then
  if harden_systemd_unit /etc/systemd/system/argo.service 3s; then
    _NEED_DAEMON_RELOAD=true
    _NEED_RESTART_ARGO=true
  fi
fi
if [ -s /etc/systemd/system/xray.service ]; then
  if harden_systemd_unit /etc/systemd/system/xray.service 3s; then
    _NEED_DAEMON_RELOAD=true
    _NEED_RESTART_XRAY=true
  fi
fi
if [ -s "$WORK_DIR/nginx.conf" ] && grep -Eq 'location ~ \^[^[:space:]]+-(vl|vm|tr|sh|xh)(-warp)? \{' "$WORK_DIR/nginx.conf" 2>/dev/null; then
  sed -i -E 's|(location ~ \^[^[:space:]]+-(vl|vm|tr|sh|xh)(-warp)?) \{|\1$ {|g' "$WORK_DIR/nginx.conf"
  _NEED_RELOAD_NGINX=true
fi
if [ -s "$WORK_DIR/outbound.json" ] && [ -x "$WORK_DIR/jq" ]; then
  _WARP_NEED_REWRITE=false
  # 结构迁移：proxySettings → dialerProxy / 补 noKernelTun
  if ! grep -q '"dialerProxy"[[:space:]]*:[[:space:]]*"wireguard"' "$WORK_DIR/outbound.json" 2>/dev/null \
     || ! grep -q '"noKernelTun"' "$WORK_DIR/outbound.json" 2>/dev/null; then
    _OUT_TMP=$(mktemp 2>/dev/null || echo "$TEMP_DIR/outbound.fix")
    if "$WORK_DIR/jq" '
      .outbounds |= map(
        if .tag == "wireguard" and .protocol == "wireguard" then
          .settings.domainStrategy = (.settings.domainStrategy // "ForceIPv4")
          | .settings.noKernelTun = true
          | .settings.mtu = (.settings.mtu // 1200)
          | .settings.peers |= map(.keepAlive = (.keepAlive // 25))
        elif (.tag == "warp-IPv4" or .tag == "warp-IPv6") then
          del(.proxySettings)
          | .streamSettings.sockopt.dialerProxy = "wireguard"
        else . end
      )
    ' "$WORK_DIR/outbound.json" > "$_OUT_TMP" 2>/dev/null && [ -s "$_OUT_TMP" ]; then
      mv "$_OUT_TMP" "$WORK_DIR/outbound.json"
      _NEED_RESTART_XRAY=true
    else
      rm -f "$_OUT_TMP" 2>/dev/null
    fi
    unset _OUT_TMP
  fi
  # 凭证迁移：公共 key → 独立账号；域名 endpoint / 偏大 MTU → 参数优化
  # 注意：注册失败时不要每次启动都 rewrite+restart
  _CUR_SK=$("$WORK_DIR/jq" -r '.outbounds[]? | select(.tag=="wireguard") | .settings.secretKey // empty' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
  _CUR_EP=$("$WORK_DIR/jq" -r '.outbounds[]? | select(.tag=="wireguard") | .settings.peers[0].endpoint // empty' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
  _CUR_MTU=$("$WORK_DIR/jq" -r '.outbounds[]? | select(.tag=="wireguard") | .settings.mtu // empty' "$WORK_DIR/outbound.json" 2>/dev/null | head -1)
  _HAS_CUSTOM_WARP=false
  [ -s "$CUSTOM_FILE" ] && grep -q "^warpSecretKey=" "$CUSTOM_FILE" 2>/dev/null \
    && ! grep -q "^warpSecretKey=${WARP_SHARED_SECRET_KEY}$" "$CUSTOM_FILE" 2>/dev/null \
    && _HAS_CUSTOM_WARP=true

  if [ -z "${L:-}" ] && [ -s "$CUSTOM_FILE" ]; then
    case "$(awk -F= '/^language=/{print tolower($2)}' "$CUSTOM_FILE" 2>/dev/null)" in
      c|chinese ) L=C ;;
      * ) L=E ;;
    esac
  fi
  L=${L:-E}

  # 公共账号 / 空账号：尝试升级为独立账号；仅在拿到非公共 key 或 custom 已有独立 key 时重写
  if [ -z "$_CUR_SK" ] || [ "$_CUR_SK" = "$WARP_SHARED_SECRET_KEY" ]; then
    if $_HAS_CUSTOM_WARP; then
      _WARP_NEED_REWRITE=true
    else
      ensure_warp_credentials || true
      if [ -n "${WARP_SECRET_KEY:-}" ] && [ "$WARP_SECRET_KEY" != "$WARP_SHARED_SECRET_KEY" ]; then
        _WARP_NEED_REWRITE=true
      fi
    fi
  fi
  # 参数优化：纯 IPv4 主机上 outbound 仍是域名 endpoint 时换成 IP
  # （域名会被解析成 AAAA，wireguard 握手发不出去，WARP 节点全挂）；
  # 有 IPv6 出口的主机保持域名不动，交给 Cloudflare 调度
  if [ -n "$_CUR_EP" ] && ! warp_endpoint_is_ip "$_CUR_EP" && ! has_ipv6; then
    # 用默认 anycast 而不是随机候选：候选池里有握手不回包的地址，随机可能换到坏端点
    _NEW_EP="$WARP_ENDPOINT_DEFAULT"
    if [ -n "$_NEW_EP" ]; then
      WARP_ENDPOINT="$_NEW_EP"
      write_custom 'warpEndpoint' "$_NEW_EP" 2>/dev/null || true
    fi
    _WARP_NEED_REWRITE=true
  fi
  if [ -n "$_CUR_MTU" ] && [ "$_CUR_MTU" -gt 1200 ] 2>/dev/null; then
    _WARP_NEED_REWRITE=true
  fi
  if $_WARP_NEED_REWRITE && [ -s "$WORK_DIR/inbound.json" ]; then
    if write_outbound_json; then
      _NEED_RESTART_XRAY=true
    fi
  fi
  unset _WARP_NEED_REWRITE _CUR_SK _CUR_EP _CUR_MTU _HAS_CUSTOM_WARP _NEW_EP
fi
if $_NEED_RELOAD_NGINX; then
  if command -v nginx >/dev/null 2>&1 && [ -s "$WORK_DIR/nginx.conf" ]; then
    nginx -t -c "$WORK_DIR/nginx.conf" >/dev/null 2>&1 && nginx -s reload >/dev/null 2>&1 \
      || { pgrep -f "nginx: master process" >/dev/null 2>&1 && kill -HUP "$(pgrep -f 'nginx: master process' | head -1)" >/dev/null 2>&1 || true; }
  fi
fi
if $_NEED_DAEMON_RELOAD && command -v systemctl >/dev/null 2>&1; then
  systemctl daemon-reload >/dev/null 2>&1 || true
fi
if $_NEED_RESTART_ARGO; then
  if command -v systemctl >/dev/null 2>&1; then
    systemctl reset-failed argo >/dev/null 2>&1 || true
    if systemctl is-enabled --quiet argo 2>/dev/null || systemctl is-active --quiet argo 2>/dev/null || pgrep -f "$WORK_DIR/cloudflared" >/dev/null 2>&1; then
      systemctl restart argo >/dev/null 2>&1 || systemctl start argo >/dev/null 2>&1 || true
    fi
  elif [ -x /etc/init.d/argo ]; then
    /etc/init.d/argo restart >/dev/null 2>&1 || true
  fi
fi
if $_NEED_RESTART_XRAY; then
  if command -v systemctl >/dev/null 2>&1; then
    systemctl reset-failed xray >/dev/null 2>&1 || true
    if systemctl is-enabled --quiet xray 2>/dev/null || systemctl is-active --quiet xray 2>/dev/null || pgrep -f "$WORK_DIR/xray" >/dev/null 2>&1; then
      systemctl restart xray >/dev/null 2>&1 || systemctl start xray >/dev/null 2>&1 || true
    fi
  elif [ -x /etc/init.d/xray ]; then
    /etc/init.d/xray restart >/dev/null 2>&1 || true
  fi
fi
unset _NEED_RESTART_XRAY _NEED_RESTART_ARGO _NEED_RELOAD_NGINX _NEED_DAEMON_RELOAD

# 传参
[[ "${*,,}" =~ '-e'|'-k' ]] && L=E
[[ "${*,,}" =~ '-c'|'-b'|'-l' ]] && L=C

while getopts ":AaXxTtDdUuNnVvBbRrWwPpIiSsF:f:KkLl" OPTNAME; do
  case "${OPTNAME,,}" in
    a ) select_language; check_system_info; check_install
        [ "${STATUS[0]}" = "$(text 28)" ] && {
          cmd_systemctl disable argo
          cmd_systemctl status argo &>/dev/null && error " Argo $(text 27) $(text 38) " || info "\n Argo $(text 27) $(text 37)"
        } || {
          cmd_systemctl enable argo
          sleep 2
          if cmd_systemctl status argo &>/dev/null; then
            info "\n Argo $(text 28) $(text 37)"
            grep -qs "^${DAEMON_RUN_PATTERN}.*--url" ${ARGO_DAEMON_FILE} && fetch_tunnel_domain quick && export_list
          else
            error " Argo $(text 28) $(text 38) "
          fi
        }; exit 0 ;;

    x ) select_language; check_system_info; check_install
        [ "${STATUS[1]}" = "$(text 28)" ] && {
          cmd_systemctl disable xray
          cmd_systemctl status xray &>/dev/null && error " Xray $(text 27) $(text 38) " || info "\n Xray $(text 27) $(text 37)"
        } || {
          cmd_systemctl enable xray
          sleep 2
          cmd_systemctl status xray &>/dev/null && info "\n Xray $(text 28) $(text 37)" || error " Xray $(text 28) $(text 38) "
        }; exit 0 ;;
    t ) select_language; check_system_info; check_arch; change_argo; exit 0 ;;
    d ) select_language; check_system_info; change_config; exit 0 ;;
    r ) select_language; check_system_info; check_install; change_protocols; exit 0 ;;
    p ) select_language; check_system_info; check_install; change_warp_endpoint; exit 0 ;;
    w ) select_language; check_system_info; check_install; renew_warp_account; exit 0 ;;
    i ) select_language; check_system_info; check_install; change_outbound_prefer; exit 0 ;;
    s ) select_language; check_system_info; check_install; probe_outbound_exit; exit 0 ;;
    u ) select_language; check_system_info; uninstall; exit 0;;
    n ) select_language; check_system_info; export_list; exit 0 ;;
    v ) select_language; check_system_info; check_arch; version; exit 0;;
    b ) select_language; bbr_menu; exit 0 ;;
    f ) NONINTERACTIVE_INSTALL='noninteractive_install'; VARIABLE_FILE=$OPTARG; . $VARIABLE_FILE ;;
    k|l ) NONINTERACTIVE_INSTALL='noninteractive_install'; fast_install_variables ;;
  esac
done

# 旧版本兼容过渡（将于 2026年9月30日移除）：$WORK_DIR 已存在但 custom 文件不存在，说明是旧版本安装，降级运行旧版脚本
if [ -d "$WORK_DIR" ] && [ ! -s "$CUSTOM_FILE" ] && [[ "$(date +%Y%m%d)" < "20260930" ]]; then
  # 读取旧版语言标记（E=英文，C=中文），决定提示语言
  _compat_lang=$(cat "$WORK_DIR/language" 2>/dev/null | tr -d '[:space:]')
  if [ "${_compat_lang^^}" = 'C' ]; then
    warning "[兼容模式] 检测到旧版本安装，将自动切换到旧版脚本运行"
    warning "          此兼容过渡将于 2026年9月30日移除，10秒后自动跳转，按任意键立即跳转"
  else
    warning "[Compatibility Mode] Old installation detected. Switching to legacy script automatically."
    warning "                     This bridge will be removed on 2026-09-30. Auto-switching in 10s, or press any key to skip now."
  fi
exit 2
  for _i in 10 9 8 7 6 5 4 3 2 1; do
    if [ "${_compat_lang^^}" = 'C' ]; then
      echo -ne "\033[33m\033[01m  ${_i} 秒后自动跳转...\033[0m\r"
    else
      echo -ne "\033[33m\033[01m  Auto-switching in ${_i}s...\033[0m\r"
    fi
    read -t 1 -s -r -n1 _compat_key && break
  done
  echo ""
  bash <(wget -qO- https://raw.githubusercontent.com/fscarmen/ArgoX/70ad14d282d63c6b8359e9d75224ab5012d2785a/argox.sh) "$@"
  exit $?
fi

check_root
select_language
check_arch
check_system_info
check_dependencies
[ "$NONINTERACTIVE_INSTALL" != 'noninteractive_install' ] && check_system_ip
check_install
menu_setting
[ "$NONINTERACTIVE_INSTALL" = 'noninteractive_install' ] && ACTION[2] || menu