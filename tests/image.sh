# Sourced by the tests that run the built image's own programs on a PC: its
# root filesystem under qemu-mipsel-static, with the files of this checkout's
# device/files on top. Bash, from the top of the repository.
#
#   open_image [FILE]    unpack a sysupgrade image (default: the one in dist/)
#                        to $t/rom; $t is removed at the end
#   start NAME           a new router, $r
#   inside 'SCRIPT'      run a script in it
#   is WHAT WANTED OPT   compare a uci option; sets $fail

fail=0

open_image() {
	local unsq
	img=${1:-$(ls dist/*-squashfs-sysupgrade.bin)}
	unsq=$(command -v unsquashfs || echo "$PWD/openwrt/staging_dir/host/bin/unsquashfs")
	qemu=$(command -v qemu-mipsel-static) || { echo "needs qemu-mipsel-static" >&2; exit 1; }
	t=$(mktemp -d)
	trap 'chmod -R u+rwX "$t"; rm -rf "$t"' EXIT
	tar -xOf "$img" --wildcards '*/root' > "$t/root.sqfs"
	"$unsq" -q -n -no-xattrs -ignore-errors -d "$t/rom" "$t/root.sqfs" >/dev/null 2>&1 || true
	[ -x "$t/rom/bin/busybox" ] || { echo "cannot unpack $img" >&2; exit 1; }
	cp -a device/files/. "$t/rom/"
	start check
	inside true || { echo "cannot run MIPS programs here: needs Linux 6.7 or later" >&2; exit 1; }
}

start() { r=$t/$1; cp -a "$t/rom" "$r"; mkdir -p "$r/tmp/sysinfo" "$r/tmp/lock"; echo richerlink,rh821gwv-dg >"$r/tmp/sysinfo/board_name"; echo RH821GWV-DG >"$r/tmp/sysinfo/model"; }

# The kernel is told about MIPS programs in a user namespace only (Linux 6.7 or
# later), so no root and nothing left on the PC
export magic=':mipsel:M::\x7fELF\x01\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x08\x00:\xff\xff\xff\xff\xff\xff\xff\x00\x00\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff:'
inside() {
	# shellcheck disable=SC2016
	unshare -rm sh -c 'mount -t binfmt_misc none /proc/sys/fs/binfmt_misc &&
		printf "%s\n" "$magic$2:F" >/proc/sys/fs/binfmt_misc/register &&
		for d in null urandom; do : >"$1/dev/$d" && mount --bind "/dev/$d" "$1/dev/$d" || exit 1; done &&
		mount --rbind /proc "$1/proc" &&
		exec chroot "$1" /bin/sh -c "export PATH=/usr/sbin:/usr/bin:/sbin:/bin; $3"' sh "$r" "$qemu" "$1"
}

is() { # what, wanted, option
	local v
	v=$(inside "uci -q get $3" || true)
	if [ "$v" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1: $3 is '$v', not '$2'"; fail=1; fi
}
