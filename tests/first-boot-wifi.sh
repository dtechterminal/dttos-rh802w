#!/bin/bash
# The first start's settings, run on a PC: the built image's own root
# filesystem and programs under qemu-mipsel-static, with two made-up radios.
# It shows that WiFi is on, with its password, and that the setup page still
# opens. It has no real radio, so not that the WiFi works.
#
#   tests/first-boot-wifi.sh [sysupgrade image]
set -euo pipefail
cd "$(dirname "$0")/.."
. tests/image.sh
open_image "${1:-}"
[ -s "$t/rom/etc/board.d/03_rh821gwv_wifi" ] || { echo "no /etc/board.d/03_rh821gwv_wifi in $img" >&2; exit 1; }

# what the drivers would report. "wifi config" starts from board-base.json each
# time and finds no radio on a PC, so they go in there
radios='{ "phy0": { "path": "pci0000:00/0000:00:00.0", "info": { "antenna_rx": 3, "antenna_tx": 3, "bands": { "2G": { "ht": true, "max_width": 40, "default_channel": 1 } }, "radios": [] } },
"phy1": { "path": "pci0001:00/0001:00:00.0", "info": { "antenna_rx": 3, "antenna_tx": 3, "bands": { "5G": { "ht": true, "vht": true, "max_width": 80, "default_channel": 36 } }, "radios": [] } } }'
plug='ucode -e '\''let fs = require("fs"); let p = "/etc/board-base.json"; let b = json(fs.readfile(p)); b.wlan ??= {}; for (let k, v in json(fs.readfile("/tmp/radios"))) b.wlan[k] = v; fs.writefile(p, sprintf("%J", b));'\'
defaults='cd /etc/uci-defaults; for f in 81_* 82_luci-cortex-setup 94-rh821gwv-country 98_rh821gwv-lan 99-rh821gwv-defaults; do ( . ./$f ); done'
on() {
	local x
	for x in 0 1; do
		is "$1: radio $x is on" 0 "wireless.default_radio$x.disabled"
		is "$1: radio $x name" DTTOS-RH821GWV-DG "wireless.default_radio$x.ssid"
		is "$1: radio $x has WPA2" psk2 "wireless.default_radio$x.encryption"
		is "$1: radio $x password" "$key" "wireless.default_radio$x.key"
		is "$1: radio $x country" IN "wireless.radio$x.country"
		is "$1: radio $x is on the LAN" lan "wireless.default_radio$x.network"
	done
}

start early
key=$(cat "$t/rom/etc/rh821gwv-wifi-key")
echo "$radios" >"$r/tmp/radios"
inside "/bin/config_generate; $plug; $defaults" >/dev/null 2>&1
on "first start"
is "first start: the setup page opens" "" cortex.setup.done
is "first start: LAN address" 192.168.10.1/24 network.lan.ipaddr
inside "uci set network.lan.ipaddr=192.168.77.1/24; uci commit network; uci set wireless.default_radio0.ssid=mine; uci set wireless.default_radio1.disabled=1; uci commit wireless; $defaults; /sbin/wifi config" >/dev/null 2>&1
is "after an upgrade: own address kept" 192.168.77.1/24 network.lan.ipaddr
is "after an upgrade: own name kept" mine wireless.default_radio0.ssid
is "after an upgrade: switched off stays off" 1 wireless.default_radio1.disabled

# the country: cortex.setup.country is its home, 94-rh821gwv-country
country() { # what, home, radio0, radio1, then wanted: home and both radios
	inside "uci set cortex.setup.country=$2; uci set wireless.radio0.country=$3; uci set wireless.radio1.country=$4; uci commit; $defaults" >/dev/null 2>&1
	is "country, $1: home" "$5" cortex.setup.country
	is "country, $1: radio 0" "$6" wireless.radio0.country
	is "country, $1: radio 1" "$7" wireless.radio1.country
}
country "an upgrade changes nothing" DE DE DE DE DE DE
country "the radios lost it" DE '' '' DE DE DE
country "one radio lost it" DE DE '' DE DE DE
country "the radios are back at the image's own" DE IN IN DE DE DE
country "changed under Settings, System" DE US US US US US
country "the radios disagree" DE US IN DE DE DE
country "never picked" '' FR FR '' FR FR

start late
echo "$radios" >"$r/tmp/radios"
inside "/bin/config_generate; $defaults; $plug; /sbin/wifi config" >/dev/null 2>&1
on "radios found late"

start nokey
rm -f "$r/etc/rh821gwv-wifi-key"
echo "$radios" >"$r/tmp/radios"
inside "/bin/config_generate; $plug; $defaults" >/dev/null 2>&1
is "image without a password: WiFi off" 1 wireless.default_radio0.disabled
is "image without a password: WiFi off, 5 GHz" 1 wireless.default_radio1.disabled

[ $fail = 0 ] && echo "all passed"
exit $fail
