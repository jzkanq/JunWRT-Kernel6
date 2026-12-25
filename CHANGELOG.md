## Carbon r3.5 Build 60 · Release candidate

Both editions add encrypted downloads, JUN6 device IDs and first-boot activation by seller code. Existing valid AW1K bindings remain supported. Adds connection recovery checks, saved radio settings, SQM queue protection and four-core receive steering. The red port stays LAN on fresh installs. Existing WAN settings are preserved. Internal storage support is opt-in for matching hardware. Physical performance, boot and recovery remain unverified.

# Changelog

## Build 58 · JunWRT and KhairulWRT

- Fixes activation waiting for hardware information on devices with missing or blank factory address files.
- Keeps existing valid IDs and Kernel 4 key matching. If the usual addresses are unavailable, the modem checks the factory 5 GHz address, then its storage chip ID. Unexpected changes and malformed addresses still stop activation.
- Keep your saved key. If an old key still reports a different ID, ask your seller about signed migration. Both editions tested offline. Hardware confirmation is pending.

## Build 57

Both editions recognise additional verified factory addresses for Kernel 4 keys. If an old key still fails because its original address is unavailable, ask your seller for a signed migration. Keep your working key and back up your settings. Offline tested only.

## Build 56 · JunWRT and KhairulWRT

- Activation checks the startup inventory before selecting a factory address. If the Wi-Fi field was absent at startup, verified WAN and LAN records are alternatives. An expected field that fails verification triggers a retry.
- The activation page retries through a second status channel and explains missing data. Signed keys matching known hardware identities remain supported.
- The red 2.5G port joins LAN on fresh installs and factory resets. Disconnect upstream cables first. Settings-preserving upgrades retain existing WAN configurations.
- Tested offline. Physical link speed, hardware recovery and live upgrade verification are pending.

## Build 55 · JunWRT and KhairulWRT

- Wait for the factory Wi-Fi address before displaying a Machine ID. The activation page retries automatically and ignores stale cached IDs.
- Retain signed Kernel 4 keys matching verified hardware identities. Keys based on lost temporary addresses may require seller review.
- Include the saved token in settings backups made by Build 55. Keep a private copy before upgrading from earlier versions.
- Tested offline on both layouts. Hardware upgrade testing is pending.

## Build 54 · JunWRT and KhairulWRT

- SQM starts disabled on fresh installs. HTB + fq_codel is the default queue. CAKE remains available.
- Zero disables either direction. Clearing Shape download removes the SQM redirect. Active shaping pauses firewall flow offload in both directions.
- Cellular receive work uses CPUs 2 and 3. Ethernet receive work uses CPU 1. For the original policy set telstra_sqm.main.balanced_rps to 0, commit telstra_sqm and restart during maintenance.
- Tested offline. Performance varies by network. Reboot, UDP and upgrade tests on hardware are pending.

## JunWRT 52 and KhairulWRT 53

Activation waits for verified factory data and ignores temporary interface addresses. Matching signed Kernel 4 keys remain usable on the same device. Old keys tied to lost random addresses may need reissue. Signature and expiry checks still apply. Tested offline.

## KhairulWRT build 51

Fresh installations use `KhairulWRT 2.4G` and `KhairulWRT 5G`. Saved Wi-Fi names and passwords are preserved on upgrade. Standard JunWRT remains on build 49.

## KhairulWRT build 50

The reseller installer selects build 50. Its Overview shows KhairulWRT and a small Made by JunWRT credit beside the shield. The modem illustration also appears on narrow screens. The network hostname is unchanged. Standard JunWRT stays on build 49.

## Changes in build 49

JunWRT login now uses the matching light or dark brand mark and wordmark. The optional KhairulWRT edition uses its own shield, dashboard artwork and Made by JunWRT credit. Each edition has a separate signed installer manifest and OTA feed. Use the same edition when resuming or returning from stock.

## Changes in build 48

Normal ramoops startup messages no longer block healthy boot renewal or Boot Slot Manager. Kernel faults still block both operations. The installer retains background installation and verifies parked build 47 images against their original signed manifest. OTA remains limited to eligible slot A installations. Both layouts were tested offline. Physical fallback remains unverified.

## Installer update for build 47

After first-time installation is confirmed, a background worker handles downloads, verification, writes and restart. Wait for the background start message before closing SSH. Read progress with `cat /tmp/junwrt-install/progress` before reboot. Disconnects and duplicate starts passed offline simulations on both layouts. Physical Wi-Fi testing is pending. The installer now distinguishes normal ramoops messages from kernel Oops faults. Firmware and OTA images are unchanged.

## Changes in build 47

Five trial attempts on either layout. Renewal requires 90 seconds of continuous health and preserves the confirmed stock record. The Linux rescue threshold also moves to five. Stock return supports matching parked build 46 images. OTA remains limited to eligible slot A installations. Some restart paths skip counting. Hardware fallback still needs testing.

## Changes in build 46

Optional System > Boot Slot Manager and SSH --switch for healthy JunWRT and confirmed stock. Preserves trial renewal. Simulated only. Stock return requires matching signed images and intact slot metadata.

## Changes in build 45

Starts the stock 2.5G WAN service when the MDIO device is available. Checks partition offsets and retries HTTPS for up to 60 seconds during resume. Retains the TCP fix and three-attempt renewal. The MDIO interface is unconfirmed on 6.12. Cold-start WAN and physical fallback still need hardware testing. OTA remains slot A only.

## Changes in build 44

After a healthy startup, JunWRT restores the active trial slot to three attempts and verifies the record. The stock slot stays available. The installer’s read-only resume check now confirms the counter. Both slot directions were simulated. Physical bootloader fallback is unverified.

## Changes in build 43

OTA checks run in the background. The update page shows the running build and retries interrupted status requests without repeating installation. A read-only preflight blocks uncertain recovery layouts and low trial counts. No boot counters are changed by this check.

## Changes in build 41

Overview now shows a dismissible warning and a direct link to Activation & License when JunWRT reports an unactivated modem or an invalid key. The warning adapts to phone screens and both themes. Activation and license checks are unchanged.

## Changes in build 40

OTA installation runs in a separate session. The update page polls verification and installation progress. Builds 36–39 can use the repair script before upgrading.

## Changes in build 39

OTA staging and installation now check directory ownership and permissions with BusyBox ls. The repair script updates known builds 36–38. Signed metadata, image checks and sysupgrade compatibility tests remain required.

## Changes in build 38

Repairs bare 1.1.1.1 and 1.0.0.1 address overrides in saved dnsmasq settings on upgrade. Filters these overrides at startup even after restoring old backups. Keeps scoped rules and upstream DNS choices. Includes a standalone repair for devices unable to reach the update server.

## Changes in build 37

Restores the Carbon JunWRT Update page with progress indicators and installed version details. Restores the Carbon Tailscale page while keeping one-click sign-in and DNS preferences. Eligible slot A devices on build 36 can use JunWRT Update. Back up settings first. The stock installer supports either slot layout. Hardware acceptance is pending.

## Installer update

Unified the stock installer, added a signed release manifest and bundled the ARM64 block protection helper. The firmware payloads are unchanged. Previous launchers are archived under legacy/.

## Changes in build 36

Modem now includes Band Lock and Modem DNS. Fresh installs use Cloudflare 1.1.1.1 and 1.0.0.1 in order without ISP resolver fallback. DNS is unencrypted. Review custom DNS, proxy and VPN settings after upgrading.

Updated JunWRT branding, IMEI, APN, TTL and neighbouring cell views. Picking a neighbouring cell fills a confirmation form. SMS supports polling, compose, reply and manual forwarding. Sending and storage selection are experimental. Modem memory depends on device support. Carrier charges may apply. RJ11 remains experimental.

The OTA channel uses build 36 for r3.5 because RC2 already uses 35. OTA is rootfs-only on eligible slot A systems. If you previously staged RC2, use the [RC2 launcher](https://github.com/jzkanq/JunWRT-Kernel6/blob/4ae39ea9b3076ec549a0aa48d77da8100a269124/35) for that installation's trial and resume steps.
