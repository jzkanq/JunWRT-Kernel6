# Release signing and slot-aware OTA

## Installer trust

The stock installer uses RSA-3072 with SHA-256 and PKCS#1 v1.5. It verifies the pinned public key, then the exact bytes of manifest.json before parsing fields. It verifies the fallback helper, compressed files, expanded partitions and readback. Resume checks the boot image and immutable SquashFS prefix because writable settings may have changed.

Use Python 3.10+ and cryptography from the repository root. Keep the private key outside Git in a restricted directory with an offline backup. The helper writes an unencrypted private key. On Unix use umask 077. For a new trust domain only, in a checkout without ota-public.pem, run

~~~sh
python3 tools/sign-manifest.py /secure/kernel6.pem --generate
~~~

Pin the printed public key fingerprint in install.sh and distribute that installer through a trusted channel. Never regenerate an existing release key during routine signing.

For a regular release, audit both profiles and place the audited root.gz, boot-a.gz and boot-b.gz in the assets directory. Build the bundled helper with the SDK command in src/blockdev.c. Use the existing private key and the corresponding release tag and build number.

~~~sh
python3 tools/sign-manifest.py /secure/kernel6.pem --assets ../assets --tag r35-b49 --build 49
openssl dgst -sha256 -verify ota-public.pem -signature manifest.sig manifest.json
python3 tests/installer.py ../assets
~~~

Run simulations on an isolated Linux host with Python, sh, OpenSSL, gzip and coreutils. Publish immutable release assets first. Verify downloaded hashes before publishing the manifest and signature together. Keep LF line endings. Update the minimum build and review platform checks when changing the supported base. The minimum build is a floor, not persistent rollback protection.

## KhairulWRT

Sign the second asset directory separately. Run the installer simulations for each edition with both signed manifests present.

~~~sh
python3 tools/sign-manifest.py /secure/kernel6.pem --kseller --assets ../kseller-assets --tag r35-kseller-b50 --build 50
KSELLER=1 python3 tests/installer.py ../kseller-assets
~~~

Publish KhairulWRT OTA packages under `carbon-kseller-N` and the signed `meteor2-p28-612118-kseller` feed under `ota-kseller`. Standard devices continue using `ota-stable`. Never interchange the feeds.

## OTA plan

Build 49 keeps the existing usign feed and key separate from the installer PEM. Existing clients remain slot A only. Do not send a slot B router the A-only sysupgrade package.

1. Read exactly one bootslot and root from /proc/cmdline. Match a with mmcblk0p28 and boot_a p26, or b with mmcblk0p41 and boot_b p39. Reject missing, duplicate or mismatched values.
2. Check meteor2 identity, partition names, device numbers, sizes, bootguard, crash markers and compatible boot digest for the active slot. Display the detected slot even when no upgrade is eligible.
3. Require signed metadata binding board, build, image type, supported active slot, size, boot digest and payload hash. Reject obsolete builds and unsupported slots before download. Recheck after staging and before applying.
4. Implement and independently audit a slot B writer and settings migration before enabling B. Keep stock recovery intact. Test both layouts, interruption, rollback and actual boots before claiming hardware acceptance. Never reuse the stock first-install path for OTA.
