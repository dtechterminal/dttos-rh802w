# Working on dttos-rh821gwv-dg

Read `README.md` and `notes/board-facts.md` first: hardware, flash layout, rules.

- The dumped router is the owner's main internet: never reboot, flash or
  change it. Read from the dump in `backups/` instead.
- Images built here hold the WiFi password of the first start (`dist/wifi.txt`,
  `device/files/etc/rh821gwv-wifi-key`). Never commit or publish either. Never
  start with an open WiFi: root has no password yet. After a change there run
  `tests/first-boot-wifi.sh`. After a change to the fibre settings of the first
  start: `tests/first-boot-fibre.sh`.
- Hathway's TR-069 login stays in the router: `device/files/usr/libexec/g2425g-cwmp/stock/hathway`
  reads it from romfile. Never commit or quote it. After a change there run
  `tests/stock-tr069.sh`.
- `backups/` holds secrets. Never commit it or quote passwords, serial
  numbers, MAC addresses or WAN addresses from it.
- This repository is public. The status table in `README.md` says what works on
  a router and what does not: change it, with its date, in the same commit as
  the thing it describes. Say so wherever something is not tested on hardware.
- This repository holds only what is different on this router. A change that
  suits every router goes into the parent, DTTOS-wrt-main.
- The laser must never transmit by accident. Never the Nokia's laser driver in
  the image (`DROP_PACKAGES`, `DROP_FILES`; the build checks it). GPIO 16
  high holds the laser off, low lets it send: only the fibre driver may drive
  it low, and only while the exchange asks for it.
- bootloader, romfile, slot 1 and reservearea stay read-only.
- Every start of OpenWrt must end in stock when it fails, without a serial
  cable: `notes/going-back-to-stock.md`. After a change there run
  `tests/boot-guard.sh` and `tests/web-firmware-page.sh`. Do not change the
  stub without running it against the bootloader's code in an emulator.
- After a change to `device/openwrt-patches/`, the tree in `openwrt/` must have
  the same commits, or be deleted: the build compares them.
