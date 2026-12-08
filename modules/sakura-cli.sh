#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════╗
# ║  sakura — the Sakura control command                             ║
# ║  The settings app calls this; you can also use it in a terminal. ║
# ║  Run `sakura help` for everything it can do.                     ║
# ╚══════════════════════════════════════════════════════════════════╝

set -uo pipefail

SAKURA_VERSION="0.4.0"
ME="${USER:-$(id -un)}"

SECRETS_DIR="/etc/sakura/secrets"
APPLIED="/etc/sakura/applied.json"        # copy of sakura.json from the running system
RUN_DIR="${XDG_RUNTIME_DIR:-/tmp}/sakura"
mkdir -p "$RUN_DIR" && chmod 700 "$RUN_DIR" 2>/dev/null
REBUILD_LOG="$RUN_DIR/rebuild.log"
REBUILD_STATE="$RUN_DIR/rebuild.json"
LOCK="$RUN_DIR/rebuild.lock"
PROFILE_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/sakura"
PROFILE="$PROFILE_DIR/profile.json"
QS_MANAGER="$HOME/.config/hypr/scripts/qs_manager.sh"
HYPR_SETTINGS="$HOME/.config/hypr/settings.json"
LOOK_CONF="$HOME/.config/hypr/sakura-look.conf"
MATUGEN_RELOAD="$HOME/.config/hypr/scripts/quickshell/wallpaper/matugen_reload.sh"
CRYPTO_CACHE="$RUN_DIR/../qs_crypto"

# settings that apply instantly and never need a rebuild
RUNTIME_KEYS='["coins","ui","markets","version"]'

# ---- where the config lives -------------------------------------------------
find_dir() {
    if [ -n "${SAKURA_DIR:-}" ] && [ -f "$SAKURA_DIR/sakura.json" ]; then echo "$SAKURA_DIR"; return; fi
    local etc; etc=$(readlink -f /etc/nixos 2>/dev/null)
    if [ -n "$etc" ] && [ -f "$etc/sakura.json" ]; then echo "$etc"; return; fi
    if [ -f "$HOME/nixos/sakura.json" ]; then echo "$HOME/nixos"; return; fi
    echo ""
}
DIR="$(find_dir)"
JSON="$DIR/sakura.json"

die()  { echo "sakura: $*" >&2; exit 1; }
need_dir() { [ -n "$DIR" ] || die "can't find your config (no sakura.json in /etc/nixos or ~/nixos)"; }
host() { jq -r '.host // empty' "$JSON" 2>/dev/null || true; }
nixc() { nix --extra-experimental-features 'nix-command flakes' "$@"; }
notify() { command -v notify-send >/dev/null && notify-send -a "Sakura" "$@" 2>/dev/null; true; }

# ---- admin rights -----------------------------------------------------------
# Works without a password if sudo is set up that way, asks for one in a
# terminal, and fails clearly (exit 77) when there's no terminal to ask in.
can_sudo() { sudo -n true 2>/dev/null; }
asroot() {
    if can_sudo; then sudo -n "$@"
    elif [ -t 0 ]; then sudo "$@"
    else echo "sakura: this needs your password, run it in a terminal" >&2; return 77
    fi
}

# Atomic write: run a jq filter on sakura.json, validate, then replace.
json_edit() {
    need_dir
    local tmp; tmp=$(mktemp "$JSON.XXXXXX") || die "can't write next to $JSON"
    if jq --indent 2 "$@" "$JSON" > "$tmp" && jq -e . "$tmp" >/dev/null; then
        mv "$tmp" "$JSON"
    else
        rm -f "$tmp"; die "edit failed, sakura.json left untouched"
    fi
}

valid_name() { [[ "$1" =~ ^[A-Za-z0-9._-]+$ ]]; }

# ---- get / set --------------------------------------------------------------
cmd_get() { need_dir; jq "${1:-.}" "$JSON"; }

cmd_set() {
    [ $# -eq 2 ] || die "usage: sakura set <.path> <json-value>   e.g. sakura set .coins '[\"bitcoin\"]'"
    jq -e . >/dev/null 2>&1 <<<"$2" || die "value must be valid JSON (strings need quotes: '\"text\"')"
    json_edit --argjson v "$2" "$1 = \$v"
}

# ---- apps -------------------------------------------------------------------
cmd_apps() {
    need_dir
    local sub="${1:-list}"; shift || true
    case "$sub" in
        list) jq -c '.apps // []' "$JSON" ;;
        search)
            [ $# -ge 1 ] || die "usage: sakura apps search <words>"
            # each word must match (regex characters are escaped)
            local words=() w q="${*,,}"
            for w in $q; do words+=("$(printf '%s' "$w" | sed 's/[][\.*^$+?(){}|/]/\\&/g')"); done
            [ ${#words[@]} -gt 0 ] || die "type something to search for"
            # Search the SAME nixpkgs your system is built from
            nixc search --inputs-from "$DIR" nixpkgs "${words[@]}" --json 2>/dev/null | jq -c --arg q "$q" '
                to_entries
                | map({
                    attr: (.key | split(".") | .[2:] | join(".")),
                    name: .value.pname,
                    version: .value.version,
                    description: (.value.description // "")
                  })
                | map(. + {score: (if .attr == $q or .name == $q then 0
                                  elif (.attr | startswith($q)) or (.name | startswith($q)) then 1
                                  elif (.attr | contains(".")) then 3 else 2 end)})
                | sort_by(.score, (.attr | length)) | map(del(.score)) | .[:60]' || echo '[]'
            ;;
        add)
            [ $# -ge 1 ] || die "usage: sakura apps add <package> [more…]"
            local a
            for a in "$@"; do
                valid_name "$a" || die "'$a' isn't a valid package name"
                if ! nixc eval --inputs-from "$DIR" --raw "nixpkgs#${a}.name" >/dev/null 2>&1; then
                    die "'$a' wasn't found in nixpkgs (try: sakura apps search $a)"
                fi
                json_edit --arg a "$a" '.apps = ((.apps // []) + [$a] | unique)'
                echo "added $a"
            done
            echo "run 'sakura rebuild' to install"
            ;;
        remove|rm)
            [ $# -ge 1 ] || die "usage: sakura apps remove <package>"
            local a
            for a in "$@"; do
                json_edit --arg a "$a" '.apps = ((.apps // []) - [$a])'
                echo "removed $a"
            done
            echo "run 'sakura rebuild' to uninstall"
            ;;
        *) die "apps: list | search <words> | add <pkg> | remove <pkg>" ;;
    esac
}

# ---- coins ------------------------------------------------------------------
cmd_coins() {
    need_dir
    local sub="${1:-list}"; shift || true
    case "$sub" in
        list) jq -c '.coins // []' "$JSON" ;;
        add)
            [ $# -ge 1 ] || die "usage: sakura coins add <coingecko-id>"
            local c; for c in "$@"; do
                valid_name "$c" || die "'$c' isn't a valid coin id"
                json_edit --arg c "$c" '.coins = (if ((.coins // []) | index($c)) then .coins else (.coins // []) + [$c] end)'
            done
            rm -f "$CRYPTO_CACHE/coins.json"
            jq -c '.coins' "$JSON"
            ;;
        remove|rm)
            [ $# -ge 1 ] || die "usage: sakura coins remove <coingecko-id>"
            local c; for c in "$@"; do json_edit --arg c "$c" '.coins = ((.coins // []) - [$c])'; done
            rm -f "$CRYPTO_CACHE/coins.json"
            jq -c '.coins' "$JSON"
            ;;
        search)
            [ $# -ge 1 ] || die "usage: sakura coins search <name>"
            local q; q=$(jq -rn --arg q "$*" '$q|@uri')
            curl -s --max-time 10 "https://api.coingecko.com/api/v3/search?query=$q" \
              | jq -c '[(.coins // [])[:20][] | {id, name, symbol: (.symbol | ascii_upcase), thumb: (.large // .thumb), rank: .market_cap_rank}]' 2>/dev/null \
              || echo '[]'
            ;;
        move)
            [ $# -eq 2 ] || die "usage: sakura coins move <id> up|down"
            case "$2" in up) local d=-1 ;; down) local d=1 ;; *) die "up or down" ;; esac
            json_edit --arg c "$1" --argjson d "$d" '
                (.coins // []) as $l | ($l | index($c)) as $i |
                if $i == null then . else
                    ($i + $d) as $j |
                    if $j < 0 or $j >= ($l | length) then . else
                        .coins = ($l | .[$i] = $l[$j] | .[$j] = $l[$i]) end end'
            rm -f "$CRYPTO_CACHE/coins.json"
            jq -c '.coins' "$JSON"
            ;;
        *) die "coins: list | search <name> | add <id> | remove <id> | move <id> up|down" ;;
    esac
}

# ---- rebuild ----------------------------------------------------------------
write_state() {  # state message [mode]
    jq -nc --arg s "$1" --arg m "${2:-}" --arg mode "${3:-}" --arg t "$(date +%s)" \
        '{state: $s, message: $m, mode: $mode, time: ($t|tonumber)}' > "$REBUILD_STATE"
}

rebuild_running() { ! ( flock -n 9 ) 9>"$LOCK" 2>/dev/null; }

# Same as the `update` alias: build as you, only activate as root.
rebuild_core() {  # mode host
    local args=("$1" --flake "$DIR#$2")
    [ "$1" != "dry-build" ] && args+=(--sudo)
    nixos-rebuild "${args[@]}" >> "$REBUILD_LOG" 2>&1
}

# Update every flake input (pinned ones like your Hyprland stay put), then
# rebuild. If the build fails, the old flake.lock is put back.
cmd_update() {
    need_dir
    local h; h=$(host); [ -n "$h" ] || h=$(hostname)
    exec 9>"$LOCK"
    flock -n 9 || die "a rebuild is already running"
    if ! can_sudo && [ ! -t 0 ]; then
        write_state needs-password "Needs your password" "update"
        die "this needs your password, run 'sakura update' in a terminal"
    fi
    : > "$REBUILD_LOG"
    write_state running "Downloading updates…" "update"
    cp "$DIR/flake.lock" "$RUN_DIR/flake.lock.bak" 2>/dev/null
    local rc
    {
        echo "==> updating flake inputs (pinned inputs don't move)"
        nixc flake update --flake "$DIR"
    } >> "$REBUILD_LOG" 2>&1; rc=$?
    if [ $rc -eq 0 ]; then
        if cmp -s "$DIR/flake.lock" "$RUN_DIR/flake.lock.bak"; then
            echo "==> already up to date, nothing to rebuild ✓" >> "$REBUILD_LOG"
            write_state success "Already up to date" "update"
            notify "Already up to date" "No new updates."
            return 0
        fi
        write_state running "Building the update…" "update"
        git -C "$DIR" add -A 2>/dev/null
        echo "==> nixos-rebuild switch" >> "$REBUILD_LOG"
        rebuild_core switch "$h"; rc=$?
    fi
    if [ $rc -eq 0 ]; then
        echo "==> done ✓" >> "$REBUILD_LOG"
        write_state success "Updated! Everything is on the newest version" "update"
        notify "Update finished" "Your system is on the newest version."
    else
        [ -f "$RUN_DIR/flake.lock.bak" ] && cp "$RUN_DIR/flake.lock.bak" "$DIR/flake.lock"
        echo "==> FAILED (exit $rc). Put flake.lock back, your system was NOT changed." >> "$REBUILD_LOG"
        write_state failed "Update failed, nothing was changed" "update"
        notify -u critical "Update failed" "Nothing was changed. Check the log in Sakura settings."
    fi
    return $rc
}

cmd_rebuild() {
    need_dir
    local mode="${1:-switch}"
    case "$mode" in switch|boot|test|dry-build) ;; dry) mode="dry-build" ;; *) die "rebuild: switch | boot | test | dry" ;; esac
    local h; h=$(host); [ -n "$h" ] || h=$(hostname)

    exec 9>"$LOCK"
    flock -n 9 || die "a rebuild is already running"

    if [ "$mode" != "dry-build" ] && ! can_sudo && [ ! -t 0 ]; then
        write_state needs-password "Needs your password" "$mode"
        die "this needs your password, run 'sakura rebuild' in a terminal"
    fi

    : > "$REBUILD_LOG"
    write_state running "Rebuilding…" "$mode"
    {
        echo "==> config: $DIR   host: $h   mode: $mode"
        echo "==> staging files so the flake can see them (git add -A)"
        git -C "$DIR" add -A 2>/dev/null || echo "   (not a git repo, skipping)"
        echo "==> nixos-rebuild $mode"
    } >> "$REBUILD_LOG" 2>&1

    local rc
    rebuild_core "$mode" "$h"; rc=$?

    if [ $rc -eq 0 ]; then
        echo "==> done ✓" >> "$REBUILD_LOG"
        if [ "$mode" = "dry-build" ]; then
            write_state success "Test build passed, nothing was changed" "$mode"
            notify "Test build passed" "Your config builds fine."
        else
            write_state success "Rebuild finished" "$mode"
            notify "Rebuild finished" "Your system is up to date."
        fi
    else
        echo "==> FAILED (exit $rc). Your system was NOT changed." >> "$REBUILD_LOG"
        write_state failed "Rebuild failed, nothing was changed" "$mode"
        notify -u critical "Rebuild failed" "Nothing was changed. Check the log in Sakura settings."
    fi
    return $rc
}

cmd_rebuild_status() {
    local s='{"state":"idle","message":"","mode":"","time":0}'
    [ -f "$REBUILD_STATE" ] && s=$(cat "$REBUILD_STATE")
    # a rebuild that crashed or was killed leaves "running" behind
    if [ "$(jq -r '.state' <<<"$s")" = "running" ] && ! rebuild_running; then
        s=$(jq -c '.state = "failed" | .message = "Rebuild was interrupted"' <<<"$s")
    fi
    echo "$s"
}

cmd_log() { [ -f "$REBUILD_LOG" ] && tail -n "${1:-200}" "$REBUILD_LOG"; true; }

cmd_rollback() {
    exec 9>"$LOCK"
    flock -n 9 || die "a rebuild is running, wait for it to finish"
    if ! can_sudo && [ ! -t 0 ]; then
        write_state needs-password "Needs your password" "rollback"
        die "this needs your password, run 'sakura rollback' in a terminal"
    fi
    : > "$REBUILD_LOG"
    write_state running "Rolling back…" "rollback"
    local rc
    {
        echo "==> rolling back to the previous system"
        asroot nix-env --rollback -p /nix/var/nix/profiles/system \
          && asroot /nix/var/nix/profiles/system/bin/switch-to-configuration switch
    } >> "$REBUILD_LOG" 2>&1; rc=$?
    if [ $rc -eq 0 ]; then
        echo "==> done ✓" >> "$REBUILD_LOG"
        write_state success "Rolled back to the previous system" "rollback"
        notify "Rolled back" "You're on the previous system again."
    else
        echo "==> FAILED (exit $rc)" >> "$REBUILD_LOG"
        write_state failed "Rollback failed" "rollback"
    fi
    return $rc
}

cmd_generations() {
    # -> [{"gen":123,"date":"2026-12-07 10:00:00","current":true}, ...]
    nix-env --list-generations -p /nix/var/nix/profiles/system 2>/dev/null \
      | awk '{cur = ($4 == "(current)") ? "true" : "false"; printf "{\"gen\":%s,\"date\":\"%s %s\",\"current\":%s}\n", $1, $2, $3, cur}' \
      | jq -sc 'sort_by(-.gen)'
}

# ---- git --------------------------------------------------------------------
cmd_save() {
    need_dir
    git -C "$DIR" rev-parse --git-dir >/dev/null 2>&1 || die "your config isn't a git repo yet"
    local msg="${*:-Update from Sakura settings}" branch
    branch=$(git -C "$DIR" branch --show-current)
    git -C "$DIR" add -A
    if git -C "$DIR" diff --cached --quiet; then echo "nothing new to commit"
    else git -C "$DIR" commit -q -m "$msg" && echo "committed: $msg"; fi
    git -C "$DIR" pull --rebase -q origin "$branch" 2>&1 || die "couldn't pull from GitHub, sort it out in a terminal (git status)"
    git -C "$DIR" push -q origin "$branch" 2>&1 || die "push failed (are you logged in to GitHub?)"
    echo "pushed to GitHub ✓"
}

# ---- status (for the settings app) ------------------------------------------
cmd_status() {
    need_dir
    local gen dirty branch ver pending changes first=false
    gen=$(readlink /nix/var/nix/profiles/system 2>/dev/null | sed -E 's/.*system-([0-9]+)-link/\1/')
    dirty=$(git -C "$DIR" --no-optional-locks status --porcelain 2>/dev/null | wc -l)
    branch=$(git -C "$DIR" branch --show-current 2>/dev/null)
    ver=$(nixos-version 2>/dev/null)

    # what's in sakura.json vs what the running system was built from
    if [ -f "$APPLIED" ]; then
        changes=$(jq -nc --slurpfile cur "$JSON" --slurpfile old "$APPLIED" --argjson rt "$RUNTIME_KEYS" '
            # network settings apply instantly, except the Wi-Fi MAC mode
            def norm: delpaths([$rt[] | [.]]) | .network = {mac: (.network.mac // "preserve")};
            ($cur[0] | norm) as $c | ($old[0] | norm) as $o |
            {
              same: (($c | tojson) == ($o | tojson)),
              added:   (($c.apps // []) - ($o.apps // [])),
              removed: (($o.apps // []) - ($c.apps // []))
            }')
    else
        first=true
        changes='{"same":false,"added":[],"removed":[]}'
    fi
    pending=$(jq -r '(.same | not)' <<<"$changes")

    jq -nc --arg dir "$DIR" --arg host "$(host)" --arg gen "$gen" --arg dirty "$dirty" \
          --arg branch "$branch" --arg ver "$ver" --argjson rb "$(cmd_rebuild_status)" \
          --argjson pending "$pending" --argjson ch "$changes" --argjson first "$first" \
          '{dir: $dir, host: $host, generation: $gen, uncommitted: ($dirty|tonumber), branch: $branch,
            nixos: $ver, rebuild: $rb, pending: $pending, firstApply: $first,
            added: $ch.added, removed: $ch.removed}'
}

# ---- secrets ----------------------------------------------------------------
secret_list() {
    # names + dates only, never values. The folder is root:wheel 0750 so you
    # can see what's there, but every file inside is root-only (0600).
    local out
    out=$(find "$SECRETS_DIR" -maxdepth 1 -type f -printf '%f\t%TY-%Tm-%Td\n' 2>/dev/null) \
      || out=$(sudo -n find "$SECRETS_DIR" -maxdepth 1 -type f -printf '%f\t%TY-%Tm-%Td\n' 2>/dev/null)
    printf '%s\n' "$out" | jq -Rc 'select(length > 0) | split("\t")
        | {name: .[0], date: .[1],
           kind: (if (.[0] | startswith("vpn-")) then "vpn" else "key" end),
           label: (.[0] | sub("^vpn-"; "") | sub("\\.conf$"; ""))}' | jq -sc 'sort_by(.kind, .name)'
}

secret_install() {  # <src-file> <dest-name>
    asroot install -d -m 750 -o root -g wheel "$SECRETS_DIR" || return $?
    asroot install -m 600 -o root -g root "$1" "$SECRETS_DIR/$2"
}

is_wg_conf() {
    [ -f "$1" ] && [ "$(stat -c %s "$1")" -lt 65536 ] \
      && grep -q '^\[Interface\]' "$1" && grep -q '^PrivateKey' "$1" && grep -q '^\[Peer\]' "$1"
}

cmd_secrets() {
    local sub="${1:-list}"; shift || true
    case "$sub" in
        list) secret_list ;;
        set)
            [ $# -eq 1 ] || die "usage: echo VALUE | sakura secrets set <name>"
            valid_name "$1" || die "key names: letters, numbers, . _ - only"
            [[ "$1" == vpn-* ]] && die "names starting with vpn- are for VPN profiles (use import-vpn)"
            local tmp; tmp=$(umask 077; mktemp "$RUN_DIR/secret.XXXXXX")
            cat > "$tmp"
            [ -s "$tmp" ] || { rm -f "$tmp"; die "no value given"; }
            secret_install "$tmp" "$1"; local rc=$?
            shred -u "$tmp" 2>/dev/null || rm -f "$tmp"
            [ $rc -eq 0 ] && echo "saved key '$1'" || die "couldn't save it (needs admin rights)"
            ;;
        import-vpn)
            [ $# -ge 1 ] || die "usage: sakura secrets import-vpn <file.conf> [name] [--delete-original]"
            local f="" name="" del=false a
            for a in "$@"; do
                case "$a" in --delete-original) del=true ;; *) if [ -z "$f" ]; then f="$a"; else name="$a"; fi ;; esac
            done
            is_wg_conf "$f" || die "that doesn't look like a WireGuard .conf (needs [Interface], PrivateKey and [Peer])"
            [ -n "$name" ] || name=$(basename "$f" .conf)
            name=$(printf '%s' "$name" | tr -c 'A-Za-z0-9_-' '-' | tr -s '-' | sed 's/^-//; s/-$//' | cut -c1-24)
            [ -n "$name" ] || name="vpn"
            secret_install "$f" "vpn-$name.conf" || die "couldn't save it (needs admin rights)"
            echo "imported VPN profile '$name'"
            # first profile? make it the one the bar's VPN button uses
            if [ -n "$DIR" ] && [ -z "$(jq -r '.network.vpn.profile // ""' "$JSON")" ]; then
                net_set '["vpn","profile"]' "$(jq -nc --arg v "$name" '$v')"
            fi
            if $del; then
                shred -u "$f" 2>/dev/null || rm -f "$f"
                echo "deleted the original file (it had your private key in it)"
            fi
            ;;
        remove|rm)
            [ $# -eq 1 ] || die "usage: sakura secrets remove <name>"
            valid_name "$1" || die "bad name"
            asroot rm -f "$SECRETS_DIR/$1" && echo "removed '$1'" || die "couldn't remove it (needs admin rights)"
            ;;
        *) die "secrets: list | set <name> | import-vpn <file> [name] [--delete-original] | remove <name>" ;;
    esac
}

# Find WireGuard configs you downloaded (Proton, Mullvad, IVPN…)
cmd_vpn_scan() {
    local d f host
    {
        for d in "${1:-$HOME/Downloads}" "$HOME/Desktop"; do
            [ -d "$d" ] || continue
            find "$d" -maxdepth 2 -type f -name '*.conf' -size -64k 2>/dev/null | while read -r f; do
                is_wg_conf "$f" || continue
                host=$(sed -n 's/^Endpoint[[:space:]]*=[[:space:]]*//p' "$f" | head -1 | sed 's/:[0-9]*$//')
                jq -nc --arg p "$f" --arg n "$(basename "$f" .conf)" --arg h "$host" \
                       --arg d "$(date -r "$f" '+%Y-%m-%d %H:%M')" '{path: $p, name: $n, endpoint: $h, date: $d}'
            done
        done
    } | jq -sc 'unique_by(.path) | sort_by(.date) | reverse'
}

# ---- network & privacy ------------------------------------------------------
# Everything that needs root goes through sakura-net (allowed without a
# password by a polkit rule). Settings are kept in sakura.json → network.
NET_HELPER="@SAKURA_NET@"
NET_DEFAULTS='{"vpn":{"profile":"","autoconnect":false,"killswitch":false},"dns":"auto","tor":true,"tailscale":true,"mac":"preserve"}'
DNS_MODES="auto cloudflare quad9 mullvad adblock nextdns"

netroot() {
    [ -x "$NET_HELPER" ] || { echo "sakura: the network helper isn't installed yet, Apply (rebuild) first" >&2; return 78; }
    local rc
    if command -v pkexec >/dev/null; then
        pkexec "$NET_HELPER" "$@"; rc=$?
        # 126/127 = polkit said no / no way to ask: try sudo instead
        [ $rc -ne 126 ] && [ $rc -ne 127 ] && return $rc
    fi
    asroot "$NET_HELPER" "$@"
}

net_settings() { need_dir; jq -c --argjson d "$NET_DEFAULTS" '$d * (.network // {})' "$JSON"; }
net_set() { json_edit --argjson p "$1" --argjson v "$2" '.network |= ((. // {}) | setpath($p; $v))'; }
sakura_vpn_up() { ip link show sakura-vpn >/dev/null 2>&1; }
vpn_profiles() { secret_list | jq -c '[.[] | select(.kind == "vpn") | .label]'; }

dns_live_mode() {
    sed -n 's/^# mode: //p' /run/systemd/resolved.conf.d/50-sakura.conf 2>/dev/null | head -1 | grep . || echo auto
}

dns_servers_json() {
    local o
    o=$(resolvectl dns 2>/dev/null | awk -F': ' 'NF>1 && $2!="" {print $2}' | tr ' ' '\n' \
        | awk 'NF && !s[$0]++' | head -4 | jq -R . | jq -sc . 2>/dev/null)
    echo "${o:-[]}"
}

net_connect() {
    local s prof ks
    s=$(net_settings); prof=$(jq -r '.vpn.profile' <<<"$s")
    ks=$(jq -r 'if .vpn.killswitch then "on" else "off" end' <<<"$s")
    [ -n "$prof" ] && [ "$prof" != proton ] || { echo "sakura: no VPN profile picked" >&2; return 3; }
    netroot vpn-up "$prof" "$ks"
}

cmd_net() {
    local sub="${1:-get}"; shift || true
    case "$sub" in
        get)
            local s iface ts_ip=""
            s=$(net_settings)
            iface=$(ip -o link show type wireguard 2>/dev/null | awk -F': ' '{print $2; exit}'); iface="${iface%%@*}"
            command -v tailscale >/dev/null && ts_ip=$(timeout 2 tailscale ip -4 2>/dev/null | head -1)
            jq -nc --argjson s "$s" --argjson profiles "$(vpn_profiles)" \
                --argjson applied "$(jq -c '.network.mac // "preserve"' "$APPLIED" 2>/dev/null || echo '"preserve"')" \
                --arg iface "$iface" --argjson ours "$(sakura_vpn_up && echo true || echo false)" \
                --argjson proton "$(command -v protonvpn >/dev/null && echo true || echo false)" \
                --argjson nextdns_id "$([ -e "$SECRETS_DIR/nextdns-id" ] && echo true || echo false)" \
                --argjson helper "$([ -x "$NET_HELPER" ] && echo true || echo false)" \
                --arg dns_mode "$(dns_live_mode)" \
                --argjson dns_servers "$(dns_servers_json)" \
                --argjson tor "$(systemctl is-active --quiet tor 2>/dev/null && echo true || echo false)" \
                --argjson ts "$(systemctl is-active --quiet tailscaled 2>/dev/null && echo true || echo false)" \
                --arg ts_ip "$ts_ip" \
                --argjson torbrowser "$(command -v tor-browser >/dev/null && echo true || echo false)" \
                '$s + {profiles: $profiles, appliedMac: $applied, protonCli: $proton, nextdnsId: $nextdns_id,
                       helper: $helper, torBrowser: $torbrowser,
                       live: {vpn: ($iface != ""), iface: $iface, sakuraVpn: $ours,
                              dns: $dns_mode, dnsServers: $dns_servers,
                              tor: $tor, tailscale: $ts, tailscaleIp: $ts_ip}}'
            ;;
        vpn)
            local act="${1:-}"; shift || true
            case "$act" in
                use)
                    [ $# -eq 1 ] || die "usage: sakura net vpn use <profile|proton>"
                    if [ "$1" != proton ]; then
                        vpn_profiles | jq -e --arg p "$1" 'index($p) != null' >/dev/null || die "no VPN profile called '$1' (import one in Keys & VPN)"
                    fi
                    net_set '["vpn","profile"]' "$(jq -nc --arg v "$1" '$v')"
                    echo "VPN profile: $1"
                    # switch over right away if a Sakura tunnel is running
                    if sakura_vpn_up; then
                        if [ "$1" = proton ]; then netroot vpn-down; else net_connect; fi
                    fi
                    ;;
                connect)    net_connect ;;
                disconnect) sakura_vpn_up && netroot vpn-down; true ;;
                autoconnect|killswitch)
                    [[ "${1:-}" =~ ^(on|off)$ ]] || die "usage: sakura net vpn $act on|off"
                    net_set "[\"vpn\",\"$act\"]" "$([ "$1" = on ] && echo true || echo false)"
                    echo "$act $1"
                    # kill switch is built into the tunnel, so reconnect to apply it
                    [ "$act" = killswitch ] && sakura_vpn_up && net_connect
                    true
                    ;;
                *) die "net vpn: use <profile> | connect | disconnect | autoconnect on|off | killswitch on|off" ;;
            esac
            ;;
        dns)
            [ $# -eq 1 ] && [[ " $DNS_MODES " == *" $1 "* ]] || die "dns: one of $DNS_MODES"
            net_set '["dns"]' "$(jq -nc --arg v "$1" '$v')"
            netroot dns "$1"
            ;;
        nextdns-id)
            local id; id=$(printf '%s' "${1:-}" | tr -d '[:space:]' | tr 'A-F' 'a-f')
            [[ "$id" =~ ^[a-f0-9]{6}$ ]] || die "a NextDNS ID is 6 letters/numbers, like e1b2c3 (from my.nextdns.io)"
            netroot nextdns-id "$id" || exit $?
            net_set '["dns"]' '"nextdns"'
            netroot dns nextdns
            ;;
        tor|tailscale)
            [[ "${1:-}" =~ ^(on|off)$ ]] || die "usage: sakura net $sub on|off"
            net_set "[\"$sub\"]" "$([ "$1" = on ] && echo true || echo false)"
            netroot svc "$sub" "$1"
            ;;
        mac)
            [[ "${1:-}" =~ ^(preserve|stable|random)$ ]] || die "usage: sakura net mac preserve|stable|random"
            net_set '["mac"]' "$(jq -nc --arg v "$1" '$v')"
            echo "Wi-Fi MAC: $1 (Apply to use it)"
            ;;
        *) die "net: get | vpn … | dns <mode> | nextdns-id <id> | tor on|off | tailscale on|off | mac <mode>" ;;
    esac
}

# ---- system info (Home page) ------------------------------------------------
short_vendor() {
    case "$1" in
        *ASUS*|*Asus*) echo "ASUS" ;; *Lenovo*|*LENOVO*) echo "Lenovo" ;; *Dell*) echo "Dell" ;;
        *HP*|*Hewlett*) echo "HP" ;; *Acer*) echo "Acer" ;; *Micro-Star*|*MSI*) echo "MSI" ;;
        *Intel*) echo "Intel" ;; *AMD*|*"Advanced Micro"*) echo "AMD" ;; *NVIDIA*) echo "NVIDIA" ;;
        *) echo "$1" ;;
    esac
}

cmd_sysinfo() {
    local vendor product cpu cores threads ram_kb kernel nixos hypr up pkgs gen shell disk gpus screens bats
    vendor=$(short_vendor "$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)")
    product=$(cat /sys/class/dmi/id/product_name 2>/dev/null)
    cpu=$(awk -F': ' '/^model name/ {print $2; exit}' /proc/cpuinfo | sed 's/([^)]*)//g; s/ CPU//; s| w/ .*||; s/ with .*//; s/ [0-9]*-Core Processor//; s/  */ /g; s/ *$//')
    threads=$(nproc 2>/dev/null || echo 0)
    cores=$(lscpu -p=core 2>/dev/null | grep -v '^#' | sort -u | wc -l)
    ram_kb=$(awk '/^MemTotal/ {print $2}' /proc/meminfo)
    kernel=$(uname -r)
    nixos=$(nixos-version 2>/dev/null)
    hypr=$(hyprctl version -j 2>/dev/null | jq -r '.tag // .version // empty' 2>/dev/null)
    up=$(cut -d' ' -f1 /proc/uptime | cut -d. -f1)
    pkgs=$(nix-store -qR /run/current-system/sw 2>/dev/null | wc -l)
    gen=$(readlink /nix/var/nix/profiles/system 2>/dev/null | sed -E 's/.*system-([0-9]+)-link/\1/')
    shell=$(basename "${SHELL:-sh}")
    disk=$(df -B1 --output=size,used,avail / 2>/dev/null | tail -1 | awk '{printf "{\"total\":%s,\"used\":%s,\"free\":%s}", $1, $2, $3}')
    [ -n "$disk" ] || disk='{"total":0,"used":0,"free":0}'

    gpus=$( { command -v lspci >/dev/null && lspci -mm 2>/dev/null; } \
        | awk -F'"' '$2 ~ /VGA|3D|Display/ {print $4 "\t" $6}' \
        | while IFS=$'\t' read -r v d; do
            d=$(printf '%s' "$d" | sed -E 's/.*\[(.*)\].*/\1/')
            v=$(short_vendor "$v")
            case "$d" in "$v"*) printf '%s\n' "$d" ;; *) printf '%s %s\n' "$v" "$d" ;; esac
          done | jq -Rc . | jq -sc .)
    [ -n "$gpus" ] || gpus='[]'

    screens=$(hyprctl monitors -j 2>/dev/null | jq -c '[.[] | {name, model: ((.make // "") + " " + (.model // "") | gsub("^ +| +$"; "")),
              width, height, refresh: ((.refreshRate // 0) | round), scale: ((.scale // 1) * 100 | round / 100)}]' 2>/dev/null)
    [ -n "$screens" ] || screens='[]'

    bats=$(for b in "${SAKURA_POWER_DIR:-/sys/class/power_supply}"/BAT*; do
        [ -d "$b" ] || continue
        local full design
        full=$(cat "$b/energy_full" 2>/dev/null || cat "$b/charge_full" 2>/dev/null || echo 0)
        design=$(cat "$b/energy_full_design" 2>/dev/null || cat "$b/charge_full_design" 2>/dev/null || echo 0)
        jq -nc --arg n "$(basename "$b")" --arg cap "$(cat "$b/capacity" 2>/dev/null)" --arg st "$(cat "$b/status" 2>/dev/null)" \
               --arg cy "$(cat "$b/cycle_count" 2>/dev/null)" --arg lim "$(cat "$b/charge_control_end_threshold" 2>/dev/null)" \
               --arg full "$full" --arg design "$design" \
               '{name: $n, percent: ($cap|tonumber? // 0), status: $st, cycles: ($cy|tonumber? // null),
                 limit: ($lim|tonumber? // null),
                 health: (if ($design|tonumber? // 0) > 0 then (($full|tonumber) * 100 / ($design|tonumber) | round) else null end)}'
    done | jq -sc .)
    [ -n "$bats" ] || bats='[]'

    jq -nc --arg ver "$SAKURA_VERSION" --arg user "$ME" --arg host "$(cat /proc/sys/kernel/hostname)" \
        --arg vendor "$vendor" --arg product "$product" --arg cpu "$cpu" \
        --argjson cores "${cores:-0}" --argjson threads "${threads:-0}" --argjson ram "${ram_kb:-0}" \
        --arg kernel "$kernel" --arg nixos "$nixos" --arg hypr "$hypr" --argjson up "${up:-0}" \
        --argjson pkgs "${pkgs:-0}" --arg gen "$gen" --arg shell "$shell" \
        --argjson disk "$disk" --argjson gpus "$gpus" --argjson screens "$screens" --argjson bats "$bats" \
        '{sakura: $ver, user: $user, host: $host,
          device: (($vendor + " " + $product) | gsub("^ +| +$"; "")),
          cpu: $cpu, cores: $cores, threads: $threads, ramBytes: ($ram * 1024),
          gpus: $gpus, disk: $disk, screens: $screens, batteries: $bats,
          kernel: $kernel, nixos: $nixos, hyprland: $hypr, shell: $shell,
          uptime: $up, packages: $pkgs, generation: $gen}'
}

# plain-text specs, for pasting into a help post
cmd_specs() {
    cmd_sysinfo | jq -r '
        def gb: . / 1073741824 | (. * 10 | round / 10 | tostring) + " GB";
        "Sakura " + .sakura + " (NixOS " + (.nixos | split(" ")[0]) + ")",
        "Device:   " + .device,
        "CPU:      " + .cpu + " (" + (.cores|tostring) + " cores / " + (.threads|tostring) + " threads)",
        "GPU:      " + (if (.gpus|length) > 0 then (.gpus | join(", ")) else "unknown" end),
        "RAM:      " + (.ramBytes | gb),
        "Disk:     " + (.disk.used | gb) + " used of " + (.disk.total | gb),
        (.screens[] | "Display:  " + .name + " " + (.width|tostring) + "x" + (.height|tostring) + " @ " + (.refresh|tostring) + "Hz, scale " + (.scale|tostring)),
        (.batteries[] | "Battery:  " + (.health|tostring) + "% health, " + ((.cycles // "?")|tostring) + " cycles"),
        "Kernel:   " + .kernel,
        "Hyprland: " + .hyprland,
        "Packages: " + (.packages|tostring)'
}

# ---- profile (private: ~/.config/sakura, never in your git repo) -------------
profile_read() { [ -f "$PROFILE" ] && jq -c . "$PROFILE" 2>/dev/null || echo '{}'; }

profile_write() {  # jq filter + args
    mkdir -p "$PROFILE_DIR"
    local tmp; tmp=$(umask 077; mktemp "$PROFILE_DIR/.profile.XXXXXX")
    if profile_read | jq "$@" > "$tmp" && jq -e . "$tmp" >/dev/null; then
        chmod 600 "$tmp"; mv "$tmp" "$PROFILE"
    else rm -f "$tmp"; die "couldn't save your profile"; fi
}

link_face() {  # point ~/.face and ~/.face.icon (lock screen avatar) at the Sakura avatar
    local target="$1" f
    for f in "$HOME/.face" "$HOME/.face.icon"; do
        if [ -e "$f" ] && [ ! -L "$f" ] && [ ! -e "$f.before-sakura" ]; then mv "$f" "$f.before-sakura"; fi
        ln -sfn "$target" "$f"
    done
}

cmd_profile() {
    local sub="${1:-get}"; shift || true
    case "$sub" in
        get)
            local gecos
            gecos=$(getent passwd "$ME" 2>/dev/null | cut -d: -f5 | cut -d, -f1)
            profile_read | jq -c --arg user "$ME" --arg host "$(cat /proc/sys/kernel/hostname)" \
                --arg gecos "$gecos" --arg gn "$(git config --global user.name 2>/dev/null)" \
                --arg ge "$(git config --global user.email 2>/dev/null)" '
                . + {user: $user, host: $host, gitName: $gn, gitEmail: $ge}
                | .name = (if (.name // "") != "" then .name elif $gecos != "" then $gecos else $user end)
                | .avatar = (if (.avatar // "") != "" and ((.avatar) | length) > 0 then .avatar else "" end)'
            ;;
        set)
            [ $# -eq 2 ] || die "usage: sakura profile set <name|tagline|github|gitName|gitEmail> <value>"
            case "$1" in
                name|tagline|github)
                    [ ${#2} -le 120 ] || die "that's too long"
                    profile_write --arg k "$1" --arg v "$2" '.[$k] = $v' ;;
                gitName)  git config --global user.name "$2" || die "couldn't set your git name" ;;
                gitEmail) git config --global user.email "$2" || die "couldn't set your git email" ;;
                *) die "unknown profile field '$1'" ;;
            esac
            echo "saved"
            ;;
        avatar)
            [ $# -eq 1 ] || die "usage: sakura profile avatar <image>"
            local src="$1" ext
            [ -f "$src" ] || die "image not found: $src"
            ext=$(printf '%s' "${src##*.}" | tr 'A-Z' 'a-z')
            case "$ext" in png|jpg|jpeg|webp) ;; *) die "use a png, jpg or webp image" ;; esac
            [ "$(stat -c %s "$src")" -lt 20971520 ] || die "that image is over 20 MB"
            mkdir -p "$PROFILE_DIR"
            rm -f "$PROFILE_DIR"/avatar.*
            cp "$src" "$PROFILE_DIR/avatar.$ext" || die "couldn't copy the image"
            chmod 644 "$PROFILE_DIR/avatar.$ext"
            profile_write --arg a "$PROFILE_DIR/avatar.$ext" '.avatar = $a'
            link_face "$PROFILE_DIR/avatar.$ext"
            echo "avatar set (lock screen too)"
            ;;
        avatars)
            # recent images you could use as an avatar
            find "$HOME/Pictures" "$HOME/Downloads" "$HOME/Desktop" -maxdepth 2 -type f \
                \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) \
                -size -20M -printf '%T@\t%p\n' 2>/dev/null | sort -rn | head -24 | cut -f2- | jq -Rc . | jq -sc .
            ;;
        *) die "profile: get | set <field> <value> | avatar <image> | avatars" ;;
    esac
}

# ---- look: gaps, borders, rounding, blur, animations -------------------------
# Saved in sakura.json (.ui.look), applied live with hyprctl, and written to
# ~/.config/hypr/sakura-look.conf (sourced last by hyprland.conf) for next login.
LOOK_DEFAULTS='{"gaps_in":4,"gaps_out":4,"border_size":2,"rounding":4,"blur":false,"blur_size":6,"inactive_opacity":100,"shadow":false,"animations":true,"anim_speed":"normal"}'
anim_secs() { case "$1" in fast) echo 3 ;; relaxed) echo 8 ;; *) echo 5 ;; esac; }

int_in() {  # value min max
    [[ "$1" =~ ^[0-9]+$ ]] && [ "$1" -ge "$2" ] && [ "$1" -le "$3" ]
}

look_value() {  # key raw -> json value (or dies)
    case "$1" in
        gaps_in)          int_in "$2" 0 30 || die "gaps_in: 0-30"; echo "$2" ;;
        gaps_out)         int_in "$2" 0 60 || die "gaps_out: 0-60"; echo "$2" ;;
        border_size)      int_in "$2" 0 8 || die "border_size: 0-8"; echo "$2" ;;
        rounding)         int_in "$2" 0 30 || die "rounding: 0-30"; echo "$2" ;;
        blur_size)        int_in "$2" 1 12 || die "blur_size: 1-12"; echo "$2" ;;
        inactive_opacity) int_in "$2" 50 100 || die "inactive_opacity: 50-100"; echo "$2" ;;
        blur|shadow|animations)
            case "$2" in true|on|1) echo true ;; false|off|0) echo false ;; *) die "$1: true or false" ;; esac ;;
        anim_speed)
            case "$2" in fast|normal|relaxed) echo "\"$2\"" ;; *) die "anim_speed: fast, normal or relaxed" ;; esac ;;
        *) die "unknown look setting '$1'" ;;
    esac
}

look_write_conf() {
    mkdir -p "$(dirname "$LOOK_CONF")"
    jq -r '(.ui.look // {}) as $l |
        def b: if . then "true" else "false" end;
        def sp: if . == "fast" then 3 elif . == "relaxed" then 8 else 5 end;
        "# Made by Sakura settings (Appearance). Change it there, not here.",
        (if ($l | has("gaps_in") or has("gaps_out") or has("border_size")) then
            "general {",
            (if $l | has("gaps_in") then "    gaps_in = \($l.gaps_in)" else empty end),
            (if $l | has("gaps_out") then "    gaps_out = \($l.gaps_out)" else empty end),
            (if $l | has("border_size") then "    border_size = \($l.border_size)" else empty end),
            "}" else empty end),
        (if ($l | has("rounding") or has("inactive_opacity") or has("blur") or has("blur_size") or has("shadow")) then
            "decoration {",
            (if $l | has("rounding") then "    rounding = \($l.rounding)" else empty end),
            (if $l | has("inactive_opacity") then "    inactive_opacity = \($l.inactive_opacity / 100)" else empty end),
            (if ($l | has("blur") or has("blur_size")) then
                "    blur {",
                (if $l | has("blur") then "        enabled = \($l.blur | b)" else empty end),
                (if $l | has("blur_size") then "        size = \($l.blur_size)\n        passes = 3" else empty end),
                "    }" else empty end),
            (if $l | has("shadow") then "    shadow {\n        enabled = \($l.shadow | b)\n    }" else empty end),
            "}" else empty end),
        (if ($l | has("animations") or has("anim_speed")) then
            "animations {",
            (if $l | has("animations") then "    enabled = \($l.animations | b)" else empty end),
            (if $l | has("anim_speed") then ($l.anim_speed | sp) as $s |
                "    animation = windows, 1, \($s), myBezier, popin 80%",
                "    animation = windowsOut, 1, \($s), myBezier, popin 80%",
                "    animation = layers, 1, \($s), myBezier, fade",
                "    animation = fade, 1, \($s), myBezier",
                "    animation = workspaces, 1, \($s), myBezier, slide" else empty end),
            "}" else empty end)' "$JSON" > "$LOOK_CONF.tmp" && mv "$LOOK_CONF.tmp" "$LOOK_CONF"
}

look_apply_live() {
    command -v hyprctl >/dev/null && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || return 0
    local batch
    batch=$(jq -r --argjson d "$LOOK_DEFAULTS" '($d + (.ui.look // {})) as $l |
        def sp: if . == "fast" then 3 elif . == "relaxed" then 8 else 5 end;
        [ "keyword general:gaps_in \($l.gaps_in)",
          "keyword general:gaps_out \($l.gaps_out)",
          "keyword general:border_size \($l.border_size)",
          "keyword decoration:rounding \($l.rounding)",
          "keyword decoration:inactive_opacity \($l.inactive_opacity / 100)",
          "keyword decoration:blur:enabled \($l.blur)",
          "keyword decoration:blur:size \($l.blur_size)",
          "keyword decoration:shadow:enabled \($l.shadow)",
          "keyword animations:enabled \($l.animations)",
          (($l.anim_speed | sp) as $s |
            "keyword animation windows,1,\($s),myBezier,popin 80%",
            "keyword animation windowsOut,1,\($s),myBezier,popin 80%",
            "keyword animation layers,1,\($s),myBezier,fade",
            "keyword animation fade,1,\($s),myBezier",
            "keyword animation workspaces,1,\($s),myBezier,slide")
        ] | join(" ; ")' "$JSON")
    hyprctl --batch "$batch" >/dev/null 2>&1 || true
}

cmd_look() {
    need_dir
    local sub="${1:-get}"; shift || true
    case "$sub" in
        get) jq -c --argjson d "$LOOK_DEFAULTS" '$d + (.ui.look // {})' "$JSON" ;;
        set)
            [ $# -eq 2 ] || die "usage: sakura look set <setting> <value>"
            local v; v=$(look_value "$1" "$2") || exit 1
            json_edit --arg k "$1" --argjson v "$v" '.ui.look[$k] = $v'
            look_write_conf; look_apply_live; echo "applied"
            ;;
        apply) look_write_conf; look_apply_live ;;
        reset)
            json_edit 'del(.ui.look)'
            look_write_conf
            command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1
            echo "back to defaults"
            ;;
        *) die "look: get | set <setting> <value> | apply | reset" ;;
    esac
}

# ---- theme: colors from your wallpaper or a color you pick --------------------
THEME_DEFAULTS='{"mode":"wallpaper","accent":"#f5c2e7","style":"tonal-spot"}'

current_wallpaper() {
    local w
    w=$(awww query 2>/dev/null | sed -n 's/.*image: //p' | head -1)
    [ -n "$w" ] && [ -f "$w" ] && { echo "$w"; return; }
    [ -f /tmp/lock_bg.png ] && echo /tmp/lock_bg.png
}

theme_apply() {  # [image]
    local t mode accent style img
    t=$(jq -c --argjson d "$THEME_DEFAULTS" '$d + (.ui.theme // {})' "$JSON")
    mode=$(jq -r .mode <<<"$t"); accent=$(jq -r .accent <<<"$t"); style=$(jq -r .style <<<"$t")
    command -v matugen >/dev/null || die "matugen isn't installed"
    if [ "$mode" = "accent" ]; then
        matugen color hex "$accent" -t "scheme-$style" -q || die "couldn't make colors from $accent"
    else
        img="${1:-$(current_wallpaper)}"
        [ -n "$img" ] && [ -f "$img" ] || die "couldn't find your current wallpaper"
        # --source-color-index 0: pick the main color without asking (matugen 4
        # refuses to run without a terminal otherwise)
        matugen image "$img" -t "scheme-$style" --source-color-index 0 -q \
          || matugen image "$img" -t "scheme-$style" -q || die "couldn't make colors from your wallpaper"
    fi
    [ -f "$MATUGEN_RELOAD" ] && (bash "$MATUGEN_RELOAD" >/dev/null 2>&1 &)
    return 0
}

cmd_theme() {
    need_dir
    local sub="${1:-get}"; shift || true
    case "$sub" in
        get) jq -c --argjson d "$THEME_DEFAULTS" '$d + (.ui.theme // {})' "$JSON" ;;
        mode)
            case "${1:-}" in wallpaper|accent) ;; *) die "usage: sakura theme mode wallpaper|accent" ;; esac
            json_edit --arg m "$1" '.ui.theme.mode = $m'; theme_apply; echo "colors updated" ;;
        accent)
            [[ "${1:-}" =~ ^#[0-9a-fA-F]{6}$ ]] || die "use a hex color like #f5c2e7"
            json_edit --arg a "${1,,}" '.ui.theme.accent = $a | .ui.theme.mode = "accent"'; theme_apply; echo "colors updated" ;;
        style)
            case "${1:-}" in tonal-spot|vibrant|expressive|rainbow|monochrome|fidelity|fruit-salad|neutral|content) ;;
                *) die "styles: tonal-spot vibrant expressive rainbow monochrome fidelity fruit-salad neutral content" ;; esac
            json_edit --arg s "$1" '.ui.theme.style = $s'; theme_apply; echo "colors updated" ;;
        wallpaper) theme_apply "${1:-}" ;;     # the wallpaper picker calls this
        apply)     theme_apply ;;
        *) die "theme: get | mode wallpaper|accent | accent <#hex> | style <name> | apply" ;;
    esac
}

# ---- desktop settings the bar + popups read live (~/.config/hypr/settings.json)
UI_DEFAULTS='{"uiScale":1,"workspaceCount":8,"bar":{"showMedia":true,"showVpn":true,"showCrypto":true,"clock24h":false,"clockSeconds":true,"coins":3}}'

cmd_ui() {
    local sub="${1:-get}"; shift || true
    case "$sub" in
        get)
            local cur='{}'; [ -f "$HYPR_SETTINGS" ] && cur=$(jq -c . "$HYPR_SETTINGS" 2>/dev/null || echo '{}')
            jq -nc --argjson d "$UI_DEFAULTS" --argjson c "$cur" \
                '{uiScale: ($c.uiScale // $d.uiScale), workspaceCount: ($c.workspaceCount // $d.workspaceCount),
                  wallpaperDir: ($c.wallpaperDir // ""), bar: ($d.bar + ($c.bar // {}))}'
            ;;
        set)
            [ $# -eq 2 ] || die "usage: sakura ui set <setting> <value>"
            local v
            case "$1" in
                uiScale) [[ "$2" =~ ^[0-9]*\.?[0-9]+$ ]] && awk -v x="$2" 'BEGIN{exit !(x>=0.6 && x<=1.6)}' || die "uiScale: 0.6-1.6"; v="$2" ;;
                workspaceCount) int_in "$2" 1 10 || die "workspaceCount: 1-10"; v="$2" ;;
                bar.coins) int_in "$2" 0 6 || die "bar.coins: 0-6"; v="$2" ;;
                bar.showMedia|bar.showVpn|bar.showCrypto|bar.clock24h|bar.clockSeconds)
                    case "$2" in true|false) v="$2" ;; *) die "$1: true or false" ;; esac ;;
                *) die "unknown ui setting '$1'" ;;
            esac
            mkdir -p "$(dirname "$HYPR_SETTINGS")"
            [ -f "$HYPR_SETTINGS" ] || echo '{}' > "$HYPR_SETTINGS"
            local tmp; tmp=$(mktemp "$HYPR_SETTINGS.XXXXXX")
            if jq --arg k "$1" --argjson v "$v" 'setpath($k | split("."); $v)' "$HYPR_SETTINGS" > "$tmp" && jq -e . "$tmp" >/dev/null; then
                mv "$tmp" "$HYPR_SETTINGS"; echo "applied"
            else rm -f "$tmp"; die "couldn't save it"; fi
            ;;
        *) die "ui: get | set <setting> <value>" ;;
    esac
}

# ---- markets: currency + price alerts (sakura.json .markets) -----------------
cmd_markets() {
    need_dir
    local sub="${1:-get}"; shift || true
    case "$sub" in
        get) jq -c '{currency: (.markets.currency // "usd"), alerts: (.markets.alerts // [])}' "$JSON" ;;
        currency)
            case "${1:-}" in usd|eur|gbp|cad|aud|jpy|chf|inr) ;; *) die "currencies: usd eur gbp cad aud jpy chf inr" ;; esac
            json_edit --arg c "$1" '.markets.currency = $c'
            rm -f "$CRYPTO_CACHE/coins.json" "$CRYPTO_CACHE/global.json"; echo "currency set to $1" ;;
        alert-add)
            # alert-add <coin> above|below <price>   |   alert-add <coin> move <percent>
            [ $# -eq 3 ] || die "usage: sakura markets alert-add <coin> above|below|move <number>"
            valid_name "$1" || die "bad coin id"
            case "$2" in above|below|move) ;; *) die "alert type: above, below or move" ;; esac
            [[ "$3" =~ ^[0-9]*\.?[0-9]+$ ]] || die "that's not a number"
            json_edit --arg c "$1" --arg t "$2" --argjson v "$3" --arg id "$(date +%s%N | cut -c1-13)" \
                '.markets.alerts = ((.markets.alerts // []) + [{id: $id, coin: $c, type: $t, value: $v}])'
            echo "alert added" ;;
        alert-remove)
            [ $# -eq 1 ] || die "usage: sakura markets alert-remove <id>"
            json_edit --arg id "$1" '.markets.alerts = ((.markets.alerts // []) | map(select(.id != $id)))'
            echo "alert removed" ;;
        alerts-check)
            # Called by the bar's price fetcher. Fires each alert once, re-arms when the price moves back.
            local coins="$CRYPTO_CACHE/coins.json" state="$CRYPTO_CACHE/alerts-state.json" out
            [ -s "$coins" ] || return 0
            [ -s "$state" ] || echo '{}' > "$state"
            out=$(jq -c --slurpfile c "$coins" --slurpfile st "$state" '
                ($c[0] | map({key: .id, value: .}) | from_entries) as $px |
                [(.markets.alerts // [])[] | . as $a | $px[$a.coin] as $p | select($p != null) |
                  {a: $a, p: $p, hit: (if $a.type == "above" then $p.price >= $a.value
                                      elif $a.type == "below" then $p.price <= $a.value
                                      else (($p.ch1h // 0) | fabs) >= $a.value end)}] as $r |
                { fire: [$r[] | select(.hit and ($st[0][.a.id] | not))],
                  state: ([$r[] | select(.hit) | {key: .a.id, value: true}] | from_entries) }' "$JSON") || return 0
            jq -c '.state' <<<"$out" > "$state"
            jq -r '.fire[] | [.p.symbol, .a.type, (.a.value|tostring), (.p.price|tostring), ((.p.ch1h // 0) * 100 | round / 100 | tostring)] | @tsv' <<<"$out" \
              | while IFS=$'\t' read -r sym typ val price ch; do
                    case "$typ" in
                        above) notify "$sym is above $val" "Now $price" ;;
                        below) notify -u critical "$sym is below $val" "Now $price" ;;
                        move)  notify "$sym moved ${ch}% in the last hour" "Now $price" ;;
                    esac
                done
            ;;
        *) die "markets: get | currency <code> | alert-add <coin> <type> <n> | alert-remove <id>" ;;
    esac
}

# ---- opening the settings app ------------------------------------------------
cmd_open() { bash "$QS_MANAGER" open sakura "${1:-home}"; }

# First login: show the Home page once, like a welcome screen.
cmd_welcome() {
    [ -f "$PROFILE_DIR/welcomed" ] && return 0
    mkdir -p "$PROFILE_DIR" && touch "$PROFILE_DIR/welcomed"
    sleep 4
    cmd_open home
}

cmd_help() {
    cat <<'H'
sakura — Sakura control

  sakura get [.path]              show settings (all, or one part like .apps)
  sakura set <.path> <json>       change a setting

  sakura apps list                apps you've added
  sakura apps search <words>      search nixpkgs
  sakura apps add <pkg>           add an app (then rebuild)
  sakura apps remove <pkg>        remove an app (then rebuild)

  sakura coins list|search|add|remove|move   crypto watchlist (CoinGecko ids)
  sakura markets currency|alert-add|alert-remove

  sakura look get|set|reset       gaps, borders, rounding, blur, animations
  sakura theme mode|accent|style  colors from wallpaper or a color you pick
  sakura ui get|set               bar modules, clock, workspaces, UI scale

  sakura rebuild [switch|boot|test|dry]   apply changes safely
  sakura rebuild-status           last rebuild result (JSON)
  sakura log [lines]              last rebuild/rollback log
  sakura rollback                 go back to the previous system
  sakura generations              list system versions (JSON)

  sakura update                   update everything, rebuild (undoes itself if it fails)

  sakura save [message]           commit + push your config to GitHub
  sakura status                   system info + unapplied changes (JSON)

  sakura secrets list             stored keys (names only, never values)
  sakura secrets set <name>       store a key (value from stdin)
  sakura secrets import-vpn <f>   import a WireGuard .conf (Proton, Mullvad…)
  sakura secrets remove <name>
  sakura vpn-scan [folder]        find WireGuard .conf files in Downloads

  sakura net get                  network & privacy settings + live status (JSON)
  sakura net vpn use <profile>    pick which imported VPN profile the bar button uses
  sakura net vpn connect|disconnect
  sakura net vpn autoconnect|killswitch on|off
  sakura net dns <mode>           auto | cloudflare | quad9 | mullvad | adblock | nextdns
  sakura net nextdns-id <id>      save your NextDNS ID (kept secret) and switch to it
  sakura net tor|tailscale on|off
  sakura net mac preserve|stable|random   Wi-Fi MAC address privacy (needs Apply)

  sakura sysinfo | specs          hardware + software info (JSON | text)
  sakura profile get|set|avatar   your profile (stored privately, never in git)
  sakura open [page]              open settings (home, profile, appearance, bar, apps,
                                  markets, network, keys, system)
  sakura version
H
}

case "${1:-help}" in
    get)            shift; cmd_get "$@" ;;
    set)            shift; cmd_set "$@" ;;
    apps)           shift; cmd_apps "$@" ;;
    coins)          shift; cmd_coins "$@" ;;
    rebuild)        shift; cmd_rebuild "$@" ;;
    rebuild-status) cmd_rebuild_status ;;
    log)            shift; cmd_log "$@" ;;
    rollback)       cmd_rollback ;;
    update)         cmd_update ;;
    sysinfo)        cmd_sysinfo ;;
    look)           shift; cmd_look "$@" ;;
    theme)          shift; cmd_theme "$@" ;;
    ui)             shift; cmd_ui "$@" ;;
    markets)        shift; cmd_markets "$@" ;;
    specs)          cmd_specs ;;
    profile)        shift; cmd_profile "$@" ;;
    open)           shift; cmd_open "$@" ;;
    welcome)        cmd_welcome ;;
    version|-v|--version) echo "sakura $SAKURA_VERSION" ;;
    generations)    cmd_generations ;;
    save)           shift; cmd_save "$@" ;;
    status)         cmd_status ;;
    secrets)        shift; cmd_secrets "$@" ;;
    vpn-scan)       shift; cmd_vpn_scan "$@" ;;
    net)            shift; cmd_net "$@" ;;
    can-sudo)       can_sudo && echo yes || echo no ;;
    path)           need_dir; echo "$DIR" ;;
    help|-h|--help) cmd_help ;;
    *)              die "unknown command '$1' (try: sakura help)" ;;
esac
