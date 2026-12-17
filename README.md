# JunWRT Carbon r3.5

OpenWrt firmware for the Telstra 5G Modem 2 (Arcadyan AW1000 Ultra, meteor2 / MT6890).

## Install with PuTTY or Termius · Pasang melalui PuTTY atau Termius

**Healthy stock firmware only.** Back up both slots, confirm licence validity and read [precautions](#compatibility-and-precautions). Hardware recovery is unverified. Already using JunWRT? See [upgrade options](#advanced-use).

**Untuk modem dengan sistem asal yang stabil sahaja.** Buat sandaran kedua-dua slot dan pastikan lesen sah. Pemulihan pada modem sebenar belum disahkan.

Connect by Ethernet and log in over SSH as `root`. Paste this line and press Enter.

Sambungkan kabel LAN dan log masuk melalui SSH sebagai `root`. Tampal arahan ini dan tekan Enter.

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh
~~~

Choose **1 for English** or **2 for Bahasa Melayu**, then press Enter. The remaining steps appear in your chosen language.

Pilih **1 untuk bahasa Inggeris** atau **2 untuk Bahasa Melayu**, kemudian tekan Enter. Arahan seterusnya akan dipaparkan dalam bahasa pilihan anda.

1. **Wait for CHECK PASSED / Tunggu SEMAKAN LULUS.** If you see STOP, send the error to your seller. Jika tertera BERHENTI, hantar mesej ralat kepada penjual.
2. **Press 1 to continue or 0 to exit.** Tekan 1 untuk meneruskan atau 0 untuk keluar. Press Enter after your choice. Tekan Enter selepas memilih.
3. **The target slot will be erased.** Type exactly what you see (`install-a` or `install-b`) and press Enter. Slot sasaran akan dipadam. Taip arahan yang dipaparkan dan tekan Enter.
4. **Keep power on through all eight stages.** The modem restarts automatically and SSH disconnects. Jangan matikan modem sepanjang lapan langkah. Modem akan dimulakan semula secara automatik dan sambungan SSH akan terputus.

### After restart · Selepas modem dimulakan semula

On fresh installations log in as `root` with password `junwrt`. Change it immediately on an isolated LAN.

Untuk pemasangan baharu, log masuk sebagai `root` dengan kata laluan `junwrt`. Tukar kata laluan dengan segera pada rangkaian LAN yang terasing.

Verify the trial boot · Semak but percubaan

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh -s -- --resume
~~~

This does not commit the slot. Avoid repeated reboots. Slot belum disahkan secara kekal. Jangan mulakan semula modem berulang kali.

## Firmware specifications

- OpenWrt 25.12.6 · Linux 6.12.118 · ARM64 · build 40
- 4G LTE and 5G NR Band Lock with saved selections
- Modem DNS with Cloudflare defaults and no ISP fallback on fresh installs
- IMEI, APN, TTL, IPv6 hop limit and neighbouring cell views
- SMS inbox, reply and forwarding. Sending and modem storage are experimental.
- Experimental RJ11. Ringing and two-way audio remain unverified.

## Existing Carbon modems · Modem Carbon sedia ada

**Carbon builds 36–39 on slot A** — If the updater fails on download or install, run this once over SSH before checking again. It backs up and repairs the OTA helpers and update page. It does not flash or reboot. Wait for any active download to finish first.

**Carbon binaan 36–39 pada slot A** — Jika kemas kini gagal, tunggu muat turun selesai dan jalankan arahan ini sekali melalui SSH. Skrip ini membuat sandaran dan membaiki fail kemas kini tanpa memasang perisian tegar atau memulakan semula modem.

~~~sh
( f=$(mktemp) || exit 1; trap 'rm -f "$f"' EXIT; curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/tools/repair-ota.sh -o "$f" && echo 'b1f525a248a143e9aaea2c29bc26d874c554d43cfdbcd87521da2bd1a9eec00f  '"$f" | sha256sum -c - && sh "$f" )
~~~

Press Ctrl+F5 on JunWRT Update. Check for updates again and download build 40 even if an older package was ready.

Back up settings and use **System → JunWRT Update** on eligible slot A installations. Build 38 removes the two bare Cloudflare overrides from saved DNS settings and ignores them on future dnsmasq starts. Custom upstream servers and domain-specific mappings stay in place.

If GitHub resolves to 1.1.1.1 or 1.0.0.1, the modem cannot fetch OTA. Open [the offline DNS repair](tools/repair-dns.sh) on a connected device and paste the entire script into the modem's root SSH session. This also repairs saved settings on slot B. Check that the final lookup returns GitHub addresses before retrying. Slot B still requires a separate firmware upgrade path.

Jika GitHub memaparkan 1.1.1.1 atau 1.0.0.1, buka [skrip pembaikan DNS](tools/repair-dns.sh) pada peranti yang mempunyai Internet. Salin seluruh skrip ke sesi SSH root modem. Semak keputusan carian GitHub sebelum mencuba OTA semula. OTA hanya untuk slot A.

## Advanced use

Use `sh install.sh --check` for a read-only check or `sh install.sh --install-first-time` to skip the menu and keep the target confirmation. A successful check cannot prove licence validity. Installation sets three trial attempts.

- `--trial` verifies an already staged, exact image pair before changing bootctrl and rebooting. Use only from healthy stock. Do not repeat after a failed boot.
- If you downloaded [install.sh](install.sh) locally on the modem, use `bash install.sh --check` and `bash install.sh --install-first-time` with Bash, or substitute `sh` on stock BusyBox. Use only one installation method.
- Already running Carbon? Use **JunWRT Update** on eligible slot A installations. Slot B sysupgrade remains unsupported. [OTA and signing](docs/OTA.md) · [Changelog](CHANGELOG.md)

## Compatibility and precautions

- Only meteor2 on stock OpenWrt 19.07.7 and Linux 4.19.190 with 256 MiB system partitions. Stock A targets B. Stock B targets A. Back up both slots and use stable power.
- Confirm a valid per-chip vendor licence independently. Nonempty proinfo is insufficient evidence. JunWRT activation is separate.
- **Fresh installations use the root password `junwrt` for SSH and LuCI.** Change it immediately on an isolated LAN.
- Both slot directions were simulated. Hardware boot and recovery remain unverified. A trial does not guarantee recovery.
- Use a trusted copy of the installer. Its embedded key fingerprint authenticates the manifest. An attacker who can replace the initial script can also replace that fingerprint. Archived launchers use the older workflow and default to installation.
