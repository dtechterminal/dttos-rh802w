#!/bin/bash
# The first start's settings, run on a PC: the built image's own root
# filesystem and programs under qemu-mipsel-static, with two made-up radios.
# It shows that WiFi is on, with its password, and that the setup page still
# opens. It has no real radio, so not that the WiFi works.
#
#   tests/first-boot-wifi.sh [sysupgrade image]
set -euo pipefail
cd "$(dirname "$0")/.."
img=${1:-$(ls dist/*-squashfs-sysupgrade.bin)}
unsq=$(command -v unsquashfs || echo "$PWD/openwrt/staging_dir/host/bin/unsquashfs")
qemu=$(command -v qemu-mipsel-static)
t=$(mktemp -d)
trap 'chmod -R u+rwX "$t"; rm -rf "$t"' EXIT
tar -xOf "$img" --wildcards '*/root' > "$t/root.sqfs"
"$unsq" -q -n -no-xattrs -ignore-errors -d "$t/rom" "$t/root.sqfs" >/dev/null 2>&1 || true
[ -s "$t/rom/etc/board.d/03_rh802w_wifi" ] || { echo "no /etc/board.d/03_rh802w_wifi in $img" >&2; exit 1; }
fail=0

# start NAME: a new router $t/NAME
start() { r=$t/$1; cp -a "$t/rom" "$r"; mkdir -p "$r/tmp/sysinfo" "$r/tmp/lock"; echo richerlink,rh802w >"$r/tmp/sysinfo/board_name"; echo RH802W >"$r/tmp/sysinfo/model"; }
# inside: run a script in it. The kernel is told about MIPS programs in a user
# namespace only (Linux 6.7 or later), so no root and nothing left on the PC
export magic=':mipsel:M::\x7fELF\x01\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x08\x00:\xff\xff\xff\xff\xff\xff\xff\x00\x00\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff:'
inside() {
	# shellcheck disable=SC2016
	unshare -rm sh -c 'mount -t binfmt_misc none /proc/sys/fs/binfmt_misc &&
		printf "%s\n" "$magic$2:F" >/proc/sys/fs/binfmt_misc/register &&
		: >"$1/dev/null" && mount --bind /dev/null "$1/dev/null" && mount --rbind /proc "$1/proc" &&
		exec chroot "$1" /bin/sh -c "export PATH=/usr/sbin:/usr/bin:/sbin:/bin; $3"' sh "$r" "$qemu" "$1"
}
# what the drivers would report. "wifi config" starts from board-base.json each
# time and finds no radio on a PC, so they go in there
radios='{ "phy0": { "path": "pci0000:00/0000:00:00.0", "info": { "antenna_rx": 3, "antenna_tx": 3, "bands": { "2G": { "ht": true, "max_width": 40, "default_channel": 1 } }, "radios": [] } },
"phy1": { "path": "pci0001:00/0001:00:00.0", "info": { "antenna_rx": 3, "antenna_tx": 3, "bands": { "5G": { "ht": true, "vht": true, "max_width": 80, "default_channel": 36 } }, "radios": [] } } }'
plug='ucode -e '\''let fs = require("fs"); let p = "/etc/board-base.json"; let b = json(fs.readfile(p)); b.wlan ??= {}; for (let k, v in json(fs.readfile("/tmp/radios"))) b.wlan[k] = v; fs.writefile(p, sprintf("%J", b));'\'
defaults='cd /etc/uci-defaults; for f in 81_* 82_luci-cortex-setup 98_rh802w-lan 99-rh802w-defaults; do ( . ./$f ); done'
is() { # what, wanted, option
	local v
	v=$(inside "uci -q get $3" || true)
	if [ "$v" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1: $3 is '$v', not '$2'"; fail=1; fi
}
on() {
	local x
	for x in 0 1; do
		is "$1: radio $x is on" 0 "wireless.default_radio$x.disabled"
		is "$1: radio $x name" DTTOS-RH802W "wireless.default_radio$x.ssid"
		is "$1: radio $x has WPA2" psk2 "wireless.default_radio$x.encryption"
		is "$1: radio $x password" "$key" "wireless.default_radio$x.key"
		is "$1: radio $x country" IN "wireless.radio$x.country"
		is "$1: radio $x is on the LAN" lan "wireless.default_radio$x.network"
	done
}

start early
inside true || { echo "cannot run MIPS programs here: needs qemu-mipsel-static and Linux 6.7 or later" >&2; exit 1; }
key=$(cat "$t/rom/etc/rh802w-wifi-key")
echo "$radios" >"$r/tmp/radios"
inside "/bin/config_generate; $plug; $defaults" >/dev/null 2>&1
on "first start"
is "first start: the setup page opens" "" cortex.setup.done
is "first start: LAN address" 192.168.10.1/24 network.lan.ipaddr
inside "uci set network.lan.ipaddr=192.168.77.1/24; uci commit network; uci set wireless.default_radio0.ssid=mine; uci set wireless.default_radio1.disabled=1; uci commit wireless; $defaults; /sbin/wifi config" >/dev/null 2>&1
is "after an upgrade: own address kept" 192.168.77.1/24 network.lan.ipaddr
is "after an upgrade: own name kept" mine wireless.default_radio0.ssid
is "after an upgrade: switched off stays off" 1 wireless.default_radio1.disabled

start late
echo "$radios" >"$r/tmp/radios"
inside "/bin/config_generate; $defaults; $plug; /sbin/wifi config" >/dev/null 2>&1
on "radios found late"

start nokey
rm -f "$r/etc/rh802w-wifi-key"
echo "$radios" >"$r/tmp/radios"
inside "/bin/config_generate; $plug; $defaults" >/dev/null 2>&1
is "image without a password: WiFi off" 1 wireless.default_radio0.disabled
is "image without a password: WiFi off, 5 GHz" 1 wireless.default_radio1.disabled

[ $fail = 0 ] && echo "all passed"
exit $fail
