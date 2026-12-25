#!/bin/bash
# Build the image for the first test: plain OpenWrt that runs from memory and
# does not write flash (notes/first-test.md). Run it after ./build.sh, in the
# same OpenWrt tree. The result goes to dist/ram/.
#
# It has the same kernel, drivers, board files, address and WiFi as the
# real image, without the DTTOS packages and settings: all of DTTOS does not fit. The kernel
# unpacks itself to 16 MB, and the image is loaded below that.
set -euo pipefail
cd "$(dirname "$0")"
TOP=$PWD
O=${OPENWRT_DIR:-$TOP/openwrt} DIST=${DIST:-$TOP/dist} JOBS=${JOBS:-$(nproc)}
. device/device.sh
[ -f "$O/.config" ] && [ -d "$O/files" ] || { echo "run ./build.sh first" >&2; exit 1; }
[ ! -e "$O/.config.full" ] || { echo "$O/.config.full is left from a stopped run: put it and files.full back first" >&2; exit 1; }

# the real image's settings, overlay and images, all put back at the end
cp "$O/.config" "$O/.config.full"
mv "$O/files" "$O/files.full"
rm -rf "$O/targets.full"
cp -a "$O/bin/targets" "$O/targets.full"
trap 'mv "$O/.config.full" "$O/.config"; rm -rf "$O/files" "$O/bin/targets"
	mv "$O/files.full" "$O/files"; mv "$O/targets.full" "$O/bin/targets"' EXIT

# the same address, and WiFi on from the start, here too
mkdir -p "$O/files/etc/board.d" "$O/files/etc/uci-defaults"
cp -p device/files/etc/uci-defaults/98_rh821gwv-lan "$O/files/etc/uci-defaults/"
cp -p device/files/etc/board.d/03_rh821gwv_wifi "$O/files/etc/board.d/"
cp -p device/files/etc/rh821gwv-wifi-key "$O/files/etc/"

# Kernel modules stay as =m, so that the kernel is configured the same. The
# other packages go back to OpenWrt's defaults for the board.
sed -E -e 's/^(CONFIG_PACKAGE_kmod-[^=]*)=y$/\1=m/' \
	-e '/^(# )?CONFIG_PACKAGE_kmod-/b' -e '/^(# )?CONFIG_PACKAGE_/d' \
	-e '/^(# )?CONFIG_TARGET_(ROOTFS_INITRAMFS|ROOTFS_SQUASHFS|MULTI_PROFILE|econet_en7528_DEVICE_.*)[ =]/d' \
	"$O/.config.full" > "$O/.config"
want="kmod-econet-eth kmod-mt7603 kmod-mt7615e kmod-mt7663-firmware-ap kmod-usb3
kmod-usb-ledtrig-usbport kmod-leds-gpio kmod-gpio-button-hotplug nand-utils"
for p in $want; do
	sed -i "/^CONFIG_PACKAGE_$p=m\$/d" "$O/.config"
	echo "CONFIG_PACKAGE_$p=y" >> "$O/.config"
done
# As the only one of "multiple devices": with a single device OpenWrt makes
# the other boards' initramfs images too, and one of them is too big.
cat >> "$O/.config" <<EOF
CONFIG_TARGET_MULTI_PROFILE=y
CONFIG_TARGET_DEVICE_econet_en7528_DEVICE_$DEVICE=y
CONFIG_TARGET_ROOTFS_INITRAMFS=y
# CONFIG_TARGET_ROOTFS_SQUASHFS is not set
EOF
make -C "$O" defconfig >/dev/null
for p in $want; do
	grep -qx "CONFIG_PACKAGE_$p=y" "$O/.config" || { echo "$p is not selected" >&2; exit 1; }
done
! grep -E "^CONFIG_PACKAGE_($DROP_PACKAGES)=y" "$O/.config" || { echo "a package this board must not have (above)" >&2; exit 1; }
make -C "$O" -j"$JOBS" || make -C "$O" -j1 V=s

img=$O/bin/targets/econet/en7528/openwrt-econet-en7528-$DEVICE-initramfs-kernel.bin
[ -s "$img" ] || { echo "no initramfs image (too big?)" >&2; exit 1; }
rm -rf "$DIST/ram"
mkdir -p "$DIST/ram"
cp "$img" "$DIST/ram/rh821gwv-ram.bin"
(cd "$DIST/ram" && sha256sum rh821gwv-ram.bin | tee SHA256SUMS && ls -l)
