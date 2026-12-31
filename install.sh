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
 rm -f "$L"/slot-checks "$L"/id.pem "$L"/id-sigs "$L"/boot "$L"/root "$L"/download "$L"/blockdev "$L"/record "$L"/log "$L"/manifest.json "$L"/manifest.sig "$L"/ota-public.pem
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
   [ -z "$prefix" ] || die version;;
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
# Only stock return uses the archived verification records. These contain
# signed hashes, never executable scripts, keys for decryption or images.
case "$1" in
 current) prior=; [ "$attempts" != 03 ] || prior=46;;
 parked*) prior=${1#parked};;
 *) die version;;
esac
download "$base/ota-public.pem" "$L/ota-public.pem"
if [ -z "$prior" ]; then
 for f in manifest.json manifest.sig; do
  download "$base/$prefix$f" "$L/$f"
 done
else
 [ "$mode" = switch ] || die version
 if [ ! -f "$L/slot-checks" ]; then
  download "$base/bin/slot-checks-v2" "$L/slot-checks"
 fi
 [ "$(hash "$L/slot-checks")" = "7056dba76213b14bfd3195f0e3f921730b837b806daccd8e5d1843f01cb60eed" ] || die signature
 for f in manifest.json manifest.sig; do
  case "$f" in manifest.json) col=2;; manifest.sig) col=3;; esac
  awk -v id="${prefix}b$prior" -v col="$col" '$1==id {printf "%s",$col}' "$L/slot-checks" |
   openssl base64 -d -A >"$L/$f" || die signature
  [ -s "$L/$f" ] || die signature
 done
fi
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
if [ "$1" = parked66 ]; then
 [ "$mode" = switch ] && [ "$attempts" = 05 ] && [ "$build" = 66 ] || die version
elif [ "$1" = parked60 ]; then
 [ "$mode" = switch ] && [ "$attempts" = 05 ] && [ "$build" = 60 ] || die version
elif [ "$1" = parked58 ]; then
 [ "$mode" = switch ] && [ "$attempts" = 05 ] && [ "$build" = 58 ] || die version
elif [ "$1" = parked57 ]; then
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
 [ "$build" -ge 70 ] || die version
else
 [ "$build" -ge 70 ] || die version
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
  load_release parked66
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked60
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked58
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked57
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked56
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked55
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked54
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked53
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked51
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked50
 fi
elif [ "$mode" = switch ] && [ "$attempts" = 05 ] && [ -z "$prefix" ]; then
 case "$t" in a) parked=$(node 28);; b) parked=$(node 41);; *) die target;; esac
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked66
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked60
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked58
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked57
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked56
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked55
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked54
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked52
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked49
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
  load_release parked48
 fi
 if [ "$(head -c "$bytes" "$parked" | sha256sum | cut -d' ' -f1)" != "$system" ]; then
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
[ "$mode" != guide ] || mode=install
if [ "$mode" = install ] || [ "$mode" = check ]; then
set +x
download_brand=junwrt
[ "$prefix" != kseller- ] || download_brand=kseller
PUB_KEY="$L/id.pem"
cat >"$PUB_KEY" <<'PUBLIC_KEY'
-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAxCbdxNv+qlLcyVGbki4c
OywEAX9lzPCpUJKksaWoU4ioaamz7Gv+FxfQBwt9SeXhrtND86+umbiwocygLqph
P/ISaiwk6QJTqvUT9uaHpmYAQsIzaMxF9oWO3EpnGBrnlkxLNKCARE14KoqBACJ4
Too1L791daeRAOO09OhRr/6boWd4l56cYJ+sTQx0v7FMOS4gJPnufcEwbXcXT1Zm
pS4MWSaJIAPjrG5bu/iiTv7Piowvu1G4Aj+OvjBhQagOa06SJ5RrkvZptX/ofl5p
QLqHK2djcJ8pkPyqYy2HmcLNGvjU1loaHqnYQPYlwyySeVDRXM+/TBZXzSXcHcv0
DwIDAQAB
-----END PUBLIC KEY-----
PUBLIC_KEY
factory_cid() {
	local f cid
	for f in /sys/block/mmcblk0/device/cid /sys/class/block/mmcblk0/device/cid /sys/block/mmcblk0boot0/device/cid; do
		[ -r "$f" ] || continue
		cid=$(tr -d ' \r\n' < "$f" | tr A-F a-f)
		case "$cid" in ''|*[!0-9a-f]*|00000000000000000000000000000000|ffffffffffffffffffffffffffffffff) continue;; esac
		[ "${#cid}" = 32 ] && { echo "$cid"; return 0; }
	done
	return 1
}

# Return 2 only for confirmed absence or a verified blank factory file.
factory_mac() {
	local f="/mnt/vendor/nvcfg/$1" mac expected actual
	expected=$(awk -v path="nvcfg/$1" '$2==path {print $1}' "$L/id-sigs") || return 1
	if [ -z "$expected" ]; then
		[ ! -e "$f" ] && [ ! -L "$f" ] && return 2
		return 1
	fi
	[ -f "$f" ] && [ ! -L "$f" ] || return 1
	actual=$(sha256sum "$f" 2>/dev/null) || return 1
	[ "${actual%% *}" = "$expected" ] || return 1
	mac=$(head -n 1 "$f" | tr -d ' :\r\n\t-' | tr a-f A-F)
	if [ -z "$mac" ]; then
		# A blank first line alone is insufficient. Reject hidden data and bad reads.
		local bytes
		bytes=$({ LC_ALL=C tr -d ' \t\r\n' < "$f" || echo error; } | wc -c) || return 1
		[ "$bytes" -eq 0 ] || return 1
	else
		case "$mac" in 000000000000|*[!0-9A-F]*|?[13579BDF]*) return 1;; esac
		[ "${#mac}" = 12 ] || return 1
	fi
	actual=$(sha256sum "$f" 2>/dev/null) || return 1
	[ "${actual%% *}" = "$expected" ] || return 1
	[ -n "$mac" ] || return 2
	echo "$mac"
}

derive_mid() {
	local h
	h=$(printf 'JunWRT-AW1000:%s:%s' "$1" "$2" | sha256sum | awk '{print toupper($1)}')
	[ "${#h}" = 64 ] || return 1
	echo "$h" | awk '{printf "AW1K-%s-%s-%s-%s\n",substr($1,1,4),substr($1,5,4),substr($1,9,4),substr($1,13,4)}'
}

get_machine_id() {
    local cid h
    cid=$(factory_cid) || return 2
    h=$(printf 'JunWRT:machine:v2:%s' "$cid" | sha256sum | awk '{print toupper($1)}')
    [ "${#h}" = 64 ] || return 2
    printf '%s\n' "$h" | awk '{printf "JUN6-%s-%s-%s-%s\n",substr($1,1,4),substr($1,5,4),substr($1,9,4),substr($1,13,4)}'
}
legacy_machine_id() {
	local cid mac f
	[ -d /mnt/vendor/nvcfg ] && [ -s "$L/id-sigs" ] || return 1
	cid=$(factory_cid) || return 2
	for f in wifi_24g_mac wan_mac lan_mac wifi_5g_mac; do
		if mac=$(factory_mac "$f"); then
			derive_mid "$cid" "$mac"
			return $?
		else
			[ "$?" = 2 ] || return 3
		fi
	done
	# Same CID-only derivation already accepted by matches_mid on previous builds.
	derive_mid "$cid" ""
}


matches_mid() {
	local cid f mac
	[ -n "$1" ] && [ -n "$2" ] || return 1
	[ "$1" = "$2" ] && return 0
	cid=$(factory_cid) || return 1
	for f in wifi_5g_mac wan_mac lan_mac; do
		mac=$(factory_mac "$f") || continue
		[ "$1" = "$(derive_mid "$cid" "$mac")" ] && return 0
	done
	[ "$1" = "$(derive_mid "$cid" "")" ]
}

# Only reached after verification of the original signature. A third field
# authorizes exactly this signed token on one verified canonical device ID.
verified_migration() {
    local original proof
    [ -n "$2" ] || return 1
    case "$1" in *.*.*) ;; *) return 1;; esac
    original=${1%.*}
    proof=${1##*.}
    case "$original" in *.*.*) return 1;; esac
    case "$proof" in ''|*[!A-Za-z0-9+/=]*) return 1;; esac
    printf '%s' "$proof" | openssl base64 -d -A > "$3/proof" || return 1
    printf 'JunWRT-AW1000-migration-v1\n%s\n%s\n' "$2" "$original" > "$3/binding" || return 1
    openssl dgst -sha256 -verify "$PUB_KEY" -signature "$3/proof" "$3/binding" >/dev/null 2>&1
}

verify_token_str() {
	local token="$1"
	local current_mid="$2"

	# Strip PEM headers if present
	token=$(echo "$token" | sed -e 's/-----BEGIN JUNWRT LICENSE-----//g' -e 's/-----END JUNWRT LICENSE-----//g' | tr -d ' \r\n\t')

	local p_b64=$(echo "$token" | cut -d'.' -f1)
	local s_b64=$(echo "$token" | cut -d'.' -f2)

	if [ -z "$p_b64" ] || [ -z "$s_b64" ]; then
		return 1
	fi

	if [ ! -f "$PUB_KEY" ]; then
		return 2
	fi

	local tmp_dir
	tmp_dir=$(mktemp -d /tmp/junwrt_lic.XXXXXX) || return 1

	# Decode payload and signature
	if command -v base64 >/dev/null 2>&1; then
		echo "$p_b64" | base64 -d > "$tmp_dir/payload.json" 2>/dev/null
		echo "$s_b64" | base64 -d > "$tmp_dir/sig.bin" 2>/dev/null
	fi
	if [ ! -s "$tmp_dir/payload.json" ]; then
		echo "$p_b64" | openssl base64 -d -A > "$tmp_dir/payload.json" 2>/dev/null
		echo "$s_b64" | openssl base64 -d -A > "$tmp_dir/sig.bin" 2>/dev/null
	fi

	# Verify cryptographic signature with OpenSSL
	openssl dgst -sha256 -verify "$PUB_KEY" -signature "$tmp_dir/sig.bin" "$tmp_dir/payload.json" >/dev/null 2>&1
	local res=$?

	if [ $res -ne 0 ]; then
		rm -rf "$tmp_dir"
		return 3
	fi

	# Check Machine ID match
	local lic_mid=$(sed -n 's/.*"machine_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$tmp_dir/payload.json" 2>/dev/null)
	if [ -z "$lic_mid" ]; then
		lic_mid=$(grep -o '"machine_id":"[^"]*"' "$tmp_dir/payload.json" 2>/dev/null | cut -d'"' -f4)
	fi
	case "$lic_mid" in
        AW1K-*) current_mid=$(legacy_machine_id) || { rm -rf "$tmp_dir"; return 4; };;
        JUN6-*) [ "$lic_mid" = "$current_mid" ] || { rm -rf "$tmp_dir"; return 4; };;
        *) rm -rf "$tmp_dir"; return 4;;
    esac
    if ! matches_mid "$lic_mid" "$current_mid"  &&
           ! verified_migration "$token" "$current_mid" "$tmp_dir"; then
		rm -rf "$tmp_dir"
		return 4
	fi

	# Check expiration if present
	local exp=$(sed -n 's/.*"expires_at"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p' "$tmp_dir/payload.json" 2>/dev/null)
	if [ -z "$exp" ]; then
		exp=$(grep -o '"expires_at":[0-9]*' "$tmp_dir/payload.json" 2>/dev/null | cut -d':' -f2)
	fi
	if [ -n "$exp" ] && [ "$exp" -gt 0 ]; then
		local now=$(date +%s)
		if [ "$now" -gt "$exp" ]; then
			rm -rf "$tmp_dir"
			return 5
		fi
	fi

	rm -rf "$tmp_dir"
	return 0
}

activation_url=https://junwrt-activation.jzkanqz.workers.dev/activation
device_secret(){
 local cid
 cid=$(factory_cid) || return 1
 printf 'JunWRT:activation:v1:%s:%s' "$download_brand" "$cid" | sha256sum | cut -d' ' -f1
}
activation_post(){
 curl -q --proto '=https' -fs --connect-timeout 10 --max-time 30 --max-filesize 8100 \
  --data-binary @- "$activation_url/$1/$download_brand" -H "$2"
}

legacy_snapshot(){
 local n f h mac
 [ -d /mnt/vendor/nvcfg ] || return 1
 awk '$2=="/mnt/vendor/nvcfg" && $3=="ext4" {ok=1} END {exit !ok}' /proc/mounts || return 1
 echo '# mounted factory partition' >"$L/id-sigs" || return 1
 for n in wifi_24g_mac wan_mac lan_mac wifi_5g_mac; do
  f=/mnt/vendor/nvcfg/$n
  [ ! -L "$f" ] || return 1
  [ -e "$f" ] || continue
  [ -f "$f" ] || return 1
  h=$(sha256sum "$f") || return 1
  printf '%s  nvcfg/%s\n' "${h%% *}" "$n" >>"$L/id-sigs" || return 1
 done
 legacy=$(legacy_machine_id) || return 1
 cid=$(factory_cid) || return 1
 candidates="$detected $legacy $(derive_mid "$cid" "")"
 for n in wifi_5g_mac wan_mac lan_mac; do
  if mac=$(factory_mac "$n"); then candidates="$candidates $(derive_mid "$cid" "$mac")"; fi
 done
}
stock_identity(){
 local candidates n
 detected=$(get_machine_id) || return 1
 legacy_snapshot || candidates=$detected
 ids=$(for n in $candidates; do printf %s "$n" | sha256sum | cut -d' ' -f1; done | awk '{printf "%s%s",NR==1?"":",",$1}')
}
resolve_key(){
 local code
 case "$download_token" in
  *.*) ;;
  *)
   code=$(printf %s "$download_token" | tr -d ' -' | tr a-z A-Z)
   case "$code" in JUN*) code=${code#JUN};; *) return 1;; esac
   [ "${#code}" = 16 ] || return 1
   download_token=$(printf %s "$code" | activation_post redeem "X-Device-IDs: $ids") || return 1;;
 esac
 case "$download_token" in ''|*[!A-Za-z0-9+/=.]*|*.*.*.*) return 1;; esac
 [ "${#download_token}" -le 8100 ] || return 1
 (set +e; verify_token_str "$download_token" "$detected") || return 1
 case "$download_token" in
  *.*.*) download_mid=$(legacy_machine_id) || return 1;;
  *) download_mid=$(printf %s "${download_token%%.*}" | openssl base64 -d -A |
     sed -n 's/.*"machine_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p');;
 esac
 case "$download_mid" in ''|*[!A-F0-9WKJUN-]*) return 1;; esac
}
stage_activation(){
 local secret answer
 [ "$(get_machine_id)" = "$detected" ] || return 1
 secret=$(device_secret) || return 1
 answer=$(printf 'header = "Authorization: Bearer %s"\nheader = "X-Machine-ID: %s"\ndata = "%s"\n' \
  "$download_token" "$download_mid" "$secret" |
  curl -q -K - --proto '=https' -fs --connect-timeout 10 --max-time 30 --max-filesize 32 "$activation_url/stage/$download_brand") || return 1
 [ "$answer" = OK ]
}

stock_identity || { say 'Cannot read the modem ID. No changes made.' 'ID modem tidak dapat dibaca. Tiada perubahan.'; die hardware-id; }
[ "$mode" != check ] || printf '%s
' "$detected"
if [ "$mode" = check ]; then
say "FLASH=NO REBOOT=NO" "Tiada perubahan. Modem tidak dimulakan semula."
 exit 0
fi

[ "$build" -ge 60 ] || { say 'This release does not include automatic activation.' 'Versi ini belum menyokong pengaktifan automatik.'; die activation-version; }
# The ID is public to the seller. Keep the credential hidden throughout.
# Ctrl+C in a terminal sends an interrupt. Ignore it only while waiting here.
trap '' INT
while :; do
 printf '\n'
 say "Modem ID for $edition" "ID modem untuk $edition"
 printf '\n%s\n\n' "$detected"
 say 'PuTTY: drag over the ID. No Ctrl+C. Termius: select ID > Copy.' 'PuTTY: seret pada ID tanpa Ctrl+C. Termius: pilih ID > Salin.'
 say 'Send the ID to your seller. You can leave this window open.' 'Hantar ID kepada penjual. Biarkan tetingkap ini terbuka sementara menunggu.'
 say '1 + Enter shows the ID again. Enter alone exits safely.' 'Tekan 1 dan Enter untuk paparkan ID semula. Tekan Enter sahaja untuk keluar.'
 say 'Paste your JUN code or full key here, then press Enter. Input is hidden.' 'Tampal kod JUN atau kunci penuh di sini dan tekan Enter. Input disembunyikan.'
# Probe silent read on synthetic input, never on the installer pipe.
if ! [ -t 0 ] </dev/tty; then
 die terminal
elif (printf '%s\n' ok | (IFS= read -rs probe && [ "$probe" = ok ])) 2>/dev/null; then
 IFS= read -rs download_token </dev/tty || download_token=
elif command -v stty >/dev/null 2>&1; then
 saved_tty=$(stty -g </dev/tty) || die terminal
 trap 'stty "$saved_tty" </dev/tty; exit 1' HUP TERM
 stty -echo </dev/tty || die terminal
 IFS= read -r download_token </dev/tty || download_token=
 stty "$saved_tty" </dev/tty || die terminal
 trap 'exit 1' HUP TERM
else
 say 'Cannot hide input. Close this session without entering a code.' 'Input tidak dapat disembunyikan. Tutup sesi ini tanpa memasukkan kod.'
 die terminal
fi
echo
 case "$download_token" in
  1|"$detected") continue;;
  '') say 'Cancelled. No changes.' 'Dibatalkan. Tiada perubahan.'; exit 0;;
  *) break;;
 esac
done
trap 'exit 1' INT HUP TERM
resolve_key || { say 'Check the code, edition and modem ID.' 'Semak kod, edisi dan ID modem.'; die activation; }
say "Key verified for $edition" "Kunci disahkan untuk $edition"
say "WARNING: Slot $t will be erased. The modem will restart." "AMARAN: Slot $t akan dipadam. Modem akan dimulakan semula."

else
say 'Trial boot and restart' 'But percubaan dan mula semula'
fi
say "Continue only with healthy stock, verified licence, backups and stable power." "Teruskan hanya jika sistem asal stabil, lesen sah, sandaran tersedia dan bekalan kuasa stabil."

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
 case "$1" in
  */root.gz|*/boot-a.gz|*/boot-b.gz)
   private_fetch "$download_brand/$build/${1##*/}" "$L/download" 268435456 "$2" || die download;;
  */bin/blockdev-arm64) download "$1" "$L/download";;
  *) die download;;
 esac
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
 stage_activation || die activation-stage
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
if [ "$mode" = install ]; then stage_activation || die activation-stage; fi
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

private_fetch() (
 set +x
 umask 077
 case "$download_token" in ''|*[!A-Za-z0-9+/=.]* ) exit 1;; esac
 case "$download_mid" in ''|*[!A-F0-9WKJUN-]*) exit 1;; esac
 [ "${#download_token}" -le 8100 ] || exit 1
 brand=${1%%/*}
 rest=${1#*/}
 version_id=${rest%%/*}
 asset=${rest#*/}
 case "$brand" in junwrt|kseller) ;; *) exit 1;; esac
 case "$version_id" in ''|*[!0-9]*) exit 1;; esac
 case "$asset" in boot-a.gz|boot-b.gz|root.gz|update.bin) ;; *) exit 1;; esac
 openssl enc -aes-256-ctr -pbkdf2 -iter 10000 -md sha256 -pass stdin >/dev/null 2>&1 <<EOF || exit 1
probe
EOF
 tmp=$(mktemp -d "$2.private.XXXXXX") || exit 1
 trap 'rm -f "$tmp/data" "$tmp/plain"; rmdir "$tmp"' EXIT
 url="https://github.com/jzkanq/JunWRT-Kernel6/releases/download/protected-$brand-$version_id/$asset.enc"
 curl -q --proto '=https' --proto-redir '=https' -fsSL --max-filesize "$(( $3 + 16 ))" --connect-timeout 20 --max-time 600 -o "$tmp/data" "$url" || exit 1
 sum=$(sha256sum "$tmp/data") || exit 1
 if [ "$asset" = update.bin ] && command -v phase >/dev/null 2>&1; then phase Authorizing || exit 1; fi
 reply=$(printf 'header = "Authorization: Bearer %s"\nheader = "X-Machine-ID: %s"\n' "$download_token" "$download_mid" |
 curl -q -K - --proto '=https' -fs --connect-timeout 15 --max-time 45 --max-filesize 256 -X POST \
 -H "X-Asset-SHA256: ${sum%% *}" -w ':%{http_code}' "https://junwrt-downloads.jzkanqz.workers.dev/v1/$1") || exit 1
 case "$reply" in *:200) pass=${reply%:200};; *) exit 1;; esac
 [ "${#pass}" = 64 ] || exit 1
 case "$pass" in *[!a-f0-9]*) exit 1;; esac
 if [ "$asset" = update.bin ] && command -v phase >/dev/null 2>&1; then phase Decrypting || exit 1; fi
 printf '%s\n' "$pass" | openssl enc -d -aes-256-ctr -pbkdf2 -iter 10000 -md sha256 -pass stdin -in "$tmp/data" -out "$tmp/plain" || exit 1
 plain_hash=$(sha256sum "$tmp/plain") || exit 1
 [ "${plain_hash%% *}" = "$4" ] || exit 1
 mv -f "$tmp/plain" "$2" || exit 1
)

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
