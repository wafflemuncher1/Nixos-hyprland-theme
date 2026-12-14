// ╔══════════════════════════════════════════════════════════════════╗
// ║  Sakura Search                                                   ║
// ║  One box for apps, settings, files, math (with a scientific      ║
// ║  calculator), unit conversion, world time, coin prices and the   ║
// ║  web. It never runs typed commands.                              ║
// ╚══════════════════════════════════════════════════════════════════╝
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../"
import "engine.js" as Engine

Item {
    id: window
    focus: true

    property var notifModel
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

    readonly property string iSearch: ic(0xF0349)
    readonly property string iCalc:   ic(0xF00EC)
    readonly property string iGear:   ic(0xF0493)
    readonly property string iFile:   ic(0xF0214)
    readonly property string iFolder: ic(0xF024B)
    readonly property string iWeb:    ic(0xF059F)
    readonly property string iClock:  ic(0xF0150)
    readonly property string iSwap:   ic(0xF04E1)
    readonly property string iCoin:   ic(0xF0812)
    readonly property string iCopy:   ic(0xF018F)
    readonly property string iEnter:  ic(0xF0311)
    readonly property string iUp:     ic(0xF0737)
    readonly property string iDown:   ic(0xF072E)

    // ---------------------------------------------------------------- helpers
    component Cmd: Process {
        id: cmd
        property var cb: null
        property int code: -1
        property bool outDone: false
        property bool exitDone: false
        // One run at a time. Asking again while it runs queues the newest
        // request instead of killing the current one (a killed run's late
        // "done" signals used to eat the next run's answer, so the app list
        // never arrived).
        property var pending: null
        function fire() {
            if (!(outDone && exitDone)) return;
            let f = cb; cb = null;
            if (f) f(code, outC.text, errC.text);
            if (pending && !running) { let p = pending; pending = null; start(p.args, p.cb); }
        }
        function start(args, callback) {
            cb = callback || null; code = -1; outDone = false; exitDone = false;
            command = args; running = true;
        }
        function go(args, callback) {
            if (running) { pending = { args: args, cb: callback }; return true; }
            start(args, callback);
            return true;
        }
        stdout: StdioCollector { id: outC; onStreamFinished: { cmd.outDone = true; cmd.fire(); } }
        stderr: StdioCollector { id: errC }
        onExited: (exitCode, exitStatus) => { cmd.code = exitCode; cmd.exitDone = true; cmd.fire(); }
    }
    Cmd { id: appsCmd }
    Cmd { id: recentCmd }
    Cmd { id: coinsCmd }
    Cmd { id: filesCmd }
    Cmd { id: timeCmd }

    // ---------------------------------------------------------------- data
    property var apps: []
    property var recent: []
    property var coins: []
    property var files: []
    property string filesFor: ""
    property string timeText: ""
    property string timeFor: ""
    property bool degrees: true
    property bool calcOpen: false
    property var history: []
    property int sel: 0
    property string flash: ""

    readonly property var settingsIndex: [
        { t: "Home", sub: "System info and hardware", page: "home", w: "home about system specs hardware cpu gpu ram disk" },
        { t: "Profile", sub: "Your name and picture", page: "profile", w: "profile name avatar picture github email" },
        { t: "Appearance", sub: "Styles, colors, see-through, windows, cursor", page: "appearance", w: "appearance theme themes styles colors accent blur gaps rounding animations size scale look transparency opacity see-through cursor dim border widgets window style tiling floating free resize like windows" },
        { t: "Change wallpaper", sub: "Pick a new wallpaper", page: "@wallpaper", w: "wallpaper background picture" },
        { t: "Bar & Dock", sub: "Bar colors and position, dock, clock", page: "bar", w: "bar top bar bottom position color colour picker main accent secondary opacity clock 24 hour seconds workspaces media vpn ticker dock taskbar apps most used hover" },
        { t: "Keyboard shortcuts", sub: "Change or add shortcuts", page: "keyboard", w: "shortcuts keybinds hotkeys keys bind" },
        { t: "Keyboard layout", sub: "Languages and switching", page: "keyboard", w: "keyboard layout language typing repeat" },
        { t: "Mouse & touchpad", sub: "Speed, scrolling, tap to click", page: "keyboard", w: "mouse touchpad trackpad pointer speed scroll natural tap click" },
        { t: "Open at login", sub: "Apps that start by themselves", page: "keyboard", w: "startup autostart login launch open at login" },
        { t: "Display", sub: "Resolution, refresh rate, size", page: "display", w: "display screen monitor resolution refresh rate hz scale" },
        { t: "Brightness & night light", sub: "Warmer colors at night", page: "display", w: "brightness night light blue light warm" },
        { t: "Battery & power", sub: "Power mode, charge limit, sleep", page: "display", w: "battery power charge limit performance saver sleep lock idle lid suspend" },
        { t: "Gaming Mode", sub: "Performance, no effects, quiet (Super+G)", page: "display", w: "gaming mode game performance fps fast boost" },
        { t: "Phone Link", sub: "Phone notifications, clipboard, files", page: "phone", w: "phone link kde connect android iphone send files find my phone ring pair" },
        { t: "App Library", sub: "Browse and install apps", page: "library", w: "app library store install get download browse" },
        { t: "My Apps", sub: "Apps you've added", page: "apps", w: "apps installed remove uninstall packages" },
        { t: "Markets", sub: "Watchlist, currency, price alerts", page: "markets", w: "markets crypto coins watchlist alerts currency" },
        { t: "VPN", sub: "Connect, kill switch, profiles", page: "network", w: "vpn kill switch proton wireguard" },
        { t: "Private DNS", sub: "Encrypted DNS, ad blocking", page: "network", w: "dns nextdns cloudflare quad9 mullvad adblock ads" },
        { t: "Tor & Wi-Fi privacy", sub: "Tor service, MAC address", page: "network", w: "tor onion mac address wifi privacy tailscale" },
        { t: "Keys & passwords", sub: "VPN profiles and private keys", page: "keys", w: "keys secrets api token password vpn profile import" },
        { t: "Desktop widgets", sub: "Clock, music, lyrics, weather on your wallpaper", page: "bar", w: "widgets widget desktop clock lyrics weather calendar notes todo stats now playing" },
        { t: "Free up space", sub: "Delete old system versions", page: "system", w: "clean garbage collect free space disk storage delete old versions" },
        { t: "Task Manager", sub: "See what's running, end a stuck app", page: "@tasks", w: "task manager processes running end task kill frozen stuck cpu memory ram performance startup ctrl shift esc" },
        { t: "About Sakura", sub: "Credits, version, license", page: "about", w: "about sakura credits creator made by version license" },
        { t: "Update & apply", sub: "Apply changes, update, roll back", page: "system", w: "update upgrade apply rebuild rollback generations backup save github" }
    ]

    function reload() {
        appsCmd.go(["sakura", "startup", "apps"], (c, out) => { try { apps = JSON.parse(out); } catch (e) {} });
        recentCmd.go(["bash", "-c", "cat ~/.cache/sakura/recent-apps.json 2>/dev/null || echo '[]'"], (c, out) => { try { recent = JSON.parse(out); } catch (e) { recent = []; } });
        coinsCmd.go(["bash", "-c", "bash ~/.config/hypr/scripts/quickshell/markets/crypto.sh coins"], (c, out) => { try { coins = JSON.parse(out); } catch (e) {} });
    }
    Component.onCompleted: { reload(); focusTimer.start(); }
    onVisibleChanged: if (visible) { input.text = ""; calcOpen = false; reload(); focusTimer.restart(); }
    Timer { id: focusTimer; interval: 40; onTriggered: input.forceActiveFocus() }

    // ---------------------------------------------------------------- results
    readonly property string q: input.text.trim()
    readonly property bool isMath: Engine.looksLikeMath(q)
    readonly property var mathValue: isMath ? Engine.evaluate(q, degrees) : null
    readonly property string mathText: mathValue === null ? "" : Engine.formatNumber(mathValue)
    readonly property var conv: Engine.convert(q)
    readonly property var tq: Engine.timeQuery(q)
    readonly property var coin: Engine.coinMatch(q, coins)

    function score(hay, ql) {
        hay = hay.toLowerCase();
        if (hay === ql) return 0;
        if (hay.startsWith(ql)) return 1;
        if (hay.indexOf(" " + ql) !== -1) return 2;
        if (hay.indexOf(ql) !== -1) return 3;
        return 99;
    }

    readonly property var rows: {
        let out = [], ql = q.toLowerCase();
        if (q === "") {
            let rec = recent.map(id => apps.find(a => a.id === id)).filter(a => a);
            let pick = rec.length ? rec : apps.slice(0, 6);
            pick.slice(0, 6).forEach(a => out.push({ kind: "app", section: rec.length ? "Recent" : "Apps", title: a.name, sub: a.cmd, app: a }));
            return out;
        }
        // answers
        if (mathText !== "") out.push({ kind: "answer", section: "Answer", title: mathText, sub: q + " =", copy: String(mathValue), glyph: iCalc });
        if (conv) out.push({ kind: "answer", section: "Answer", title: conv.text, sub: conv.from + " =", copy: conv.value, glyph: iSwap });
        if (tq) out.push({ kind: "answer", section: "Answer", title: timeFor === tq.tz && timeText !== "" ? timeText : "…", sub: "Time in " + tq.city, copy: timeText, glyph: iClock });
        if (coin) out.push({ kind: "coin", section: "Answer",
                             title: (coin.sym || "$") + Engine.formatNumber(Number(coin.price) >= 1 ? Math.round(coin.price * 100) / 100 : Number(coin.price)),
                             sub: coin.name + " · " + (Number(coin.ch24h) >= 0 ? "▲ " : "▼ ") + Math.abs(Number(coin.ch24h)).toFixed(2) + "% today",
                             copy: String(coin.price), glyph: iCoin, up: Number(coin.ch24h) >= 0 });
        // apps
        apps.map(a => ({ a: a, sc: Math.min(score(a.name, ql), score(a.id, ql) + 1) }))
            .filter(x => x.sc < 99).sort((x, y) => x.sc - y.sc || x.a.name.length - y.a.name.length).slice(0, 6)
            .forEach(x => out.push({ kind: "app", section: "Apps", title: x.a.name, sub: x.a.cmd, app: x.a }));
        // settings
        settingsIndex.map(st => ({ st: st, sc: Math.min(score(st.t, ql), ql.split(/\s+/).every(w => st.w.indexOf(w) !== -1) ? 4 : 99) }))
            .filter(x => x.sc < 99).sort((x, y) => x.sc - y.sc).slice(0, 4)
            .forEach(x => out.push({ kind: "setting", section: "Settings", title: x.st.t, sub: x.st.sub, page: x.st.page, glyph: iGear }));
        // files (filled in by fd a moment later)
        if (filesFor === q) files.forEach(f => out.push({ kind: "file", section: "Files", title: f.name, sub: f.dir, path: f.path, glyph: f.isDir ? iFolder : iFile }));
        // web
        out.push({ kind: "web", section: "Web", title: "Search the web for \"" + q + "\"", sub: "DuckDuckGo", glyph: iWeb });
        return out;
    }
    onRowsChanged: if (sel >= rows.length) sel = Math.max(0, rows.length - 1)
    property bool calcDismissed: false
    onQChanged: {
        sel = 0;
        files = []; filesFor = "";
        fileTimer.restart();
        if (q === "") calcDismissed = false;
        Qt.callLater(afterQuery);      // derived values (isMath, tq…) settle first
    }
    function afterQuery() {
        if (isMath && mathText !== "" && !calcOpen && !calcDismissed) calcOpen = true;
        if (tq && timeFor !== tq.tz) {
            let tz = tq.tz;
            timeCmd.go(["env", "TZ=" + tz, "date", "+%-I:%M %p · %A, %b %-d"], (c, out) => { timeText = out.trim(); timeFor = tz; });
        }
    }
    Timer {
        id: fileTimer; interval: 180
        onTriggered: {
            let qq = window.q;
            if (qq.length < 2 || window.isMath || window.conv || window.tq || window.coin) return;
            filesCmd.go(["fd", "-iF", "--max-results", "6", "--exclude", ".git", "--exclude", "node_modules", "--exclude", ".cache",
                         "--", qq, Quickshell.env("HOME")], (c, out) => {
                if (window.q !== qq) return;
                let home = Quickshell.env("HOME");
                window.files = out.split("\n").filter(l => l !== "").map(p => {
                    let isDir = p.endsWith("/"), clean = p.replace(/\/$/, "");
                    let name = clean.split("/").pop(), dir = clean.slice(0, clean.length - name.length - 1).replace(home, "~");
                    return { path: clean, name: name, dir: dir === "" ? "~" : dir, isDir: isDir };
                });
                window.filesFor = qq;
            });
        }
    }

    // ---------------------------------------------------------------- actions
    function rememberApp(id) {
        let r = [id].concat(recent.filter(x => x !== id)).slice(0, 8);
        Quickshell.execDetached(["bash", "-c", "mkdir -p ~/.cache/sakura && printf '%s' \"$1\" > ~/.cache/sakura/recent-apps.json", "_", JSON.stringify(r)]);
        Quickshell.execDetached(["sakura", "dock", "used", id]);   // feeds the dock's "most used"
    }
    function copy(t) {
        if (t === "") return;
        Quickshell.execDetached(["wl-copy", "--", t]);
        flash = "Copied " + t; flashTimer.restart();
    }
    Timer { id: flashTimer; interval: 1400; onTriggered: window.flash = "" }
    function activate(r) {
        if (!r) return;
        switch (r.kind) {
        case "app":
            rememberApp(r.app.id);
            Quickshell.execDetached(["hyprctl", "dispatch", "exec", "--", r.app.cmd]);
            closeMe(); break;
        case "setting":
            if (r.page === "@wallpaper") Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle wallpaper"]);
            else if (r.page === "@tasks") Quickshell.execDetached(["sakura", "tasks", "open"]);
            else Quickshell.execDetached(["sakura", "open", r.page]);
            break;
        case "file":
            Quickshell.execDetached(["xdg-open", r.path]); closeMe(); break;
        case "web":
            Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(q)]); closeMe(); break;
        case "coin":
            Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle markets"]); break;
        case "answer":
            if (r.glyph === iCalc) { history = [{ e: q, v: mathText }].concat(history).slice(0, 4); }
            copy(r.copy); break;
        }
    }
    function press(k) {
        let t = input.text;
        if (k === "C") input.text = "";
        else if (k === "⌫") input.text = t.slice(0, -1);
        else if (k === "=") { if (mathText !== "") { history = [{ e: q, v: mathText }].concat(history).slice(0, 4); input.text = String(mathValue); } }
        else if (["sin", "cos", "tan", "ln", "log", "√"].indexOf(k) !== -1) input.text = t + (k === "√" ? "sqrt(" : k + "(");
        else input.text = t + k;
        input.forceActiveFocus();
    }

    // ---------------------------------------------------------------- UI
    Rectangle {
        anchors.fill: parent
        radius: window.s(26)
        color: window.alpha(window.base, 0.96)
        border.width: 1; border.color: window.alpha(window.pink, 0.22)
        clip: true

        Image {
            anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.rightMargin: -window.s(30); anchors.bottomMargin: -window.s(20)
            width: window.s(360); height: window.s(190)
            source: "../sakura/assets/sakura-logo.svg"
            sourceSize.width: width; sourceSize.height: height
            fillMode: Image.PreserveAspectFit; opacity: 0.05
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: window.s(18)
            spacing: window.s(12)

            // search box
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: window.s(58)
                radius: window.s(18)
                color: window.alpha(window.surface0, 0.75)
                border.width: 1; border.color: input.activeFocus ? window.alpha(window.pink, 0.7) : window.alpha(window.text, 0.08)
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: window.s(16); anchors.rightMargin: window.s(8)
                    spacing: window.s(12)
                    Image {
                        Layout.preferredWidth: window.s(36); Layout.preferredHeight: window.s(22)
                        source: "../sakura/assets/sakura-logo.svg"
                        sourceSize.width: width * 2; sourceSize.height: height * 2
                        fillMode: Image.PreserveAspectFit
                    }
                    TextInput {
                        id: input
                        Layout.fillWidth: true
                        font.family: "JetBrains Mono"; font.pixelSize: window.s(19); font.weight: Font.Bold
                        color: window.text; selectionColor: window.alpha(window.pink, 0.4)
                        clip: true
                        Text {
                            visible: input.text === ""
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Search apps, files, settings… or type 12*8"
                            font: input.font; color: window.overlay0
                        }
                        Keys.onDownPressed: window.sel = Math.min(window.sel + 1, window.rows.length - 1)
                        Keys.onUpPressed: window.sel = Math.max(window.sel - 1, 0)
                        Keys.onReturnPressed: window.activate(window.rows[window.sel])
                        Keys.onEnterPressed: window.activate(window.rows[window.sel])
                        Keys.onTabPressed: { window.calcOpen = !window.calcOpen; window.calcDismissed = !window.calcOpen; }
                        Keys.onEscapePressed: window.closeMe()
                    }
                    Rectangle {
                        Layout.preferredWidth: window.s(42); Layout.preferredHeight: window.s(42); radius: window.s(13)
                        color: window.calcOpen ? window.pink : (calcBtn.containsMouse ? window.alpha(window.pink, 0.2) : window.alpha(window.surface1, 0.6))
                        Text { anchors.centerIn: parent; text: window.iCalc; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(20); color: window.calcOpen ? window.crust : window.text }
                        MouseArea { id: calcBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { window.calcOpen = !window.calcOpen; window.calcDismissed = !window.calcOpen; input.forceActiveFocus(); } }
                        ToolTip.visible: calcBtn.containsMouse; ToolTip.text: "Calculator (Tab)"
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: window.s(14)

                // results
                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: window.rows
                    currentIndex: window.sel
                    spacing: window.s(3)
                    boundsBehavior: Flickable.StopAtBounds
                    highlightMoveDuration: 120
                    section.property: "section"
                    section.delegate: Item {
                        required property string section
                        width: list.width; height: window.s(28)
                        Text {
                            anchors.left: parent.left; anchors.leftMargin: window.s(10); anchors.bottom: parent.bottom; anchors.bottomMargin: window.s(5)
                            text: section.toUpperCase()
                            font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1
                        }
                    }
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool on: index === window.sel
                        readonly property bool answer: modelData.kind === "answer" || modelData.kind === "coin"
                        width: list.width
                        height: answer ? window.s(68) : window.s(50)
                        radius: window.s(13)
                        color: row.on ? window.alpha(window.pink, 0.16) : (rowMa.containsMouse ? window.alpha(window.surface1, 0.45) : "transparent")
                        border.width: row.on ? 1 : 0; border.color: window.alpha(window.pink, 0.4)
                        MouseArea { id: rowMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onEntered: window.sel = row.index; onClicked: window.activate(row.modelData) }
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: window.s(12); anchors.rightMargin: window.s(12)
                            spacing: window.s(12)
                            Item {
                                Layout.preferredWidth: window.s(32); Layout.preferredHeight: window.s(32)
                                Image {
                                    anchors.fill: parent
                                    visible: row.modelData.kind === "app"
                                    source: row.modelData.kind === "app" && row.modelData.app.icon
                                            ? (row.modelData.app.icon.startsWith("/") ? "file://" + row.modelData.app.icon : "image://icon/" + row.modelData.app.icon) : ""
                                    sourceSize.width: 64; sourceSize.height: 64
                                    fillMode: Image.PreserveAspectFit
                                }
                                Rectangle {
                                    anchors.fill: parent; radius: window.s(9)
                                    visible: row.modelData.kind !== "app"
                                    color: window.alpha(row.answer ? window.pink : window.surface1, row.answer ? 0.2 : 0.6)
                                    Text { anchors.centerIn: parent; text: row.modelData.glyph || ""; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(17)
                                           color: row.answer ? window.pink : window.subtext1 }
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.maximumWidth: 100000
                                spacing: 0
                                Text {
                                    visible: row.answer
                                    Layout.fillWidth: true; elide: Text.ElideRight
                                    text: row.modelData.sub
                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0
                                }
                                Text {
                                    Layout.fillWidth: true; elide: Text.ElideRight
                                    text: row.modelData.title
                                    font.family: "JetBrains Mono"; font.pixelSize: row.answer ? window.s(24) : window.s(14); font.weight: Font.Black
                                    color: row.modelData.kind === "coin" ? (row.modelData.up ? window.green : window.red) : window.text
                                }
                                Text {
                                    visible: !row.answer
                                    Layout.fillWidth: true; elide: Text.ElideMiddle
                                    text: row.modelData.sub
                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0
                                }
                            }
                            Text {
                                visible: row.on
                                text: row.answer && row.modelData.kind === "answer" ? window.iCopy + " copy" : window.iEnter
                                font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(13); color: window.pink
                            }
                        }
                    }
                }

                // scientific calculator
                Rectangle {
                    visible: window.calcOpen
                    Layout.preferredWidth: window.s(300)
                    Layout.fillHeight: true
                    radius: window.s(18)
                    color: window.alpha(window.surface0, 0.55)
                    border.width: 1; border.color: window.alpha(window.text, 0.06)

                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: window.s(12)
                        spacing: window.s(8)

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Calculator"; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.subtext1; Layout.fillWidth: true }
                            Rectangle {
                                implicitWidth: degT.implicitWidth + window.s(16); implicitHeight: window.s(24); radius: height / 2
                                color: window.alpha(window.pink, 0.18)
                                Text { id: degT; anchors.centerIn: parent; text: window.degrees ? "DEG" : "RAD"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.pink }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { window.degrees = !window.degrees; input.forceActiveFocus(); } }
                            }
                        }
                        // display
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: window.s(64)
                            radius: window.s(12); color: window.alpha(window.crust, 0.6)
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: window.s(10); spacing: 0
                                Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft
                                       text: window.q === "" ? "0" : window.q; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); color: window.subtext0 }
                                Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight
                                       text: window.mathText !== "" ? window.mathText : (window.q === "" ? "0" : "…")
                                       font.family: "JetBrains Mono"; font.pixelSize: window.s(24); font.weight: Font.Black; color: window.text }
                            }
                        }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 5
                            rowSpacing: window.s(5); columnSpacing: window.s(5)
                            Repeater {
                                model: ["sin", "cos", "tan", "(", ")",
                                        "ln", "log", "√", "^", "!",
                                        "7", "8", "9", "÷", "π",
                                        "4", "5", "6", "×", "e",
                                        "1", "2", "3", "−", "%",
                                        "0", ".", "⌫", "+", "="]
                                delegate: Rectangle {
                                    id: key
                                    required property string modelData
                                    readonly property bool digit: /^[0-9.]$/.test(modelData)
                                    readonly property bool eq: modelData === "="
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: window.s(34)
                                    radius: window.s(9)
                                    color: key.eq ? window.pink : (keyMa.pressed ? window.alpha(window.pink, 0.35)
                                           : (keyMa.containsMouse ? window.alpha(window.surface2, 0.7) : window.alpha(key.digit ? window.surface1 : window.surface0, key.digit ? 0.75 : 0.9)))
                                    Text { anchors.centerIn: parent; text: key.modelData; font.family: "JetBrains Mono"; font.pixelSize: window.s(key.modelData.length > 1 ? 11 : 14); font.weight: Font.Bold
                                           color: key.eq ? window.crust : (key.digit ? window.text : window.subtext1) }
                                    MouseArea { id: keyMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                onClicked: window.press(key.modelData === "−" ? "-" : key.modelData) }
                                }
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: window.s(28); radius: window.s(9)
                            color: clrMa.containsMouse ? window.alpha(window.red, 0.25) : window.alpha(window.surface0, 0.9)
                            Text { anchors.centerIn: parent; text: "Clear"; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext1 }
                            MouseArea { id: clrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.press("C") }
                        }
                        // recent calculations
                        Repeater {
                            model: window.history
                            delegate: RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.e; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1 }
                                Text { text: "= " + modelData.v; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Bold; color: window.subtext1 }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }
            }

            // footer hints
            RowLayout {
                Layout.fillWidth: true
                spacing: window.s(14)
                Repeater {
                    model: [window.iUp + window.iDown + " move", window.iEnter + " open", "Tab calculator", "Esc close"]
                    delegate: Text { required property string modelData; text: modelData; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(11); color: window.overlay0 }
                }
                Item { Layout.fillWidth: true }
                Text {
                    visible: window.flash !== ""
                    text: window.flash; elide: Text.ElideRight; Layout.maximumWidth: window.s(300)
                    font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.green
                }
            }
        }
    }
}
