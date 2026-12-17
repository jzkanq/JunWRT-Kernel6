# JunWRT Kernel 6 · Carbon r3.5 RC2

**Experimental SSH installer for Telstra AW1000 Ultra (meteor2).** Tested on simulated partitions only. Boot and recovery on hardware remain unverified. For first installation from healthy stock OpenWrt 19.07.7 / Linux 4.19.190 with 256 MiB system partitions only.

Back up both slots. Independently verify the vendor per-chip licence before installing. Nonempty proinfo alone cannot establish validity. JunWRT activation is separate. Use stable power and wired LAN. Sign in as root with PuTTY or another SSH client.

Fresh installs use **junwrt** for LuCI and SSH root. Change this immediately on an isolated LAN before giving anyone network access.

Already running Carbon r3.4 on slot A? Use the [OTA release](https://github.com/jzkanq/JunWRT-Kernel6/releases/tag/carbon-35) if eligible. This SSH installer is for stock firmware only. If you already staged r3.4 and still need its trial command, use the [previous launcher](https://github.com/jzkanq/JunWRT-Kernel6/blob/93701dd/i).

### 1. Check and install

**This immediately overwrites the inactive system and boot partitions if checks pass.** Stock A writes B. Stock B writes A. The active images and boot record stay unchanged. Do not disconnect until verification finishes.

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/35 | sh
~~~

For checks alone, replace the final sh with sh -s check.

### 2. Switch to the verified installation

Only after the installer reports successful verification or Already staged, run this from stock.

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/35 | sh -s trial
~~~

Confirm the displayed target by typing trial-a or trial-b as prompted. This changes boot priorities, sets three trial attempts and reboots. SSH will disconnect. Do not repeat after a failed boot.

### 3. Verify after reconnecting

~~~sh
curl -fsSL https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main/35 | sh -s resume
~~~

This checks the running image and bootguard. It does not commit the slot. Avoid repeated reboots. Recovery is not guaranteed. The included sysupgrade is A-only.

The launcher trusts the public main branch and pins the downloaded installer by SHA-256. The installer verifies compressed downloads, expanded images and partition readback. It checks board, layout, boot record, active stock indicators and live crash markers. It cannot authenticate stock or rule out past crashes. A pinned WoobZ blockdev utility is downloaded if blockdev is absent.
