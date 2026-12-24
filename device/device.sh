# Richerlink RH802W (EcoNet EN7528, like the G-2425G): what the parent's
# ci/build.sh needs to know to build our image for it. Sourced by bash.
# Hardware, flash and what is confirmed: notes/board-facts.md.

DEVICE=richerlink_rh802w
# the name in the release title (build-child.yml reads this line)
PRODUCT="Richerlink RH802W"

# The board is not in OpenWrt: its profile, device tree and base-files
# entries are in openwrt-patches/, on top of the parent's.
PROFILES="richerlink_rh802w"

# Packages of the G-2425G config left out here:
# - the fibre: this board's laser chip looks like an EN7571, not the
#   G-2425G's UX3320, so our laser driver must never be on it;
# - the phone port and everything on top of it (Asterisk, TR-069): the
#   unit we have has no phone port. Some models do; that is not started.
DROP_PACKAGES='(kmod-)?g2425g-(gpon|omci|onu|optics|pon|sif|fxs|voice|cwmp|ims|dxs)[a-z0-9-]*|(kmod-)?en75xx-[a-z0-9-]+|asterisk[a-z0-9-]*|easycwmp|lib(opencore-amr|vo-amr)[a-z]*'

# The .trx: kernel in the first 4 MB, one block with the start mark
# (rh802w-boot-guard), UBI behind it. It is written linearly
# into slot 2 (stock tclinux_slave), so it must fit those 24 MB.
TRX_UBI_AT=$((0x420000))
TRX_MAX=$((0x1800000))
