#!/usr/bin/env bash
set -euo pipefail

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

if [ -n "${CN_V4_URL:-}" ]; then
    URLS=("$CN_V4_URL")
else
    URLS=(
        "https://www.ipdeny.com/ipblocks/data/aggregated/cn-aggregated.zone"
        "https://raw.githubusercontent.com/17mon/china_ip_list/master/china_ip_list.txt"
        "https://ispip.clang.cn/all_cn_cidr.txt"
    )
fi

USED_URL=""
V4_COUNT=0

for url in "${URLS[@]}"; do
    echo "Fetching Mainland China IPv4 list from: $url" >&2
    if ! curl -fsSL --connect-timeout 10 --max-time 25 "$url" -o "$TMP_DIR/cn_v4.raw"; then
        echo "Warning: failed to download from $url, trying next source..." >&2
        continue
    fi

    tr -d '\r' < "$TMP_DIR/cn_v4.raw" \
        | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/[0-9]+$' \
        > "$TMP_DIR/cn_v4.txt" || true

    V4_COUNT=$(wc -l < "$TMP_DIR/cn_v4.txt" | tr -d ' ')
    if [ "$V4_COUNT" -ge 1000 ]; then
        USED_URL="$url"
        break
    fi

    echo "Warning: IPv4 list from $url looks incomplete (v4=$V4_COUNT), trying next source..." >&2
done

if [ -z "$USED_URL" ]; then
    echo "Error: failed to download a valid Mainland China IPv4 list from all sources." >&2
    exit 1
fi

install -m 0644 "$TMP_DIR/cn_v4.txt" /etc/cn-firewall-v4.txt
/usr/local/sbin/cn-fw apply
echo "Updated Mainland China IPv4 list ($V4_COUNT ranges from $USED_URL) and applied rules."
