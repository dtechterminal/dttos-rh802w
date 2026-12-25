#!/bin/bash
# The web UI's firmware page on a PC: the built image's own ubusd, rpcd, ucode
# and shell under qemu-mipsel-static, with this checkout's device/files.
#
#   - "Keep OpenWrt" and "Return to stock" (rh821gwv-slot.uc) against the real
#     boot-guard and made-up flash, called over ubus as the page does
#   - the updater: which image it looks for, that it refuses a Nokia release,
#     and that it asks this router's own repository
#
# Made up: the flash, "mtd", "reboot" and the uptime. So nothing here proves
# that the mark is written on a router, or that stock starts.
#
#   tests/web-firmware-page.sh [sysupgrade image]
set -euo pipefail
cd "$(dirname "$0")/.."
. tests/image.sh
open_image "${1:-}"

start page
mkdir -p "$r/fake/proc" "$r/fake/bin"
cat >"$r/fake/proc/mtd" <<'EOF'
dev:    size   erasesize  name
mtd2: 01800000 00020000 "tclinux"
mtd3: 00420000 00020000 "tclinux_kernel"
mtd4: 00020000 00020000 "bootmark"
EOF
cat >"$r/fake/bin/mtd" <<'EOF'
#!/bin/sh
[ "$*" = "-q write - bootmark" ] && [ ! -e /fake/readonly ] && cat >/dev/mtd4
EOF
rm "$r/sbin/reboot"	# a link to busybox
cat >"$r/sbin/reboot" <<'EOF'
#!/bin/sh
echo "reboot $*" >>/fake/events
EOF
chmod 755 "$r/fake/bin/mtd" "$r/sbin/reboot"
echo 'HDR2 stock firmware' >"$r/dev/mtd2"

cat >"$r/fake/run.sh" <<'EOF'
export PATH=/fake/bin:$PATH BOOT_GUARD_PROC=/fake/proc
fail=0
mkdir -p /var/run/ubus
ubusd -s /var/run/ubus/ubus.sock & upid=$!
sleep 1
rpcd >/dev/null 2>&1 & rpid=$!
ubus -t 30 wait_for g2425g.slot || { echo "FAIL the page's backend did not load"; kill $upid $rpid; exit 1; }

mark() { printf 'RH802W-BOOT:%s' "$1" >/dev/mtd4; }
up() { echo "$1.00 0" >/fake/proc/uptime; }
watch() { stop; sleep 600 & wpid=$!; echo $wpid >/tmp/boot-guard.pid; }
stop() { [ -z "$wpid" ] || { kill $wpid; wait $wpid; } 2>/dev/null; wpid=; rm -f /tmp/boot-guard.pid; }
wpid=
call() { ans=$(ubus -t 30 call g2425g.slot "$@" 2>&1); }
has() { # what, then jsonfilter path=value
	local what=$1 x v bad=; shift
	for x in "$@"; do
		v=$(jsonfilter -s "$ans" -e "@.${x%%=*}" 2>/dev/null)
		[ "$v" = "${x#*=}" ] || bad="$bad ${x%%=*} is '$v', not '${x#*=}'"
	done
	if [ -z "$bad" ]; then echo "ok   $what"; else echo "FAIL $what:$bad"; fail=1; fi
}
flash() { # what, mark on flash
	local m=$(cut -c13-16 /dev/mtd4)
	if [ "$m" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1: the mark is $m, not $2"; fail=1; fi
}
events() { # what, wanted
	local e=$(cat /fake/events 2>/dev/null)
	if [ "$e" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1: '$e', not '$2'"; fail=1; fi
}

up 100
mark GOOD; call status
has "good: OpenWrt stays" available=true state=committed next_slot=B default_slot=B record.commit=1 record.next_active=1 record.active=1 record.image0_is_valid=1 deadman.armed=false max_fail=1
mark USE1; watch; call status
has "just installed: trial, counted down" state=trial next_slot=A default_slot=A deadman.armed=true deadman.remaining=500 deadman.window=600
up 700; call status
has "the count never goes below 0" deadman.remaining=0
up 100; mark USE2; call status
has "later start, still judged: committed" state=committed default_slot=B next_slot=A deadman.armed=false
stop; call status
has "later start, not judged any more: trial" state=trial next_slot=A deadman.armed=false
mark STOP; call status
has "stock chosen: trial" state=trial next_slot=A default_slot=A
mark TRY1; call status
has "the stub did not run: unknown" state=unknown
mark XXXX; call status
has "strange mark: unknown" state=unknown next_slot=A

mark USE1; watch
call keep '{}'; has "keep, no argument: only a dry run" ok=true dry_run=true
call keep '{"dry_run":true}'; has "keep, dry run" ok=true dry_run=true
flash "keep, dry run: nothing written" USE1
call keepalive; has "more time: refused" ok=false deadman.armed=true
call keep '{"dry_run":false}'; has "keep" ok=true dry_run=false status.state=committed "save_dir=the system log"
flash "keep: written" GOOD
if [ -e /tmp/boot-guard.pid ] || kill -0 $wpid 2>/dev/null; then echo "FAIL keep: the watch still runs"; fail=1; else echo "ok   keep: the watch has ended"; fi
wpid=

call revert '{"dry_run":true}'; has "return, dry run" ok=true dry_run=true rebooting=false
flash "return, dry run: nothing written" GOOD
echo 'none' >/dev/mtd2
call revert '{"dry_run":false}'; has "return without a stock firmware: refused" ok=false rebooting=false
flash "return without a stock firmware: nothing written" GOOD
echo 'HDR2 stock firmware' >/dev/mtd2
touch /fake/readonly
call revert '{"dry_run":false}'; has "return, flash not writable: says so" ok=false rebooting=false
sleep 1; events "return, flash not writable: no restart" ""
rm /fake/readonly
call revert '{"dry_run":false}'; has "return" ok=true rebooting=true
flash "return: written" STOP
sleep 1; events "return: restarts after 3 seconds" "reboot -d 3"

echo 'dev:    size   erasesize  name' >/fake/proc/mtd
call status; has "started from memory: nothing to manage" available=false
call revert '{"dry_run":false}'; has "started from memory: return refused" ok=false

# the web session's rights: root gets them, a session without the group not
sid() { jsonfilter -s "$1" -e @.ubus_rpc_session; }
may() { ubus call session access "{\"ubus_rpc_session\":\"$1\",\"scope\":\"ubus\",\"object\":\"g2425g.slot\",\"function\":\"$2\"}" | jsonfilter -e @.access; }
s=$(sid "$(ubus call session login '{"username":"root","password":""}')")
for f in status keep revert keepalive; do
	if [ "$(may "$s" $f)" = true ]; then echo "ok   root may call $f"; else echo "FAIL root may not call $f"; fail=1; fi
done
s=$(sid "$(ubus call session create)")
if [ "$(may "$s" revert)" = true ]; then echo "FAIL anybody may call revert"; fail=1; else echo "ok   without a login: no"; fi

stop; kill $rpid $upid
exit $fail
EOF
inside "exec sh /fake/run.sh" || fail=1

# ---- the updater
start updater
cat >"$r/fake.uc" <<'EOF'
import * as up from 'cortex.update';
const NOKIA = 'openwrt-econet-en7528-nokia_g-2425g-squashfs-sysupgrade.bin';
const OWN = 'openwrt-econet-en7528-richerlink_rh821gwv-dg-squashfs-sysupgrade.bin';
let bad = 0;
function eq(got, want, what) {
	if (got === want) return print(`ok   ${what}\n`);
	print(`FAIL ${what}: ${got}, not ${want}\n`);
	bad = 1;
}
const release = (names) => sprintf('%J', { tag_name: 'v2099.1.1', assets: map(names, (n) => ({ name: n, size: 1000,
	browser_download_url: `https://github.com/x/y/releases/download/v2099.1.1/${n}` })) });

eq(up.board(), 'richerlink,rh821gwv-dg', 'updater: the board');
eq(up.asset(), OWN, 'updater: the image it looks for');
eq(up.load_settings().repo, 'dtechterminal/dttos-rh821gwv-dg', 'updater: the repository');
eq(up.parse_release(release([ NOKIA, up.SUMS, up.INSTALLER ]), false, up.asset()).error,
	`release v2099.1.1 has no ${OWN}`, 'updater: a Nokia release is refused');
eq(up.parse_release(release([ NOKIA, OWN, up.SUMS ]), false, up.asset()).asset?.name, OWN, 'updater: takes its own out of both');
exit(bad);
EOF
# as at a first start: the package's defaults, then ours
inside 'cd /etc/uci-defaults; for f in 50-cortex-update-repo 51-rh821gwv-update-repo; do ( . ./$f ); done; ucode /fake.uc' || fail=1
name=$(basename "$img")
if [ "$name" = openwrt-econet-en7528-richerlink_rh821gwv-dg-squashfs-sysupgrade.bin ]; then echo "ok   the build makes that image"
else echo "note: $name was renamed, not compared with the name the updater looks for"; fi
inside 'uci set cortex-update.settings.repo=me/fork; uci commit cortex-update; . /etc/uci-defaults/51-rh821gwv-update-repo' || true
is "updater: a repository of the owner's own is kept" me/fork cortex-update.settings.repo

[ $fail = 0 ] && echo "all passed"
exit $fail
