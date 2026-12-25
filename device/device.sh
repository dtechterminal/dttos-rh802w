# Richerlink RH821GWV-DG (EcoNet EN7528, like the G-2425G): what the parent's
# ci/build.sh needs to know to build our image for it. Sourced by bash.
# Hardware, flash and what is confirmed: notes/board-facts.md.

DEVICE=richerlink_rh821gwv-dg
# the name in the release title (build-child.yml reads this line)
PRODUCT="Richerlink RH821GWV-DG"

# The board is not in OpenWrt: its profile, device tree and base-files
# entries are in openwrt-patches/, on top of the parent's.
PROFILES="richerlink_rh821gwv-dg"

# Packages of the G-2425G config left out here:
# - the G-2425G's laser driver (UX3320) and the receive-only fibre tools. This
#   board has an EN7571; its driver comes in through g2425g-gpon-onu;
# - the phone port's drivers and the calls on top of it (Asterisk): the unit
#   we have has no phone port. Some models do; that is not started. The phone
#   settings package itself stays: bridge mode and TR-069 need it.
DROP_PACKAGES='(kmod-)?g2425g-(fxs|ims|dxs)[a-z0-9-]*|kmod-g2425g-(optics|optics-en7571|onu-optics|pon-phy|gpon-rxmon)|(kmod-)?en75xx-[a-z0-9-]+|asterisk[a-z0-9-]*|lib(opencore-amr|vo-amr)[a-z]*'
# The same as files: the build looks into the finished image for them
DROP_FILES='/(gpon-rxmon|ux3320[a-z-]*|en7571|phy-airoha-xpon|phy-airoha-xpon-en7528|drv_tapi_dxs|slic-dxs[a-z0-9-]*)\.ko$|^usr/s?bin/asterisk$'

# The .trx: kernel in the first 4 MB, one block with the start mark
# (rh821gwv-boot-guard), UBI behind it. It is written linearly
# into slot 2 (stock tclinux_slave), so it must fit those 24 MB.
TRX_UBI_AT=$((0x420000))
TRX_MAX=$((0x1800000))
