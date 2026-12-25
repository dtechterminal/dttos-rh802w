# The first test, on a second unit

**Not done this way.** The first router was installed without a serial cable on
2026-12-24 ([going-back-to-stock.md](going-back-to-stock.md)). This is the safer
way for a unit with a serial cable. Stop at the first step that does not go as
written.

Without a serial cable this test is not possible. The other way, with more
risk: [going-back-to-stock.md](going-back-to-stock.md).

You need: a second RH821GWV-DG, a USB serial adapter with **3.3 V** levels, a PC on
a LAN port, and for step 3 an optical power meter. Leave the fibre unplugged
and the cap on the socket all the time.

## 1. Its own stock firmware

1. Save a copy of its whole flash first, as was done for the dumped unit. Its
   factory data exists nowhere else.
2. Connect the serial console (115200, 8N1) and keep the log of a full stock
   start. Look for:
   - the bootloader's banner with "free bootbase". Another bootloader: stop.
   - **the name and size of the flash chip**. It must be 256 MB. With another
     size `vendor` and `reservearea` in the device tree are wrong: fix them first.
   - what it says about bad blocks and the block map (`bmt`, `bbt`). A block
     that is already mapped elsewhere makes the image from memory read the
     wrong one.
3. Compare `/proc/mtd` with [board-facts.md](board-facts.md), and the kernel
   length of its slot 1 (`imginfo` in the bootloader). It must not be smaller
   than ours, see "Load address and kernel length" there.

## 2. The bootloader's console

Press a key within 3 seconds of power-on. If it wants a login we do not have,
stop: this way in is closed.

These only read:

    imginfo
    getbootflag
    memrl bfbf0220      direction of GPIO 16-31: bit 0 is GPIO 16, 1 = output
    memrl bfbf0204      level of GPIO 0-31: bit 16 is GPIO 16

GPIO 16 should be an input. Write down its level.

Do not use `flash`, `bootswap`, `bdstore`, `memwl` or `spinand_rwtest`.

## 3. The laser

With the power meter on the fibre socket (1310 nm):

1. At the bootloader prompt: there must be no light.
2. During a stock start, with a meter on the GPIO 16 net if it can be found:
   does high go together with "no light"? That settles the polarity.

Any light while our image runs: pull the power and stop.

## 4. Our image, from memory

`dist/ram/rh821gwv-ram.bin` is plain OpenWrt with our kernel and drivers. Its
device tree has every partition read-only and leaves out the bad-block driver
that can write at start. So nothing in it should write flash.

1. PC: address 192.168.1.2/24, no gateway.
2. At the bootloader prompt, send the file by TFTP:

       tftp -m binary 192.168.1.1 -c put rh821gwv-ram.bin

   > **Never call the file `tcboot.bin` or `tclinux.bin`.** The bootloader
   > writes those to flash at once. Any other name stays in memory.

   It should say how many bytes it received, compare that with the file, and
   then complain that the name is not valid. That is what we want.
   If TFTP does not work: `xmdm 80020000 <length in hex>` and send it by
   Xmodem. That takes a quarter of an hour or more.
3. `jump 80020000`. The bootloader is at 192.168.1.1, our image at
   192.168.10.1: set the PC to get its address by DHCP now.

The emulator says this works. It does not know the hardware.

## 5. What to look at, in this order

1. The kernel starts, finds the flash chip and lists the partitions, all of
   them where board-facts.md has them. Save the whole log.
2. No light from the fibre socket.
3. `ip link` and `iw phy`: the LAN and WiFi addresses are the ones on the
   label (LAN and 2.4 GHz the first, 5 GHz the next one). This also proves
   the place of the MAC address.
4. WiFi, on from the start (`dist/wifi.txt`): both radios come up without an EEPROM error in `dmesg`, and
   `iw phy` shows sensible power limits. This proves the place of
   `reservearea`.
5. Each LAN socket: which one is `lan1` to `lan4`.
6. Each lamp in `/sys/class/leds`: which one lights, and its colour.
7. Both buttons (`logread -f` while pressing). Reset for a second only.
8. USB: does a stick get power, and which lamp belongs to which socket.
9. Power off and on: stock starts as before. Read the flash again and compare
   it with the copy of step 1. That proves nothing was written. Stock itself
   may change `romfile`, `config` and `vendor`.

## 6. Only after all of that

Slot 2 comes next, and it is the owner's decision. How to write it from the
running stock firmware, and how the router goes back to stock by itself when a
start fails: [going-back-to-stock.md](going-back-to-stock.md). With the serial
console connected, look for `boot guard:` in the bootloader's output, and for
`boot-guard` in OpenWrt's log.

- The first start with `econet,bmt`: it should only read the bad-block tables.
  Look for `en75_bmt` in the log.
- Test the way back too: `boot-guard stock` and a restart, then a second
  install that is switched off after 20 seconds.
- `bootswap` on the serial console still changes the slot by hand.
- Stock still knows slot 2 as its own: an upgrade from its web page would
  write over OpenWrt.
