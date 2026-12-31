# Updates · Kemas kini

[Installation / Pemasangan](../README.md) · [Help / Bantuan](HELP.md)

**Back up your settings and save your original activation key privately first.** On eligible slot A modems, open **System → JunWRT Update** and check for updates. Use only the signed update offered for your edition and boot image. Keep power connected during installation. If the updater blocks installation, keep the modem on and contact your seller before restarting.

**Buat sandaran tetapan dan simpan kunci pengaktifan asal secara peribadi.** Untuk modem slot A yang layak, buka **System → JunWRT Update** dan semak kemas kini. Gunakan hanya kemas kini bertandatangan yang ditawarkan untuk edisi dan imej but anda. Jangan putuskan kuasa. Jika kemas kini disekat, hubungi penjual sebelum memulakan semula modem.

| Installed version · Versi semasa | Update path · Cara kemas kini |
| --- | --- |
| Build 70 - Slot A | Separate signed feed for each edition. Hardware testing pending. / Saluran bertandatangan mengikut edisi. Ujian modem belum selesai. |
| Build 66 · Slot A | Keep the existing feed. Build 70 requires a different boot image · Kekalkan saluran semasa. Binaan 70 memerlukan imej but lain |
| Build 60 · Slot A | Keep the compatible OTA channel. Build 66 needs a different boot image. · Kekalkan saluran OTA sedia ada. Binaan 66 memerlukan imej but yang berbeza. |
| Builds 55–58 · Slot A | See the one-time updater below · Lihat arahan sekali sahaja di bawah |
| Slot B, older or other builds · Slot B, binaan lama atau lain | Contact your seller with the build and active slot. Slot B OTA is unsupported. · Beritahu penjual nombor binaan dan slot aktif. OTA slot B tidak disokong. |

Do not force a kernel change, flash encrypted assets directly or run the stock installer from JunWRT. OTA preserves saved settings, including an existing wired WAN configuration.

Jangan paksa pertukaran kernel, pasang fail tersulit secara terus atau jalankan pemasang sistem asal dari JunWRT. OTA mengekalkan tetapan termasuk konfigurasi WAN berwayar.

## Builds 55–58 only · Binaan 55–58 sahaja

This command adds encrypted OTA support on **slot A**. It updates only the updater. It cannot install Build 66. Confirm download access with your seller first. Run once over SSH, then reopen **System → JunWRT Update**.

Arahan ini menambah sokongan OTA tersulit pada **slot A**. Hanya alat kemas kini akan dikemas kini. Arahan ini tidak memasang Binaan 66. Sahkan akses dengan penjual dahulu. Jalankan sekali melalui SSH dan buka semula **System → JunWRT Update**.

~~~sh
(set -eu; umask 077; t=$(mktemp -d /tmp/jw.XXXXXX); cd "$t"; trap 'cd /; rm -rf "$t"' EXIT; u=https://github.com/jzkanq/JunWRT-Kernel6/releases/download/ota-bridge-1; for f in ota.tgz ota.sig; do curl -q -fsSL --proto '=https' --proto-redir '=https' --max-filesize 32768 --max-time 60 "$u/$f" -o "$f"; done; echo '624ec0fd673f7e8ddb6863a8c6e88b04d1622cb69a1daabcab47dbc859330ad8  ota.tgz' | sha256sum -c -; usign -V -p /etc/junwrt-ota.pub -m ota.tgz -x ota.sig; tar -xzf ota.tgz; sh bridge.sh)
~~~

## DNS

If GitHub resolves to 1.1.1.1 or 1.0.0.1, the modem cannot fetch OTA. Open [the offline DNS repair](../tools/repair-dns.sh) on a connected device and paste the entire script into the modem's root SSH session. This also repairs saved settings on slot B. Check that the final lookup returns GitHub addresses before retrying. Slot B still requires a separate firmware upgrade path.

Jika GitHub memaparkan 1.1.1.1 atau 1.0.0.1, buka [skrip pembaikan DNS](../tools/repair-dns.sh) pada peranti yang mempunyai Internet. Salin seluruh skrip ke sesi SSH root modem. Semak keputusan carian GitHub sebelum mencuba OTA semula. OTA hanya untuk slot A.
