#!/usr/bin/env bash
# Runs once when Hyprland starts (exec-once), never on lock/unlock:
# plays the Sakura intro, then starts the bar, dock and the rest of the shell.
# Turn the intro off in Sakura → Appearance → Motion (settings.json "intro").
Q="$HOME/.config/hypr/scripts/quickshell"
# leftovers from a previous session (watchers whose shell is gone)
pkill -f "scripts/quickshell/watchers/" 2>/dev/null
pkill -u "$USER" -f "dbus-monitor.*org\.(bluez|mpris)" 2>/dev/null

intro=$(jq -r 'if .intro == false then "off" else "on" end' "$HOME/.config/hypr/settings.json" 2>/dev/null || echo on)
if [ "$intro" = on ] && [ -f "$Q/Intro.qml" ]; then
    # timeout: if anything goes wrong, the desktop still comes up
    timeout 12 quickshell -p "$Q/Intro.qml" >/dev/null 2>&1
fi

for part in Main TopBar Floating Dock Widgets; do
    if ! pgrep -f "quickshell.*${part}\.qml" >/dev/null; then
        quickshell -p "$Q/$part.qml" >/dev/null 2>&1 &
        disown
    fi
done
