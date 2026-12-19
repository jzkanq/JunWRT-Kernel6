#!/bin/sh
# Parse the entire installer before running commands from a pipe.
junwrt_main() {
set -eu
umask 077
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
# Accept the explicit "install -kseller" spelling as well as the short flag.
if [ "$#" -eq 2 ] && [ "$1" = install ] && [ "$2" = -kseller ]; then shift; fi
edition=JunWRT
prefix=
if [ "${1:-}" = -kseller ]; then
 edition=KhairulWRT
 prefix=kseller-
 shift
fi
[ "$#" -le 1 ] || exit 2
case "${1:---guide}" in
 --guide) mode=guide;;
 --check) mode=check;;
 --install-first-time) mode=install;;
 --switch) mode=switch;;
 --trial) mode=trial;;
 --resume) mode=resume;;
 *) echo "Usage: sh install.sh [-kseller] [--check|--install-first-time|--trial|--resume|--switch]" >&2; exit 2;;
esac
echo "$edition Carbon  |  AW1000 Ultra"
while :; do
 printf '\n1  English\n2  Bahasa Melayu\n\nChoose language / Pilih bahasa [1/2]: '
 read -r lang </dev/tty || exit 1
 case "$lang" in
  1|2) printf '\n'; break;;
  '') exit 0;;
  *) echo '1 or 2 / 1 atau 2';;
 esac
done
say(){
 if [ "$lang" = 1 ]; then echo "$1"; else echo "$2"; fi
}
die(){
 if [ "$lang" = 1 ]; then
  if [ "$*" = retries ]; then echo "[STOP] Boot retries not verified. Do not restart. Contact support." >&2
  else echo "[STOP] $*" >&2; fi
 else
  case "$*" in
   root) reason='Log masuk sebagai root.';;
   busy) reason='Pemasang sedang berjalan.';;
   crash) reason='Sistem tidak stabil. Jangan teruskan.';;
   'empty proinfo') reason='Maklumat lesen tiada.';;
   signature|'untrusted key') reason='Tandatangan atau kunci tidak sah.';;
   download) reason='Muat turun atau semakan fail gagal.';;
   memory|space) reason='Memori atau ruang tidak mencukupi.';;
   retries) reason='Percubaan but belum disahkan. Jangan mulakan semula modem. Hubungi penjual.';;
   'wait for bootguard') reason='Tunggu sehingga proses permulaan selesai.';;
   stock|*stock*) reason='Gunakan sistem asal yang serasi.';;
   *recovery*) reason='Status pemulihan belum disahkan.';;
   *read-only*) reason='Gagal memulihkan perlindungan tulis.';;
   readback|verification|trial|payload|boot|rootfs) reason='Pengesahan imej atau rekod but gagal.';;
   *) reason='Semakan keselamatan gagal. Hubungi penjual.';;
  esac
  echo "[BERHENTI] $reason" >&2
 fi
 exit 1
}
step(){
 printf '\n[%-8s] %s/8  %s\n' "$(echo '########' | cut -c1-"$1")" "$1" "$(say "$2" "$3")"
}
echo '===================================================='


say 'Checking your modem...' 'Sedang menyemak modem...'
[ "$(id -u)" = 0 ] || die root
L=/tmp/junwrt-r34.lock
if ! mkdir "$L" 2>/dev/null; then
 say 'Installer busy. Check progress with cat /tmp/junwrt-install/progress' 'Pemasang sedang berjalan. Semak kemajuan dengan cat /tmp/junwrt-install/progress'
 die busy
fi
restore(){
 if [ -n "$opened" ]; then
   "$bd" --setro "$opened" && [ "$("$bd" --getro "$opened")" = 1 ] || die "restore read-only failed $opened"
   opened=
 fi
}
opened=
cleanup(){
 if [ "$?" != 0 ]; then
say "STOP - Keep power on. Save the error and contact support." "BERHENTI - Jangan matikan modem. Simpan mesej ralat dan hubungi penjual." >&2

 fi
 restore
 rm -f "$L"/boot "$L"/root "$L"/download "$L"/blockdev "$L"/record "$L"/log "$L"/manifest.json "$L"/manifest.sig "$L"/ota-public.pem
 rmdir "$L"
}
trap cleanup EXIT
trap 'exit 1' INT HUP TERM

slot_plan() {
    case "$1:$2:$3:$4:$5" in
      a:/dev/mmcblk0p28:rootfs_a:boot_b:rootfs_b)
        recovery=a; target=b; boot_part=39; root_part=41
        boot_digest="$boot_b" ;;
      b:/dev/mmcblk0p41:rootfs_b:boot_a:rootfs_a)
        recovery=b; target=a; boot_part=26; root_part=28
        boot_digest="$boot_a" ;;
      *) return 1 ;;
    esac
    [ "$6" = approved-stock ] && [ "$7" = 4.19.190 ] && [ "$8" = stock ] || return 1
    case "$9" in 0041423000000000????????????????) ;; *) return 1;; esac
    case "$9" in *[!0-9a-f]*) return 1;; esac
    a=$(printf '%s' "$9" | cut -c17-24)
    b=$(printf '%s' "$9" | cut -c25-32)
    for rec in "$a" "$b"; do
        case "$rec" in 0?0[0-7]0[01]0[01]) ;; *) return 1;; esac
    done
    case "$recovery" in a) keep=$a;; b) keep=$b;; esac
    case "$keep" in 0[1-9a-f]??01??) ;; *) return 1;; esac
    trial=0f${attempts}0000
    saved=0e${keep#??}
    case "$recovery" in a) records=$saved$trial;; b) records=$trial$saved;; esac
    printf '%s %s %s %s %s %s\n' "$recovery" "$target" "$boot_part" "$root_part" "$boot_digest" "0041423000000000$records"
}
node(){ echo "/dev/mmcblk0p$1"; }
attr(){ cat "/sys/class/block/mmcblk0p$1/$2"; }
# Stock BusyBox has ls but may omit stat. Use numeric owner and group
# so the device columns remain unambiguous. Reject any unknown layout.
device_matches(){
 [ -b "$1" ] || return 1
 listing=$(LC_ALL=C ls -lnL "$1") || return 1
 printf '%s\n' "$listing" | awk -v want="$2" '
 NR==1 && $1 ~ /^b/ && $2 ~ /^[0-9]+$/ && $3 ~ /^[0-9]+$/ && $4 ~ /^[0-9]+$/ &&
 $5 ~ /^[0-9]+,$/ && $6 ~ /^[0-9]+$/ && want ~ /^[0-9]+:[0-9]+$/ {
   sub(/,$/,"",$5)
   ok=($5 ":" $6 == want)
 }
 END { exit !(NR==1 && ok) }'
}
part(){
 case "$1:$(attr "$1" start)" in 1:64|26:552000|27:617536|28:618560|39:1345600|40:1411136|41:1412160) ;; *) die "partition offset $1";; esac
 mm=$(attr "$1" dev) || die "sysfs device $1"
 device_matches "$(node "$1")" "$mm" || die "device $1"
 attr "$1" uevent | grep -qx "PARTNAME=$2" || die "partition $1"
 [ "$(attr "$1" size)" = "$3" ] || die "size $1"
}
idle(){
 awk -v dev="$(attr "$1" dev)" '$3==dev {busy=1} END{exit busy || NR==0}' /proc/self/mountinfo || die "mounted $1"
 for f in /sys/class/block/mmcblk0p"$1"/holders/*; do [ ! -e "$f" ] || die holder; done
 for f in /sys/block/loop*/loop/backing_file; do
  [ -f "$f" ] || continue
  backing=$(cat "$f") || die loop
  case "$backing" in *mmcblk0p"$1"*) die loop;; esac
 done
}
record(){ dd if=/dev/mmcblk0p1 bs=1 skip=2048 count=16 2>/dev/null | hexdump -v -e '1/1 "%02x"'; }
identity(){
 tr '\000' '\n' </proc/device-tree/compatible | grep -qx telstra,meteor2 || die model
 [ "$(uname -m)" = aarch64 ] || die arch
 s=$(tr ' ' '\n' </proc/cmdline | sed -n 's/^bootslot=//p')
 r=$(tr ' ' '\n' </proc/cmdline | sed -n 's/^root=//p')
 case "$s:$r" in
 a:/dev/mmcblk0p28) t=b; activeboot=26;;
 b:/dev/mmcblk0p41) t=a; activeboot=39;;
 *) die "slot/root mismatch";; esac
 part 1 misc 1024
 part 26 boot_a 65536
 part 27 rootfs_sig_a 1024
 part 28 rootfs_a 524288
 part 39 boot_b 65536
 part 40 rootfs_sig_b 1024
 part 41 rootfs_b 524288
 attr 50 uevent | grep -qx PARTNAME=user_data || die userdata
 dmesg >"$L/log" || die dmesg
 [ -s "$L/log" ] || die empty-dmesg
 grep -Eiq 'Kernel panic|Fatal exception|Internal error:|(^|[^[:alnum:]_])Oops:|(^|[[:space:]])BUG:|watchdog:.*hard LOCKUP' "$L/log" && die crash || [ "$?" = 1 ] || die grep
}
guard(){
 identity
 [ "$(uname -r)" = 4.19.190 ] && [ ! -e /etc/telstra-image ] && [ ! -e /etc/junwrt-build ] && [ ! -e /usr/bin/junwrt-license ] || die "start from confirmed stock only"
 grep -qx "DISTRIB_RELEASE='19.07.7'" /etc/openwrt_release || die stock
 [ "$(tr -d '\000' </dev/block/proinfo | wc -c)" -gt 0 ] || die "empty proinfo"
 current=$(record)
 plan=$(slot_plan "$s" "$r" "rootfs_$s" "boot_$t" "rootfs_$t" approved-stock 4.19.190 stock "$current") || die "unconfirmed recovery or invalid record"
 set -- $plan
 for n in 1 "$3" "$4"; do
  idle "$n"
  start=$(attr "$n" start)
  size=$(attr "$n" size)
  [ "$start" -gt 0 ] && [ $((start+size)) -le "$(cat /sys/class/block/mmcblk0/size)" ] || die bounds
  for other in /sys/class/block/mmcblk0p*; do
   [ "$other" != "/sys/class/block/mmcblk0p$n" ] || continue
   offset=$(cat "$other/start")
   count=$(cat "$other/size")
   [ "$offset" -ge $((start+size)) ] || [ $((offset+count)) -le "$start" ] || die overlap
  done
 done
 [ "$current:$plan" = "$baseline" ] || die "slot state changed"
}
hash(){ sha256sum "$1" | cut -d' ' -f1; }
identity
say "[PASS] Device and partitions" "[LULUS] Modem dan susun atur storan"
say "ACTIVE_SLOT=$s" "Slot aktif = $s"
say "TARGET_SLOT=$t" "Slot sasaran = $t"
if [ "$mode" = switch ] && [ "$(uname -r)" = 6.12.118 ]; then
 helper=/usr/sbin/junwrt-slot
 [ -x "$helper" ] && [ "$("$helper" status)" = "$s $t" ] || die retries
 say "Switch to stock $t and restart. Only continue with working stock, backups and stable power." "Tukar ke sistem asal $t dan mula semula. Pastikan sistem asal berfungsi, ada sandaran dan bekalan kuasa stabil."
 say "Save this command to return. Type stock-$t to confirm or Enter to cancel." "Simpan arahan ini untuk kembali. Taip stock-$t untuk teruskan atau tekan Enter untuk batal."
 read -r answer </dev/tty
 [ "$answer" = "stock-$t" ] || exit 0
 "$helper" "stock-$t" || die retries
 say "Restarting to stock." "Memulakan semula sistem asal."
 exit 0
fi
base=https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main
attempts=05
# A parked build 46 retains its original trial count and signed image pair.
if [ "$mode" = switch ]; then
 case "$s:$(record)" in
  a:00414230000000000e0[0-7]010[01]0d030000|b:00414230000000000d0300000e0[0-7]010[01])
   attempts=03
   base=${base%/*}/31bb3429cd8c97e1b7b50e04ad305207bcc56e2a;;
 esac
fi
download(){
 curl --proto '=https' --proto-redir '=https' -fsL --retry 3 --connect-timeout 20 --max-time 600 "$1" -o "$2" || die download
}
if [ "$mode" = resume ]; then
say "Checking internet connectivity for up to 60 seconds..." "Menyemak sambungan Internet sehingga 60 saat..."
 online=0
 for i in 1 2 3 4 5 6 7 8 9 10; do
  if curl -fsS --max-time 5 "$base/${prefix}manifest.json" -o "$L/manifest.json"; then online=1; break; fi
  sleep 1
 done
 if [ "$online" = 1 ]; then say "Internet check passed" "Semakan Internet berjaya"
 else
  say "Internet check failed. Check SIM, APN and DNS." "Semakan Internet gagal. Semak SIM, APN dan DNS."
  ip route show default | awk '{for(i=1;i<NF;i++) if($i=="dev")print "WAN=" $(i+1)}'
  die download
 fi
fi
load_release(){
# Only the public key fingerprint is pinned here.
for f in ota-public.pem manifest.json manifest.sig; do
 case "$f" in ota-public.pem) remote=$f;; *) remote=$prefix$f;; esac
 download "$base/$remote" "$L/$f"
done
[ "$(hash "$L/ota-public.pem")" = "3012acfd52dbc71fd5daae3cb0a3b521366156269953dc3b3e8e80ff23b34cfe" ] || die "untrusted key"
openssl dgst -sha256 -verify "$L/ota-public.pem" -signature "$L/manifest.sig" "$L/manifest.json" >/dev/null 2>&1 || die signature
field(){ jsonfilter -i "$L/manifest.json" -e "@.$1"; }
digest(){
 value=$(field "$1") || die "$1"
 [ "${#value}" = 64 ] || die "$1"
 case "$value" in *[!0-9a-f]*) die "$1";; esac
 echo "$value"
}
[ "$(field board)" = telstra,meteor2 ] || die manifest-board
build=$(field build)
if [ "$1" = parked57 ]; then
 [ "$mode" = switch ] && [ "$attempts" = 05 ] && [ "$build" = 57 ] || die version
elif [ "$1" = parked56 ]; then
 [ "$mode" = switch ] && [ "$attempts" = 05 ] && [ "$build" = 56 ] || die version
elif [ "$1" = parked55 ]; then
 [ "$mode" = switch ] && [ "$attempts" = 05 ] && [ "$build" = 55 ] || die version
elif [ "$1" = parked54 ]; then
 [ "$mode" = switch ] && [ "$attempts" = 05 ] && [ "$build" = 54 ] || die version
elif [ "$1" = parked53 ]; then
 [ "$mode" = switch ] && [ "$prefix" = "kseller-" ] && [ "$attempts" = 05 ] && [ "$build" = 53 ] || die version
elif [ "$1" = parked52 ]; then
 [ "$mode" = switch ] && [ "$prefix" = "" ] && [ "$attempts" = 05 ] && [ "$build" = 52 ] || die version
elif [ "$1" = parked51 ]; then
 [ "$mode" = switch ] && [ "$prefix" = "kseller-" ] && [ "$attempts" = 05 ] && [ "$build" = 51 ] || die version
elif [ "$1" = parked49 ]; then
 [ "$mode" = switch ] && [ "$prefix" = "" ] && [ "$attempts" = 05 ] && [ "$build" = 49 ] || die version
elif [ "$1" = parked50 ]; then
 [ "$mode" = switch ] && [ "$prefix" = kseller- ] && [ "$attempts" = 05 ] && [ "$build" = 50 ] || die version
elif [ "$1" = parked48 ]; then
 [ "$mode" = switch ] && [ "$attempts" = 05 ] && [ "$build" = 48 ] || die version
elif [ "$1" = parked47 ]; then
 [ "$mode" = switch ] && [ "$attempts" = 05 ] && [ "$build" = 47 ] || die version
elif [ "$attempts" = 03 ]; then
 [ "$build" = 46 ] || die version
elif [ "$prefix" = kseller- ]; then
 [ "$build" -ge 58 ] || die version
else
 [ "$build" -ge 58 ] || die version
fi
tag=$(field tag)
case "$tag" in ''|*[!A-Za-z0-9_-]*) die tag;; esac
# The signed tag binds each manifest to exactly one edition.
[ "$tag" = "r35-${prefix}b$build" ] || die tag
bytes=$(field system_bytes)
[ "$bytes" -gt 0 ] && [ "$bytes" -lt 268435456 ] || die size
system=$(digest system)
rootsha=$(digest root)
boot_a=$(digest boot_a)
boot_b=$(digest boot_b)
rootgz=$(digest root_gz)
gz=$(digest "boot_${t}_gz")
helper=$(digest blockdev)
}
load_release current
# Older parked images can share the same five-attempt record. Select the
# signed manifest only for stock return. The full pair is rechecked below.
if [ "$mode" = switch ] && [ "$attempts" = 05 ] && [ "$prefix" = kseller- ]; then
 case "$t" in a) parked=$(node 28);; b) parked=$(node 41);; *) die target;; esac
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/d1cedd573c57d51c59cf344ed95388b8dc6d2e21
  load_release parked57
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/10ba3a725751c76c4e3da7cb335e6ab874c03f35
  load_release parked56
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/e6db400d0d3819ac0a735be3b6f97d88c65406eb
  load_release parked55
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/f8a28114b761b99d96239633680f77ca1dc72c3d
  load_release parked54
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/cb3f1ea5b89119effe69c8012a5ca89150714b34
  load_release parked53
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/e18c1adc7b9c59ea2ba05a93ef83bf82d6bbd584
  load_release parked51
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/69ab32cb929ef38c39b8f9d35a01b348335a1bee
  load_release parked50
 fi
elif [ "$mode" = switch ] && [ "$attempts" = 05 ] && [ -z "$prefix" ]; then
 case "$t" in a) parked=$(node 28);; b) parked=$(node 41);; *) die target;; esac
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/d1cedd573c57d51c59cf344ed95388b8dc6d2e21
  load_release parked57
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/10ba3a725751c76c4e3da7cb335e6ab874c03f35
  load_release parked56
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/e6db400d0d3819ac0a735be3b6f97d88c65406eb
  load_release parked55
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/f8a28114b761b99d96239633680f77ca1dc72c3d
  load_release parked54
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/cb3f1ea5b89119effe69c8012a5ca89150714b34
  load_release parked52
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/e18c1adc7b9c59ea2ba05a93ef83bf82d6bbd584
  load_release parked49
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/6ab54e9b0d087b29a83a432c9a3ae2eda72a3986
  load_release parked48
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  base=${base%/*}/e88ac4ae3fb6c6f076a766b444aa15fccb7a6bf4
  load_release parked47
 fi
fi
say "[PASS] Signed release" "[LULUS] Tandatangan sah"
say "MANIFEST=PASS BUILD=$build ($edition)" "Versi binaan = $build ($edition)"
if [ "$mode" = resume ]; then
 [ "$(uname -r)" = 6.12.118 ] && [ "$(cat /etc/telstra-image)" = 612-39 ] || die "Carbon not running, no changes"
 [ -f /tmp/bootguard.ok ] || die "wait for bootguard"
 case "$s" in a) want="$boot_a";; b) want="$boot_b";; esac
 [ "$(hash "$(node "$activeboot")")" = "$want" ] || die boot
 [ "$(head -c "$bytes" "$r" | sha256sum | cut -d' ' -f1)" = "$system" ] || die rootfs
 [ -f /tmp/junwrt-tries.ok ] || die retries
 verified=$(record)
 case "$s:$verified" in
  a:00414230000000000f0500000e0[0-7]010[01]|b:00414230000000000e0[0-7]010[01]0f050000) ;;
  *) die retries;;
 esac
say "FIRMWARE_SHA256=PASS FLASH=NO REBOOT=NO" "SHA256 sah. Tiada perubahan atau mula semula."
say "[PASS] Boot verified" "[LULUS] But disahkan"
say "Verified Carbon build $build on $s. Five attempts restored. Stock fallback retained." "Carbon binaan $build disahkan pada slot $s. Lima percubaan but dipulihkan. Slot asal dikekalkan."
 exit 0
fi
initial=$(record)
if [ "$mode" = switch ]; then
 case "$s:$initial" in
  a:00414230000000000e0[0-7]010[01]0d${attempts}0000) switch_byte=2060;;
  b:00414230000000000d${attempts}00000e0[0-7]010[01]) switch_byte=2056;;
  *) die retries;;
 esac
 say "Return to JunWRT $t. No image will be overwritten." "Kembali ke JunWRT $t. Imej tidak akan ditulis semula."
fi
baseline="$initial:$(slot_plan "$s" "$r" "rootfs_$s" "boot_$t" "rootfs_$t" approved-stock 4.19.190 stock "$initial")"
guard
set -- $plan
boot=$(node "$3"); root=$(node "$4"); bootsha=$5; next=$6
say "Check stock health and licence independently." "Pastikan sistem asal stabil dan lesen sah."
say "PREFLIGHT=PASS" "Semakan awal berjaya."
say "[PASS] CHECK PASSED" "[LULUS] SEMAKAN LULUS"
say "Keep slot $s | Target slot $t" "Slot $s dikekalkan | Slot sasaran $t"
if [ "$mode" = check ]; then
say "FLASH=NO REBOOT=NO" "Tiada perubahan. Modem tidak dimulakan semula."
 exit 0
fi
if [ "$mode" = guide ]; then
say 'No changes yet.' 'Belum ada perubahan.'
say '1  Install JunWRT' '1  Pasang JunWRT'
say '0  Exit safely' '0  Keluar dengan selamat'
 printf '%s' "$(say 'Choose [0]: ' 'Pilih [0]: ')"
 read -r choice </dev/tty || choice=0
 if [ "$choice" != 1 ]; then
say "Cancelled. FLASH=NO REBOOT=NO" "Dibatalkan. Tiada perubahan."
  exit 0
 fi
 mode=install
fi
if [ "$mode" = install ]; then
say "WARNING: Slot $t will be erased. The modem will restart." "AMARAN: Slot $t akan dipadam. Modem akan dimulakan semula."

else
say 'Trial boot and restart' 'But percubaan dan mula semula'
fi
say "Continue only with healthy stock, verified licence and backups." "Teruskan hanya jika sistem asal stabil, lesen sah dan sandaran tersedia."

say 'On a fresh install the red 2.5G port joins LAN. Disconnect any upstream cable from it before continuing.' 'Selepas pemasangan baharu, port merah 2.5G menjadi LAN. Cabut kabel dari modem atau penghala huluan sebelum meneruskan.'
say 'Press Enter to cancel.' 'Tekan Enter untuk batal.'
printf '%s %s-%s : ' "$(say Type Taip)" "$mode" "$t"
read -r answer </dev/tty
[ "$answer" = "$mode-$t" ] || { say 'Cancelled. No changes.' 'Dibatalkan. Tiada perubahan.'; exit 1; }
install_confirmed(){
say 'DO NOT TURN OFF THE MODEM' 'JANGAN MATIKAN MODEM'
step 1 'Preparing installer' 'Menyediakan pemasang'
# BusyBox awk %c drops NUL bytes. Only octal text enters shell variables.
encode_record(){
 hexbytes=${next#????????????????}
 [ "${#hexbytes}" = 16 ] || die encoding
 case "$hexbytes" in *[!0-9a-f]*) die encoding;; esac
 while [ -n "$hexbytes" ]; do
  rest=${hexbytes#??}
  octet=${hexbytes%"$rest"}
  printf '%b' "$(printf '\\0%03o' "$((0x$octet))")" || return 1
  hexbytes=$rest
 done
}
verify_record(){
 [ "$(wc -c <"$L/record")" -eq 8 ] || die encoding
 [ "$(hexdump -v -e '1/1 "%02x"' "$L/record")" = "${next#????????????????}" ] || die encoding
}
encode_record >"$L/record" || die encoding
verify_record
fetch(){
 download "$1" "$L/download"
 [ "$(hash "$L/download")" = "$2" ] || die download
}
bd=$(command -v blockdev || true)
if [ -z "$bd" ]; then
 fetch "$base/bin/blockdev-arm64" "$helper"
 bd=$L/blockdev; mv "$L/download" "$bd"; chmod 700 "$bd"
fi
unlock(){
 case "$("$bd" --getro "$1")" in
  0) ;; 1) opened=$1; "$bd" --setrw "$1";; *) die protection;; esac
 [ "$("$bd" --getro "$1")" = 0 ] || die readonly
}
pair(){
 if [ "$mode" = switch ]; then
  [ "$(hash "$boot")" = "$bootsha" ] && [ "$(head -c "$bytes" "$root" | sha256sum | cut -d' ' -f1)" = "$system" ]
  return
 fi
 [ "$(hash "$boot")" = "$bootsha" ] && [ "$(hash "$root")" = "$rootsha" ]
}
if [ "$mode" = install ] && ! pair; then
 [ "$(df -k /tmp | awk 'NR==2{print $4}')" -ge 524288 ] || die space
 [ "$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)" -ge 524288 ] || die memory
 url=https://github.com/jzkanq/JunWRT-Kernel6/releases/download/$tag
step 2 'Downloading system' 'Memuat turun sistem'
 fetch "$url/root.gz" "$rootgz"
 gzip -dc "$L/download" >"$L/root"
step 3 'Downloading boot image' 'Memuat turun imej but'
 fetch "$url/boot-$t.gz" "$gz"
 gzip -dc "$L/download" >"$L/boot"
 [ "$(hash "$L/root")" = "$rootsha" ] && [ "$(hash "$L/boot")" = "$bootsha" ] || die payload
 write_image(){
  guard
  unlock "$1"
  cat "$2" >"$1"
  sync
  restore
  [ "$(hash "$1")" = "$3" ] || die readback
 }
step 4 'Firmware verified' 'Perisian tegar disahkan'
say "FIRMWARE_SHA256=PASS FLASH=YES" "SHA256 sah. Pemasangan bermula."
step 5 'Installing system' 'Memasang sistem'
 write_image "$root" "$L/root" "$rootsha"
step 6 'Installing boot image' 'Memasang imej but'
 write_image "$boot" "$L/boot" "$bootsha"
 guard
 pair || die verification
say "READBACK=PASS" "[LULUS] Data yang ditulis telah disahkan."
else
say "FLASH=NO" "Imej tidak ditulis semula."
fi
pair || die "exact staged images required"
step 7 'Images verified. Setting trial boot' 'Imej disahkan. Menetapkan but percubaan'
say "STAGED_SHA256=PASS" "[LULUS] Imej pada slot sasaran sah."
verify_record
guard
if [ "$mode" = switch ]; then
 backup=$(mktemp /root/junwrt-slot.XXXXXX)
 dd if=/dev/mmcblk0p1 of="$backup" bs=1 skip=2048 count=16 2>/dev/null
 [ "$(hexdump -v -e '1/1 "%02x"' "$backup")" = "$initial" ] || die backup
fi
if [ "$mode" = switch ]; then
 case "$s:$t:$switch_byte" in a:b:2060|b:a:2056) ;; *) die changed;; esac
fi
unlock /dev/mmcblk0p1
[ "$(record)" = "$initial" ] || die changed
if [ "$mode" = switch ]; then
 printf '\017' | dd of=/dev/mmcblk0p1 bs=1 seek="$switch_byte" count=1 conv=notrunc 2>/dev/null
else
 dd if="$L/record" of=/dev/mmcblk0p1 bs=1 seek=2056 count=8 conv=notrunc 2>/dev/null
fi
sync
restore
[ "$(record)" = "$next" ] || die trial
say "Trial $t armed. Wait for a healthy boot, then run --resume before restarting." "Slot $t sedia untuk percubaan. Sambung semula selepas modem hidup dan jalankan --resume."

say 'SSH will disconnect.' 'Sambungan SSH akan terputus.'
step 8 'Trial ready. Restarting now' 'Percubaan sedia. Memulakan semula modem'
say "BOOTCTRL=PASS REBOOT=YES" "[LULUS] Rekod but sah. Modem akan dimulakan semula."
reboot
}

# Advanced slot commands keep their original foreground behavior.
if [ "$mode" != install ]; then
 install_confirmed
 return
fi

# Keep a private log across SSH sessions, including a failed job's final message.
state=/tmp/junwrt-install
if ! mkdir "$state" 2>/dev/null; then
 [ -d "$state" ] && [ ! -L "$state" ] &&
 [ "$(ls -nd "$state" | awk '{print $1,$3}')" = 'drwx------ 0' ] || die permissions
fi
progress=$state/progress
[ ! -L "$progress" ] || die permissions
: >"$progress"
# Ignore hangup BEFORE forking. Only the worker owns cleanup from here on.
# Do not put the worker in a pipeline or a conditional (preserve set -e).
trap '' HUP INT
trap - EXIT
(
 trap cleanup EXIT
 trap '' HUP INT
 trap 'exit 1' TERM
 guard
 say 'BACKGROUND STARTED. You can close SSH. Keep power and modem internet on.' 'PEMASANGAN LATAR BERMULA. SSH boleh ditutup. Pastikan kuasa dan Internet modem kekal aktif.'
 say 'Check progress with cat /tmp/junwrt-install/progress' 'Semak kemajuan dengan cat /tmp/junwrt-install/progress'
 install_confirmed
) </dev/null >>"$progress" 2>&1 &
worker=$!
# This terminal only observes. Closing it must never release the worker's lock.
trap 'exit 0' HUP INT TERM
display(){
 while IFS= read -r line; do printf '%s\n' "$line"; done
}
{
 while kill -0 "$worker" 2>/dev/null; do
  display
  sleep 1
 done
 rc=0
 wait "$worker" || rc=$?
 display
} <"$progress"
exit "$rc"
}
junwrt_main "$@"
