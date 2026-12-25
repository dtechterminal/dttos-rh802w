# RH802W board facts

From the dump of one running unit (2026-12-23), and from the first start of
OpenWrt on that unit (2026-12-24, see [below](#first-start-on-the-router-2026-12-24)).
The words mean:

- **Confirmed**: read from that unit, or from the code of its own bootloader
  and stock firmware. Some of it was checked by running the bootloader's code
  in an emulator on a copy of the flash. That is still not a test on a router.
- **Guess**: fits other boards or the numbers, nothing here proves it.

The maker is Richerlink. The model is `RH821GWV-DG`: so says the factory record
in `reservearea` (0x14002c), and the stock firmware sends it as the fibre
equipment ID. The owner reads the box as `RG821GWV-DG`. The stock image is
tagged `RH802W_DB_Hathway`, which this project took its name from; `RL802W`
and `RL802GW-DB` stand in its settings files, but the router does not send them.

## Flash

SPI NAND, 2 KB pages, 128 KB blocks.

| Partition | Offset | Size | In our firmware |
|---|---|---|---|
| bootloader | 0x0 | 0x40000 | read-only |
| romfile | 0x40000 | 0x40000 | read-only |
| tclinux (slot 1) | 0x80000 | 0x1800000 | read-only, stock firmware stays |
| tclinux_slave (slot 2) | 0x1880000 | 0x1800000 | kernel in the first 4 MB, one block with the start mark, then UBI |
| yaffs | 0x3080000 | 0x2000000 | the rest of UBI (was empty) |
| config | 0x5080000 | 0x200000 | read-only |
| nothing | 0x5280000 | 0x8340000 | not used |
| vendor | 0xd5c0000 | 0x800000 | read-only |
| reservearea | 0xddc0000 | 0x240000 | read-only |

- **Confirmed**: every size, and every offset up to `config`. The bootloader
  computes them, and slot 2 and `yaffs` do follow each other: 56 MB. Older
  notes had `vendor` at 0x5280000. That was wrong.
- **Confirmed**: the chip is a Micron with 256 MB (our kernel names it). The
  bootloader lays out `vendor` and `reservearea` from the end of the usable
  flash (7/8 of the chip): its own code, in the emulator, gives the offsets
  above for 256 MB. We had guessed 128 MB, 0x65c0000 and 0x6dc0000. Nothing
  was written there, but the first image found no WiFi calibration. Not yet
  tried: an image with the right offsets. A unit with a 128 MB chip would need
  the old ones.

### Bad-block management can write flash

`econet,bmt` is on in our device tree, because the stock firmware and the
bootloader use the same tables and the offsets above only hold through them.
Left alone, that driver **can write flash while the kernel starts**, before
anything else and whatever the partitions say about read-only:

- it can write its block map table again, in the reserve area at the end of
  the chip (outside every partition), and it erases reserve blocks it does
  not recognise;
- if it finds no block map table, it builds a new one;
- if it finds no factory bad-block table it stops. It never writes that one
  (`econet,can-write-factory-bbt` is not set);
- a block that fails can be moved to a reserve block, even by a read. That is
  allowed only in our own kernel partition (`econet,enable-remap`).

So our device tree sets `econet,bmt-no-init-write`, a property of our own: at
the start the driver only reads the tables. When it finds no bad-block table
there is no flash at all, the start fails and stock comes back. What is left is
the last point, a block of ours that fails while in use.

If it got the tables wrong, stock would suffer too. The table format matches
the stock kernel's as far as the code shows (250 entries in the bad-block
table, the 7/8 limit, the size of the reserve), and other EN7528 boards use
the same driver. It has not been tried here. The image for the first test
leaves the driver out, see [first-test.md](first-test.md).

## Bootloader

Confirmed from its code, and in the emulator:

- It says "free bootbase": it unpacks the kernel to 0x80002000. OpenWrt's
  kernel wants 0x80020000, so the small jump the JioFiber boards use
  (`tclinux-free-bootbase-jump`) is needed.
- **Slot choice**: one character at reservearea + 0x200000. `0` is slot 1,
  `1` is slot 2, anything else counts as slot 1. The dumped unit has `0`.
- **Checks**: the magic `HDR2`, the total length, and a CRC-32 over that
  length after the header. No check of the model, the version or a signature
  was seen on this path.
- **Fallback**: when the chosen slot fails the check it boots the other one
  and rewrites the character. It checks only what the header covers: in our
  image that is the kernel, not the root filesystem. A kernel that starts and
  then hangs does not fall back either. Our own stub does that:
  [going-back-to-stock.md](going-back-to-stock.md).
- **State at the jump**: it calls the kernel like a function, with interrupts
  masked, caches on and its own code still whole in memory. It stops all
  timers just before, and its flash code waits on timer 1: whoever calls that
  code has to start the timer again.
- The start character has a flash block of its own, with nothing else in it.
- **Load address** (header 0x7c) and kernel length (header 0x50): it uses
  those of slot 1, even when it boots slot 2. So the compressed kernel in slot
  2 must be smaller than the stock one in slot 1, 0x3de8be bytes, or the
  unpacker overwrites its own input. The build stops at 3900 KB.
- Console: 3 seconds to press a key. Commands include `jump`, `xmdm`, `flash`,
  `imginfo`, `getbootflag`, `bootswap`, `memrl`, `ipaddr`. It has code that
  asks for a login; whether this unit does is not known.
- **TFTP, a trap**: it takes files by TFTP at 0x80020000. A file called
  `tcboot.bin` or `tclinux.bin` is written to flash at once, over the
  bootloader or slot 1. Any other name stays in memory.

Its address by default is 192.168.1.1.

## Stock's flash tool

`/userfs/bin/mtd writeflash <file> <length> <offset> <partition>`, run on a
copy of the dump, changes only the bytes asked for and keeps the rest of the
block. Stock itself writes `reservearea` with it.

## Image format

- Header `HDR2`, 0x100 bytes, model `RH802W_DB_Hathway` (stock has a line end
  after it, ours has not), load address 0x80002000.
- LZMA kernel: 0x3de8be bytes in slot 1, 0x3de8f1 in slot 2.
- Stock root filesystem: squashfs with lzma behind the kernel. Ours is in UBI.
- Not looked at: what the stock web page checks when it takes an upgrade.

## Factory data

All confirmed:

| What | Where |
|---|---|
| MAC address | bootloader + 0x3fe48 |
| MT7603 (2.4 GHz) EEPROM | reservearea + 0x1c0000 |
| MT7663 (5 GHz) EEPROM | reservearea + 0x4b000 |

Stock uses the address itself for the LAN and 2.4 GHz, and the next one for
the WAN and 5 GHz. Ours does the same.

## Lamps and buttons

Matched on 2026-12-25 on a router without a TEL port: a camera watched the
panel while the pins were switched one by one. Every lamp lights when its pin is
low, and both buttons read low when pressed. Panel from top to bottom:

| Lamp | Colour | Driven by |
|---|---|---|
| PWR | green | GPIO 36 |
| PON | green | GPIO 34 |
| LOS | red | GPIO 32 |
| NET | green | GPIO 8 |
| LAN1 | green | GPIO 37, the LAN chip's own lamp output (switch port 4) |
| LAN2 | green | GPIO 35, the LAN chip's own lamp output (switch port 3) |
| two holes without a name | | stayed dark on every pin tried |
| 2.4G | green | the MT7603's own lamp pin 0 |
| 5G | green, red | green: the MT7663's own lamp pin 1. Red: GPIO 7 (stock's `led.conf` calls it WPS) |
| USB | green | GPIO 6 |
| a hole without a name | | stayed dark on every pin tried |

GPIO 4, 31 and 33 light nothing here. Stock's `led.conf` names GPIO 4 as a USB
lamp; other models may have it.

| Button | GPIO |
|---|---|
| Reset | 22 |
| WPS | 30 |

GPIO 16 is no lamp: it holds the laser off (next section).

Not explained: the bootloader holds GPIO 15 low and GPIO 42 and 43 high. One of
them may switch the USB power.

## The laser, GPIO 16

- **High holds the laser off, low lets it send.** Known since 2026-12-24: the
  stock driver's code says so (`phy_tx_ctl(0)` drives it high), stock pulls it
  low when it starts to send, and our driver does the same and registers. No
  light meter was used.
- At power-on the pin is an input and the board pulls it high. Our device tree
  drives it high from the start. Only the fibre driver (`gpon-onu.ko`) takes it
  over.
- The chip is an **EN7571**, in spite of the name of `7570_bob.conf`: it answers
  on I2C address 0x70 with ID 3, revision 7, and the driver finds the unit's own
  calibration. It keeps its settings over a restart, but not without power.
- The Nokia's laser code is for a UX3320 and must not be on this board.
- How the laser is driven, and what the exchange wants: the parent's
  `notes/research/en7570.md`, section 10. What to set: [fibre.md](fibre.md).

## Ports

- **2 LAN sockets**, 1 Gbit/s each: `lan1` = switch port 4 and `lan2` = switch
  port 3. Both had a link, the first under stock, the second under OpenWrt. The
  switch has two more ports, and the stock port map numbers all four, but this
  router has no sockets for them.
- **Some models have a TEL port, some have none** (the owner knows both). What
  follows is about the one without.
- USB: **no power switch found** in the stock kernel. Ours sets none, so USB
  may turn out to have no power.
- **No phone port as far as the stock firmware goes** (confirmed, both slots).
  The VoIP switches in `userfs/profile.cfg` are off, so `voip_load.sh` never
  runs, and none of the modules it would load (`fxs3`, `slic3`, `pcm1`, `lec`,
  `DSPCore`) is in the image. The running unit had no such module or symbol,
  no PCM interrupt, device or voice process, and `led.conf` gives the
  phone lamps no pin. The VoIP web pages and `libvoip_svc.so` are leftovers of
  the SDK, and so is `TCSUPPORT_CT_1FXS=y`. Whether the circuit board has an
  empty place for one was not looked at.

## Memory

256 MB. Stock uses only the first 240 MB, and so does ours.

The last megabyte (0x0ff00000) keeps the kernel log over a reset (ramoops), at
the same place as on the Nokia. The bootloader's code does not write there:
its first stage only tries addresses that are powers of two or 0x80000 and up
from there by powers of two, and its second stage, run in the emulator for both
slots, left everything above 66 MB alone. The stock kernel's network driver
does use the top 16 MB. **Not tested on a router**: whether the RAM keeps its
content while the bootloader sets it up again. The Nokia's does, with a newer
version of that code (1.8, here 1.7).

## Hardware NAT

**Works, off by default** (2026-12-24). NAT through one LAN socket, in and out
again, four TCP streams, measured with iperf3 from a PC on `lan2`:

| | Speed | Processor idle |
|---|---|---|
| Software (with flow offload) | 488 to 634 Mbit/s | 39 % |
| Hardware | 927 Mbit/s, the most the cable carries | 98 % |
| Hardware, UDP with 200 byte packets | 300 Mbit/s, 1.2 % lost | 99 % |

All flows were bound in the engine (`/sys/kernel/debug/econet_ppe/foe`). 30
minutes at full load (one way, both ways, UDP) passed: 921 Mbit/s over ten
minutes, 98 % idle, no kernel message, memory use unchanged. A forced reset
with the engine on (`reboot -f`): it was off at the next start, with the reason
in `/etc/econet-ppe-recovery.log`.

Not tried: between the two sockets, over the fibre, with VLAN,
PPPoE or IPv6. WiFi always goes through the processor.

- `/etc/econet-ppe` is the switch: `on` or `off`, read at the next start. It is
  kept over an upgrade.
- When the engine hangs the router after `boot-guard` wrote `GOOD`: it restarts
  into OpenWrt and the engine is switched off. That needs the log above. If the
  RAM is lost in a reset, a hang looks like a power cut, and only the third in
  a row switches it off.
- When it hangs the router before `GOOD`: stock, like every failed start.
- Without a gateway nothing watches the engine. `tests/live/ppe-deadman` is a
  stand-in for trying it.

## WiFi with a client (2026-12-24)

One laptop (Intel AX200), a PC on the cable as the other end, TCP, 1 to 8
streams. WPA2, address by DHCP, 20 of 20 pings on each band.

| | To the laptop | From the laptop |
|---|---|---|
| 2.4 GHz, channel 1, 20 MHz | 57 Mbit/s | 50 Mbit/s |
| 5 GHz, channel 36, 80 MHz | 95 to 184 Mbit/s | 84 to 257 Mbit/s |
| 5 GHz, channel 149, 80 MHz | 170 to 210 Mbit/s | 76 to 186 Mbit/s |

The same test over the cable does 525 to 678 Mbit/s and the processor is idle,
so the limit is the radio link. The router repeated a third to a half of its
frames then; it heard the laptop at -67 to -78 dBm.

**Again on 2026-12-25 with the same adapter close by** (it hears the router at
-30 to -34 dBm): the link runs at 780 to 867 Mbit/s and 1 to 2 % of the frames are
repeated on 80 MHz. So the first figures came from weak reception, not from the
radio's setup.

| | To the router, UDP | From the router, TCP |
|---|---|---|
| Channel 36, 80 MHz | 616 Mbit/s | 260 to 340 Mbit/s |
| Channel 149, 80 MHz | 286 to 349 Mbit/s | 243 to 293 Mbit/s |
| Channel 36, 40 MHz | 320 Mbit/s | 243 Mbit/s |

Here the router made the data itself, and the radio's send queue was empty:
from the router these are lower bounds. A sender on a LAN cable is still to be
tried. The kernel's airtime limit and packet steering make no difference.
Channel 149 has a strong neighbour on 157 here.

Not tried: WPA3, roaming, many clients, a long run.

## Real Internet, through a VPN (2026-12-24)

There was no cable from another router, so the router's WireGuard was its way
out: over a PC on its LAN to another PC, which passed the traffic on. The VPN
was in the `wan` zone and carried the default route. Tried like that:

- The router and a client behind its NAT opened web pages. DNS went over HTTPS
  to both servers. The clock was set by NTP. `apk update` read the lists.
- WireGuard with four TCP streams from a client: 91 Mbit/s down, 112 up.
- `cake` at 20 Mbit/s: 16 down and 16 up for a client.
- `adblock-fast` with the StevenBlack list: 49827 names; a blocked name got no
  answer on the router and on the client, others still did. Free memory did not
  change much (85 MB).
- The web UI's speed test ran to its end: 42 down, 66 up. The way over the two
  PCs varies a lot, so this says nothing about the router's own limit.

The settings were put back afterwards. Not tried: DHCP, PPPoE or a VLAN on a
socket, IPv6 from a provider, two ways out at once.

## First start on the router (2026-12-24)

Installed from the running stock firmware with `install/install.sh`, over SSH.
What was seen:

- It starts from slot 2, about two minutes from the restart to an address by
  DHCP. The stub changed the mark, the kernel found the bad-block tables
  (`en75_bmt`: no bad blocks), and `boot-guard` wrote `GOOD` after 130 seconds.
- One LAN socket works (`lan2`). SSH and the web server answer.
- Both radios start and broadcast. **They had no calibration** (wrong offsets,
  see Flash): 5 GHz was limited to 3 dBm.
- With the right offsets, installed by `sysupgrade` over the first image, the
  calibration is found: 5 GHz 30 dBm, 2.4 GHz 23 dBm.
- `boot-guard stock` and a restart: stock is back in a minute. The start flag
  is `0` again; bootloader and slot 1 are unchanged.
- A kernel crash on purpose in the trial start (`sysrq c`): stock comes back by
  itself in about a minute.
- Installed again from stock after that, twice.
- The memory for the kernel log keeps its content over `reboot -f` and over a
  kernel crash (`console-ramoops-0`, `dmesg-ramoops-0`). A crash after the
  start was marked good comes back to OpenWrt.
- The slot backend of the web UI answers (`ubus call g2425g.slot status`).
- Once the stock firmware restarted by itself while its flash was being copied
  over SSH. The reason is not known.
- No fibre module was loaded in those tests, and nothing used GPIO 16.

Not tried: a hang that only the watchdog ends, the other LAN sockets, the lamps
and buttons, USB. The light from the fibre socket was not measured.

## What was checked on the images (2026-12-24)

On a PC, not on a router:

- The header against the stock image: same magic, header length, model and
  load address, and the CRC is right. Our length covers the 4 MB kernel part
  only, not the start mark behind it.
- The compressed kernel is 259 KB below the limit, and the `.trx` fits slot 2.
- No Nokia laser driver, phone or TR-069 package in it. The fibre parts for this
  board's EN7571 are in since the evening of 2026-12-24.
- In the emulator, the unit's own bootloader code starts it from slot 2: our
  stub marks the start, and the kernel unpacks itself and is entered. A second
  start without a good mark sets the choice to `0`, and the next one is stock.
  With a damaged kernel the bootloader goes back to stock itself. The image for
  memory also unpacks and is entered.
- The first start's settings, with the image's own programs and two made-up
  radios: both networks on, with WPA2 and the password, on the LAN, country IN,
  and the setup page still opens (`tests/first-boot-wifi.sh`).
- The installer, with the stock shell and flash tool on a copy of the dump: it
  changes slot 2 and the one start character, nothing else. It refuses changed
  dumps, another unit and a flash that does not take the writes.

The emulator stops at the kernel's first instruction and has no real flash chip
and no real watchdog. Flash, watchdog, network, WiFi and everything else on the
board are untested.
