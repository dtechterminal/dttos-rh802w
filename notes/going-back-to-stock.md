# Going back to stock by itself, and installing without a serial cable

Tried on one router (2026-12-24): the installer, a good first start, going back
by hand, and going back by itself after each of these:

- a kernel crash in the trial start;
- all processor cores frozen with interrupts off in the trial start, which only
  the hardware watchdog can end: stock answered 90 seconds later;
- a start without a root filesystem, after OpenWrt had been marked good: stock
  answered 85 seconds after the restart.

Not tried: a damaged kernel. There the bootloader alone decides, and if it did
not, only a serial cable would help.

## How it works

The bootloader's choice stays on slot 2. In front of our kernel sits a small
stub (`rh821gwv-boot-guard.c` in the OpenWrt patch), and behind the kernel one
flash block with a mark.

1. The stub starts the hardware watchdog (30 seconds).
2. It reads the mark. `TRY1` (just installed) or `GOOD` (worked last time): it
   changes the mark to "used" and starts OpenWrt.
3. Anything else means that the last start did not end well. It sets the
   bootloader's choice to slot 1, with the bootloader's own routine, and
   resets. Stock starts.
4. OpenWrt writes `GOOD` when it can be reached (`/sbin/boot-guard`).

So every start is a single try:

| What goes wrong | What happens |
|---|---|
| Our kernel is damaged | the bootloader starts slot 1 (it always did that) |
| The kernel hangs | watchdog reset after 30 s, then stock |
| It crashes, or finds no flash or no root filesystem | restart or watchdog within 3 minutes, then stock |
| It runs, but cannot be reached for 10 minutes | restart, then stock |
| It is switched off before the mark says `GOOD` | stock at the next start |

"Can be reached", on the first start after an install or upgrade: the LAN has
its address, SSH and the web server run for a minute, and **a device on the
LAN has answered**. That can be a PC on a cable or a device on the router's
WiFi, which is the same network. Without one, stock comes back after 10
minutes. Later starts need only an address and SSH or the web server.

By hand: `boot-guard status`, `boot-guard keep`, `boot-guard stock` (the next
start is stock). Or switch the router off about 20 seconds after switching it
on, and on again.

Once stock is back it stays. OpenWrt has to be installed again, with a new copy
of the flash: stock's list of partitions depends on what is in slot 2, and the
installer compares it. It erases what the old OpenWrt left behind slot 2.

## What it cannot save

- **Damage outside slot 2.** Nothing in the image writes to the bootloader,
  slot 1 or the factory data, but a bug could.
- **A crash later on**, after `GOOD`: the router restarts into OpenWrt again.
- **The stub itself failing.** It needs flash code of the bootloader we have
  seen. With another one it calls nothing, and there is no way back. The
  installer refuses such a unit. That it works on the real flash chip is not
  proven: the emulator has no flash chip.
- **WiFi that does not come up**, when there is no cable either. Nobody can
  connect then, so stock comes back after 10 minutes. The published images
  start with WiFi off: they need a cable.
- **The laser.** The device tree holds it off until the fibre driver starts. For
  a first test of a new kernel still leave the fibre unplugged with the cap on.

If one of these happens, only a serial cable helps. **So not on a router you
need.**

## Installing without a serial cable

On a second unit, from its running stock firmware. It needs a shell on it, as
for the dump.

1. Copy the unit's whole flash to the PC: `/proc/mtd` as `proc_mtd.txt`, every
   partition as `mtd<N>-<name>.bin`. Do it twice and compare.
2. On the PC:

       install/prepare.py DUMP_DIR dist/openwrt-econet-en7528-richerlink_rh821gwv-dg-squashfs-tclinux.trx OUT_DIR

   It stops when the unit is not like the one we know: bootloader, partitions,
   slot 1's checksum and kernel length, start flag, yaffs empty or from OpenWrt. The output
   holds data of that unit: do not share it.
3. Copy `OUT_DIR` to `/tmp/owrt` on the router and run
   `sh /tmp/owrt/install.sh`. It checks that it is the unit of the dump, writes
   slot 2, compares it, and only then sets the start flag. When it says STOP
   the router still starts stock, unless it says not to switch it off.
4. Switch the router off and on. Within 10 minutes connect a PC to a LAN
   socket by cable. With an image you built yourself you can join its WiFi
   instead (name and password are in `dist/wifi.txt`); the published ones have
   WiFi off.
   Stay connected and open http://192.168.10.1. A phone may leave a WiFi without
   Internet by itself: switch its mobile data off and choose to stay.
   The setup page asks for a root password and your own WiFi name and password.
5. `boot-guard status` on the router (SSH) should say that OpenWrt stays.

The first test from memory ([first-test.md](first-test.md)) is still the safer
way, because it writes nothing. It needs the serial console.
