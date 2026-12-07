#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════╗
# ║  sakura — the Sakura control command                             ║
# ║  The settings app calls this; you can also use it in a terminal. ║
# ║  Run `sakura help` for everything it can do.                     ║
# ╚══════════════════════════════════════════════════════════════════╝

set -uo pipefail

SECRETS_DIR="/etc/sakura/secrets"
RUN_DIR="${XDG_RUNTIME_DIR:-/tmp}/sakura"
mkdir -p "$RUN_DIR"
REBUILD_LOG="$RUN_DIR/rebuild.log"
REBUILD_STATE="$RUN_DIR/rebuild.json"
LOCK="$RUN_DIR/rebuild.lock"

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
            # Search the SAME nixpkgs your system is built from
            nixc search --inputs-from "$DIR" nixpkgs "$@" --json 2>/dev/null | jq -c '
                to_entries
                | map({
                    attr: (.key | split(".") | .[2:] | join(".")),
                    name: .value.pname,
                    version: .value.version,
                    description: .value.description
                  })
                | .[:60]' || echo '[]'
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
write_state() {  # state message
    jq -nc --arg s "$1" --arg m "${2:-}" --arg t "$(date +%s)" '{state: $s, message: $m, time: ($t|tonumber)}' > "$REBUILD_STATE"
}

cmd_rebuild() {
    need_dir
    local mode="${1:-switch}"
    case "$mode" in switch|boot|test|dry-build) ;; dry) mode="dry-build" ;; *) die "rebuild: switch | boot | test | dry" ;; esac
    local h; h=$(host); [ -n "$h" ] || h=$(hostname)

    exec 9>"$LOCK"
    flock -n 9 || die "a rebuild is already running"

    : > "$REBUILD_LOG"
    write_state running "Rebuilding ($mode)…"
    {
        echo "==> config: $DIR  host: $h  mode: $mode"
        echo "==> staging files for the flake (git add -A)"
        git -C "$DIR" add -A
        echo "==> nixos-rebuild $mode"
    } >> "$REBUILD_LOG" 2>&1

    local rc
    if [ "$mode" = "dry-build" ]; then
        nixos-rebuild dry-build --flake "$DIR#$h" >> "$REBUILD_LOG" 2>&1; rc=$?
    else
        sudo -n nixos-rebuild "$mode" --flake "$DIR#$h" >> "$REBUILD_LOG" 2>&1; rc=$?
        if [ $rc -ne 0 ] && grep -q "a password is required\|sudo: a terminal" "$REBUILD_LOG"; then
            echo "==> sudo needs a password, asking with a popup" >> "$REBUILD_LOG"
            pkexec nixos-rebuild "$mode" --flake "$DIR#$h" >> "$REBUILD_LOG" 2>&1; rc=$?
        fi
    fi

    if [ $rc -eq 0 ]; then
        echo "==> done ✓" >> "$REBUILD_LOG"
        write_state success "Rebuild finished"
        command -v notify-send >/dev/null && notify-send -a "Sakura" "Rebuild finished" "Your system is up to date."
    else
        echo "==> FAILED (exit $rc). Your system was NOT changed." >> "$REBUILD_LOG"
        write_state failed "Rebuild failed, nothing was changed"
        command -v notify-send >/dev/null && notify-send -u critical -a "Sakura" "Rebuild failed" "Nothing was changed. Check the log in settings."
    fi
    return $rc
}

cmd_rebuild_status() {
    if [ -f "$REBUILD_STATE" ]; then cat "$REBUILD_STATE"; else echo '{"state":"idle","message":"","time":0}'; fi
}

cmd_rollback() {
    sudo -n nixos-rebuild switch --rollback 2>&1 || pkexec nixos-rebuild switch --rollback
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
    local msg="${*:-Update from Sakura settings}"
    git -C "$DIR" add -A
    if git -C "$DIR" diff --cached --quiet; then echo "nothing to save"; else git -C "$DIR" commit -q -m "$msg" && echo "committed: $msg"; fi
    git -C "$DIR" pull --rebase -q origin "$(git -C "$DIR" branch --show-current)" || die "pull failed, sort it out in a terminal"
    git -C "$DIR" push -q && echo "pushed ✓"
}

# ---- status (for the System tab) --------------------------------------------
cmd_status() {
    need_dir
    local gen dirty branch ver
    gen=$(readlink /nix/var/nix/profiles/system 2>/dev/null | sed -E 's/.*system-([0-9]+)-link/\1/')
    dirty=$(git -C "$DIR" status --porcelain 2>/dev/null | wc -l)
    branch=$(git -C "$DIR" branch --show-current 2>/dev/null)
    ver=$(nixos-version 2>/dev/null)
    jq -nc --arg dir "$DIR" --arg host "$(host)" --arg gen "$gen" --arg dirty "$dirty" \
          --arg branch "$branch" --arg ver "$ver" --argjson rb "$(cmd_rebuild_status)" \
          '{dir: $dir, host: $host, generation: $gen, uncommitted: ($dirty|tonumber), branch: $branch, nixos: $ver, rebuild: $rb}'
}

# ---- secrets ----------------------------------------------------------------
cmd_secrets() {
    local sub="${1:-list}"; shift || true
    case "$sub" in
        list)
            # names only, never values
            sudo -n find "$SECRETS_DIR" -maxdepth 1 -type f -printf '%f\n' 2>/dev/null | sort | jq -R . | jq -sc .
            ;;
        set)
            [ $# -eq 1 ] || die "usage: echo VALUE | sakura secrets set <name>"
            valid_name "$1" || die "secret names: letters, numbers, . _ - only"
            local val; val=$(cat)
            [ -n "$val" ] || die "no value given on stdin"
            sudo -n install -d -m 700 "$SECRETS_DIR"
            printf '%s' "$val" | sudo -n install -m 600 /dev/stdin "$SECRETS_DIR/$1" && echo "saved secret '$1'"
            ;;
        import-vpn)
            [ $# -ge 1 ] || die "usage: sakura secrets import-vpn <file.conf> [name]"
            local f="$1" name="${2:-}"
            [ -f "$f" ] || die "file not found: $f"
            grep -q '^\[Interface\]' "$f" && grep -q '^PrivateKey' "$f" && grep -q '^\[Peer\]' "$f" \
                || die "that doesn't look like a WireGuard .conf (needs [Interface], PrivateKey and [Peer])"
            [ -n "$name" ] || name=$(basename "$f" .conf | tr -cd 'A-Za-z0-9_-' | cut -c1-15)
            [ -n "$name" ] || name="vpn"
            sudo -n install -d -m 700 "$SECRETS_DIR"
            sudo -n install -m 600 "$f" "$SECRETS_DIR/vpn-$name.conf" || die "couldn't save it (sudo failed)"
            echo "imported VPN profile '$name' → $SECRETS_DIR/vpn-$name.conf"
            echo "you can delete the original file now: $f"
            ;;
        remove|rm)
            [ $# -eq 1 ] || die "usage: sakura secrets remove <name>"
            valid_name "$1" || die "bad name"
            sudo -n rm -f "$SECRETS_DIR/$1" && echo "removed '$1'"
            ;;
        *) die "secrets: list | set <name> | import-vpn <file> [name] | remove <name>" ;;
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

  sakura coins list|add|remove    crypto watchlist (CoinGecko ids)

  sakura rebuild [switch|boot|test|dry]   apply changes safely
  sakura rebuild-status           last rebuild result (JSON)
  sakura rollback                 go back to the previous system
  sakura generations              list system versions (JSON)

  sakura save [message]           commit + push your config to GitHub
  sakura status                   system info (JSON)

  sakura secrets list             secret names (never values)
  sakura secrets set <name>       store a secret from stdin
  sakura secrets import-vpn <f>   import a WireGuard .conf (Proton, Mullvad…)
  sakura secrets remove <name>
H
}

case "${1:-help}" in
    get)            shift; cmd_get "$@" ;;
    set)            shift; cmd_set "$@" ;;
    apps)           shift; cmd_apps "$@" ;;
    coins)          shift; cmd_coins "$@" ;;
    rebuild)        shift; cmd_rebuild "$@" ;;
    rebuild-status) cmd_rebuild_status ;;
    rollback)       cmd_rollback ;;
    generations)    cmd_generations ;;
    save)           shift; cmd_save "$@" ;;
    status)         cmd_status ;;
    secrets)        shift; cmd_secrets "$@" ;;
    path)           need_dir; echo "$DIR" ;;
    help|-h|--help) cmd_help ;;
    *)              die "unknown command '$1' (try: sakura help)" ;;
esac
