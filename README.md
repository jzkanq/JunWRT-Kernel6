# JunWRT Carbon r3.5

**Build 66 RC** · Telstra 5G Modem 2 (Arcadyan AW1000 Ultra) · OpenWrt 25.12.6 · Linux 6.12.118

[What's new](CHANGELOG.md) · [Updates / Kemas kini](docs/OTA.md) · [Help / Bantuan](docs/HELP.md)

> **Already running JunWRT or KhairulWRT?** Use [the update guide](docs/OTA.md). The installer below erases the other slot.
>
> **Sudah guna JunWRT atau KhairulWRT?** Ikut [panduan kemas kini](docs/OTA.md). Pemasang di bawah akan memadam slot satu lagi.

## First installation · Pemasangan pertama

**Stock firmware only** · meteor2 / MT6890 · OpenWrt 19.07.7 · Linux 4.19.190 · 256 MiB system partitions

Confirm eligibility with your seller. Back up both slots, check that stock works and keep power and Internet connected. Unplug any upstream cable from the red 2.5G port. It becomes a LAN port after installation.

Sahkan kelayakan dengan penjual. Buat sandaran kedua-dua slot dan pastikan sistem asal berfungsi. Kekalkan bekalan kuasa dan Internet. Cabut kabel daripada penghala huluan di port merah 2.5G kerana port ini akan menjadi LAN.

### 1. Connect · Sambung

Use **PuTTY on PC** or **Termius on your phone**. Connect to the modem over SSH as `root` with your current stock password. Ethernet is recommended. Paste **one** command for your edition.

Guna **PuTTY di PC** atau **Termius di telefon**. Sambung ke modem melalui SSH sebagai `root` dengan kata laluan sistem asal. Sebaiknya gunakan kabel LAN. Tampal **satu** arahan mengikut edisi anda.

**JunWRT**

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh
~~~

**KhairulWRT**

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/install.sh | sh -s -- -kseller
~~~

### 2. Confirm · Sahkan

| English · Press 1 | Bahasa Melayu · Tekan 2 |
| --- | --- |
| Wait for **CHECK PASSED** and check the edition and Build 66. | Tunggu **SEMAKAN LULUS** dan semak edisi serta Binaan 66. |
| Send the modem ID and edition to your seller. In PuTTY, drag to copy. In Termius, select and tap Copy. | Hantar ID modem dan edisi kepada penjual. Di PuTTY, seret untuk menyalin. Di Termius, pilih dan tekan Salin. |
| Paste your JUN code or full key. Input stays hidden. | Tampal kod JUN atau kunci penuh. Input disembunyikan. |
| Confirm the target only when ready. Type exactly `install-a` or `install-b` as shown. | Sahkan slot sasaran apabila bersedia. Taip `install-a` atau `install-b` seperti yang dipaparkan. |
| Wait for **BACKGROUND STARTED**. Keep power and Internet on until the modem restarts. | Tunggu **PEMASANGAN LATAR BERMULA**. Kekalkan kuasa dan Internet sehingga modem dimulakan semula. |

**STOP / BERHENTI** · Keep power on. Save the error and contact your seller. Jangan matikan modem. Simpan mesej ralat dan hubungi penjual.

### 3. Reconnect · Sambung semula

| Fresh install · Pemasangan baharu | Login · Log masuk |
| --- | --- |
| Wi-Fi | Your edition’s 2.4G or 5G network · `junwrt88` |
| [WebUI](http://192.168.1.1/) & SSH | `root` / `junwrt` |

Change both passwords immediately on a private LAN. Check **System → Activation & License**, then [verify startup](docs/HELP.md).

Tukar kedua-dua kata laluan segera pada rangkaian peribadi. Semak **System → Activation & License**, kemudian [sahkan but](docs/HELP.md).

---

**Release candidate** · Keep 5 GHz at the default **80 MHz**. Recovery for slow 160 MHz downloads is experimental. Physical boot, activation, throughput and fallback still need testing.

**Calon keluaran** · Kekalkan **80 MHz** untuk Wi-Fi 5 GHz. Pemulihan kelajuan 160 MHz masih dalam percubaan. But, pengaktifan, kelajuan dan pemulihan pada modem sebenar masih perlu diuji.
