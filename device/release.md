> **Early pre-release, tried on one router only.** What works and what does not
> is in the [status table](https://github.com/dtechterminal/dttos-rh821gwv-dg#readme).
> Do not install it on a router you need: without a serial cable not everything
> can be undone.
>
> - Read [going back to stock](https://github.com/dtechterminal/dttos-rh821gwv-dg/blob/main/notes/going-back-to-stock.md)
>   first: how the install works, what it needs (a shell on the stock firmware
>   and a copy of the whole flash) and what it cannot save.
> - **WiFi is off in this image. Connect a computer to a LAN socket by cable**
>   within 10 minutes of the first start and open http://192.168.10.1. Without
>   a device on the LAN the router goes back to the stock firmware by itself.
> - Leave the fibre unplugged until the router has started once.
> - Not tried yet: USB, hardware NAT over the fibre, a run of days on the fibre.
>   The TEL port of some models does not work.
> - First install: the `.trx` file, with `install/prepare.py` from the repository.
>   Upgrade of a router that already runs this name: the `sysupgrade.bin` file.
