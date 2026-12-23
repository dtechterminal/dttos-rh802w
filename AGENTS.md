# Working on rh802w-openwrt

Read `README.md` first for the hardware, flash layout and rules.

- The dumped router is the owner's main internet: never reboot, flash or
  change it. Read from the dump in `backups/` instead.
- `backups/` holds secrets. Never commit it or quote passwords, serial
  numbers, MAC addresses or WAN addresses from it.
- Nothing here is tested on hardware. Say so in notes and commits.
