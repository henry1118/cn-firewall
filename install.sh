#!/usr/bin/env bash
set -euo pipefail

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    echo "Please run as root (e.g. sudo bash install.sh)." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

install_deps() {
    local missing=()
    command -v nft >/dev/null 2>&1 || missing+=(nftables)
    command -v python3 >/dev/null 2>&1 || missing+=(python3)
    command -v curl >/dev/null 2>&1 || missing+=(curl)

    if [ "${#missing[@]}" -eq 0 ]; then
        return 0
    fi

    echo "Installing missing packages: ${missing[*]}"
    if command -v apt-get >/dev/null 2>&1; then
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -qq
        apt-get install -y -qq "${missing[@]}" ca-certificates
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y -q "${missing[@]}" ca-certificates
    elif command -v yum >/dev/null 2>&1; then
        yum install -y -q "${missing[@]}" ca-certificates
    elif command -v apk >/dev/null 2>&1; then
        apk add --no-cache "${missing[@]}" ca-certificates
    else
        echo "Unsupported package manager. Please install: ${missing[*]}" >&2
        exit 1
    fi
}

install_deps

install -d -m 0755 /usr/local/sbin /usr/local/bin
install -m 0755 "$SCRIPT_DIR/cn-fw" /usr/local/sbin/cn-fw
install -m 0755 "$SCRIPT_DIR/update-cn-firewall.sh" /usr/local/sbin/update-cn-firewall.sh
ln -sf /usr/local/sbin/cn-fw /usr/local/bin/cn-fw

if [ ! -f /etc/cn-firewall.mode ]; then
    echo "block" > /etc/cn-firewall.mode
fi
touch /etc/cn-firewall-whitelist.txt

if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    cat << 'EOF' > /etc/systemd/system/cn-firewall.service
[Unit]
Description=Mainland China IPv4 nftables firewall (cn-fw)
After=network-pre.target
Before=network.target

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/cn-fw apply
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
    systemctl enable cn-firewall.service >/dev/null 2>&1 || true
fi

/usr/local/sbin/update-cn-firewall.sh

echo ""
echo "Installation complete! Current status:"
cn-fw status
