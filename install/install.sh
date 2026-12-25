#!/bin/sh
# Runs on the STOCK firmware of the RH821GWV-DG whose dump install/prepare.py has
# checked. It writes OpenWrt to slot 2, compares it, and only then tells the
# bootloader to start slot 2. Slot 1 is not touched. Old BusyBox: plain sh.
cd "`dirname $0`" || exit 1
MTD=${MTD:-/userfs/bin/mtd}
SLOT=25165824
FLAG=2097152

stop() { echo "STOP: $*"; exit 1; }
dev() { sed -n "s/^\(mtd[0-9]*\): .*\"$1\"\$/\/dev\/\1/p" /proc/mtd; }

for f in slot2.bin blank mtd.txt boot.old reserve.old reserve.new flag0 flag1; do
	[ -s $f ] || stop "$f is missing"
done
S2=`dev tclinux_slave`
RA=`dev reservearea`
BL=`dev bootloader`
YA=`dev yaffs`

# this unit, unchanged since its dump, and started from slot 1
cat /proc/mtd > mtd.now
cmp mtd.txt mtd.now || stop "not the unit of the dump (partitions)"
cmp boot.old $BL || stop "not the unit of the dump (bootloader)"
cmp reserve.old $RA || stop "not the unit of the dump, or it does not start from slot 1"

# The rest of an earlier OpenWrt behind slot 2 would mix with the new one
yaffs_blank() {
	# 256 blocks. The stock shell cannot count
	for a in 1 2 3 4; do for b in 1 2 3 4; do for c in 1 2 3 4; do for d in 1 2 3 4; do
		cat blank
	done; done; done; done | cmp - $YA > /dev/null 2>&1
}
[ -n "$YA" ] || stop "no yaffs partition"
if ! yaffs_blank; then
	echo "Erasing what an earlier OpenWrt left behind slot 2."
	$MTD erase yaffs > erase.log 2>&1
	yaffs_blank || stop "the yaffs partition could not be erased. The router still starts the stock firmware."
fi

echo "Writing slot 2. This takes some minutes. Do not switch off."
ok=
for i in 1 2 3; do
	$MTD writeflash slot2.bin $SLOT 0 tclinux_slave > write.log 2>&1
	if cmp slot2.bin $S2; then ok=1; break; fi
	echo "slot 2 differs, attempt $i"
done
[ -n "$ok" ] || stop "slot 2 could not be written. The router still starts the stock firmware."

$MTD writeflash flag1 1 $FLAG reservearea > flag.log 2>&1
if cmp reserve.new $RA; then
	echo "Done. Switch the router off and on, then join its WiFi (dist/wifi.txt on the PC) or connect a PC by cable."
	exit 0
fi
$MTD writeflash flag0 1 $FLAG reservearea >> flag.log 2>&1
cmp reserve.old $RA && stop "the start flag could not be set. The router still starts the stock firmware."
stop "reservearea is not as it was. DO NOT SWITCH OFF. Write reserve.old back first."
