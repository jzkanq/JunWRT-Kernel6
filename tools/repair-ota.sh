#!/bin/sh
(
set -eu
umask 077
grep -q 'Carbon r3.5 build 3[678] ' /etc/telstra-build || exit 1
[ ! -e /tmp/junwrt-update/busy ] || { echo 'Updater busy'; exit 1; }
b=$(mktemp -d /root/ota-backup.XXXXXX)
echo "Backup $b"
cat > "$b/guard" <<'GUARD'
private_dir(){
 [ -d "$d" ] && [ ! -L "$d" ] || return 1
 info=$(LC_ALL=C /bin/ls -nd "$d") || return 1
 set -- $info
 [ "$1" = drwx------ ] && [ "$3" = 0 ]
}
GUARD
for a in stage apply; do
 f=/usr/sbin/junwrt-ota-$a
 [ -f "$f" ] && [ ! -L "$f" ] || exit 1
 case "$a:$(sha256sum "$f" | cut -d' ' -f1)" in
  stage:8d13156f6e5a14125fa782c6e8705ba050e9a9fe221e5b677b37c0ac911dd624) want=1ab9dee3a5a43333e52c16e157cd0090b73953fc04b730ef50018aec203be975;;
  stage:1ab9dee3a5a43333e52c16e157cd0090b73953fc04b730ef50018aec203be975) continue;;
  apply:18ac64d35e8a7182cd70a746000e316d863a8bc05f964916b15839110a35ce71) want=3cb029ddc8ce4cf65b35c29853ddbce9c3314c65e231820a5849279153cbff8c;;
  apply:3cb029ddc8ce4cf65b35c29853ddbce9c3314c65e231820a5849279153cbff8c) continue;;
  stage:beb4077e6107492a6e8107c0566ac44de96764bb8eb87a0d5168498f9f894bed) want=d7998bddb5e71be379875f7f7f7945b4c95e8995af781acbf2ab3550fd3d22fd;;
  stage:d7998bddb5e71be379875f7f7f7945b4c95e8995af781acbf2ab3550fd3d22fd) continue;;
  apply:19b96a914eaef3a19014c970121e82b9ef206c2503d6856dcc1acc3cfd3ffa11) want=fc6677441985ee07e803c8e726c771ed30adb6e54817e75233604984888c6379;;
  apply:fc6677441985ee07e803c8e726c771ed30adb6e54817e75233604984888c6379) continue;;
  stage:14fa10c1cd30d5588359fc2bc68508414fe86c157e3b8c714bdc72f80407463d) want=4a950a3fb8a5f3067fcbd62ffec746996c9f386337b4fd416a560c574359180c;;
  stage:4a950a3fb8a5f3067fcbd62ffec746996c9f386337b4fd416a560c574359180c) continue;;
  apply:14060203b27137d30df08206f06a302ba1f627632b26cd92b43175074fd86199) want=26835e9133819ee8dcad9c1cb194494c7fa1da8a5d06abb725862d7d13138d25;;
  apply:26835e9133819ee8dcad9c1cb194494c7fa1da8a5d06abb725862d7d13138d25) continue;;
  *) echo "Unexpected $a helper"; exit 1;;
 esac
 cp -p "$f" "$b/$a"
 sed '/^fail(){/r '"$b"'/guard
 /mkdir .*stat -c/c\  mkdir -m700 "$d" 2>/dev/null || :\
  private_dir || fail "Unsafe update directory"
 /stat -c/c\  private_dir || fail "Unsafe update directory"
 ' "$f" > "$b/$a.new"
 sh -n "$b/$a.new"
 [ "$(sha256sum "$b/$a.new" | cut -d' ' -f1)" = "$want" ] || exit 1
done
for a in stage apply; do
 [ -f "$b/$a.new" ] || continue
 f=/usr/sbin/junwrt-ota-$a
 tmp=$(mktemp "$f.XXXXXX")
 cat "$b/$a.new" > "$tmp"
 chmod 755 "$tmp"
 mv -f "$tmp" "$f"
done
echo 'OTA repair complete'
)
