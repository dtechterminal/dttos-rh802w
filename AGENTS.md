# Working on dttos-rh802w

Read `README.md` and `notes/board-facts.md` first: hardware, flash layout, rules.

- The dumped router is the owner's main internet: never reboot, flash or
  change it. Read from the dump in `backups/` instead.
- `backups/` holds secrets. Never commit it or quote passwords, serial
  numbers, MAC addresses or WAN addresses from it.
- Nothing here is tested on hardware. Say so in notes and commits.
