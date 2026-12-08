//@ pragma UseQApplication
// Sakura dock: your most-used apps plus whatever is open.
//   click        → open it, or jump to its window (click again to cycle windows)
//   middle click → open another window
//   right click  → new window / close / pin / unpin / remove from dock
//   More         → Sakura Search
// Settings live in ~/.config/hypr/settings.json → "dock" (Sakura → Bar & Dock)
// and are picked up live. In "hover" mode it hides until the mouse touches the
// screen edge.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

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
            readonly property int room: s(200)               // transparent space for tooltips/menu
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
                item: dock.shown ? hitArea : edgeStrip
                Region { item: menu.visible ? menu : edgeStrip }
            }

            // ---------------------------------------------------------- show / hide
            property bool menuOpen: false
            readonly property bool hovering: hitHover.hovered || stripMa.containsMouse
            readonly property bool shown: always || hovering || hideDelay.running || menuOpen
            onHoveringChanged: if (!hovering) hideDelay.restart()
            onShownChanged: if (shown) { poll(); usageCmd.running = true; }
            Timer { id: hideDelay; interval: 550 }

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
                    if (!w.mapped || w.hidden || !w.workspace || w.workspace.id < 1 || !w.class) continue;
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
                        if (txt === dock.lastClients) return;
                        dock.lastClients = txt;
                        try { dock.clients = JSON.parse(txt); dock.rebuild(); } catch (e) {}
                    }
                }
            }
            property string lastClients: ""
            Timer { interval: 1200; repeat: true; running: dock.enabledSetting && dock.shown; onTriggered: dock.poll() }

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
                let i = it.wins.findIndex(w => w.focusHistoryID === 0);
                // already in front: go to its next window (if it has more than one)
                let target = i >= 0 ? it.wins[(i + 1) % it.wins.length] : it.wins[0];
                Quickshell.execDetached(["hyprctl", "dispatch", "focuswindow", "address:" + target.address]);
                pollSoon.restart();
            }
            function closeAll(it) {
                for (let w of it.wins) Quickshell.execDetached(["hyprctl", "dispatch", "closewindow", "address:" + w.address]);
                pollSoon.restart();
            }
            Timer { id: pollSoon; interval: 250; onTriggered: dock.poll() }

            // ---------------------------------------------------------- edge trigger
            Item {
                id: edgeStrip
                x: dock.side === "right" ? parent.width - dock.strip : 0
                y: dock.side === "bottom" ? parent.height - dock.strip : 0
                width: dock.vertical ? dock.strip : parent.width
                height: dock.vertical ? parent.height : dock.strip
                MouseArea { id: stripMa; anchors.fill: parent; hoverEnabled: true; enabled: !dock.always }
            }

            // the dock plus the gap to the edge, so moving toward the edge doesn't hide it
            Item {
                id: hitArea
                x: dock.side === "left" ? 0 : (dock.side === "right" ? box.x : box.x)
                y: dock.side === "bottom" ? box.y : box.y
                width: dock.side === "left" ? box.x + box.width : (dock.side === "right" ? parent.width - box.x : box.width)
                height: dock.side === "bottom" ? parent.height - box.y : box.height
                HoverHandler { id: hitHover }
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
                            readonly property bool focused: running && modelData.wins.some(w => w.focusHistoryID === 0)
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
                                        color: slot.focused ? dock.accent : dock.alpha(dock.fg, 0.7)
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
                                onContainsMouseChanged: if (containsMouse && !dock.menuOpen) { tip.text = slot.isMore ? "All apps" : slot.modelData.app.name; tip.target = slot; } else if (tip.target === slot) tip.target = null
                                onClicked: mouse => {
                                    if (slot.isMore) {
                                        Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle search"]);
                                        return;
                                    }
                                    if (mouse.button === Qt.RightButton) { tip.target = null; menu.openFor(slot); return; }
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

            // ---------------------------------------------------------- right-click menu
            Rectangle {
                id: menu
                property var it: null
                property point at: Qt.point(0, 0)
                visible: dock.menuOpen
                function openFor(slotItem) {
                    it = slotItem.modelData;
                    at = slotItem.mapToItem(box.parent, slotItem.width / 2, slotItem.height / 2);
                    dock.menuOpen = true;
                }
                width: dock.s(190)
                height: menuCol.implicitHeight + dock.s(12)
                radius: dock.s(12)
                color: dock.alpha(theme.crust, 0.97)
                border.width: 1; border.color: dock.alpha(dock.accent, 0.3)
                x: dock.side === "bottom" ? Math.max(dock.s(6), Math.min(dock.width - width - dock.s(6), at.x - width / 2))
                   : dock.side === "left" ? box.x + box.width + dock.s(8) : box.x - width - dock.s(8)
                y: dock.side === "bottom" ? box.y - height - dock.s(8)
                   : Math.max(dock.s(6), Math.min(dock.height - height - dock.s(6), at.y - height / 2))
                HoverHandler { id: menuHover; onHoveredChanged: if (!hovered) menuClose.restart(); else menuClose.stop() }
                Timer { id: menuClose; interval: 900; onTriggered: if (!menuHover.hovered) dock.menuOpen = false }
                onVisibleChanged: if (visible) menuClose.restart()

                Column {
                    id: menuCol
                    anchors.centerIn: parent
                    width: parent.width - dock.s(12)
                    Repeater {
                        id: menuRep
                        model: !menu.it ? [] : [
                            { k: "new", t: "New window", show: !!menu.it.app.cmd },
                            { k: "close", t: menu.it.wins.length > 1 ? "Close " + menu.it.wins.length + " windows" : "Close window", show: menu.it.wins.length > 0 },
                            { k: "pin", t: "Pin to dock", show: !String(menu.it.app.id).startsWith("class:") && dock.pinMap[menu.it.app.id] === undefined },
                            { k: "unpin", t: "Unpin", show: dock.pinMap[menu.it.app.id] !== undefined },
                            { k: "forget", t: "Remove from dock", show: !String(menu.it.app.id).startsWith("class:") && dock.pinMap[menu.it.app.id] === undefined && (dock.usage[menu.it.app.id] || 0) > 0 }
                        ].filter(o => o.show)
                        delegate: Rectangle {
                            id: mrow
                            required property int index
                            readonly property var modelData: menuRep.model[index] || ({ k: "", t: "" })
                            width: menuCol.width; height: dock.s(32); radius: dock.s(8)
                            color: rowMa.containsMouse ? dock.alpha(dock.accent, 0.2) : "transparent"
                            Text {
                                anchors.verticalCenter: parent.verticalCenter; x: dock.s(10)
                                text: mrow.modelData.t
                                font.family: "JetBrains Mono"; font.pixelSize: dock.s(11); font.weight: Font.Bold
                                color: mrow.modelData.k === "close" ? theme.red : theme.text
                            }
                            MouseArea {
                                id: rowMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    let it = menu.it;
                                    dock.menuOpen = false;
                                    if (mrow.modelData.k === "new") dock.launch(it.app);
                                    else if (mrow.modelData.k === "close") dock.closeAll(it);
                                    else if (mrow.modelData.k === "pin" || mrow.modelData.k === "unpin") {
                                        let key = mrow.modelData.k === "pin" ? it.app.id : dock.pinMap[it.app.id];
                                        Quickshell.execDetached(["sakura", "dock", mrow.modelData.k, key]);
                                        dock.pinned = mrow.modelData.k === "pin" ? dock.pinned.concat([key]) : dock.pinned.filter(x => x !== key);
                                        dock.rebuild();
                                    }
                                    else if (mrow.modelData.k === "forget") {
                                        Quickshell.execDetached(["sakura", "dock", "forget", it.app.id]);
                                        let u = Object.assign({}, dock.usage); delete u[it.app.id]; dock.usage = u; dock.rebuild();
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
