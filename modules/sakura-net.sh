#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════╗
# ║  sakura-net — the small root helper behind Network & Privacy     ║
# ║                                                                  ║
# ║  Runs as root (through pkexec, allowed for the wheel group by a  ║
# ║  polkit rule in sakura.nix), so it only does a short list of     ║
# ║  network jobs and checks every argument it gets.                 ║
# ║                                                                  ║
# ║    sakura-net vpn-up <profile> <killswitch on|off>               ║
# ║    sakura-net vpn-down                                           ║
# ║    sakura-net dns <auto|cloudflare|quad9|mullvad|adblock|nextdns>║
# ║    sakura-net svc <tor|tailscale> <on|off>                       ║
# ║    sakura-net nextdns-id <id>   save your NextDNS ID (secret)    ║
# ║    sakura-net charge-limit <50-100>   stop charging at N%        ║
# ║    sakura-net boot        apply what sakura.json says at startup ║
# ╚══════════════════════════════════════════════════════════════════╝

set -uo pipefail
export PATH="@PATH@"
umask 077

SECRETS=/etc/sakura/secrets
RUN=/run/sakura-net
IFACE=sakura-vpn                       # wg-quick names the link after the file
CONF="$RUN/$IFACE.conf"
DNS_DIR=/run/systemd/resolved.conf.d
DNS_FILE="$DNS_DIR/50-sakura.conf"

die() { echo "sakura-net: $*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || die "must run as root"
mkdir -p "$RUN"; chmod 700 "$RUN"

valid_profile() { [[ "$1" =~ ^[A-Za-z0-9_-]{1,24}$ ]] && [ -f "$SECRETS/vpn-$1.conf" ]; }

# ---- VPN ----------------------------------------------------------------------
vpn_down() {
    if ip link show "$IFACE" >/dev/null 2>&1; then
        if [ -f "$CONF" ]; then wg-quick down "$CONF" >/dev/null 2>&1 || ip link del "$IFACE" 2>/dev/null
        else ip link del "$IFACE" 2>/dev/null; fi
    fi
    rm -f "$CONF"
    return 0
}

vpn_up() {  # <profile> <on|off>
    local name="$1" ks="$2" src
    valid_profile "$name" || die "no VPN profile called '$name'"
    [[ "$ks" =~ ^(on|off)$ ]] || die "kill switch must be on or off"
    src="$SECRETS/vpn-$name.conf"
    vpn_down

    # Copy the profile, dropping any Pre/Post Up/Down commands it came with:
    # a downloaded file should never get to run its own commands as root.
    grep -viE '^[[:space:]]*(PreUp|PostUp|PreDown|PostDown|SaveConfig)[[:space:]]*=' "$src" > "$CONF"
    chmod 600 "$CONF"

    # Kill switch: while the tunnel is up, anything that tries to leave
    # outside it gets blocked (so a dropped tunnel can't leak your real IP).
    # Only possible for full tunnels (AllowedIPs 0.0.0.0/0), which use a fwmark.
    if [ "$ks" = on ] && grep -qE '^[[:space:]]*AllowedIPs[[:space:]]*=.*0\.0\.0\.0/0' "$CONF"; then
        local rule='OUTPUT ! -o %i -m mark ! --mark $(wg show %i fwmark) -m addrtype ! --dst-type LOCAL -j REJECT'
        awk -v up="PostUp = iptables -I $rule && ip6tables -I $rule" \
            -v down="PreDown = iptables -D $rule; ip6tables -D $rule; true" \
            '{ print } /^\[Interface\]/ && !done { print up; print down; done=1 }' "$CONF" > "$CONF.new" \
          && mv "$CONF.new" "$CONF" && chmod 600 "$CONF"
    fi

    if wg-quick up "$CONF"; then
        echo "connected ($name)"
    else
        ip link del "$IFACE" 2>/dev/null; rm -f "$CONF"
        die "couldn't bring the VPN up"
    fi
}

# ---- DNS ----------------------------------------------------------------------
# Encrypted DNS (DNS over TLS) through systemd-resolved. "~." makes these
# servers answer every lookup instead of whatever the Wi-Fi hands out.
dns_set() {
    local mode="$1" servers="" id
    case "$mode" in
        auto)       rm -f "$DNS_FILE"; systemctl try-restart systemd-resolved; echo "dns: automatic"; return 0 ;;
        cloudflare) servers="1.1.1.1#cloudflare-dns.com 1.0.0.1#cloudflare-dns.com 2606:4700:4700::1111#cloudflare-dns.com 2606:4700:4700::1001#cloudflare-dns.com" ;;
        quad9)      servers="9.9.9.9#dns.quad9.net 149.112.112.112#dns.quad9.net 2620:fe::fe#dns.quad9.net 2620:fe::9#dns.quad9.net" ;;
        mullvad)    servers="194.242.2.2#dns.mullvad.net 2a07:e340::2#dns.mullvad.net" ;;
        adblock)    servers="194.242.2.3#adblock.dns.mullvad.net 2a07:e340::3#adblock.dns.mullvad.net" ;;
        nextdns)
            id=$(tr -d '[:space:]' < "$SECRETS/nextdns-id" 2>/dev/null)
            [[ "$id" =~ ^[a-f0-9]{6}$ ]] || { dns_set auto >/dev/null; die "no NextDNS ID saved (using automatic DNS)"; }
            servers="45.90.28.0#$id.dns.nextdns.io 45.90.30.0#$id.dns.nextdns.io 2a07:a8c0::#$id.dns.nextdns.io 2a07:a8c1::#$id.dns.nextdns.io"
            ;;
        *) die "unknown DNS mode '$mode'" ;;
    esac
    mkdir -p "$DNS_DIR"
    umask 022
    printf '# Written by Sakura (Network & Privacy)\n# mode: %s\n[Resolve]\nDNS=%s\nDNSOverTLS=yes\nDomains=~.\n' \
        "$mode" "$servers" > "$DNS_FILE"
    chmod 644 "$DNS_FILE"
    umask 077
    systemctl try-restart systemd-resolved
    resolvectl flush-caches 2>/dev/null
    echo "dns: $mode"
}

# ---- services -----------------------------------------------------------------
svc_set() {  # <tor|tailscale> <on|off>
    local unit
    case "$1" in tor) unit=tor.service ;; tailscale) unit=tailscaled.service ;; *) die "unknown service '$1'" ;; esac
    systemctl cat "$unit" >/dev/null 2>&1 || die "$1 isn't installed"
    case "$2" in
        on)  systemctl start "$unit" ;;
        off) systemctl stop "$unit" ;;
        *)   die "use on or off" ;;
    esac
}

# ---- battery ------------------------------------------------------------------
charge_limit() {
    [[ "$1" =~ ^[0-9]+$ ]] && [ "$1" -ge 50 ] && [ "$1" -le 100 ] || die "charge limit: 50-100"
    local f ok=false
    for f in /sys/class/power_supply/BAT*/charge_control_end_threshold; do
        [ -w "$f" ] || continue
        echo "$1" > "$f" && ok=true
    done
    $ok || die "this laptop doesn't support a charge limit"
    echo "charging stops at $1%"
}

# ---- startup ------------------------------------------------------------------
# What closing the lid does, right away. NixOS never reloads logind after a
# rebuild (it only read the setting at boot), so this writes a runtime
# drop-in and tells logind to re-read its config.
lid_set() {  # suspend|lock|ignore
    case "$1" in suspend|lock|ignore) ;; *) die "lid: suspend, lock or ignore" ;; esac
    mkdir -p /run/systemd/logind.conf.d
    printf '[Login]\nHandleLidSwitch=%s\nHandleLidSwitchExternalPower=%s\n' "$1" "$1" \
        > /run/systemd/logind.conf.d/50-sakura-lid.conf
    systemctl kill -s HUP systemd-logind.service || die "couldn't reload the lid setting"
    echo "lid: $1"
}

settings_file() {
    local f; f=$(readlink -f /etc/nixos/sakura.json 2>/dev/null)
    if [ -n "$f" ] && jq -e . "$f" >/dev/null 2>&1; then echo "$f"; else echo /etc/sakura/applied.json; fi
}

boot() {
    local f net mode prof ks
    f=$(settings_file)
    net=$(jq -c '.network // {}' "$f" 2>/dev/null || echo '{}')
    mode=$(jq -r '.dns // "auto"' <<<"$net")
    # each step in a subshell so one failure (die) doesn't skip the rest
    ( dns_set "$mode" ) || ( dns_set auto )

    [ "$(jq -r '.tor // true' <<<"$net")" = false ] && { ( svc_set tor off ) || true; }
    [ "$(jq -r '.tailscale // true' <<<"$net")" = false ] && { ( svc_set tailscale off ) || true; }

    local lid; lid=$(jq -r '.power.lid // "suspend"' "$f" 2>/dev/null)
    ( lid_set "${lid:-suspend}" ) || true

    local lim; lim=$(jq -r '.power.chargeLimit // empty' "$f" 2>/dev/null)
    [ -n "$lim" ] && { ( charge_limit "$lim" ) || true; }

    prof=$(jq -r '.vpn.profile // ""' <<<"$net")
    ks=$(jq -r 'if .vpn.killswitch == true then "on" else "off" end' <<<"$net")
    if [ "$(jq -r '.vpn.autoconnect // false' <<<"$net")" = true ] && valid_profile "$prof"; then
        ( vpn_up "$prof" "$ks" ) || true
    fi
    return 0
}

case "${1:-}" in
    vpn-up)   [ $# -eq 3 ] || die "usage: vpn-up <profile> <on|off>"; vpn_up "$2" "$3" ;;
    vpn-down) vpn_down; echo "disconnected" ;;
    dns)      [ $# -eq 2 ] || die "usage: dns <mode>"; dns_set "$2" ;;
    svc)      [ $# -eq 3 ] || die "usage: svc <tor|tailscale> <on|off>"; svc_set "$2" "$3" ;;
    nextdns-id)
        [ $# -eq 2 ] && [[ "$2" =~ ^[a-f0-9]{6}$ ]] || die "a NextDNS ID is 6 letters/numbers like e1b2c3"
        install -d -m 750 -o root -g wheel "$SECRETS"
        printf '%s\n' "$2" > "$SECRETS/nextdns-id"; chmod 600 "$SECRETS/nextdns-id"
        echo "saved NextDNS ID" ;;
    charge-limit) [ $# -eq 2 ] || die "usage: charge-limit <50-100>"; charge_limit "$2" ;;
    lid)      [ $# -eq 2 ] || die "usage: lid <suspend|lock|ignore>"; lid_set "$2" ;;
    boot)     boot ;;
    *)        die "usage: vpn-up <profile> <on|off> | vpn-down | dns <mode> | svc <name> <on|off> | lid <action> | boot" ;;
esac
