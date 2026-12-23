# DTTOS for the Richerlink RH802W (Hathway fibre router)

Status: the first images build and pass the parent's image checks. **Nothing
here has run on a router, and nothing may be flashed yet.** The next step is a
first test on a second unit: from memory with a serial console
([notes/first-test.md](notes/first-test.md)), or without one
([notes/going-back-to-stock.md](notes/going-back-to-stock.md)).

What is confirmed and what is a guess: [notes/board-facts.md](notes/board-facts.md).

## What the image is meant to do

| | |
|---|---|
| 4 LAN ports, WiFi 2.4 and 5 GHz, buttons, lamps | drivers and settings are in, never tried |
| USB | in, but no power switch was found, so it may have no power |
| Cortex web UI, VPN, ad blocking and the rest of DTTOS | in |
| Internet | through a LAN port, WiFi or USB |
| Fibre | **no**, left out on purpose: the laser chip is not the Nokia's |
| Phone, TR-069 | **no**, left out |
| Hardware NAT | off, never tried here |

OpenWrt goes into slot 2 and the empty 32 MB behind it. The stock firmware in
slot 1 is not touched. If a start of OpenWrt fails, the router is meant to go
back to stock by itself.

## Build

    ./build.sh        # the images, in dist/
    ./ram-image.sh    # then the image for the first test, in dist/ram/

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
| Flash | SPI NAND, 2 KB pages, 128 KB blocks, probably 128 MB |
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
