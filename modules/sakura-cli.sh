#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════╗
# ║  sakura — the Sakura control command                             ║
# ║  The settings app calls this; you can also use it in a terminal. ║
# ║  Run `sakura help` for everything it can do.                     ║
# ╚══════════════════════════════════════════════════════════════════╝

set -uo pipefail

SECRETS_DIR="/etc/sakura/secrets"
APPLIED="/etc/sakura/applied.json"        # copy of sakura.json from the running system
RUN_DIR="${XDG_RUNTIME_DIR:-/tmp}/sakura"
mkdir -p "$RUN_DIR" && chmod 700 "$RUN_DIR" 2>/dev/null
REBUILD_LOG="$RUN_DIR/rebuild.log"
REBUILD_STATE="$RUN_DIR/rebuild.json"
LOCK="$RUN_DIR/rebuild.lock"

# settings that apply instantly and never need a rebuild
RUNTIME_KEYS='["coins","ui","version"]'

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
            rm -f "${XDG_RUNTIME_DIR:-/tmp}/qs_crypto/coins.json"
            jq -c '.coins' "$JSON"
            ;;
        remove|rm)
            [ $# -ge 1 ] || die "usage: sakura coins remove <coingecko-id>"
            local c; for c in "$@"; do json_edit --arg c "$c" '.coins = ((.coins // []) - [$c])'; done
            rm -f "${XDG_RUNTIME_DIR:-/tmp}/qs_crypto/coins.json"
            jq -c '.coins' "$JSON"
            ;;
        *) die "coins: list | add <id> | remove <id>" ;;
    esac
}

# ---- rebuild ----------------------------------------------------------------
write_state() {  # state message [mode]
    jq -nc --arg s "$1" --arg m "${2:-}" --arg mode "${3:-}" --arg t "$(date +%s)" \
        '{state: $s, message: $m, mode: $mode, time: ($t|tonumber)}' > "$REBUILD_STATE"
}

rebuild_running() { ! ( flock -n 9 ) 9>"$LOCK" 2>/dev/null; }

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

    # Same as the `update` alias: build as you, only activate as root.
    local rc args=("$mode" --flake "$DIR#$h")
    [ "$mode" != "dry-build" ] && args+=(--sudo)
    nixos-rebuild "${args[@]}" >> "$REBUILD_LOG" 2>&1; rc=$?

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
            ($cur[0] | delpaths([$rt[] | [.]])) as $c | ($old[0] | delpaths([$rt[] | [.]])) as $o |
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

cmd_help() {
    cat <<'H'
sakura — Sakura control

  sakura get [.path]              show settings (all, or one part like .apps)
  sakura set <.path> <json>       change a setting

  sakura apps list                apps you've added
  sakura apps search <words>      search nixpkgs
  sakura apps add <pkg>           add an app (then rebuild)
  sakura apps remove <pkg>        remove an app (then rebuild)

  sakura coins list|add|remove    crypto watchlist (CoinGecko ids)

  sakura rebuild [switch|boot|test|dry]   apply changes safely
  sakura rebuild-status           last rebuild result (JSON)
  sakura log [lines]              last rebuild/rollback log
  sakura rollback                 go back to the previous system
  sakura generations              list system versions (JSON)

  sakura save [message]           commit + push your config to GitHub
  sakura status                   system info + unapplied changes (JSON)

  sakura secrets list             stored keys (names only, never values)
  sakura secrets set <name>       store a key (value from stdin)
  sakura secrets import-vpn <f>   import a WireGuard .conf (Proton, Mullvad…)
  sakura secrets remove <name>
  sakura vpn-scan [folder]        find WireGuard .conf files in Downloads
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
    generations)    cmd_generations ;;
    save)           shift; cmd_save "$@" ;;
    status)         cmd_status ;;
    secrets)        shift; cmd_secrets "$@" ;;
    vpn-scan)       shift; cmd_vpn_scan "$@" ;;
    can-sudo)       can_sudo && echo yes || echo no ;;
    path)           need_dir; echo "$DIR" ;;
    help|-h|--help) cmd_help ;;
    *)              die "unknown command '$1' (try: sakura help)" ;;
esac
