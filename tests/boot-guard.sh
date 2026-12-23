#!/bin/sh
# device/files/sbin/boot-guard on a PC, with stand-ins for the router's tools.
cd "$(dirname "$0")/.." || exit 1
G=$PWD/device/files/sbin/boot-guard
t=$(mktemp -d) || exit 1
trap 'rm -rf "$t"' EXIT
mkdir -p "$t/bin" "$t/proc/self" "$t/dev"
fail=0 n=0

cat >"$t/proc/mtd" <<EOF
dev:    size   erasesize  name
mtd3: 00420000 00020000 "tclinux_kernel"
mtd4: 00020000 00020000 "bootmark"
EOF
tool() { cat >"$t/bin/$1"; chmod 755 "$t/bin/$1"; }
# shellcheck disable=SC2016
{
tool mtd <<'EOF'
#!/bin/sh
[ -e "$T/readonly" ] && exit 1
[ "$*" = "-q write - bootmark" ] || exit 1
cat >"$T/mark"
EOF
tool dd <<'EOF'
#!/bin/sh
[ "$1" = if=/dev/mtd4 ] || exit 1
head -c 16 "$T/mark"
EOF
tool pidof <<'EOF'
#!/bin/sh
grep -qx "$1" "$T/running"
EOF
tool ip <<'EOF'
#!/bin/sh
case "$*" in
*neigh*) cat "$T/neigh" ;;
*addr*) cat "$T/addr" ;;
esac
EOF
tool reboot <<'EOF'
#!/bin/sh
echo reboot >>"$T/events"
kill "$PPID"
EOF
# every sleep is ten seconds of the router's life
tool sleep <<'EOF'
#!/bin/sh
u=$(cut -d. -f1 "$T/proc/uptime"); echo "$((u + 10)).00 0" >"$T/proc/uptime"
[ -x "$T/at" ] && "$T/at" "$((u + 10))"
exit 0
EOF
}
for x in logger ubus jsonfilter ping sync; do printf '#!/bin/sh\nexit 0\n' | tool $x; done

# go STATE: one start with this mark; $t/at may change things on the way
go() {
	rm -f "$t/events"
	printf 'RH802W-BOOT:%s' "$1" >"$t/mark"
	echo "20.00 0" >"$t/proc/uptime"
	T=$t PATH="$t/bin:$PATH" BOOT_GUARD_PROC=$t/proc sh "$G" run >/dev/null 2>&1
}
check() { # what, mark, rebooted?
	local m r=no
	n=$((n + 1))
	m=$(cut -c13-16 "$t/mark")
	[ -e "$t/events" ] && r=yes
	if [ "$m" = "$2" ] && [ "$r" = "$3" ]; then echo "ok   $1"
	else echo "FAIL $1: mark $m, restart $r"; fail=1; fi
}
good() {
	rm -f "$t/readonly" "$t/at"
	printf 'dropbear\nuhttpd\n' >"$t/running"
	echo '3: br-lan inet 192.168.1.1/24' >"$t/addr"
	echo '192.168.1.10 lladdr 02:00:00:00:00:01 REACHABLE' >"$t/neigh"
}

good; go USE1; check "first start, a PC on the LAN: stays" GOOD no
good; : >"$t/neigh"; go USE1; check "first start, nobody answers: stock" USE1 yes
good; echo '192.168.1.10 lladdr 02:00:00:00:00:01 STALE' >"$t/neigh"; go USE1; check "first start, the PC no longer answers: stock" USE1 yes
good; : >"$t/addr"; go USE1; check "first start, no LAN address: stock" USE1 yes
good; echo dropbear >"$t/running"; go USE1; check "first start, no web server: stock" USE1 yes
good; : >"$t/neigh"; go USE2; check "later start, nobody connected: stays" GOOD no
good; echo dropbear >"$t/running"; go USE2; check "later start, web server switched off: stays" GOOD no
good; : >"$t/running"; go USE2; check "later start, no way in: stock" USE2 yes
good; : >"$t/addr"; go USE2; check "later start, no address: stock" USE2 yes
good; touch "$t/readonly"; go USE1; check "mark cannot be written: no restart, stock next time" USE1 no
good; go TRY1; check "the stub did not run: hands off" TRY1 no
good; : >"$t/neigh"
# shellcheck disable=SC2016
printf '#!/bin/sh\n[ "$1" -lt 400 ] || echo "192.168.1.10 lladdr 02:00:00:00:00:01 REACHABLE" >"$T/neigh"\n' >"$t/at"; chmod 755 "$t/at"
go USE1; check "a PC plugged in after six minutes: stays" GOOD no
good
# up for 30 seconds of every minute: never 60 in a row
# shellcheck disable=SC2016
printf '#!/bin/sh\nif [ $(($1 %% 60)) -lt 30 ]; then echo dropbear; echo uhttpd; fi >"$T/running"\n' >"$t/at"; chmod 755 "$t/at"
go USE1; check "services that keep dying: stock" USE1 yes
good

cmd() { T=$t PATH="$t/bin:$PATH" BOOT_GUARD_PROC=$t/proc sh "$G" "$@" >/dev/null 2>&1; }
printf 'RH802W-BOOT:USE1' >"$t/mark"; rm -f "$t/events"; cmd keep; check "keep" GOOD no
cmd stock; check "stock" STOP no
printf 'dev:\n' >"$t/proc/mtd"; printf 'RH802W-BOOT:USE1' >"$t/mark"; cmd run; check "started from memory: nothing" USE1 no

[ $fail = 0 ] && echo "all $n passed"
exit $fail
