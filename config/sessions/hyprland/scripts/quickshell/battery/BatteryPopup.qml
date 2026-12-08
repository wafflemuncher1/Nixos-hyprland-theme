// ╔══════════════════════════════════════════════════════════════════╗
// ║  Battery center (Super+T, or the battery in the bar)             ║
// ║  Left: notifications, grouped by app, with Do Not Disturb and    ║
// ║  per-app mute. Right: battery, power mode, sound, brightness.    ║
// ╚══════════════════════════════════════════════════════════════════╝
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../"

Item {
    id: window
    focus: true

    property var notifModel        // the notification history from Main.qml
    property string widgetArg: ""
    property string activeMode: ""

    Scaler { id: scaler; currentWidth: Screen.width }
    function s(val) { return scaler.s(val); }
    function ic(cp) { return String.fromCodePoint(cp); }
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function closeMe() { Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh close"]); }
    Keys.onEscapePressed: closeMe()

    MatugenColors { id: _theme }
    readonly property color base: _theme.base
    readonly property color mantle: _theme.mantle
    readonly property color crust: _theme.crust
    readonly property color text: _theme.text
    readonly property color subtext0: _theme.subtext0
    readonly property color subtext1: _theme.subtext1
    readonly property color overlay0: _theme.overlay0
    readonly property color overlay1: _theme.overlay1
    readonly property color surface0: _theme.surface0
    readonly property color surface1: _theme.surface1
    readonly property color surface2: _theme.surface2
    readonly property color pink: _theme.pink
    readonly property color mauve: _theme.mauve
    readonly property color peach: _theme.peach
    readonly property color yellow: _theme.yellow
    readonly property color green: _theme.green
    readonly property color red: _theme.red
    readonly property color teal: _theme.teal
    readonly property color blue: _theme.blue

    readonly property string iBell:     ic(0xF009A)
    readonly property string iBellOff:  ic(0xF009B)
    readonly property string iMoon:     ic(0xF0594)
    readonly property string iClose:    ic(0xF0156)
    readonly property string iTrash:    ic(0xF0A7A)
    readonly property string iDown:     ic(0xF0140)
    readonly property string iUp:       ic(0xF0143)
    readonly property string iVol:      ic(0xF057E)
    readonly property string iVolOff:   ic(0xF0581)
    readonly property string iMic:      ic(0xF036C)
    readonly property string iMicOff:   ic(0xF036D)
    readonly property string iSun:      ic(0xF00DF)
    readonly property string iBolt:     ic(0xF140B)
    readonly property string iLeaf:     ic(0xF032A)
    readonly property string iRocket:   ic(0xF14DE)
    readonly property string iScale:    ic(0xF05D1)
    readonly property string iGear:     ic(0xF0493)
    readonly property string iSpeaker:  ic(0xF04C3)
    readonly property string iHead:     ic(0xF02CB)
    readonly property string iCheck:    ic(0xF012C)
    readonly property string iSparkle:  ic(0xF024A)
    readonly property string iGame:     ic(0xF0297)

    // ---------------------------------------------------------------- live data
    property var st: ({ battery: null, volume: { level: 0, muted: false }, mic: { level: 0, muted: false, present: false },
                        sinks: [], brightness: -1, profile: "", profiles: [], uptime: 0 })
    property bool dnd: false
    property int dndUntil: 0
    property var muted: []
    property real now: Date.now()
    property bool gaming: false
    property bool night: false
    Process {
        id: toggleReader
        command: ["bash", "-c", "sakura game status 2>/dev/null | jq -r .on; sakura get .display.night.on 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: { let l = this.text.trim().split("\n"); window.gaming = l[0] === "true"; window.night = l[1] === "true"; } }
    }

    Process {
        id: poller
        command: ["bash", Quickshell.env("HOME") + "/.config/hypr/scripts/quickshell/battery/status.sh"]
        stdout: StdioCollector { onStreamFinished: { try { window.st = JSON.parse(this.text); } catch (e) {} } }
    }
    Process {
        id: dndReader
        command: ["bash", "-c", "cat ~/.cache/qs_dnd 2>/dev/null || echo 0"]
        stdout: StdioCollector {
            onStreamFinished: {
                let p = this.text.trim().split(/\s+/);
                window.dndUntil = Number(p[1] || 0);
                window.dnd = p[0] === "1" && (window.dndUntil === 0 || Date.now() / 1000 < window.dndUntil);
            }
        }
    }
    FileView {
        id: prefs
        path: Quickshell.env("HOME") + "/.config/sakura/notify.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { window.muted = JSON.parse(text()).muted || []; } catch (e) { window.muted = []; } }
    }
    Timer {
        interval: 2000; running: window.visible; repeat: true; triggeredOnStart: true
        onTriggered: { poller.running = true; dndReader.running = true; toggleReader.running = true; window.now = Date.now(); }
    }

    // ---------------------------------------------------------------- notifications
    property int rev: 0
    Connections { target: window.notifModel; function onCountChanged() { window.rev++; } }
    property string filterApp: ""
    property var expandedGroups: ({})
    property int openCard: -1

    // groups: [{app, icon, items: [{i, summary, body, time, notif}]}], newest app first.
    // Rebuilt once per change (not a live binding, which would loop on the model).
    property var groups: []
    property int total: 0
    onRevChanged: Qt.callLater(rebuild)
    onNotifModelChanged: Qt.callLater(rebuild)
    Component.onCompleted: Qt.callLater(rebuild)
    function rebuild() {
        let m = notifModel, map = {}, order = [];
        if (!m) { groups = []; total = 0; return; }
        for (let i = 0; i < m.count; i++) {
            let n = m.get(i);
            if (!map[n.appName]) { map[n.appName] = { app: n.appName, icon: n.iconPath, items: [] }; order.push(n.appName); }
            map[n.appName].items.push({ i: i, summary: n.summary, body: n.body, time: n.time || 0, notif: n.notif || null });
        }
        groups = order.map(a => map[a]);
        total = m.count;
    }
    readonly property var shownGroups: filterApp === "" ? groups : groups.filter(g => g.app === filterApp)

    function ago(t) {
        if (!t) return "";
        let sec = Math.max(0, (now - t) / 1000);
        if (sec < 60) return "now";
        if (sec < 3600) return Math.floor(sec / 60) + "m";
        if (sec < 86400) return Math.floor(sec / 3600) + "h";
        return Math.floor(sec / 86400) + "d";
    }
    function iconSrc(p) {
        if (!p) return "";
        if (p.startsWith("file://")) return p;
        if (p.startsWith("/")) return "file://" + p;
        return "image://icon/" + p;
    }
    function dismissAt(i) {
        let n = notifModel.get(i);
        if (n && n.notif && n.notif.dismiss) { try { n.notif.dismiss(); } catch (e) {} }
        notifModel.remove(i);
        openCard = -1;
    }
    function clearApp(app) {
        for (let i = notifModel.count - 1; i >= 0; i--) if (notifModel.get(i).appName === app) dismissAt(i);
        if (filterApp === app) filterApp = "";
    }
    function clearAll() {
        for (let i = notifModel.count - 1; i >= 0; i--) dismissAt(i);
        filterApp = "";
    }
    function toggleMute(app) {
        let m = muted.indexOf(app) === -1 ? muted.concat([app]) : muted.filter(x => x !== app);
        muted = m;
        Quickshell.execDetached(["bash", "-c", "mkdir -p ~/.config/sakura && printf '%s' \"$1\" > ~/.config/sakura/notify.json", "_", JSON.stringify({ muted: m })]);
    }
    function setDnd(mode) {   // "off" | "on" | "hour"
        let v = mode === "off" ? "0" : (mode === "on" ? "1" : "1 " + Math.floor(Date.now() / 1000 + 3600));
        dnd = mode !== "off"; dndUntil = mode === "hour" ? Math.floor(Date.now() / 1000 + 3600) : 0;
        Quickshell.execDetached(["bash", "-c", "mkdir -p ~/.cache && echo \"$1\" > ~/.cache/qs_dnd", "_", v]);
    }

    // ---------------------------------------------------------------- controls
    function sh(cmd) { Quickshell.execDetached(["bash", "-c", cmd]); }
    function setVolume(v) { sh("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ " + (v / 100).toFixed(2)); }
    function setMic(v) { sh("wpctl set-volume @DEFAULT_AUDIO_SOURCE@ " + (v / 100).toFixed(2)); }
    function setBright(v) { sh("brightnessctl -q set " + Math.max(1, Math.round(v)) + "%"); }

    component Slider: Item {
        id: sl
        property real value: 0
        property real to: 100
        property color tint: window.pink
        property real local: value
        property bool dragging: false
        signal moved(real v)
        implicitHeight: window.s(26)
        Layout.fillWidth: true
        onValueChanged: if (!dragging) local = value
        Rectangle {
            id: track
            anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            height: window.s(8); radius: height / 2
            color: window.alpha(window.surface2, 0.6)
            Rectangle { width: Math.max(height, track.width * Math.min(1, sl.local / sl.to)); height: parent.height; radius: height / 2; color: sl.tint }
        }
        Rectangle {
            width: window.s(18); height: width; radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: track.width * Math.min(1, sl.local / sl.to) - width / 2
            color: window.text; border.width: window.s(3); border.color: sl.tint
            scale: slMa.pressed ? 1.15 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }
        }
        Timer { id: throttle; interval: 70; onTriggered: sl.moved(Math.round(sl.local)) }
        MouseArea {
            id: slMa
            anchors.fill: parent; anchors.margins: -window.s(6)
            cursorShape: Qt.PointingHandCursor
            function at(x) { return Math.max(0, Math.min(sl.to, (x - window.s(6)) / track.width * sl.to)); }
            onPressed: (e) => { sl.dragging = true; sl.local = at(e.x); throttle.restart(); }
            onPositionChanged: (e) => { if (pressed) { sl.local = at(e.x); if (!throttle.running) throttle.start(); } }
            onReleased: { sl.moved(Math.round(sl.local)); dragTail.restart(); }
            onWheel: (w) => { sl.local = Math.max(0, Math.min(sl.to, sl.local + (w.angleDelta.y > 0 ? 5 : -5))); sl.moved(Math.round(sl.local)); }
        }
        Timer { id: dragTail; interval: 1500; onTriggered: sl.dragging = false }
    }

    component Card: Rectangle {
        default property alias content: inner.data
        radius: window.s(18)
        color: window.alpha(window.surface0, 0.45)
        border.width: 1; border.color: window.alpha(window.text, 0.06)
        implicitHeight: inner.implicitHeight + window.s(28)
        Layout.fillWidth: true
        ColumnLayout { id: inner; anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: window.s(14); spacing: window.s(10) }
    }

    component RoundBtn: Rectangle {
        id: rb
        property string glyph: ""
        property bool on: false
        property color tint: window.pink
        signal clicked()
        implicitWidth: window.s(34); implicitHeight: window.s(34); radius: window.s(11)
        color: rb.on ? window.alpha(rb.tint, 0.25) : (rbMa.containsMouse ? window.alpha(window.surface2, 0.6) : window.alpha(window.surface1, 0.55))
        Text { anchors.centerIn: parent; text: rb.glyph; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(17); color: rb.on ? rb.tint : window.subtext1 }
        MouseArea { id: rbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: rb.clicked() }
    }

    // ---------------------------------------------------------------- battery helpers
    readonly property var bat: st.battery
    readonly property bool charging: bat !== null && bat.status === "Charging"
    readonly property color batColor: !bat ? window.overlay1 : (charging ? window.green : (bat.percent <= 15 ? window.red : (bat.percent <= 35 ? window.peach : window.pink)))
    function hm(min) { if (min === null || min === undefined) return ""; let h = Math.floor(min / 60), m = min % 60; return h > 0 ? h + "h " + m + "m" : m + "m"; }
    readonly property string batLine: {
        if (!bat) return "No battery";
        if (bat.status === "Full" || (bat.status === "Not charging" && bat.percent >= bat.limit - 2)) return "Full" + (bat.limit < 100 ? " · held at " + bat.limit + "%" : "");
        if (charging) return bat.minutes !== null ? "Charging · full in " + hm(bat.minutes) : "Charging";
        if (bat.status === "Discharging") return bat.minutes !== null ? hm(bat.minutes) + " left" : "On battery";
        return "Plugged in";
    }

    // ---------------------------------------------------------------- UI
    Rectangle {
        anchors.fill: parent
        radius: window.s(26)
        color: window.alpha(window.base, 0.96)
        border.width: 1; border.color: window.alpha(window.pink, 0.2)
        clip: true

        RowLayout {
            anchors.fill: parent
            anchors.margins: window.s(18)
            spacing: window.s(16)

            // ============================ notifications
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: window.s(10)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: window.s(10)
                    Text { text: window.dnd ? window.iBellOff : window.iBell; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(22); color: window.pink }
                    Text { text: "Notifications"; font.family: "JetBrains Mono"; font.pixelSize: window.s(18); font.weight: Font.Black; color: window.text }
                    Rectangle {
                        visible: window.total > 0
                        implicitWidth: cntT.implicitWidth + window.s(14); implicitHeight: window.s(22); radius: height / 2
                        color: window.alpha(window.pink, 0.2)
                        Text { id: cntT; anchors.centerIn: parent; text: window.total; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: window.pink }
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        visible: window.total > 0
                        implicitWidth: clrRow.implicitWidth + window.s(18); implicitHeight: window.s(32); radius: window.s(10)
                        color: clrMa.containsMouse ? window.alpha(window.red, 0.2) : window.alpha(window.surface1, 0.5)
                        Row { id: clrRow; anchors.centerIn: parent; spacing: window.s(6)
                              Text { text: window.iTrash; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); color: clrMa.containsMouse ? window.red : window.subtext1; anchors.verticalCenter: parent.verticalCenter }
                              Text { text: "Clear all"; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: clrMa.containsMouse ? window.red : window.subtext1; anchors.verticalCenter: parent.verticalCenter } }
                        MouseArea { id: clrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.clearAll() }
                    }
                }

                // Do Not Disturb
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: window.s(50)
                    radius: window.s(14)
                    color: window.dnd ? window.alpha(window.mauve, 0.16) : window.alpha(window.surface0, 0.45)
                    border.width: 1; border.color: window.dnd ? window.alpha(window.mauve, 0.4) : window.alpha(window.text, 0.06)
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: window.s(14); anchors.rightMargin: window.s(8)
                        spacing: window.s(10)
                        Text { text: window.iMoon; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(18); color: window.dnd ? window.mauve : window.overlay1 }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 0
                            Text { text: "Do Not Disturb"; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                            Text {
                                text: !window.dnd ? "Popups are on" : (window.dndUntil > 0 ? "Quiet until " + Qt.formatTime(new Date(window.dndUntil * 1000), "h:mm AP") : "Quiet until you turn it off")
                                font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0
                            }
                        }
                        Repeater {
                            model: [{ k: "off", l: "Off" }, { k: "hour", l: "1 hour" }, { k: "on", l: "On" }]
                            delegate: Rectangle {
                                id: dm
                                required property var modelData
                                readonly property bool sel: modelData.k === "off" ? !window.dnd : (modelData.k === "hour" ? window.dnd && window.dndUntil > 0 : window.dnd && window.dndUntil === 0)
                                implicitWidth: dmT.implicitWidth + window.s(18); implicitHeight: window.s(30); radius: window.s(9)
                                color: dm.sel ? window.mauve : (dmMa.containsMouse ? window.alpha(window.mauve, 0.2) : "transparent")
                                Text { id: dmT; anchors.centerIn: parent; text: dm.modelData.l; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: dm.sel ? window.crust : window.subtext1 }
                                MouseArea { id: dmMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.setDnd(dm.modelData.k) }
                            }
                        }
                    }
                }

                // filter by app
                Flow {
                    visible: window.groups.length > 1
                    Layout.fillWidth: true
                    spacing: window.s(6)
                    Repeater {
                        model: [{ app: "", n: window.total }].concat(window.groups.slice(0, 6).map(g => ({ app: g.app, n: g.items.length })))
                        delegate: Rectangle {
                            id: fc
                            required property var modelData
                            readonly property bool sel: window.filterApp === modelData.app
                            height: window.s(28); width: fcT.implicitWidth + window.s(20); radius: height / 2
                            color: fc.sel ? window.pink : (fcMa.containsMouse ? window.alpha(window.pink, 0.18) : window.alpha(window.surface1, 0.5))
                            Text { id: fcT; anchors.centerIn: parent; text: (fc.modelData.app === "" ? "All" : fc.modelData.app) + "  " + fc.modelData.n
                                   font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: fc.sel ? window.crust : window.text }
                            MouseArea { id: fcMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.filterApp = fc.modelData.app }
                        }
                    }
                }

                // the list
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.centerIn: parent
                        visible: window.total === 0
                        spacing: window.s(8)
                        Image {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: window.s(150); Layout.preferredHeight: window.s(80)
                            source: "../sakura/assets/sakura-logo.svg"
                            sourceSize.width: width * 2; sourceSize.height: height * 2
                            fillMode: Image.PreserveAspectFit; opacity: 0.55
                        }
                        Text { Layout.alignment: Qt.AlignHCenter; text: "You're all caught up"; font.family: "JetBrains Mono"; font.pixelSize: window.s(14); font.weight: Font.Black; color: window.text }
                        Text { Layout.alignment: Qt.AlignHCenter; text: "New notifications will land here."; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0 }
                    }

                    Flickable {
                        id: nFlick
                        anchors.fill: parent
                        visible: window.total > 0
                        contentWidth: width
                        contentHeight: nCol.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        ColumnLayout {
                            id: nCol
                            width: nFlick.width - window.s(6)
                            spacing: window.s(12)

                            Repeater {
                                model: window.shownGroups
                                delegate: ColumnLayout {
                                    id: grp
                                    required property var modelData
                                    readonly property bool isMuted: window.muted.indexOf(modelData.app) !== -1
                                    readonly property bool expanded: window.expandedGroups[modelData.app] === true
                                    readonly property int limit: grp.expanded ? 50 : 3
                                    Layout.fillWidth: true
                                    spacing: window.s(6)

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: window.s(8)
                                        Item {
                                            Layout.preferredWidth: window.s(22); Layout.preferredHeight: window.s(22)
                                            Image { id: gIcon; anchors.fill: parent; source: window.iconSrc(grp.modelData.icon); sourceSize.width: 44; sourceSize.height: 44; fillMode: Image.PreserveAspectFit }
                                            Rectangle { anchors.fill: parent; visible: gIcon.status !== Image.Ready; radius: window.s(6); color: window.alpha(window.pink, 0.2)
                                                        Text { anchors.centerIn: parent; text: grp.modelData.app.charAt(0); font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: window.pink } }
                                        }
                                        Text { text: grp.modelData.app; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text; elide: Text.ElideRight; Layout.maximumWidth: window.s(220) }
                                        Text { text: grp.modelData.items.length; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.overlay1 }
                                        Rectangle {
                                            visible: grp.isMuted
                                            implicitWidth: mutedT.implicitWidth + window.s(12); implicitHeight: window.s(18); radius: height / 2
                                            color: window.alpha(window.overlay1, 0.2)
                                            Text { id: mutedT; anchors.centerIn: parent; text: "muted"; font.family: "JetBrains Mono"; font.pixelSize: window.s(9); font.weight: Font.Black; color: window.subtext0 }
                                        }
                                        Item { Layout.fillWidth: true }
                                        RoundBtn { glyph: grp.isMuted ? window.iBellOff : window.iBell; on: grp.isMuted; tint: window.mauve; implicitWidth: window.s(28); implicitHeight: window.s(28)
                                                   onClicked: window.toggleMute(grp.modelData.app) }
                                        RoundBtn { glyph: window.iClose; tint: window.red; implicitWidth: window.s(28); implicitHeight: window.s(28); onClicked: window.clearApp(grp.modelData.app) }
                                    }

                                    Repeater {
                                        model: grp.modelData.items.slice(0, grp.limit)
                                        delegate: Rectangle {
                                            id: card
                                            required property var modelData
                                            readonly property bool open: window.openCard === modelData.i
                                            readonly property var acts: (modelData.notif && modelData.notif.actions) ? modelData.notif.actions : []
                                            Layout.fillWidth: true
                                            implicitHeight: cardCol.implicitHeight + window.s(22)
                                            radius: window.s(14)
                                            color: cardMa.containsMouse ? window.alpha(window.surface1, 0.55) : window.alpha(window.surface0, 0.5)
                                            border.width: 1; border.color: window.alpha(window.text, 0.05)
                                            MouseArea { id: cardMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                        onClicked: window.openCard = card.open ? -1 : card.modelData.i }
                                            ColumnLayout {
                                                id: cardCol
                                                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                                anchors.margins: window.s(11)
                                                spacing: window.s(4)
                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: card.modelData.summary
                                                           font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Bold; color: window.text }
                                                    Text { text: window.ago(card.modelData.time); font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1 }
                                                    Text { text: window.iClose; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); color: xMa.containsMouse ? window.red : window.overlay0
                                                           MouseArea { id: xMa; anchors.fill: parent; anchors.margins: -window.s(5); hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                                       onClicked: window.dismissAt(card.modelData.i) } }
                                                }
                                                Text {
                                                    visible: card.modelData.body !== ""
                                                    Layout.fillWidth: true
                                                    text: card.modelData.body
                                                    textFormat: Text.PlainText
                                                    wrapMode: Text.WordWrap
                                                    maximumLineCount: card.open ? 30 : 2
                                                    elide: Text.ElideRight
                                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0
                                                }
                                                Flow {
                                                    visible: card.acts.length > 0
                                                    Layout.fillWidth: true; Layout.topMargin: window.s(4)
                                                    spacing: window.s(6)
                                                    Repeater {
                                                        model: card.acts
                                                        delegate: Rectangle {
                                                            id: ab
                                                            required property var modelData
                                                            height: window.s(28); width: abT.implicitWidth + window.s(20); radius: window.s(9)
                                                            color: abMa.containsMouse ? window.pink : window.alpha(window.pink, 0.18)
                                                            Text { id: abT; anchors.centerIn: parent; text: ab.modelData.text || "Open"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black
                                                                   color: abMa.containsMouse ? window.crust : window.pink }
                                                            MouseArea { id: abMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                                        onClicked: { try { ab.modelData.invoke(); } catch (e) {} window.dismissAt(card.modelData.i); } }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        visible: grp.modelData.items.length > 3
                                        text: grp.expanded ? "Show less" : "Show all " + grp.modelData.items.length
                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.pink
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: { let e = Object.assign({}, window.expandedGroups); e[grp.modelData.app] = !grp.expanded; window.expandedGroups = e; } }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ============================ battery & sound
            ColumnLayout {
                Layout.preferredWidth: window.s(310)
                Layout.maximumWidth: window.s(310)
                Layout.fillHeight: true
                spacing: window.s(12)

                Card {
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: window.s(14)
                        Item {
                            Layout.preferredWidth: window.s(92); Layout.preferredHeight: window.s(92)
                            Canvas {
                                id: ring
                                anchors.fill: parent
                                property real pct: window.bat ? window.bat.percent : 0
                                property color col: window.batColor
                                onPctChanged: requestPaint()
                                onColChanged: requestPaint()
                                onPaint: {
                                    let ctx = getContext("2d"); ctx.reset();
                                    let c = width / 2, r = c - window.s(7);
                                    ctx.lineCap = "round";
                                    ctx.lineWidth = window.s(9); ctx.strokeStyle = window.alpha(window.surface2, 0.6).toString();
                                    ctx.beginPath(); ctx.arc(c, c, r, 0, Math.PI * 2); ctx.stroke();
                                    ctx.strokeStyle = col.toString();
                                    ctx.beginPath(); ctx.arc(c, c, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * pct / 100); ctx.stroke();
                                }
                            }
                            ColumnLayout {
                                anchors.centerIn: parent; spacing: -window.s(2)
                                Text { Layout.alignment: Qt.AlignHCenter; text: window.bat ? window.bat.percent + "%" : "AC"
                                       font.family: "JetBrains Mono"; font.pixelSize: window.s(20); font.weight: Font.Black; color: window.text }
                                Text { Layout.alignment: Qt.AlignHCenter; visible: window.charging; text: window.iBolt
                                       font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); color: window.green }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; Layout.minimumWidth: 0
                            spacing: window.s(3)
                            Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: window.batLine; font.family: "JetBrains Mono"; font.pixelSize: window.s(14); font.weight: Font.Black; color: window.text }
                            Text { visible: window.bat !== null && window.bat.watts > 0; text: (window.charging ? "In " : "Using ") + (window.bat ? window.bat.watts : 0) + " W"
                                   font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                            Text { visible: window.bat !== null && window.bat.health !== null; text: "Health " + (window.bat ? window.bat.health : 0) + "%" + (window.bat && window.bat.limit < 100 ? " · stops at " + window.bat.limit + "%" : "")
                                   font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                        }
                    }
                    // power mode
                    RowLayout {
                        visible: (window.st.profiles || []).length > 0
                        Layout.fillWidth: true
                        spacing: window.s(6)
                        Repeater {
                            model: window.st.profiles || []
                            delegate: Rectangle {
                                id: pm
                                required property string modelData
                                readonly property bool sel: window.st.profile === modelData
                                readonly property color tint: modelData === "performance" ? window.red : (modelData === "power-saver" ? window.green : window.blue)
                                Layout.fillWidth: true
                                implicitHeight: window.s(54); radius: window.s(12)
                                color: pm.sel ? window.alpha(pm.tint, 0.22) : (pmMa.containsMouse ? window.alpha(window.surface1, 0.6) : window.alpha(window.surface1, 0.35))
                                border.width: pm.sel ? 1 : 0; border.color: window.alpha(pm.tint, 0.6)
                                ColumnLayout {
                                    anchors.centerIn: parent; spacing: window.s(2)
                                    Text { Layout.alignment: Qt.AlignHCenter; text: pm.modelData === "performance" ? window.iRocket : (pm.modelData === "power-saver" ? window.iLeaf : window.iScale)
                                           font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(17); color: pm.sel ? pm.tint : window.subtext1 }
                                    Text { Layout.alignment: Qt.AlignHCenter; text: pm.modelData === "performance" ? "Fast" : (pm.modelData === "power-saver" ? "Saver" : "Balanced")
                                           font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: pm.sel ? window.text : window.subtext0 }
                                }
                                MouseArea { id: pmMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: { let s2 = Object.assign({}, window.st); s2.profile = pm.modelData; window.st = s2; window.sh("powerprofilesctl set " + pm.modelData); } }
                            }
                        }
                    }
                }

                Card {
                    // speaker
                    RowLayout {
                        Layout.fillWidth: true; spacing: window.s(10)
                        RoundBtn { glyph: window.st.volume.muted ? window.iVolOff : window.iVol; on: window.st.volume.muted; tint: window.red
                                   onClicked: { let s2 = JSON.parse(JSON.stringify(window.st)); s2.volume.muted = !s2.volume.muted; window.st = s2; window.sh("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"); } }
                        Slider { value: window.st.volume.level; to: 150; tint: window.st.volume.muted ? window.overlay1 : window.pink; onMoved: v => window.setVolume(v) }
                        Text { Layout.preferredWidth: window.s(38); horizontalAlignment: Text.AlignRight; text: window.st.volume.level + "%"
                               font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext1 }
                    }
                    // mic
                    RowLayout {
                        visible: window.st.mic.present
                        Layout.fillWidth: true; spacing: window.s(10)
                        RoundBtn { glyph: window.st.mic.muted ? window.iMicOff : window.iMic; on: window.st.mic.muted; tint: window.red
                                   onClicked: { let s2 = JSON.parse(JSON.stringify(window.st)); s2.mic.muted = !s2.mic.muted; window.st = s2; window.sh("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"); } }
                        Slider { value: window.st.mic.level; tint: window.st.mic.muted ? window.overlay1 : window.mauve; onMoved: v => window.setMic(v) }
                        Text { Layout.preferredWidth: window.s(38); horizontalAlignment: Text.AlignRight; text: window.st.mic.level + "%"
                               font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext1 }
                    }
                    // brightness
                    RowLayout {
                        visible: window.st.brightness >= 0
                        Layout.fillWidth: true; spacing: window.s(10)
                        RoundBtn { glyph: window.iSun; tint: window.yellow }
                        Slider { value: window.st.brightness; tint: window.yellow; onMoved: v => window.setBright(v) }
                        Text { Layout.preferredWidth: window.s(38); horizontalAlignment: Text.AlignRight; text: window.st.brightness + "%"
                               font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext1 }
                    }
                    // output device
                    Text { visible: (window.st.sinks || []).length > 1; text: "PLAY SOUND ON"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1 }
                    Repeater {
                        model: (window.st.sinks || []).length > 1 ? window.st.sinks : []
                        delegate: Rectangle {
                            id: sk
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: window.s(34); radius: window.s(10)
                            color: sk.modelData.active ? window.alpha(window.pink, 0.16) : (skMa.containsMouse ? window.alpha(window.surface1, 0.5) : "transparent")
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: window.s(10); anchors.rightMargin: window.s(10); spacing: window.s(8)
                                Text { text: /head|ear|buds|airpods/i.test(sk.modelData.desc) ? window.iHead : window.iSpeaker; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(15); color: sk.modelData.active ? window.pink : window.subtext1 }
                                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: sk.modelData.desc; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: sk.modelData.active ? Font.Black : Font.Normal; color: window.text }
                                Text { visible: sk.modelData.active; text: window.iCheck; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); color: window.pink }
                            }
                            MouseArea { id: skMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: { Quickshell.execDetached(["pactl", "set-default-sink", sk.modelData.name]); poller.running = true; } }
                        }
                    }
                }

                // quick toggles
                RowLayout {
                    Layout.fillWidth: true
                    spacing: window.s(10)
                    Repeater {
                        model: [{ k: "game", t: "Gaming Mode", sub: "Super+G", g: window.iGame, c: window.red },
                                { k: "night", t: "Night light", sub: "Warmer screen", g: window.iMoon, c: window.peach }]
                        delegate: Rectangle {
                            id: qt
                            required property var modelData
                            readonly property bool on: qt.modelData.k === "game" ? window.gaming : window.night
                            Layout.fillWidth: true
                            implicitHeight: window.s(64); radius: window.s(16)
                            color: qt.on ? window.alpha(qt.modelData.c, 0.22) : (qtMa.containsMouse ? window.alpha(window.surface1, 0.6) : window.alpha(window.surface0, 0.45))
                            border.width: 1; border.color: qt.on ? window.alpha(qt.modelData.c, 0.55) : window.alpha(window.text, 0.06)
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: window.s(12); anchors.rightMargin: window.s(10); spacing: window.s(10)
                                Text { text: qt.modelData.g; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(22); color: qt.on ? qt.modelData.c : window.subtext1 }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 0
                                    Text { text: qt.modelData.t; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                                    Text { text: qt.on ? "On" : qt.modelData.sub; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: qt.on ? qt.modelData.c : window.subtext0 }
                                }
                            }
                            MouseArea {
                                id: qtMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (qt.modelData.k === "game") { window.gaming = !window.gaming; Quickshell.execDetached(["sakura", "game", window.gaming ? "on" : "off"]); }
                                    else { window.night = !window.night; Quickshell.execDetached(["sakura", "display", "night", window.night ? "on" : "off"]); }
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "Up " + window.hm(Math.floor((window.st.uptime || 0) / 60))
                        font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.overlay1
                    }
                    Rectangle {
                        implicitWidth: setRow.implicitWidth + window.s(18); implicitHeight: window.s(30); radius: window.s(10)
                        color: setMa.containsMouse ? window.alpha(window.pink, 0.2) : window.alpha(window.surface1, 0.5)
                        Row { id: setRow; anchors.centerIn: parent; spacing: window.s(6)
                              Text { text: window.iGear; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); color: window.subtext1; anchors.verticalCenter: parent.verticalCenter }
                              Text { text: "Power settings"; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext1; anchors.verticalCenter: parent.verticalCenter } }
                        MouseArea { id: setMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["sakura", "open", "display"]) }
                    }
                }
            }
        }
    }
}
