#!/bin/bash
# The fibre settings of the first start, run on a PC like first-boot-wifi.sh:
# the built image's own programs, with a made-up "reservearea".
#
#   tests/first-boot-fibre.sh [sysupgrade image]
set -euo pipefail
cd "$(dirname "$0")/.."
. tests/image.sh
open_image "${1:-}"

[ ! -e "$t/rom/usr/sbin/omcid" ] && { echo "no fibre in $img" >&2; exit 1; }
flash() { # serial, password: 12 and 10 characters
	dd if=/dev/zero bs=64k count=36 2>/dev/null >"$r/tmp/mtd"
	printf %s "$1" | dd of="$r/tmp/mtd" bs=1 seek=$((0x14029c)) conv=notrunc 2>/dev/null
	printf %s "$2" | dd of="$r/tmp/mtd" bs=1 seek=$((0x1402bc)) conv=notrunc 2>/dev/null
}
run='export RH802W_TEST_MTD=/tmp/mtd; logger() { :; }; cd /etc/uci-defaults; for f in 88-rh802w-fibre 89-g2425g-fibre-wan 98_rh802w-lan; do ( . ./$f ); done'

start new
flash TEST0123ABCD secret1234
inside "/bin/config_generate; $run" >/dev/null 2>&1
is "serial number from the flash" TEST0123ABCD g2425g-gpon.identity.serial
is "PLOAM password from the flash" secret1234 g2425g-gpon.identity.ploam_password
m=$(stat -c %a "$r/etc/config/g2425g-gpon")
if [ "$m" = 600 ]; then echo "ok   only root can read them"; else echo "FAIL mode $m"; fail=1; fi
is "answers like the stock firmware" rh802w g2425g-omci.profile.mib
is "no settings from the exchange" 0 g2425g-omci.main.apply
is "two firmware banks" "" g2425g-omci.@image[2]
is "the second bank" V2.1.1P1T6 g2425g-omci.@image[1].version
is "the Internet is on the fibre" pon0 network.wan.device
is "no spanning tree on the LAN" 0 network.@device[0].stp

inside "uci set g2425g-gpon.identity.serial=MINE00000001; uci set g2425g-omci.profile.equipment_id=mine; uci commit; $run" >/dev/null 2>&1
is "an own serial number stays" MINE00000001 g2425g-gpon.identity.serial
is "own answers stay" mine g2425g-omci.profile.equipment_id

start empty
flash '' ''
inside "/bin/config_generate; $run" >/dev/null 2>&1
is "nothing in the flash: nothing made up" "" g2425g-gpon.identity.serial

[ $fail = 0 ] && echo "all passed"
exit $fail
