---
title: Settings app
date: 2026-12-13
tags: [sakura, qml, settings]
---

# Settings app

File: `config/sessions/hyprland/scripts/quickshell/sakura/SakuraSettings.qml` (one big file, about 6,300 lines). Opened with `sakura open [page]` or from search.

## Pages

| Constant | Page |
|---|---|
| `pHome` 0 | Home |
| `pProfile` 1 | Profile |
| `pLook` 2 | Appearance (tabs: Styles, Colors, Windows, See-through, Cursor, Motion) |
| `pBar` 3 | Bar & Dock (+ Desktop widgets card) |
| `pKeyboard` 4 | Keyboard & Input (+ Language card) |
| `pDisplay` 5 | Display & Power |
| `pPhone` 6 | Phone Link |
| `pLibrary` 7 | App Library |
| `pApps` 8 | My Apps (grid with uninstall) |
| `pMarkets` 9 | Markets |
| `pNetwork` 10 | Network & Privacy |
| `pKeys` 11 | Keys & VPN |
| `pSystem` 12 | System (rebuild, free up space, generations) |
| `pAbout` 13 | About Sakura |

There is also a first-login setup wizard (`setupMode`).

## Pages are built only while open

Each page (and the wizard) sits in a `Loader` with `active: window.tab === window.pX`, so only the open page exists; leaving a page throws it away. That took the window from ~2,550 items to ~210 and creating it from ~300-575 ms to ~10-90 ms (server numbers). Rules that keep it working:

- **Never use a page's ids from outside that page** (shared functions, other pages). The page may not exist. To set or clear a text box from shared code, give the `Field` a `key` and call `window.fieldSet("key", "text")`. To read values, have the page pass them in (e.g. `saveProfile({name: pfName.text, ...})`).
- Data lives in `window` properties and is fetched in `onTabChanged` for the page being opened, so a page can fill itself from them in `Component.onCompleted`.
- Inline `component` declarations go at the root of the file, not inside a page.

## Building blocks (inline components)

`Card`, `Btn` (supports `confirm` for click-twice), `Field`, `Segmented`, `Toggle`, `Stepper` (`displayScale` for percent), `SettingRow`, `ColorPick` (hex, fallback, swatches, `resetLabel`, emits `chosen`), `Empty`, `LookPage` (scrolling 1 or 2 column grid), `StyleTile`.

Everything scales through `window.s(px)`. Colors come from `window.pink`, `window.text`, `window.alpha(color, a)` etc.

## Running commands

- `Cmd { id: x }` then `x.go([...], (code, out, err) => ...)`. If a new request comes in while one is running, the newest one is queued (older pending ones are dropped). Never kill a running Process: killed processes eat their callbacks, which once made search show no apps.
- `enqueue([...], callback)` runs commands one after another, for settings that must apply in order.
- Errors: `toast(message, true)`.

## Search

- The settings window has its own "Find a setting" box: each page has a `keys:` string of search words.
- The app launcher search (`search/SakuraSearch.qml`) has its own list of settings entries (`t`, `sub`, `page`, `w`).

Add search words to both when adding a setting.

Related: [Appearance and styles](appearance.md), [Sakura CLI](sakura-cli.md), [Testing](testing.md)
