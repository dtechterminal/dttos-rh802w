#!/usr/bin/env python3
"""Check the dump of ONE RH821GWV-DG and make the install files for that unit.

    install/prepare.py DUMP_DIR IMAGE.trx OUT_DIR

DUMP_DIR holds a copy of the unit's whole flash: /proc/mtd as proc_mtd.txt and
every partition as mtd<N>-<name>.bin. OUT_DIR gets the files for
the router: they hold that unit's data, never share them or commit them.
Nothing here talks to a router. See notes/going-back-to-stock.md.
"""
import hashlib
import pathlib
import re
import shutil
import struct
import sys
import zlib

SLOT = 0x1800000
FLAG = 0x200000                     # in reservearea
BLOCK = 0x20000                     # one flash block
GUARD = 0x400000                    # the start mark, in slot 2
# the code of the bootloader the start stub was written for, without the
# unit's own data behind it
LOADER = "f09a5ca5392aeeaceb625848182b06a35559851bca4d0c6b4ffd091085758ecb"
SIZES = {"bootloader": 0x40000, "romfile": 0x40000, "tclinux": SLOT,
         "tclinux_slave": SLOT, "yaffs": 0x2000000, "config": 0x200000,
         "vendor": 0x800000, "reservearea": 0x240000}


def stop(text):
    sys.exit("STOP: " + text + "\nDo not install on this unit.")


def header(data, what):
    if data[:4] != b"HDR2":
        stop(what + " does not start with HDR2")
    total, crc = struct.unpack_from("<II", data, 8)
    if not 0x100 < total <= SLOT or total > len(data):
        stop(what + " has an impossible length")
    if zlib.crc32(data[0x100:total]) ^ 0xFFFFFFFF != crc:
        stop(what + " fails its checksum")
    return struct.unpack_from("<I", data, 0x50)[0], struct.unpack_from("<I", data, 0x7C)[0]


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    dump, image, out = map(pathlib.Path, sys.argv[1:])
    table = (dump / "proc_mtd.txt").read_text()
    parts = {m[3]: (int(m[1]), int(m[2], 16)) for m in
             re.finditer(r'^mtd(\d+): ([0-9a-f]{8}) 00020000 "(\w+)"', table, re.M)}
    data = {}
    for name, size in SIZES.items():
        if parts.get(name, (0, 0))[1] != size:
            stop(f"partition {name} is missing or has another size")
        f = dump / f"mtd{parts[name][0]}-{name}.bin"
        data[name] = f.read_bytes()
        if len(data[name]) != size:
            stop(f"{f.name} is not {size} bytes long")

    if hashlib.sha256(data["bootloader"][:0x3FC00]).hexdigest() != LOADER:
        stop("another bootloader: going back to stock by itself would not work")
    klen, load = header(data["tclinux"], "the stock firmware in slot 1")
    flag = data["reservearea"][FLAG:FLAG + 0x20000]
    if flag != b"0" + b"\xff" * 0x1FFFF:
        stop("the unit does not start from slot 1, or something else is stored next to the flag")
    # empty, or the rest of an earlier OpenWrt: install.sh erases that
    for at in range(0, len(data["yaffs"]), BLOCK):
        block = data["yaffs"][at:at + BLOCK]
        if block[:4] != b"UBI#" and block.count(b"\xff") != BLOCK:
            stop("the yaffs partition holds something that is not from OpenWrt")

    trx = image.read_bytes()
    _, our_load = header(trx, "the image")
    if load != our_load:
        stop("the stock firmware is loaded to another address")
    # the bootloader takes slot 1's kernel length for ours too. Behind our
    # kernel there is only padding
    ours = len(trx[0x100:GUARD].rstrip(b"\xff"))
    if ours >= klen:
        stop(f"our kernel ({ours} bytes) must be smaller than the stock one ({klen})")
    if trx[GUARD:GUARD + 16] != b"RH802W-BOOT:TRY1" or trx[GUARD + 0x20000:GUARD + 0x20004] != b"UBI#":
        stop("the image has no start mark: it could not go back to stock by itself")
    if len(trx) > SLOT:
        stop("the image is larger than slot 2")

    out.mkdir(mode=0o700, parents=True, exist_ok=True)
    (out / "slot2.bin").write_bytes(trx.ljust(SLOT, b"\xff"))
    (out / "mtd.txt").write_text(table)
    (out / "boot.old").write_bytes(data["bootloader"])
    r = bytearray(data["reservearea"])
    (out / "reserve.old").write_bytes(r)
    r[FLAG] = ord("1")
    (out / "reserve.new").write_bytes(r)
    (out / "blank").write_bytes(b"\xff" * BLOCK)
    (out / "flag0").write_text("0")
    (out / "flag1").write_text("1")
    shutil.copy(pathlib.Path(__file__).with_name("install.sh"), out / "install.sh")
    print(f"All checks passed. Copy {out}/ to /tmp/owrt on this router and run: sh /tmp/owrt/install.sh")


if __name__ == "__main__":
    main()
