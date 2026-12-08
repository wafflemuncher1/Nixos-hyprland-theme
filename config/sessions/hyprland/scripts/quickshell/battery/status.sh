#!/usr/bin/env bash
# Everything the battery center shows, as one JSON object (polled every 2s while it's open).

bat=$(ls -d "${SAKURA_POWER_DIR:-/sys/class/power_supply}"/BAT* 2>/dev/null | head -1)
rd() { cat "$1" 2>/dev/null; }

battery='null'
if [ -n "$bat" ]; then
    pct=$(rd "$bat/capacity"); status=$(rd "$bat/status")
    # energy_* (µWh) on most laptops, charge_* (µAh) on some
    now=$(rd "$bat/energy_now"); full=$(rd "$bat/energy_full"); design=$(rd "$bat/energy_full_design"); rate=$(rd "$bat/power_now")
    watts=$(awk -v r="${rate:-0}" 'BEGIN{printf "%.1f", r/1e6}')
    if [ -z "$now" ]; then
        now=$(rd "$bat/charge_now"); full=$(rd "$bat/charge_full"); design=$(rd "$bat/charge_full_design"); rate=$(rd "$bat/current_now")
        watts=$(awk -v r="${rate:-0}" -v v="$(rd "$bat/voltage_now")" 'BEGIN{printf "%.1f", r*v/1e12}')
    fi
    limit=$(rd "$bat/charge_control_end_threshold")
    battery=$(jq -nc --arg pct "${pct:-0}" --arg st "${status:-Unknown}" --arg now "${now:-0}" --arg full "${full:-0}" \
        --arg design "${design:-0}" --arg rate "${rate:-0}" --arg limit "${limit:-100}" --arg watts "${watts:-0}" '
        ($now|tonumber) as $n | ($full|tonumber) as $f | ($design|tonumber) as $d | ($rate|tonumber) as $r |
        ($limit|tonumber? // 100) as $lim |
        {percent: ($pct|tonumber), status: $st, limit: $lim,
         health: (if $d > 0 then ($f * 100 / $d | round) else null end),
         watts: ($watts | tonumber? // 0),
         minutes: (if $r <= 0 then null
                   elif $st == "Discharging" then ($n * 60 / $r | floor)
                   elif $st == "Charging" then ((([$f * $lim / 100, $f] | min) - $n) * 60 / $r | floor | if . < 0 then 0 else . end)
                   else null end)}')
fi

vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
mic=$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null)
sinks=$(pactl -f json list sinks 2>/dev/null | jq -c --arg def "$(pactl get-default-sink 2>/dev/null)" \
    '[.[] | {name, desc: (.description // .name), active: (.name == $def)}]' 2>/dev/null)
bright=$(brightnessctl -m 2>/dev/null | head -1 | cut -d, -f4 | tr -d '%')
profile=$(powerprofilesctl get 2>/dev/null)
profiles=$(powerprofilesctl list 2>/dev/null | sed -n 's/^[ *]*\([a-z-]*\):$/\1/p' | jq -R . | jq -sc . 2>/dev/null)

jq -nc --argjson battery "$battery" \
    --arg vol "$vol" --arg mic "$mic" --argjson sinks "${sinks:-[]}" \
    --arg bright "${bright:-}" --arg profile "${profile:-}" --argjson profiles "${profiles:-[]}" \
    --arg up "$(cut -d. -f1 /proc/uptime)" '
    def lvl: (capture("Volume: (?<v>[0-9.]+)") .v | tonumber * 100 | round) // 0;
    {battery: $battery,
     volume: {level: ($vol | lvl), muted: ($vol | test("MUTED"))},
     mic: {level: ($mic | lvl), muted: ($mic | test("MUTED")), present: ($mic != "")},
     sinks: $sinks,
     brightness: ($bright | tonumber? // -1),
     profile: $profile, profiles: $profiles,
     uptime: ($up | tonumber? // 0)}'
