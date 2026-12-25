#!/bin/bash
# Build this router's firmware on a PC, from the parent commit in parent.lock.
#
#   ./build.sh [stages of the parent's ci/build.sh]
#
#   PARENT_DIR   the parent checkout (default ./parent, cloned when missing).
#                One you name yourself is used as it is, at any commit
#   PARENT_URL   where to clone it from
#   OPENWRT_DIR  the OpenWrt tree (default ./openwrt)
#   DIST         where the images go (default ./dist)
#   WIFI_KEY     the WiFi password of the first start (letters and digits, 8 to
#                63). Default: the one of the last build, or a new random one.
#                It is in the images: do not publish them. DIST/wifi.txt has it
set -euo pipefail
cd "$(dirname "$0")"
TOP=$PWD
pin=$(grep -Eo '^[0-9a-f]{40}$' parent.lock)
if [ -z "${PARENT_DIR:-}" ]; then
	PARENT_DIR=$TOP/parent
	[ -d "$PARENT_DIR/.git" ] || git clone "${PARENT_URL:-https://github.com/dtechterminal/DTTOS-wrt-main.git}" "$PARENT_DIR"
	git -C "$PARENT_DIR" cat-file -e "$pin^{commit}" 2>/dev/null || git -C "$PARENT_DIR" fetch origin
	git -C "$PARENT_DIR" checkout -q --detach "$pin"
elif [ "$(git -C "$PARENT_DIR" rev-parse HEAD)" != "$pin" ]; then
	echo "note: $PARENT_DIR is not at parent.lock ($pin)" >&2
fi
# the links in install.sh and the release notes: ours, not the parent's default
export REPO=${REPO:-dtechterminal/dttos-rh821gwv-dg}
export DEVICE_DIR=$TOP/device OPENWRT_DIR=${OPENWRT_DIR:-$TOP/openwrt} DIST=${DIST:-$TOP/dist}

# WiFi on from the first start (device/files/etc/board.d/03_rh821gwv_wifi). Not in
# git, so the release workflow's images have no password and WiFi off.
keyfile=device/files/etc/rh821gwv-wifi-key
key=${WIFI_KEY:-$(cat "$keyfile" 2>/dev/null || true)}
[ -n "$key" ] || key=$(head -c 4000 /dev/urandom | LC_ALL=C tr -dc 'a-hjkmnp-z2-9' | cut -c1-12)
[[ $key =~ ^[A-Za-z0-9]{8,63}$ ]] || { echo "WIFI_KEY must be 8 to 63 letters and digits" >&2; exit 1; }
(umask 077 && printf '%s\n' "$key" > "$keyfile")

"$PARENT_DIR/ci/build.sh" "$@"
if [ -d "$DIST" ]; then
	ssid=$(sed -n 's/^ucidef_set_wireless all \([^ ]*\) .*/\1/p' device/files/etc/board.d/03_rh821gwv_wifi)
	ip=$(sed -n 's/^CONFIG_TARGET_PREINIT_IP="\(.*\)"$/\1/p' device/diffconfig)
	(umask 077 && printf 'WiFi name: %s\nPassword:  %s\nThen open: http://%s\n' "$ssid" "$key" "$ip" > "$DIST/wifi.txt")
	cat "$DIST/wifi.txt"
fi
