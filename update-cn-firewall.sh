#!/usr/bin/env bash
set -euo pipefail

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

V4_URL="${CN_V4_URL:-https://www.ipdeny.com/ipblocks/data/aggregated/cn-aggregated.zone}"
curl -fsSL --max-time 30 "$V4_URL" -o "$TMP_DIR/cn_v4.txt"

V4_COUNT=$(grep -cE '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/[0-9]+$' "$TMP_DIR/cn_v4.txt" || true)
if [ "$V4_COUNT" -lt 1000 ]; then
    echo "Downloaded IPv4 list looks incomplete (v4=$V4_COUNT), aborting." >&2
    exit 1
fi

install -m 0644 "$TMP_DIR/cn_v4.txt" /etc/cn-firewall-v4.txt
/usr/local/sbin/cn-fw apply
echo "Updated Mainland China IPv4 list ($V4_COUNT ranges) and applied rules."
