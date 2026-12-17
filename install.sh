#!/bin/sh
# Parse the entire installer before running commands from a pipe.
junwrt_main() {
set -eu
umask 077
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
[ "$#" -le 1 ] || exit 2
case "${1:---guide}" in
 --guide) mode=guide;;
 --check) mode=check;;
 --install-first-time) mode=install;;
 --trial) mode=trial;;
 --resume) mode=resume;;
 *) echo "Usage: sh install.sh [--check|--install-first-time|--trial|--resume]" >&2; exit 2;;
esac
die(){ echo "[STOP / BERHENTI] $*" >&2; exit 1; }
step(){
 printf '\n[%-8s] %s/8  %s\n               %s\n' "$(echo '########' | cut -c1-"$1")" "$1" "$2" "$3"
}
echo '===================================================='
echo '  JunWRT Carbon  |  AW1000 Ultra  |  English / BM'
echo '===================================================='
echo 'Checking your modem... / Sedang menyemak modem...'
[ "$(id -u)" = 0 ] || die root
L=/tmp/junwrt-r34.lock
mkdir "$L" || die busy
restore(){
 if [ -n "$opened" ]; then
   "$bd" --setro "$opened" && [ "$("$bd" --getro "$opened")" = 1 ] || die "restore read-only failed $opened"
   opened=
 fi
}
opened=
cleanup(){
 if [ "$?" != 0 ]; then
  echo 'STOP / BERHENTI - Keep power on. Save the error and contact support.' >&2
  echo 'Jangan matikan modem. Simpan mesej ralat dan hubungi penjual.' >&2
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
    trial=0f030000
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
 grep -Ei 'Kernel panic|Fatal exception|Internal error:|Oops:|(^|[[:space:]])BUG:|watchdog:.*hard LOCKUP' "$L/log" && die crash || [ "$?" = 1 ] || die grep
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
echo '[PASS / LULUS] Device and partitions / Modem dan partition'
echo "ACTIVE_SLOT=$s"
echo "TARGET_SLOT=$t"
base=https://raw.githubusercontent.com/jzkanq/JunWRT-Kernel6/main
download(){
 curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 --connect-timeout 20 --max-time 600 "$1" -o "$2" || die download
}
# Only the public key fingerprint is pinned here.
for f in ota-public.pem manifest.json manifest.sig; do
 download "$base/$f" "$L/$f"
done
[ "$(hash "$L/ota-public.pem")" = "3012acfd52dbc71fd5daae3cb0a3b521366156269953dc3b3e8e80ff23b34cfe" ] || die "untrusted key"
openssl dgst -sha256 -verify "$L/ota-public.pem" -signature "$L/manifest.sig" "$L/manifest.json" || die signature
field(){ jsonfilter -i "$L/manifest.json" -e "@.$1"; }
digest(){
 value=$(field "$1") || die "$1"
 [ "${#value}" = 64 ] || die "$1"
 case "$value" in *[!0-9a-f]*) die "$1";; esac
 echo "$value"
}
[ "$(field board)" = telstra,meteor2 ] || die manifest-board
build=$(field build)
[ "$build" -ge 36 ] || die version
tag=$(field tag)
case "$tag" in ''|*[!A-Za-z0-9_-]*) die tag;; esac
bytes=$(field system_bytes)
[ "$bytes" -gt 0 ] && [ "$bytes" -lt 268435456 ] || die size
system=$(digest system)
rootsha=$(digest root)
boot_a=$(digest boot_a)
boot_b=$(digest boot_b)
rootgz=$(digest root_gz)
gz=$(digest "boot_${t}_gz")
helper=$(digest blockdev)
echo "[PASS / LULUS] Signed release / Tandatangan sah   BUILD=$build"
echo "MANIFEST=PASS BUILD=$build"
if [ "$mode" = resume ]; then
 [ "$(uname -r)" = 6.12.118 ] && [ "$(cat /etc/telstra-image)" = 612-39 ] || die "Carbon not running, no changes"
 [ -f /tmp/bootguard.ok ] || die "wait for bootguard"
 case "$s" in a) want="$boot_a";; b) want="$boot_b";; esac
 [ "$(hash "$(node "$activeboot")")" = "$want" ] || die boot
 [ "$(head -c "$bytes" "$r" | sha256sum | cut -d' ' -f1)" = "$system" ] || die rootfs
 echo "FIRMWARE_SHA256=PASS FLASH=NO REBOOT=NO"
 echo '[PASS / LULUS] Boot verified / But disahkan'
 echo "Verified Carbon build $build on $s. Record $(record). No commit."
 exit 0
fi
initial=$(record)
baseline="$initial:$(slot_plan "$s" "$r" "rootfs_$s" "boot_$t" "rootfs_$t" approved-stock 4.19.190 stock "$initial")"
guard
set -- $plan
boot=$(node "$3"); root=$(node "$4"); bootsha=$5; next=$6
echo "Running $s preserved. Target $t ($boot $root). Confirm stock and per-chip licence independently."
echo PREFLIGHT=PASS
echo '[PASS] CHECK PASSED / SEMAKAN LULUS'
echo "Keep slot $s | Target slot $t / Kekalkan slot $s | Sasaran slot $t"
if [ "$mode" = check ]; then
 echo "FLASH=NO REBOOT=NO"
 exit 0
fi
if [ "$mode" = guide ]; then
 echo 'No changes yet. / Belum ada perubahan.'
 echo '1  Install JunWRT / Pasang JunWRT'
 echo '0  Exit safely / Keluar dengan selamat'
 printf 'Choose / Pilih [0]: '
 read -r choice </dev/tty || choice=0
 if [ "$choice" != 1 ]; then
  echo 'Cancelled / Dibatalkan   FLASH=NO REBOOT=NO'
  exit 0
 fi
 mode=install
fi
if [ "$mode" = install ]; then
 echo "WARNING: Slot $t will be erased. The modem will restart."
 echo "AMARAN: Slot $t akan dipadam. Modem akan dimulakan semula."
else
 echo 'Trial boot and restart / But percubaan dan mula semula'
fi
echo 'Continue only with healthy stock, verified licence and backups.'
echo 'Teruskan hanya jika sistem asal stabil, lesen sah dan sandaran tersedia.'
echo 'Press Enter to cancel. / Tekan Enter untuk batal.'
printf 'Type / Taip %s-%s : ' "$mode" "$t"
read -r answer </dev/tty
[ "$answer" = "$mode-$t" ] || { echo 'Cancelled / Dibatalkan   FLASH=NO REBOOT=NO'; exit 1; }
echo 'DO NOT TURN OFF THE MODEM / JANGAN MATIKAN MODEM'
step 1 'Preparing installer' 'Menyediakan pemasang'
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
 echo "FIRMWARE_SHA256=PASS FLASH=YES"
step 5 'Installing system' 'Memasang sistem'
 write_image "$root" "$L/root" "$rootsha"
step 6 'Installing boot image' 'Memasang imej but'
 write_image "$boot" "$L/boot" "$bootsha"
 guard
 pair || die verification
 echo READBACK=PASS
else
 echo FLASH=NO
fi
pair || die "exact staged images required"
step 7 'Images verified. Setting trial boot' 'Imej disahkan. Menetapkan but percubaan'
echo "STAGED_SHA256=PASS"
printf '%s' "${next#????????????????}" | awk 'BEGIN{h="0123456789abcdef"}{for(i=1;i<=16;i+=2)printf "%c",16*(index(h,substr($0,i,1))-1)+index(h,substr($0,i+1,1))-1}' >"$L/record"
[ "$(hexdump -v -e '1/1 "%02x"' "$L/record")" = "${next#????????????????}" ] || die encoding
guard
unlock /dev/mmcblk0p1
[ "$(record)" = "$initial" ] || die changed
dd if="$L/record" of=/dev/mmcblk0p1 bs=1 seek=2056 count=8 conv=notrunc
sync
restore
[ "$(record)" = "$next" ] || die trial
echo "Trial $t armed. Reconnect and run --resume after boot."
echo 'Sambung semula selepas modem hidup dan jalankan --resume.'
echo 'SSH will disconnect. / Sambungan SSH akan terputus.'
step 8 'Trial ready. Restarting now' 'Percubaan sedia. Memulakan semula modem'
echo "BOOTCTRL=PASS REBOOT=YES"
reboot
}
junwrt_main "$@"
