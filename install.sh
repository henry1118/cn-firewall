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
        apk add --no-cache "${missing[@]}" bash ca-certificates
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
After=local-fs.target network-pre.target nftables.service firewalld.service ufw.service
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
else
    echo "Warning: systemd not detected; auto-start on boot was not configured." >&2
    echo "Please add '/usr/local/sbin/cn-fw apply' to your init system (e.g. /etc/local.d/ on Alpine)." >&2
fi

/usr/local/sbin/update-cn-firewall.sh

echo ""
echo "Installation complete! Current status:"
/usr/local/sbin/cn-fw status

SSH_SRC_IP="${SSH_CONNECTION:-${SSH_CLIENT:-}}"
SSH_SRC_IP="${SSH_SRC_IP%% *}"
if [ -n "$SSH_SRC_IP" ] && [ "$(cat /etc/cn-firewall.mode 2>/dev/null || echo block)" = "block" ]; then
    if python3 - "$SSH_SRC_IP" << 'PYEOF'
import ipaddress, sys
try:
    ip = ipaddress.ip_address(sys.argv[1])
    if ip.version != 4:
        sys.exit(1)
    with open("/etc/cn-firewall-whitelist.txt") as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith("#") and ip in ipaddress.ip_network(line, strict=False):
                sys.exit(1)
    with open("/etc/cn-firewall-v4.txt") as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith("#") and ip in ipaddress.ip_network(line, strict=False):
                sys.exit(0)
except Exception:
    pass
sys.exit(1)
PYEOF
    then
        echo "" >&2
        echo "==================================================================" >&2
        echo "WARNING: Your current SSH IP ($SSH_SRC_IP) is in the Mainland China" >&2
        echo "IPv4 blocklist and NOT in the whitelist!" >&2
        echo "Your current session remains connected, but NEW SSH connections" >&2
        echo "from this IP will be BLOCKED if you disconnect or reboot." >&2
        echo "To whitelist your current IP now, run:" >&2
        echo "  sudo /usr/local/sbin/cn-fw whitelist add $SSH_SRC_IP" >&2
        echo "==================================================================" >&2
    fi
fi
