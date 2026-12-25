# OpenWrt for the Richerlink RH821GWV-DG

DTTOS (OpenWrt, Linux 6.18, with the Cortex web UI) for the Richerlink RH821GWV-DG,
the fibre router Hathway hands out in India. It goes into the router's second
firmware slot. The stock firmware stays in the first, and the router goes back
to it by itself when OpenWrt fails to start.

> **Experimental.** Tried on one router. With the fibre plugged in, OpenWrt
> registers at the exchange by itself, with the unit's own serial number. No
> images are published yet: build your own.

## Status

Last update: **2026-12-25**. Goal: the same as our
[Nokia G-2425G port](https://github.com/dtechterminal/g2425g-openwrt), which has
the same chip. This table changes with every step.

✅ works on a router · 🧪 built, not or only partly tried on a router · 🚧 in work · ❌ does not work

| | | |
|---|---|---|
| Install from the running stock firmware, no serial cable | ✅ | also again after going back to stock |
| Going back to stock | ✅ | by hand, and by itself after a kernel crash, a frozen processor and a missing root filesystem. Not tried: a damaged kernel |
| Upgrade (`sysupgrade`) | ✅ | with and without keeping the settings |
| Crash logs that outlive a restart | ✅ | |
| LAN, 2 × 1 Gbit/s | ✅ | both sockets carry traffic: LAN 2 the home network, LAN 1 the bridge to the fibre |
| WiFi 2.4 and 5 GHz | ✅ | a laptop joined both. 2.4 GHz about 50 Mbit/s, 5 GHz close to the router: 616 Mbit/s to it. Between a WiFi laptop and a computer on LAN 2: 300 down, 390 up. WPA3 works on both bands. From further away 110 to 210 |
| Web UI | ✅ | its pages open without an error (23 looked at). Bridge mode, both firmware buttons, a network and a WiFi were set up and removed through it |
| Guest network made in the web UI | ✅ | since 2026-12-25: works on both bands, shut off from the LAN. One made with an older image gets its addresses back with the upgrade, and its second band when its WiFi is saved once |
| Firmware page: slots, keep OpenWrt, return to stock | ✅ | both buttons pressed on 2026-12-25: "Return to stock" restarted into the stock firmware, "Keep OpenWrt" made a fresh install stay, also after a restart |
| WireGuard | ✅ | 91 Mbit/s down, 112 up for a client on the LAN |
| Ad blocking, encrypted DNS | ✅ | for the router and a client; 49,827 names blocked with one list |
| SQM (cake) | ✅ | 16 Mbit/s of data at a limit of 20, both ways |
| Speed test, clock from the Internet, package lists | ✅ | |
| File sharing (SMB) | ✅ | a folder in memory: 40 MB there and back unchanged, about 390 and 240 Mbit/s over WiFi. A USB disk is not tried |
| UPnP, port forwarding | ✅ | tried on 2026-12-25 between a PC outside and a Mac on LAN 2: ports open and close through UPnP and NAT-PMP; asking for another device or a low port is refused; a manual forward works from both sides. The outside was a test network, not the Internet |
| Dynamic DNS | ✅ | an outdated and a changed address were both reported to a test provider within seconds. No real provider tried |
| Multi-WAN | ✅ | on two test lines: when the Internet behind the first failed, a Mac was back over the second after 20 seconds, and returned without a gap; load balancing used both |
| Firewall policies, DNS records | ✅ | made in the web UI on 2026-12-25: a policy rejected a PC's traffic at once, a name got its address |
| Block a client | ✅ | since 2026-12-25: refuses everything a device sends and ends what it has open. Images built before let open connections and pings go on. Not tried with hardware NAT on, or over IPv6 |
| Latency monitor, usage per client, client names, channel choice, settings backup, problem report | ✅ | all tried on 2026-12-25. The channel scan moved 2.4 GHz to a quieter channel; neither the WiFi password nor a MAC address was found in the report |
| AmneziaWG, Tailscale | 🧪 | add-ons, not in the image; not tried here |
| Hardware crypto engine | ✅ | all 32 algorithms pass the kernel's own tests; speed not measured |
| Routing in software | ✅ | 490 to 630 Mbit/s through NAT, processor 60 % busy |
| Hardware NAT | 🧪 | 927 Mbit/s with the processor 98 % idle; 30 minutes of full load without an error. Still off by default: only tried in and out by one socket |
| Internet through a LAN socket | ✅ | DHCP and DHCPv6: online, also a WiFi client behind the NAT (59 Mbit/s down, 91 up, over WiFi). PPPoE against a test server without a password: connects, full-size packets pass; its speed is not measured |
| Internet through another WiFi network | ✅ | tried on 2026-12-25 on 2.4 GHz against a test network: about 70 Mbit/s each way through NAT, with the router's own WiFi still up |
| Internet through USB (phone, dongle) | 🧪 | not tried: no device at hand |
| Lamps | ✅ | matched one by one with a camera on 2026-12-25: power, LOS (red, blinks without fibre), LAN 1 and 2, 2.4 and 5 GHz. PON, NET and USB light on the right pin, but were not yet seen lit by a fibre or a USB device ([pins](notes/board-facts.md#lamps-and-buttons)) |
| Reset and WPS buttons | ✅ | both pressed on 2026-12-25: a press, a long press and letting go all arrive |
| USB | 🧪 | not tried with a device yet. It may have no power: no switch for it was found |
| Fibre (GPON) | 🧪 | **registered on Hathway's live network on 2026-12-24**: the exchange accepts the router and sets up the Internet service. In the image: up by itself after a restart. 77 minutes without a fault so far, checked every minute, with a router online behind it; a run of days is not tested. Without a fibre the driver once stopped itself at a cold start because of one wrong light reading; it now measures again first |
| Bridge mode over the fibre | ✅ | **a UniFi router on LAN 1 is online over Hathway (PPPoE) since 2026-12-25**: 447 Mbit/s down, 373 up, 2.6 ms to 1.1.1.1, full-size packets pass. The buttons in the web UI (Settings, Internet) switch it on and off. Details: [notes/fibre.md](notes/fibre.md) |
| PPPoE over the fibre by the router itself | ✅ | **online over Hathway on 2026-12-25**, 5 seconds after dialling, and by itself about 50 seconds after a restart. 2.9 ms to 1.1.1.1, full-size packets pass. A WiFi client behind the NAT: 279 Mbit/s down, 155 up. Nine common ports tried from the Internet: all closed. Hathway gave no IPv6. Not tried: a client on a LAN cable |
| Hardware NAT over the fibre | 🧪 | not tried yet: it needs a client on a LAN cable |
| Provider's remote management (TR-069) | 🧪 | off by default. On 2026-12-25 the router reported to a test server, answered its questions, and recorded its changes without applying them. The same day Hathway was tried as a ready choice: its server address, and the login read from the router's own original firmware, so nothing has to be typed in. The choice is in images built from that day on. Not tried: Hathway's own server |
| TEL port, on the models that have one | ❌ | not started. The router used here has none |
| Releases with updates in the web UI | 🧪 | the first one, [v2026.12.1](https://github.com/dtechterminal/dttos-rh821gwv-dg/releases/latest), signed, is out since 2026-12-25. An update through the web UI needs a second one |

![Dashboard during the hardware NAT test](screenshots/dashboard.png)

More: [WiFi](screenshots/wifi.png), [topology](screenshots/topology.png),
[encrypted DNS](screenshots/dns-over-https.png),
[ports](screenshots/ports.png), [bridge mode](screenshots/bridge-mode.png), [management](screenshots/management.png).

Testers: [thread on broadband.forum](https://broadband.forum/threads/237034/).

Details and evidence: [notes/board-facts.md](notes/board-facts.md).

## Install

Download: the [latest release](https://github.com/dtechterminal/dttos-rh821gwv-dg/releases/latest). Its
images start with WiFi off, so you need a computer on a LAN cable.

Read [notes/going-back-to-stock.md](notes/going-back-to-stock.md) first: how it
works, what it cannot save, and the steps. You need a shell on the stock
firmware. The installer checks a copy of your router's flash and refuses a
router that is not like the one we know.

## Build

    ./build.sh        # the images, in dist/
    ./ram-image.sh    # then the image for the first test, in dist/ram/

The router is at http://192.168.10.1 (`device/diffconfig`; the bootloader stays
at 192.168.1.1). WiFi is on from the first start, so no cable is needed.
`build.sh` makes a random password once and prints it; it is also in
`dist/wifi.txt`. For your own: `WIFI_KEY=... ./build.sh`. The password is in the
images, so do not publish them. The release workflow has none, and its images
start with WiFi off.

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

## Hardware (read from a running unit)

| Part | What it has |
|---|---|
| Chip | EcoNet EN7528, 2 cores / 4 threads (MIPS 1004Kc, little endian) |
| Memory | 256 MB |
| Flash | SPI NAND (Micron), 2 KB pages, 128 KB blocks, 256 MB |
| WiFi | MT7603 (2.4 GHz), MT7663 (5 GHz), both PCIe |
| Ports | 2 × 1 Gbit/s LAN, GPON fibre, USB. Some models also have a TEL port |
| Fibre | GPON, laser chip EN7571 revision 7 |
| Stock firmware | TrendChip/EcoNet SDK, Linux 3.18.21, Boa web server |

The model is `RH821GWV-DG`: on the label, in the factory's record in the flash, and as the equipment
ID the router tells the exchange. Until 2026-12-25 this project called it RH802W, after the tag inside
Hathway's firmware image (`RH802W_DB_Hathway`). An image
built before that date does not take an upgrade to the new name: go back to stock and install again.

The maker is Richerlink. The Nokia G-2425G port (`g2425g-openwrt`) uses the same chip and WiFi. Its
laser is a UX3320, so its laser code does not fit here: the EN7571 has its own driver in the parent.

## The dump

`backups/` is not in git: it holds passwords, serial numbers and keys.
Every partition was read twice and matched. Checksums: `SHA256SUMS`.

## Rules

- Not on a router you need. Without a serial cable not everything can be undone.
- No passwords, serial numbers, MAC addresses or WAN addresses in git.
- The laser must never transmit by accident ([why](notes/board-facts.md#the-laser-gpio-16)).

Licence: [GPL-2.0](LICENSE).

DTTOS is based on OpenWrt. OpenWrt is a registered trademark of Software
Freedom Conservancy. DTTOS is not affiliated with or endorsed by OpenWrt,
Software Freedom Conservancy, Richerlink or Hathway.
