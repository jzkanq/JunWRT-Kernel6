# JunWRT Carbon · Release notes

[Installation](README.md) · [Updates](docs/OTA.md)

## Carbon r3.5 Build 66 · Release candidate

JunWRT and KhairulWRT now include multicore CAKE, Wi-Fi transmit assistance and experimental recovery when a 160 MHz client gets stuck at a low transmit rate. Fresh installs use 80 MHz on 5 GHz. Keep this setting for normal use. Real-world throughput and boot recovery remain unverified.

The guided installer keeps the active stock slot. Existing Build 60 installations retain their update channel. Build 66 has separate signed slot A feeds by edition and boot image.

## Carbon r3.5 Build 60 · Release candidate

Both editions add encrypted downloads, JUN6 device IDs and first-boot activation by seller code. Existing valid AW1K bindings remain supported. Adds connection recovery checks, saved radio settings, SQM queue protection and four-core receive steering. The red port stays LAN on fresh installs. Existing WAN settings are preserved. Internal storage support is opt-in for matching hardware. Physical performance, boot and recovery remain unverified.

## Features and limitations

- OpenWrt 25.12.6 · Linux 6.12.118 · ARM64
- 4G LTE and 5G NR Band Lock with saved selections
- Modem DNS with Cloudflare defaults and no ISP fallback on fresh installs
- IMEI, APN, TTL, IPv6 hop limit and neighbouring cell views
- SMS inbox, reply and forwarding. Sending and modem storage are experimental.
- Multicore CAKE and optional Wi-Fi transmit assistance. Throughput depends on the link and settings.
- RJ11 calling is unfinished. Do not rely on it for calls.
