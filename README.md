# DTTOS for the Richerlink RH802W (Hathway fibre router)

Status: firmware dumped, first build in progress. **Nothing here has run on a
real router, and nothing may be flashed yet.**

Board details: [notes/board-facts.md](notes/board-facts.md). The shared source is
the parent, [DTTOS-wrt-main](https://github.com/dtechterminal/DTTOS-wrt-main).

## Hardware (read from a running unit)

| Part | What it has |
|---|---|
| Chip | EcoNet EN7528, 2 cores / 4 threads (MIPS 1004Kc, little endian) |
| Memory | 256 MB |
| Flash | SPI NAND, 2 KB pages, 128 KB blocks, 92.75 MB in partitions |
| WiFi | MT7603 (2.4 GHz), MT7663 (5 GHz), both PCIe |
| Fibre | GPON. The laser chip looks like an EN7570 (not opened to confirm) |
| Stock firmware | TrendChip/EcoNet SDK, Linux 3.18.21, Boa web server |

The firmware image is tagged `RH802W_DB_Hathway`. The fibre equipment ID is `RL802W`.

The maker is Richerlink. The Nokia G-2425G port (`g2425g-openwrt`) uses the same chip and WiFi. Its
laser is a UX3320, so its laser code does not fit here.

## Stock flash layout

| mtd | Name | Size | Notes |
|---|---|---|---|
| 0 | bootloader | 256 KB | `7528DRAMC V1.7` |
| 1 | romfile | 256 KB | settings, gzip XML |
| 4 | tclinux | 24 MB | firmware slot 1, `HDR2` header, V2.1.5-42588 |
| 7 | tclinux_slave | 24 MB | firmware slot 2, V2.1.1P1T6 / 41148 |
| 8 | yaffs | 32 MB | empty |
| 9 | config | 2 MB | empty |
| 10 | vendor | 8 MB | JFFS2, overlay with local changes |
| 11 | reservearea | 2.25 MB | factory data |

In `HDR2` images the kernel starts at 0x100 and the root filesystem
(squashfs, lzma) follows it: 0x3de9be in slot 1, 0x3de9f1 in slot 2.
mtd2, 3, 5 and 6 are views into mtd4 and mtd7.

## The dump

`backups/` is not in git: it holds passwords, serial numbers and keys.
Every partition was read twice and matched. Checksums: `SHA256SUMS`.

## Rules

- The dumped unit is the owner's main internet. Do not reboot or flash it.
- Port and test on a second unit, with a serial console.
- No passwords, serial numbers, MAC addresses or WAN addresses in git.

DTTOS is based on OpenWrt. OpenWrt is a registered trademark of Software
Freedom Conservancy. DTTOS is not affiliated with or endorsed by OpenWrt,
Software Freedom Conservancy, Richerlink or Hathway.
