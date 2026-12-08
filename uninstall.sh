#!/usr/bin/env bash
set -euo pipefail

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    echo "Please run as root (e.g. sudo bash uninstall.sh)." >&2
    exit 1
fi

if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    systemctl disable --now cn-firewall.service >/dev/null 2>&1 || true
    rm -f /etc/systemd/system/cn-firewall.service
    systemctl daemon-reload
fi

if command -v nft >/dev/null 2>&1; then
    nft delete table inet cn_firewall 2>/dev/null || true
fi

rm -f /usr/local/bin/cn-fw /usr/local/sbin/cn-fw /usr/local/sbin/update-cn-firewall.sh
rm -f /etc/cn-firewall.nft /etc/cn-firewall-v4.txt /etc/cn-firewall.mode /etc/cn-firewall-whitelist.txt

echo "cn-firewall has been uninstalled."
