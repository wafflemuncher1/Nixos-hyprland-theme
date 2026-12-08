#!/usr/bin/env bash
# VPN backend for the Quickshell top bar + VPN popup
#
#   vpn.sh status       -> "on\n<iface>" or "off"     (bar pill polls this)
#   vpn.sh info         -> JSON with VPN + local network + DNS + services
#   vpn.sh public       -> JSON from ipinfo.io (cached 30s)
#   vpn.sh connect      -> the profile picked in Settings → Network & Privacy,
#                          otherwise protonvpn connect (then wg-quick-proton0)
#   vpn.sh disconnect   -> disconnects whichever one is up
#   vpn.sh toggle       -> connect if off, disconnect if on
#
# Everything runs in the background, no terminal window.

# ---- settings ---------------------------------------------------------------
METHOD="auto"               # auto = Proton CLI first, wg-quick fallback | cli | wgquick
WG_UNIT="wg-quick-proton0"  # from networking.wg-quick.interfaces.proton0
PING_HOST="1.1.1.1"
# -----------------------------------------------------------------------------

RUN_DIR="${XDG_RUNTIME_DIR:-/tmp}/qs_vpn"
mkdir -p "$RUN_DIR"
LOG="$RUN_DIR/vpn.log"
PUB_CACHE="$RUN_DIR/public.json"
BUSY_FILE="$RUN_DIR/busy"

notify() { command -v notify-send >/dev/null && notify-send -a "VPN" -i network-vpn "VPN" "$1"; }

vpn_iface() {
    local i
    # Proton (WireGuard) and wg-quick both create a wireguard-type link.
    # Tailscale is a tun device, so it's ignored.
    i=$(ip -o link show type wireguard 2>/dev/null | awk -F': ' '{print $2; exit}')
    [ -z "$i" ] && i=$(ip -o link show 2>/dev/null | awk -F': ' '$2 ~ /^(proton|pvpn)[0-9]/ {print $2; exit}')
    echo "${i%%@*}"
}

wait_for() {  # wait_for up|down
    for _ in $(seq 1 20); do
        if [ "$1" = up ]; then [ -n "$(vpn_iface)" ] && return 0
        else [ -z "$(vpn_iface)" ] && return 0; fi
        sleep 0.5
    done
    return 1
}

sakura_profile() { sakura net get 2>/dev/null | jq -r '.vpn.profile // "VPN"' 2>/dev/null || echo VPN; }

svc() { systemctl is-active --quiet "$1" 2>/dev/null && echo true || echo false; }

# ---- actions ----------------------------------------------------------------
do_status() {
    local i; i=$(vpn_iface)
    if [ -n "$i" ]; then printf 'on\n%s\n' "$i"; else echo off; fi
}

do_connect() {
    : > "$LOG"
    touch "$BUSY_FILE"; rm -f "$PUB_CACHE"
    trap 'rm -f "$BUSY_FILE"' RETURN
    # 1) a profile you imported and picked in Sakura settings
    if command -v sakura >/dev/null; then
        sakura net vpn connect >>"$LOG" 2>&1; local rc=$?
        if [ $rc -eq 0 ] && wait_for up; then notify "Connected ($(sakura_profile))"; return 0; fi
        # 3 = no profile picked, so fall through to the Proton app
        [ $rc -ne 3 ] && { notify "Couldn't connect. Log: $LOG"; return 1; }
    fi
    if [ "$METHOD" != wgquick ] && command -v protonvpn >/dev/null; then
        if timeout 45 protonvpn connect </dev/null >>"$LOG" 2>&1 && wait_for up; then
            notify "Connected ($(vpn_iface))"; return 0
        fi
    fi
    if [ "$METHOD" != cli ] && systemctl cat "$WG_UNIT" >/dev/null 2>&1; then
        if sudo -n systemctl start "$WG_UNIT" >>"$LOG" 2>&1 && wait_for up; then
            notify "Connected ($(vpn_iface))"; return 0
        fi
    fi
    notify "Couldn't connect. Log: $LOG"; return 1
}

do_disconnect() {
    touch "$BUSY_FILE"; rm -f "$PUB_CACHE"
    trap 'rm -f "$BUSY_FILE"' RETURN
    command -v sakura >/dev/null && sakura net vpn disconnect >>"$LOG" 2>&1
    command -v protonvpn >/dev/null && timeout 20 protonvpn disconnect </dev/null >>"$LOG" 2>&1
    systemctl is-active --quiet "$WG_UNIT" 2>/dev/null && sudo -n systemctl stop "$WG_UNIT" >>"$LOG" 2>&1
    if wait_for down; then notify "Disconnected"; else notify "Still connected. Log: $LOG"; return 1; fi
}

do_toggle() { if [ -n "$(vpn_iface)" ]; then do_disconnect; else do_connect; fi; }

# ---- data -------------------------------------------------------------------
do_public() {
    if [ -f "$PUB_CACHE" ] && [ $(( $(date +%s) - $(stat -c %Y "$PUB_CACHE") )) -lt 30 ]; then
        cat "$PUB_CACHE"; return
    fi
    local j
    j=$(curl -s --max-time 5 https://ipinfo.io/json)
    if jq -e '.ip' >/dev/null 2>&1 <<<"$j"; then
        jq -c '{ip, hostname, city, region, country, loc, org, postal, timezone}' <<<"$j" | tee "$PUB_CACHE"
    else
        echo '{"ip":""}'
    fi
}

do_info() {
    local iface vpn_active=false tun4="" tun6="" ep="" hs_ago="" vrx=0 vtx=0 vmtu="" via="none"
    iface=$(vpn_iface)
    if [ -n "$iface" ]; then
        vpn_active=true
        tun4=$(ip -4 -o addr show dev "$iface" 2>/dev/null | awk '{print $4; exit}')
        tun6=$(ip -6 -o addr show dev "$iface" scope global 2>/dev/null | awk '{print $4; exit}')
        vmtu=$(cat "/sys/class/net/$iface/mtu" 2>/dev/null)
        vrx=$(cat "/sys/class/net/$iface/statistics/rx_bytes" 2>/dev/null || echo 0)
        vtx=$(cat "/sys/class/net/$iface/statistics/tx_bytes" 2>/dev/null || echo 0)
        if command -v wg >/dev/null; then
            ep=$(sudo -n wg show "$iface" endpoints 2>/dev/null | awk '{print $2; exit}')
            local hs; hs=$(sudo -n wg show "$iface" latest-handshakes 2>/dev/null | awk '{print $2; exit}')
            [ -n "$hs" ] && [ "$hs" != 0 ] && hs_ago=$(( $(date +%s) - hs ))
        fi
        if [ "$iface" = sakura-vpn ]; then via="Sakura · $(sakura_profile)"
        elif systemctl is-active --quiet "$WG_UNIT" 2>/dev/null; then via="wg-quick"; else via="Proton CLI"; fi
    fi

    # default route (main table: shows the real uplink even with a full tunnel)
    local rif gw ctype conn lan4 lan6 mac subnet speed lrx ltx
    rif=$(ip route show default 2>/dev/null | awk '/default/ {print $5; exit}')
    gw=$(ip route show default 2>/dev/null | awk '/default/ {print $3; exit}')
    if [ -n "$rif" ]; then
        ctype=$(nmcli -t -f DEVICE,TYPE d 2>/dev/null | awk -F: -v d="$rif" '$1==d {print $2; exit}')
        conn=$(nmcli -t -f NAME,DEVICE connection show --active 2>/dev/null | awk -F: -v d="$rif" '$2==d {print $1; exit}')
        lan4=$(ip -4 -o addr show dev "$rif" 2>/dev/null | awk '{print $4; exit}')
        lan6=$(ip -6 -o addr show dev "$rif" scope global 2>/dev/null | awk '{print $4; exit}')
        mac=$(cat "/sys/class/net/$rif/address" 2>/dev/null)
        subnet=$(ip -4 route show dev "$rif" proto kernel 2>/dev/null | awk '{print $1; exit}')
        speed=$(cat "/sys/class/net/$rif/speed" 2>/dev/null)
        lrx=$(cat "/sys/class/net/$rif/statistics/rx_bytes" 2>/dev/null || echo 0)
        ltx=$(cat "/sys/class/net/$rif/statistics/tx_bytes" 2>/dev/null || echo 0)
    fi

    # wifi details
    local ssid="" sig_dbm="" sig_pct="" freq="" txrate="" sec="" chan=""
    if [ "$ctype" = "wifi" ] && command -v iw >/dev/null; then
        local link; link=$(iw dev "$rif" link 2>/dev/null)
        ssid=$(awk -F': ' '/SSID/ {print $2; exit}' <<<"$link")
        sig_dbm=$(awk '/signal/ {print $2; exit}' <<<"$link")
        freq=$(awk '/freq/ {print $2; exit}' <<<"$link")
        txrate=$(awk -F': ' '/tx bitrate/ {print $2; exit}' <<<"$link" | awk '{print $1" "$2}')
        sig_pct=$(awk 'NR==3 {gsub(/\./,"",$3); print int($3*100/70)}' /proc/net/wireless 2>/dev/null)
        local row; row=$(nmcli -t -f ACTIVE,CHAN,SECURITY dev wifi list ifname "$rif" --rescan no 2>/dev/null | awk -F: '$1=="yes" {print; exit}')
        chan=$(cut -d: -f2 <<<"$row"); sec=$(cut -d: -f3- <<<"$row")
    fi

    # latency
    local ping_ms
    ping_ms=$(ping -c1 -W1 "$PING_HOST" 2>/dev/null | awk -F'time=' '/time=/ {split($2,a," "); print a[1]; exit}')

    # dns
    local dns_json dot
    dns_json=$(resolvectl dns 2>/dev/null | awk -F': ' 'NF>1 && $2!="" {print $2}' | tr ' ' '\n' | awk 'NF && !s[$0]++' | head -6 | jq -R . | jq -sc .)
    [ -z "$dns_json" ] && dns_json='[]'
    dot=$(resolvectl status 2>/dev/null | awk -F': ' '/DNSOverTLS/ {print $2; exit}')

    # tailscale
    local ts_ip=""
    command -v tailscale >/dev/null && ts_ip=$(tailscale ip -4 2>/dev/null | head -1)

    # all interfaces
    local ifaces_json
    ifaces_json=$(ip -j addr 2>/dev/null | jq -c '[.[] | select(.ifname != "lo") | {name: .ifname, state: .operstate, ip: ([.addr_info[]? | select(.family=="inet") | .local] | first // "")}]' 2>/dev/null)
    [ -z "$ifaces_json" ] && ifaces_json='[]'

    jq -nc \
      --argjson vpn_active "$vpn_active" --arg iface "$iface" --arg tun4 "$tun4" --arg tun6 "$tun6" \
      --arg ep "$ep" --arg hs "$hs_ago" --arg vrx "$vrx" --arg vtx "$vtx" --arg vmtu "$vmtu" --arg via "$via" \
      --argjson busy "$([ -f "$BUSY_FILE" ] && echo true || echo false)" \
      --arg rif "$rif" --arg gw "$gw" --arg ctype "$ctype" --arg conn "$conn" --arg lan4 "$lan4" --arg lan6 "$lan6" \
      --arg mac "$mac" --arg subnet "$subnet" --arg speed "$speed" --arg lrx "$lrx" --arg ltx "$ltx" \
      --arg ssid "$ssid" --arg sig_dbm "$sig_dbm" --arg sig_pct "$sig_pct" --arg freq "$freq" --arg txrate "$txrate" \
      --arg sec "$sec" --arg chan "$chan" --arg ping "$ping_ms" \
      --argjson dns "$dns_json" --arg dot "$dot" \
      --argjson nextdns "$(svc nextdns)" --argjson tor "$(svc tor)" --argjson tailscale "$(svc tailscaled)" --arg ts_ip "$ts_ip" \
      --argjson ifaces "$ifaces_json" \
      '{
        vpn: {active: $vpn_active, busy: $busy, iface: $iface, tunnel4: $tun4, tunnel6: $tun6, endpoint: $ep,
              handshake: $hs, rx: ($vrx|tonumber? // 0), tx: ($vtx|tonumber? // 0), mtu: $vmtu, via: $via},
        local: {iface: $rif, type: $ctype, connection: $conn, ip4: $lan4, ip6: $lan6, gateway: $gw, subnet: $subnet,
                mac: $mac, speed: $speed, rx: ($lrx|tonumber? // 0), tx: ($ltx|tonumber? // 0), ping: $ping},
        wifi: {ssid: $ssid, signal_dbm: $sig_dbm, signal_pct: $sig_pct, freq: $freq, bitrate: $txrate, security: $sec, channel: $chan},
        dns: {servers: $dns, dot: $dot},
        services: {nextdns: $nextdns, tor: $tor, tailscale: $tailscale, tailscale_ip: $ts_ip},
        interfaces: $ifaces
      }'
}

case "$1" in
    status)     do_status ;;
    info)       do_info ;;
    public)     do_public ;;
    connect)    do_connect ;;
    disconnect) do_disconnect ;;
    toggle)     do_toggle ;;
    *) echo "usage: $(basename "$0") status|info|public|connect|disconnect|toggle"; exit 1 ;;
esac
