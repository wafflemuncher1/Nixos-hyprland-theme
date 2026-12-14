//@ pragma UseQApplication
// Sakura desktop widgets: glass cards on your wallpaper (behind windows).
// Layout: ~/.config/hypr/settings.json → "widgets" (written by `sakura widgets`).
// Super + Shift + W toggles edit mode: drag to move, S/M/L to resize, gear for
// options, × to remove, + Add widget, Done (or Esc).
// Also draws every Sakura right-click menu: the desktop (right-click the
// wallpaper), windows (Super + right-click, via `sakura window menu`) and the
// dock. The menu format is described next to IpcHandler below.
// NOTE: no curly braces above the imports, not even in comments. Quickshell
// stops reading imports at the first line with one, and then the widget
// types can't be found ("NotesWidget is not a type").
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "widgets"

Scope {
    id: root

    Connections {
        target: Quickshell
        function onReloadCompleted() { Quickshell.inhibitReloadPopup() }
        function onReloadFailed(errorString) { Quickshell.inhibitReloadPopup() }
    }

    MatugenColors { id: theme }

    // ------------------------------------------------------------- settings
    readonly property var defaults: ({ enabled: true, editing: false, items: [
        { id: "clock", type: "clock", x: 0.04, y: 0.08, size: "m", opts: {} },
        { id: "nowplaying", type: "nowplaying", x: 0.04, y: 0.66, size: "m", opts: {} },
        { id: "lyrics", type: "lyrics", x: 0.62, y: 0.6, size: "m", opts: {} }] })
    property var cfg: defaults
    readonly property var items: cfg.items || []
    readonly property bool editing: cfg.editing === true
    // Widget-wide look from Appearance; a widget's own non-empty pick wins
    function mergeLook(opts) {
        let r = Object.assign({}, cfg.look || {});
        let o = opts || {};
        for (let k in o) if (o[k] !== "" && o[k] !== null && o[k] !== undefined) r[k] = o[k];
        return r;
    }
    function has(t) { return items.some(i => i.type === t); }

    Process {
        id: settingsReader
        command: ["bash", "-c", "cat ~/.config/hypr/settings.json 2>/dev/null || echo '{}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let p = JSON.parse(this.text || "{}");
                    root.cfg = Object.assign({}, root.defaults, p.widgets || {});
                } catch (e) {}
            }
        }
    }
    Process {
        id: settingsWatcher
        command: ["bash", "-c", "while [ ! -f ~/.config/hypr/settings.json ]; do sleep 1; done; inotifywait -qq -e modify,close_write,moved_to,delete_self ~/.config/hypr/settings.json"]
        running: true
        onExited: { settingsReader.running = false; settingsReader.running = true; running = false; running = true; }
    }
    function sakura(args) { Quickshell.execDetached(["sakura"].concat(args)); }

    // ------------------------------------------------------------- right-click menus
    property var menu: null
    // Open one from anywhere: qs -p <this file> ipc call menu popup '<url-encoded json>'
    //   {x, y (screen coords), place: cursor|above|left|right, title,
    //    items: [{t, icon, run: [argv] or runs: [[argv], ...], danger, on, dim}, {sep: true},
    //            {row, chips: [{t, on, run}]}]}
    IpcHandler {
        target: "menu"
        // spec is URL-encoded JSON (raw JSON gets split up by the qs command line)
        // not "show": that word is a qs ipc command itself, so the call never got here
        function popup(spec: string): void {
            try { root.openMenu(JSON.parse(spec.trim().startsWith("%") ? decodeURIComponent(spec) : spec)); } catch (e) { console.warn("menu: bad spec", e); }
        }
        function close(): void { root.menu = null; }
    }
    function openMenu(m) {
        if (!m || !m.items || m.items.length === 0) return;
        m = Object.assign({}, m);
        let scr = Quickshell.screens.find(q => m.x >= q.x && m.x < q.x + q.width && m.y >= q.y && m.y < q.y + q.height) || Quickshell.screens[0];
        if (!scr) return;
        m.screen = scr.name; m.lx = m.x - scr.x; m.ly = m.y - scr.y;
        menu = m;
    }
    function runItem(it) {
        menu = null;
        if (!it) return;
        if (Array.isArray(it.run) && it.run.length) Quickshell.execDetached(it.run);
        for (let r of (Array.isArray(it.runs) ? it.runs : [])) if (Array.isArray(r) && r.length) Quickshell.execDetached(r);
    }
    function desktopMenu(scr, lx, ly) {
        let shown = cfg.enabled !== false;
        openMenu({ x: scr.x + lx, y: scr.y + ly, place: "cursor", items: [
            { t: "Change wallpaper", icon: "wall", run: ["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle wallpaper"] },
            { t: "Edit widgets", icon: "widgets", run: ["sakura", "widgets", "edit", "on"] },
            { t: shown ? "Hide widgets" : "Show widgets", icon: shown ? "eyeoff" : "eye", run: ["sakura", "widgets", "show", shown ? "off" : "on"] },
            { sep: true },
            { t: "Terminal", icon: "term", run: ["hyprctl", "dispatch", "exec", "kitty"] },
            { t: "Files", icon: "files", run: ["hyprctl", "dispatch", "exec", "nautilus"] },
            { sep: true },
            { t: "Appearance", icon: "palette", run: ["sakura", "open", "appearance"] },
            { t: "Settings", icon: "settings", run: ["sakura", "open"] }] });
    }
    readonly property var menuIcons: ({
        min: 0xF05B0, max: 0xF05AF, float: 0xF0E57, close: 0xF05AD, new: 0xF0415, pin: 0xF0403, unpin: 0xF0404,
        remove: 0xF01B4, wall: 0xF02E9, widgets: 0xF056E, eye: 0xF0208, eyeoff: 0xF0209, term: 0xF018D,
        files: 0xF024B, palette: 0xF03D8, settings: 0xF0493, win: 0xF0614, restore: 0xF05B2,
        search: 0xF0349, apps: 0xF003B, store: 0xF04DC, tasks: 0xF0127, wifi: 0xF05A9, display: 0xF0379,
        system: 0xF06B0, lock: 0xF033E, sleep: 0xF0904, logout: 0xF0343, restart: 0xF0709, power: 0xF0425,
        kill: 0xF015C })
    function menuIcon(k) { let c = menuIcons[k]; return c ? String.fromCodePoint(c) : ""; }

    // ------------------------------------------------------------- media + lyrics
    property var media: ({ status: "none" })
    property real mediaAt: 0
    property real pos: 0
    property var lyrics: ({ lines: [] })
    property string lyricsKey: ""
    readonly property bool wantMedia: cfg.enabled !== false && (has("nowplaying") || has("lyrics"))
    Process {
        id: mediaCmd
        command: ["sakura", "media"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let m = JSON.parse(this.text);
                    root.media = m; root.mediaAt = Date.now(); root.pos = m.position || 0;
                    let key = (m.artist || "") + "|" + (m.title || "");
                    if ((m.status === "playing" || m.status === "paused") && m.title && key !== root.lyricsKey && root.has("lyrics")) {
                        root.lyricsKey = key;
                        root.lyrics = { lines: [], loading: true };
                        lyricsCmd.command = ["sakura", "lyrics", m.artist || "", m.title, m.album || "", String(Math.round(m.length || 0))];
                        lyricsCmd.running = false; lyricsCmd.running = true;
                    }
                } catch (e) {}
            }
        }
    }
    Timer { interval: root.media.status === "playing" ? 1000 : 3000; repeat: true; running: root.wantMedia; triggeredOnStart: true; onTriggered: if (!mediaCmd.running) mediaCmd.running = true }
    // smooth position between polls, so lyrics land on time
    Timer { interval: 250; repeat: true; running: root.wantMedia && root.media.status === "playing"; onTriggered: root.pos = (root.media.position || 0) + (Date.now() - root.mediaAt) / 1000 }
    Process {
        id: lyricsCmd
        stdout: StdioCollector { onStreamFinished: { try { root.lyrics = JSON.parse(this.text); } catch (e) { root.lyrics = { lines: [] }; } } }
    }

    // ------------------------------------------------------------- weather
    property var weather: ({})       // "city|units" → data
    property var weatherQueue: []
    readonly property var weatherKeys: {
        let k = [];
        for (let i of items) if (i.type === "weather" && i.opts && i.opts.city) { let key = i.opts.city + "|" + (i.opts.units || "f"); if (k.indexOf(key) < 0) k.push(key); }
        return k;
    }
    onWeatherKeysChanged: refreshWeather()
    function refreshWeather() { weatherQueue = weatherKeys.slice(); nextWeather(); }
    function nextWeather() {
        if (weatherCmd.running || weatherQueue.length === 0) return;
        let key = weatherQueue[0]; weatherQueue = weatherQueue.slice(1);
        weatherCmd.key = key;
        weatherCmd.command = ["sakura", "weather", key.split("|")[0], key.split("|")[1]];
        weatherCmd.running = true;
    }
    Process {
        id: weatherCmd
        property string key: ""
        stdout: StdioCollector {
            onStreamFinished: {
                let w = Object.assign({}, root.weather);
                try { w[weatherCmd.key] = JSON.parse(this.text); } catch (e) { w[weatherCmd.key] = { error: "Couldn't load weather" }; }
                root.weather = w;
            }
        }
        onExited: Qt.callLater(root.nextWeather)
    }
    Timer { interval: 15 * 60 * 1000; repeat: true; running: root.weatherKeys.length > 0; onTriggered: root.refreshWeather() }

    // ------------------------------------------------------------- stats + notes
    property var stats: ({})
    Process { id: statsCmd; command: ["sakura", "stats"]; stdout: StdioCollector { onStreamFinished: { try { root.stats = JSON.parse(this.text); } catch (e) {} } } }
    Timer { interval: 3000; repeat: true; running: root.has("stats") && root.cfg.enabled !== false; triggeredOnStart: true; onTriggered: if (!statsCmd.running) statsCmd.running = true }
    property var notes: ({ note: "", todos: [] })
    Process { id: notesCmd; command: ["sakura", "notes", "get"]; running: true; stdout: StdioCollector { onStreamFinished: { try { root.notes = JSON.parse(this.text); } catch (e) {} } } }
    function refreshNotes() { notesCmd.running = false; notesCmd.running = true; }

    // ------------------------------------------------------------- sizes
    readonly property var baseSize: ({
        clock: [380, 170], nowplaying: [420, 150], lyrics: [460, 240], weather: [360, 200],
        calendar: [310, 320], stats: [370, 150], notes: [330, 340] })
    readonly property var sizeK: ({ s: 0.8, m: 1, l: 1.25 })
    readonly property var typeInfo: [
        { type: "clock", label: "Clock", icon: "󰥔" }, { type: "nowplaying", label: "Now Playing", icon: "󰎈" },
        { type: "lyrics", label: "Lyrics", icon: "󰎆" }, { type: "weather", label: "Weather", icon: "󰖕" },
        { type: "calendar", label: "Calendar", icon: "󰃭" }, { type: "stats", label: "System stats", icon: "󰍛" },
        { type: "notes", label: "Notes & to-do", icon: "󰎚" }]

    // one row of options in the gear panel
    component Choice: Row {
        id: ch
        property string wid: ""
        property string label: ""
        property string key: ""
        property var choices: []        // [[value, text], …]
        property string current: ""
        spacing: 6
        Text { width: 84; anchors.verticalCenter: parent.verticalCenter; text: ch.label; font.family: "JetBrains Mono"; font.pixelSize: 11; font.weight: Font.Bold; color: theme.subtext0 }
        Repeater {
            model: ch.choices
            delegate: Rectangle {
                required property var modelData
                width: cT.implicitWidth + 16; height: 26; radius: 13
                color: ch.current === modelData[0] ? theme.pink : Qt.rgba(theme.surface0.r, theme.surface0.g, theme.surface0.b, 0.8)
                Text { id: cT; anchors.centerIn: parent; text: modelData[1]; font.family: "JetBrains Mono"; font.pixelSize: 11; font.weight: Font.Bold; color: ch.current === modelData[0] ? theme.crust : theme.text }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.sakura(["widgets", "opt", ch.wid, ch.key, modelData[0]]) }
            }
        }
    }

    // pick a color for one part of a widget: theme ("Auto"), a swatch, or any hex
    component ColorRow: Column {
        id: cr
        property string wid: ""
        property string label: ""
        property string key: ""
        property string current: ""
        readonly property var swatches: ["#ffffff", "#e6e6e6", "#1a1a1a", "#000000", "#ff8fb1", "#f5c2e7", "#cba6f7", "#89b4fa", "#00f5d4", "#a6e3a1", "#f9e2af", "#fab387", "#f38ba8"]
        function set(v) { root.sakura(["widgets", "opt", cr.wid, cr.key, v]); }
        spacing: 6
        Text { text: cr.label; font.family: "JetBrains Mono"; font.pixelSize: 11; font.weight: Font.Bold; color: theme.subtext0 }
        Flow {
            width: 340
            spacing: 5
            Rectangle {
                width: autoT.implicitWidth + 14; height: 22; radius: 11
                color: cr.current === "" ? theme.pink : Qt.rgba(theme.surface0.r, theme.surface0.g, theme.surface0.b, 0.8)
                Text { id: autoT; anchors.centerIn: parent; text: "Auto"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.weight: Font.Bold; color: cr.current === "" ? theme.crust : theme.text }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cr.set("") }
            }
            Repeater {
                model: cr.swatches
                delegate: Rectangle {
                    required property var modelData
                    width: 22; height: 22; radius: 11
                    color: modelData
                    border.width: cr.current.toLowerCase() === modelData ? 3 : 1
                    border.color: cr.current.toLowerCase() === modelData ? theme.pink : Qt.rgba(1, 1, 1, 0.25)
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cr.set(modelData) }
                }
            }
            Rectangle {
                width: 78; height: 22; radius: 11
                color: Qt.rgba(theme.surface0.r, theme.surface0.g, theme.surface0.b, 0.8)
                border.width: 1; border.color: hexIn.activeFocus ? theme.pink : "transparent"
                TextInput {
                    id: hexIn
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 6
                    verticalAlignment: TextInput.AlignVCenter
                    text: cr.current
                    maximumLength: 7
                    font.family: "JetBrains Mono"; font.pixelSize: 10; color: theme.text
                    onAccepted: { let t = text.trim(); if (t !== "" && t[0] !== "#") t = "#" + t; if (t === "" || /^#[0-9a-fA-F]{6}$/.test(t)) cr.set(t); }
                    Text { visible: !hexIn.text && !hexIn.activeFocus; anchors.verticalCenter: parent.verticalCenter; text: "#hex"; font: hexIn.font; color: theme.overlay1 }
                }
            }
        }
    }

    // One widget, drawn the same in normal and edit mode
    component Host: Loader {
        id: host
        property var item: ({})
        property real sc: 1          // screen scale
        property bool editing: false
        // Theme colors with this widget's own text / accent / background picks on top
        // Global widget look (from Appearance / styles) with this widget's own picks on top
        readonly property var o: root.mergeLook(item.opts)
        readonly property var cc: {
            function hex(v) { return typeof v === "string" && /^#[0-9a-fA-F]{6}$/.test(v) ? v : ""; }
            function a(col, al) { return Qt.rgba(col.r, col.g, col.b, al); }
            let t = hex(o.textColor), ac = hex(o.accentColor);
            let tc = t !== "" ? Qt.lighter(t, 1.0) : theme.text;
            let bg = (o.bg === undefined || o.bg === null) ? 55 : Number(o.bg);
            return {
                base: theme.base, crust: theme.crust, surface0: theme.surface0, surface1: theme.surface1,
                mauve: theme.mauve, peach: theme.peach, green: theme.green, red: theme.red, blue: theme.blue,
                text: tc,
                subtext0: t !== "" ? a(tc, 0.72) : theme.subtext0,
                overlay1: t !== "" ? a(tc, 0.55) : theme.overlay1,
                overlay0: t !== "" ? a(tc, 0.4) : theme.overlay0,
                pink: ac !== "" ? Qt.lighter(ac, 1.0) : theme.pink,
                cardAlpha: Math.max(0, Math.min(100, bg)) / 100
            };
        }
        readonly property real k: sc * (root.sizeK[item.size] || 1)
        readonly property var bs: root.baseSize[item.type] || [300, 150]
        width: bs[0] * k; height: bs[1] * k
        sourceComponent: ({
            clock: clockC, nowplaying: npC, lyrics: lyC, weather: weC, calendar: caC, stats: stC, notes: noC
        })[item.type] || null
        Component { id: clockC; ClockWidget { c: host.cc; k: host.k; opts: host.item.opts || {} } }
        Component { id: npC; NowPlayingWidget { c: host.cc; k: host.k; opts: host.item.opts || {}; media: root.media; pos: root.pos } }
        Component { id: lyC; LyricsWidget { c: host.cc; k: host.k; opts: host.item.opts || {}; media: root.media; lyrics: root.lyrics; pos: root.pos } }
        Component { id: weC; WeatherWidget { c: host.cc; k: host.k; opts: host.item.opts || {}; weather: root.weather[(host.item.opts && host.item.opts.city || "") + "|" + (host.item.opts && host.item.opts.units || "f")] || {} } }
        Component { id: caC; CalendarWidget { c: host.cc; k: host.k; opts: host.item.opts || {} } }
        Component { id: stC; StatsWidget { c: host.cc; k: host.k; opts: host.item.opts || {}; stats: root.stats } }
        Component { id: noC; NotesWidget { c: host.cc; k: host.k; opts: host.item.opts || {}; notes: root.notes; editing: host.editing; onChanged: root.refreshNotes() } }
    }

    // ------------------------------------------------------------- windows
    Variants {
        model: Quickshell.screens
        delegate: Component {
            Scope {
                id: perScreen
                required property var modelData
                readonly property string primary: Quickshell.screens.length ? Quickshell.screens[0].name : ""
                readonly property var mine: root.items.filter(i => (i.screen || primary) === modelData.name)
                Scaler { id: scaler; currentWidth: perScreen.modelData.width; currentHeight: perScreen.modelData.height }
                readonly property real sc: scaler.s(100) / 100
                function mediaHidden(it) {
                    return (it.type === "nowplaying" || it.type === "lyrics") && !(root.media.status === "playing" || root.media.status === "paused");
                }

                // on the wallpaper, behind windows
                PanelWindow {
                    screen: perScreen.modelData
                    // always there (even with no widgets) so right-clicking the wallpaper works
                    visible: !root.editing
                    WlrLayershell.namespace: "sakura-widgets"
                    WlrLayershell.layer: WlrLayer.Bottom
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
                    exclusionMode: ExclusionMode.Ignore
                    anchors { top: true; bottom: true; left: true; right: true }
                    color: "transparent"
                    MouseArea {   // the empty desktop
                        anchors.fill: parent
                        acceptedButtons: Qt.RightButton
                        onClicked: mouse => root.desktopMenu(perScreen.modelData, mouse.x, mouse.y)
                    }
                    Repeater {
                        model: root.cfg.enabled !== false ? perScreen.mine : []
                        delegate: Host {
                            required property var modelData
                            item: modelData
                            sc: perScreen.sc
                            x: Math.min(modelData.x * parent.width, parent.width - width)
                            y: Math.min(modelData.y * parent.height, parent.height - height)
                            opacity: perScreen.mediaHidden(modelData) ? 0 : 1
                            visible: opacity > 0
                            Behavior on opacity { NumberAnimation { duration: 400 } }
                        }
                    }
                }

                // right-click menu: over everything; a click anywhere else closes it
                PanelWindow {
                    id: menuWin
                    screen: perScreen.modelData
                    readonly property var m: root.menu && root.menu.screen === perScreen.modelData.name ? root.menu : null
                    visible: m !== null
                    WlrLayershell.namespace: "sakura-menu"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                    exclusionMode: ExclusionMode.Ignore
                    anchors { top: true; bottom: true; left: true; right: true }
                    color: "transparent"
                    readonly property real k: perScreen.sc
                    function s(v) { return Math.round(v * k); }
                    property int hi: -1
                    onMChanged: hi = -1
                    readonly property var rows: m ? m.items : []
                    function step(d) {
                        let n = rows.length; if (!n) return;
                        let i = hi;
                        for (let t = 0; t < n; t++) { i = (i + d + n) % n; if (!rows[i].sep && !rows[i].row) { hi = i; return; } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.AllButtons
                        onPressed: root.menu = null
                    }
                    Item {
                        anchors.fill: parent
                        focus: menuWin.visible
                        Keys.onEscapePressed: root.menu = null
                        Keys.onUpPressed: menuWin.step(-1)
                        Keys.onDownPressed: menuWin.step(1)
                        Keys.onReturnPressed: if (menuWin.hi >= 0) root.runItem(menuWin.rows[menuWin.hi])
                    }

                    Rectangle {
                        id: mbox
                        readonly property real px: menuWin.m ? menuWin.m.lx : 0
                        readonly property real py: menuWin.m ? menuWin.m.ly : 0
                        readonly property string place: menuWin.m ? (menuWin.m.place || "cursor") : "cursor"
                        readonly property real pad: menuWin.s(6)
                        width: menuWin.s(220)
                        height: mcol.implicitHeight + pad * 2
                        radius: menuWin.s(14)
                        color: Qt.rgba(theme.crust.r, theme.crust.g, theme.crust.b, 0.97)
                        border.width: 1
                        border.color: Qt.rgba(theme.pink.r, theme.pink.g, theme.pink.b, 0.28)
                        function clampX(v) { return Math.max(menuWin.s(6), Math.min(parent.width - width - menuWin.s(6), v)); }
                        function clampY(v) { return Math.max(menuWin.s(6), Math.min(parent.height - height - menuWin.s(6), v)); }
                        x: place === "above" ? clampX(px - width / 2)
                         : place === "right" ? clampX(px + menuWin.s(12))
                         : place === "left" ? clampX(px - width - menuWin.s(12))
                         : (px + width + menuWin.s(4) > parent.width ? clampX(px - width) : clampX(px + menuWin.s(2)))
                        y: place === "above" ? clampY(py - height - menuWin.s(12))
                         : (place === "right" || place === "left") ? clampY(py - height / 2)
                         : (py + height + menuWin.s(4) > parent.height ? clampY(py - height) : clampY(py + menuWin.s(2)))
                        // pop in
                        scale: menuWin.visible ? 1 : 0.94
                        opacity: menuWin.visible ? 1 : 0
                        transformOrigin: place === "above" ? Item.Bottom : Item.TopLeft
                        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 90 } }
                        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }   // clicks on the box don't close it

                        Column {
                            id: mcol
                            x: mbox.pad; y: mbox.pad
                            width: mbox.width - mbox.pad * 2
                            spacing: menuWin.s(1)

                            Text {
                                visible: !!(menuWin.m && menuWin.m.title)
                                width: parent.width
                                leftPadding: menuWin.s(10); topPadding: menuWin.s(4); bottomPadding: menuWin.s(6)
                                text: menuWin.m && menuWin.m.title ? menuWin.m.title : ""
                                elide: Text.ElideRight
                                font.family: "JetBrains Mono"; font.pixelSize: menuWin.s(10); font.weight: Font.Black
                                color: theme.overlay1
                            }

                            Repeater {
                                model: menuWin.rows
                                delegate: Item {
                                    id: mi
                                    required property var modelData
                                    required property int index
                                    width: mcol.width
                                    height: modelData.sep ? menuWin.s(9) : (modelData.row ? menuWin.s(40) : menuWin.s(34))

                                    Rectangle {   // divider
                                        visible: !!mi.modelData.sep
                                        anchors.centerIn: parent
                                        width: parent.width - menuWin.s(16); height: 1
                                        color: Qt.rgba(theme.text.r, theme.text.g, theme.text.b, 0.1)
                                    }

                                    Rectangle {   // normal item
                                        visible: !mi.modelData.sep && !mi.modelData.row
                                        anchors.fill: parent
                                        radius: menuWin.s(9)
                                        readonly property bool lit: miMa.containsMouse || menuWin.hi === mi.index
                                        readonly property color tint: mi.modelData.danger ? theme.red : theme.pink
                                        color: lit ? Qt.rgba(tint.r, tint.g, tint.b, 0.18) : "transparent"
                                        Row {
                                            anchors.verticalCenter: parent.verticalCenter
                                            x: menuWin.s(10)
                                            spacing: menuWin.s(10)
                                            Text {
                                                width: menuWin.s(18)
                                                anchors.verticalCenter: parent.verticalCenter
                                                horizontalAlignment: Text.AlignHCenter
                                                text: root.menuIcon(mi.modelData.icon)
                                                font.family: "Iosevka Nerd Font"; font.pixelSize: menuWin.s(15)
                                                color: mi.modelData.danger ? theme.red : (mi.modelData.on ? theme.pink : theme.subtext0)
                                            }
                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: mcol.width - menuWin.s(48)
                                                elide: Text.ElideRight
                                                text: mi.modelData.t || ""
                                                font.family: "JetBrains Mono"; font.pixelSize: menuWin.s(12); font.weight: mi.modelData.on ? Font.Black : Font.Bold
                                                color: mi.modelData.danger ? theme.red : (mi.modelData.dim ? theme.overlay1 : theme.text)
                                            }
                                        }
                                        MouseArea {
                                            id: miMa
                                            anchors.fill: parent
                                            enabled: !mi.modelData.sep && !mi.modelData.row
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onEntered: menuWin.hi = mi.index
                                            onClicked: root.runItem(mi.modelData)
                                        }
                                    }

                                    Item {   // a row of small buttons (e.g. Move to: 1 2 3 4 5, or power icons)
                                        id: chipRow
                                        visible: !!mi.modelData.row
                                        anchors.fill: parent
                                        property string tip: ""
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            x: menuWin.s(10)
                                            text: chipRow.tip || mi.modelData.row || ""
                                            font.family: "JetBrains Mono"; font.pixelSize: menuWin.s(11); font.weight: Font.Bold
                                            color: theme.subtext0
                                        }
                                        Row {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.right: parent.right; anchors.rightMargin: menuWin.s(6)
                                            spacing: menuWin.s(4)
                                            Repeater {
                                                model: mi.modelData.chips || []
                                                delegate: Rectangle {
                                                    id: chip
                                                    required property var modelData
                                                    readonly property bool iconOnly: !!chip.modelData.icon
                                                    readonly property color tint: chip.modelData.danger ? theme.red : theme.pink
                                                    width: menuWin.s(iconOnly ? 28 : 24); height: menuWin.s(iconOnly ? 28 : 24); radius: menuWin.s(8)
                                                    color: chip.modelData.on ? theme.pink : (chMa.containsMouse ? Qt.rgba(tint.r, tint.g, tint.b, 0.25) : Qt.rgba(theme.text.r, theme.text.g, theme.text.b, 0.07))
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: chip.iconOnly ? root.menuIcon(chip.modelData.icon) : chip.modelData.t
                                                        font.family: chip.iconOnly ? "Iosevka Nerd Font" : "JetBrains Mono"
                                                        font.pixelSize: menuWin.s(chip.iconOnly ? 15 : 11); font.weight: Font.Black
                                                        color: chip.modelData.on ? theme.crust : (chMa.containsMouse && chip.modelData.danger ? theme.red : theme.text)
                                                    }
                                                    MouseArea {
                                                        id: chMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                        onContainsMouseChanged: chipRow.tip = containsMouse ? (chip.modelData.tip || "") : ""
                                                        onClicked: root.runItem(chip.modelData)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // edit mode: over everything, drag things around
                PanelWindow {
                    id: editWin
                    screen: perScreen.modelData
                    visible: root.editing
                    WlrLayershell.namespace: "sakura-widgets-edit"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                    exclusionMode: ExclusionMode.Ignore
                    anchors { top: true; bottom: true; left: true; right: true }
                    color: "transparent"
                    property string optsFor: ""

                    Rectangle {
                        anchors.fill: parent
                        color: Qt.rgba(0, 0, 0, 0.45)
                        focus: true
                        Keys.onEscapePressed: root.sakura(["widgets", "edit", "off"])
                        // grid dots
                        Canvas {
                            anchors.fill: parent; opacity: 0.25
                            onPaint: { let g = getContext("2d"); g.fillStyle = "#ffffff"; let st = width / 50; for (let x = st; x < width; x += st) for (let y = st; y < height; y += st) g.fillRect(x, y, 1.5, 1.5); }
                        }
                        MouseArea { anchors.fill: parent; onClicked: editWin.optsFor = "" }
                    }

                    Repeater {
                        model: perScreen.mine
                        delegate: Item {
                            id: frame
                            required property var modelData
                            property real dx: 0
                            property real dy: 0
                            z: editWin.optsFor === modelData.id ? 100 : 0   // its options panel goes over other widgets
                            onModelDataChanged: { dx = 0; dy = 0; }
                            width: host.width; height: host.height
                            x: Math.max(0, Math.min(modelData.x * editWin.width + dx, editWin.width - width))
                            y: Math.max(0, Math.min(modelData.y * editWin.height + dy, editWin.height - height))

                            Host { id: host; item: frame.modelData; sc: perScreen.sc; editing: true }
                            Rectangle {
                                anchors.fill: parent; anchors.margins: -4
                                radius: 26 * host.k; color: "transparent"
                                border.width: 2; border.color: dragMa.pressed || dragMa.containsMouse ? theme.pink : Qt.rgba(1, 1, 1, 0.35)
                            }
                            MouseArea {
                                id: dragMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                property point start
                                onPressed: m => { start = Qt.point(m.x, m.y); editWin.optsFor = ""; }
                                onPositionChanged: m => { if (pressed) { frame.dx += m.x - start.x; frame.dy += m.y - start.y; } }
                                onReleased: {
                                    // snap to a 1% grid
                                    let fx = Math.round(frame.x / editWin.width * 100) / 100, fy = Math.round(frame.y / editWin.height * 100) / 100;
                                    root.sakura(["widgets", "move", frame.modelData.id, String(Math.max(0, Math.min(1, fx))), String(Math.max(0, Math.min(1, fy)))]);
                                }
                            }
                            // controls
                            Row {
                                anchors.bottom: parent.top; anchors.bottomMargin: 8
                                anchors.right: parent.right
                                spacing: 4
                                Repeater {
                                    model: ["s", "m", "l"]
                                    delegate: Rectangle {
                                        required property var modelData
                                        width: 28; height: 26; radius: 8
                                        color: frame.modelData.size === modelData ? theme.pink : Qt.rgba(theme.crust.r, theme.crust.g, theme.crust.b, 0.9)
                                        Text { anchors.centerIn: parent; text: modelData.toUpperCase(); font.family: "JetBrains Mono"; font.pixelSize: 11; font.weight: Font.Black; color: frame.modelData.size === modelData ? theme.crust : theme.text }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.sakura(["widgets", "size", frame.modelData.id, modelData]) }
                                    }
                                }
                                Rectangle {
                                    width: 28; height: 26; radius: 8
                                    color: editWin.optsFor === frame.modelData.id ? theme.pink : Qt.rgba(theme.crust.r, theme.crust.g, theme.crust.b, 0.9)
                                    Text { anchors.centerIn: parent; text: "󰒓"; font.family: "Iosevka Nerd Font"; font.pixelSize: 14; color: editWin.optsFor === frame.modelData.id ? theme.crust : theme.text }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: editWin.optsFor = editWin.optsFor === frame.modelData.id ? "" : frame.modelData.id }
                                }
                                Rectangle {
                                    width: 28; height: 26; radius: 8
                                    color: xMa.containsMouse ? theme.red : Qt.rgba(theme.crust.r, theme.crust.g, theme.crust.b, 0.9)
                                    Text { anchors.centerIn: parent; text: "×"; font.pixelSize: 17; font.weight: Font.Black; color: xMa.containsMouse ? theme.crust : theme.text }
                                    MouseArea { id: xMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.sakura(["widgets", "remove", frame.modelData.id]) }
                                }
                            }
                            Text {
                                anchors.bottom: parent.top; anchors.bottomMargin: 12; anchors.left: parent.left
                                text: (root.typeInfo.find(t => t.type === frame.modelData.type) || {}).label || ""
                                font.family: "JetBrains Mono"; font.pixelSize: 12; font.weight: Font.Black; color: "#ffffff"
                            }

                            // options
                            Rectangle {
                                visible: editWin.optsFor === frame.modelData.id
                                z: 10
                                readonly property bool above: frame.y + frame.height + height + 20 > editWin.height
                                y: above ? -height - 44 : frame.height + 10
                                x: Math.min(0, editWin.width - frame.x - width - 10)
                                width: 370; height: optCol.implicitHeight + 24; radius: 14
                                color: Qt.rgba(theme.crust.r, theme.crust.g, theme.crust.b, 0.97)
                                border.width: 1; border.color: Qt.rgba(theme.pink.r, theme.pink.g, theme.pink.b, 0.4)
                                MouseArea { anchors.fill: parent }
                                Column {
                                    id: optCol
                                    anchors.fill: parent; anchors.margins: 12
                                    spacing: 10
                                    readonly property var o: root.mergeLook(frame.modelData.opts)
                                    ColorRow { wid: frame.modelData.id; label: "Text color"; key: "textColor"; current: optCol.o.textColor || "" }
                                    ColorRow { wid: frame.modelData.id; label: "Highlight color"; key: "accentColor"; current: optCol.o.accentColor || "" }
                                    Choice { wid: frame.modelData.id; label: "Background"; key: "bg"; choices: [["0", "None"], ["30", "Light"], ["55", "Glass"], ["80", "Dark"], ["95", "Solid"]]; current: String(optCol.o.bg === undefined ? 55 : optCol.o.bg) }
                                    Choice { wid: frame.modelData.id; visible: frame.modelData.type === "clock"; label: "Style"; key: "style"; choices: [["digital", "Digital"], ["analog", "Analog"], ["words", "Words"]]; current: optCol.o.style || "digital" }
                                    Choice { wid: frame.modelData.id; visible: frame.modelData.type === "clock"; label: "24-hour"; key: "h24"; choices: [["false", "Off"], ["true", "On"]]; current: String(optCol.o.h24 === true) }
                                    Choice { wid: frame.modelData.id; visible: frame.modelData.type === "clock"; label: "Seconds"; key: "seconds"; choices: [["false", "Off"], ["true", "On"]]; current: String(optCol.o.seconds === true) }
                                    Choice { wid: frame.modelData.id; visible: frame.modelData.type === "weather"; label: "Units"; key: "units"; choices: [["f", "°F"], ["c", "°C"]]; current: optCol.o.units || "f" }
                                    Choice { wid: frame.modelData.id; visible: frame.modelData.type === "calendar"; label: "Week starts"; key: "weekStart"; choices: [["sun", "Sunday"], ["mon", "Monday"]]; current: optCol.o.weekStart || "sun" }
                                    Column {
                                        visible: frame.modelData.type === "weather"
                                        spacing: 6
                                        Text { text: "City (nothing is detected, type it)"; font.family: "JetBrains Mono"; font.pixelSize: 11; font.weight: Font.Bold; color: theme.subtext0 }
                                        Rectangle {
                                            width: 276; height: 32; radius: 9
                                            color: Qt.rgba(theme.surface0.r, theme.surface0.g, theme.surface0.b, 0.8)
                                            border.width: 1; border.color: cityIn.activeFocus ? theme.pink : "transparent"
                                            TextInput {
                                                id: cityIn
                                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                                verticalAlignment: TextInput.AlignVCenter
                                                text: optCol.o.city || ""
                                                maximumLength: 60
                                                font.family: "JetBrains Mono"; font.pixelSize: 12; color: theme.text
                                                onAccepted: root.sakura(["widgets", "opt", frame.modelData.id, "city", text.trim()])
                                            }
                                        }
                                        Text { text: "Press Enter to save"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: theme.overlay1 }
                                    }
                                }
                            }
                        }
                    }

                    // toolbar (bottom, so it doesn't cover widgets near the top)
                    Rectangle {
                        id: toolbar
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom; anchors.bottomMargin: 40
                        width: tb.implicitWidth + 28; height: 58; radius: 18
                        color: Qt.rgba(theme.crust.r, theme.crust.g, theme.crust.b, 0.96)
                        border.width: 1; border.color: Qt.rgba(theme.pink.r, theme.pink.g, theme.pink.b, 0.35)
                        Row {
                            id: tb
                            anchors.centerIn: parent
                            spacing: 8
                            Text { anchors.verticalCenter: parent.verticalCenter; text: "Widgets  "; font.family: "JetBrains Mono"; font.pixelSize: 14; font.weight: Font.Black; color: theme.text }
                            Repeater {
                                model: root.typeInfo
                                delegate: Rectangle {
                                    required property var modelData
                                    width: addRow.implicitWidth + 18; height: 36; radius: 11
                                    color: aMa.containsMouse ? Qt.rgba(theme.pink.r, theme.pink.g, theme.pink.b, 0.22) : Qt.rgba(theme.surface0.r, theme.surface0.g, theme.surface0.b, 0.7)
                                    Row {
                                        id: addRow
                                        anchors.centerIn: parent; spacing: 6
                                        Text { text: modelData.icon; font.family: "Iosevka Nerd Font"; font.pixelSize: 15; color: theme.pink; anchors.verticalCenter: parent.verticalCenter }
                                        Text { text: modelData.label; font.family: "JetBrains Mono"; font.pixelSize: 11; font.weight: Font.Bold; color: theme.text; anchors.verticalCenter: parent.verticalCenter }
                                    }
                                    MouseArea { id: aMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.sakura(["widgets", "add", modelData.type]) }
                                }
                            }
                            Item { width: 6; height: 1 }
                            Rectangle {
                                width: doneT.implicitWidth + 28; height: 36; radius: 11
                                color: theme.pink
                                Text { id: doneT; anchors.centerIn: parent; text: "Done"; font.family: "JetBrains Mono"; font.pixelSize: 12; font.weight: Font.Black; color: theme.crust }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.sakura(["widgets", "edit", "off"]) }
                            }
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: toolbar.top; anchors.bottomMargin: 10
                        text: "Drag to move  ·  S / M / L to resize  ·  gear for options  ·  Esc when done"
                        font.family: "JetBrains Mono"; font.pixelSize: 12; color: Qt.rgba(1, 1, 1, 0.75)
                    }
                }
            }
        }
    }
}
