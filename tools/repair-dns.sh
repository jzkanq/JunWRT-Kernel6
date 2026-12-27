#!/bin/sh
# JunWRT Carbon only. Run locally with sh, including when GitHub DNS fails.
(
set -e
grep -q 'Carbon r3' /etc/telstra-build || { echo 'Stop: expected JunWRT Carbon r3.'; exit 1; }
pending=$(uci changes dhcp)
[ -z "$pending" ] || { echo 'Apply or revert pending DHCP changes first.'; exit 1; }
repair_junwrt_dns() {
    local i d key ip values
    i=0
    while uci -q get "dhcp.@dnsmasq[$i]" >/dev/null; do
        key="dhcp.@dnsmasq[$i].address"
        for ip in 1.1.1.1 1.0.0.1; do
            values=$(uci -q get "$key") || continue
            case " $values " in
                " $ip ") uci -q delete "$key" || return 1 ;;
                *" $ip "*) uci -q del_list "$key=$ip" || return 1 ;;
                *) continue ;;
            esac
            values=$(uci -q get "$key" || :)
            case " $values " in *" $ip "*) return 1;; esac
        done
        i=$((i+1))
    done
    [ "$i" -gt 0 ] || return 1
    uci commit dhcp
}
repair_junwrt_dns
 /etc/init.d/dnsmasq restart
sleep 3
nslookup github.com 127.0.0.1
)
