// ╔══════════════════════════════════════════════════════════════════╗
// ║  Sakura Settings                                                 ║
// ║  Everything here goes through the `sakura` command, which edits  ║
// ║  ~/nixos/sakura.json. Nothing in this file touches Nix directly. ║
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

    // passed in by Main.qml
    property var notifModel
    property real layoutWidth: width
    property real layoutHeight: height

    Scaler { id: scaler; currentWidth: Screen.width }
    function s(val) { return scaler.s(val); }
    function ic(cp) { return String.fromCodePoint(cp); }

    Keys.onEscapePressed: closeMe()
    function closeMe() { Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh close"]); }

    // -------------------------------------------------------------------------
    // COLORS (Dynamic Matugen Palette)
    // -------------------------------------------------------------------------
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
    readonly property color red: _theme.red
    readonly property color peach: _theme.peach
    readonly property color yellow: _theme.yellow
    readonly property color green: _theme.green
    readonly property color teal: _theme.teal
    readonly property color blue: _theme.blue

    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

    // -------------------------------------------------------------------------
    // ICONS (Nerd Font code points)
    // -------------------------------------------------------------------------
    readonly property string iFlower:  ic(0xF024A)
    readonly property string iApps:    ic(0xF003B)
    readonly property string iKey:     ic(0xF0306)
    readonly property string iSystem:  ic(0xF0493)
    readonly property string iClassic: ic(0xF08BB)
    readonly property string iSearch:  ic(0xF0349)
    readonly property string iPlus:    ic(0xF0415)
    readonly property string iCheck:   ic(0xF012C)
    readonly property string iClose:   ic(0xF0156)
    readonly property string iDelete:  ic(0xF01B4)
    readonly property string iSpin:    ic(0xF0772)
    readonly property string iAlert:   ic(0xF0026)
    readonly property string iVpn:     ic(0xF0582)
    readonly property string iLock:    ic(0xF099D)
    readonly property string iDown:    ic(0xF01DA)
    readonly property string iRefresh: ic(0xF0450)
    readonly property string iTest:    ic(0xF0668)
    readonly property string iHistory: ic(0xF02DA)
    readonly property string iGit:     ic(0xF02A4)
    readonly property string iConsole: ic(0xF018D)
    readonly property string iPkg:     ic(0xF03D6)
    readonly property string iInfo:    ic(0xF02FD)
    readonly property string iRestore: ic(0xF006F)
    readonly property string iBranch:  ic(0xF062C)
    readonly property string iNix:     ic(0xF313)

    // -------------------------------------------------------------------------
    // STATE
    // -------------------------------------------------------------------------
    property int tab: 0                      // 0 apps · 1 keys & vpn · 2 system
    property var status: ({})
    property var apps: []
    property var results: []
    property bool searching: false
    property bool searchedOnce: false
    property string lastQuery: ""
    property string busyApp: ""
    property var secrets: []
    property var vpnFiles: []
    property bool deleteOriginal: true
    property var gens: []
    property string logText: ""
    property string toastText: ""
    property bool toastError: false
    property bool saving: false
    property string prevRbState: ""
    property real rebuildRequestedAt: 0
    property string requestedMode: ""
    property var canSudo: null              // checked once when the window opens

    readonly property var rb: (status && status.rebuild) ? status.rebuild : ({ state: "idle", message: "" })
    readonly property bool rebuilding: rb.state === "running"
    readonly property bool pending: status.pending === true
    readonly property var addedApps: status.added || []
    readonly property var removedApps: status.removed || []
    readonly property int pendingCount: addedApps.length + removedApps.length
    readonly property var vpnProfiles: secrets.filter(x => x.kind === "vpn")
    readonly property var keyList: secrets.filter(x => x.kind === "key")

    readonly property var quickPicks: [
        { attr: "firefox",          label: "Firefox" },
        { attr: "brave",            label: "Brave" },
        { attr: "spotify",          label: "Spotify" },
        { attr: "obs-studio",       label: "OBS Studio" },
        { attr: "vlc",              label: "VLC" },
        { attr: "gimp",             label: "GIMP" },
        { attr: "telegram-desktop", label: "Telegram" },
        { attr: "signal-desktop",   label: "Signal" }
    ]

    readonly property var pages: [
        { title: "Apps",       icon: iApps,   sub: "Add or remove apps. They install the next time you apply changes.",
          keys: "apps app install programs software packages add remove uninstall browser chrome firefox discord" },
        { title: "Keys & VPN", icon: iKey,    sub: "VPN profiles and private keys. Stored root-only, never pushed to GitHub.",
          keys: "keys key vpn proton wireguard mullvad secrets api token password nextdns privacy" },
        { title: "System",     icon: iSystem, sub: "Apply your changes, see what happened, roll back, back up to GitHub.",
          keys: "system rebuild apply update rollback generations github git save backup log nixos" }
    ]

    function toast(msg, err) {
        toastText = String(msg || "").replace(/^sakura:\s*/, "").trim();
        toastError = !!err;
        if (toastText !== "") toastTimer.restart();
    }
    function niceErr(out, err, fallback) {
        let lines = (String(err || "") + "\n" + String(out || "")).split("\n").map(l => l.trim()).filter(l => l.startsWith("sakura:"));
        return lines.length ? lines[lines.length - 1] : fallback;
    }
    function lastLine(t) {
        let l = String(t || "").trim().split("\n");
        return l[l.length - 1];
    }
    function hasApp(a) { return apps.indexOf(a) !== -1; }

    // -------------------------------------------------------------------------
    // PROCESS HELPER: runs a command, calls back with (code, stdout, stderr)
    // -------------------------------------------------------------------------
    component Cmd: Process {
        id: cmd
        property var cb: null
        property int code: -1
        property bool outDone: false
        property bool exitDone: false
        function fire() {
            if (outDone && exitDone && cb) { let f = cb; cb = null; f(code, outC.text, errC.text); }
        }
        function go(args, callback) {
            if (running) return false;
            cb = callback || null; code = -1; outDone = false; exitDone = false;
            command = args; running = true;
            return true;
        }
        stdout: StdioCollector { id: outC; onStreamFinished: { cmd.outDone = true; cmd.fire(); } }
        stderr: StdioCollector { id: errC }
        onExited: (exitCode, exitStatus) => { cmd.code = exitCode; cmd.exitDone = true; cmd.fire(); }
    }

    Cmd { id: statusCmd }
    Cmd { id: logCmd }
    Cmd { id: appsCmd }
    Cmd { id: searchCmd }
    Cmd { id: addCmd }
    Cmd { id: removeCmd }
    Cmd { id: secretsCmd }
    Cmd { id: vpnScanCmd }
    Cmd { id: importCmd }
    Cmd { id: secretSetCmd }
    Cmd { id: secretRmCmd }
    Cmd { id: gensCmd }
    Cmd { id: saveCmd }

    // ---- loaders ----
    function refreshStatus() {
        statusCmd.go(["sakura", "status"], (code, out) => {
            let st; try { st = JSON.parse(out); } catch (e) { return; }
            // the rebuild we just launched may not have written its state yet
            if (rebuildRequestedAt > 0 && Date.now() - rebuildRequestedAt < 8000
                && st.rebuild && (st.rebuild.time || 0) * 1000 < rebuildRequestedAt - 2000) {
                st.rebuild = { state: "running", message: "Starting…", mode: requestedMode, time: 0 };
            }
            let ns = st.rebuild ? st.rebuild.state : "idle";
            if (prevRbState === "running" && ns !== "running") {
                rebuildRequestedAt = 0;
                refreshApps(); refreshGens(); refreshLog();
                toast(st.rebuild.message, ns !== "success");
            }
            prevRbState = ns;
            st.canSudo = window.canSudo;
            status = st;
        });
        if (tab === 2 || rebuilding) refreshLog();
    }
    function refreshLog() {
        logCmd.go(["sakura", "log", "400"], (code, out) => { if (out !== logText) logText = out; });
    }
    function refreshApps() {
        appsCmd.go(["sakura", "apps", "list"], (code, out) => { try { apps = JSON.parse(out); } catch (e) {} });
    }
    function refreshSecrets() {
        secretsCmd.go(["sakura", "secrets", "list"], (code, out) => { try { secrets = JSON.parse(out); } catch (e) {} });
        vpnScanCmd.go(["sakura", "vpn-scan"], (code, out) => { try { vpnFiles = JSON.parse(out); } catch (e) {} });
    }
    function refreshGens() {
        gensCmd.go(["sakura", "generations"], (code, out) => { try { gens = JSON.parse(out); } catch (e) {} });
    }

    // ---- actions ----
    function search(q) {
        q = String(q || "").trim();
        if (q === "" || searching) return;
        searching = true; lastQuery = q;
        let ok = searchCmd.go(["sakura", "apps", "search"].concat(q.split(/\s+/)), (code, out, err) => {
            searching = false; searchedOnce = true;
            try { results = JSON.parse(out); } catch (e) { results = []; toast(niceErr(out, err, "Search failed"), true); }
        });
        if (!ok) searching = false;
    }
    function addApp(a) {
        if (busyApp !== "") { toast("One sec, still working on " + busyApp); return; }
        busyApp = a;
        addCmd.go(["sakura", "apps", "add", a], (code, out, err) => {
            busyApp = "";
            if (code === 0) { toast("Added " + a + " · apply changes to install it"); refreshApps(); refreshStatus(); }
            else toast(niceErr(out, err, "Couldn't add " + a), true);
        });
    }
    function removeApp(a) {
        if (busyApp !== "") { toast("One sec, still working on " + busyApp); return; }
        busyApp = a;
        removeCmd.go(["sakura", "apps", "remove", a], (code, out, err) => {
            busyApp = "";
            if (code === 0) { toast("Removed " + a + " · apply changes to uninstall it"); refreshApps(); refreshStatus(); }
            else toast(niceErr(out, err, "Couldn't remove " + a), true);
        });
    }
    function startTask(args, label) {
        if (rebuilding) { toast("Already working on it"); return; }
        tab = 2;
        logText = "";
        requestedMode = args[1] || args[0];
        rebuildRequestedAt = Date.now();
        prevRbState = "running";
        let st = Object.assign({}, status);
        st.rebuild = { state: "running", message: "Starting…", mode: requestedMode, time: 0 };
        status = st;
        if (window.canSudo === false) {
            Quickshell.execDetached(["kitty", "--class", "sakura-terminal", "--title", "Sakura · " + label, "--hold"].concat(args));
            toast("Type your password in the terminal that just opened");
        } else {
            Quickshell.execDetached(args);
        }
    }
    function startRebuild(mode) { startTask(["sakura", "rebuild", mode], mode === "dry" ? "test build" : "apply changes"); }
    function rollback() { startTask(["sakura", "rollback"], "roll back"); }

    function importVpn(path) {
        path = String(path || "").trim().replace(/^file:\/\//, "").replace(/^~/, Quickshell.env("HOME"));
        if (path === "") return;
        let args = ["sakura", "secrets", "import-vpn", path];
        if (deleteOriginal) args.push("--delete-original");
        importCmd.go(args, (code, out, err) => {
            if (code === 0) { toast(lastLine(out.split("\n")[0])); refreshSecrets(); manualPath.text = ""; }
            else toast(niceErr(out, err, "Import failed"), true);
        });
    }
    function saveKey(name, value) {
        name = String(name || "").trim(); value = String(value || "");
        if (name === "" || value === "") { toast("Give the key a name and a value", true); return; }
        secretSetCmd.environment = { "SAKURA_KEY_NAME": name, "SAKURA_KEY_VALUE": value };
        secretSetCmd.go(["bash", "-c", "printf '%s' \"$SAKURA_KEY_VALUE\" | sakura secrets set \"$SAKURA_KEY_NAME\""], (code, out, err) => {
            secretSetCmd.environment = { "SAKURA_KEY_NAME": null, "SAKURA_KEY_VALUE": null };
            if (code === 0) { toast("Saved key " + name); keyName.text = ""; keyValue.text = ""; refreshSecrets(); }
            else toast(niceErr(out, err, "Couldn't save the key"), true);
        });
    }
    function removeSecret(name) {
        secretRmCmd.go(["sakura", "secrets", "remove", name], (code, out, err) => {
            if (code === 0) { toast("Removed " + name); refreshSecrets(); }
            else toast(niceErr(out, err, "Couldn't remove it"), true);
        });
    }
    function saveToGit(msg) {
        if (saving) return;
        saving = true;
        saveCmd.go(["sakura", "save", String(msg || "").trim() || "Update from Sakura settings"], (code, out, err) => {
            saving = false;
            if (code === 0) { toast(lastLine(out)); gitMsg.text = ""; refreshStatus(); }
            else toast(niceErr(out, err, "Save failed"), true);
        });
    }

    // ---- timers ----
    Timer {
        interval: window.rebuilding ? 1000 : 4000
        running: true; repeat: true; triggeredOnStart: true
        onTriggered: window.refreshStatus()
    }
    Timer {
        interval: 6000; running: window.tab === 1; repeat: true; triggeredOnStart: true
        onTriggered: window.refreshSecrets()
    }
    Timer { id: toastTimer; interval: 4200; onTriggered: window.toastText = "" }
    Cmd { id: sudoCmd }
    Component.onCompleted: {
        refreshApps(); refreshGens();
        sudoCmd.go(["sakura", "can-sudo"], (code, out) => { window.canSudo = out.trim() === "yes"; });
    }
    onTabChanged: { if (tab === 2) { refreshLog(); refreshGens(); } }

    // -------------------------------------------------------------------------
    // INTRO
    // -------------------------------------------------------------------------
    property real introMain: 0
    property real introContent: 0
    property real orbit: 0
    NumberAnimation on orbit { from: 0; to: Math.PI * 2; duration: 90000; loops: Animation.Infinite; running: true }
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
    component Btn: Rectangle {
        id: b
        property string label: ""
        property string icon: ""
        property color tint: window.pink
        property bool primary: false
        property bool busy: false
        property bool confirm: false
        property string confirmLabel: "Sure?"
        property bool armed: false
        signal clicked()
        implicitWidth: row.implicitWidth + window.s(26)
        implicitHeight: window.s(36)
        radius: window.s(11)
        readonly property bool hot: ma.containsMouse && b.enabled && !b.busy
        color: !b.enabled ? window.alpha(window.surface1, 0.4)
             : b.armed ? window.red
             : b.primary ? (b.hot ? Qt.lighter(b.tint, 1.08) : b.tint)
             : (b.hot ? window.alpha(b.tint, 0.22) : window.alpha(b.tint, 0.11))
        border.width: b.primary || b.armed ? 0 : 1
        border.color: window.alpha(b.tint, 0.3)
        opacity: b.enabled ? 1 : 0.7
        scale: ma.pressed ? 0.96 : (b.hot ? 1.02 : 1)
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutExpo } }
        Behavior on color { ColorAnimation { duration: 160 } }

        Timer { id: disarm; interval: 3000; onTriggered: b.armed = false }

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: window.s(7)
            Text {
                visible: b.icon !== "" || b.busy
                text: b.busy ? window.iSpin : b.icon
                font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(16)
                color: !b.enabled ? window.subtext0 : (b.primary || b.armed) ? window.crust : b.tint
                RotationAnimation on rotation { running: b.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
                onVisibleChanged: if (!b.busy) rotation = 0
            }
            Text {
                visible: b.label !== ""
                text: b.armed ? b.confirmLabel : b.label
                font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black
                color: !b.enabled ? window.subtext0 : (b.primary || b.armed) ? window.crust : window.text
            }
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: b.enabled && !b.busy
            onClicked: {
                if (b.confirm && !b.armed) { b.armed = true; disarm.restart(); return; }
                b.armed = false;
                b.clicked();
            }
        }
    }

    component Field: Rectangle {
        id: fld
        property alias text: inp.text
        property alias input: inp
        property string placeholder: ""
        property string icon: ""
        property bool password: false
        signal accepted()
        implicitHeight: window.s(40)
        radius: window.s(12)
        color: window.alpha(window.surface0, 0.7)
        border.width: 1
        border.color: inp.activeFocus ? window.pink : window.alpha(window.text, 0.07)
        Behavior on border.color { ColorAnimation { duration: 180 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: window.s(13); anchors.rightMargin: window.s(13)
            spacing: window.s(9)
            Text {
                visible: fld.icon !== ""
                text: fld.icon
                font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(16)
                color: inp.activeFocus ? window.pink : window.overlay1
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                TextInput {
                    id: inp
                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: "JetBrains Mono"; font.pixelSize: window.s(13)
                    color: window.text
                    selectionColor: window.alpha(window.pink, 0.4)
                    selectByMouse: true
                    clip: true
                    echoMode: fld.password ? TextInput.Password : TextInput.Normal
                    onAccepted: fld.accepted()
                    Keys.onEscapePressed: window.forceActiveFocus()
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: inp.text === ""
                    text: fld.placeholder
                    elide: Text.ElideRight
                    width: parent.width
                    font.family: "JetBrains Mono"; font.pixelSize: window.s(13)
                    color: window.overlay0
                }
            }
        }
    }

    component Card: Rectangle {
        id: card
        default property alias content: inner.data
        property string title: ""
        property string icon: ""
        property color tint: window.pink
        property string subtitle: ""
        radius: window.s(16)
        color: window.alpha(window.surface0, 0.38)
        border.width: 1
        border.color: window.alpha(window.text, 0.06)
        implicitHeight: cardCol.implicitHeight + window.s(34)

        ColumnLayout {
            id: cardCol
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: window.s(17)
            spacing: window.s(11)
            RowLayout {
                visible: card.title !== ""
                spacing: window.s(9)
                Text { text: card.icon; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(19); color: card.tint }
                Text { text: card.title; font.family: "JetBrains Mono"; font.pixelSize: window.s(14); font.weight: Font.Black; color: window.text }
            }
            Text {
                visible: card.subtitle !== ""
                Layout.fillWidth: true
                text: card.subtitle
                wrapMode: Text.WordWrap
                font.family: "JetBrains Mono"; font.pixelSize: window.s(11)
                color: window.subtext0
            }
            ColumnLayout { id: inner; Layout.fillWidth: true; spacing: window.s(9) }
        }
    }

    component Tile: Rectangle {
        id: tile
        property string label: ""
        property string value: ""
        property string icon: ""
        property color tint: window.blue
        property color valueColor: window.text
        Layout.fillWidth: true
        Layout.preferredHeight: window.s(70)
        radius: window.s(14)
        color: window.alpha(window.surface0, 0.5)
        border.width: 1
        border.color: window.alpha(tile.tint, 0.18)
        RowLayout {
            anchors.fill: parent
            anchors.margins: window.s(13)
            spacing: window.s(11)
            Text { text: tile.icon; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(22); color: tile.tint }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: window.s(1)
                Text { text: tile.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Bold; color: window.subtext0 }
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: tile.value; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: tile.valueColor }
            }
        }
    }

    component Empty: ColumnLayout {
        id: em
        property string icon: ""
        property string title: ""
        property string body: ""
        spacing: window.s(6)
        Text { Layout.alignment: Qt.AlignHCenter; text: em.icon; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(34); color: window.alpha(window.pink, 0.55) }
        Text { Layout.alignment: Qt.AlignHCenter; text: em.title; font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: window.s(380)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: em.body
            font.family: "JetBrains Mono"; font.pixelSize: window.s(11)
            color: window.subtext0
        }
    }

    // -------------------------------------------------------------------------
    // UI
    // -------------------------------------------------------------------------
    Item {
        anchors.fill: parent
        scale: 0.95 + (0.05 * window.introMain)
        opacity: window.introMain
        transform: Translate { y: window.s(20) * (1 - window.introMain) }

        Rectangle {
            id: frame
            anchors.fill: parent
            radius: window.s(22)
            color: window.base
            border.color: window.surface0
            border.width: 1
            clip: true

            // soft blossom glow
            Rectangle {
                width: parent.width * 0.6; height: width; radius: width / 2
                x: parent.width * 0.55 + Math.cos(window.orbit * 2) * window.s(160)
                y: -height * 0.35 + Math.sin(window.orbit * 2) * window.s(90)
                color: window.pink; opacity: 0.05
            }
            Rectangle {
                width: parent.width * 0.5; height: width; radius: width / 2
                x: -width * 0.25 + Math.sin(window.orbit * 1.5) * window.s(120)
                y: parent.height * 0.5 + Math.cos(window.orbit * 1.5) * window.s(80)
                color: window.mauve; opacity: 0.035
            }

            RowLayout {
                anchors.fill: parent
                spacing: 0

                // =============================================================
                // SIDEBAR
                // =============================================================
                Rectangle {
                    Layout.preferredWidth: window.s(250)
                    Layout.fillHeight: true
                    color: window.alpha(window.mantle, 0.65)

                    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: window.alpha(window.text, 0.05) }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: window.s(18)
                        spacing: window.s(14)

                        // logo
                        RowLayout {
                            spacing: window.s(11)
                            Rectangle {
                                Layout.preferredWidth: window.s(44); Layout.preferredHeight: window.s(44)
                                radius: window.s(14)
                                color: window.alpha(window.pink, 0.16)
                                border.width: 1; border.color: window.alpha(window.pink, 0.35)
                                Text {
                                    anchors.centerIn: parent
                                    text: window.iFlower
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(24)
                                    color: window.pink
                                    SequentialAnimation on rotation {
                                        loops: Animation.Infinite
                                        NumberAnimation { to: 8; duration: 2600; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: -8; duration: 2600; easing.type: Easing.InOutSine }
                                    }
                                }
                            }
                            ColumnLayout {
                                spacing: -2
                                Text { text: "sakura"; font.family: "JetBrains Mono"; font.pixelSize: window.s(20); font.weight: Font.Black; color: window.text }
                                Text { text: "settings"; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.pink }
                            }
                        }

                        Field {
                            id: navSearch
                            Layout.fillWidth: true
                            icon: window.iSearch
                            placeholder: "Find a setting…"
                            onAccepted: {
                                let q = text.trim().toLowerCase();
                                for (let i = 0; i < window.pages.length; i++) {
                                    if (q === "" || window.pages[i].keys.indexOf(q) !== -1 || window.pages[i].title.toLowerCase().indexOf(q) !== -1) {
                                        window.tab = i; break;
                                    }
                                }
                            }
                        }

                        // nav
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: window.s(4)
                            Repeater {
                                model: window.pages
                                delegate: Rectangle {
                                    id: nav
                                    required property var modelData
                                    required property int index
                                    readonly property bool active: window.tab === index
                                    readonly property string q: navSearch.text.trim().toLowerCase()
                                    readonly property bool match: q === "" || modelData.keys.indexOf(q) !== -1 || modelData.title.toLowerCase().indexOf(q) !== -1
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: window.s(44)
                                    radius: window.s(12)
                                    opacity: match ? 1 : 0.3
                                    color: active ? window.alpha(window.pink, 0.16) : (navMa.containsMouse ? window.alpha(window.surface1, 0.45) : "transparent")
                                    Behavior on color { ColorAnimation { duration: 160 } }
                                    Behavior on opacity { NumberAnimation { duration: 160 } }

                                    Rectangle {
                                        visible: nav.active
                                        anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                                        width: window.s(3); height: parent.height * 0.5; radius: width / 2
                                        color: window.pink
                                    }
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: window.s(14); anchors.rightMargin: window.s(12)
                                        spacing: window.s(12)
                                        Text { text: nav.modelData.icon; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(19); color: nav.active ? window.pink : window.subtext0 }
                                        Text {
                                            Layout.fillWidth: true
                                            text: nav.modelData.title
                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: nav.active ? Font.Black : Font.Bold
                                            color: nav.active ? window.text : window.subtext1
                                        }
                                        // unapplied changes badge
                                        Rectangle {
                                            visible: nav.index === 2 && (window.pending || window.rebuilding)
                                            Layout.preferredWidth: Math.max(window.s(20), badgeT.implicitWidth + window.s(10))
                                            Layout.preferredHeight: window.s(20)
                                            radius: height / 2
                                            color: window.rebuilding ? window.yellow : window.pink
                                            Text {
                                                id: badgeT
                                                anchors.centerIn: parent
                                                text: window.rebuilding ? "…" : (window.pendingCount > 0 ? String(window.pendingCount) : "!")
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black
                                                color: window.crust
                                            }
                                        }
                                    }
                                    MouseArea { id: navMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.tab = nav.index }
                                }
                            }
                        }

                        Rectangle { Layout.fillWidth: true; height: 1; color: window.alpha(window.text, 0.06) }

                        // classic settings (things not moved over yet)
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: window.s(52)
                            radius: window.s(12)
                            color: classicMa.containsMouse ? window.alpha(window.surface1, 0.45) : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: window.s(14); anchors.rightMargin: window.s(12)
                                spacing: window.s(12)
                                Text { text: window.iClassic; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(19); color: window.overlay1 }
                                ColumnLayout {
                                    spacing: 0
                                    Text { text: "Classic settings"; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Bold; color: window.subtext1 }
                                    Text { text: "wallpaper, keybinds, startup"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1 }
                                }
                            }
                            MouseArea {
                                id: classicMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle settings"])
                            }
                        }

                        Item { Layout.fillHeight: true }

                        // footer
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: window.s(2)
                            RowLayout {
                                spacing: window.s(7)
                                Text { text: window.iNix; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); color: window.blue }
                                Text {
                                    text: (window.status.host || "…") + (window.status.generation ? ("  ·  gen " + window.status.generation) : "")
                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext0
                                }
                            }
                            Text { text: "Esc to close"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay0 }
                        }
                    }
                }

                // =============================================================
                // CONTENT
                // =============================================================
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: window.s(24)
                    spacing: window.s(18)
                    opacity: window.introContent
                    transform: Translate { y: window.s(14) * (1 - window.introContent) }

                    // header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: window.s(14)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: window.s(3)
                            Text { text: window.pages[window.tab].title; font.family: "JetBrains Mono"; font.pixelSize: window.s(26); font.weight: Font.Black; color: window.text }
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: window.pages[window.tab].sub; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); color: window.subtext0 }
                        }

                        // pending / rebuilding pill
                        Rectangle {
                            visible: window.pending || window.rebuilding
                            Layout.preferredHeight: window.s(44)
                            Layout.preferredWidth: pillRow.implicitWidth + window.s(12)
                            radius: window.s(14)
                            color: window.alpha(window.rebuilding ? window.yellow : window.pink, 0.12)
                            border.width: 1
                            border.color: window.alpha(window.rebuilding ? window.yellow : window.pink, 0.4)
                            RowLayout {
                                id: pillRow
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left; anchors.leftMargin: window.s(14)
                                spacing: window.s(10)
                                Rectangle {
                                    width: window.s(8); height: width; radius: width / 2
                                    color: window.rebuilding ? window.yellow : window.pink
                                    SequentialAnimation on opacity {
                                        running: true; loops: Animation.Infinite
                                        NumberAnimation { to: 0.3; duration: 700 }
                                        NumberAnimation { to: 1.0; duration: 700 }
                                    }
                                }
                                Text {
                                    text: window.rebuilding ? (window.rb.message || "Working…")
                                        : window.status.firstApply ? "Apply once to finish setting up"
                                        : (window.pendingCount > 0 ? (window.pendingCount + (window.pendingCount === 1 ? " change" : " changes") + " not applied yet") : "Changes not applied yet")
                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Bold; color: window.text
                                }
                                Btn {
                                    visible: !window.rebuilding
                                    primary: true
                                    label: "Apply"
                                    icon: window.iRefresh
                                    implicitHeight: window.s(32)
                                    onClicked: window.startRebuild("switch")
                                }
                                Item { visible: window.rebuilding; width: window.s(2) }
                            }
                        }
                    }

                    // pages
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        // =====================================================
                        // APPS
                        // =====================================================
                        RowLayout {
                            anchors.fill: parent
                            spacing: window.s(16)
                            visible: window.tab === 0

                            // search + results
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: window.s(12)

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: window.s(10)
                                    Field {
                                        id: appSearch
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: window.s(44)
                                        icon: window.iSearch
                                        placeholder: "Search 120,000+ apps… (chrome, obs, spotify)"
                                        onAccepted: window.search(text)
                                    }
                                    Btn {
                                        Layout.preferredHeight: window.s(44)
                                        primary: true
                                        label: window.searching ? "Searching" : "Search"
                                        busy: window.searching
                                        enabled: appSearch.text.trim() !== ""
                                        onClicked: window.search(appSearch.text)
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: window.s(16)
                                    color: window.alpha(window.surface0, 0.3)
                                    border.width: 1
                                    border.color: window.alpha(window.text, 0.05)

                                    ListView {
                                        id: resultsList
                                        anchors.fill: parent
                                        anchors.margins: window.s(8)
                                        clip: true
                                        spacing: window.s(4)
                                        visible: !window.searching && window.results.length > 0
                                        model: window.results
                                        boundsBehavior: Flickable.StopAtBounds
                                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                        delegate: Rectangle {
                                            id: res
                                            required property var modelData
                                            readonly property bool installed: window.hasApp(modelData.attr)
                                            readonly property bool working: window.busyApp === modelData.attr
                                            width: resultsList.width - window.s(8)
                                            height: window.s(66)
                                            radius: window.s(12)
                                            color: resMa.containsMouse ? window.alpha(window.surface1, 0.4) : "transparent"
                                            Behavior on color { ColorAnimation { duration: 140 } }
                                            MouseArea { id: resMa; anchors.fill: parent; hoverEnabled: true }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: window.s(14); anchors.rightMargin: window.s(12)
                                                spacing: window.s(14)
                                                Rectangle {
                                                    Layout.preferredWidth: window.s(38); Layout.preferredHeight: window.s(38)
                                                    radius: window.s(11)
                                                    color: window.alpha(res.installed ? window.green : window.pink, 0.13)
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: res.installed ? window.iCheck : window.iPkg
                                                        font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(19)
                                                        color: res.installed ? window.green : window.pink
                                                    }
                                                }
                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: window.s(2)
                                                    RowLayout {
                                                        spacing: window.s(8)
                                                        Text { text: res.modelData.attr; font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text }
                                                        Text { visible: res.modelData.version !== ""; text: res.modelData.version; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1 }
                                                    }
                                                    Text {
                                                        Layout.fillWidth: true
                                                        elide: Text.ElideRight
                                                        text: res.modelData.description || "No description"
                                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0
                                                    }
                                                }
                                                Btn {
                                                    label: res.working ? (res.installed ? "Removing" : "Adding") : (res.installed ? "Remove" : "Add")
                                                    icon: res.installed ? window.iDelete : window.iPlus
                                                    tint: res.installed ? window.red : window.pink
                                                    primary: !res.installed
                                                    busy: res.working
                                                    onClicked: res.installed ? window.removeApp(res.modelData.attr) : window.addApp(res.modelData.attr)
                                                }
                                            }
                                        }
                                    }

                                    // searching
                                    Empty {
                                        anchors.centerIn: parent
                                        visible: window.searching
                                        icon: window.iSpin
                                        title: "Searching for \"" + window.lastQuery + "\"…"
                                        body: "The first search after a reboot takes about a minute while Nix indexes every package. After that it's quick."
                                    }
                                    // nothing yet / no results
                                    Empty {
                                        anchors.centerIn: parent
                                        visible: !window.searching && window.results.length === 0
                                        icon: window.searchedOnce ? window.iAlert : window.iSearch
                                        title: window.searchedOnce ? ("Nothing found for \"" + window.lastQuery + "\"") : "Find an app"
                                        body: window.searchedOnce ? "Try a shorter or different word, like \"chrome\" instead of \"google chrome browser\"."
                                                                  : "Search for anything: browsers, games, editors, tools. Hit Add, then Apply, and it's installed."
                                    }
                                }
                            }

                            // your apps
                            ColumnLayout {
                                Layout.preferredWidth: window.s(330)
                                Layout.maximumWidth: window.s(330)
                                Layout.fillWidth: false
                                Layout.fillHeight: true
                                spacing: window.s(12)

                                Card {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    title: "Your apps (" + window.apps.length + ")"
                                    icon: window.iApps
                                    subtitle: "Click × to remove. Pink ones install when you apply."

                                    Flickable {
                                        id: appFlick
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: window.s(300)
                                        contentWidth: width
                                        contentHeight: appFlow.implicitHeight
                                        clip: true
                                        boundsBehavior: Flickable.StopAtBounds
                                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                        Flow {
                                            id: appFlow
                                            width: appFlick.width
                                            spacing: window.s(7)
                                            Repeater {
                                                model: window.apps
                                                delegate: Rectangle {
                                                    id: chip
                                                    required property var modelData
                                                    readonly property bool isNew: window.addedApps.indexOf(modelData) !== -1
                                                    readonly property bool working: window.busyApp === modelData
                                                    height: window.s(32)
                                                    width: chipRow.implicitWidth + window.s(20)
                                                    radius: height / 2
                                                    color: chip.isNew ? window.alpha(window.pink, 0.18) : window.alpha(window.surface1, 0.55)
                                                    border.width: chip.isNew ? 1 : 0
                                                    border.color: window.alpha(window.pink, 0.5)
                                                    opacity: chip.working ? 0.5 : 1
                                                    RowLayout {
                                                        id: chipRow
                                                        anchors.centerIn: parent
                                                        spacing: window.s(6)
                                                        Text { text: chip.modelData; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.text }
                                                        Text {
                                                            text: window.iClose
                                                            font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14)
                                                            color: xMa.containsMouse ? window.red : window.overlay1
                                                            MouseArea {
                                                                id: xMa
                                                                anchors.fill: parent; anchors.margins: -window.s(5)
                                                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                                onClicked: window.removeApp(chip.modelData)
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        visible: window.removedApps.length > 0
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        text: "Will be removed: " + window.removedApps.join(", ")
                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.red
                                    }
                                }

                                Card {
                                    Layout.fillWidth: true
                                    title: "Popular"
                                    icon: window.iFlower
                                    tint: window.mauve
                                    Flow {
                                        Layout.fillWidth: true
                                        spacing: window.s(7)
                                        Repeater {
                                            model: window.quickPicks.filter(p => !window.hasApp(p.attr))
                                            delegate: Rectangle {
                                                id: pick
                                                required property var modelData
                                                height: window.s(32)
                                                width: pickRow.implicitWidth + window.s(20)
                                                radius: height / 2
                                                color: pickMa.containsMouse ? window.alpha(window.mauve, 0.25) : window.alpha(window.mauve, 0.12)
                                                Behavior on color { ColorAnimation { duration: 140 } }
                                                opacity: window.busyApp === pick.modelData.attr ? 0.5 : 1
                                                RowLayout {
                                                    id: pickRow
                                                    anchors.centerIn: parent
                                                    spacing: window.s(5)
                                                    Text { text: window.busyApp === pick.modelData.attr ? window.iSpin : window.iPlus; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(13); color: window.mauve }
                                                    Text { text: pick.modelData.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.text }
                                                }
                                                MouseArea { id: pickMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.addApp(pick.modelData.attr) }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // KEYS & VPN
                        // =====================================================
                        RowLayout {
                            anchors.fill: parent
                            spacing: window.s(16)
                            visible: window.tab === 1

                            // ---- VPN ----
                            Flickable {
                                id: vpnFlick
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                contentWidth: width
                                contentHeight: vpnCol.implicitHeight
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                ColumnLayout {
                                    id: vpnCol
                                    width: vpnFlick.width - window.s(4)
                                    spacing: window.s(14)

                                    Card {
                                        Layout.fillWidth: true
                                        title: "VPN profiles"
                                        icon: window.iVpn
                                        tint: window.green
                                        subtitle: "Import a WireGuard file from Proton VPN, Mullvad, IVPN or any other WireGuard provider."

                                        Text {
                                            text: "FOUND IN YOUR DOWNLOADS"
                                            visible: window.vpnFiles.length > 0
                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1
                                        }
                                        Repeater {
                                            model: window.vpnFiles
                                            delegate: Rectangle {
                                                id: vf
                                                required property var modelData
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: window.s(58)
                                                radius: window.s(12)
                                                color: window.alpha(window.green, 0.08)
                                                border.width: 1; border.color: window.alpha(window.green, 0.25)
                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: window.s(13); anchors.rightMargin: window.s(10)
                                                    spacing: window.s(12)
                                                    Text { text: window.iDown; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(20); color: window.green }
                                                    ColumnLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 0
                                                        Text { Layout.fillWidth: true; elide: Text.ElideMiddle; text: vf.modelData.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                                                        Text { text: "server " + (vf.modelData.endpoint || "?") + "  ·  " + vf.modelData.date; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                                                    }
                                                    Btn {
                                                        primary: true; tint: window.green
                                                        label: "Import"; icon: window.iLock
                                                        busy: importCmd.running
                                                        onClicked: window.importVpn(vf.modelData.path)
                                                    }
                                                }
                                            }
                                        }

                                        // nothing found: how to get one
                                        Rectangle {
                                            visible: window.vpnFiles.length === 0
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: howCol.implicitHeight + window.s(24)
                                            radius: window.s(12)
                                            color: window.alpha(window.surface1, 0.3)
                                            ColumnLayout {
                                                id: howCol
                                                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                                anchors.margins: window.s(12)
                                                spacing: window.s(4)
                                                Text { text: "How to get one (Proton VPN)"; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                                                Text {
                                                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                                                    text: "1. Go to account.protonvpn.com → Downloads\n2. Under WireGuard configuration, pick Linux and a server\n3. Download the .conf file. It shows up here automatically."
                                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0; lineHeight: 1.25
                                                }
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: window.s(8)
                                            Field {
                                                id: manualPath
                                                Layout.fillWidth: true
                                                icon: window.iDown
                                                placeholder: "…or paste a path: ~/somewhere/proton.conf"
                                                onAccepted: window.importVpn(text)
                                            }
                                            Btn { label: "Import"; tint: window.green; enabled: manualPath.text.trim() !== ""; onClicked: window.importVpn(manualPath.text) }
                                        }

                                        // delete-original toggle
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: window.s(10)
                                            Rectangle {
                                                Layout.preferredWidth: window.s(38); Layout.preferredHeight: window.s(22)
                                                radius: height / 2
                                                color: window.deleteOriginal ? window.green : window.alpha(window.surface2, 0.8)
                                                Behavior on color { ColorAnimation { duration: 160 } }
                                                Rectangle {
                                                    width: window.s(16); height: width; radius: width / 2
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    x: window.deleteOriginal ? parent.width - width - window.s(3) : window.s(3)
                                                    color: window.crust
                                                    Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: window.deleteOriginal = !window.deleteOriginal }
                                            }
                                            Text {
                                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                                text: "Delete the file from Downloads after importing (it contains your private key)"
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0
                                            }
                                        }

                                        Rectangle { Layout.fillWidth: true; height: 1; color: window.alpha(window.text, 0.06); visible: window.vpnProfiles.length > 0 }
                                        Text {
                                            text: "IMPORTED"
                                            visible: window.vpnProfiles.length > 0
                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1
                                        }
                                        Repeater {
                                            model: window.vpnProfiles
                                            delegate: RowLayout {
                                                id: vp
                                                required property var modelData
                                                Layout.fillWidth: true
                                                spacing: window.s(12)
                                                Text { text: window.iLock; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(18); color: window.green }
                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 0
                                                    Text { text: vp.modelData.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                                                    Text { text: "imported " + vp.modelData.date; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                                                }
                                                Btn { icon: window.iDelete; tint: window.red; confirm: true; confirmLabel: "Delete?"; onClicked: window.removeSecret(vp.modelData.name) }
                                            }
                                        }
                                        Text {
                                            visible: window.vpnProfiles.length > 0
                                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                                            text: "Next Sakura update: pick which profile the VPN button in your bar uses."
                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.italic: true; color: window.overlay1
                                        }
                                    }
                                }
                            }

                            // ---- Keys ----
                            Flickable {
                                id: keyFlick
                                Layout.preferredWidth: window.s(400)
                                Layout.maximumWidth: window.s(400)
                                Layout.fillHeight: true
                                contentWidth: width
                                contentHeight: keyCol.implicitHeight
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                ColumnLayout {
                                    id: keyCol
                                    width: keyFlick.width - window.s(4)
                                    spacing: window.s(14)

                                    Card {
                                        Layout.fillWidth: true
                                        title: "Private keys"
                                        icon: window.iKey
                                        tint: window.peach
                                        subtitle: "API keys, tokens, DNS profile IDs. Anything you don't want on GitHub."

                                        Field { id: keyName; Layout.fillWidth: true; placeholder: "Name (e.g. nextdns-id)" ; onAccepted: keyValue.input.forceActiveFocus() }
                                        Field { id: keyValue; Layout.fillWidth: true; placeholder: "Value"; password: true; onAccepted: window.saveKey(keyName.text, keyValue.text) }
                                        Btn {
                                            Layout.alignment: Qt.AlignRight
                                            primary: true; tint: window.peach
                                            label: "Save key"; icon: window.iLock
                                            busy: secretSetCmd.running
                                            enabled: keyName.text.trim() !== "" && keyValue.text !== ""
                                            onClicked: window.saveKey(keyName.text, keyValue.text)
                                        }

                                        Rectangle { Layout.fillWidth: true; height: 1; color: window.alpha(window.text, 0.06); visible: window.keyList.length > 0 }
                                        Repeater {
                                            model: window.keyList
                                            delegate: RowLayout {
                                                id: kr
                                                required property var modelData
                                                Layout.fillWidth: true
                                                spacing: window.s(12)
                                                Text { text: window.iKey; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(17); color: window.peach }
                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 0
                                                    Text { text: kr.modelData.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                                                    Text { text: "••••••••  ·  " + kr.modelData.date; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                                                }
                                                Btn { icon: window.iDelete; tint: window.red; confirm: true; confirmLabel: "Delete?"; onClicked: window.removeSecret(kr.modelData.name) }
                                            }
                                        }
                                    }

                                    Card {
                                        Layout.fillWidth: true
                                        title: "How your keys are kept safe"
                                        icon: window.iInfo
                                        tint: window.blue
                                        Text {
                                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                                            text: "• Stored in /etc/sakura/secrets, outside your config folder, so they can never be pushed to GitHub.\n• Only root can read the values. You can see the names here, never the contents.\n• Values are never shown again after you save them."
                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0; lineHeight: 1.3
                                        }
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // SYSTEM
                        // =====================================================
                        RowLayout {
                            anchors.fill: parent
                            spacing: window.s(16)
                            visible: window.tab === 2

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: window.s(12)

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: window.s(10)
                                    Tile {
                                        label: "NIXOS"; icon: window.iNix; tint: window.blue
                                        value: window.status.nixos ? window.status.nixos.split(" ")[0].split(".").slice(0, 2).join(".") : "…"
                                    }
                                    Tile { label: "GENERATION"; icon: window.iHistory; tint: window.mauve; value: window.status.generation ? ("#" + window.status.generation) : "…" }
                                    Tile {
                                        label: "CONFIG"; icon: window.iBranch; tint: window.teal
                                        value: window.status.uncommitted > 0 ? (window.status.uncommitted + " unsaved") : "backed up"
                                        valueColor: window.status.uncommitted > 0 ? window.peach : window.text
                                    }
                                    Tile {
                                        label: "PASSWORD"; icon: window.iLock; tint: window.peach
                                        value: window.canSudo === null ? "…" : (window.canSudo ? "not needed" : "required")
                                    }
                                }

                                // apply card
                                Rectangle {
                                    id: applyCard
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: applyRow.implicitHeight + window.s(30)
                                    radius: window.s(16)
                                    readonly property color stateColor: window.rebuilding ? window.yellow
                                        : window.rb.state === "failed" ? window.red
                                        : window.rb.state === "needs-password" ? window.peach
                                        : window.pending ? window.pink : window.green
                                    color: window.alpha(stateColor, 0.08)
                                    border.width: 1; border.color: window.alpha(stateColor, 0.3)
                                    Behavior on color { ColorAnimation { duration: 300 } }

                                    RowLayout {
                                        id: applyRow
                                        anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                        anchors.leftMargin: window.s(18); anchors.rightMargin: window.s(16)
                                        spacing: window.s(14)
                                        Text {
                                            text: window.rebuilding ? window.iSpin : window.rb.state === "failed" ? window.iAlert : window.pending ? window.iRefresh : window.iCheck
                                            font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(30)
                                            color: applyCard.stateColor
                                            RotationAnimation on rotation { running: window.rebuilding; from: 0; to: 360; duration: 1100; loops: Animation.Infinite }
                                            onTextChanged: if (!window.rebuilding) rotation = 0
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 0
                                            spacing: window.s(2)
                                            Text {
                                                Layout.fillWidth: true; elide: Text.ElideRight
                                                text: window.rebuilding ? (window.rb.message || "Working…")
                                                    : window.status.firstApply ? "Apply once to finish setting up Sakura"
                                                    : window.pending ? "Changes to apply"
                                                    : window.rb.state === "failed" ? window.rb.message
                                                    : "Everything is applied"
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(15); font.weight: Font.Black; color: window.text
                                            }
                                            Text {
                                                Layout.fillWidth: true; elide: Text.ElideRight
                                                text: window.rebuilding ? "Safe to close this, you'll get a notification."
                                                    : (window.addedApps.length + window.removedApps.length > 0)
                                                        ? ((window.addedApps.length ? "+ " + window.addedApps.join(", ") : "") + (window.addedApps.length && window.removedApps.length ? "   " : "") + (window.removedApps.length ? "− " + window.removedApps.join(", ") : ""))
                                                    : window.rb.state === "failed" ? "Your system wasn't changed. The log below says why."
                                                    : "Apply builds your system from your config. If anything fails, nothing changes."
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0
                                            }
                                        }
                                        Btn {
                                            label: "Test build"; icon: window.iTest; tint: window.blue
                                            enabled: !window.rebuilding
                                            onClicked: window.startRebuild("dry")
                                        }
                                        Btn {
                                            primary: true
                                            label: window.rebuilding ? "Working" : "Apply changes"
                                            icon: window.iRefresh
                                            busy: window.rebuilding
                                            onClicked: window.startRebuild("switch")
                                        }
                                    }
                                }

                                // log
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: window.s(16)
                                    color: window.alpha(window.crust, 0.7)
                                    border.width: 1; border.color: window.alpha(window.text, 0.05)

                                    RowLayout {
                                        id: logHead
                                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                        anchors.margins: window.s(14)
                                        spacing: window.s(8)
                                        Text { text: window.iConsole; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(16); color: window.overlay1 }
                                        Text { text: "LOG"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1 }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: window.rb.mode ? (window.rb.mode === "dry-build" ? "test build" : window.rb.mode) : ""
                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay0
                                        }
                                    }

                                    Flickable {
                                        id: logFlick
                                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                                        anchors.top: logHead.bottom
                                        anchors.margins: window.s(14); anchors.topMargin: window.s(8)
                                        contentHeight: logEdit.implicitHeight
                                        contentWidth: width
                                        clip: true
                                        boundsBehavior: Flickable.StopAtBounds
                                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                        TextEdit {
                                            id: logEdit
                                            width: logFlick.width - window.s(10)
                                            readOnly: true
                                            selectByMouse: true
                                            wrapMode: TextEdit.WrapAnywhere
                                            textFormat: TextEdit.PlainText
                                            text: window.logText !== "" ? window.logText : "Nothing here yet. Apply or test-build and the output shows up live."
                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(11)
                                            color: window.logText !== "" ? window.subtext1 : window.overlay0
                                            selectionColor: window.alpha(window.pink, 0.35)
                                            onTextChanged: {
                                                if (logFlick.atYEnd || window.rebuilding)
                                                    Qt.callLater(() => { logFlick.contentY = Math.max(0, logFlick.contentHeight - logFlick.height); });
                                            }
                                        }
                                    }
                                }
                            }

                            // right column
                            ColumnLayout {
                                Layout.preferredWidth: window.s(330)
                                Layout.maximumWidth: window.s(330)
                                Layout.fillWidth: false
                                Layout.fillHeight: true
                                spacing: window.s(12)

                                Card {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    title: "System versions"
                                    icon: window.iHistory
                                    tint: window.mauve
                                    subtitle: "Every apply saves a version. If something breaks, roll back, or pick an older one from the boot menu."

                                    ListView {
                                        id: gensList
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: window.s(250)
                                        clip: true
                                        spacing: window.s(3)
                                        model: window.gens.slice(0, 15)
                                        boundsBehavior: Flickable.StopAtBounds
                                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                                        delegate: Rectangle {
                                            id: gen
                                            required property var modelData
                                            width: gensList.width - window.s(6)
                                            height: window.s(34)
                                            radius: window.s(9)
                                            color: gen.modelData.current ? window.alpha(window.mauve, 0.15) : "transparent"
                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: window.s(10); anchors.rightMargin: window.s(10)
                                                spacing: window.s(10)
                                                Text { text: "#" + gen.modelData.gen; Layout.preferredWidth: window.s(48); font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: gen.modelData.current ? window.mauve : window.text }
                                                Text { Layout.fillWidth: true; text: gen.modelData.date; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0 }
                                                Text { visible: gen.modelData.current; text: "current"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.mauve }
                                            }
                                        }
                                    }
                                    Btn {
                                        Layout.fillWidth: true
                                        label: "Roll back to the previous version"
                                        icon: window.iRestore
                                        tint: window.mauve
                                        confirm: true
                                        confirmLabel: "Click again to roll back"
                                        enabled: !window.rebuilding && window.gens.length > 1
                                        onClicked: window.rollback()
                                    }
                                }

                                Card {
                                    Layout.fillWidth: true
                                    title: "Back up to GitHub"
                                    icon: window.iGit
                                    tint: window.teal
                                    subtitle: window.status.uncommitted > 0
                                        ? (window.status.uncommitted + " changed file" + (window.status.uncommitted === 1 ? "" : "s") + " not on GitHub yet.")
                                        : "Your config is backed up."
                                    Field { id: gitMsg; Layout.fillWidth: true; placeholder: "What changed? (optional)"; onAccepted: window.saveToGit(text) }
                                    Btn {
                                        Layout.fillWidth: true
                                        primary: true; tint: window.teal
                                        label: window.saving ? "Saving" : "Save & push"
                                        icon: window.iGit
                                        busy: window.saving
                                        onClicked: window.saveToGit(gitMsg.text)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // toast
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: window.toastText !== "" ? window.s(22) : -height
                Behavior on anchors.bottomMargin { NumberAnimation { duration: 350; easing.type: Easing.OutExpo } }
                width: Math.min(toastRow.implicitWidth + window.s(36), parent.width - window.s(80))
                height: window.s(44)
                radius: height / 2
                color: window.toastError ? window.red : window.surface1
                border.width: 1
                border.color: window.toastError ? Qt.darker(window.red, 1.2) : window.alpha(window.pink, 0.4)
                opacity: window.toastText !== "" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 250 } }
                RowLayout {
                    id: toastRow
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - window.s(36))
                    spacing: window.s(10)
                    Text { text: window.toastError ? window.iAlert : window.iFlower; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(17); color: window.toastError ? window.crust : window.pink }
                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: window.toastText
                        font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Bold
                        color: window.toastError ? window.crust : window.text
                    }
                }
            }
        }
    }
}
