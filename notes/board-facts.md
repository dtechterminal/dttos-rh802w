# RH802W board facts

Read from the dump of one running unit (2026-12-23). "Confirmed" means read
from that unit. "Likely" means it fits other boards and still needs checking.
Nothing of ours has run on this router.

The maker is Richerlink. The stock image is tagged `RH802W_DB_Hathway` and
the fibre equipment ID is `RL802W`.

## Closest boards already in OpenWrt

- `en7528_jiofiber.dtsi` (JCOW407, JCOW414): same factory area size and the
  same two WiFi EEPROM offsets, same kernel load address, `econet,bmt`.
- `en7528_dasan_h660gm-a*`: same chip, 128 MB flash.
- `en7528_nokia_g-2425g` (DTTOS parent): same chip and WiFi, other laser.

## Flash

2 KB pages, 128 KB blocks, SPI NAND. The stock kernel has bad-block
management on (`TCSUPPORT_NAND_BMT=y`). Sizes are confirmed. The offsets are
**likely**: they assume the partitions follow each other without gaps.

| Partition | Offset | Size | State |
|---|---|---|---|
| bootloader | 0x0 | 0x40000 | |
| romfile | 0x40000 | 0x40000 | settings |
| tclinux | 0x80000 | 0x1800000 | slot 1, running, V2.1.5-42588 |
| tclinux_slave | 0x1880000 | 0x1800000 | slot 2, V2.1.1P1T6 / 41148 |
| yaffs | 0x3080000 | 0x2000000 | empty |
| config | 0x5080000 | 0x200000 | empty |
| vendor | 0x5280000 | 0x800000 | JFFS2 |
| reservearea | **unknown** | 0x240000 | factory data |

`reservearea` is probably at 0x6dc0000 (a 128 MB chip whose usable part ends
at 0x7000000, as on the retail DASAN). That is a guess. The stock kernel
(`extracted/kernel.bin`, load address 0x80002000, symbols in
`live/kallsyms.txt`) holds the answer. Places to start:

- strings: `reservearea` 0x808894e0, `tclinux_slave` 0x808894b0 and
  0x80889724, `romfile` 0x8088979c, `yaffs` 0x8088980c
- constant 0x240000 at 0x807ad288, 0x807af448, 0x8098fcc0, 0x809916b8,
  0x809b2c60
- constant 0x7000000 at 0x807ad8c4, 0x807af690, 0x8095dd54, 0x809b2518
- 0x6dc0000, 0x5a80000 and 0x5280000 do not appear as constants

How the bootloader chooses a slot is not known yet.

## Image format

- Header `HDR2`, 0x100 bytes, model string `RH802W_DB_Hathway`, load address
  0x80002000.
- LZMA kernel: properties byte 0x5d, dictionary 0x800000. The compressed
  kernel is 0x3de8be bytes in slot 1 and 0x3de8f1 in slot 2.
- Stock root filesystem: squashfs with lzma, 0x9ae6b5 and 0x9ae705 bytes. The
  stock image is about 13.6 MB of the 24 MB slot.
- `TRX_LOADADDR := 0x80002000` with `tclinux-free-bootbase-jump`, as the
  JioFiber boards use, is the closest recipe. Whether this bootloader needs
  it, and whether it checks more of the header, is not known.

## WiFi EEPROMs, in reservearea

| Chip | Offset |
|---|---|
| MT7603 (2.4 GHz) | 0x1c0000 |
| MT7663 (5 GHz) | 0x4b000 |

## Lamps and buttons

GPIO numbers are confirmed (`userfs/led.conf` and the running driver).
Polarity and lamp colours are not.

| What | GPIO |
|---|---|
| Power lamp | 36 |
| Internet lamp | 8 |
| PON lamp (green) | 34 |
| LOS lamp | 32 |
| USB lamps | 4, 6 |
| WPS lamp | 7 |
| Reset button | 22 |
| WPS button | 30 |
| **Laser transmit disable** | **16** |

GPIO 16 is not a lamp. It switches the laser transmitter off. An image must
never let the laser transmit by accident.

## Ports

- 4 LAN ports, stock `eth0.1` to `eth0.4` on `br0`. The order against the
  sockets on the case is not checked.
- USB host is present. Its power GPIO is not known.
- No phone port seen: the VoIP lines in the stock settings are commented out.

## Fibre

GPON. The laser chip looks like an EN7570 (`7570_bob.conf`), not confirmed by
opening the case. The Nokia's UX3320 laser code must not be on this board.
