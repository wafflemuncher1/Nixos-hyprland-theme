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

    // passed in by Main.qml
    property var notifModel
    property real layoutWidth: width
    property real layoutHeight: height

    Scaler { id: scaler; currentWidth: Screen.width }
    function s(val) { return scaler.s(val); }

    Keys.onEscapePressed: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh close"])
    Keys.onUpPressed:   if (selected > 0) selected--
    Keys.onDownPressed: if (selected < coins.length - 1) selected++

    // -------------------------------------------------------------------------
    // COLORS (Dynamic Matugen Palette)
    // -------------------------------------------------------------------------
    MatugenColors { id: _theme }
    readonly property color base: _theme.base
    readonly property color mantle: _theme.mantle
    readonly property color crust: _theme.crust
    readonly property color text: _theme.text
    readonly property color subtext0: _theme.subtext0
    readonly property color overlay0: _theme.overlay0
    readonly property color overlay1: _theme.overlay1
    readonly property color surface0: _theme.surface0
    readonly property color surface1: _theme.surface1
    readonly property color surface2: _theme.surface2
    readonly property color mauve: _theme.mauve
    readonly property color red: _theme.red
    readonly property color peach: _theme.peach
    readonly property color yellow: _theme.yellow
    readonly property color green: _theme.green
    readonly property color teal: _theme.teal
    readonly property color sapphire: _theme.sapphire
    readonly property color blue: _theme.blue

    // -------------------------------------------------------------------------
    // STATE
    // -------------------------------------------------------------------------
    readonly property string script: "~/.config/hypr/scripts/quickshell/markets/crypto.sh"
    property var coins: []
    property var glob: ({})
    property int selected: 0
    property string updated: ""

    readonly property var cur: (coins.length > 0 && selected < coins.length) ? coins[selected] : null
    readonly property string sym: coins.length > 0 && coins[0].sym ? coins[0].sym : "$"

    function upColor(c) { return Number(c) >= 0 ? window.green : window.red; }

    function price(p) {
        p = Number(p) || 0;
        let d = p >= 1000 ? 2 : (p >= 1 ? 2 : 5);
        return window.sym + p.toLocaleString(Qt.locale("en_US"), 'f', d);
    }
    function big(n) {
        n = Number(n) || 0;
        if (n >= 1e12) return window.sym + (n / 1e12).toFixed(2) + "T";
        if (n >= 1e9)  return window.sym + (n / 1e9).toFixed(2) + "B";
        if (n >= 1e6)  return window.sym + (n / 1e6).toFixed(2) + "M";
        return window.sym + n.toLocaleString(Qt.locale("en_US"), 'f', 0);
    }
    function num(n) {
        n = Number(n) || 0;
        if (n >= 1e9) return (n / 1e9).toFixed(2) + "B";
        if (n >= 1e6) return (n / 1e6).toFixed(2) + "M";
        return n.toLocaleString(Qt.locale("en_US"), 'f', 0);
    }
    function pct(c) {
        c = Number(c) || 0;
        return (c >= 0 ? "▲ " : "▼ ") + Math.abs(c).toFixed(2) + "%";
    }
    function fearColor(v) {
        if (v <= 25) return window.red;
        if (v <= 45) return window.peach;
        if (v <= 55) return window.yellow;
        if (v <= 75) return window.teal;
        return window.green;
    }

    // -------------------------------------------------------------------------
    // DATA
    // -------------------------------------------------------------------------
    Process {
        id: coinsProc
        command: ["bash", "-c", window.script + " coins"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let d = JSON.parse(this.text);
                    if (Array.isArray(d) && d.length > 0) {
                        window.coins = d;
                        window.updated = Qt.formatDateTime(new Date(), "h:mm AP");
                    }
                } catch (e) {}
            }
        }
    }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { coinsProc.running = false; coinsProc.running = true; } }

    Process {
        id: globProc
        command: ["bash", "-c", window.script + " global"]
        stdout: StdioCollector {
            onStreamFinished: { try { window.glob = JSON.parse(this.text); } catch (e) {} }
        }
    }
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { globProc.running = false; globProc.running = true; } }

    // -------------------------------------------------------------------------
    // INTRO
    // -------------------------------------------------------------------------
    property real introMain: 0
    property real introContent: 0
    property real globalOrbitAngle: 0
    NumberAnimation on globalOrbitAngle { from: 0; to: Math.PI * 2; duration: 90000; loops: Animation.Infinite; running: false /* still: a full-window redraw every frame for a 90 s drift */ }

    ParallelAnimation {
        running: true
        NumberAnimation { target: window; property: "introMain"; from: 0; to: 1.0; duration: 800; easing.type: Easing.OutExpo }
        SequentialAnimation {
            PauseAnimation { duration: 150 }
            NumberAnimation { target: window; property: "introContent"; from: 0; to: 1.0; duration: 700; easing.type: Easing.OutExpo }
        }
    }

    // -------------------------------------------------------------------------
    // REUSABLE PIECES
    // -------------------------------------------------------------------------
    component Spark: Canvas {
        id: spark
        property var pts: []
        property color col: window.green
        property bool fill: false
        property real lineWidth: 2
        onPtsChanged: requestPaint()
        onColChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            let ctx = getContext("2d");
            ctx.reset();
            let p = pts || [];
            if (p.length < 2) return;
            let mn = Math.min.apply(null, p), mx = Math.max.apply(null, p);
            let rng = (mx - mn) || 1;
            let pad = lineWidth + 1;
            let X = i => (i / (p.length - 1)) * width;
            let Y = v => pad + (1 - (v - mn) / rng) * (height - pad * 2);

            ctx.beginPath();
            ctx.moveTo(X(0), Y(p[0]));
            for (let i = 1; i < p.length; i++) ctx.lineTo(X(i), Y(p[i]));

            if (fill) {
                ctx.save();
                ctx.lineTo(width, height);
                ctx.lineTo(0, height);
                ctx.closePath();
                let g = ctx.createLinearGradient(0, 0, 0, height);
                g.addColorStop(0, Qt.rgba(col.r, col.g, col.b, 0.35));
                g.addColorStop(1, Qt.rgba(col.r, col.g, col.b, 0.0));
                ctx.fillStyle = g;
                ctx.fill();
                ctx.restore();
                ctx.beginPath();
                ctx.moveTo(X(0), Y(p[0]));
                for (let j = 1; j < p.length; j++) ctx.lineTo(X(j), Y(p[j]));
            }
            ctx.strokeStyle = col;
            ctx.lineWidth = lineWidth;
            ctx.lineJoin = "round";
            ctx.stroke();
        }
    }

    component GlobalTile: Rectangle {
        id: gt
        property string label: ""
        property string value: ""
        property string sub: ""
        property color subColor: window.subtext0
        property string icon: ""
        property color tint: window.blue
        Layout.fillWidth: true
        Layout.preferredHeight: window.s(84)
        radius: window.s(14)
        color: Qt.rgba(window.surface0.r, window.surface0.g, window.surface0.b, 0.55)
        border.width: 1
        border.color: Qt.rgba(tint.r, tint.g, tint.b, 0.18)
        RowLayout {
            anchors.fill: parent
            anchors.margins: window.s(14)
            spacing: window.s(12)
            Text { text: gt.icon; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(26); color: gt.tint }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: window.s(1)
                Text { text: gt.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext0 }
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: gt.value; font.family: "JetBrains Mono"; font.pixelSize: window.s(17); font.weight: Font.Black; color: window.text }
                Text { visible: gt.sub !== ""; text: gt.sub; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: gt.subColor }
            }
        }
    }

    component StatBox: Rectangle {
        id: sb
        property string label: ""
        property string value: ""
        property color valueColor: window.text
        Layout.fillWidth: true
        Layout.preferredHeight: window.s(62)
        radius: window.s(12)
        color: Qt.rgba(window.surface0.r, window.surface0.g, window.surface0.b, 0.45)
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: window.s(10)
            spacing: window.s(2)
            Text { text: sb.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Bold; color: window.subtext0 }
            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: sb.value; font.family: "JetBrains Mono"; font.pixelSize: window.s(15); font.weight: Font.Black; color: sb.valueColor }
        }
    }

    // -------------------------------------------------------------------------
    // UI
    // -------------------------------------------------------------------------
    Item {
        anchors.fill: parent
        scale: 0.95 + (0.05 * introMain)
        opacity: introMain
        transform: Translate { y: window.s(20) * (1 - introMain) }

        Rectangle {
            anchors.fill: parent
            radius: window.s(20)
            color: window.base
            border.color: window.surface0
            border.width: 1
            clip: true

            readonly property color mood: window.cur ? window.upColor(window.cur.ch24h) : window.mauve
            Rectangle {
                width: parent.width * 0.7; height: width; radius: width / 2
                x: (parent.width / 2 - width / 2) + Math.cos(window.globalOrbitAngle * 2) * window.s(200)
                y: (parent.height / 2 - height / 2) + Math.sin(window.globalOrbitAngle * 2) * window.s(120)
                opacity: 0.05; color: parent.mood
                Behavior on color { ColorAnimation { duration: 800 } }
            }
            Rectangle {
                width: parent.width * 0.8; height: width; radius: width / 2
                x: (parent.width / 2 - width / 2) + Math.sin(window.globalOrbitAngle * 1.5) * window.s(-200)
                y: (parent.height / 2 - height / 2) + Math.cos(window.globalOrbitAngle * 1.5) * window.s(-120)
                opacity: 0.035; color: window.blue
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: window.s(22)
                spacing: window.s(16)

                // ---------------- HEADER ----------------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: window.s(12)
                    Text { text: "󰠓"; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(30); color: window.peach }
                    Text { text: "Markets"; font.family: "JetBrains Mono"; font.pixelSize: window.s(26); font.weight: Font.Black; color: window.text }
                    Rectangle {
                        width: window.s(9); height: width; radius: width / 2
                        color: window.coins.length > 0 ? window.green : window.overlay1
                        SequentialAnimation on opacity {
                            running: window.coins.length > 0; loops: Animation.Infinite
                            NumberAnimation { to: 0.3; duration: 900 }
                            NumberAnimation { to: 1.0; duration: 900 }
                        }
                    }
                    Text {
                        text: window.coins.length > 0 ? ("LIVE · updated " + window.updated) : "connecting…"
                        font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext0
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "↑↓ to browse · esc to close"
                        font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.overlay1
                    }
                }

                // ---------------- GLOBAL STATS ----------------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: window.s(10)
                    opacity: window.introContent

                    GlobalTile {
                        label: "TOTAL MARKET CAP"; icon: "󰐳"; tint: window.blue
                        value: window.glob.mcap ? window.big(window.glob.mcap) : "—"
                        sub: window.glob.mcap ? (window.pct(window.glob.mcapCh24h) + " 24h") : ""
                        subColor: window.upColor(window.glob.mcapCh24h)
                    }
                    GlobalTile {
                        label: "24H VOLUME"; icon: "󰕾"; tint: window.sapphire
                        value: window.glob.volume ? window.big(window.glob.volume) : "—"
                        sub: window.glob.coins ? (window.num(window.glob.coins) + " coins tracked") : ""
                    }
                    GlobalTile {
                        label: "DOMINANCE"; icon: "󰠓"; tint: window.peach
                        value: window.glob.btcDom ? ("BTC " + Number(window.glob.btcDom).toFixed(1) + "%") : "—"
                        sub: window.glob.ethDom ? ("ETH " + Number(window.glob.ethDom).toFixed(1) + "%") : ""
                    }

                    // fear & greed gauge
                    Rectangle {
                        id: fearTile
                        Layout.fillWidth: true
                        Layout.preferredHeight: window.s(84)
                        radius: window.s(14)
                        readonly property int fv: Number(window.glob.fear) || 0
                        readonly property color fc: window.fearColor(fv)
                        color: Qt.rgba(window.surface0.r, window.surface0.g, window.surface0.b, 0.55)
                        border.width: 1
                        border.color: Qt.rgba(fc.r, fc.g, fc.b, 0.25)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: window.s(12)
                            spacing: window.s(12)
                            Canvas {
                                id: gauge
                                Layout.preferredWidth: window.s(70); Layout.preferredHeight: window.s(46)
                                property int val: fearTile.fv
                                property color col: fearTile.fc
                                onValChanged: requestPaint()
                                onColChanged: requestPaint()
                                onPaint: {
                                    let ctx = getContext("2d"); ctx.reset();
                                    let cx = width / 2, cy = height - 4, r = Math.min(width / 2, height) - 5;
                                    ctx.lineCap = "round"; ctx.lineWidth = window.s(7);
                                    ctx.beginPath(); ctx.arc(cx, cy, r, Math.PI, 2 * Math.PI);
                                    ctx.strokeStyle = Qt.rgba(window.text.r, window.text.g, window.text.b, 0.1); ctx.stroke();
                                    if (val > 0) {
                                        ctx.beginPath(); ctx.arc(cx, cy, r, Math.PI, Math.PI + Math.PI * (val / 100));
                                        ctx.strokeStyle = col; ctx.stroke();
                                    }
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: window.s(1)
                                Text { text: "FEAR & GREED"; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext0 }
                                Text { text: fearTile.fv > 0 ? String(fearTile.fv) : "—"; font.family: "JetBrains Mono"; font.pixelSize: window.s(17); font.weight: Font.Black; color: fearTile.fc }
                                Text { text: window.glob.fearText || ""; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext0 }
                            }
                        }
                    }
                }

                // ---------------- BODY ----------------
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: window.s(16)
                    opacity: window.introContent
                    transform: Translate { y: window.s(15) * (1 - window.introContent) }

                    // ===== coin list =====
                    Rectangle {
                        Layout.preferredWidth: parent.width * 0.44
                        Layout.fillHeight: true
                        radius: window.s(16)
                        color: Qt.rgba(window.surface0.r, window.surface0.g, window.surface0.b, 0.3)
                        border.width: 1
                        border.color: Qt.rgba(window.text.r, window.text.g, window.text.b, 0.05)

                        ListView {
                            id: list
                            anchors.fill: parent
                            anchors.margins: window.s(8)
                            clip: true
                            spacing: window.s(4)
                            model: window.coins
                            currentIndex: window.selected
                            boundsBehavior: Flickable.StopAtBounds
                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                            delegate: Rectangle {
                                id: row
                                required property var modelData
                                required property int index
                                property bool active: index === window.selected
                                property bool hovered: rowMouse.containsMouse
                                width: list.width - window.s(6)
                                height: window.s(62)
                                radius: window.s(12)
                                color: active ? Qt.rgba(window.surface1.r, window.surface1.g, window.surface1.b, 0.8)
                                              : (hovered ? Qt.rgba(window.surface1.r, window.surface1.g, window.surface1.b, 0.4) : "transparent")
                                border.width: active ? 1 : 0
                                border.color: Qt.rgba(window.upColor(modelData.ch24h).r, window.upColor(modelData.ch24h).g, window.upColor(modelData.ch24h).b, 0.4)
                                Behavior on color { ColorAnimation { duration: 150 } }

                                MouseArea { id: rowMouse; anchors.fill: parent; hoverEnabled: true; onClicked: window.selected = row.index }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: window.s(12); anchors.rightMargin: window.s(12)
                                    spacing: window.s(12)

                                    Text {
                                        text: row.modelData.rank ? ("#" + row.modelData.rank) : ""
                                        Layout.preferredWidth: window.s(30)
                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Bold; color: window.overlay1
                                    }
                                    Image {
                                        source: row.modelData.image || ""
                                        Layout.preferredWidth: window.s(30); Layout.preferredHeight: window.s(30)
                                        sourceSize.width: 64; sourceSize.height: 64
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true; asynchronous: true
                                    }
                                    ColumnLayout {
                                        Layout.preferredWidth: window.s(110)
                                        spacing: -1
                                        Text { text: row.modelData.symbol; font.family: "JetBrains Mono"; font.pixelSize: window.s(14); font.weight: Font.Black; color: window.text }
                                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: row.modelData.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Bold; color: window.subtext0 }
                                    }
                                    Spark {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: window.s(30)
                                        pts: row.modelData.spark
                                        col: window.upColor(row.modelData.ch7d)
                                        lineWidth: 1.5
                                    }
                                    ColumnLayout {
                                        Layout.preferredWidth: window.s(120)
                                        spacing: -1
                                        Text { Layout.alignment: Qt.AlignRight; text: window.price(row.modelData.price); font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text }
                                        Text { Layout.alignment: Qt.AlignRight; text: window.pct(row.modelData.ch24h); font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.upColor(row.modelData.ch24h) }
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: window.coins.length === 0
                                text: "Loading prices…"
                                font.family: "JetBrains Mono"; font.pixelSize: window.s(13); color: window.subtext0
                            }
                        }
                    }

                    // ===== detail =====
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: window.s(16)
                        color: Qt.rgba(window.surface0.r, window.surface0.g, window.surface0.b, 0.3)
                        border.width: 1
                        border.color: Qt.rgba(window.text.r, window.text.g, window.text.b, 0.05)

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: window.s(18)
                            spacing: window.s(14)
                            visible: window.cur !== null

                            // title + price
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: window.s(14)
                                Image {
                                    source: window.cur ? (window.cur.image || "") : ""
                                    Layout.preferredWidth: window.s(48); Layout.preferredHeight: window.s(48)
                                    sourceSize.width: 96; sourceSize.height: 96
                                    fillMode: Image.PreserveAspectFit; smooth: true; asynchronous: true
                                }
                                ColumnLayout {
                                    spacing: -2
                                    Text { text: window.cur ? window.cur.name : ""; font.family: "JetBrains Mono"; font.pixelSize: window.s(20); font.weight: Font.Black; color: window.text }
                                    Text { text: window.cur ? (window.cur.symbol + (window.cur.rank ? ("  ·  rank #" + window.cur.rank) : "")) : ""; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext0 }
                                }
                                Item { Layout.fillWidth: true }
                                ColumnLayout {
                                    spacing: -2
                                    Text { Layout.alignment: Qt.AlignRight; text: window.cur ? window.price(window.cur.price) : ""; font.family: "JetBrains Mono"; font.pixelSize: window.s(30); font.weight: Font.Black; color: window.text }
                                    RowLayout {
                                        Layout.alignment: Qt.AlignRight
                                        spacing: window.s(6)
                                        Repeater {
                                            model: window.cur ? [ ["1H", window.cur.ch1h], ["24H", window.cur.ch24h], ["7D", window.cur.ch7d] ] : []
                                            delegate: Rectangle {
                                                required property var modelData
                                                implicitWidth: chip.implicitWidth + window.s(14)
                                                implicitHeight: window.s(22)
                                                radius: window.s(7)
                                                color: Qt.rgba(window.upColor(modelData[1]).r, window.upColor(modelData[1]).g, window.upColor(modelData[1]).b, 0.15)
                                                Text {
                                                    id: chip
                                                    anchors.centerIn: parent
                                                    text: parent.modelData[0] + " " + window.pct(parent.modelData[1])
                                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black
                                                    color: window.upColor(parent.modelData[1])
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // big 7 day chart
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.minimumHeight: window.s(160)
                                radius: window.s(12)
                                color: Qt.rgba(window.mantle.r, window.mantle.g, window.mantle.b, 0.5)

                                Text {
                                    anchors.top: parent.top; anchors.left: parent.left; anchors.margins: window.s(10)
                                    text: "7 DAYS"
                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1
                                }
                                Spark {
                                    anchors.fill: parent
                                    anchors.topMargin: window.s(28); anchors.bottomMargin: window.s(8)
                                    anchors.leftMargin: window.s(8); anchors.rightMargin: window.s(8)
                                    pts: window.cur ? window.cur.spark : []
                                    col: window.cur ? window.upColor(window.cur.ch7d) : window.green
                                    fill: true
                                    lineWidth: 2.5
                                }
                            }

                            // 24h range bar
                            ColumnLayout {
                                id: rangeCol
                                Layout.fillWidth: true
                                spacing: window.s(6)
                                readonly property real lo: window.cur ? Number(window.cur.low) || 0 : 0
                                readonly property real hi: window.cur ? Number(window.cur.high) || 0 : 0
                                readonly property real now: window.cur ? Number(window.cur.price) || 0 : 0
                                readonly property real frac: hi > lo ? Math.max(0, Math.min(1, (now - lo) / (hi - lo))) : 0.5
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "24H LOW  " + window.price(rangeCol.lo); font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Bold; color: window.red }
                                    Item { Layout.fillWidth: true }
                                    Text { text: "24H HIGH  " + window.price(rangeCol.hi); font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Bold; color: window.green }
                                }
                                Rectangle {
                                    id: rangeTrack
                                    Layout.fillWidth: true
                                    height: window.s(6); radius: height / 2
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: Qt.rgba(window.red.r, window.red.g, window.red.b, 0.6) }
                                        GradientStop { position: 1.0; color: Qt.rgba(window.green.r, window.green.g, window.green.b, 0.6) }
                                    }
                                    Rectangle {
                                        width: window.s(14); height: width; radius: width / 2
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: rangeCol.frac * (rangeTrack.width - width)
                                        color: window.text
                                        border.width: 2; border.color: window.base
                                        Behavior on x { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                                    }
                                }
                            }

                            // stats
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 3
                                columnSpacing: window.s(8)
                                rowSpacing: window.s(8)
                                StatBox { label: "MARKET CAP";  value: window.cur ? window.big(window.cur.mcap) : "—" }
                                StatBox { label: "24H VOLUME";  value: window.cur ? window.big(window.cur.volume) : "—" }
                                StatBox { label: "SUPPLY";      value: window.cur ? (window.num(window.cur.supply) + " " + window.cur.symbol) : "—" }
                                StatBox { label: "ALL-TIME HIGH"; value: window.cur ? window.price(window.cur.ath) : "—" }
                                StatBox {
                                    label: "FROM ATH"
                                    value: window.cur ? window.pct(window.cur.athPct) : "—"
                                    valueColor: window.cur ? window.upColor(window.cur.athPct) : window.text
                                }
                                StatBox {
                                    label: "VOL / MCAP"
                                    value: (window.cur && Number(window.cur.mcap) > 0) ? ((Number(window.cur.volume) / Number(window.cur.mcap)) * 100).toFixed(1) + "%" : "—"
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: window.cur === null
                            text: "Waiting for market data…"
                            font.family: "JetBrains Mono"; font.pixelSize: window.s(13); color: window.subtext0
                        }
                    }
                }
            }
        }
    }
}
