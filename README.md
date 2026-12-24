# DTTOS for the Richerlink RH802W (Hathway fibre router)

Status: OpenWrt has started once on a router, from slot 2: the LAN works and
both WiFi networks broadcast. That image had no WiFi calibration. The offsets
are fixed since, and **the fixed image has not run on a router yet**. Going
back to stock has not been tried on one either.
[What was seen](notes/board-facts.md#first-start-on-the-router-2026-12-24),
[installing](notes/going-back-to-stock.md),
[testing from memory with a serial console](notes/first-test.md).

What is confirmed and what is a guess: [notes/board-facts.md](notes/board-facts.md).

## What the image is meant to do

| | |
|---|---|
| 4 LAN ports, WiFi 2.4 and 5 GHz, buttons, lamps | LAN and WiFi start, the rest was never tried |
| USB | in, but no power switch was found, so it may have no power |
| Cortex web UI, VPN, ad blocking and the rest of DTTOS | in |
| Internet | through a LAN port, WiFi or USB |
| Fibre | **no**, left out on purpose: the laser chip is not the Nokia's |
| Phone, TR-069 | **no**, left out: the stock firmware has no driver for a phone port |
| Settings, System, Firmware: slots, keep OpenWrt, return to stock | in, tested on a PC only |
| Hardware NAT | off, never tried here |

OpenWrt goes into slot 2 and the empty 32 MB behind it. The stock firmware in
slot 1 is not touched. If a start of OpenWrt fails, the router is meant to go
back to stock by itself.

## Build

    ./build.sh        # the images, in dist/
    ./ram-image.sh    # then the image for the first test, in dist/ram/

The router is at http://192.168.10.1 (`device/diffconfig`; the bootloader and
stock stay at 192.168.1.1). WiFi is on from the first start, so no cable is needed. `build.sh` makes a
random password once and prints it; it is also in `dist/wifi.txt`. For your own:
`WIFI_KEY=... ./build.sh`. The password is in the images, so do not publish
them. The release workflow has none, and its images start with WiFi off.

The shared source is the parent,
[DTTOS-wrt-main](https://github.com/dtechterminal/DTTOS-wrt-main). This
repository holds only what is different on this router:

| | |
|---|---|
| `device/device.sh` | its name, its images, the packages it must not have |
| `device/openwrt-patches/` | the board itself, which OpenWrt does not have |
| `device/diffconfig` | build settings on top of the shared ones |
| `install/` | installs from the running stock firmware, no serial cable |
| `tests/` | tests that run on a PC |
| `device/files.drop`, `device/files/` | shared files that do not fit, and its own |
| `parent.lock` | the parent commit it is built from |

`parent.lock` names a commit on the parent's branch `feat/child-boards`, the
first one that takes a board from a child. Change it to the commit on the
parent's `main` once that branch is merged.

## Hardware (read from a running unit)

| Part | What it has |
|---|---|
| Chip | EcoNet EN7528, 2 cores / 4 threads (MIPS 1004Kc, little endian) |
| Memory | 256 MB |
| Flash | SPI NAND (Micron), 2 KB pages, 128 KB blocks, 256 MB |
| WiFi | MT7603 (2.4 GHz), MT7663 (5 GHz), both PCIe |
| Fibre | GPON. The laser chip looks like an EN7570 (not opened to confirm) |
| Stock firmware | TrendChip/EcoNet SDK, Linux 3.18.21, Boa web server |

The firmware image is tagged `RH802W_DB_Hathway`. The fibre equipment ID is `RL802W`.

The maker is Richerlink. The Nokia G-2425G port (`g2425g-openwrt`) uses the same chip and WiFi. Its
laser is a UX3320, so its laser code does not fit here.

## The dump

`backups/` is not in git: it holds passwords, serial numbers and keys.
Every partition was read twice and matched. Checksums: `SHA256SUMS`.

## Rules

- The dumped unit is the owner's main internet. Do not reboot or flash it.
- Test on a second unit, best with a serial console.
- No passwords, serial numbers, MAC addresses or WAN addresses in git.

DTTOS is based on OpenWrt. OpenWrt is a registered trademark of Software
Freedom Conservancy. DTTOS is not affiliated with or endorsed by OpenWrt,
Software Freedom Conservancy, Richerlink or Hathway.
