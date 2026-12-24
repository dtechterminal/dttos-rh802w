#!/bin/sh
# tests/live/ppe-deadman on a PC, with stand-ins for the router's tools.
cd "$(dirname "$0")" || exit 1
D=$PWD/live/ppe-deadman
t=$(mktemp -d) || exit 1
trap 'rm -rf "$t"' EXIT
mkdir "$t/bin"
fail=0
tool() { cat >"$t/bin/$1"; chmod 755 "$t/bin/$1"; }
# every sleep is ten seconds of the router's life; the PC is there until $t/pc
# shellcheck disable=SC2016
{
tool sleep <<'EOF'
#!/bin/sh
u=$(($(cut -d. -f1 "$T/uptime") + 10)); echo "$u.00 0" >"$T/uptime"
[ "$u" -lt "$(cat "$T/pc")" ] && echo "$u" >"$T/alive"
[ "$u" -ge 2000 ] && rm -f "$T/self"
exit 0
EOF
tool reboot <<'EOF'
#!/bin/sh
cut -d. -f1 "$T/uptime" >"$T/rebooted"
EOF
}
for x in logger sync; do printf '#!/bin/sh\nexit 0\n' | tool $x; done

check() { # what, PPE loaded, PC gone at, restart at, switch after
	local got sw
	rm -f "$t/rebooted" "$t/alive"; touch "$t/self"
	echo on >"$t/state"; echo "$2" >"$t/param"; echo "$3" >"$t/pc"; echo "60.00 0" >"$t/uptime"
	T=$t PATH="$t/bin:$PATH" ALIVE=$t/alive STATE=$t/state SELF=$t/self PARAM=$t/param UPTIME=$t/uptime \
		sh -c '. "$1"; start; wait' sh "$D"
	got=$(cat "$t/rebooted" 2>/dev/null || echo none) sw=$(cat "$t/state")
	if [ "$got $sw" = "$4 $5" ]; then echo "ok   $1"
	else echo "FAIL $1: restart $got, switch $sw"; fail=1; fi
}
check "the PC answers all the time" Y 9999 none on
check "it never answers: off at 700 s" Y 0 700 off
check "it goes away: off 300 s later" Y 1000 1290 off
check "no PPE on this start: nothing" N 0 none on
exit $fail
