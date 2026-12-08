#!/usr/bin/env bash
# Crypto data for the top bar ticker + markets popup (CoinGecko, no API key)
#
#   crypto.sh coins    -> JSON array of your watchlist (price, % changes, 7d sparkline…)
#   crypto.sh global   -> JSON with total market cap, BTC dominance, fear & greed
#
# Results are cached so the bar and popup never hammer the API.

# ---- settings ---------------------------------------------------------------
# Your watchlist comes from sakura.json ("coins"), set it in Sakura settings
# or with `sakura coins add <id>`. IDs are the last part of a coin's URL on
# coingecko.com. This line is only the fallback if sakura.json can't be read.
COINS="bitcoin,ethereum,solana"
CURRENCY="usd"
for _d in "${SAKURA_DIR:-}" "$(readlink -f /etc/nixos 2>/dev/null)" "$HOME/nixos"; do
    if [ -n "$_d" ] && [ -f "$_d/sakura.json" ]; then
        _c=$(jq -r '(.coins // []) | join(",")' "$_d/sakura.json" 2>/dev/null)
        [ -n "$_c" ] && COINS="$_c"
        _cur=$(jq -r '.markets.currency // "usd"' "$_d/sakura.json" 2>/dev/null)
        [ -n "$_cur" ] && CURRENCY="$_cur"
        break
    fi
done
case "$CURRENCY" in
    eur) SYM="€" ;; gbp) SYM="£" ;; cad) SYM="C$" ;; aud) SYM="A$" ;;
    jpy) SYM="¥" ;; chf) SYM="CHF " ;; inr) SYM="₹" ;; *) SYM="$" ;;
esac
COINS_TTL=60      # seconds between price refreshes
GLOBAL_TTL=300    # seconds between global market refreshes
# -----------------------------------------------------------------------------

CACHE="${XDG_RUNTIME_DIR:-/tmp}/qs_crypto"
mkdir -p "$CACHE"

fresh() { [ -s "$1" ] && [ $(( $(date +%s) - $(stat -c %Y "$1") )) -lt "$2" ]; }

do_coins() {
    local f="$CACHE/coins.json"
    if ! fresh "$f" "$COINS_TTL"; then
        local raw
        raw=$(curl -s --max-time 10 -H "accept: application/json" \
            "https://api.coingecko.com/api/v3/coins/markets?vs_currency=${CURRENCY}&ids=${COINS}&sparkline=true&price_change_percentage=1h,24h,7d")
        if jq -e 'type == "array" and length > 0' >/dev/null 2>&1 <<<"$raw"; then
            # keep watchlist order + shrink the sparkline (168 hourly points -> ~56)
            jq -c --arg order "$COINS" --arg sym "$SYM" --arg cur "$CURRENCY" '
                ($order | split(",")) as $ids
                | map(. as $c | {
                    id, symbol: (.symbol | ascii_upcase), name, image, sym: $sym, cur: $cur,
                    rank: .market_cap_rank,
                    price: .current_price,
                    ch1h:  (.price_change_percentage_1h_in_currency  // 0),
                    ch24h: (.price_change_percentage_24h_in_currency // .price_change_percentage_24h // 0),
                    ch7d:  (.price_change_percentage_7d_in_currency  // 0),
                    high: .high_24h, low: .low_24h,
                    mcap: .market_cap, volume: .total_volume,
                    supply: .circulating_supply,
                    ath: .ath, athPct: .ath_change_percentage,
                    spark: ([.sparkline_in_7d.price // [] | to_entries[] | select(.key % 3 == 0) | .value] + [(.sparkline_in_7d.price // [])[-1]] | map(select(. != null))),
                    idx: ($ids | index($c.id))
                  })
                | sort_by(.idx) | map(del(.idx))
            ' <<<"$raw" > "$f.tmp" && mv "$f.tmp" "$f"
            # price alerts you set in Sakura → Markets
            command -v sakura >/dev/null && (sakura markets alerts-check >/dev/null 2>&1 &)
        fi
    fi
    if [ -s "$f" ]; then cat "$f"; else echo '[]'; fi
}

do_global() {
    local f="$CACHE/global.json"
    if ! fresh "$f" "$GLOBAL_TTL"; then
        local g fg
        g=$(curl -s --max-time 10 "https://api.coingecko.com/api/v3/global")
        fg=$(curl -s --max-time 10 "https://api.alternative.me/fng/?limit=1")
        jq -e . >/dev/null 2>&1 <<<"$fg" || fg='{}'
        if jq -e '.data.total_market_cap' >/dev/null 2>&1 <<<"$g"; then
            jq -nc --argjson g "$g" --argjson fg "$fg" --arg cur "$CURRENCY" --arg sym "$SYM" '{
                sym:       $sym,
                mcap:      ($g.data.total_market_cap[$cur] // 0),
                volume:    ($g.data.total_volume[$cur] // 0),
                mcapCh24h: ($g.data.market_cap_change_percentage_24h_usd // 0),
                btcDom:    ($g.data.market_cap_percentage.btc // 0),
                ethDom:    ($g.data.market_cap_percentage.eth // 0),
                coins:     ($g.data.active_cryptocurrencies // 0),
                fear:      (($fg.data[0].value // "0") | tonumber),
                fearText:  ($fg.data[0].value_classification // "")
            }' > "$f.tmp" 2>/dev/null && mv "$f.tmp" "$f"
        fi
    fi
    if [ -s "$f" ]; then cat "$f"; else echo '{}'; fi
}

case "$1" in
    coins)  do_coins ;;
    global) do_global ;;
    *) echo "usage: $(basename "$0") coins|global"; exit 1 ;;
esac
