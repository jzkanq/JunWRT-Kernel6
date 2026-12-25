# JunWRT Carbon r3.5

**Build 60 · Release candidate.** Offline and service checks passed. Physical boot, automatic activation and recovery still need hardware testing. USB and RJ11 are outside this build.

**Binaan 60 · Calon keluaran.** Ujian luar talian dan perkhidmatan lulus. But, pengaktifan automatik dan pemulihan pada modem sebenar belum disahkan. USB dan RJ11 belum disertakan.

OpenWrt firmware for the Telstra 5G Modem 2 (Arcadyan AW1000 Ultra, meteor2 / MT6890).

| Edition | Build | Login and Overview |
| --- | --- | --- |
| JunWRT | 60 | JunWRT mark and wordmark on login, original device name on Overview |
| KhairulWRT | 60 | Shield, Made by JunWRT credit and branded Overview with modem illustration |

**Red 2.5G port** — Fresh installations and factory resets use this port for LAN access at `192.168.1.1`. Disconnect any upstream cable first. An upgrade that retains network settings keeps the existing port role, including wired WAN.

**Port merah 2.5G** — Selepas pemasangan baharu atau tetapan semula kilang, port ini berfungsi sebagai LAN untuk akses ke `192.168.1.1`. Cabut kabel daripada modem atau penghala huluan dahulu. Kemas kini yang mengekalkan tetapan rangkaian turut mengekalkan fungsi port sedia ada, termasuk WAN berwayar.

## Install with PuTTY or Termius · Pasang melalui PuTTY atau Termius

**Healthy stock firmware only.** Back up both slots, confirm licence validity and read [precautions](#compatibility-and-precautions). Hardware recovery is unverified. Already using JunWRT? See [upgrade options](#advanced-use).

**Untuk modem dengan sistem asal yang stabil sahaja.** Buat sandaran kedua-dua slot dan pastikan lesen sah. Pemulihan pada modem sebenar belum disahkan.

Connect to the modem by Ethernet or Wi-Fi. Log in over SSH as `root`, paste this line and press Enter. Ethernet is recommended.

Sambung melalui kabel LAN atau Wi-Fi modem. Kabel LAN disyorkan. Log masuk melalui SSH sebagai `root`. Tampal arahan ini dan tekan Enter.

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh
~~~

### KhairulWRT edition · Edisi KhairulWRT

Fresh installs use **KhairulWRT 2.4G** and **KhairulWRT 5G**. OTA keeps saved Wi-Fi names and passwords.

Pemasangan baharu menggunakan **KhairulWRT 2.4G** dan **KhairulWRT 5G**. Kemas kini OTA mengekalkan nama dan kata laluan Wi-Fi yang disimpan.

Use this command **instead of the one above** for KhairulWRT. Check the name before confirming. Both installers erase the target slot. The reseller edition has a separate signed update feed.

Untuk KhairulWRT, gunakan arahan ini **sahaja**. Semak nama sebelum mengesahkan. Kedua-dua pemasang memadam slot sasaran. Edisi KhairulWRT mempunyai saluran kemas kini tersendiri.

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh -s -- -kseller
~~~

The longer form `sh -s -- install -kseller` also opens the guided reseller installer.

### Both editions · Kedua-dua edisi

Choose **1 for English** or **2 for Bahasa Melayu**, then press Enter. The remaining steps appear in your chosen language.

Pilih **1 untuk bahasa Inggeris** atau **2 untuk Bahasa Melayu**, kemudian tekan Enter. Arahan seterusnya akan dipaparkan dalam bahasa pilihan anda.

1. **Wait for CHECK PASSED / Tunggu SEMAKAN LULUS.** If you see STOP, send the error to your seller. Jika tertera BERHENTI, hantar mesej ralat kepada penjual.
2. **Copy the modem ID.** In PuTTY, drag across the ID to copy it. In Termius, select it and tap Copy. Send the ID and edition to your seller. Leave the window open. Paste your JUN code and press Enter. The code stays hidden. Press `1` then Enter to show the ID again, or Enter alone to exit safely.

   **Salin ID modem.** Dalam PuTTY, seret tetikus untuk memilih dan menyalin ID. Dalam Termius, pilih ID dan tekan Salin. Hantar ID dan edisi kepada penjual. Biarkan tetingkap terbuka. Tampal kod JUN dan tekan Enter. Kod tidak dipaparkan. Tekan `1` dan Enter untuk melihat ID semula, atau Enter sahaja untuk keluar.
3. **The target slot will be erased.** Type exactly what you see (`install-a` or `install-b`) and press Enter. Slot sasaran akan dipadam. Taip arahan yang dipaparkan dan tekan Enter.
4. **Wait for BACKGROUND STARTED.** You can then close Termius or PuTTY. Keep the modem powered and connected to the internet. It restarts automatically after verification.
   **Tunggu PEMASANGAN LATAR BERMULA.** Selepas itu, anda boleh menutup Termius atau PuTTY. Pastikan bekalan kuasa dan Internet modem kekal aktif. Modem akan dimulakan semula secara automatik selepas pengesahan.

### Lost the connection? · Sambungan terputus?

Reconnect to stock SSH before reboot and check the latest progress. **Do not run the installer again.**

Sambung semula ke SSH sistem asal sebelum modem dimulakan semula dan semak kemajuan. **Jangan jalankan pemasang sekali lagi.**

~~~sh
cat /tmp/junwrt-install/progress
~~~

The log clears on reboot. If it is missing, stopped or unclear, keep power on and contact support. Background installation applies only to first-time installs. Disconnects were simulated offline. Live Wi-Fi testing is pending.

Log dipadam apabila modem dimulakan semula. Jika log tiada, terhenti atau kurang jelas, jangan matikan modem. Hubungi penjual. Pemasangan latar hanya untuk pemasangan pertama. Ujian Wi-Fi pada modem sebenar masih belum dijalankan.

### After restart · Selepas modem dimulakan semula

On a fresh install, reconnect with Wi-Fi password `junwrt88`, open [192.168.1.1](http://192.168.1.1/) and change both the Wi-Fi and admin passwords immediately. OTA keeps saved settings.

Untuk pemasangan baharu, sambung semula dengan kata laluan Wi-Fi `junwrt88`, buka [192.168.1.1](http://192.168.1.1/) dan terus tukar kata laluan Wi-Fi dan pentadbir. OTA mengekalkan tetapan yang disimpan.

On fresh installations log in as `root` with password `junwrt`. Change it immediately on an isolated LAN.

Untuk pemasangan baharu, log masuk sebagai `root` dengan kata laluan `junwrt`. Tukar kata laluan dengan segera pada rangkaian LAN yang terasing.

Verify the trial boot · Semak but percubaan

Wait for at least 90 seconds of healthy network and SSH service before checking. Each edition renews the active JunWRT slot’s five attempts after every healthy start. The bootloader is expected to choose stock on the next start after five counted unsuccessful attempts. Some abnormal restarts skip counting. Physical fallback remains unverified. A restart before the health check finishes can consume an attempt. If verification fails, keep power on and contact support.

Tunggu sekurang-kurangnya 90 saat selepas rangkaian dan SSH stabil. Kedua-dua edisi memulihkan lima percubaan selepas setiap but yang sihat. Jika pengesahan gagal, jangan mulakan semula modem. Hubungi penjual.

**JunWRT**

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh -s -- --resume
~~~

**KhairulWRT**

For KhairulWRT, put `-kseller` before `--resume`, `--check` or `--switch`. Untuk KhairulWRT, letakkan `-kseller` sebelum pilihan tersebut.

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh -s -- -kseller --resume
~~~

## Activation · Pengaktifan

Keep the modem online after its first restart. Check **System → Activation & License** for automatic activation. A signed key needs matching download access for this edition. Contact your seller if an old key works locally but cannot download.

Biarkan modem bersambung ke Internet selepas but pertama. Semak pengaktifan automatik di **System → Activation & License**. Jika kunci lama masih aktif tetapi muat turun gagal, hubungi penjual untuk semakan akses edisi anda.

**Before updating**, save your original activation key privately. Older updaters may require you to enter it again. If the page is waiting for hardware information, let it retry. If it keeps waiting, contact your seller before requesting a new key.

**Sebelum kemas kini**, simpan kunci pengaktifan asal anda di tempat selamat. Anda mungkin perlu memasukkannya semula selepas kemas kini daripada versi lama. Jika halaman masih menunggu maklumat perkakasan, biarkan sistem mencuba lagi. Hubungi penjual jika masalah berterusan.

On the same modem, try your previous key under **System → Activation & License** once startup finishes. If the Machine ID changed and the key is rejected, ask your seller to verify your purchase and reissue the key. Never post your key publicly.

Pada modem yang sama, cuba kunci lama di **System → Activation & License** selepas modem siap dimulakan. Jika Machine ID berubah dan kunci ditolak, minta penjual semak pembelian dan keluarkan kunci gantian. Jangan kongsi kunci secara terbuka.

## Firmware specifications

- OpenWrt 25.12.6 · Linux 6.12.118 · ARM64
- 4G LTE and 5G NR Band Lock with saved selections
- Modem DNS with Cloudflare defaults and no ISP fallback on fresh installs
- IMEI, APN, TTL, IPv6 hop limit and neighbouring cell views
- SMS inbox, reply and forwarding. Sending and modem storage are experimental.
- Experimental RJ11. Ringing and two-way audio remain unverified.

## Existing Carbon modems · Modem Carbon sedia ada

**Builds 55–58, slot A only.** Back up first. Confirm download access with your seller. Run this once to add encrypted updates, then open **System → JunWRT Update**. This step updates only the updater. Do not use the stock installer on a running JunWRT system.

**Binaan 55–58, slot A sahaja.** Buat sandaran dahulu dan sahkan akses muat turun dengan penjual. Jalankan arahan ini sekali untuk kemas kini terenkripsi. Kemudian buka **System → JunWRT Update**. Jangan gunakan pemasang sistem asal semasa JunWRT sedang berjalan.

~~~sh
(set -eu; umask 077; t=$(mktemp -d /tmp/jw.XXXXXX); cd "$t"; trap 'cd /; rm -rf "$t"' EXIT; u=https://github.com/jzkanq/JunWRT-Kernel6/releases/download/ota-bridge-1; for f in ota.tgz ota.sig; do curl -q -fsSL --proto '=https' --proto-redir '=https' --max-filesize 32768 --max-time 60 "$u/$f" -o "$f"; done; echo '624ec0fd673f7e8ddb6863a8c6e88b04d1622cb69a1daabcab47dbc859330ad8  ota.tgz' | sha256sum -c -; usign -V -p /etc/junwrt-ota.pub -m ota.tgz -x ota.sig; tar -xzf ota.tgz; sh bridge.sh)
~~~

**Carbon builds 36–41 on slot A** — Run this updater patch over SSH before checking for build 58. Older updaters cannot check remaining boot attempts. It backs up and repairs the OTA helpers and update page. It does not flash or reboot. Wait for any active download to finish first.

**Carbon binaan 36–41 pada slot A** — Sebelum menyemak binaan 58, tunggu muat turun selesai dan jalankan arahan ini sekali melalui SSH. Skrip ini membuat sandaran dan membaiki fail kemas kini tanpa memasang perisian tegar atau memulakan semula modem.

~~~sh
( f=$(mktemp) || exit 1; trap 'rm -f "$f"' EXIT; curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/tools/repair-ota.sh -o "$f" && echo 'b5958d58b174f930e98260ba3ffa6765b63f6d84c69a3c37d83008a8968dbe01  '"$f" | sha256sum -c - && sh "$f" )
~~~

If the updater blocks installation, stop and contact support before rebooting. The updater patch cannot restore exhausted attempts. Build 49 includes the corrected crash check from build 48. If an older build cannot verify its remaining attempts, keep power on and contact support. A modem already back on stock needs separate recovery. Do not use the first-time installer to preserve an existing JunWRT installation.

Press Ctrl+F5 on JunWRT Update. Check for updates again and download the latest build for your edition even if an older package was ready.

Back up settings and use **System → JunWRT Update** on eligible slot A installations. Build 38 removes the two bare Cloudflare overrides from saved DNS settings and ignores them on future dnsmasq starts. Custom upstream servers and domain-specific mappings stay in place.

If GitHub resolves to 1.1.1.1 or 1.0.0.1, the modem cannot fetch OTA. Open [the offline DNS repair](tools/repair-dns.sh) on a connected device and paste the entire script into the modem's root SSH session. This also repairs saved settings on slot B. Check that the final lookup returns GitHub addresses before retrying. Slot B still requires a separate firmware upgrade path.

Jika GitHub memaparkan 1.1.1.1 atau 1.0.0.1, buka [skrip pembaikan DNS](tools/repair-dns.sh) pada peranti yang mempunyai Internet. Salin seluruh skrip ke sesi SSH root modem. Semak keputusan carian GitHub sebelum mencuba OTA semula. OTA hanya untuk slot A.

## Boot Slot Manager · Tukar slot

**Experimental, simulated on both layouts.** Use only with healthy JunWRT build 49, 52, 54, 55, 56, 57, 58 or 60, or KhairulWRT build 50, 51, 53, 54, 55, 56, 57, 58 or 60, confirmed working stock, valid licence, stable power and backups. Save the command for your edition before switching. On JunWRT open **System → Boot Slot Manager** or use SSH. On stock use SSH.

**JunWRT**

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh -s -- --switch
~~~

**KhairulWRT**

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh -s -- -kseller --switch
~~~

Confirm the displayed destination to restart. The manager backs up the 16-byte record under /root/junwrt-slot.* and changes only the JunWRT priority. Return requires the parked record and matching signed release. If stock changes the record or the published image differs, stop and contact support. Never use first-time install to switch. Physical fallback and round trips are unverified.

**Percubaan sahaja.** Pastikan kedua-dua sistem berfungsi, lesen sah, kuasa stabil dan sandaran tersedia. Simpan arahan di atas sebelum menukar slot. Gunakan arahan yang sama untuk kembali dari sistem asal. Jika semakan gagal, berhenti dan hubungi penjual.

## Advanced use

Use `sh install.sh --check` for a read-only check or `sh install.sh --install-first-time` to skip the menu and keep the target confirmation. A successful check cannot prove licence validity. Installation sets five trial attempts.

- `--trial` verifies an already staged, exact image pair before changing bootctrl and rebooting. Use only from healthy stock. Do not repeat after a failed boot.
- If you downloaded [install.sh](install.sh) locally on the modem, use `bash install.sh --check` and `bash install.sh --install-first-time` with Bash, or substitute `sh` on stock BusyBox. Use only one installation method.
- Already running Carbon? Use **JunWRT Update** on eligible slot A installations. Slot B sysupgrade remains unsupported. [OTA and signing](docs/OTA.md) · [Changelog](CHANGELOG.md)

## Compatibility and precautions

- Only meteor2 on stock OpenWrt 19.07.7 and Linux 4.19.190 with 256 MiB system partitions. Stock A targets B. Stock B targets A. Back up both slots and use stable power.
- Confirm a valid per-chip vendor licence independently. Nonempty proinfo is insufficient evidence. JunWRT activation is separate.
- **Fresh installations use the root password `junwrt` for SSH and LuCI.** Change it immediately on an isolated LAN.
- Both slot directions were simulated. Hardware boot and recovery remain unverified. A trial does not guarantee recovery.
- Use a trusted copy of the installer. Its embedded key fingerprint authenticates the manifest. An attacker who can replace the initial script can also replace that fingerprint. Archived launchers use the older workflow and default to installation.
