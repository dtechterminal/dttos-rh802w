#!/bin/bash
# Hathway's TR-069 login from the stock settings in the flash, run on a PC with
# the built image's own programs and a made-up "romfile".
#
#   tests/stock-tr069.sh [sysupgrade image]
set -euo pipefail
cd "$(dirname "$0")/.."
. tests/image.sh
open_image "${1:-}"

start new
romfile() { # ACS URL, user, password
	printf '<ROMFILE><Cwmp>\n<Entry Active="Yes" acsUrl="%s" acsUserName="%s" acsPassword="%s" conReqPath="/tr69" />\n</Cwmp></ROMFILE>\n' "$@" | gzip -c >"$r/tmp/mtd"
	head -c 4096 /dev/zero | tr '\0' '\377' >>"$r/tmp/mtd"
}
run() { inside 'RH821GWV_TEST_MTD=/tmp/mtd /usr/libexec/g2425g-cwmp/stock/hathway' 2>/dev/null || true; }
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: '$2', not '$3'"; fail=1; fi; }
field() { python3 -I -c 'import json,sys; print(json.load(sys.stdin)[sys.argv[1]])' "$1"; }

romfile http://cwmp.hathway.com:8088 user-example 'pw$ex&1'
check "the user name" "$(run | field username)" user-example
check "the password" "$(run | field password)" 'pw$ex&1'
romfile http://acs.example.net/ user-example pw-example
check "another provider's settings: nothing" "$(run)" ""
romfile http://cwmp.hathway.com:8088 user-example ''
check "no password: nothing" "$(run)" ""
romfile http://cwmp.hathway.com:8088 'a\b' pw-example
check "a name that breaks the output: nothing" "$(run)" ""
: >"$r/tmp/mtd"
check "an empty flash: nothing" "$(run)" ""
[ "$fail" = 0 ] && echo "all passed"
exit "$fail"
