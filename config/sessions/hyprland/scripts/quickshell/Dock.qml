//@ pragma UseQApplication
// Sakura dock: your most-used apps plus whatever is open.
//   click        → open it, jump to it, or minimize it if it's already in front
//                  (several windows: click again to go to the next one)
//   middle click → open another window
//   right click  → menu (drawn by Widgets.qml): its windows, new window,
//                  minimize / restore, pin, close
//   More         → Sakura Search
// Minimized windows (Super + H) sit on "special:minimized"; their dots are hollow.
// Settings live in ~/.config/hypr/settings.json → "dock" (Sakura → Bar & Dock)
// and are picked up live. In "hover" mode it hides until the mouse touches the
// screen edge.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Variants {
    model: Quickshell.screens

    delegate: Component {
        PanelWindow {
            id: dock
            required property var modelData
            screen: modelData

            Connections {
                target: Quickshell
                function onReloadCompleted() { Quickshell.inhibitReloadPopup() }
                function onReloadFailed(errorString) { Quickshell.inhibitReloadPopup() }
            }

            // ---------------------------------------------------------- settings
            property bool enabledSetting: true
            property string mode: "hover"          // hover | always
            // Which edge is read once, before the window appears: a layer window
            // can't move to another edge while it's open, so changing the side
            // restarts the dock instead (that's what made it vanish on the sides).
            FileView { id: firstRead; path: Quickshell.env("HOME") + "/.config/hypr/settings.json"; blockLoading: true }
            readonly property string startSide: {
                try {
                    let p = ((JSON.parse(firstRead.text() || "{}") || {}).dock || {}).position;
                    return (p === "left" || p === "right") ? p : "bottom";
                } catch (e) { return "bottom"; }
            }
            readonly property string side: startSide   // bottom | left | right
            property bool indicators: true
            property int count: 6
            property bool barBottom: false
            property string mainHex: ""
            property string accentHex: ""
            property real bgAlpha: 0.75

            readonly property bool vertical: side !== "bottom"
            readonly property bool always: mode === "always"

            Scaler { id: scaler; currentWidth: dock.screen ? dock.screen.width : 1920; currentHeight: dock.screen ? dock.screen.height : 1080 }
            function s(v) { return scaler.s(v); }

            MatugenColors { id: theme }
            readonly property bool hasMain: /^#[0-9a-fA-F]{6}$/.test(mainHex)
            readonly property bool hasAccent: /^#[0-9a-fA-F]{6}$/.test(accentHex)
            readonly property color bg: hasMain ? mainHex : theme.base
            readonly property color accent: hasAccent ? accentHex : theme.pink
            readonly property bool bgLight: (0.2126 * bg.r + 0.7152 * bg.g + 0.0722 * bg.b) > 0.55
            readonly property color fg: hasMain ? (bgLight ? "#1a1a1a" : "#f2f2f2") : theme.text
            function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

            // ---------------------------------------------------------- geometry
            readonly property int iconSize: s(40)
            readonly property int cell: s(50)
            readonly property int pad: s(7)
            readonly property int thick: cell + pad * 2      // the dock's own thickness
            readonly property int gap: s(8)                  // space between dock and screen edge
            readonly property int room: s(56)                // transparent space for the tooltip
            readonly property int strip: 3

            WlrLayershell.namespace: "sakura-dock"
            // floats over everything (windows and the bar); never pushes windows aside
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            visible: enabledSetting

            anchors {
                bottom: dock.side === "bottom"
                left: dock.side !== "right"
                right: dock.side !== "left"
                top: dock.vertical
            }
            implicitHeight: vertical ? 0 : thick + gap + room
            implicitWidth: vertical ? thick + gap + room : 0

            // only these parts take the mouse; the rest is see-through
            mask: Region {
                item: edgeStrip
                Region { item: dock.shown ? hitArea : edgeStrip }
            }

            // ---------------------------------------------------------- show / hide
            // One HoverHandler on `stage`, the parent of everything. It used to
            // sit on a sibling *under* the icons, and the icons' own hover (for
            // tooltips) hid the mouse from it: moving onto an icon looked like
            // leaving, so the dock vanished before you could click.
            // Input only reaches this window through the mask (edge strip, plus
            // the dock's area while it's out), so "mouse is in" means exactly that.
            property bool up: false                 // popped out (hover mode)
            property bool fullscreenApp: false      // a video/game is fullscreen: stay out of the way
            readonly property bool pointerIn: anyHover.hovered
            readonly property bool shown: (always && !fullscreenApp) || up
            onPointerInChanged: {
                if (pointerIn) { hideDelay.stop(); if (!shown) edgeTouched(); }
                else if (up) hideDelay.restart();
            }
            onShownChanged: if (shown) { poll(); usageCmd.running = true; }
            Timer { id: hideDelay; interval: 700; onTriggered: if (!dock.pointerIn && !grace.running) dock.up = false }
            Timer { id: grace; interval: 1200; onTriggered: if (!dock.pointerIn) hideDelay.restart() }   // time to reach the dock
            property bool edgeCheck: false
            function edgeTouched() { edgeCheck = true; poll(); }

            // slide distance: 0 = out, 1 = tucked away past the edge
            property real tuck: shown ? 0 : 1
            Behavior on tuck { NumberAnimation { duration: 260; easing.type: dock.shown ? Easing.OutCubic : Easing.InCubic } }

            // ---------------------------------------------------------- data
            property var apps: []          // from `sakura startup apps`
            property var usage: ({})       // {appId: launches}
            property var clients: []       // from `hyprctl clients -j`
            property var items: []         // what the dock shows

            property var pinMap: ({})   // app id on the dock → how it's saved in "pinned"
            property var pinned: ["google-chrome"]   // always shown first (right-click → Pin / Unpin)
            readonly property var fallbackIds: ["google-chrome", "com.google.Chrome", "firefox", "kitty", "org.gnome.Nautilus", "thunar", "nemo", "code", "spotify", "discord", "vesktop", "obsidian", "steam"]

            function appForClass(cls) {
                let c = String(cls || "").toLowerCase();
                if (c === "") return null;
                for (let a of apps) {
                    let id = a.id.toLowerCase();
                    if ((a.wm || "").toLowerCase() === c || id === c || id.endsWith("." + c)) return a;
                }
                for (let a of apps) {
                    let bin = String(a.cmd || "").split(" ")[0].split("/").pop().toLowerCase();
                    if (a.name.toLowerCase() === c || bin === c) return a;
                }
                return null;
            }

            function rebuild() {
                let byId = {};
                for (let a of apps) byId[a.id] = a;

                // group open windows by app
                let groups = {};
                for (let w of clients) {
                    if (!w.mapped || w.hidden || !w.workspace || !w.class) continue;
                    w.minimized = w.workspace.name === dock.minWs;
                    if (w.workspace.id < 1 && !w.minimized) continue;
                    let a = appForClass(w.class);
                    let key = a ? a.id : "class:" + w.class;
                    if (!groups[key]) groups[key] = { app: a || { id: key, name: w.class, icon: String(w.class).toLowerCase(), cmd: "" }, wins: [] };
                    groups[key].wins.push(w);
                }
                for (let k in groups) groups[k].wins.sort((x, y) => x.focusHistoryID - y.focusHistoryID);

                // pinned first, then most used, topped up with common apps you have
                let ids = [], pm = {};
                for (let p of pinned) {
                    let a = byId[p] || appForClass(p) || (p === "google-chrome" ? (byId["com.google.Chrome"] || byId["google-chrome-stable"]) : null);
                    if (a && ids.indexOf(a.id) < 0) { ids.push(a.id); pm[a.id] = p; }
                }
                pinMap = pm;
                for (let id of Object.keys(usage).filter(id => byId[id] && usage[id] > 0).sort((x, y) => usage[y] - usage[x])) {
                    if (ids.length >= Math.max(count, pinned.length)) break;
                    if (ids.indexOf(id) < 0) ids.push(id);
                }
                for (let f of fallbackIds) {
                    if (ids.length >= count) break;
                    if (byId[f] && ids.indexOf(f) < 0) ids.push(f);
                }

                let out = ids.map(id => ({ kind: "app", app: byId[id], wins: groups[id] ? groups[id].wins : [] }));
                let extra = Object.keys(groups).filter(k => ids.indexOf(k) < 0).map(k => ({ kind: "app", app: groups[k].app, wins: groups[k].wins }));
                if (extra.length) out = out.concat([{ kind: "sep" }]).concat(extra);
                out.push({ kind: "sep" });
                out.push({ kind: "more" });
                items = out;
            }

            function poll() { clientsCmd.running = false; clientsCmd.running = true; }
            readonly property string minWs: "special:minimized"

            Process {
                id: appsCmd
                command: ["sakura", "startup", "apps"]
                running: true
                stdout: StdioCollector { onStreamFinished: { try { dock.apps = JSON.parse(this.text); dock.rebuild(); } catch (e) {} } }
            }
            Timer { interval: 300000; running: true; repeat: true; onTriggered: appsCmd.running = true }

            Process {
                id: usageCmd
                command: ["sakura", "dock", "usage"]
                running: true
                stdout: StdioCollector { onStreamFinished: { try { dock.usage = JSON.parse(this.text) || {}; dock.rebuild(); } catch (e) {} } }
            }

            Process {
                id: clientsCmd
                command: ["hyprctl", "clients", "-j"]
                running: true
                stdout: StdioCollector {
                    onStreamFinished: {
                        let txt = this.text;
                        if (txt !== dock.lastClients) {
                            dock.lastClients = txt;
                            try { dock.clients = JSON.parse(txt); dock.rebuild(); } catch (e) {}
                        }
                        let front = dock.clients.find(w => w.focusHistoryID === 0);
                        dock.fullscreenApp = !!front && (front.fullscreen === true || Number(front.fullscreen) > 0) && front.workspace && front.workspace.id > 0;
                        if (dock.edgeCheck) {
                            dock.edgeCheck = false;
                            if (dock.pointerIn && !dock.fullscreenApp) { dock.up = true; grace.restart(); }
                        }
                    }
                }
            }
            property string lastClients: ""
            // Window changes arrive as Hyprland events, so the dock updates right
            // away; the slow timer is only a safety net.
            Connections {
                target: Hyprland
                function onRawEvent(event) {
                    if (/^(openwindow|closewindow|activewindowv2|movewindowv2|windowtitlev2|changefloatingmode|fullscreen)$/.test(event.name)) evPoll.restart();
                }
            }
            Timer { id: evPoll; interval: 60; onTriggered: dock.poll() }
            Timer { interval: 5000; repeat: true; running: dock.enabledSetting && (dock.shown || dock.always); onTriggered: dock.poll() }

            Process {
                id: settingsReader
                command: ["bash", "-c", "cat ~/.config/hypr/settings.json 2>/dev/null || echo '{}'"]
                running: true
                stdout: StdioCollector {
                    onStreamFinished: {
                        try {
                            let p = JSON.parse(this.text || "{}");
                            let d = p.dock || {}, b = p.bar || {};
                            dock.enabledSetting = d.enabled !== false;
                            dock.mode = d.mode === "always" ? "always" : "hover";
                            let newSide = (d.position === "left" || d.position === "right") ? d.position : "bottom";
                            if (newSide !== dock.side) { Quickshell.reload(true); return; }
                            dock.indicators = d.indicators !== false;
                            let n = Number(d.count);
                            dock.count = (n >= 3 && n <= 12) ? n : 6;
                            dock.pinned = Array.isArray(d.pinned) ? d.pinned.filter(x => typeof x === "string") : ["google-chrome"];
                            dock.barBottom = b.position === "bottom";
                            dock.mainHex = typeof b.mainColor === "string" ? b.mainColor : "";
                            dock.accentHex = typeof b.accentColor === "string" ? b.accentColor : "";
                            let op = Number(b.opacity);
                            dock.bgAlpha = (op >= 0.3 && op <= 1) ? op : 0.75;
                            dock.rebuild();
                        } catch (e) {}
                    }
                }
            }
            Process {
                id: settingsWatcher
                command: ["bash", "-c", "while [ ! -f ~/.config/hypr/settings.json ]; do sleep 1; done; inotifywait -qq -e modify,close_write,moved_to ~/.config/hypr/settings.json"]
                running: true
                onExited: { settingsReader.running = false; settingsReader.running = true; running = false; running = true; }
            }

            // ---------------------------------------------------------- actions
            function launch(app) {
                if (!app || !app.cmd) return;
                Quickshell.execDetached(["hyprctl", "dispatch", "exec", "--", app.cmd]);
                if (!String(app.id).startsWith("class:")) Quickshell.execDetached(["sakura", "dock", "used", app.id]);
            }
            function activate(it) {
                if (!it.wins.length) { launch(it.app); return; }
                let open = it.wins.filter(w => !w.minimized);
                let mins = it.wins.filter(w => w.minimized);
                if (!open.length) {   // all minimized: bring the last one back
                    Quickshell.execDetached(["sakura", "window", "restore", mins[0].address]);
                } else {
                    let i = open.findIndex(w => w.focusHistoryID === 0);
                    if (i >= 0 && open.length === 1) Quickshell.execDetached(["sakura", "window", "minimize", open[0].address]);   // in front: minimize (like Windows)
                    else {
                        let target = i >= 0 ? open[(i + 1) % open.length] : open[0];   // several: next one
                        Quickshell.execDetached(["hyprctl", "dispatch", "focuswindow", "address:" + target.address]);
                    }
                }
                pollSoon.restart();
            }
            // right-click: the menu is drawn by Widgets.qml (so it closes when you click anywhere else)
            function openMenu(slotItem) {
                let it = slotItem.modelData, a = it.app;
                let real = !String(a.id).startsWith("class:");
                let pinned = dock.pinMap[a.id] !== undefined;
                let items = [];
                for (let w of it.wins.slice(0, 6)) items.push({
                    t: (w.title || a.name) + (w.minimized ? "  (minimized)" : ""), icon: w.minimized ? "restore" : "win",
                    on: w.focusHistoryID === 0 && !w.minimized, dim: w.minimized,
                    run: w.minimized ? ["sakura", "window", "restore", w.address] : ["hyprctl", "dispatch", "focuswindow", "address:" + w.address] });
                if (items.length) items.push({ sep: true });
                if (a.cmd) items.push({ t: it.wins.length ? "New window" : "Open", icon: "new", runs: [["hyprctl", "dispatch", "exec", "--", a.cmd]].concat(real ? [["sakura", "dock", "used", a.id]] : []) });
                let open = it.wins.filter(w => !w.minimized), mins = it.wins.filter(w => w.minimized);
                if (open.length) items.push({ t: open.length > 1 ? "Minimize all" : "Minimize", icon: "min", runs: open.map(w => ["sakura", "window", "minimize", w.address]) });
                if (mins.length) items.push({ t: mins.length > 1 ? "Restore all" : "Restore", icon: "restore", runs: mins.map(w => ["sakura", "window", "restore", w.address]) });
                if (real && !pinned) items.push({ t: "Pin to dock", icon: "pin", run: ["sakura", "dock", "pin", a.id] });
                if (pinned) items.push({ t: "Unpin", icon: "unpin", run: ["sakura", "dock", "unpin", dock.pinMap[a.id]] });
                if (real && !pinned && (dock.usage[a.id] || 0) > 0) items.push({ t: "Remove from dock", icon: "remove", run: ["sakura", "dock", "forget", a.id] });
                if (it.wins.length) {
                    items.push({ sep: true });
                    items.push({ t: it.wins.length > 1 ? "Close all " + it.wins.length + " windows" : "Close", icon: "close", danger: true, run: ["sakura", "window", "close"].concat(it.wins.map(w => w.address)) });
                }
                // where the icon is, in screen coordinates
                let p = slotItem.mapToItem(null, slotItem.width / 2, slotItem.height / 2);
                let scr = dock.screen;
                let gx = scr.x + (dock.side === "right" ? scr.width - dock.width : 0) + p.x;
                let gy = scr.y + (dock.side === "bottom" ? scr.height - dock.height : 0) + p.y;
                let off = dock.thick / 2 + dock.s(4);
                let spec = { title: a.name, items: items,
                    place: dock.side === "bottom" ? "above" : (dock.side === "left" ? "right" : "left"),
                    x: dock.side === "bottom" ? gx : (dock.side === "left" ? gx + off : gx - off),
                    y: dock.side === "bottom" ? gy - off : gy };
                Quickshell.execDetached(["qs", "-p", Quickshell.env("HOME") + "/.config/hypr/scripts/quickshell/Widgets.qml", "ipc", "call", "menu", "popup", encodeURIComponent(JSON.stringify(spec))]);
                grace.restart();
            }
            Timer { id: pollSoon; interval: 250; onTriggered: dock.poll() }

            Item {
            id: stage
            anchors.fill: parent
            HoverHandler { id: anyHover }

            // ---------------------------------------------------------- edge trigger
            Item {
                id: edgeStrip
                x: dock.side === "right" ? parent.width - dock.strip : 0
                y: dock.side === "bottom" ? parent.height - dock.strip : 0
                width: dock.vertical ? dock.strip : parent.width
                height: dock.vertical ? parent.height : dock.strip
            }

            // where the dock sits when it's out, plus the gap to the edge and a
            // little margin. Fixed: it doesn't follow the slide animation.
            Item {
                id: hitArea
                readonly property int m: dock.s(10)
                readonly property int reach: dock.thick + dock.gap + m
                x: dock.side === "bottom" ? (parent.width - box.width) / 2 - m : (dock.side === "left" ? 0 : parent.width - reach)
                y: dock.side === "bottom" ? parent.height - reach : (parent.height - box.height) / 2 - m
                width: dock.side === "bottom" ? box.width + m * 2 : reach
                height: dock.side === "bottom" ? reach : box.height + m * 2
            }

            // ---------------------------------------------------------- the dock
            Rectangle {
                id: box
                readonly property real off: dock.tuck * (dock.thick + dock.gap + dock.s(4))
                width: dock.vertical ? dock.thick : grid.implicitWidth + dock.pad * 2
                height: dock.vertical ? grid.implicitHeight + dock.pad * 2 : dock.thick
                x: dock.side === "bottom" ? (parent.width - width) / 2
                 : dock.side === "left" ? dock.gap - off : parent.width - width - dock.gap + off
                y: dock.side === "bottom" ? parent.height - height - dock.gap + off : (parent.height - height) / 2
                Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                radius: dock.s(18)
                color: dock.alpha(dock.bg, dock.bgAlpha)
                border.width: 1
                border.color: dock.alpha(dock.fg, 0.08)
                opacity: 1 - dock.tuck * 0.6

                Grid {
                    id: grid
                    anchors.centerIn: parent
                    rows: dock.vertical ? Math.max(1, dock.items.length) : 1
                    columns: dock.vertical ? 1 : Math.max(1, dock.items.length)
                    spacing: dock.s(3)
                    horizontalItemAlignment: Grid.AlignHCenter
                    verticalItemAlignment: Grid.AlignVCenter

                    Repeater {
                        model: dock.items
                        delegate: Item {
                            id: slot
                            required property int index
                            // (read by index: "modelData" would clash with the window's own)
                            readonly property var modelData: dock.items[index] || ({ kind: "sep", wins: [] })
                            readonly property bool isSep: modelData.kind === "sep"
                            readonly property bool isMore: modelData.kind === "more"
                            readonly property bool running: !isSep && !isMore && modelData.wins.length > 0
                            readonly property bool focused: running && modelData.wins.some(w => w.focusHistoryID === 0 && !w.minimized)
                            readonly property bool allMin: running && modelData.wins.every(w => w.minimized)
                            width: isSep ? (dock.vertical ? dock.cell : dock.s(9)) : dock.cell
                            height: isSep ? (dock.vertical ? dock.s(9) : dock.cell) : dock.cell

                            Rectangle {   // divider
                                visible: slot.isSep
                                anchors.centerIn: parent
                                width: dock.vertical ? dock.cell * 0.55 : 1
                                height: dock.vertical ? 1 : dock.cell * 0.55
                                color: dock.alpha(dock.fg, 0.16)
                            }

                            Rectangle {   // hover highlight
                                visible: !slot.isSep
                                anchors.fill: parent; anchors.margins: dock.s(1)
                                radius: dock.s(13)
                                color: ma.containsMouse ? dock.alpha(dock.fg, 0.1) : (slot.focused && dock.indicators ? dock.alpha(dock.accent, 0.13) : "transparent")
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }

                            Item {
                                id: iconHolder
                                visible: !slot.isSep
                                width: dock.iconSize; height: dock.iconSize
                                anchors.centerIn: parent
                                scale: ma.pressed ? 0.88 : (ma.containsMouse ? 1.1 : 1)
                                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                                property real hop: 0
                                transform: Translate {
                                    x: dock.side === "left" ? iconHolder.hop : (dock.side === "right" ? -iconHolder.hop : 0)
                                    y: dock.side === "bottom" ? -iconHolder.hop : 0
                                }
                                SequentialAnimation {
                                    id: bounce
                                    NumberAnimation { target: iconHolder; property: "hop"; to: dock.s(12); duration: 170; easing.type: Easing.OutQuad }
                                    NumberAnimation { target: iconHolder; property: "hop"; to: 0; duration: 260; easing.type: Easing.OutBounce }
                                }

                                Image {
                                    id: img
                                    anchors.fill: parent
                                    visible: !slot.isMore && status === Image.Ready
                                    sourceSize.width: dock.iconSize * 2; sourceSize.height: dock.iconSize * 2
                                    asynchronous: true
                                    smooth: true
                                    source: {
                                        if (slot.isSep || slot.isMore) return "";
                                        let ic = String(slot.modelData.app.icon || "");
                                        if (ic === "") return "";
                                        return ic.startsWith("/") ? "file://" + ic : "image://icon/" + ic;
                                    }
                                }
                                Rectangle {   // no icon: first letter
                                    anchors.fill: parent
                                    visible: !slot.isMore && img.status !== Image.Ready
                                    radius: dock.s(12)
                                    color: dock.alpha(dock.accent, 0.22)
                                    Text {
                                        anchors.centerIn: parent
                                        text: slot.isSep || slot.isMore ? "" : String(slot.modelData.app.name || "?").charAt(0).toUpperCase()
                                        font.family: "JetBrains Mono"; font.pixelSize: dock.s(18); font.weight: Font.Black
                                        color: dock.accent
                                    }
                                }
                                Rectangle {   // More
                                    anchors.fill: parent
                                    visible: slot.isMore
                                    radius: dock.s(12)
                                    color: dock.alpha(dock.fg, 0.08)
                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰀻"
                                        font.family: "Iosevka Nerd Font"; font.pixelSize: dock.s(22)
                                        color: dock.fg
                                    }
                                }
                            }

                            // open indicator: a dot per window (up to 3), a bar for the app in front
                            Grid {
                                visible: dock.indicators && slot.running
                                spacing: dock.s(3)
                                rows: dock.vertical ? 3 : 1
                                columns: dock.vertical ? 1 : 3
                                x: dock.side === "bottom" ? (parent.width - width) / 2 : (dock.side === "left" ? -dock.s(4) : parent.width - width + dock.s(4))
                                y: dock.side === "bottom" ? parent.height - height + dock.s(4) : (parent.height - height) / 2
                                Repeater {
                                    model: slot.focused ? 1 : Math.min(3, slot.running ? slot.modelData.wins.length : 0)
                                    delegate: Rectangle {
                                        readonly property int len: slot.focused ? dock.s(14) : dock.s(4)
                                        width: dock.vertical ? dock.s(4) : len
                                        height: dock.vertical ? len : dock.s(4)
                                        radius: dock.s(2)
                                        color: slot.focused ? dock.accent : (slot.allMin ? "transparent" : dock.alpha(dock.fg, 0.7))
                                        border.width: slot.allMin ? 1 : 0
                                        border.color: dock.alpha(dock.fg, 0.7)
                                    }
                                }
                            }

                            MouseArea {
                                id: ma
                                anchors.fill: parent
                                enabled: !slot.isSep
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                                onContainsMouseChanged: if (containsMouse) { tip.text = slot.isMore ? "All apps" : slot.modelData.app.name; tip.target = slot; } else if (tip.target === slot) tip.target = null
                                onClicked: mouse => {
                                    if (slot.isMore) {
                                        Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle search"]);
                                        return;
                                    }
                                    if (mouse.button === Qt.RightButton) { tip.target = null; dock.openMenu(slot); return; }
                                    if (mouse.button === Qt.MiddleButton || !slot.running) { if (slot.modelData.app.cmd) { bounce.restart(); dock.launch(slot.modelData.app); } return; }
                                    dock.activate(slot.modelData);
                                }
                            }
                        }
                    }
                }
            }

            // ---------------------------------------------------------- tooltip
            Rectangle {
                id: tip
                property Item target: null
                property alias text: tipT.text
                visible: target !== null && dock.shown && dock.tuck === 0
                width: tipT.implicitWidth + dock.s(18); height: dock.s(28); radius: dock.s(9)
                color: dock.alpha(theme.crust, 0.95)
                border.width: 1; border.color: dock.alpha(dock.accent, 0.35)
                readonly property point at: target ? target.mapToItem(box.parent, 0, 0) : Qt.point(0, 0)
                x: !target ? 0 : dock.side === "bottom" ? at.x + target.width / 2 - width / 2
                   : dock.side === "left" ? box.x + box.width + dock.s(8) : box.x - width - dock.s(8)
                y: !target ? 0 : dock.side === "bottom" ? box.y - height - dock.s(8) : at.y + target.height / 2 - height / 2
                Text { id: tipT; anchors.centerIn: parent; font.family: "JetBrains Mono"; font.pixelSize: dock.s(11); font.weight: Font.Bold; color: theme.text }
            }
            }   // stage
        }
    }
}
