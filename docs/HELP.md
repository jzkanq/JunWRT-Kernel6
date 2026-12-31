# Installation help · Bantuan pemasangan

[Installation / Pemasangan](../README.md) · [Updates / Kemas kini](OTA.md)

## Verify startup · Sahkan but

After a fresh Build 70 installation, use the command for your edition. It checks the installed images and boot status without flashing or restarting.

Selepas pemasangan baharu Binaan 70, pilih arahan mengikut edisi. Semakan ini tidak menulis imej atau memulakan semula modem.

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

## Lost SSH during installation · Sambungan SSH terputus

Reconnect to stock SSH before reboot and check the latest progress. **Do not run the installer again.**

Sambung semula ke SSH sistem asal sebelum modem dimulakan semula dan semak kemajuan. **Jangan jalankan pemasang sekali lagi.**

~~~sh
cat /tmp/junwrt-install/progress
~~~

The log clears on reboot. If it is missing, stopped or unclear, keep power on and contact support. Background installation applies only to first-time installs. Disconnects were simulated offline. Live Wi-Fi testing is pending.

Log dipadam apabila modem dimulakan semula. Jika log tiada, terhenti atau kurang jelas, jangan matikan modem. Hubungi penjual. Pemasangan latar hanya untuk pemasangan pertama. Ujian Wi-Fi pada modem sebenar masih belum dijalankan.

## Activation · Pengaktifan

At the code prompt, press `1` then Enter to see your modem ID again. Press Enter alone to exit before installation. Never share your key publicly.

Pada ruangan kod, tekan `1` kemudian Enter untuk melihat ID modem semula. Tekan Enter sahaja untuk keluar sebelum pemasangan. Jangan kongsi kunci secara terbuka.

Keep the modem online after its first restart. Check **System → Activation & License** for automatic activation. A signed key needs matching download access for this edition. Contact your seller if an old key works locally but cannot download.

Biarkan modem bersambung ke Internet selepas but pertama. Semak pengaktifan automatik di **System → Activation & License**. Jika kunci lama masih aktif tetapi muat turun gagal, hubungi penjual untuk semakan akses edisi anda.

**Before updating**, save your original activation key privately. Older updaters may require you to enter it again. If the page is waiting for hardware information, let it retry. If it keeps waiting, contact your seller before requesting a new key.

**Sebelum kemas kini**, simpan kunci pengaktifan asal anda di tempat selamat. Anda mungkin perlu memasukkannya semula selepas kemas kini daripada versi lama. Jika halaman masih menunggu maklumat perkakasan, biarkan sistem mencuba lagi. Hubungi penjual jika masalah berterusan.

On the same modem, try your previous key under **System → Activation & License** once startup finishes. If the Machine ID changed and the key is rejected, ask your seller to verify your purchase and reissue the key. Never post your key publicly.

Pada modem yang sama, cuba kunci lama di **System → Activation & License** selepas modem siap dimulakan. Jika Machine ID berubah dan kunci ditolak, minta penjual semak pembelian dan keluarkan kunci gantian. Jangan kongsi kunci secara terbuka.

## Boot Slot Manager · Tukar slot

**Experimental, simulated on both layouts.** Use only with healthy JunWRT build 49, 52, 54, 55, 56, 57, 58, 60, 66 or 70, or KhairulWRT build 50, 51, 53, 54, 55, 56, 57, 58, 60, 66 or 70, confirmed working stock, valid licence, stable power and backups. Save the command for your edition before switching. On JunWRT open **System → Boot Slot Manager** or use SSH. On stock use SSH.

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

## Advanced checks · Semakan lanjutan

Run `sh install.sh --check` on stock for preflight only. A pass does not confirm eligibility. Use `-kseller` before the option for KhairulWRT. Only use `--trial` with a verified, staged pair on healthy stock. Never repeat it after a failed boot.

Gunakan `sh install.sh --check` pada sistem asal untuk semakan awal sahaja. Keputusan lulus tidak mengesahkan kelayakan. Letakkan `-kseller` sebelum pilihan untuk KhairulWRT. Gunakan `--trial` hanya untuk pasangan imej yang telah disahkan pada sistem asal yang stabil. Jangan ulang selepas but gagal.

Use a trusted copy of [install.sh](../install.sh). It pins the verification key for signed manifests. Replacing the launcher itself could also replace that trust anchor.
