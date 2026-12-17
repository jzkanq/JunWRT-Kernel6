# JunWRT Carbon r3.5

OpenWrt firmware for the Telstra 5G Modem 2 (Arcadyan AW1000 Ultra, meteor2 / MT6890).

## Firmware specifications

- OpenWrt 25.12.6 · Linux 6.12.118 · ARM64 · build 36
- 4G LTE and 5G NR Band Lock with saved selections
- Modem DNS with Cloudflare defaults and no ISP fallback on fresh installs
- IMEI, APN, TTL, IPv6 hop limit and neighbouring cell views
- SMS inbox, reply and forwarding. Sending and modem storage are experimental.
- Experimental RJ11. Ringing and two-way audio remain unverified.

## Check and install

For a first installation from healthy stock firmware. **Read the precautions below before installing.** Connect over Ethernet and sign in as root. Download the [installer](install.sh) and check compatibility first.

~~~sh
cd /tmp && curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh -o install.sh && sh install.sh --check
~~~

On systems with Bash, the equivalent check is

~~~bash
bash install.sh --check
~~~

Look for `PREFLIGHT=PASS` and confirm the active and target slots. The check writes no partitions and never reboots. It cannot prove licence validity or stock health.

**Installation erases the inactive system and boot partitions.** After confirmation it verifies both images, arms a three-attempt trial and reboots. SSH disconnects. On stock BusyBox use

~~~sh
sh install.sh --install-first-time
~~~

With Bash, use this equivalent command instead

~~~bash
bash install.sh --install-first-time
~~~

Run only one install command. Confirm the displayed target with `install-a` or `install-b`. After boot, download the same installer again if needed and run `sh install.sh --resume` to verify the active image and bootguard. This does not commit the slot. Avoid repeated reboots.

### Advanced use

- `--trial` verifies an already staged, exact image pair before changing bootctrl and rebooting. Use only from healthy stock. Do not repeat after a failed boot.
- `--resume` checks the running Carbon image without writing or rebooting.
- Already running Carbon? Use **JunWRT Update** on eligible slot A installations. Slot B sysupgrade remains unsupported. [OTA and signing](docs/OTA.md) · [Changelog](CHANGELOG.md)

## Compatibility and precautions

- Only meteor2 on stock OpenWrt 19.07.7 and Linux 4.19.190 with 256 MiB system partitions. Stock A targets B. Stock B targets A. Back up both slots and use stable power.
- Confirm a valid per-chip vendor licence independently. Nonempty proinfo is insufficient evidence. JunWRT activation is separate.
- **Fresh installations use the root password `junwrt` for SSH and LuCI.** Change it immediately on an isolated LAN.
- Both slot directions were simulated. Hardware boot and recovery remain unverified. A trial does not guarantee recovery.
- Use a trusted copy of the installer. Its embedded key fingerprint authenticates the manifest. An attacker who can replace the initial script can also replace that fingerprint. Archived launchers use the older workflow and default to installation.
