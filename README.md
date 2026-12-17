# JunWRT Carbon r3.5

OpenWrt firmware for the Telstra 5G Modem 2 (Arcadyan AW1000 Ultra, meteor2 / MT6890).

## Install from stock with PuTTY or Termius

**For the AW1000 Ultra on healthy stock firmware only.** Already running JunWRT? See [upgrade options](#advanced-use).

Connect your computer by Ethernet. Open an SSH session to the modem in PuTTY or Termius and sign in as `root` using your current stock password. Copy and paste one command at a time.

### 1. Check compatibility

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh -s -- --check
~~~

This check does not flash or reboot the modem. Look for `PREFLIGHT=PASS` and check `ACTIVE_SLOT` and `TARGET_SLOT`. **Stop if the check fails or you see an error.**

### 2. Install JunWRT Carbon r3.5

**Installation erases the inactive slot’s system and boot partitions.** Back up both slots, verify the vendor licence separately and [read the precautions](#compatibility-and-precautions) before continuing. The check cannot confirm licence validity or stock health.

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh -s -- --install-first-time
~~~

Type the exact confirmation shown (`install-a` or `install-b`) and press Enter. Keep power connected while the installer writes and verifies the images. It sets up a three-attempt trial and reboots automatically. SSH will disconnect.

### 3. Reconnect and verify

On a fresh installation, sign in as `root` with password `junwrt`. **Change the password immediately** while still on an isolated LAN. Then verify the running image and bootguard.

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh -s -- --resume
~~~

Verification does not commit the slot. Avoid repeated reboots.

## Firmware specifications

- OpenWrt 25.12.6 · Linux 6.12.118 · ARM64 · build 36
- 4G LTE and 5G NR Band Lock with saved selections
- Modem DNS with Cloudflare defaults and no ISP fallback on fresh installs
- IMEI, APN, TTL, IPv6 hop limit and neighbouring cell views
- SMS inbox, reply and forwarding. Sending and modem storage are experimental.
- Experimental RJ11. Ringing and two-way audio remain unverified.

## Advanced use

- `--trial` verifies an already staged, exact image pair before changing bootctrl and rebooting. Use only from healthy stock. Do not repeat after a failed boot.
- If you downloaded [install.sh](install.sh) locally on the modem, use `bash install.sh --check` and `bash install.sh --install-first-time` with Bash, or substitute `sh` on stock BusyBox. Use only one installation method.
- Already running Carbon? Use **JunWRT Update** on eligible slot A installations. Slot B sysupgrade remains unsupported. [OTA and signing](docs/OTA.md) · [Changelog](CHANGELOG.md)

## Compatibility and precautions

- Only meteor2 on stock OpenWrt 19.07.7 and Linux 4.19.190 with 256 MiB system partitions. Stock A targets B. Stock B targets A. Back up both slots and use stable power.
- Confirm a valid per-chip vendor licence independently. Nonempty proinfo is insufficient evidence. JunWRT activation is separate.
- **Fresh installations use the root password `junwrt` for SSH and LuCI.** Change it immediately on an isolated LAN.
- Both slot directions were simulated. Hardware boot and recovery remain unverified. A trial does not guarantee recovery.
- Use a trusted copy of the installer. Its embedded key fingerprint authenticates the manifest. An attacker who can replace the initial script can also replace that fingerprint. Archived launchers use the older workflow and default to installation.
