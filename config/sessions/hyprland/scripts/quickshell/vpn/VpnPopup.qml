import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Effects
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
    readonly property string script: "~/.config/hypr/scripts/quickshell/vpn/vpn.sh"

    property var info: ({ vpn: {}, local: {}, wifi: {}, dns: { servers: [] }, services: {}, interfaces: [] })
    property var pub: ({})
    property bool busy: false
    property bool loaded: false

    readonly property bool vpnOn: info.vpn && info.vpn.active === true
    readonly property bool isBusy: busy || (info.vpn && info.vpn.busy === true)
    readonly property color accent: isBusy ? yellow : (vpnOn ? green : red)

    function v(x) { return (x === undefined || x === null || x === "") ? "—" : String(x); }

    function bytes(b) {
        b = Number(b) || 0;
        let u = ["B", "KB", "MB", "GB", "TB"], i = 0;
        while (b >= 1024 && i < 4) { b /= 1024; i++; }
        return b.toFixed(i === 0 ? 0 : 1) + " " + u[i];
    }

    function band(freq) {
        let f = Number(freq);
        if (!f) return "";
        if (f >= 5925) return "6 GHz";
        if (f >= 4900) return "5 GHz";
        return "2.4 GHz";
    }

    // -------------------------------------------------------------------------
    // DATA
    // -------------------------------------------------------------------------
    Process {
        id: infoProc
        command: ["bash", "-c", window.script + " info"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { window.info = JSON.parse(this.text); window.loaded = true; } catch (e) {}
            }
        }
    }
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { infoProc.running = false; infoProc.running = true; } }

    Process {
        id: pubProc
        command: ["bash", "-c", window.script + " public"]
        stdout: StdioCollector {
            onStreamFinished: { try { window.pub = JSON.parse(this.text); } catch (e) {} }
        }
    }
    Timer { id: pubTimer; interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { pubProc.running = false; pubProc.running = true; } }

    Process {
        id: actionProc
        property string action: "toggle"
        command: ["bash", "-c", window.script + " " + action]
        onExited: {
            window.busy = false;
            window.pub = ({});
            infoProc.running = false; infoProc.running = true;
            pubProc.running = false; pubProc.running = true;
        }
    }

    function runAction(a) {
        if (window.isBusy) return;
        window.busy = true;
        actionProc.action = a;
        actionProc.running = true;
    }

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
    component StatTile: Rectangle {
        id: tile
        property string label: ""
        property string value: ""
        property string icon: ""
        property color tint: window.blue
        Layout.fillWidth: true
        Layout.preferredHeight: window.s(78)
        radius: window.s(14)
        color: Qt.rgba(window.surface0.r, window.surface0.g, window.surface0.b, 0.55)
        border.width: 1
        border.color: Qt.rgba(tint.r, tint.g, tint.b, 0.18)

        RowLayout {
            anchors.fill: parent
            anchors.margins: window.s(14)
            spacing: window.s(12)
            Text {
                text: tile.icon
                font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(26)
                color: tile.tint
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: window.s(2)
                Text {
                    text: tile.label
                    font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold
                    color: window.subtext0
                }
                Text {
                    Layout.fillWidth: true
                    text: tile.value
                    elide: Text.ElideRight
                    font.family: "JetBrains Mono"; font.pixelSize: window.s(15); font.weight: Font.Black
                    color: window.text
                }
            }
        }
    }

    component InfoCard: Rectangle {
        id: card
        property string title: ""
        property string icon: ""
        property color tint: window.mauve
        property var rows: []   // [{ k: "Label", v: "value", c: optionalColor }]
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop
        implicitHeight: cardCol.implicitHeight + window.s(28)
        radius: window.s(16)
        color: Qt.rgba(window.surface0.r, window.surface0.g, window.surface0.b, 0.45)
        border.width: 1
        border.color: Qt.rgba(window.text.r, window.text.g, window.text.b, 0.06)

        ColumnLayout {
            id: cardCol
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: window.s(14)
            spacing: window.s(8)

            RowLayout {
                spacing: window.s(8)
                Text { text: card.icon; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(18); color: card.tint }
                Text { text: card.title; font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(window.text.r, window.text.g, window.text.b, 0.06) }

            Repeater {
                model: card.rows
                delegate: RowLayout {
                    Layout.fillWidth: true
                    spacing: window.s(10)
                    Text {
                        text: modelData.k
                        Layout.preferredWidth: window.s(110)
                        font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Bold
                        color: window.subtext0
                    }
                    Text {
                        Layout.fillWidth: true
                        text: window.v(modelData.v)
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideMiddle
                        font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black
                        color: modelData.c !== undefined ? modelData.c : window.text
                    }
                }
            }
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

            // background blobs (same vibe as the other popups)
            Rectangle {
                width: parent.width * 0.8; height: width; radius: width / 2
                x: (parent.width / 2 - width / 2) + Math.cos(window.globalOrbitAngle * 2) * window.s(150)
                y: (parent.height / 2 - height / 2) + Math.sin(window.globalOrbitAngle * 2) * window.s(100)
                opacity: 0.06; color: window.accent
            }
            Rectangle {
                width: parent.width * 0.9; height: width; radius: width / 2
                x: (parent.width / 2 - width / 2) + Math.sin(window.globalOrbitAngle * 1.5) * window.s(-150)
                y: (parent.height / 2 - height / 2) + Math.cos(window.globalOrbitAngle * 1.5) * window.s(-100)
                opacity: 0.04; color: Qt.lighter(window.accent, 1.3)
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: window.s(22)
                spacing: window.s(16)

                // ---------------- HEADER ----------------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: window.s(18)

                    // status orb
                    Item {
                        Layout.preferredWidth: window.s(84); Layout.preferredHeight: window.s(84)

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width * 1.25; height: width; radius: width / 2
                            color: window.accent; opacity: 0.12
                            SequentialAnimation on scale {
                                running: window.vpnOn || window.isBusy
                                loops: Animation.Infinite
                                NumberAnimation { to: 1.12; duration: window.isBusy ? 500 : 1800; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1.0;  duration: window.isBusy ? 500 : 1800; easing.type: Easing.InOutSine }
                            }
                        }
                        Rectangle {
                            id: orb
                            anchors.fill: parent
                            radius: width / 2
                            color: window.mantle
                            border.width: 2
                            border.color: window.accent
                            Text {
                                anchors.centerIn: parent
                                text: "󰖂"
                                font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(40)
                                color: window.accent
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: window.s(2)
                        Text {
                            text: window.isBusy ? "Working…" : (window.vpnOn ? "Protected" : "Not protected")
                            font.family: "JetBrains Mono"; font.pixelSize: window.s(26); font.weight: Font.Black
                            color: window.accent
                        }
                        Text {
                            text: window.vpnOn
                                  ? ("Proton VPN · " + window.v(window.info.vpn.iface) + " · via " + window.v(window.info.vpn.via))
                                  : "Traffic is going out over " + window.v(window.info.local.connection || info.local.iface)
                            font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Bold
                            color: window.subtext0
                        }
                    }

                    // connect / disconnect button
                    Rectangle {
                        id: actionBtn
                        property bool hovered: btnMouse.containsMouse
                        Layout.preferredWidth: window.s(170); Layout.preferredHeight: window.s(52)
                        radius: window.s(14)
                        color: window.isBusy ? Qt.rgba(window.yellow.r, window.yellow.g, window.yellow.b, 0.2)
                             : (window.vpnOn ? (hovered ? window.red : Qt.rgba(window.red.r, window.red.g, window.red.b, 0.18))
                                             : (hovered ? window.green : Qt.rgba(window.green.r, window.green.g, window.green.b, 0.18)))
                        border.width: 1
                        border.color: window.vpnOn ? window.red : window.green
                        scale: hovered ? 1.04 : 1.0
                        Behavior on color { ColorAnimation { duration: 200 } }
                        Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutExpo } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: window.s(8)
                            Text {
                                text: window.isBusy ? "󰔟" : "󰐥"
                                font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(20)
                                color: actionBtn.hovered && !window.isBusy ? window.crust : (window.isBusy ? window.yellow : (window.vpnOn ? window.red : window.green))
                                RotationAnimation on rotation { running: window.isBusy; from: 0; to: 360; duration: 1200; loops: Animation.Infinite }
                            }
                            Text {
                                text: window.isBusy ? "Working" : (window.vpnOn ? "Disconnect" : "Connect")
                                font.family: "JetBrains Mono"; font.pixelSize: window.s(14); font.weight: Font.Black
                                color: actionBtn.hovered && !window.isBusy ? window.crust : window.text
                            }
                        }
                        MouseArea {
                            id: btnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: window.runAction(window.vpnOn ? "disconnect" : "connect")
                        }
                    }
                }

                // ---------------- STAT TILES ----------------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: window.s(10)
                    opacity: window.introContent
                    StatTile { label: "PUBLIC IP"; icon: "󰩟"; tint: window.accent; value: window.pub.ip ? window.pub.ip : "checking…" }
                    StatTile {
                        label: "LOCATION"; icon: "󰍎"; tint: window.peach
                        value: window.pub.city ? (window.pub.city + ", " + window.v(window.pub.country)) : "—"
                    }
                    StatTile { label: "PING"; icon: "󰓅"; tint: window.teal; value: info.local.ping ? (Math.round(Number(info.local.ping)) + " ms") : "—" }
                    StatTile {
                        label: window.vpnOn ? "TUNNEL TRAFFIC" : "TRAFFIC";
                        icon: "󰯎"; tint: window.blue
                        value: window.vpnOn ? ("↓" + window.bytes(info.vpn.rx) + " ↑" + window.bytes(info.vpn.tx))
                                            : ("↓" + window.bytes(info.local.rx) + " ↑" + window.bytes(info.local.tx))
                    }
                }

                // ---------------- DETAIL CARDS ----------------
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: cardsGrid.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    opacity: window.introContent
                    transform: Translate { y: window.s(15) * (1 - window.introContent) }
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    GridLayout {
                        id: cardsGrid
                        width: parent.width - window.s(6)
                        columns: 2
                        columnSpacing: window.s(12)
                        rowSpacing: window.s(12)

                        InfoCard {
                            title: "Tunnel"; icon: "󰖂"; tint: window.accent
                            rows: [
                                { k: "Status",     v: window.vpnOn ? "Connected" : "Disconnected", c: window.accent },
                                { k: "Interface",  v: info.vpn.iface },
                                { k: "Method",     v: window.vpnOn ? info.vpn.via : "" },
                                { k: "Tunnel IPv4", v: info.vpn.tunnel4 },
                                { k: "Tunnel IPv6", v: info.vpn.tunnel6 },
                                { k: "Server",     v: info.vpn.endpoint },
                                { k: "Handshake",  v: info.vpn.handshake ? (info.vpn.handshake + "s ago") : "" },
                                { k: "MTU",        v: info.vpn.mtu }
                            ]
                        }

                        InfoCard {
                            title: "Public identity"; icon: "󰖟"; tint: window.peach
                            rows: [
                                { k: "IP",        v: window.pub.ip },
                                { k: "Hostname",  v: window.pub.hostname },
                                { k: "City",      v: window.pub.city },
                                { k: "Region",    v: window.pub.region },
                                { k: "Country",   v: window.pub.country },
                                { k: "Provider",  v: window.pub.org },
                                { k: "Timezone",  v: window.pub.timezone },
                                { k: "Coords",    v: window.pub.loc }
                            ]
                        }

                        InfoCard {
                            title: "Local network"; icon: "󰛳"; tint: window.blue
                            rows: [
                                { k: "Connection", v: info.local.connection },
                                { k: "Type",       v: info.local.type },
                                { k: "Interface",  v: info.local.iface },
                                { k: "Local IPv4", v: info.local.ip4 },
                                { k: "Local IPv6", v: info.local.ip6 },
                                { k: "Gateway",    v: info.local.gateway },
                                { k: "Subnet",     v: info.local.subnet },
                                { k: "MAC",        v: info.local.mac },
                                { k: "Link speed", v: (info.local.speed && Number(info.local.speed) > 0) ? (info.local.speed + " Mb/s") : "" },
                                { k: "Total ↓/↑",  v: window.bytes(info.local.rx) + " / " + window.bytes(info.local.tx) }
                            ]
                        }

                        InfoCard {
                            title: "Wi-Fi"; icon: "󰤨"; tint: window.sapphire
                            visible: info.local.type === "wifi"
                            rows: [
                                { k: "SSID",      v: info.wifi.ssid },
                                { k: "Signal",    v: info.wifi.signal_pct ? (info.wifi.signal_pct + "%  (" + window.v(window.info.wifi.signal_dbm) + " dBm)") : "" },
                                { k: "Band",      v: window.band(info.wifi.freq) },
                                { k: "Frequency", v: info.wifi.freq ? (info.wifi.freq + " MHz") : "" },
                                { k: "Channel",   v: info.wifi.channel },
                                { k: "Bitrate",   v: info.wifi.bitrate },
                                { k: "Security",  v: info.wifi.security }
                            ]
                        }

                        InfoCard {
                            title: "DNS & privacy"; icon: "󰒃"; tint: window.mauve
                            rows: {
                                let r = [];
                                let srv = (info.dns && info.dns.servers) ? info.dns.servers : [];
                                if (srv.length === 0) r.push({ k: "DNS", v: "" });
                                for (let i = 0; i < srv.length; i++) r.push({ k: i === 0 ? "DNS servers" : "", v: srv[i] });
                                r.push({ k: "DNS over TLS", v: info.dns ? info.dns.dot : "" });
                                r.push({ k: "NextDNS",   v: info.services.nextdns ? "active" : "inactive", c: info.services.nextdns ? window.green : window.overlay1 });
                                r.push({ k: "Tor",       v: info.services.tor ? "active" : "inactive", c: info.services.tor ? window.green : window.overlay1 });
                                r.push({ k: "Tailscale", v: info.services.tailscale ? ("active " + (info.services.tailscale_ip || "")) : "inactive", c: info.services.tailscale ? window.green : window.overlay1 });
                                return r;
                            }
                        }

                        InfoCard {
                            title: "Interfaces"; icon: "󰈀"; tint: window.teal
                            rows: {
                                let r = [];
                                let l = info.interfaces || [];
                                for (let i = 0; i < l.length; i++) {
                                    let up = l[i].state === "UP" || l[i].state === "UNKNOWN";
                                    r.push({ k: l[i].name, v: (l[i].ip || "no ip") + "  " + l[i].state, c: up ? window.text : window.overlay1 });
                                }
                                return r;
                            }
                        }
                    }
                }
            }
        }
    }
}
