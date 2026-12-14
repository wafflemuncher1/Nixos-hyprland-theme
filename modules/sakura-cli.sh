#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════╗
# ║  sakura — the Sakura control command                             ║
# ║  The settings app calls this; you can also use it in a terminal. ║
# ║  Run `sakura help` for everything it can do.                     ║
# ╚══════════════════════════════════════════════════════════════════╝

set -uo pipefail

SAKURA_VERSION="0.6.0"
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
RUNTIME_KEYS='["coins","ui","markets","version","shortcuts","input","startup","display"]'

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
        catalog)  # the App Library: hand-picked apps by category, marked if you have them
            local cat="$DIR/config/sessions/hyprland/scripts/quickshell/sakura/assets/app-catalog.json"
            [ -f "$cat" ] || die "app catalog not found"
            jq -c --argjson mine "$(jq -c '.apps // []' "$JSON")" \
                '.apps |= map(. + {added: (.attr as $a | $mine | index($a) != null)})' "$cat"
            ;;
        *) die "apps: list | search <words> | add <pkg> | remove <pkg> | catalog" ;;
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
# Returns 0 on success, 100 when the new system IS active but some background
# services failed to start (nixos-rebuild calls that a failure, but your
# changes did apply), anything else when nothing changed.
rebuild_core() {  # mode host
    local args=("$1" --flake "$DIR#$2") before rc
    [ "$1" != "dry-build" ] && args+=(--sudo)
    before=$(readlink -f /run/current-system)
    nixos-rebuild "${args[@]}" >> "$REBUILD_LOG" 2>&1; rc=$?
    if [ $rc -ne 0 ] && [ "$1" != "dry-build" ] && [ "$(readlink -f /run/current-system)" != "$before" ]; then
        return 100
    fi
    return $rc
}
failed_units() {  # "libvirtd, foo" from the last log
    grep -o 'the following units failed: .*' "$REBUILD_LOG" | tail -n1 | sed 's/the following units failed: //; s/\.service//g'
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
    if [ $rc -eq 100 ]; then
        local bad; bad=$(failed_units)
        echo "==> updated ✓  (but these didn't start: ${bad:-some services})" >> "$REBUILD_LOG"
        write_state success "Updated, but ${bad:-a service} didn't start" "update"
        notify "Update finished" "Heads up: ${bad:-a background service} didn't start."
        return 0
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

    if [ $rc -eq 100 ]; then
        local bad; bad=$(failed_units)
        echo "==> applied ✓  (but these didn't start: ${bad:-some services})" >> "$REBUILD_LOG"
        write_state success "Applied, but ${bad:-a service} didn't start" "$mode"
        notify "Changes applied" "Heads up: ${bad:-a background service} didn't start."
        return 0
    fi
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

# ---- clean up: delete old system versions and unused downloads --------------
# Keeps the current system and anything from the last N days (default 14),
# so you can still roll back to recent versions.
cmd_clean() {
    if [ "${1:-}" = info ]; then
        df -B1 --output=avail,size /nix 2>/dev/null | tail -n1 | awk '{printf "{\"free\":%s,\"total\":%s}\n", $1, $2}'
        return
    fi
    local days="${1:-14}"
    int_in "$days" 1 365 || die "usage: sakura clean [days to keep, 1-365]"
    exec 9>"$LOCK"
    flock -n 9 || die "a rebuild is running, wait for it to finish"
    if ! can_sudo && [ ! -t 0 ]; then
        write_state needs-password "Needs your password" "clean"
        die "this needs your password, run 'sakura clean' in a terminal"
    fi
    : > "$REBUILD_LOG"
    write_state running "Cleaning up…" "clean"
    local before after rc freed
    before=$(df -B1 --output=avail /nix | tail -n1 | tr -d ' ')
    (
        echo "==> deleting system versions older than $days days (the current one always stays)"
        asroot nix-collect-garbage --delete-older-than "${days}d" || exit $?
        echo "==> deleting your own old app versions"
        nix-collect-garbage --delete-older-than "${days}d"
        echo "==> tidying the boot menu"
        asroot /run/current-system/bin/switch-to-configuration boot
    ) >> "$REBUILD_LOG" 2>&1; rc=$?
    after=$(df -B1 --output=avail /nix | tail -n1 | tr -d ' ')
    freed=$(( after > before ? after - before : 0 ))
    freed=$(numfmt --to=iec --suffix=B "$freed" 2>/dev/null || echo "${freed} bytes")
    if [ $rc -eq 0 ]; then
        echo "==> done ✓  freed $freed" >> "$REBUILD_LOG"
        write_state success "Cleaned up, freed $freed" "clean"
        notify "Cleaned up" "Freed $freed."
    else
        echo "==> FAILED (exit $rc), freed $freed so far" >> "$REBUILD_LOG"
        write_state failed "Clean up didn't finish" "clean"
    fi
    return $rc
}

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
            # (network & power apply instantly too, except the Wi-Fi MAC mode and the lid)
            def norm: delpaths([$rt[] | [.]]) | .network = {mac: (.network.mac // "preserve")}
                      | del(.power) | .phone = {enable: (.phone.enable // false)};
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

# ---- keys: keyboard shortcuts -----------------------------------------------
# Built-in shortcuts live in config/sessions/hyprland/config/keybindings.conf
# (never edited by Sakura). Your changes are kept in sakura.json → shortcuts
# and written to ~/.config/hypr/sakura-keys.conf, which Hyprland loads last:
# "off" entries become `unbind` lines, "add" entries become new binds.
KEYS_CONF="$HOME/.config/hypr/sakura-keys.conf"
KEYS_BUILTIN() { echo "$DIR/config/sessions/hyprland/config/keybindings.conf"; }

# parse keybindings.conf -> JSON array of {type,mods,key,dispatcher,arg,group,id,label,keyLabel}
keys_builtin_json() {
    local f; f=$(KEYS_BUILTIN)
    [ -f "$f" ] || { echo '[]'; return; }
    awk '
        function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
        /^#[ \t]*─/ { g=$0; gsub(/─/, "", g); sub(/^#/, "", g); g=trim(g); next }
        /^[ \t]*bind[a-z]*[ \t]*=/ {
            t=$0; sub(/=.*/, "", t); t=trim(t)
            r=$0; sub(/^[^=]*=/, "", r)
            n=split(r, p, ",")
            arg=""; for (i=4; i<=n; i++) arg = arg (i>4 ? "," : "") p[i]
            printf "%s\t%s\t%s\t%s\t%s\t%s\n", t, trim(p[1]), trim(p[2]), trim(p[3]), trim(arg), g
        }' "$f" | jq -Rsc "$KEYS_JQ_DEFS"'
        [ split("\n")[] | select(length > 0) | split("\t")
          | {type: .[0], mods: (.[1] | normmods), key: .[2], dispatcher: .[3], arg: .[4], group: .[5]}
          | . + {id: ((.mods) + "+" + (.key | ascii_upcase) + (if .type == "bindc" then "+CLICK" else "" end))}
          | . + {label: bindlabel, keyLabel: (.key | keylabel)}
          | if .type == "bindm" then .keyLabel |= sub(" click$"; " drag") else . end ]'
}

KEYS_JQ_DEFS='
def normmods: gsub("\\$mainMod"; "SUPER") | ascii_upcase | gsub("CONTROL"; "CTRL") | gsub("_"; " ")
    | [splits("[ ]+") | select(length > 0)] as $m
    | [("SUPER","CTRL","ALT","SHIFT") | select(. as $x | $m | index($x))] | join(" ");
def keylabel: ascii_downcase as $l |
    ({"mouse:272":"Left click","mouse:273":"Right click","mouse:274":"Middle click","return":"Enter","enter":"Enter",
      "space":"Space","print":"PrtSc","xf86audiomute":"Mute key","xf86audiolowervolume":"Volume down key",
      "xf86audioraisevolume":"Volume up key","xf86audiomicmute":"Mic mute key","xf86audioplay":"Play key",
      "xf86audiopause":"Pause key","xf86audionext":"Next key","xf86audioprev":"Previous key",
      "xf86monbrightnessup":"Brightness up key","xf86monbrightnessdown":"Brightness down key",
      "xf86poweroff":"Power button","left":"←","right":"→","up":"↑","down":"↓"})[$l]
    // (if length == 1 then ascii_upcase
        elif ($l | startswith("xf86")) then (.[4:] | gsub("(?<a>[a-z])(?<b>[A-Z])"; "\(.a) \(.b)"))
        else gsub("_"; " ") end);
def nice: ({music:"music player",battery:"battery",wallpaper:"wallpaper picker",markets:"markets",network:"network",
           focustime:"focus timer",volume:"volume mixer",clipboard:"clipboard history",monitors:"screen arrangement",
           sakura:"Sakura settings",vpn:"VPN"})[ascii_downcase] // .;
def dir: ({l:"left",r:"right",u:"up",d:"down"})[.] // .;
def bindlabel:
  if .dispatcher == "exec" then .arg as $a |
    if ($a | test("qs_manager\\.sh (toggle|open) \\w+")) then "Open " + ($a | capture("(toggle|open) (?<w>\\w+)").w | nice)
    elif ($a | test("qs_manager\\.sh \\d+ move")) then "Move window to workspace " + ($a | capture("sh (?<n>\\d+) move").n)
    elif ($a | test("qs_manager\\.sh \\d+")) then "Go to workspace " + ($a | capture("sh (?<n>\\d+)").n)
    elif ($a | test("lock\\.sh")) then "Lock screen"
    elif ($a | test("screenshot\\.sh")) then "Screenshot " + (if ($a | test("--full")) then "whole screen" else "an area" end) + (if ($a | test("--edit")) then " and edit" else "" end)
    elif ($a | test("brightness lower")) then "Brightness down"
    elif ($a | test("brightness raise")) then "Brightness up"
    elif ($a | test("output-volume lower")) then "Volume down"
    elif ($a | test("output-volume raise")) then "Volume up"
    elif ($a | test("output-volume mute")) then "Mute sound"
    elif ($a | test("input-volume mute")) then "Mute microphone"
    elif ($a | test("caps-lock")) then "Caps Lock popup"
    elif ($a | test("playerctl play-pause")) then "Play / pause music"
    elif ($a | test("reload\\.sh")) then "Reload the desktop"
    elif ($a | test("sakura game")) then "Gaming Mode on/off"
    elif ($a | test("wofi|rofi")) then "App launcher"
    elif ($a | test("killactive")) then "Close window"
    elif ($a | test("sakura window minimize")) then "Minimize window"
    elif ($a | test("sakura tasks open")) then "Task Manager"
    elif ($a | test("sakura window menu")) then "Window menu"
    elif ($a | test("sakura window click")) then "Double-click to maximize"
    else "Open " + ($a | split(" ")[0] | split("/")[-1]) end
  elif .dispatcher == "killactive" then "Close window"
  elif .dispatcher == "togglefloating" then "Float / tile window"
  elif .dispatcher == "fullscreen" then "Fullscreen"
  elif .dispatcher == "movefocus" then "Focus window " + (.arg | dir)
  elif .dispatcher == "movewindow" then (if .type == "bindm" then "Drag to move window" else "Move window " + (.arg | dir) end)
  elif .dispatcher == "resizewindow" then "Drag to resize window"
  elif .dispatcher == "resizeactive" then "Make window " + (if (.arg | test("^-\\d")) then "narrower" elif (.arg | test("^\\d+ 0")) then "wider" elif (.arg | test("-\\d+$")) then "shorter" else "taller" end)
  elif .dispatcher == "workspace" then "Go to workspace " + .arg
  elif .dispatcher == "movetoworkspace" then "Move window to workspace " + .arg
  else .dispatcher + (if .arg != "" then " " + .arg else "" end) end;
'

keys_state() { jq -c '.shortcuts // {add: [], off: []} | {add: (.add // []), off: (.off // [])}' "$JSON"; }

keys_list_json() {
    jq -nc --argjson b "$(keys_builtin_json)" --argjson s "$(keys_state)" "$KEYS_JQ_DEFS"'
        ($s.add | map(. + {id: (.mods + "+" + (.key | ascii_upcase)), keyLabel: (.key | keylabel),
                           label: (.label // bindlabel), custom: true})) as $adds |
        [ $b[] | . as $x |
          if ($s.off | index($x.id)) then
              ([$adds[] | select(.from == $x.id)] | first) as $m |
              if $m then $x + {mods: $m.mods, key: $m.key, keyLabel: $m.keyLabel, id: $m.id, changed: true, from: $x.id}
              else $x + {off: true} end
          else $x end ]
        + [ $adds[] | select(.from == null) ]'
}

valid_mods() { local m; for m in $1; do [[ "$m" =~ ^(SUPER|SHIFT|CTRL|ALT)$ ]] || return 1; done; }
valid_key()  { [[ "$1" =~ ^([A-Za-z0-9_]{1,24}|mouse:27[2-4])$ ]]; }
norm_mods()  { jq -rn --arg m "$1" "$KEYS_JQ_DEFS"'$m | normmods'; }

keys_write_conf() {
    mkdir -p "$(dirname "$KEYS_CONF")"
    # unbind with the exact key name the built-in file uses
    keys_state | jq -r --argjson b "$(keys_builtin_json)" '
        "# Made by Sakura settings (Keyboard & Input). Change it there, not here.",
        (.off[] as $id | ([$b[] | select(.id == $id)] | first) as $x
            | if $x then "unbind = \($x.mods), \($x.key)"
              else ($id | split("+") | "unbind = \(.[:-1] | join("+")), \(.[-1])") end),
        (.add[] | "\(.type // "bind") = \(.mods), \(.key), \(.dispatcher)" + (if (.arg // "") != "" then ", " + (.arg | gsub("#"; "##")) else "," end))
    ' > "$KEYS_CONF.tmp" && mv "$KEYS_CONF.tmp" "$KEYS_CONF"
}

hypr_reload() { command -v hyprctl >/dev/null && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl reload >/dev/null 2>&1; true; }

# turn off whatever currently uses combo $1 (a built-in gets "off", a custom one is removed)
keys_free_combo() {
    local id="$1" taken
    taken=$(keys_list_json | jq -c --arg id "$id" '[.[] | select(.id == $id and (.off | not))] | first // empty')
    [ -n "$taken" ] || return 0
    echo "replaced: $(jq -r '.label' <<<"$taken")"
    if [ "$(jq -r '.custom // false' <<<"$taken")" = true ]; then
        json_edit --arg id "$id" '.shortcuts.add |= map(select((.mods + "+" + (.key | ascii_upcase)) != $id))'
    elif [ "$(jq -r '.changed // false' <<<"$taken")" = true ]; then
        json_edit --arg f "$(jq -r '.from' <<<"$taken")" '.shortcuts.add |= map(select(.from != $f))'
    else
        json_edit --arg id "$id" '.shortcuts.off = (((.shortcuts.off // []) + [$id]) | unique)'
    fi
}

cmd_keys() {
    need_dir
    local sub="${1:-list}"; shift || true
    case "$sub" in
        list) keys_list_json ;;
        add)
            [ $# -ge 3 ] || die 'usage: sakura keys add "<mods>" <key> <command>'
            local mods key cmd id
            mods=$(norm_mods "$1"); key="$2"; shift 2; cmd="$*"
            valid_mods "$mods" || die "modifiers: SUPER, SHIFT, CTRL, ALT"
            valid_key "$key" || die "that key name isn't valid"
            [ -n "$cmd" ] && [ ${#cmd} -le 300 ] && [[ "$cmd" != *$'\n'* ]] || die "give a command (one line)"
            id="$mods+${key^^}"
            keys_free_combo "$id"
            json_edit --arg m "$mods" --arg k "$key" --arg c "$cmd" \
                '.shortcuts.add = ((.shortcuts.add // []) + [{type: "bind", mods: $m, key: $k, dispatcher: "exec", arg: $c}])'
            keys_write_conf; hypr_reload; echo "added $id"
            ;;
        set)  # change the keys of a shortcut
            [ $# -eq 3 ] || die 'usage: sakura keys set <id> "<mods>" <key>'
            local cur mods key id
            cur=$(keys_list_json | jq -c --arg id "$1" '[.[] | select(.id == $id or .from == $id)] | first // empty')
            [ -n "$cur" ] || die "no shortcut '$1'"
            mods=$(norm_mods "$2"); key="$3"
            valid_mods "$mods" || die "modifiers: SUPER, SHIFT, CTRL, ALT"
            valid_key "$key" || die "that key name isn't valid"
            id="$mods+${key^^}"
            [ "$id" = "$(jq -r .id <<<"$cur")" ] && { echo "unchanged"; return 0; }
            keys_free_combo "$id"
            if [ "$(jq -r '.custom // false' <<<"$cur")" = true ]; then
                json_edit --arg old "$(jq -r .id <<<"$cur")" --arg m "$mods" --arg k "$key" \
                    '.shortcuts.add |= map(if (.mods + "+" + (.key | ascii_upcase)) == $old then .mods = $m | .key = $k else . end)'
            else
                local from; from=$(jq -r '.from // .id' <<<"$cur")
                json_edit --arg f "$from" --arg m "$mods" --arg k "$key" --argjson c "$cur" '
                    .shortcuts.off = (((.shortcuts.off // []) + [$f]) | unique)
                    | .shortcuts.add = ([(.shortcuts.add // [])[] | select(.from != $f)]
                        + [{type: $c.type, mods: $m, key: $k, dispatcher: $c.dispatcher, arg: $c.arg, label: $c.label, from: $f}])'
            fi
            keys_write_conf; hypr_reload; echo "now $id"
            ;;
        off|on|remove|reset-one)
            [ $# -eq 1 ] || die "usage: sakura keys $sub <id>"
            local cur; cur=$(keys_list_json | jq -c --arg id "$1" '[.[] | select(.id == $id or .from == $id)] | first // empty')
            [ -n "$cur" ] || die "no shortcut '$1'"
            if [ "$(jq -r '.custom // false' <<<"$cur")" = true ]; then
                [ "$sub" = on ] && { echo "already on"; return 0; }
                json_edit --arg id "$(jq -r .id <<<"$cur")" '.shortcuts.add |= map(select((.mods + "+" + (.key | ascii_upcase)) != $id))'
            else
                local from; from=$(jq -r '.from // .id' <<<"$cur")
                case "$sub" in
                    off) json_edit --arg f "$from" '.shortcuts.off = (((.shortcuts.off // []) + [$f]) | unique) | .shortcuts.add = [(.shortcuts.add // [])[] | select(.from != $f)]' ;;
                    *)   json_edit --arg f "$from" '.shortcuts.off = [(.shortcuts.off // [])[] | select(. != $f)] | .shortcuts.add = [(.shortcuts.add // [])[] | select(.from != $f)]' ;;
                esac
            fi
            keys_write_conf; hypr_reload; echo "done"
            ;;
        reset) json_edit 'del(.shortcuts)'; keys_write_conf; hypr_reload; echo "all shortcuts back to default" ;;
        apply) keys_write_conf ;;
        *) die 'keys: list | add "<mods>" <key> <command> | set <id> "<mods>" <key> | off|on|remove <id> | reset' ;;
    esac
}

# ---- input: keyboard layouts, typing, mouse & touchpad ----------------------
INPUT_CONF="$HOME/.config/hypr/sakura-input.conf"
XKB_RULES="@XKB_RULES@"
INPUT_DEFAULTS='{"layouts":"us","switch":"alt_shift","repeat_rate":25,"repeat_delay":600,"sensitivity":0,"accel":true,"natural_scroll":false,"tap_to_click":true,"dwt":true,"scroll_factor":100,"mouse_natural":false}'

input_live() {  # what Hyprland is using right now (for settings you haven't changed)
    command -v hyprctl >/dev/null && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || { echo '{}'; return; }
    opt() { hyprctl getoption "$1" -j 2>/dev/null || echo '{}'; }
    jq -nc --argjson lay "$(opt input:kb_layout)" --argjson opt "$(opt input:kb_options)" \
        --argjson rr "$(opt input:repeat_rate)" --argjson rd "$(opt input:repeat_delay)" \
        --argjson sen "$(opt input:sensitivity)" --argjson acc "$(opt input:accel_profile)" \
        --argjson ns "$(opt input:touchpad:natural_scroll)" --argjson tap "$(opt input:touchpad:tap-to-click)" \
        --argjson dwt "$(opt input:touchpad:disable_while_typing)" --argjson sf "$(opt input:touchpad:scroll_factor)" \
        --argjson mn "$(opt input:natural_scroll)" '
        def s: .str // empty; def i: .int // empty; def f: .float // empty;
        {} + (if ($lay | s) then {layouts: ($lay.str | gsub(" "; ""))} else {} end)
           + (if ($opt | has("str")) then {switch: ($opt.str |
                if test("alt_shift_toggle") then "alt_shift" elif test("ctrl_shift_toggle") then "ctrl_shift"
                elif test("caps_toggle") then "caps" elif test("win_space_toggle") then "super_space" else "none" end)} else {} end)
           + (if ($rr | i) then {repeat_rate: $rr.int} else {} end)
           + (if ($rd | i) then {repeat_delay: $rd.int} else {} end)
           + (if ($sen | has("float")) then {sensitivity: (($sen.float * 100) | round)} else {} end)
           + (if ($acc | has("str")) then {accel: ($acc.str != "flat")} else {} end)
           + (if ($ns | has("int")) then {natural_scroll: ($ns.int == 1)} else {} end)
           + (if ($tap | has("int")) then {tap_to_click: ($tap.int == 1)} else {} end)
           + (if ($dwt | has("int")) then {dwt: ($dwt.int == 1)} else {} end)
           + (if ($sf | has("float")) then {scroll_factor: (($sf.float * 100) | round)} else {} end)
           + (if ($mn | has("int")) then {mouse_natural: ($mn.int == 1)} else {} end)' 2>/dev/null || echo '{}'
}

input_value() {
    case "$1" in
        layouts)
            set -- "$1" "$(tr 'A-Z' 'a-z' <<<"${2// /}")"
            local l n=0; IFS=',' read -ra l <<<"$2"
            for x in "${l[@]}"; do [[ "$x" =~ ^[a-z]{2,8}$ ]] || die "layouts are short codes like us, de, ru"; n=$((n+1)); done
            [ $n -ge 1 ] && [ $n -le 4 ] || die "pick 1 to 4 layouts"
            jq -nc --arg v "$2" '$v' ;;
        switch) [[ "$2" =~ ^(alt_shift|ctrl_shift|caps|super_space|none)$ ]] || die "switch: alt_shift, ctrl_shift, caps, super_space or none"; echo "\"$2\"" ;;
        repeat_rate)   int_in "$2" 10 80 || die "repeat_rate: 10-80"; echo "$2" ;;
        repeat_delay)  int_in "$2" 150 1000 || die "repeat_delay: 150-1000"; echo "$2" ;;
        sensitivity)   [[ "$2" =~ ^-?[0-9]+$ ]] && [ "$2" -ge -100 ] && [ "$2" -le 100 ] || die "sensitivity: -100 to 100"; echo "$2" ;;
        scroll_factor) int_in "$2" 20 300 || die "scroll_factor: 20-300"; echo "$2" ;;
        accel|natural_scroll|tap_to_click|dwt|mouse_natural)
            case "$2" in true|on|1) echo true ;; false|off|0) echo false ;; *) die "$1: true or false" ;; esac ;;
        *) die "unknown input setting '$1'" ;;
    esac
}

INPUT_JQ='def grp: {alt_shift:"grp:alt_shift_toggle",ctrl_shift:"grp:ctrl_shift_toggle",caps:"grp:caps_toggle",super_space:"grp:win_space_toggle",none:""}[.];
          def b: if . then "true" else "false" end;'

input_write_conf() {
    mkdir -p "$(dirname "$INPUT_CONF")"
    jq -r "$INPUT_JQ"'(.input // {}) as $i |
        "# Made by Sakura settings (Keyboard & Input). Change it there, not here.",
        (if ($i | length) > 0 then
            "input {",
            (if $i | has("layouts") then "    kb_layout = \($i.layouts)" else empty end),
            (if $i | has("switch") then "    kb_options = \($i.switch | grp)" else empty end),
            (if $i | has("repeat_rate") then "    repeat_rate = \($i.repeat_rate)" else empty end),
            (if $i | has("repeat_delay") then "    repeat_delay = \($i.repeat_delay)" else empty end),
            (if $i | has("sensitivity") then "    sensitivity = \($i.sensitivity / 100)" else empty end),
            (if $i | has("accel") then "    accel_profile = \(if $i.accel then "adaptive" else "flat" end)" else empty end),
            (if $i | has("mouse_natural") then "    natural_scroll = \($i.mouse_natural | b)" else empty end),
            (if ($i | has("natural_scroll") or has("tap_to_click") or has("dwt") or has("scroll_factor")) then
                "    touchpad {",
                (if $i | has("natural_scroll") then "        natural_scroll = \($i.natural_scroll | b)" else empty end),
                (if $i | has("tap_to_click") then "        tap-to-click = \($i.tap_to_click | b)" else empty end),
                (if $i | has("dwt") then "        disable_while_typing = \($i.dwt | b)" else empty end),
                (if $i | has("scroll_factor") then "        scroll_factor = \($i.scroll_factor / 100)" else empty end),
                "    }" else empty end),
            "}" else empty end)' "$JSON" > "$INPUT_CONF.tmp" && mv "$INPUT_CONF.tmp" "$INPUT_CONF"
}

input_apply_live() {
    command -v hyprctl >/dev/null && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || return 0
    local batch
    batch=$(jq -r "$INPUT_JQ"'(.input // {}) as $i | [
        (if $i | has("layouts") then "keyword input:kb_layout \($i.layouts)" else empty end),
        (if $i | has("switch") then "keyword input:kb_options \($i.switch | grp)" else empty end),
        (if $i | has("repeat_rate") then "keyword input:repeat_rate \($i.repeat_rate)" else empty end),
        (if $i | has("repeat_delay") then "keyword input:repeat_delay \($i.repeat_delay)" else empty end),
        (if $i | has("sensitivity") then "keyword input:sensitivity \($i.sensitivity / 100)" else empty end),
        (if $i | has("accel") then "keyword input:accel_profile \(if $i.accel then "adaptive" else "flat" end)" else empty end),
        (if $i | has("mouse_natural") then "keyword input:natural_scroll \($i.mouse_natural | b)" else empty end),
        (if $i | has("natural_scroll") then "keyword input:touchpad:natural_scroll \($i.natural_scroll | b)" else empty end),
        (if $i | has("tap_to_click") then "keyword input:touchpad:tap-to-click \($i.tap_to_click | b)" else empty end),
        (if $i | has("dwt") then "keyword input:touchpad:disable_while_typing \($i.dwt | b)" else empty end),
        (if $i | has("scroll_factor") then "keyword input:touchpad:scroll_factor \($i.scroll_factor / 100)" else empty end)
      ] | join(" ; ")' "$JSON")
    [ -n "$batch" ] && hyprctl --batch "$batch" >/dev/null 2>&1
    true
}

input_layouts() {
    local f="$XKB_RULES"
    [ -f "$f" ] || f=/run/current-system/sw/share/X11/xkb/rules/base.lst
    if [ -f "$f" ]; then
        awk '/^! layout/ {on=1; next} /^!/ {on=0} on && NF {c=$1; $1=""; sub(/^ +/, ""); printf "%s\t%s\n", c, $0}' "$f" \
          | jq -Rsc '[split("\n")[] | select(length > 0) | split("\t") | {code: .[0], name: .[1]}] | sort_by(.name)'
    else
        echo '[{"code":"us","name":"English (US)"},{"code":"gb","name":"English (UK)"},{"code":"de","name":"German"},{"code":"fr","name":"French"},{"code":"es","name":"Spanish"},{"code":"ru","name":"Russian"},{"code":"ua","name":"Ukrainian"},{"code":"it","name":"Italian"},{"code":"pt","name":"Portuguese"},{"code":"jp","name":"Japanese"}]'
    fi
}

cmd_input() {
    need_dir
    local sub="${1:-get}"; shift || true
    case "$sub" in
        get) jq -c --argjson d "$INPUT_DEFAULTS" --argjson live "$(input_live)" '$d + $live + (.input // {})' "$JSON" ;;
        set)
            [ $# -eq 2 ] || die "usage: sakura input set <setting> <value>"
            local v; v=$(input_value "$1" "$2") || exit 1
            json_edit --arg k "$1" --argjson v "$v" '.input[$k] = $v'
            input_write_conf; input_apply_live; echo "applied"
            ;;
        layouts) input_layouts ;;
        apply) input_write_conf; input_apply_live ;;
        reset) json_edit 'del(.input)'; input_write_conf; hypr_reload; echo "back to defaults" ;;
        *) die "input: get | set <setting> <value> | layouts | apply | reset" ;;
    esac
}

# ---- startup: apps that open when you log in --------------------------------
STARTUP_CONF="$HOME/.config/hypr/sakura-startup.conf"

startup_write_conf() {
    mkdir -p "$(dirname "$STARTUP_CONF")"
    jq -r '"# Made by Sakura settings (Keyboard & Input → Launch at login). Change it there, not here.",
           ((.startup // [])[] | "exec-once = " + (.cmd | gsub("#"; "##")))' "$JSON" > "$STARTUP_CONF.tmp" \
      && mv "$STARTUP_CONF.tmp" "$STARTUP_CONF"
}

startup_apps() {  # installed apps with a menu entry
    local d f
    {
        IFS=: read -ra dirs <<<"${XDG_DATA_DIRS:-/run/current-system/sw/share}:$HOME/.local/share"
        for d in "${dirs[@]}"; do
            [ -d "$d/applications" ] || continue
            for f in "$d"/applications/*.desktop; do
                [ -f "$f" ] || continue
                awk -F= -v file="$(basename "$f" .desktop)" '
                    /^\[/ { sec = $0; next }
                    sec != "[Desktop Entry]" { next }
                    $1 == "Name" && name == "" { name = substr($0, 6) }
                    $1 == "Exec" && exec == "" { exec = substr($0, 6) }
                    $1 == "Icon" && icon == "" { icon = substr($0, 6) }
                    $1 == "StartupWMClass" && wm == "" { wm = substr($0, 16) }
                    $1 == "NoDisplay" && $2 == "true" { hide = 1 }
                    $1 == "Type" && $2 != "Application" { hide = 1 }
                    END { if (!hide && name != "" && exec != "") printf "%s\t%s\t%s\t%s\t%s\n", file, name, exec, icon, wm }' "$f"
            done
        done
    } | jq -Rsc '[split("\n")[] | select(length > 0) | split("\t")
        | {id: .[0], name: .[1], cmd: (.[2] | gsub(" ?%[a-zA-Z]"; "") | gsub("^\\s+|\\s+$"; "")), icon: .[3], wm: (.[4] // "")}]
        | unique_by(.name) | sort_by(.name | ascii_downcase)'
}

cmd_startup() {
    need_dir
    local sub="${1:-list}"; shift || true
    case "$sub" in
        list) jq -c '.startup // []' "$JSON" ;;
        apps) startup_apps ;;
        add)
            [ $# -ge 1 ] || die "usage: sakura startup add <command> [name]"
            local cmd="$1" name="${2:-}"
            [ -n "$cmd" ] && [ ${#cmd} -le 300 ] && [[ "$cmd" != *$'\n'* ]] || die "give a command (one line)"
            [ -n "$name" ] || name=$(basename "${cmd%% *}")
            json_edit --arg c "$cmd" --arg n "$name" \
                'if ((.startup // []) | map(.cmd) | index($c)) then . else .startup = ((.startup // []) + [{name: $n, cmd: $c}]) end'
            startup_write_conf
            echo "$name will open when you log in"
            ;;
        remove)
            [ $# -eq 1 ] && int_in "$1" 0 99 || die "usage: sakura startup remove <number>"
            json_edit --argjson i "$1" '.startup = ((.startup // []) | del(.[$i]))'
            startup_write_conf; echo "removed"
            ;;
        apply) startup_write_conf ;;
        *) die "startup: list | apps | add <command> [name] | remove <number>" ;;
    esac
}

# ---- cursors ------------------------------------------------------------------
# Any installed XCursor theme, an imported one, or Sakura's own cursor in any
# two colors (shapes from Bibata Modern, GPL-3.0, in config/cursors/sakura).
# The choice lives in sakura.json .ui.cursor and is applied at every login.
CURSOR_DEFAULTS='{"kind":"theme","name":"ArcMidnight-Cursors","size":24,"base":"#ff8fb1","outline":"#ffffff"}'
CURSOR_USER_DIR="$HOME/.local/share/icons"

cursor_dirs() {
    printf '%s\n' "$CURSOR_USER_DIR" "$HOME/.icons" "/etc/profiles/per-user/$USER/share/icons" \
        "$HOME/.nix-profile/share/icons" /run/current-system/sw/share/icons
}
cursor_exists() { local d; while read -r d; do [ -d "$d/$1/cursors" ] && return 0; done < <(cursor_dirs); return 1; }

cursor_apply() {  # name size
    local name="$1" size="$2"
    mkdir -p "$HOME/.config/hypr"
    printf '# Written by Sakura (Settings → Appearance → Cursor). Edits get replaced.\nenv = XCURSOR_THEME,%s\nenv = XCURSOR_SIZE,%s\n' "$name" "$size" \
        > "$HOME/.config/hypr/sakura-cursor.conf"
    command -v hyprctl >/dev/null && hyprctl setcursor "$name" "$size" >/dev/null 2>&1
    if command -v gsettings >/dev/null; then
        gsettings set org.gnome.desktop.interface cursor-theme "$name" 2>/dev/null
        gsettings set org.gnome.desktop.interface cursor-size "$size" 2>/dev/null
    fi
    return 0
}

cursor_build() {  # base outline → prints the new theme's name
    local base="${1,,}" outline="${2,,}" src="$DIR/config/cursors/sakura" name tmp out sizes="24 32 48 64 96"
    [ -f "$src/cursors.json" ] || die "Sakura's cursor shapes are missing ($src)"
    command -v rsvg-convert >/dev/null && command -v xcursorgen >/dev/null \
        || die "making cursors needs rsvg-convert and xcursorgen (update Sakura and Apply first)"
    name="Sakura-Cursors-${base#\#}-${outline#\#}"
    tmp=$(mktemp -d)
    cp -r "$src/svg" "$tmp/svg"
    # placeholders → tokens → colors, so a color that looks like a placeholder can't get swapped twice
    find "$tmp/svg" -name '*.svg' -exec sed -i \
        -e 's/#00ff00/@@B@@/gI; s/#0000ff/@@O@@/gI; s/#ff0000/@@W@@/gI' \
        -e "s/@@B@@/$base/g; s/@@O@@/$outline/g; s/@@W@@/$base/g" {} +
    ( cd "$tmp/svg" && find . -name '*.svg' | sed 's|^\./||' ) | while read -r f; do
        for s in $sizes; do echo "$s $tmp/png/$s/${f%.svg}.png $tmp/svg/$f"; done
    done | xargs -P "$(nproc 2>/dev/null || echo 4)" -L1 bash -c 'mkdir -p "$(dirname "$2")" && rsvg-convert -w "$1" -h "$1" -o "$2" "$3"' _ \
        || { rm -rf "${tmp:?}"; die "couldn't draw the cursors"; }
    out="$tmp/theme/$name"; mkdir -p "$out/cursors"
    local delay n entry cname srcp x y cfg f s i
    delay=$(jq -r '.delay' "$src/cursors.json")
    n=$(jq '.cursors | length' "$src/cursors.json")
    for ((i = 0; i < n; i++)); do
        entry=$(jq -c ".cursors[$i]" "$src/cursors.json")
        cname=$(jq -r .name <<<"$entry"); srcp=$(jq -r .src <<<"$entry")
        x=$(jq -r .x <<<"$entry"); y=$(jq -r .y <<<"$entry")
        cfg="$tmp/$cname.cfg"; : > "$cfg"
        for s in $sizes; do
            local hx=$(( (x * s + 128) / 256 )) hy=$(( (y * s + 128) / 256 ))
            if [[ "$srcp" == */ ]]; then
                for f in $(cd "$tmp/png/$s/$srcp" && ls -1 ./*.png | sed 's|^\./||' | sort); do
                    echo "$s $hx $hy $tmp/png/$s/$srcp$f $delay" >> "$cfg"
                done
            else
                echo "$s $hx $hy $tmp/png/$s/${srcp%.svg}.png" >> "$cfg"
            fi
        done
        xcursorgen "$cfg" "$out/cursors/$cname" || { rm -rf "${tmp:?}"; die "couldn't build the $cname cursor"; }
        jq -r '.links[]' <<<"$entry" | while read -r l; do ln -sf "$cname" "$out/cursors/$l"; done
    done
    printf '[Icon Theme]\nName=%s\nComment=Sakura cursor (%s / %s), shapes from Bibata Modern\n' "$name" "$base" "$outline" > "$out/index.theme"
    mkdir -p "$CURSOR_USER_DIR"
    # keep only the newest Sakura cursor around
    find "$CURSOR_USER_DIR" -maxdepth 1 -name 'Sakura-Cursors-*' ! -name "$name" -exec rm -rf {} + 2>/dev/null
    rm -rf "${CURSOR_USER_DIR:?}/${name:?}"; mv "$out" "$CURSOR_USER_DIR/$name"
    rm -rf "${tmp:?}"
    echo "$name"
}

cursor_import() {  # archive or folder → prints imported theme names (one per line)
    local src="$1" tmp found=0 c dir name
    [ -e "$src" ] || die "can't find '$src'"
    tmp=$(mktemp -d); mkdir -p "$tmp/x"
    case "${src,,}" in
        *.zip) command -v unzip >/dev/null || die "unzip isn't installed"; unzip -qq "$src" -d "$tmp/x" || die "couldn't open the zip" ;;
        *.tar|*.tar.gz|*.tgz|*.tar.xz|*.txz|*.tar.bz2|*.tar.zst) tar -xf "$src" -C "$tmp/x" --no-same-owner || die "couldn't open the archive" ;;
        *) if [ -d "$src" ]; then cp -r "$src" "$tmp/x/"; else die "use a .zip, .tar.gz, .tar.xz or a folder"; fi ;;
    esac
    mkdir -p "$CURSOR_USER_DIR"
    while read -r c; do
        dir=$(dirname "$c"); name=$(basename "$dir")
        # archives often wrap the theme in dist/ or similar: use its real name
        if [ -f "$dir/index.theme" ] && { [[ "$name" =~ ^(dist|build|src|out|x|theme|themes)$ ]] || [ "$dir" = "$tmp/x" ]; }; then
            name=$(sed -n 's/^Name=//p' "$dir/index.theme" | head -n1)
        fi
        name=$(printf '%s' "$name" | tr -c 'A-Za-z0-9._+-' '-' | sed 's/-*$//; s/^-*//')
        [ -n "$name" ] || continue
        rm -rf "${CURSOR_USER_DIR:?}/${name:?}"; cp -r "$dir" "$CURSOR_USER_DIR/$name"
        [ -f "$CURSOR_USER_DIR/$name/index.theme" ] || printf '[Icon Theme]\nName=%s\n' "$name" > "$CURSOR_USER_DIR/$name/index.theme"
        echo "$name"; found=1
    done < <(find "$tmp/x" -type d -name cursors | sort)
    rm -rf "${tmp:?}"
    [ "$found" = 1 ] || die "no cursor theme in there (looking for a folder with a 'cursors' folder inside)"
}

cmd_cursor() {
    need_dir
    local sub="${1:-get}"; shift || true
    local cur; cur=$(jq -c --argjson d "$CURSOR_DEFAULTS" '$d + (.ui.cursor // {})' "$JSON")
    case "$sub" in
        get) echo "$cur" ;;
        list)
            local d t
            while read -r d; do
                [ -d "$d" ] || continue
                for t in "$d"/*/; do
                    t=${t%/}; [ -d "$t/cursors" ] || continue
                    printf '%s\t%s\n' "$(basename "$t")" "$([ "$d" = "$CURSOR_USER_DIR" ] && echo true || echo false)"
                done
            done < <(cursor_dirs) | sort -u -t$'\t' -k1,1 \
              | jq -Rsc 'split("\n") | map(select(length > 0) | split("\t") | {name: .[0], mine: (.[1] == "true")})
                         | map(select(.name | startswith("Sakura-Cursors-") | not))'
            ;;
        set)
            [ $# -ge 1 ] && [[ "$1" =~ ^[A-Za-z0-9._+-]{1,80}$ ]] || die "usage: sakura cursor set <theme> [size]"
            cursor_exists "$1" || die "no cursor theme called '$1' (see: sakura cursor list)"
            local size; size=${2:-$(jq -r .size <<<"$cur")}
            int_in "$size" 16 96 || die "size: 16-96"
            json_edit --arg n "$1" --argjson s "$size" '.ui.cursor = ((.ui.cursor // {}) + {kind: "theme", name: $n, size: $s})'
            cursor_apply "$1" "$size"; echo "cursor: $1"
            ;;
        size)
            int_in "${1:-}" 16 96 || die "usage: sakura cursor size <16-96>"
            json_edit --argjson s "$1" '.ui.cursor = ((.ui.cursor // {}) + {size: $s})'
            cursor_apply "$(jq -r .name <<<"$cur")" "$1"; echo "cursor size: $1"
            ;;
        color)
            [[ "${1:-}" =~ ^#[0-9a-fA-F]{6}$ ]] || die "usage: sakura cursor color <#fill> [#outline]"
            local outline="${2:-#ffffff}" name size
            [[ "$outline" =~ ^#[0-9a-fA-F]{6}$ ]] || die "outline: a color like #ffffff"
            name=$(cursor_build "$1" "$outline") || exit 1
            size=$(jq -r .size <<<"$cur")
            json_edit --arg n "$name" --arg b "${1,,}" --arg o "${outline,,}" \
                '.ui.cursor = ((.ui.cursor // {}) + {kind: "sakura", name: $n, base: $b, outline: $o})'
            cursor_apply "$name" "$size"; echo "cursor: Sakura ($1 / $outline)"
            ;;
        import)
            [ $# -eq 1 ] || die "usage: sakura cursor import <file.zip|file.tar.gz|folder>"
            cursor_import "$1" | jq -Rsc 'split("\n") | map(select(length > 0))'
            ;;
        remove)
            [ $# -eq 1 ] && [[ "$1" =~ ^[A-Za-z0-9._+-]{1,80}$ ]] || die "usage: sakura cursor remove <theme>"
            [ -d "$CURSOR_USER_DIR/$1/cursors" ] || die "'$1' isn't one you imported"
            [ "$(jq -r .name <<<"$cur")" = "$1" ] && die "that's the cursor you're using; pick another first"
            rm -rf "${CURSOR_USER_DIR:?}/${1:?}"; echo "removed $1"
            ;;
        preview) cat "$DIR/config/cursors/sakura/svg/left_ptr.svg" ;;   # the arrow, for live color previews
        apply)
            # at login: rebuild a Sakura cursor if its files went missing, then use it
            local name size
            name=$(jq -r .name <<<"$cur"); size=$(jq -r .size <<<"$cur")
            if [ "$(jq -r .kind <<<"$cur")" = sakura ] && ! cursor_exists "$name"; then
                name=$(cursor_build "$(jq -r .base <<<"$cur")" "$(jq -r .outline <<<"$cur")") || exit 1
                json_edit --arg n "$name" '.ui.cursor.name = $n'
            fi
            cursor_exists "$name" || return 0
            cursor_apply "$name" "$size"
            ;;
        *) die "cursor: get | list | set <theme> [size] | size <n> | color <#fill> [#outline] | import <file> | remove <theme> | apply" ;;
    esac
}

# ---- styles: one-click looks you can save, share and import ------------------
# A style is a small JSON file: look (gaps, rounding, blur…), theme colors,
# bar and dock settings, and the cursor. Built-in ones live in config/styles,
# yours in ~/.config/sakura/styles. Share one with `sakura style export`.
STYLE_USER_DIR="$HOME/.config/sakura/styles"

style_file() {  # id or path → file
    local f
    if [[ "$1" =~ ^[a-z0-9-]{1,40}$ ]]; then
        for f in "$STYLE_USER_DIR/$1.json" "$DIR/config/styles/$1.json"; do [ -f "$f" ] && { echo "$f"; return; }; done
    fi
    if [ -f "$1" ]; then echo "$1"; return; fi
    die "unknown style '$1' (see: sakura style list)"
}
style_slug() { printf '%s' "$1" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9' '-' | sed 's/--*/-/g; s/^-//; s/-$//' | cut -c1-40; }
style_check() { jq -e '.sakuraStyle == 1 and (.name | type == "string")' "$1" >/dev/null 2>&1 || die "that isn't a Sakura style file"; }

style_apply() {  # file
    local f="$1" k v t warn=""
    style_check "$f"
    # look: every value goes through the same checks as `sakura look set`
    if jq -e '.look | type == "object"' "$f" >/dev/null; then
        local look; look="$LOOK_DEFAULTS"
        while IFS=$'\t' read -r k v; do
            v=$(look_value "$k" "$v") || exit 1
            look=$(jq -c --arg k "$k" --argjson v "$v" '.[$k] = $v' <<<"$look")
        done < <(jq -r '.look | to_entries[] | [.key, (.value | tostring)] | @tsv' "$f")
        json_edit --argjson v "$look" '.ui.look = $v'
        look_write_conf; look_apply_live
    fi
    if jq -e '.theme | type == "object"' "$f" >/dev/null; then
        t=$(jq -c --argjson d "$THEME_DEFAULTS" '$d + (.theme | {mode, accent, style} | with_entries(select(.value != null)))' "$f")
        [[ "$(jq -r .mode <<<"$t")" =~ ^(wallpaper|accent)$ ]] || die "style: theme.mode must be wallpaper or accent"
        [[ "$(jq -r .accent <<<"$t")" =~ ^#[0-9a-fA-F]{6}$ ]] || die "style: theme.accent must be a color like #ff8fb1"
        [[ "$(jq -r .style <<<"$t")" =~ ^(tonal-spot|vibrant|expressive|rainbow|monochrome|fidelity|fruit-salad|neutral|content)$ ]] || die "style: bad theme.style"
        json_edit --argjson v "$t" '.ui.theme = $v'
        theme_apply >/dev/null 2>&1 || warn="colors couldn't update (no wallpaper yet?)"
    fi
    # bar and dock: same checks as `sakura ui set`
    while IFS=$'\t' read -r k v; do
        ( cmd_ui set "$k" "$v" >/dev/null ) || die "style: bad value for $k"
    done < <(jq -r '((.bar // {}) | to_entries[] | ["bar." + .key, (.value | tostring)]),
                    ((.dock // {}) | to_entries[] | ["dock." + .key, (.value | tostring)]) | @tsv' "$f")
    while IFS=$'\t' read -r k v; do
        ( cmd_widgets look "$k" "$v" >/dev/null ) || die "style: bad value for widgets.$k"
    done < <(jq -r '(.widgets // {}) | to_entries[] | select(.key == "textColor" or .key == "accentColor" or .key == "bg") | [.key, (.value | tostring)] | @tsv' "$f")
    if jq -e '.cursor | type == "object"' "$f" >/dev/null; then
        local kind csize; kind=$(jq -r '.cursor.kind // "theme"' "$f"); csize=$(jq -r '.cursor.size // empty' "$f")
        if [ -n "$csize" ]; then ( cmd_cursor size "$csize" >/dev/null ) || true; fi
        if [ "$kind" = sakura ]; then
            ( cmd_cursor color "$(jq -r '.cursor.base // "#ff8fb1"' "$f")" "$(jq -r '.cursor.outline // "#ffffff"' "$f")" >/dev/null ) || warn="cursor couldn't be made"
        elif cursor_exists "$(jq -r '.cursor.name // ""' "$f")"; then
            ( cmd_cursor set "$(jq -r .cursor.name "$f")" >/dev/null ) || true
        else
            warn="this style's cursor ($(jq -r '.cursor.name // "?"' "$f")) isn't installed; import it in Appearance → Cursor"
        fi
    fi
    json_edit --arg n "$(jq -r .name "$f")" '.ui.style = $n'
    echo "applied $(jq -r .name "$f")${warn:+ ($warn)}"
}

cmd_style() {
    need_dir
    local sub="${1:-list}"; shift || true
    case "$sub" in
        list)
            local f
            {
                for f in "$DIR"/config/styles/*.json; do [ -f "$f" ] && jq -c --arg id "$(basename "$f" .json)" '. + {id: $id, builtin: true}' "$f" 2>/dev/null; done
                for f in "$STYLE_USER_DIR"/*.json; do [ -f "$f" ] && jq -c --arg id "$(basename "$f" .json)" 'select(.sakuraStyle == 1) | . + {id: $id, builtin: false}' "$f" 2>/dev/null; done
            } | jq -sc --arg cur "$(jq -r '.ui.style // ""' "$JSON")" 'map(. + {active: (.name == $cur)})'
            ;;
        apply) [ $# -eq 1 ] || die "usage: sakura style apply <name|file>"; style_apply "$(style_file "$1")" ;;
        save)
            [ $# -ge 1 ] && [ -n "$1" ] && [ ${#1} -le 40 ] || die "usage: sakura style save <name> [description]"
            local id; id=$(style_slug "$1"); [ -n "$id" ] || die "pick a name with some letters or numbers"
            [ -f "$DIR/config/styles/$id.json" ] && id="$id-mine"
            mkdir -p "$STYLE_USER_DIR"
            jq -n --arg name "$1" --arg desc "${2:-Saved from my setup}" \
                --argjson look "$(cmd_look get)" --argjson theme "$(cmd_theme get)" \
                --argjson ui "$(cmd_ui get)" --argjson cursor "$(cmd_cursor get)" \
                --argjson wl "$(widgets_json | jq -c '.look // {}')" \
                '{sakuraStyle: 1, name: $name, description: $desc, look: $look, theme: $theme,
                  bar: ($ui.bar | {position, mainColor, accentColor, opacity}),
                  dock: ($ui.dock | {enabled, mode, position, indicators}),
                  widgets: ($wl | {textColor, accentColor, bg} | with_entries(select(.value != null))),
                  cursor: (if $cursor.kind == "sakura" then ($cursor | {kind, base, outline, size})
                           else ($cursor | {kind, name, size}) end)}' \
                > "$STYLE_USER_DIR/$id.json"
            echo "$id"
            ;;
        export)
            [ $# -eq 2 ] || die "usage: sakura style export <name> <file>"
            local f out="$2"; f=$(style_file "$1")
            [[ "$out" == *.json ]] || out="$out.sakura-style.json"
            jq 'del(.id, .builtin)' "$f" > "$out" || die "couldn't write $out"
            echo "$out"
            ;;
        import)
            [ $# -eq 1 ] && [ -f "$1" ] || die "usage: sakura style import <file>"
            [ "$(wc -c < "$1")" -lt 20000 ] || die "that file is too big to be a style"
            style_check "$1"
            local id; id=$(style_slug "$(jq -r .name "$1")"); [ -n "$id" ] || id="imported"
            [ -f "$DIR/config/styles/$id.json" ] && id="$id-imported"
            local base="$id" k=2
            while [ -f "$STYLE_USER_DIR/$id.json" ]; do id="$base-$k"; k=$((k + 1)); done
            mkdir -p "$STYLE_USER_DIR"
            jq 'del(.id, .builtin)' "$1" > "$STYLE_USER_DIR/$id.json"
            echo "$id"
            ;;
        delete)
            [ $# -eq 1 ] && [[ "$1" =~ ^[a-z0-9-]{1,40}$ ]] && [ -f "$STYLE_USER_DIR/$1.json" ] || die "only your own styles can be deleted"
            rm -f "${STYLE_USER_DIR:?}/${1:?}.json"; echo "deleted"
            ;;
        *) die "style: list | apply <name|file> | save <name> [description] | export <name> <file> | import <file> | delete <name>" ;;
    esac
}

# ---- desktop widgets ----------------------------------------------------------
# Layout lives in ~/.config/hypr/settings.json → "widgets" (Widgets.qml watches
# it). Positions are fractions of the screen so they survive resolution changes.
WIDGET_TYPES="clock nowplaying lyrics weather calendar stats notes"
WIDGETS_DEFAULT='{"enabled":true,"editing":false,"look":{},"items":[
  {"id":"clock","type":"clock","x":0.04,"y":0.08,"size":"m","opts":{}},
  {"id":"nowplaying","type":"nowplaying","x":0.04,"y":0.66,"size":"m","opts":{}},
  {"id":"lyrics","type":"lyrics","x":0.62,"y":0.6,"size":"m","opts":{}}]}'

widgets_json() {
    local cur='{}'; [ -f "$HYPR_SETTINGS" ] && cur=$(jq -c . "$HYPR_SETTINGS" 2>/dev/null || echo '{}')
    jq -c --argjson d "$(jq -c . <<<"$WIDGETS_DEFAULT")" '$d + (.widgets // {})' <<<"$cur"
}
widgets_save() {  # jq filter on the widgets object
    local w tmp; w=$(widgets_json | jq -c "$@") || die "couldn't update widgets"
    mkdir -p "$(dirname "$HYPR_SETTINGS")"; [ -f "$HYPR_SETTINGS" ] || echo '{}' > "$HYPR_SETTINGS"
    tmp=$(mktemp "$HYPR_SETTINGS.XXXXXX")
    if jq --argjson w "$w" '.widgets = $w' "$HYPR_SETTINGS" > "$tmp" && jq -e . "$tmp" >/dev/null; then mv "$tmp" "$HYPR_SETTINGS"
    else rm -f "${tmp:?}"; die "couldn't save widgets"; fi
}
widget_id_ok() { [[ "$1" =~ ^[a-z0-9-]{1,40}$ ]] || die "bad widget id"; widgets_json | jq -e --arg i "$1" '.items | any(.id == $i)' >/dev/null || die "no widget '$1'"; }
frac_ok() { [[ "$1" =~ ^(0(\.[0-9]+)?|1(\.0+)?)$ ]]; }

cmd_widgets() {
    local sub="${1:-get}"; shift || true
    case "$sub" in
        get) widgets_json ;;
        types) printf '%s\n' $WIDGET_TYPES | jq -Rsc 'split("\n") | map(select(length > 0))' ;;
        add)
            [[ " $WIDGET_TYPES " == *" ${1:-} "* ]] || die "widget types: $WIDGET_TYPES"
            local id="$1" n=2
            while widgets_json | jq -e --arg i "$id" '.items | any(.id == $i)' >/dev/null; do id="$1-$n"; n=$((n + 1)); done
            widgets_save --arg i "$id" --arg t "$1" '.items += [{id: $i, type: $t, x: 0.38, y: 0.32, size: "m", opts: {}}]'
            echo "$id" ;;
        remove) widget_id_ok "${1:-}"; widgets_save --arg i "$1" '.items |= map(select(.id != $i))'; echo "removed" ;;
        move)
            widget_id_ok "${1:-}"; frac_ok "${2:-}" && frac_ok "${3:-}" || die "usage: sakura widgets move <id> <x 0-1> <y 0-1>"
            widgets_save --arg i "$1" --argjson x "$2" --argjson y "$3" '.items |= map(if .id == $i then .x = $x | .y = $y else . end)' ;;
        size)
            widget_id_ok "${1:-}"; [[ "${2:-}" =~ ^(s|m|l)$ ]] || die "size: s, m or l"
            widgets_save --arg i "$1" --arg s "$2" '.items |= map(if .id == $i then .size = $s else . end)' ;;
        opt)
            widget_id_ok "${1:-}"; [ $# -eq 3 ] || die "usage: sakura widgets opt <id> <setting> <value>"
            local k="$2" v="$3" j
            case "$k" in
                style)   [[ "$v" =~ ^(digital|analog|words)$ ]] || die "style: digital, analog or words"; j="\"$v\"" ;;
                seconds|h24|card) [[ "$v" =~ ^(true|false)$ ]] || die "$k: true or false"; j="$v" ;;
                units)   [[ "$v" =~ ^(c|f)$ ]] || die "units: c or f"; j="\"$v\"" ;;
                city)    [[ "$v" =~ ^[[:alpha:][:space:].,\'-]{0,60}$ ]] || die "city: letters only"; j=$(jq -Rn --arg c "$v" '$c') ;;
                weekStart) [[ "$v" =~ ^(sun|mon)$ ]] || die "weekStart: sun or mon"; j="\"$v\"" ;;
                textColor|accentColor)
                    [[ -z "$v" || "$v" =~ ^#[0-9a-fA-F]{6}$ ]] || die "$k: a color like #ffffff, or empty for the theme"; j="\"${v,,}\"" ;;
                bg) [[ "$v" =~ ^(0|30|55|80|95)$ ]] || die "bg: 0, 30, 55, 80 or 95"; j="$v" ;;
                *) die "unknown widget setting '$k'" ;;
            esac
            widgets_save --arg i "$1" --arg k "$k" --argjson v "$j" '.items |= map(if .id == $i then .opts[$k] = $v else . end)' ;;
        edit)
            case "${1:-toggle}" in
                on) widgets_save '.editing = true' ;;
                off) widgets_save '.editing = false' ;;
                toggle) widgets_save '.editing = (.editing | not)' ;;
                *) die "usage: sakura widgets edit on|off|toggle" ;;
            esac ;;
        look)
            local k="${1:-}" v="${2:-}" j
            case "$k" in
                textColor|accentColor) [[ -z "$v" || "$v" =~ ^#[0-9a-fA-F]{6}$ ]] || die "$k: a color like #ffffff, or empty for the theme"; j="\"${v,,}\"" ;;
                bg) [[ "$v" =~ ^(0|30|55|80|95)$ ]] || die "bg: 0, 30, 55, 80 or 95"; j="$v" ;;
                *) die "usage: sakura widgets look textColor|accentColor|bg <value>" ;;
            esac
            widgets_save --arg k "$k" --argjson v "$j" '.look[$k] = $v | .items |= map(.opts |= del(.[$k]))' ;;
        show)
            case "${1:-}" in on) widgets_save '.enabled = true' ;; off) widgets_save '.enabled = false' ;; *) die "usage: sakura widgets show on|off" ;; esac ;;
        reset) widgets_save --argjson d "$(jq -c . <<<"$WIDGETS_DEFAULT")" '$d'; echo "back to the default widgets" ;;
        *) die "widgets: get | add <type> | remove <id> | move <id> <x> <y> | size <id> <s|m|l> | opt <id> <setting> <value> | edit [on|off|toggle] | look textColor|accentColor|bg <value> | show on|off | reset" ;;
    esac
}

# ---- what's playing (for the Now Playing and Lyrics widgets) -----------------
cmd_media() {
    command -v playerctl >/dev/null || { echo '{"status":"none"}'; return; }
    local out
    out=$(timeout 1.5 playerctl metadata --format $'{{status}}\t{{xesam:artist}}\t{{xesam:title}}\t{{xesam:album}}\t{{mpris:artUrl}}\t{{mpris:length}}\t{{position}}\t{{playerName}}' 2>/dev/null | head -n1)
    [ -n "$out" ] || { echo '{"status":"none"}'; return; }
    jq -Rc 'split("\t") | {status: (.[0] | ascii_downcase), artist: .[1], title: .[2], album: .[3], art: .[4],
             length: ((.[5] | tonumber? // 0) / 1000000), position: ((.[6] | tonumber? // 0) / 1000000), player: .[7]}' <<<"$out"
}

# ---- lyrics from lrclib.net (free, no account): synced line by line ----------
cmd_lyrics() {
    [ $# -ge 2 ] || die "usage: sakura lyrics <artist> <title> [album] [seconds]"
    local artist="$1" title="$2" album="${3:-}" dur="${4:-}" key cache out
    command -v curl >/dev/null || die "curl isn't installed"
    key=$(printf '%s|%s' "${artist,,}" "${title,,}" | md5sum | cut -c1-16)
    cache="$HOME/.cache/sakura/lyrics/$key.json"
    if [ -f "$cache" ]; then cat "$cache"; return; fi
    mkdir -p "$(dirname "$cache")"
    local ua="Sakura (https://github.com/wafflemuncher1/Nixos-hyprland-theme)"
    local args=(--get -s -m 8 -A "$ua" --data-urlencode "artist_name=$artist" --data-urlencode "track_name=$title")
    [ -n "$album" ] && args+=(--data-urlencode "album_name=$album")
    [[ "$dur" =~ ^[0-9]+(\.[0-9]+)?$ ]] && args+=(--data-urlencode "duration=${dur%.*}")
    out=$(curl "${args[@]}" "https://lrclib.net/api/get" 2>/dev/null)
    if ! jq -e '.syncedLyrics // .plainLyrics' <<<"$out" >/dev/null 2>&1; then
        out=$(curl --get -s -m 8 -A "$ua" --data-urlencode "track_name=$title" --data-urlencode "artist_name=$artist" \
              "https://lrclib.net/api/search" 2>/dev/null | jq -c 'map(select(.syncedLyrics != null)) | .[0] // empty' 2>/dev/null)
    fi
    out=$(jq -c '{instrumental: (.instrumental // false),
                  plain: (.plainLyrics // ""),
                  lines: ((.syncedLyrics // "") | split("\n") | map(capture("^\\[(?<m>[0-9]+):(?<s>[0-9.]+)\\] ?(?<l>.*)$")?
                          | {t: ((.m | tonumber) * 60 + (.s | tonumber)), l: .l}))}' <<<"${out:-null}" 2>/dev/null)
    [ -n "$out" ] || out='{"instrumental":false,"plain":"","lines":[],"missing":true}'
    # don't cache misses for long: the song may get lyrics later
    jq -e '.missing' <<<"$out" >/dev/null 2>&1 || echo "$out" > "$cache"
    echo "$out"
}

# ---- weather from Open-Meteo (free, no key). You type the city; nothing is detected.
weather_desc() {  # WMO code → "label|icon"
    case "$1" in
        0) echo "Clear|󰖙" ;; 1) echo "Mostly clear|󰖕" ;; 2) echo "Partly cloudy|󰖕" ;; 3) echo "Cloudy|󰖐" ;;
        45|48) echo "Fog|󰖑" ;; 51|53|55|56|57) echo "Drizzle|󰖗" ;; 61|63|65|66|67|80|81|82) echo "Rain|󰖖" ;;
        71|73|75|77|85|86) echo "Snow|󰖘" ;; 95|96|99) echo "Thunderstorm|󰙾" ;; *) echo "—|󰖐" ;;
    esac
}
cmd_weather() {
    local city="${1:-}" units="${2:-f}" slug cache geo lat lon name fc
    [ -n "$city" ] || { echo '{"error":"Pick a city in the widget settings"}'; return; }
    [[ "$city" =~ ^[[:alpha:][:space:].,\'-]{1,60}$ ]] || die "city: letters only"
    [[ "$units" =~ ^(c|f)$ ]] || units=f
    command -v curl >/dev/null || die "curl isn't installed"
    slug=$(printf '%s-%s' "${city,,}" "$units" | tr -c 'a-z0-9-' '-')
    cache="$HOME/.cache/sakura/weather/$slug.json"
    if [ -f "$cache" ] && [ $(( $(date +%s) - $(stat -c %Y "$cache") )) -lt 900 ]; then cat "$cache"; return; fi
    mkdir -p "$(dirname "$cache")"
    geo=$(curl --get -s -m 8 --data-urlencode "name=${city%%,*}" --data-urlencode "count=1" "https://geocoding-api.open-meteo.com/v1/search" 2>/dev/null)
    lat=$(jq -r '.results[0].latitude // empty' <<<"$geo" 2>/dev/null); lon=$(jq -r '.results[0].longitude // empty' <<<"$geo" 2>/dev/null)
    name=$(jq -r '.results[0].name // empty' <<<"$geo" 2>/dev/null)
    if [ -z "$lat" ]; then
        [ -f "$cache" ] && { cat "$cache"; return; }
        echo "{\"error\":\"Couldn't find that city\"}"; return
    fi
    fc=$(curl --get -s -m 8 --data-urlencode "latitude=$lat" --data-urlencode "longitude=$lon" \
        --data-urlencode "current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day" \
        --data-urlencode "daily=weather_code,temperature_2m_max,temperature_2m_min" --data-urlencode "timezone=auto" \
        --data-urlencode "forecast_days=5" \
        --data-urlencode "temperature_unit=$([ "$units" = f ] && echo fahrenheit || echo celsius)" \
        --data-urlencode "wind_speed_unit=$([ "$units" = f ] && echo mph || echo kmh)" \
        "https://api.open-meteo.com/v1/forecast" 2>/dev/null)
    if ! jq -e '.current' <<<"$fc" >/dev/null 2>&1; then
        [ -f "$cache" ] && { cat "$cache"; return; }
        echo '{"error":"No connection"}'; return
    fi
    local code d; code=$(jq -r '.current.weather_code' <<<"$fc"); d=$(weather_desc "$code")
    local days='[]' i dc
    for i in 0 1 2 3 4; do
        dc=$(jq -r ".daily.weather_code[$i] // empty" <<<"$fc"); [ -n "$dc" ] || continue
        days=$(jq -c --argjson i "$i" --arg icon "$(weather_desc "$dc" | cut -d'|' -f2)" --argjson fc "$fc" \
            '. + [{day: $fc.daily.time[$i], hi: ($fc.daily.temperature_2m_max[$i] | round), lo: ($fc.daily.temperature_2m_min[$i] | round), icon: $icon}]' <<<"$days")
    done
    jq -c --arg name "$name" --arg desc "${d%%|*}" --arg icon "${d##*|}" --arg u "$units" --argjson days "$days" \
        '{city: $name, units: $u, temp: (.current.temperature_2m | round), feels: (.current.apparent_temperature | round),
          humidity: .current.relative_humidity_2m, wind: (.current.wind_speed_10m | round), desc: $desc, icon: $icon,
          day: (.current.is_day == 1), days: $days}' <<<"$fc" | tee "$cache"
}

# ---- system stats (for the System stats widget) ------------------------------
cpu_temp() {
    local z h
    for z in /sys/class/thermal/thermal_zone*; do
        [ -r "$z/temp" ] || continue
        case "$(cat "$z/type" 2>/dev/null)" in x86_pkg_temp|acpitz|k10temp|cpu*|Tctl) echo $(( $(cat "$z/temp") / 1000 )); return ;; esac
    done
    for h in /sys/class/hwmon/hwmon*; do
        [ "$(cat "$h/name" 2>/dev/null)" = k10temp ] || [ "$(cat "$h/name" 2>/dev/null)" = coretemp ] || continue
        [ -r "$h/temp1_input" ] && { echo $(( $(cat "$h/temp1_input") / 1000 )); return; }
    done
    echo 0
}

cmd_stats() {
    local a b u1 t1 u2 t2 cpu mem ram_pct ram_used temp bat disk
    read -r _ a b c d e f g h _ < /proc/stat; u1=$((a + b + c + f + g + h)); t1=$((u1 + d + e))
    sleep 0.4
    read -r _ a b c d e f g h _ < /proc/stat; u2=$((a + b + c + f + g + h)); t2=$((u2 + d + e))
    cpu=$(( t2 > t1 ? 100 * (u2 - u1) / (t2 - t1) : 0 ))
    mem=$(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{printf "%d %.1f", (t-a)*100/t, (t-a)/1048576}' /proc/meminfo)
    ram_pct=${mem% *}; ram_used=${mem#* }
    temp=$(cpu_temp)
    bat=-1; for p in /sys/class/power_supply/BAT*; do [ -r "$p/capacity" ] && { bat=$(cat "$p/capacity"); break; }; done
    disk=$(df -P / | awk 'NR==2{gsub("%","",$5); print $5}')
    printf '{"cpu":%d,"ram":%d,"ramGb":%s,"temp":%d,"battery":%d,"disk":%d}\n' "$cpu" "$ram_pct" "$ram_used" "$temp" "$bat" "${disk:-0}"
}

# ---- notes & to-do (saved only on this computer) ------------------------------
NOTES_FILE="$HOME/.config/sakura/notes.json"
notes_json() { if [ -f "$NOTES_FILE" ] && jq -e . "$NOTES_FILE" >/dev/null 2>&1; then jq -c '{note: (.note // ""), todos: (.todos // [])}' "$NOTES_FILE"; else echo '{"note":"","todos":[]}'; fi; }
notes_save() {
    local n tmp; n=$(notes_json | jq -c "$@") || die "couldn't update notes"
    mkdir -p "$(dirname "$NOTES_FILE")"; tmp=$(mktemp "$NOTES_FILE.XXXXXX")
    echo "$n" > "$tmp" && mv "$tmp" "$NOTES_FILE"
}
cmd_notes() {
    local sub="${1:-get}"; shift || true
    case "$sub" in
        get) notes_json ;;
        note) [ ${#1} -le 5000 ] || die "that note is too long"; notes_save --arg t "${1:-}" '.note = $t' ;;
        add) [ -n "${1:-}" ] && [ ${#1} -le 200 ] || die "usage: sakura notes add <text>"; notes_save --arg t "$1" '.todos += [{t: $t, done: false}]' ;;
        toggle) [[ "${1:-}" =~ ^[0-9]+$ ]] || die "usage: sakura notes toggle <n>"; notes_save --argjson i "$1" '.todos[$i].done |= not' ;;
        remove) [[ "${1:-}" =~ ^[0-9]+$ ]] || die "usage: sakura notes remove <n>"; notes_save --argjson i "$1" 'del(.todos[$i])' ;;
        clear-done) notes_save '.todos |= map(select(.done | not))' ;;
        *) die "notes: get | note <text> | add <text> | toggle <n> | remove <n> | clear-done" ;;
    esac
}

# ---- dock: which apps you use most ------------------------------------------
# Every launch from the dock or Sakura Search adds one to that app's count in
# ~/.cache/sakura/app-usage.json; the dock shows the top ones.
USAGE_FILE="$HOME/.cache/sakura/app-usage.json"
cmd_dock() {
    local sub="${1:-usage}"; shift || true
    case "$sub" in
        usage) if [ -f "$USAGE_FILE" ] && jq -e 'type == "object"' "$USAGE_FILE" >/dev/null 2>&1; then jq -c . "$USAGE_FILE"; else echo '{}'; fi ;;
        used)
            [ $# -eq 1 ] && [[ "$1" =~ ^[A-Za-z0-9._+@-]{1,120}$ ]] || die "usage: sakura dock used <app id>"
            mkdir -p "$(dirname "$USAGE_FILE")"
            local cur tmp; cur=$(cmd_dock usage)
            tmp=$(mktemp "$USAGE_FILE.XXXXXX")
            jq -c --arg i "$1" '.[$i] = ((.[$i] // 0) + 1)' <<<"$cur" > "$tmp" && mv "$tmp" "$USAGE_FILE" || rm -f "$tmp"
            ;;
        forget)
            [ $# -eq 1 ] || die "usage: sakura dock forget <app id>|all"
            if [ "$1" = all ]; then rm -f "$USAGE_FILE"; echo "cleared"; return; fi
            local cur tmp; cur=$(cmd_dock usage)
            tmp=$(mktemp "$USAGE_FILE.XXXXXX")
            jq -c --arg i "$1" 'del(.[$i])' <<<"$cur" > "$tmp" && mv "$tmp" "$USAGE_FILE" || rm -f "$tmp"
            echo "removed from the dock"
            ;;
        pin|unpin)
            [ $# -eq 1 ] && [[ "$1" =~ ^[A-Za-z0-9._+@-]{1,120}$ ]] || die "usage: sakura dock $sub <app id>"
            mkdir -p "$(dirname "$HYPR_SETTINGS")"
            [ -f "$HYPR_SETTINGS" ] || echo '{}' > "$HYPR_SETTINGS"
            local tmp; tmp=$(mktemp "$HYPR_SETTINGS.XXXXXX")
            if jq --arg i "$1" --arg op "$sub" \
                '.dock.pinned = ((.dock.pinned // ["google-chrome"]) | map(select(. != $i)) + (if $op == "pin" then [$i] else [] end))' \
                "$HYPR_SETTINGS" > "$tmp" && jq -e . "$tmp" >/dev/null; then
                mv "$tmp" "$HYPR_SETTINGS"; [ "$sub" = pin ] && echo "pinned" || echo "unpinned"
            else rm -f "$tmp"; die "couldn't save it"; fi
            ;;
        *) die "dock: usage | used <app id> | forget <app id>|all | pin|unpin <app id>" ;;
    esac
}

# ---- display: resolution, scale, brightness, night light ---------------------
# Screen modes apply instantly and undo themselves after 15 seconds unless you
# press "Keep" (so a mode your screen can't show never leaves you stuck).
# Kept layouts go to ~/.config/hypr/settings.json → monitors (same as the
# Super+P screen arranger), which writes monitors.conf.
DISP_PENDING="$RUN_DIR/display-pending.json"
DISP_REVERT_SECS=15

hypr_ok() { command -v hyprctl >/dev/null && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; }

display_monitors() {
    hypr_ok || { echo '[]'; return; }
    hyprctl monitors -j 2>/dev/null | jq -c '[.[] | {
        name, description: (.description // ""), make: (.make // ""), model: (.model // ""),
        width, height, refresh: (.refreshRate * 100 | round / 100), scale, x, y, transform,
        mode: "\(.width)x\(.height)@\(.refreshRate * 100 | round / 100)",
        modes: ([.availableModes[]? | capture("(?<w>[0-9]+)x(?<h>[0-9]+)@(?<r>[0-9.]+)")
                 | {w: (.w | tonumber), h: (.h | tonumber), r: (.r | tonumber * 100 | round / 100)}]
                | unique_by("\(.w)x\(.h)@\(.r)") | sort_by(-(.w * .h), -.r)
                | map(. + {mode: "\(.w)x\(.h)@\(.r)"}))
    }]' 2>/dev/null || echo '[]'
}

monitor_line() {  # json monitor -> "name,WxH@R,XxY,scale[,transform,N]"
    jq -r '"\(.name),\(.width)x\(.height)@\(.refresh),\(.x)x\(.y),\(.scale)" + (if (.transform // 0) != 0 then ",transform,\(.transform)" else "" end)' <<<"$1"
}

display_save_layout() {  # current monitors -> settings.json .monitors (the watcher writes monitors.conf)
    local mons; mons=$(display_monitors)
    [ "$mons" != "[]" ] || return 0
    mkdir -p "$(dirname "$HYPR_SETTINGS")"; [ -f "$HYPR_SETTINGS" ] || echo '{}' > "$HYPR_SETTINGS"
    local tmp; tmp=$(mktemp "$HYPR_SETTINGS.XXXXXX")
    jq --argjson m "$mons" '.monitors = [$m[] | {name, resW: .width, resH: .height, rate: .refresh, x, y, scale, transform}]' \
        "$HYPR_SETTINGS" > "$tmp" && mv "$tmp" "$HYPR_SETTINGS" || rm -f "$tmp"
}

night_running() { pgrep -x hyprsunset >/dev/null 2>&1; }
night_start() { pkill -x hyprsunset 2>/dev/null; sleep 0.2; hypr_ok && hyprctl dispatch exec "hyprsunset -t $1" >/dev/null 2>&1; true; }

cmd_display() {
    need_dir
    local sub="${1:-get}"; shift || true
    case "$sub" in
        get)
            local bright=-1 pend=null
            command -v brightnessctl >/dev/null && bright=$(brightnessctl -m 2>/dev/null | head -1 | cut -d, -f4 | tr -d '%')
            [[ "$bright" =~ ^[0-9]+$ ]] || bright=-1
            if [ -f "$DISP_PENDING" ]; then
                pend=$(jq -c --argjson now "$(date +%s)" '{name, left: ([(.until - $now), 0] | max)}' "$DISP_PENDING" 2>/dev/null || echo null)
            fi
            jq -nc --argjson m "$(display_monitors)" --argjson b "$bright" --argjson p "$pend" \
                --argjson n "$(jq -c '.display.night // {on: false, temp: 4500}' "$JSON")" \
                --argjson run "$(night_running && echo true || echo false)" \
                --argjson has "$(command -v hyprsunset >/dev/null && echo true || echo false)" \
                '{monitors: $m, brightness: $b, pending: $p, night: ($n + {running: $run, available: $has})}'
            ;;
        set)  # <monitor> <WxH@R|same> <scale|same>
            [ $# -eq 3 ] || die "usage: sakura display set <monitor> <WxH@R> <scale>"
            hypr_ok || die "Hyprland isn't running"
            local mons cur mode scale json_tmp
            mons=$(display_monitors)
            cur=$(jq -c --arg n "$1" '.[] | select(.name == $n)' <<<"$mons")
            [ -n "$cur" ] || die "no screen called '$1'"
            mode="$2"; scale="$3"
            [ "$mode" = same ] && mode=$(jq -r .mode <<<"$cur")
            [ "$scale" = same ] && scale=$(jq -r .scale <<<"$cur")
            jq -e --arg m "$mode" '.modes | map(.mode) | index($m) != null' <<<"$cur" >/dev/null || die "that screen can't do $mode"
            [[ "$scale" =~ ^[0-9]+(\.[0-9]+)?$ ]] && awk -v s="$scale" 'BEGIN{exit !(s>=0.5 && s<=3)}' || die "scale: 0.5 to 3"
            # remember how it was, so it can undo itself
            if [ ! -f "$DISP_PENDING" ]; then
                jq -nc --arg n "$1" --argjson prev "$mons" --argjson u "$(( $(date +%s) + DISP_REVERT_SECS ))" \
                    '{name: $n, prev: $prev, until: $u}' > "$DISP_PENDING"
            else
                json_tmp=$(jq -c --argjson u "$(( $(date +%s) + DISP_REVERT_SECS ))" '.until = $u' "$DISP_PENDING") && echo "$json_tmp" > "$DISP_PENDING"
            fi
            hyprctl keyword monitor "$1,$mode,$(jq -r '"\(.x)x\(.y)"' <<<"$cur"),$scale" >/dev/null
            # undo timer runs on its own, even if settings is closed
            ( sleep $((DISP_REVERT_SECS + 1)); "$0" display revert --if-expired ) >/dev/null 2>&1 &
            disown 2>/dev/null
            echo "applied, keep it within ${DISP_REVERT_SECS}s"
            ;;
        keep)
            [ -f "$DISP_PENDING" ] || { echo "nothing to keep"; return 0; }
            rm -f "$DISP_PENDING"; display_save_layout; echo "kept"
            ;;
        revert)
            [ -f "$DISP_PENDING" ] || return 0
            if [ "${1:-}" = --if-expired ] && [ "$(jq -r .until "$DISP_PENDING")" -gt "$(date +%s)" ]; then return 0; fi
            local m
            jq -c '.prev[]' "$DISP_PENDING" | while read -r m; do hyprctl keyword monitor "$(monitor_line "$m")" >/dev/null 2>&1; done
            rm -f "$DISP_PENDING"
            notify "Display" "Went back to your previous screen settings"
            echo "reverted"
            ;;
        brightness)
            [ $# -eq 1 ] && int_in "$1" 1 100 || die "usage: sakura display brightness <1-100>"
            brightnessctl -q set "$1%" || die "couldn't change brightness"
            ;;
        night)
            local a="${1:-}"
            case "$a" in
                on|off) json_edit --argjson v "$([ "$a" = on ] && echo true || echo false)" '.display.night.on = $v | .display.night.temp //= 4500' ;;
                temp) int_in "${2:-}" 2500 6000 || die "temp: 2500-6000"; json_edit --argjson t "$2" '.display.night.temp = $t | .display.night.on //= false' ;;
                *) die "usage: sakura display night on|off|temp <2500-6000>" ;;
            esac
            cmd_display apply
            ;;
        apply)  # at login, and after night light changes
            if [ "$(jq -r '.display.night.on // false' "$JSON")" = true ]; then
                command -v hyprsunset >/dev/null && night_start "$(jq -r '.display.night.temp // 4500' "$JSON")"
            else
                pkill -x hyprsunset 2>/dev/null; true
            fi
            ;;
        *) die "display: get | set <monitor> <mode> <scale> | keep | revert | brightness <n> | night on|off|temp <k>" ;;
    esac
}

# ---- power: profile, battery limit, idle timers, lid ------------------------
IDLE_CONF="$HOME/.config/hypr/hypridle.conf"
POWER_DEFAULTS='{"idle":{"lock":5,"screen":0,"sleep":15},"lid":"suspend","chargeLimit":100}'

charge_file() { ls /sys/class/power_supply/BAT*/charge_control_end_threshold 2>/dev/null | head -1; }

idle_write_conf() {
    jq -r --argjson d "$POWER_DEFAULTS" '($d.idle + (.power.idle // {})) as $i |
        "# Made by Sakura settings (Display & Power). Change it there, not here.",
        "general {",
        "    lock_cmd = pgrep -f \"quickshell.*Lock\\.qml\" >/dev/null || quickshell -p ~/.config/hypr/scripts/quickshell/Lock.qml",
        "    before_sleep_cmd = loginctl lock-session",
        "    after_sleep_cmd = hyprctl dispatch dpms on",
        "}",
        (if $i.lock > 0 then "listener {\n    timeout = \($i.lock * 60)\n    on-timeout = loginctl lock-session\n}" else empty end),
        (if $i.screen > 0 then "listener {\n    timeout = \($i.screen * 60)\n    on-timeout = hyprctl dispatch dpms off\n    on-resume = hyprctl dispatch dpms on\n}" else empty end),
        (if $i.sleep > 0 then "listener {\n    timeout = \($i.sleep * 60)\n    on-timeout = systemctl suspend\n}" else empty end)
    ' "$JSON" > "$IDLE_CONF.tmp" && { rm -f "$IDLE_CONF"; mv "$IDLE_CONF.tmp" "$IDLE_CONF"; }
}

idle_restart() {
    pkill -x hypridle 2>/dev/null; sleep 0.3
    hypr_ok && hyprctl dispatch exec hypridle >/dev/null 2>&1; true
}

cmd_power() {
    need_dir
    local sub="${1:-get}"; shift || true
    case "$sub" in
        get)
            local prof="" profs='[]' cf cur_lim=null bat=null
            if command -v powerprofilesctl >/dev/null; then
                prof=$(powerprofilesctl get 2>/dev/null)
                profs=$(powerprofilesctl list 2>/dev/null | sed -n 's/^[ *]*\([a-z-]*\):$/\1/p' | jq -R . | jq -sc .)
            fi
            cf=$(charge_file); [ -n "$cf" ] && cur_lim=$(cat "$cf" 2>/dev/null || echo null)
            local b; b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1)
            [ -n "$b" ] && bat=$(jq -nc --arg p "$(cat "$b/capacity" 2>/dev/null)" --arg s "$(cat "$b/status" 2>/dev/null)" '{percent: ($p | tonumber? // 0), status: $s}')
            jq -c --argjson d "$POWER_DEFAULTS" --arg prof "$prof" --argjson profs "$profs" \
                --argjson lim "${cur_lim:-null}" --argjson bat "$bat" --argjson canLimit "$([ -n "$cf" ] && echo true || echo false)" \
                --arg appliedLid "$(jq -r '.power.lid // "suspend"' "$APPLIED" 2>/dev/null || echo suspend)" '
                ($d * (.power // {})) + {profile: $prof, profiles: $profs, chargeNow: $lim, battery: $bat,
                                          canLimit: $canLimit, appliedLid: $appliedLid}' "$JSON"
            ;;
        profile)
            [[ "${1:-}" =~ ^(power-saver|balanced|performance)$ ]] || die "profile: power-saver, balanced or performance"
            powerprofilesctl set "$1" || die "couldn't switch (is power-profiles-daemon running?)"
            echo "power mode: $1"
            ;;
        charge-limit)
            int_in "${1:-}" 50 100 || die "charge limit: 50-100"
            [ -n "$(charge_file)" ] || die "this laptop doesn't let you limit charging"
            netroot charge-limit "$1" || exit $?
            json_edit --argjson v "$1" '.power.chargeLimit = $v'
            ;;
        idle)
            [[ "${1:-}" =~ ^(lock|screen|sleep)$ ]] && int_in "${2:-}" 0 240 || die "usage: sakura power idle lock|screen|sleep <minutes, 0 = never>"
            json_edit --arg k "$1" --argjson v "$2" '.power.idle[$k] = $v'
            idle_write_conf; idle_restart; echo "saved"
            ;;
        lid)
            [[ "${1:-}" =~ ^(suspend|lock|ignore)$ ]] || die "lid: suspend, lock or ignore"
            json_edit --arg v "$1" '.power.lid = $v'
            # takes effect right away; saved either way, and set again at every boot
            netroot lid "$1" >/dev/null || { echo "lid: $1 (saved, takes effect after a restart)"; return 0; }
            echo "lid: $1"
            ;;
        apply) idle_write_conf ;;
        *) die "power: get | profile <mode> | charge-limit <50-100> | idle lock|screen|sleep <min> | lid <action>" ;;
    esac
}

# ---- gaming mode -------------------------------------------------------------
# One switch: performance power mode, no animations/blur/shadows, tearing
# allowed (lower input lag in games that ask for it), Do Not Disturb, and no
# screen lock or sleep. Turning it off puts everything back the way it was.
GAME_STATE="$RUN_DIR/game.json"

cmd_game() {
    local sub="${1:-status}"
    case "$sub" in
        status)
            if [ -f "$GAME_STATE" ]; then jq -c '{on: true, since: .since}' "$GAME_STATE"; else echo '{"on":false}'; fi
            ;;
        on)
            [ -f "$GAME_STATE" ] && { echo "already on"; return 0; }
            jq -nc --arg p "$(powerprofilesctl get 2>/dev/null)" --arg d "$(cat "$HOME/.cache/qs_dnd" 2>/dev/null || echo 0)" \
                --argjson t "$(date +%s)" '{profile: $p, dnd: $d, since: $t}' > "$GAME_STATE"
            command -v powerprofilesctl >/dev/null && powerprofilesctl set performance 2>/dev/null
            hypr_ok && hyprctl --batch "keyword animations:enabled 0 ; keyword decoration:blur:enabled 0 ; keyword decoration:shadow:enabled 0 ; keyword general:allow_tearing 1" >/dev/null 2>&1
            mkdir -p "$HOME/.cache" && echo 1 > "$HOME/.cache/qs_dnd"
            pkill -x hypridle 2>/dev/null
            notify -i input-gaming "Gaming Mode on" "Performance mode, effects off, notifications quiet"
            echo "gaming mode on"
            ;;
        off)
            [ -f "$GAME_STATE" ] || { echo "already off"; return 0; }
            local prof dnd
            prof=$(jq -r '.profile // "balanced"' "$GAME_STATE"); dnd=$(jq -r '.dnd // "0"' "$GAME_STATE")
            rm -f "$GAME_STATE"
            [ -n "$prof" ] && command -v powerprofilesctl >/dev/null && powerprofilesctl set "$prof" 2>/dev/null
            # reloading re-reads your config, including Sakura's look, input and keys
            hypr_ok && hyprctl reload >/dev/null 2>&1
            echo "$dnd" > "$HOME/.cache/qs_dnd"
            pgrep -x hypridle >/dev/null || { hypr_ok && hyprctl dispatch exec hypridle >/dev/null 2>&1; }
            notify -i input-gaming "Gaming Mode off" "Everything is back to normal"
            echo "gaming mode off"
            ;;
        toggle) if [ -f "$GAME_STATE" ]; then cmd_game off; else cmd_game on; fi ;;
        *) die "game: status | on | off | toggle" ;;
    esac
}

# ---- phone link (KDE Connect) -------------------------------------------------
# Off by default: turning it on installs KDE Connect and opens its ports
# (1714-1764) on the next Apply. The phone needs the KDE Connect app and the
# same Wi-Fi.
phone_devices() {
    command -v kdeconnect-cli >/dev/null || { echo '[]'; return; }
    local line id name state charge charging
    {
        kdeconnect-cli -l 2>/dev/null | while IFS= read -r line; do
            [[ "$line" =~ ^-\ (.*):\ ([A-Za-z0-9_]+)\ \((.*)\)$ ]] || continue
            name="${BASH_REMATCH[1]}"; id="${BASH_REMATCH[2]}"; state="${BASH_REMATCH[3]}"
            charge=$(busctl --user get-property org.kde.kdeconnect "/modules/kdeconnect/devices/$id/battery" \
                     org.kde.kdeconnect.device.battery charge 2>/dev/null | awk '{print $2}')
            charging=$(busctl --user get-property org.kde.kdeconnect "/modules/kdeconnect/devices/$id/battery" \
                     org.kde.kdeconnect.device.battery isCharging 2>/dev/null | awk '{print $2}')
            jq -nc --arg id "$id" --arg name "$name" --arg st "$state" --arg b "${charge:-}" --arg c "${charging:-}" \
                '{id: $id, name: $name, paired: ($st | test("paired") and (test("not paired") | not)),
                  reachable: ($st | test("reachable") and (test("unreachable") | not)),
                  battery: ($b | tonumber? // null), charging: ($c == "true")}'
        done
    } | jq -sc .
}

cmd_phone() {
    need_dir
    local sub="${1:-status}"; shift || true
    valid_dev() { [[ "${1:-}" =~ ^[A-Za-z0-9_]+$ ]] || die "bad device id"; }
    case "$sub" in
        status)
            jq -nc --argjson wanted "$(jq '.phone.enable // false' "$JSON")" \
                --argjson applied "$(jq '.phone.enable // false' "$APPLIED" 2>/dev/null || echo false)" \
                --argjson installed "$(command -v kdeconnect-cli >/dev/null && echo true || echo false)" \
                --argjson devices "$(phone_devices)" \
                '{wanted: $wanted, applied: $applied, installed: $installed, devices: $devices}'
            ;;
        enable|disable)
            json_edit --argjson v "$([ "$sub" = enable ] && echo true || echo false)" '.phone.enable = $v'
            echo "Phone Link will be turned $([ "$sub" = enable ] && echo on || echo off) when you Apply"
            ;;
        refresh) kdeconnect-cli --refresh >/dev/null 2>&1; true ;;
        pair|unpair|ring|ping|clipboard|browse)
            valid_dev "${1:-}"
            case "$sub" in
                pair)      kdeconnect-cli --pair -d "$1" ;;
                unpair)    kdeconnect-cli --unpair -d "$1" ;;
                ring)      kdeconnect-cli --ring -d "$1" ;;
                ping)      kdeconnect-cli --ping-msg "Hi from Sakura" -d "$1" ;;
                clipboard) kdeconnect-cli --send-clipboard -d "$1" ;;
                browse)    busctl --user call org.kde.kdeconnect "/modules/kdeconnect/devices/$1/sftp" org.kde.kdeconnect.device.sftp startBrowsing >/dev/null ;;
            esac
            ;;
        send)
            valid_dev "${1:-}"; local dev="$1"; shift
            [ $# -ge 1 ] || die "usage: sakura phone send <device> <file…>"
            local f; for f in "$@"; do
                [ -e "$f" ] || die "no such file: $f"
                kdeconnect-cli --share "$f" -d "$dev" || die "couldn't send $f"
            done
            echo "sent $# file(s)"
            ;;
        *) die "phone: status | enable | disable | refresh | pair|unpair|ring|ping|clipboard|browse <id> | send <id> <files…>" ;;
    esac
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
LOOK_DEFAULTS='{"gaps_in":4,"gaps_out":4,"border_size":2,"rounding":4,"blur":false,"blur_size":6,"inactive_opacity":100,"active_opacity":100,"dim":0,"border_color":"","shadow":false,"animations":true,"anim_speed":"normal"}'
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
        active_opacity)   int_in "$2" 50 100 || die "active_opacity: 50-100"; echo "$2" ;;
        dim)              int_in "$2" 0 50 || die "dim: 0-50"; echo "$2" ;;
        border_color)     [[ -z "$2" || "$2" =~ ^#[0-9a-fA-F]{6}$ ]] || die "border_color: a color like #ff8fb1, or empty for the theme"; echo "\"${2,,}\"" ;;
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
        (if ($l | has("gaps_in") or has("gaps_out") or has("border_size") or (($l.border_color // "") != "")) then
            "general {",
            (if $l | has("gaps_in") then "    gaps_in = \($l.gaps_in)" else empty end),
            (if $l | has("gaps_out") then "    gaps_out = \($l.gaps_out)" else empty end),
            (if $l | has("border_size") then "    border_size = \($l.border_size)" else empty end),
            (if (($l.border_color // "") != "") then "    col.active_border = rgba(\($l.border_color | ltrimstr("#"))ee)" else empty end),
            "}" else empty end),
        (if ($l | has("rounding") or has("inactive_opacity") or has("active_opacity") or has("dim") or has("blur") or has("blur_size") or has("shadow")) then
            "decoration {",
            (if $l | has("rounding") then "    rounding = \($l.rounding)" else empty end),
            (if $l | has("inactive_opacity") then "    inactive_opacity = \($l.inactive_opacity / 100)" else empty end),
            (if $l | has("active_opacity") then "    active_opacity = \($l.active_opacity / 100)" else empty end),
            (if (($l.dim // 0) > 0) then "    dim_inactive = true\n    dim_strength = \($l.dim / 100)" elif ($l | has("dim")) then "    dim_inactive = false" else empty end),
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
          "keyword decoration:active_opacity \($l.active_opacity / 100)",
          "keyword decoration:dim_inactive \($l.dim > 0)",
          "keyword decoration:dim_strength \($l.dim / 100)",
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
            look_write_conf
            if [ "$1" = border_color ]; then command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1; else look_apply_live; fi
            echo "applied"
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
UI_DEFAULTS='{"uiScale":1,"workspaceCount":8,"intro":true,"bar":{"showMedia":true,"showVpn":true,"showCrypto":true,"clock24h":false,"clockSeconds":true,"coins":3,"position":"top","mainColor":"","accentColor":"","opacity":0.75},"dock":{"enabled":true,"mode":"hover","position":"bottom","indicators":true,"count":6,"pinned":["google-chrome"]}}'

cmd_ui() {
    local sub="${1:-get}"; shift || true
    case "$sub" in
        get)
            local cur='{}'; [ -f "$HYPR_SETTINGS" ] && cur=$(jq -c . "$HYPR_SETTINGS" 2>/dev/null || echo '{}')
            jq -nc --argjson d "$UI_DEFAULTS" --argjson c "$cur" \
                '{uiScale: ($c.uiScale // $d.uiScale), workspaceCount: ($c.workspaceCount // $d.workspaceCount),
                  intro: (if $c.intro == false then false else true end),
                  widgetsOn: (if ($c.widgets.enabled) == false then false else true end),
                  wallpaperDir: ($c.wallpaperDir // ""), bar: ($d.bar + ($c.bar // {})), dock: ($d.dock + ($c.dock // {}))}'
            ;;
        set)
            [ $# -eq 2 ] || die "usage: sakura ui set <setting> <value>"
            local v
            case "$1" in
                uiScale) [[ "$2" =~ ^[0-9]*\.?[0-9]+$ ]] && awk -v x="$2" 'BEGIN{exit !(x>=0.6 && x<=1.6)}' || die "uiScale: 0.6-1.6"; v="$2" ;;
                workspaceCount) int_in "$2" 1 10 || die "workspaceCount: 1-10"; v="$2" ;;
                intro) case "$2" in true|false) v="$2" ;; *) die "intro: true or false" ;; esac ;;
                bar.coins) int_in "$2" 0 6 || die "bar.coins: 0-6"; v="$2" ;;
                bar.showMedia|bar.showVpn|bar.showCrypto|bar.clock24h|bar.clockSeconds)
                    case "$2" in true|false) v="$2" ;; *) die "$1: true or false" ;; esac ;;
                bar.position) case "$2" in top|bottom) v="\"$2\"" ;; *) die "bar.position: top or bottom" ;; esac ;;
                bar.mainColor|bar.accentColor)
                    [[ -z "$2" || "$2" =~ ^#[0-9a-fA-F]{6}$ ]] || die "$1: a color like #ff8fb1, or empty for the theme"
                    v="\"${2,,}\"" ;;
                bar.opacity) [[ "$2" =~ ^[01]?\.?[0-9]+$ ]] && awk -v x="$2" 'BEGIN{exit !(x>=0.3 && x<=1)}' || die "bar.opacity: 0.3-1"; v="$2" ;;
                dock.enabled|dock.indicators)
                    case "$2" in true|false) v="$2" ;; *) die "$1: true or false" ;; esac ;;
                dock.mode) case "$2" in hover|always) v="\"$2\"" ;; *) die "dock.mode: hover or always" ;; esac ;;
                dock.position) case "$2" in bottom|left|right) v="\"$2\"" ;; *) die "dock.position: bottom, left or right" ;; esac ;;
                dock.count) int_in "$2" 3 12 || die "dock.count: 3-12"; v="$2" ;;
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

# First login: the setup wizard (name, region, look, apps, privacy; all but
# the name can be skipped). Runs once; computers that already used Sakura
# before the wizard existed ("welcomed") don't get it.
cmd_welcome() {
    [ -f "$PROFILE_DIR/setup-done" ] && return 0
    mkdir -p "$PROFILE_DIR"
    # used Sakura before the wizard existed: don't make them set up again
    if [ -f "$PROFILE_DIR/welcomed" ] && [ ! -f "$PROFILE_DIR/setup-started" ]; then
        touch "$PROFILE_DIR/setup-done"; return 0
    fi
    # opens again at the next login until it's finished
    touch "$PROFILE_DIR/welcomed" "$PROFILE_DIR/setup-started"
    sleep 7    # let the intro finish
    cmd_open setup
}

cmd_setup() {
    case "${1:-open}" in
        open) cmd_open setup ;;
        done) mkdir -p "$PROFILE_DIR" && touch "$PROFILE_DIR/setup-done" "$PROFILE_DIR/welcomed"; echo "setup done" ;;
        status) if [ -f "$PROFILE_DIR/setup-done" ]; then echo "done"; else echo "todo"; fi ;;
        *) die "setup: open | done | status" ;;
    esac
}

# ---- language: system language and typing in other languages (need Apply) ----
LOCALES='en_US es_ES es_MX fr_FR de_DE it_IT pt_BR pt_PT nl_NL pl_PL ru_RU uk_UA tr_TR ar_SA hi_IN ja_JP zh_CN zh_TW ko_KR vi_VN'
IMES='japanese chinese korean vietnamese'
cmd_language() {
    need_dir
    case "${1:-get}" in
        get) jq -c '{locale: (.locale // "en_US.UTF-8"), ime: (.ime // [])}' "$JSON" ;;
        set)
            local l="${2:-}"; l="${l%.UTF-8}"
            [[ " $LOCALES " == *" $l "* ]] || die "language: one of $LOCALES"
            json_edit --arg v "$l.UTF-8" '.locale = $v'
            echo "language: $l (Apply, then log out and back in)" ;;
        ime)
            local l="${2:-}" on="${3:-}"
            [[ " $IMES " == *" $l "* ]] || die "ime: japanese, chinese, korean or vietnamese"
            case "$on" in
                on)  json_edit --arg l "$l" '.ime = (((.ime // []) - [$l]) + [$l])' ;;
                off) json_edit --arg l "$l" '.ime = ((.ime // []) - [$l])' ;;
                *) die "usage: sakura language ime <language> on|off" ;;
            esac
            echo "$l typing: $on (Apply to use it)" ;;
        *) die "language: get | set <locale> | ime <language> on|off" ;;
    esac
}

# ---- time zone (needs Apply) ------------------------------------------------
cmd_timezone() {
    case "${1:-get}" in
        get)
            local tz=""; [ -n "$DIR" ] && tz=$(jq -r '.timezone // empty' "$JSON" 2>/dev/null)
            [ -n "$tz" ] || tz=$(readlink -f /etc/localtime 2>/dev/null | sed -n 's|.*/zoneinfo/||p')
            echo "${tz:-UTC}" ;;
        list)
            if command -v timedatectl >/dev/null && timedatectl list-timezones >/dev/null 2>&1; then timedatectl list-timezones
            else
                local z; for z in /etc/zoneinfo /usr/share/zoneinfo; do [ -d "$z" ] && break; done
                find -L "$z" -type f 2>/dev/null | sed "s|^$z/||" | grep -E '^(Africa|America|Antarctica|Asia|Atlantic|Australia|Europe|Indian|Pacific)/' | sort
            fi ;;
        set)
            need_dir
            [ $# -eq 2 ] && [[ "$2" =~ ^[A-Za-z0-9_+/-]{2,40}$ ]] || die "usage: sakura timezone set <Area/City>, like America/Chicago"
            cmd_timezone list | grep -qxF "$2" || die "unknown time zone '$2' (see: sakura timezone list)"
            json_edit --arg v "$2" '.timezone = $v'
            echo "time zone: $2 (Apply to use it)" ;;
        *) die "timezone: get | list | set <Area/City>" ;;
    esac
}

# ---- windows: minimize, restore, maximize, right-click menu, window style ---
# Minimized windows live on the hidden workspace "special:minimized"; the dock
# shows them and a click brings them back. Menus are drawn by Widgets.qml.
WINDOWS_CONF="$HOME/.config/hypr/sakura-windows.conf"
MENU_QML="$HOME/.config/hypr/scripts/quickshell/Widgets.qml"
MIN_WS="special:minimized"

hypr_on() { command -v hyprctl >/dev/null && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; }
valid_addr() { [[ "$1" =~ ^0x[0-9a-fA-F]{1,16}$ ]]; }

# the window under the mouse (topmost by focus order), as JSON
window_under_cursor() {
    local cur
    cur=$(hyprctl cursorpos -j 2>/dev/null) || return 1
    hyprctl clients -j 2>/dev/null | jq -c --argjson c "$cur" --argjson m "$(hyprctl monitors -j 2>/dev/null || echo '[]')" '
        ([$m[] | .activeWorkspace.id, .specialWorkspace.id] | map(select(. != 0))) as $shown
        | [ .[] | select(.mapped and (.hidden | not))
                | select(.workspace.id as $w | $shown | index($w))
                | select(.at[0] <= $c.x and $c.x < .at[0] + .size[0] and .at[1] <= $c.y and $c.y < .at[1] + .size[1]) ]
        | sort_by(.focusHistoryID) | first // empty'
}

# The menu is sent URL-encoded: Quickshell's command-line parser splits an
# argument shaped like {a,b} or [a,b] into a list, which mangles raw JSON.
menu_show() {
    local bin out; bin=$(command -v qs || command -v quickshell) || die "Quickshell isn't installed"
    out=$("$bin" -p "$MENU_QML" ipc call menu popup "$(jq -rn --arg s "$1" '$s | @uri')" 2>&1) \
        || die "couldn't open the menu: ${out:-the widgets program is not running (try: pkill quickshell)}"
}

windows_write_conf() {
    mkdir -p "$(dirname "$WINDOWS_CONF")"
    if [ "$(jq -r '.ui.windows // "tiling"' "$JSON")" = free ]; then
        cat > "$WINDOWS_CONF.tmp" <<'EOF'
# Made by Sakura settings (Appearance > Windows > Window style). Change it there.
# Free windows: apps open floating, drag any edge to resize, they snap to edges.
windowrule = float on, match:class .*
general {
    resize_on_border = true
    extend_border_grab_area = 12
    hover_icon_on_border = true
    snap {
        enabled = true
        window_gap = 12
        monitor_gap = 12
    }
}
EOF
    else
        echo "# Made by Sakura settings (Appearance > Windows > Window style). Tiling: nothing to add." > "$WINDOWS_CONF.tmp"
    fi
    mv "$WINDOWS_CONF.tmp" "$WINDOWS_CONF"
}

cmd_window() {
    local sub="${1:-}"; shift || true
    case "$sub" in
        minimize|min)
            if [ -n "${1:-}" ]; then valid_addr "$1" || die "bad window"; hypr_on && hyprctl dispatch movetoworkspacesilent "$MIN_WS,address:$1" >/dev/null
            else hypr_on && hyprctl dispatch movetoworkspacesilent "$MIN_WS" >/dev/null; fi ;;
        restore)
            valid_addr "${1:-}" || die "usage: sakura window restore <address>"
            hypr_on || return 0
            local ws; ws=$(hyprctl activeworkspace -j | jq -r '.id')
            hyprctl --batch "dispatch movetoworkspace $ws,address:$1 ; dispatch focuswindow address:$1" >/dev/null ;;
        maximize|max)
            hypr_on || return 0
            if [ -n "${1:-}" ]; then valid_addr "$1" || die "bad window"; hyprctl --batch "dispatch focuswindow address:$1 ; dispatch fullscreen 1" >/dev/null
            else hyprctl dispatch fullscreen 1 >/dev/null; fi ;;
        close)
            [ $# -ge 1 ] || die "usage: sakura window close <address>..."
            local a b=""; for a in "$@"; do valid_addr "$a" || die "bad window"; b+="dispatch closewindow address:$a ; "; done
            hypr_on && hyprctl --batch "$b" >/dev/null ;;
        click)   # bound to Super + left click: a quick second click maximizes
            hypr_on || return 0
            local w addr now last="" laddr="" f="$RUN_DIR/lastclick"
            w=$(window_under_cursor) || return 0; [ -n "$w" ] || return 0
            addr=$(jq -r .address <<<"$w"); now=$(date +%s%3N)
            mkdir -p "$RUN_DIR"; [ -f "$f" ] && read -r last laddr < "$f"
            if [ "$laddr" = "$addr" ] && [ -n "$last" ] && [ $((now - last)) -lt 450 ]; then
                rm -f "$f"; cmd_window maximize "$addr"
            else echo "$now $addr" > "$f"; fi ;;
        menu)    # bound to Super + right click
            hypr_on || return 0
            local w cur
            w=$(window_under_cursor) || return 0; [ -n "$w" ] || return 0
            cur=$(hyprctl cursorpos -j)
            menu_show "$(jq -nc --argjson w "$w" --argjson c "$cur" '
                ("address:" + $w.address) as $a |
                { x: $c.x, y: $c.y, place: "cursor",
                  title: (($w.title // $w.class // "Window") | if length > 34 then .[0:33] + "…" else . end),
                  items: [
                    {t: "Minimize", icon: "min", run: ["sakura", "window", "minimize", $w.address]},
                    {t: (if (($w.fullscreen // 0) | if type == "boolean" then . else . > 0 end) then "Restore size" else "Maximize" end),
                     icon: "max", run: ["sakura", "window", "maximize", $w.address]},
                    {t: (if $w.floating then "Snap into place" else "Float" end), icon: "float",
                     run: ["hyprctl", "dispatch", "togglefloating", $a]},
                    {row: "Move to", chips: [range(1; 6) as $n |
                        {t: ($n | tostring), on: ($w.workspace.id == $n),
                         run: ["hyprctl", "dispatch", "movetoworkspacesilent", "\($n),\($a)"]}]},
                    {sep: true},
                    {t: "Close", icon: "close", danger: true, run: ["hyprctl", "dispatch", "closewindow", $a]}
                  ] }')" ;;
        style|mode)
            case "${1:-get}" in
                get) jq -r '.ui.windows // "tiling"' "$JSON" ;;
                tiling|free)
                    need_dir
                    json_edit --arg m "$1" '.ui.windows = $m'
                    windows_write_conf
                    if hypr_on; then
                        hyprctl reload >/dev/null 2>&1
                        # switch the windows that are already open too
                        local b
                        b=$(hyprctl clients -j | jq -r --arg m "$1" '
                            [ .[] | select(.mapped and .workspace.id > 0)
                                  | select(.class != "sakura-terminal" and .title != "app-launcher")
                                  | select(if $m == "free" then (.floating | not) else .floating end)
                                  | "dispatch " + (if $m == "free" then "setfloating" else "settiled" end) + " address:" + .address ]
                            | join(" ; ")')
                        [ -n "$b" ] && hyprctl --batch "$b" >/dev/null
                    fi
                    echo "$1" ;;
                *) die "usage: sakura window style tiling|free" ;;
            esac ;;
        *) die "usage: sakura window minimize|restore|maximize|close|menu|click|style" ;;
    esac
}

# Quick menu (right-click the gear in the top bar), like right-clicking Start
# on Windows: shortcuts to everything plus power. Shown at the mouse.
cmd_menu() {
    case "${1:-start}" in
        start|quick)
            hypr_on || return 0
            local cur qm="$HOME/.config/hypr/scripts/qs_manager.sh"
            cur=$(hyprctl cursorpos -j)
            menu_show "$(jq -nc --argjson c "$cur" --arg qm "$qm" --arg user "$(jq -r '.user // empty' "$JSON" 2>/dev/null || true)" '
                def open($p): ["sakura", "open", $p];
                { x: $c.x, y: $c.y, place: "cursor", title: ("Sakura" + (if $user != "" then " · " + $user else "" end)),
                  items: [
                    {t: "Search", icon: "search", run: [$qm, "toggle", "search"]},
                    {t: "My apps", icon: "apps", run: open("apps")},
                    {t: "App Library", icon: "store", run: open("library")},
                    {t: "Task Manager", icon: "tasks", run: ["sakura", "tasks", "open"]},
                    {sep: true},
                    {t: "Terminal", icon: "term", run: ["hyprctl", "dispatch", "exec", "kitty"]},
                    {t: "Files", icon: "files", run: ["hyprctl", "dispatch", "exec", "nautilus"]},
                    {sep: true},
                    {t: "Settings", icon: "settings", run: open("home")},
                    {t: "Appearance", icon: "palette", run: open("appearance")},
                    {t: "Network & privacy", icon: "wifi", run: open("network")},
                    {t: "Display & power", icon: "display", run: open("display")},
                    {t: "System & updates", icon: "system", run: open("system")},
                    {sep: true},
                    {row: "Power", chips: [
                        {icon: "lock", tip: "Lock", run: ["bash", "-c", "~/.config/hypr/scripts/lock.sh"]},
                        {icon: "sleep", tip: "Sleep", run: ["systemctl", "suspend"]},
                        {icon: "logout", tip: "Log out", run: ["hyprctl", "dispatch", "exit"]},
                        {icon: "restart", tip: "Restart", run: ["systemctl", "reboot"]},
                        {icon: "power", tip: "Shut down", danger: true, run: ["systemctl", "poweroff"]}]}
                  ] }')" ;;
        *) die "usage: sakura menu start" ;;
    esac
}

# ---- Task Manager ------------------------------------------------------------
# `sakura tasks list` reads /proc once and compares with the last reading (kept
# in $RUN_DIR/tasks.prev), so CPU use is "since the last refresh", like Windows.
# Processes are grouped: apps (anything with a window, plus its child
# processes), background (yours, no window) and system (other users).
TASKS_PROTECTED='^(Hyprland|Xwayland|systemd|\(sd-pam\)|dbus-daemon|dbus-broker|dbus-broker-lau|pipewire|pipewire-pulse|wireplumber|login|greetd|sddm|polkit-agent-helper-1|sakura-net)$'

tasks_sample() {   # prints "S ..." (totals) then "P<TAB>pid<TAB>ppid<TAB>cpu<TAB>memKB<TAB>state<TAB>name" lines
    local prev="$RUN_DIR/tasks.prev" gpu=-1 f
    mkdir -p "$RUN_DIR"
    for f in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r "$f" ] && { gpu=$(cat "$f" 2>/dev/null || echo -1); break; }; done
    awk -v prevf="$prev" -v now="$(date +%s%N)" -v pagekb="$(( $(getconf PAGESIZE) / 1024 ))" -v gpu="$gpu" '
    BEGIN {
        OFS = "\t"
        while ((getline l < prevf) > 0) {
            split(l, f, " ")
            if (f[1] == "T") { pnow = f[2]; ptot = f[3]; pidle = f[4]; prx = f[5]; ptx = f[6]; prd = f[7]; pwr = f[8] }
            else if (f[1] == "P") pt[f[2]] = f[3]
        }
        close(prevf)
        getline l < "/proc/stat"; split(l, c, " "); tot = 0; for (i = 2; i <= 9; i++) tot += c[i]; idle = c[5] + c[6]
        ncpu = 0; while ((getline l < "/proc/stat") > 0) if (l ~ /^cpu[0-9]/) ncpu++
        close("/proc/stat")
        while ((getline l < "/proc/meminfo") > 0) { split(l, m, " "); mi[m[1]] = m[2] }
        close("/proc/meminfo")
        rx = 0; tx = 0
        while ((getline l < "/proc/net/dev") > 0) {
            if (index(l, ":") == 0) continue
            split(l, a, ":"); gsub(/ /, "", a[1]); if (a[1] == "lo") continue
            split(a[2], v, " "); rx += v[1]; tx += v[9]
        }
        close("/proc/net/dev")
        rd = 0; wr = 0
        while ((getline l < "/proc/diskstats") > 0) {
            split(l, d, " ")
            if (d[3] ~ /^(sd[a-z]+|nvme[0-9]+n[0-9]+|mmcblk[0-9]+|vd[a-z]+)$/) { rd += d[6] * 512; wr += d[10] * 512 }
        }
        close("/proc/diskstats")
        getline l < "/proc/uptime"; split(l, u, " "); close("/proc/uptime")
        dt = (pnow != "" && now > pnow) ? (now - pnow) / 1e9 : 0
        dtot = (ptot != "" && tot > ptot) ? tot - ptot : 0
        print "T", now, tot, idle, rx, tx, rd, wr > prevf
    }
    {
        l = $0; p = index(l, "("); q = 0
        for (i = length(l); i > p; i--) if (substr(l, i, 1) == ")") { q = i; break }
        if (!p || !q) next
        pid = substr(l, 1, p - 2) + 0; name = substr(l, p + 1, q - p - 1)
        split(substr(l, q + 2), f, " ")
        if (pid == 2 || f[2] == 2) next          # kernel threads
        ticks = f[12] + f[13]
        print "P", pid, ticks > prevf
        cpu = (dtot > 0 && (pid in pt)) ? (ticks - pt[pid]) * 100 / dtot : 0
        if (cpu < 0) cpu = 0
        printf "P\t%d\t%d\t%.1f\t%d\t%s\t%s\n", pid, f[2], cpu, f[22] * pagekb, f[1], name
    }
    END {
        close(prevf)
        cpuall = dtot > 0 ? 100 * (1 - (idle - pidle) / dtot) : -1
        printf "S\t%.1f\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\n", cpuall, mi["MemTotal:"], mi["MemAvailable:"], mi["SwapTotal:"], mi["SwapFree:"], \
            (dt > 0 ? (rx - prx) / dt : 0), (dt > 0 ? (tx - ptx) / dt : 0), (dt > 0 ? (rd - prd) / dt : 0), (dt > 0 ? (wr - pwr) / dt : 0), ncpu, u[1], gpu
    }' /proc/[0-9]*/stat 2>/dev/null
}

tasks_json() {
    local raw ps clients
    raw=$(tasks_sample)
    # first reading (or a stale one): sample again so CPU numbers mean something
    if ! grep -q $'^S\t[0-9]' <<<"$raw"; then sleep 0.6; raw=$(tasks_sample); fi
    ps=$(ps -eo pid=,uid=,user=,args= 2>/dev/null | awk '{pid=$1; uid=$2; user=$3; $1=$2=$3=""; sub(/^ +/, ""); printf "%s\t%s\t%s\t%s\n", pid, uid, user, substr($0, 1, 300)}')
    clients=$( { hypr_on && hyprctl clients -j 2>/dev/null; } || echo '[]')
    jq -n --arg raw "$raw" --arg ps "$ps" --argjson clients "$clients" --argjson me "$(id -u)" --arg prot "$TASKS_PROTECTED" '
        ($raw | split("\n") | map(select(length > 0) | split("\t"))) as $rows
        | ($rows | map(select(.[0] == "S")) | first) as $s
        | ($ps | split("\n") | map(select(length > 0) | split("\t") | {key: .[0], value: {uid: (.[1] | tonumber), user: (.[2] // "?"), cmd: (.[3] // "")}}) | from_entries) as $info
        | [ $rows[] | select(.[0] == "P")
            | {pid: (.[1] | tonumber), ppid: (.[2] | tonumber), cpu: (.[3] | tonumber), mem: (.[4] | tonumber), state: .[5], name: .[6]}
            | . + ($info[.pid | tostring] // {uid: -1, user: "?", cmd: ""}) ] as $procs
        | ($procs | group_by(.ppid) | map({key: (.[0].ppid | tostring), value: map(.pid)}) | from_entries) as $kids
        | ($procs | map({key: (.pid | tostring), value: .}) | from_entries) as $byPid
        | def tree($p): [$p] + ([$kids[$p | tostring][]? | tree(.)] | add // []);
          def sum($ps; f): [$ps[] | $byPid[tostring] | select(. != null) | f] | add // 0;
          def r1: . * 10 | round / 10;
        # apps: windows grouped by their process (skip Sakura itself)
          ($clients | map(select(.pid > 0 and .mapped and (.class // "") != "")) | group_by(.pid)
            | map({pid: .[0].pid, class: .[0].class, title: .[0].title, windows: length})
            | map(select(($byPid[.pid | tostring].name // "") | test("^(quickshell|qs)$") | not))) as $wins
        | ($wins | map(. as $w | tree($w.pid) | map(tostring)) | add // [] | map({key: ., value: true}) | from_entries) as $inApp
        | ($wins | group_by(.class) | map(
              (map(tree(.pid)) | add | unique) as $ps
              | {name: .[0].class, title: .[0].title, icon: (.[0].class | ascii_downcase), windows: (map(.windows) | add),
                 pids: $ps, count: ($ps | length), cpu: (sum($ps; .cpu) | r1), mem: sum($ps; .mem),
                 protected: false})) as $apps
        | def groupup($list): $list | group_by(.name) | map(
              {name: .[0].name, title: (((.[0].cmd // "") | split(" ") | first // "") | split("/") | last // ""), pids: map(.pid), count: length,
               cpu: (map(.cpu) | add | r1), mem: (map(.mem) | add), user: .[0].user,
               protected: (.[0].name | test($prot))});
          {
            cpu: ($s[1] | tonumber), cores: ($s[10] | tonumber), uptime: ($s[11] | tonumber | floor), gpu: ($s[12] | tonumber),
            mem: {total: ($s[2] | tonumber), used: (($s[2] | tonumber) - ($s[3] | tonumber)), swapTotal: ($s[4] | tonumber), swapUsed: (($s[4] | tonumber) - ($s[5] | tonumber))},
            net: {down: ($s[6] | tonumber), up: ($s[7] | tonumber)}, disk: {read: ($s[8] | tonumber), write: ($s[9] | tonumber)},
            processes: ($procs | length),
            apps: ($apps | sort_by(-.cpu, -.mem)),
            background: (groupup([$procs[] | select(.uid == $me and ($inApp[.pid | tostring] | not))]) | sort_by(-.cpu, -.mem)),
            system: (groupup([$procs[] | select(.uid != $me)]) | sort_by(-.cpu, -.mem))
          }'
}

cmd_tasks() {
    case "${1:-list}" in
        list) tasks_json ;;
        perf) tasks_json | jq -c 'del(.apps, .background, .system)' | jq -c --argjson t "$(cpu_temp)" '. + {temp: $t}' ;;
        end|kill)
            shift
            local force=false pid name uid bad="" sys="" ok=0
            [ "${1:-}" = "--force" ] && { force=true; shift; }
            [ $# -ge 1 ] || die "usage: sakura tasks end [--force] <pid>..."
            for pid in "$@"; do
                [[ "$pid" =~ ^[0-9]+$ ]] && [ "$pid" -gt 1 ] || die "bad process number: $pid"
                [ -d "/proc/$pid" ] || continue
                name=$(cat "/proc/$pid/comm" 2>/dev/null || true); uid=$(stat -c %u "/proc/$pid" 2>/dev/null || echo -1)
                if [[ "$name" =~ $TASKS_PROTECTED ]] || [ "$pid" = "$$" ]; then bad="$name"; continue; fi
                if [ "$uid" != "$(id -u)" ]; then sys="$name"; continue; fi
                if $force; then kill -KILL "$pid" 2>/dev/null && ok=$((ok + 1)); else kill -TERM "$pid" 2>/dev/null && ok=$((ok + 1)); fi
            done
            [ -n "$bad" ] && [ "$ok" = 0 ] && die "$bad keeps your desktop running, so Sakura won't end it"
            [ -n "$sys" ] && [ "$ok" = 0 ] && die "$sys is a system process; ending it needs admin rights"
            echo "ended $ok" ;;
        open) bash "$QS_MANAGER" toggle tasks ;;
        *) die "usage: sakura tasks list | perf | end [--force] <pid>... | open" ;;
    esac
}

# ---- debug: where does the time go? -----------------------------------------
# `sakura debug speed` times the sakura command itself, then opens Settings and
# reads the timing marks the shell writes to its log (Main.qml, Settings).
cmd_debug() {
    case "${1:-speed}" in
        speed)
            local now t0 c s e main log
            ms() { echo $(( $(date +%s%N) / 1000000 )); }
            tm() { local label="$1"; shift; s=$(ms); "$@" >/dev/null 2>&1; e=$(ms); printf '  %-28s %6d ms\n' "$label" $((e - s)); }
            echo "== this computer"
            echo "  $(nproc) threads, $(awk '/MemAvailable/{printf "%.1f", $2/1048576}' /proc/meminfo) GB RAM free, load $(cut -d' ' -f1-3 /proc/loadavg)"
            echo "  swap: $(awk '/SwapTotal/{t=$2} /SwapFree/{f=$2} END{ if (t == 0) print "none"; else printf "%.1f GB, %.1f GB used", t/1048576, (t-f)/1048576 }' /proc/meminfo)$(grep -q zram /proc/swaps 2>/dev/null && echo " (zram)")"
            echo "  quickshell: $(pgrep -f 'quickshell.*\.qml' 2>/dev/null | xargs -r ps -o rss= -p 2>/dev/null | awk '{n++; t+=$1} END{printf "%d processes, %.0f MB", n, t/1024}')"
            echo "  up $(awk '{printf "%dh %dm", $1/3600, $1%3600/60}' /proc/uptime)"
            # orphans: helper processes whose Quickshell parent is gone
            ps -eo pid=,ppid=,etimes=,args= 2>/dev/null | awk '
                { pid=$1; pp[pid]=$2; age[pid]=$3; $1=$2=$3=""; a[pid]=substr($0,4) }
                END {
                    for (p in a) {
                        k = ""
                        if (a[p] ~ /scripts\/quickshell\/watchers\//) k = "watcher"
                        else if (a[p] ~ /^dbus-monitor/) k = "dbus-monitor"
                        else if (a[p] ~ /bluetoothctl/ && a[p] !~ /^(timeout|bash|sh|awk|ps) /) k = "bluetoothctl"
                        if (k == "") continue
                        own = 0; q = pp[p]
                        for (n = 0; n < 12 && q > 1; n++) { if (a[q] ~ /quickshell.*\.qml/) { own = 1; break } q = pp[q] }
                        total[k]++; if (!own) { orphan[k]++; if (k == "bluetoothctl") bt = bt sprintf("\n    bluetoothctl pid %s, %d min old, parent: %s", p, age[p]/60, substr(a[pp[p]], 1, 60)) }
                    }
                    printf "  helpers: %d watchers, %d dbus-monitor, %d bluetoothctl; orphaned (shell gone): %d, %d, %d%s\n", \
                        total["watcher"], total["dbus-monitor"], total["bluetoothctl"], orphan["watcher"], orphan["dbus-monitor"], orphan["bluetoothctl"], bt
                }'
            echo "== what the load number is made of (5 quick looks)"
            local r=0 bl=0 i
            for i in 1 2 3 4 5; do
                r=$((r + $(awk '/procs_running/{print $2}' /proc/stat))); bl=$((bl + $(awk '/procs_blocked/{print $2}' /proc/stat))); sleep 0.2
            done
            echo "  on average $((r / 5)) running, $((bl / 5)) waiting on disk"
            ps -eo stat=,comm= 2>/dev/null | awk '$1 ~ /^D/ {n[$2]++} END {for (c in n) printf "  waiting on disk: %s (%d)\n", c, n[c]}' | head -5
            echo "== how long sakura commands take"
            tm "read the sakura script" bash -n "$0"
            for c in version "ui get" "look get" "profile get" status "apps list" stats "tasks list"; do
                # shellcheck disable=SC2086
                tm "sakura $c" "$0" $c
            done
            echo "== opening Settings (it will pop up for a few seconds)"
            main="$HOME/.config/hypr/scripts/quickshell/Main.qml"
            bash "$QS_MANAGER" close >/dev/null 2>&1; sleep 1
            t0=$(ms)
            bash "$QS_MANAGER" open sakura home >/dev/null 2>&1
            printf '  %-28s %6d ms\n' "open request sent" $(( $(ms) - t0 ))
            sleep 4
            log=$(qs log -p "$main" -t 400 2>/dev/null | grep -o 'sakura-timing [a-z-]* [0-9]*.*' | awk -v t0="$t0" '$3 >= t0')
            if [ -z "$log" ]; then
                echo "  (no timing marks found in the shell log; is Main running?)"
            else
                awk -v t0="$t0" '{ printf "  %-28s %6d ms after the click\n", $2 (NF > 3 ? " (" $4 ")" : ""), $3 - t0 }' <<<"$log"
            fi
            bash "$QS_MANAGER" close >/dev/null 2>&1
            echo "== busiest things while idle (over 3 seconds)"
            "$0" tasks list >/dev/null 2>&1; sleep 3
            "$0" tasks list 2>/dev/null | jq -r '[.apps[], .background[], .system[]] | sort_by(-.cpu) | .[:8][] | "  \(.cpu | tostring | .[0:5] | . + "%")\t\(.name) (\(.count))\t\((.mem / 1024) | floor) MB"' | column -t -s $'\t' || true
            echo "== warm-up (compiles popups in the background after login)"
            qs log -p "$main" -t 4000 2>/dev/null | grep -c 'sakura-timing warm' | awk '{print "  " ($1 > 0 ? "ran" : "has not run yet (wait 30 s after login)")}' || true
            ;;
        *) die "usage: sakura debug speed" ;;
    esac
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
  sakura apps catalog             the App Library (hand-picked apps by category)

  sakura coins list|search|add|remove|move   crypto watchlist (CoinGecko ids)
  sakura markets currency|alert-add|alert-remove

  sakura look get|set|reset       gaps, borders, rounding, blur, animations
  sakura theme mode|accent|style  colors from wallpaper or a color you pick
  sakura ui get|set               bar look/position, dock, clock, workspaces, UI scale
  sakura dock pin|unpin <id>      keep an app on the dock (google-chrome is pinned by default)
  sakura dock usage|forget <id>   the apps the dock shows (most used first)

  sakura rebuild [switch|boot|test|dry]   apply changes safely
  sakura rebuild-status           last rebuild result (JSON)
  sakura log [lines]              last rebuild/rollback log
  sakura widgets edit|add|remove|get   desktop widgets (Super+Shift+W to edit)
  sakura window minimize|restore|maximize|close|menu
  sakura window style tiling|free      how windows behave (free = like Windows)
  sakura menu start                    the quick menu (right-click the gear)
  sakura tasks list|perf|end <pid>|open   Task Manager (Ctrl+Shift+Esc)
  sakura style list|apply|save|export|import|delete   one-click looks
  sakura cursor list|set|size|color|import|remove     your mouse cursor
  sakura setup [open|done]        the first-login setup wizard
  sakura timezone get|list|set    your time zone (needs Apply)
  sakura language set <locale> | ime <lang> on|off   system language / Japanese, Chinese… typing
  sakura rollback                 go back to the previous system
  sakura clean [days]             free up space: delete versions older than N days (14)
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

  sakura keys list                every keyboard shortcut (JSON)
  sakura keys add "<mods>" <key> <command>    e.g. sakura keys add "SUPER" B firefox
  sakura keys set <id> "<mods>" <key>         change a shortcut's keys
  sakura keys off|on|remove <id>  turn a shortcut off/on, delete one you added
  sakura keys reset               all shortcuts back to default
  sakura input get|set|layouts|reset   layouts, typing, mouse & touchpad
  sakura startup list|apps|add|remove  apps that open when you log in

  sakura display get|set|keep|revert   screens (changes undo themselves unless kept)
  sakura display brightness <n> | night on|off|temp <k>
  sakura power get|profile|charge-limit|idle|lid
  sakura game on|off|toggle|status    Gaming Mode (Super+G)
  sakura phone status|enable|pair|ring|send …   Phone Link (KDE Connect)

  sakura sysinfo | specs          hardware + software info (JSON | text)
  sakura profile get|set|avatar   your profile (stored privately, never in git)
  sakura open [page]              open settings (home, profile, appearance, bar, keyboard,
                                  display, apps, markets, network, keys, system)
  sakura version
H
}

case "${1:-help}" in
    get)            shift; cmd_get "$@" ;;
    set)            shift; cmd_set "$@" ;;
    apps)           shift; cmd_apps "$@" ;;
    dock)           shift; cmd_dock "$@" ;;
    setup)          shift; cmd_setup "$@" ;;
    style|styles)   shift; cmd_style "$@" ;;
    widgets|widget) shift; cmd_widgets "$@" ;;
    window|windows) shift; cmd_window "$@" ;;
    menu) shift; cmd_menu "$@" ;;
    tasks|task|taskmanager) shift; cmd_tasks "$@" ;;
    debug) shift; cmd_debug "$@" ;;
    media)          cmd_media ;;
    lyrics)         shift; cmd_lyrics "$@" ;;
    weather)        shift; cmd_weather "$@" ;;
    stats)          cmd_stats ;;
    notes)          shift; cmd_notes "$@" ;;
    cursor|cursors) shift; cmd_cursor "$@" ;;
    timezone|tz)    shift; cmd_timezone "$@" ;;
    language|lang)  shift; cmd_language "$@" ;;
    coins)          shift; cmd_coins "$@" ;;
    rebuild)        shift; cmd_rebuild "$@" ;;
    rebuild-status) cmd_rebuild_status ;;
    log)            shift; cmd_log "$@" ;;
    rollback)       cmd_rollback ;;
    clean|gc)       shift; cmd_clean "$@" ;;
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
    keys)           shift; cmd_keys "$@" ;;
    input)          shift; cmd_input "$@" ;;
    startup)        shift; cmd_startup "$@" ;;
    display)        shift; cmd_display "$@" ;;
    power)          shift; cmd_power "$@" ;;
    game)           shift; cmd_game "$@" ;;
    phone)          shift; cmd_phone "$@" ;;
    can-sudo)       can_sudo && echo yes || echo no ;;
    path)           need_dir; echo "$DIR" ;;
    help|-h|--help) cmd_help ;;
    *)              die "unknown command '$1' (try: sakura help)" ;;
esac
