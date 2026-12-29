#!/bin/sh
# 在 macOS 上创建（或更新）Canon LBP2900 直通打印队列：
# 系统通过 CUPS socket 后端把 PDF 原始字节发到 Windows 接收端的 9100 端口。
#
# 用法: ./setup-mac-queue.sh <Windows-IP> [队列名]
# 例如: ./setup-mac-queue.sh 192.168.1.100
set -e

IP="${1:-}"
QUEUE="${2:-Canon_LBP2900}"

if [ -z "$IP" ]; then
    echo "用法: $0 <Windows-IP> [队列名]  例如: $0 192.168.1.100" >&2
    exit 1
fi

DIR="$(cd "$(dirname "$0")" && pwd)"
PPD="$DIR/Canon_LBP2900_Passthrough.ppd"

if [ ! -f "$PPD" ]; then
    echo "找不到 PPD 文件: $PPD" >&2
    exit 1
fi

echo "==> 检查 $IP:9100 是否可达"
if command -v nc >/dev/null 2>&1; then
    if nc -z -G 3 "$IP" 9100 2>/dev/null; then
        echo "    9100 端口可达"
    else
        echo "    警告: 无法连接 $IP:9100 —— Windows 端接收器可能尚未安装或未运行"
    fi
fi

echo "==> 配置打印队列 $QUEUE -> socket://$IP:9100"
lpadmin -p "$QUEUE" -E \
    -v "socket://$IP:9100" \
    -P "$PPD" \
    -D "Canon LBP2900" \
    -L "Windows print bridge $IP"

echo "==> 设为默认打印机"
lpadmin -d "$QUEUE"

echo "==> 当前状态"
lpstat -p "$QUEUE" || true
lpstat -v || true
lpstat -d || true

echo
echo "完成。现在可以直接打印 PDF 了（macOS 应用打印默认输出 PDF）。"
