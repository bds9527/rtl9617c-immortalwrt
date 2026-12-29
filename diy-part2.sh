#!/bin/bash
#
# 基于 P3TERX/Actions-OpenWrt 模板改造
# File name: diy-part2.sh
# Description: RTL9617C OpenWrt DIY script part 2（在 .config 加载之后运行，cwd = openwrt 根目录）
#
#   1) 时区 Asia/Shanghai (CST-8) 及默认 LAN IP (192.168.2.1)
#   2) 校验 files/www/iptv.m3u8 是否被带入（只校验，不生成）
#   3) 移除 frpc、zerotier 和 upnp 附加插件

set -euo pipefail

echo "=========================================="
echo "默认值定制：时区与 LAN IP (diy-part2.sh)"
echo "=========================================="

# ---------------------------------------------------------
# 1. 修改 config_generate 的默认值（首次开机生成的 /etc/config/system 与 network）
# ---------------------------------------------------------
CFG="package/base-files/files/bin/config_generate"

if [ -f "$CFG" ]; then
  sed -i "s/option timezone.*/option timezone 'CST-8'/" "$CFG"
  sed -i "s/option zonename.*/option zonename 'Asia\/Shanghai'/" "$CFG"
  sed -i "s/192\.168\.1\.1/192.168.2.1/g" "$CFG"
  echo "✅ config_generate 默认时区 -> CST-8 / Asia/Shanghai，默认 LAN IP -> 192.168.2.1"
else
  echo "::warning::未找到 $CFG，跳过默认值修改"
fi

# ---------------------------------------------------------
# 2. 校验 IPTV 列表已随 files/ 带入
#    workflow 在上一步已执行 `mv files openwrt/files`，OpenWrt 构建系统会把
#    files/ 的内容原样覆盖进 rootfs。这里只做存在性与内容校验，出问题早报错。
#    → 最终固件里的路径：/www/iptv.m3u8
#    → 访问地址：http://192.168.2
# ---------------------------------------------------------
IPTV="files/www/iptv.m3u8"

if [ -f "$IPTV" ]; then
  if head -n 1 "$IPTV" | grep -q '^#EXTM3U'; then
    echo "✅ IPTV 列表已带入: /www/iptv.m3u8 ($(grep -c '^#EXTINF' "$IPTV") 个频道, $(wc -c < "$IPTV") 字节)"
  else
    echo "::error::$IPTV 首行不是 #EXTM3U，文件可能损坏"
    exit 1
  fi
else
  echo "::warning::files/www/iptv.m3u8 不存在，固件将不含 IPTV 列表"
fi

# ---------------------------------------------------------
# 3. 移除不需要的附加插件（frpc + zerotier + upnp）
# ---------------------------------------------------------
if [ -f ".config" ]; then
  sed -i -E '/^CONFIG_PACKAGE_.*(frpc|zerotier|upnp|miniupnpd)/d' .config
  cat >> .config <<EOF
# CONFIG_PACKAGE_frpc is not set
# CONFIG_PACKAGE_luci-app-frpc is not set
# CONFIG_PACKAGE_zerotier is not set
# CONFIG_PACKAGE_luci-app-zerotier is not set
# CONFIG_PACKAGE_luci-app-upnp is not set
# CONFIG_PACKAGE_miniupnpd is not set
# CONFIG_PACKAGE_miniupnpd-iptables is not set
# CONFIG_PACKAGE_miniupnpd-nftables is not set
EOF
  echo "✅ 已从 .config 移除 frpc、zerotier 和 upnp"
fi

echo "=========================================="
echo "diy-part2.sh 完成"
echo "=========================================="

