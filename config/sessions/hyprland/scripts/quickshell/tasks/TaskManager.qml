// Sakura Task Manager (Ctrl+Shift+Esc, or right-click the gear > Task Manager)
// Processes: apps (have a window), background (yours) and system (other users),
// with live CPU and memory. Performance: CPU, memory, disk, network, GPU graphs.
// Startup: what opens when you log in. All data comes from `sakura tasks`.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io
import "../"

Item {
    id: tm
    focus: true

    // passed in by Main.qml
    property var notifModel
    property real layoutWidth: width
    property real layoutHeight: height

    Scaler { id: scaler; currentWidth: Screen.width }
    function s(v) { return scaler.s(v); }
    function ic(cp) { return String.fromCodePoint(cp); }
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

    MatugenColors { id: theme }

    Keys.onEscapePressed: closeMe()
    Keys.onDeletePressed: endSelected(false)
    Keys.onPressed: e => { if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_F) { search.forceActiveFocus(); e.accepted = true; } }
    function closeMe() { Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh close"]); }

    // ------------------------------------------------------------------ data
    property var info: ({ apps: [], background: [], system: [], mem: {}, net: {}, disk: {} })
    property bool loaded: false
    property int tab: 0                      // 0 processes, 1 performance, 2 startup
    property string sortKey: "cpu"           // cpu | mem | name
    property var collapsed: ({ system: true })
    property var selected: null              // {key, pids, name, protected}
    property string toast: ""
    property bool toastBad: false

    // history for the graphs (last 60 readings, one every 2 s)
    property var hist: ({ cpu: [], mem: [], disk: [], net: [], gpu: [] })
    property int perfSel: 0

    Process {
        id: listCmd
        command: ["sakura", "tasks", "list"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let d = JSON.parse(this.text);
                    tm.info = d; tm.loaded = true;
                    tm.pushHist(d);
                    // keep the selection pointing at fresh numbers
                    if (tm.selected) {
                        let all = (d.apps || []).map(x => ["a", x]).concat((d.background || []).map(x => ["b", x]), (d.system || []).map(x => ["s", x]));
                        let hit = all.find(p => p[0] + ":" + p[1].name === tm.selected.key);
                        if (!hit) tm.selected = null;
                    }
                } catch (e) {}
            }
        }
    }
    Timer { interval: 2000; repeat: true; running: true; onTriggered: { listCmd.running = false; listCmd.running = true; } }

    function pushHist(d) {
        let h = Object.assign({}, hist);
        function add(k, v) { let a = (h[k] || []).slice(-59); a.push(Math.max(0, v)); h[k] = a; }
        add("cpu", d.cpu);
        add("mem", d.mem && d.mem.total ? 100 * d.mem.used / d.mem.total : 0);
        add("disk", d.disk ? (d.disk.read + d.disk.write) : 0);
        add("net", d.net ? (d.net.down + d.net.up) : 0);
        add("gpu", d.gpu);
        hist = h;
    }

    Process {
        id: endCmd
        property var after: null
        stdout: StdioCollector { id: endOut }
        stderr: StdioCollector { id: endErr }
        onExited: code => {
            if (code === 0) tm.flash("Ended " + (tm.selected ? tm.selected.name : "it"), false);
            else tm.flash(endErr.text.trim().replace(/^sakura: /, "") || "Couldn't end it", true);
            tm.selected = null;
            listCmd.running = false; listCmd.running = true;
        }
    }
    function endSelected(force) {
        if (!selected || selected.protected || endCmd.running) return;
        endCmd.command = ["sakura", "tasks", "end"].concat(force ? ["--force"] : [], selected.pids.map(String));
        endCmd.running = true;
    }
    function flash(t, bad) { toast = t; toastBad = bad; toastTimer.restart(); }
    Timer { id: toastTimer; interval: 3200; onTriggered: tm.toast = "" }

    // startup list
    property var startup: []
    Process {
        id: startupCmd
        command: ["sakura", "startup", "list"]
        running: tm.tab === 2
        stdout: StdioCollector { onStreamFinished: { try { tm.startup = JSON.parse(this.text); } catch (e) {} } }
    }
    function removeStartup(i) {
        Quickshell.execDetached(["sakura", "startup", "remove", String(i)]);
        startupLater.restart();
    }
    Timer { id: startupLater; interval: 400; onTriggered: { startupCmd.running = false; startupCmd.running = true; } }

    // ------------------------------------------------------------------ helpers
    function mb(kb) { return kb >= 1048576 ? (kb / 1048576).toFixed(1) + " GB" : (kb / 1024).toFixed(kb >= 102400 ? 0 : 1) + " MB"; }
    function rate(b) { return b >= 1048576 ? (b / 1048576).toFixed(1) + " MB/s" : b >= 1024 ? (b / 1024).toFixed(0) + " KB/s" : Math.round(b) + " B/s"; }
    function uptime(sec) { let d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60); return (d ? d + "d " : "") + h + "h " + m + "m"; }
    function heat(v, max) { return alpha(theme.peach, Math.min(0.5, 0.05 + 0.45 * Math.min(1, v / max))); }
    function sorted(list) {
        let q = search.text.trim().toLowerCase();
        let l = (list || []).filter(x => !q || String(x.name).toLowerCase().includes(q) || String(x.title || "").toLowerCase().includes(q));
        if (sortKey === "name") return l.sort((a, b) => String(a.name).localeCompare(String(b.name)));
        if (sortKey === "mem") return l.sort((a, b) => b.mem - a.mem);
        return l.sort((a, b) => (b.cpu - a.cpu) || (b.mem - a.mem));
    }
    function niceName(x, sec) {
        if (sec !== "a") return x.name;
        let n = String(x.name); let last = n.split(".").pop();
        return last.charAt(0).toUpperCase() + last.slice(1);
    }

    // ------------------------------------------------------------------ look
    Rectangle {
        anchors.fill: parent
        radius: tm.s(22)
        color: tm.alpha(theme.base, 0.97)
        border.width: 1
        border.color: tm.alpha(theme.pink, 0.18)
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: tm.s(22)
            spacing: tm.s(14)

            // header
            RowLayout {
                Layout.fillWidth: true
                spacing: tm.s(12)
                Rectangle {
                    Layout.preferredWidth: tm.s(42); Layout.preferredHeight: tm.s(42); radius: tm.s(12)
                    color: tm.alpha(theme.pink, 0.16)
                    Text { anchors.centerIn: parent; text: tm.ic(0xF0127); font.family: "Iosevka Nerd Font"; font.pixelSize: tm.s(22); color: theme.pink }
                }
                ColumnLayout {
                    spacing: tm.s(1)
                    Text { text: "Task Manager"; font.family: "JetBrains Mono"; font.pixelSize: tm.s(20); font.weight: Font.Black; color: theme.text }
                    Text {
                        text: tm.loaded ? (tm.info.processes + " processes · CPU " + Math.round(tm.info.cpu) + "% · memory " + Math.round(100 * tm.info.mem.used / tm.info.mem.total) + "% · up " + tm.uptime(tm.info.uptime)) : "Loading…"
                        font.family: "JetBrains Mono"; font.pixelSize: tm.s(11); color: theme.subtext0
                    }
                }
                Item { Layout.fillWidth: true }
                // tabs
                Repeater {
                    model: [{ t: "Processes", i: 0xF0614 }, { t: "Performance", i: 0xF0127 }, { t: "Startup", i: 0xF14DE }]
                    delegate: Rectangle {
                        id: tb
                        required property var modelData
                        required property int index
                        readonly property bool sel: tm.tab === index
                        Layout.preferredHeight: tm.s(36)
                        Layout.preferredWidth: tbRow.implicitWidth + tm.s(26)
                        radius: height / 2
                        color: sel ? theme.pink : (tbMa.containsMouse ? tm.alpha(theme.pink, 0.16) : tm.alpha(theme.surface0, 0.5))
                        Row {
                            id: tbRow
                            anchors.centerIn: parent; spacing: tm.s(7)
                            Text { anchors.verticalCenter: parent.verticalCenter; text: tm.ic(tb.modelData.i); font.family: "Iosevka Nerd Font"; font.pixelSize: tm.s(14); color: tb.sel ? theme.crust : theme.subtext0 }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: tb.modelData.t; font.family: "JetBrains Mono"; font.pixelSize: tm.s(12); font.weight: Font.Black; color: tb.sel ? theme.crust : theme.text }
                        }
                        MouseArea { id: tbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tm.tab = tb.index }
                    }
                }
                Rectangle {
                    Layout.preferredWidth: tm.s(36); Layout.preferredHeight: tm.s(36); radius: tm.s(18)
                    color: xMa.containsMouse ? tm.alpha(theme.red, 0.2) : "transparent"
                    Text { anchors.centerIn: parent; text: tm.ic(0xF0156); font.family: "Iosevka Nerd Font"; font.pixelSize: tm.s(16); color: xMa.containsMouse ? theme.red : theme.subtext0 }
                    MouseArea { id: xMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tm.closeMe() }
                }
            }

            // ============================================================ PROCESSES
            ColumnLayout {
                visible: tm.tab === 0
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: tm.s(10)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: tm.s(10)
                    Rectangle {   // search
                        Layout.preferredWidth: tm.s(300); Layout.preferredHeight: tm.s(38); radius: tm.s(12)
                        color: tm.alpha(theme.surface0, 0.55)
                        border.width: 1; border.color: search.activeFocus ? theme.pink : "transparent"
                        Text { x: tm.s(12); anchors.verticalCenter: parent.verticalCenter; text: tm.ic(0xF0349); font.family: "Iosevka Nerd Font"; font.pixelSize: tm.s(15); color: theme.overlay1 }
                        TextInput {
                            id: search
                            anchors.fill: parent; anchors.leftMargin: tm.s(36); anchors.rightMargin: tm.s(12)
                            verticalAlignment: TextInput.AlignVCenter
                            font.family: "JetBrains Mono"; font.pixelSize: tm.s(12); color: theme.text
                            Text { visible: !search.text; anchors.verticalCenter: parent.verticalCenter; text: "Find a process"; font: search.font; color: theme.overlay1 }
                            Keys.onEscapePressed: { if (text) text = ""; else tm.closeMe(); }
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        visible: tm.toast !== ""
                        text: tm.toast
                        font.family: "JetBrains Mono"; font.pixelSize: tm.s(11); font.weight: Font.Bold
                        color: tm.toastBad ? theme.red : theme.green
                    }
                    Text {
                        visible: tm.toast === "" && !!tm.selected && tm.selected.protected
                        text: "Sakura needs this one to run"
                        font.family: "JetBrains Mono"; font.pixelSize: tm.s(11); color: theme.overlay1
                    }
                    Rectangle {   // End task (hold Shift to force)
                        id: endBtn
                        readonly property bool can: !!tm.selected && !tm.selected.protected
                        Layout.preferredHeight: tm.s(38)
                        Layout.preferredWidth: endRow.implicitWidth + tm.s(28)
                        radius: tm.s(12)
                        opacity: can ? 1 : 0.4
                        color: can && endMa.containsMouse ? theme.red : tm.alpha(theme.red, 0.16)
                        Row {
                            id: endRow
                            anchors.centerIn: parent; spacing: tm.s(8)
                            Text { anchors.verticalCenter: parent.verticalCenter; text: tm.ic(0xF015C); font.family: "Iosevka Nerd Font"; font.pixelSize: tm.s(15); color: endBtn.can && endMa.containsMouse ? theme.crust : theme.red }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: "End task"; font.family: "JetBrains Mono"; font.pixelSize: tm.s(12); font.weight: Font.Black; color: endBtn.can && endMa.containsMouse ? theme.crust : theme.red }
                        }
                        MouseArea {
                            id: endMa; anchors.fill: parent; hoverEnabled: true
                            cursorShape: endBtn.can ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: mouse => tm.endSelected((mouse.modifiers & Qt.ShiftModifier) !== 0)
                        }
                    }
                }

                // column headers
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: tm.s(34)
                    radius: tm.s(10)
                    color: tm.alpha(theme.surface0, 0.4)
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: tm.s(14); anchors.rightMargin: tm.s(14)
                        spacing: 0
                        Repeater {
                            model: [{ k: "name", t: "Name", w: -1 }, { k: "cpu", t: "CPU", w: 120 }, { k: "mem", t: "Memory", w: 140 }]
                            delegate: Item {
                                id: hd
                                required property var modelData
                                Layout.fillWidth: modelData.w < 0
                                Layout.preferredWidth: modelData.w < 0 ? -1 : tm.s(modelData.w)
                                Layout.fillHeight: true
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.right: hd.modelData.w < 0 ? undefined : parent.right
                                    text: hd.modelData.t + (tm.sortKey === hd.modelData.k ? (hd.modelData.k === "name" ? "  ▴" : "  ▾") : "")
                                    font.family: "JetBrains Mono"; font.pixelSize: tm.s(11); font.weight: Font.Black
                                    color: tm.sortKey === hd.modelData.k ? theme.pink : theme.subtext0
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tm.sortKey = hd.modelData.k }
                            }
                        }
                    }
                }

                Flickable {
                    id: plist
                    Layout.fillWidth: true; Layout.fillHeight: true
                    clip: true
                    contentHeight: pcol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: pcol
                        width: plist.width
                        spacing: tm.s(2)
                        Repeater {
                            model: [{ k: "a", t: "Apps", list: "apps" }, { k: "b", t: "Background", list: "background" }, { k: "s", t: "System", list: "system" }]
                            delegate: Column {
                                id: sec
                                required property var modelData
                                readonly property var rows: tm.sorted(tm.info[modelData.list])
                                readonly property bool shut: !!tm.collapsed[modelData.list]
                                width: pcol.width
                                spacing: tm.s(2)
                                Item {   // section header
                                    width: parent.width; height: tm.s(38)
                                    Row {
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: tm.s(8); spacing: tm.s(8)
                                        Text { anchors.verticalCenter: parent.verticalCenter; text: tm.ic(sec.shut ? 0xF0142 : 0xF0140); font.family: "Iosevka Nerd Font"; font.pixelSize: tm.s(16); color: theme.overlay1 }
                                        Text { anchors.verticalCenter: parent.verticalCenter; text: sec.modelData.t + " (" + sec.rows.length + ")"; font.family: "JetBrains Mono"; font.pixelSize: tm.s(12); font.weight: Font.Black; color: theme.pink }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { let c = Object.assign({}, tm.collapsed); c[sec.modelData.list] = !c[sec.modelData.list]; tm.collapsed = c; }
                                    }
                                }
                                Repeater {
                                    model: sec.shut ? [] : sec.rows
                                    delegate: Rectangle {
                                        id: prow
                                        required property var modelData
                                        readonly property string key: sec.modelData.k + ":" + modelData.name
                                        readonly property bool sel: !!tm.selected && tm.selected.key === key
                                        width: sec.width; height: tm.s(40)
                                        radius: tm.s(10)
                                        color: sel ? tm.alpha(theme.pink, 0.18) : (rowMa.containsMouse ? tm.alpha(theme.surface0, 0.55) : "transparent")
                                        border.width: sel ? 1 : 0; border.color: tm.alpha(theme.pink, 0.5)
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: tm.s(14); anchors.rightMargin: tm.s(14)
                                            spacing: 0
                                            Item {
                                                Layout.preferredWidth: tm.s(30); Layout.fillHeight: true
                                                Image {
                                                    id: pimg
                                                    anchors.centerIn: parent
                                                    width: tm.s(22); height: width
                                                    sourceSize.width: width * 2; sourceSize.height: height * 2
                                                    visible: status === Image.Ready
                                                    asynchronous: true
                                                    source: sec.modelData.k === "a" ? "image://icon/" + String(prow.modelData.icon || "").split(".").pop() : ""
                                                }
                                                Text {
                                                    anchors.centerIn: parent
                                                    visible: !pimg.visible
                                                    text: tm.ic(sec.modelData.k === "a" ? 0xF05AF : (sec.modelData.k === "b" ? 0xF0614 : 0xF0493))
                                                    font.family: "Iosevka Nerd Font"; font.pixelSize: tm.s(16); color: theme.overlay1
                                                }
                                            }
                                            Item {   // (an Item, so the text width can't feed back into the layout)
                                                Layout.fillWidth: true; Layout.fillHeight: true
                                            Column {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: parent.width
                                                spacing: tm.s(1)
                                                Text {
                                                    width: parent.width - tm.s(10); elide: Text.ElideRight
                                                    text: tm.niceName(prow.modelData, sec.modelData.k) + (prow.modelData.count > 1 ? "  (" + prow.modelData.count + ")" : "")
                                                    font.family: "JetBrains Mono"; font.pixelSize: tm.s(12); font.weight: Font.Bold
                                                    color: prow.modelData.protected ? theme.subtext0 : theme.text
                                                }
                                                Text {
                                                    visible: text !== ""
                                                    width: parent.width - tm.s(10); elide: Text.ElideRight
                                                    text: sec.modelData.k === "a" ? (prow.modelData.title || "") + (prow.modelData.windows > 1 ? " · " + prow.modelData.windows + " windows" : "")
                                                        : (sec.modelData.k === "s" ? prow.modelData.user : "")
                                                    font.family: "JetBrains Mono"; font.pixelSize: tm.s(10); color: theme.overlay1
                                                }
                                            }
                                            }
                                            Rectangle {
                                                Layout.preferredWidth: tm.s(120); Layout.fillHeight: true; Layout.topMargin: tm.s(4); Layout.bottomMargin: tm.s(4)
                                                radius: tm.s(6)
                                                color: prow.modelData.cpu > 0.5 ? tm.heat(prow.modelData.cpu, 50) : "transparent"
                                                Text { anchors.right: parent.right; anchors.rightMargin: tm.s(8); anchors.verticalCenter: parent.verticalCenter; text: prow.modelData.cpu.toFixed(1) + "%"; font.family: "JetBrains Mono"; font.pixelSize: tm.s(12); color: theme.text }
                                            }
                                            Rectangle {
                                                Layout.preferredWidth: tm.s(140); Layout.fillHeight: true; Layout.topMargin: tm.s(4); Layout.bottomMargin: tm.s(4); Layout.leftMargin: tm.s(4)
                                                radius: tm.s(6)
                                                color: prow.modelData.mem > 51200 ? tm.heat(prow.modelData.mem, 1048576) : "transparent"
                                                Text { anchors.right: parent.right; anchors.rightMargin: tm.s(8); anchors.verticalCenter: parent.verticalCenter; text: tm.mb(prow.modelData.mem); font.family: "JetBrains Mono"; font.pixelSize: tm.s(12); color: theme.text }
                                            }
                                        }
                                        MouseArea {
                                            id: rowMa; anchors.fill: parent; hoverEnabled: true
                                            onClicked: tm.selected = { key: prow.key, pids: prow.modelData.pids, name: tm.niceName(prow.modelData, sec.modelData.k), protected: !!prow.modelData.protected || sec.modelData.k === "s" }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: "Click a row, then End task (or press Delete). Shift + click End task forces it. System processes need admin rights, so they can't be ended here."
                    wrapMode: Text.WordWrap
                    font.family: "JetBrains Mono"; font.pixelSize: tm.s(10); color: theme.overlay1
                }
            }

            // ============================================================ PERFORMANCE
            RowLayout {
                visible: tm.tab === 1
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: tm.s(16)

                readonly property var tiles: [
                    { k: "cpu", t: "CPU", c: theme.pink, v: Math.round(tm.info.cpu || 0) + "%", sub: (tm.info.cores || 0) + " cores", max: 100 },
                    { k: "mem", t: "Memory", c: theme.mauve, v: tm.mb(tm.info.mem.used || 0) + " / " + tm.mb(tm.info.mem.total || 0), sub: tm.info.mem.swapTotal ? "swap " + tm.mb(tm.info.mem.swapUsed) + " used" : "no swap", max: 100 },
                    { k: "disk", t: "Disk", c: theme.green, v: tm.rate((tm.info.disk.read || 0) + (tm.info.disk.write || 0)), sub: "read " + tm.rate(tm.info.disk.read || 0) + " · write " + tm.rate(tm.info.disk.write || 0), max: 0 },
                    { k: "net", t: "Network", c: theme.blue, v: tm.rate((tm.info.net.down || 0) + (tm.info.net.up || 0)), sub: "down " + tm.rate(tm.info.net.down || 0) + " · up " + tm.rate(tm.info.net.up || 0), max: 0 },
                    { k: "gpu", t: "GPU", c: theme.peach, v: (tm.info.gpu >= 0 ? tm.info.gpu + "%" : "n/a"), sub: tm.info.gpu >= 0 ? "graphics busy" : "not reported by this GPU", max: 100 }]
                id: perf

                ColumnLayout {
                    Layout.preferredWidth: tm.s(300); Layout.maximumWidth: tm.s(300)
                    Layout.fillWidth: false; Layout.fillHeight: true
                    spacing: tm.s(8)
                    Repeater {
                        model: perf.tiles
                        delegate: Rectangle {
                            id: tile
                            required property var modelData
                            required property int index
                            readonly property bool sel: tm.perfSel === index
                            Layout.fillWidth: true; Layout.preferredHeight: tm.s(78)
                            radius: tm.s(14)
                            color: sel ? tm.alpha(modelData.c, 0.14) : (tlMa.containsMouse ? tm.alpha(theme.surface0, 0.7) : tm.alpha(theme.surface0, 0.4))
                            border.width: sel ? 1 : 0; border.color: tm.alpha(modelData.c, 0.6)
                            RowLayout {
                                anchors.fill: parent; anchors.margins: tm.s(10)
                                spacing: tm.s(10)
                                Graph { Layout.preferredWidth: tm.s(80); Layout.fillHeight: true; values: tm.hist[tile.modelData.k] || []; max: tile.modelData.max; tint: tile.modelData.c; thin: true }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: tm.s(2)
                                    Text { text: tile.modelData.t; font.family: "JetBrains Mono"; font.pixelSize: tm.s(12); font.weight: Font.Black; color: theme.text }
                                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: tile.modelData.v; font.family: "JetBrains Mono"; font.pixelSize: tm.s(11); color: tile.modelData.c }
                                }
                            }
                            MouseArea { id: tlMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tm.perfSel = tile.index }
                        }
                    }
                    Item { Layout.fillHeight: true }
                }

                Rectangle {
                    readonly property var cur: perf.tiles[tm.perfSel]
                    id: big
                    Layout.fillWidth: true; Layout.fillHeight: true
                    radius: tm.s(16)
                    color: tm.alpha(theme.surface0, 0.35)
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: tm.s(20)
                        spacing: tm.s(10)
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: big.cur.t; font.family: "JetBrains Mono"; font.pixelSize: tm.s(22); font.weight: Font.Black; color: theme.text }
                            Item { Layout.fillWidth: true }
                            Text { text: big.cur.v; font.family: "JetBrains Mono"; font.pixelSize: tm.s(18); font.weight: Font.Black; color: big.cur.c }
                        }
                        Text { text: big.cur.sub; font.family: "JetBrains Mono"; font.pixelSize: tm.s(11); color: theme.subtext0 }
                        Graph { Layout.fillWidth: true; Layout.fillHeight: true; values: tm.hist[big.cur.k] || []; max: big.cur.max; tint: big.cur.c }
                        Text { text: "Last 2 minutes"; font.family: "JetBrains Mono"; font.pixelSize: tm.s(10); color: theme.overlay1 }
                    }
                }
            }

            // ============================================================ STARTUP
            ColumnLayout {
                visible: tm.tab === 2
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: tm.s(10)
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                        text: "These open by themselves when you log in. Remove one to stop it."
                        font.family: "JetBrains Mono"; font.pixelSize: tm.s(11); color: theme.subtext0
                    }
                    Rectangle {
                        Layout.preferredWidth: addT.implicitWidth + tm.s(26); Layout.preferredHeight: tm.s(34); radius: tm.s(10)
                        color: addMa.containsMouse ? theme.pink : tm.alpha(theme.pink, 0.16)
                        Text { id: addT; anchors.centerIn: parent; text: "+ Add an app"; font.family: "JetBrains Mono"; font.pixelSize: tm.s(11); font.weight: Font.Black; color: addMa.containsMouse ? theme.crust : theme.pink }
                        MouseArea { id: addMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["sakura", "open", "keyboard"]) }
                    }
                }
                Repeater {
                    model: tm.startup
                    delegate: Rectangle {
                        id: srow
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true; Layout.preferredHeight: tm.s(48)
                        radius: tm.s(12)
                        color: tm.alpha(theme.surface0, 0.45)
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: tm.s(14); anchors.rightMargin: tm.s(8)
                            spacing: tm.s(10)
                            Text { text: tm.ic(0xF14DE); font.family: "Iosevka Nerd Font"; font.pixelSize: tm.s(16); color: theme.pink }
                            Item {
                                Layout.fillWidth: true; Layout.fillHeight: true
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                Text { text: srow.modelData.name || ""; font.family: "JetBrains Mono"; font.pixelSize: tm.s(12); font.weight: Font.Bold; color: theme.text }
                                Text { width: parent.width; elide: Text.ElideRight; text: srow.modelData.cmd || ""; font.family: "JetBrains Mono"; font.pixelSize: tm.s(10); color: theme.overlay1 }
                            }
                            }
                            Rectangle {
                                Layout.preferredWidth: rmT.implicitWidth + tm.s(22); Layout.preferredHeight: tm.s(32); radius: tm.s(10)
                                color: rmMa.containsMouse ? tm.alpha(theme.red, 0.22) : "transparent"
                                Text { id: rmT; anchors.centerIn: parent; text: "Remove"; font.family: "JetBrains Mono"; font.pixelSize: tm.s(11); font.weight: Font.Bold; color: theme.red }
                                MouseArea { id: rmMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tm.removeStartup(srow.index) }
                            }
                        }
                    }
                }
                Text {
                    visible: tm.startup.length === 0
                    text: "Nothing opens at login."
                    font.family: "JetBrains Mono"; font.pixelSize: tm.s(12); color: theme.overlay1
                }
                Item { Layout.fillHeight: true }
            }
        }
    }

    // a simple line graph with a soft fill
    component Graph: Canvas {
        id: g
        property var values: []
        property real max: 100         // 0 = scale to the biggest value
        property color tint: theme.pink
        property bool thin: false
        onValuesChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            let ctx = getContext("2d");
            ctx.reset();
            let w = width, h = height, n = 60;
            if (!thin) {
                ctx.strokeStyle = tm.alpha(theme.text, 0.06); ctx.lineWidth = 1;
                for (let i = 1; i < 4; i++) { ctx.beginPath(); ctx.moveTo(0, h * i / 4); ctx.lineTo(w, h * i / 4); ctx.stroke(); }
            }
            let v = values || [];
            if (v.length < 2) return;
            let top = max > 0 ? max : Math.max(1, ...v) * 1.15;
            let step = w / (n - 1), x0 = w - (v.length - 1) * step;
            ctx.beginPath();
            for (let i = 0; i < v.length; i++) {
                let x = x0 + i * step, y = h - Math.min(1, v[i] / top) * (h - 2) - 1;
                if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
            }
            ctx.strokeStyle = tint; ctx.lineWidth = thin ? 1.5 : 2; ctx.stroke();
            ctx.lineTo(w, h); ctx.lineTo(x0, h); ctx.closePath();
            ctx.fillStyle = tm.alpha(tint, 0.18); ctx.fill();
        }
    }
}
