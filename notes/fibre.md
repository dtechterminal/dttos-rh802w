# The fibre: registering, and bridge mode

State on 2026-12-25, one router on Hathway: registered, the Internet service
set up by the exchange, and PPPoE discovery answered, also for a device behind
the bridge. All of it is in the image: after an upgrade the router registered
by itself, 12 seconds after the fibre service started.
Not tried yet: a session dialled by a router behind it, speed, a long run.

The first start reads the serial number and PLOAM password from the unit's own
flash (where stock keeps them; read only) into `/etc/config/g2425g-gpon`, which
only root can read. The link comes up when something in the network settings uses
`pon0`; on a router that was never set up that is the Internet interface.

```sh
ubus call cortex.gpon status     # light, state (O5 = registered), faults
logread -e g2425g-fibre          # what the link did
service g2425g-fibre stop        # laser off
```

## What Hathway wants here

| | |
|---|---|
| VLAN | 202, tagged, priority 0. Read it from your own router's settings: it may differ by city |
| Connection | PPPoE, MTU 1492 |
| PPPoE service name | **`HATHWAY`**. Without it their server does not answer at all |
| Identity | the unit's own serial number and PLOAM password |

## Bridge mode

LAN 1 carries the Internet to the router behind it, untagged, as with the stock
firmware. LAN 2 and the WiFi stay on this router's own network, to manage it.

In the web UI: Settings, Internet, Bridge Mode; it finds the VLAN by itself. The
same by hand, in the form the web UI knows:

```sh
uci del_list network.@device[0].ports=lan1
uci set network.br_wan=device
uci set network.br_wan.name=br-wan
uci set network.br_wan.type=bridge
uci add_list network.br_wan.ports=lan1
uci add_list network.br_wan.ports=pon0.202
uci set network.br_wan.stp=0
uci set network.br_wan.igmp_snooping=0
uci set network.br_wan.ipv6=0
uci set network.wan=interface
uci set network.wan.device=br-wan
uci set network.wan.proto=none
uci commit network
service network reload
```

The router was set up by hand this way; the web UI shows it as its own bridge
mode. Its button to switch the mode on has not been pressed here.

Never put `pon0.202` and your home network into one bridge.

On the router behind it: PPPoE with your login and the service name `HATHWAY`.
UniFi has no field for the service name: on the console it is the line
`rp_pppoe_service HATHWAY` in `/etc/ppp/peers/ppp0`, and UniFi removes it when
the settings change.
