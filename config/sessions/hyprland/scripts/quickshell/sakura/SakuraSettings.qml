// ╔══════════════════════════════════════════════════════════════════╗
// ║  Sakura Settings                                                 ║
// ║  Everything here goes through the `sakura` command, which edits  ║
// ║  ~/nixos/sakura.json. Nothing in this file touches Nix directly. ║
// ╚══════════════════════════════════════════════════════════════════╝
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Dialogs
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
    property string widgetArg: ""       // page to open on (from `sakura open <page>`)
    property string activeMode: ""      // set by Main.qml when already open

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
    readonly property string iHome:    ic(0xF02DC)
    readonly property string iUser:    ic(0xF0004)
    readonly property string iCpu:     ic(0xF0EE0)
    readonly property string iGpu:     ic(0xF08AE)
    readonly property string iRam:     ic(0xF035B)
    readonly property string iDisk:    ic(0xF02CA)
    readonly property string iMonitor: ic(0xF0379)
    readonly property string iBattery: ic(0xF0079)
    readonly property string iTemp:    ic(0xF050F)
    readonly property string iClock:   ic(0xF0150)
    readonly property string iCopy:    ic(0xF018F)
    readonly property string iImage:   ic(0xF02E9)
    readonly property string iEdit:    ic(0xF03EB)
    readonly property string iKeyboard: ic(0xF030C)
    readonly property string iStore:   ic(0xF04DC)
    readonly property string iGame:    ic(0xF0297)
    readonly property string iPhone:   ic(0xF011C)
    readonly property string iUpload:  ic(0xF0552)
    readonly property string iFolder:  ic(0xF024B)
    readonly property string iVolume:  ic(0xF057E)
    readonly property string iBolt:    ic(0xF140B)
    readonly property string iMouse:   ic(0xF037D)
    readonly property string iRocket:  ic(0xF14DE)
    readonly property string iDrop:    ic(0xF058C)
    readonly property string iSun:     ic(0xF05A8)
    readonly property string iLaptop:  ic(0xF0322)
    readonly property string iMail:    ic(0xF01EE)
    readonly property string iUpdate:  ic(0xF06B0)
    readonly property string iLinux:   ic(0xF033D)
    readonly property string iPalette: ic(0xF03D8)
    readonly property string iBar:     ic(0xF0D99)
    readonly property string iChart:   ic(0xF0128)
    readonly property string iUp:      ic(0xF005D)
    readonly property string iDownA:   ic(0xF0045)
    readonly property string iBell:    ic(0xF009A)
    readonly property string iShield:  ic(0xF0565)
    readonly property string iShieldOff: ic(0xF099E)
    readonly property string iGlobe:   ic(0xF01E7)
    readonly property string iDns:     ic(0xF01FA)
    readonly property string iIncognito: ic(0xF05F9)
    readonly property string iLan:     ic(0xF0317)
    readonly property string iWifi:    ic(0xF05A9)
    readonly property string iPower:   ic(0xF0425)
    readonly property string iWindow:  ic(0xF05B2)
    readonly property string iBlur:    ic(0xF00B5)
    readonly property string iMotion:  ic(0xF0B5F)
    readonly property string iResize:  ic(0xF0A6C)
    readonly property string iWall:    ic(0xF0E09)
    readonly property string iGrid:    ic(0xF0570)
    readonly property string iMusic:   ic(0xF075A)

    // -------------------------------------------------------------------------
    // STATE
    // -------------------------------------------------------------------------
    readonly property int pHome: 0
    readonly property int pProfile: 1
    readonly property int pLook: 2
    readonly property int pBar: 3
    readonly property int pKeyboard: 4
    readonly property int pDisplay: 5
    readonly property int pPhone: 6
    readonly property int pLibrary: 7
    readonly property int pApps: 8
    readonly property int pMarkets: 9
    readonly property int pNetwork: 10
    readonly property int pKeys: 11
    readonly property int pSystem: 12
    readonly property int pAbout: 13
    readonly property var pageKeys: ["home", "profile", "appearance", "bar", "keyboard", "display", "phone", "library", "apps", "markets", "network", "keys", "system", "about"]
    property int tab: pHome
    function goTo(name) {
        if (String(name) === "setup") { startSetup(); return; }
        let i = pageKeys.indexOf(String(name)); if (i >= 0) tab = i;
    }

    // ---- First-login setup wizard ----
    // Only the name is required; every other step can be skipped, and
    // everything can be changed later in Settings.
    property bool setupMode: false
    signal fieldSet(string key, string value)
    property string setupNameDraft: ""
    property int setupStep: 0
    readonly property var setupStepNames: ["Welcome", "You", "Region", "Look", "Apps", "Privacy", "Done"]
    property string setupTz: ""
    property var setupTzAll: []
    property string setupTzQuery: ""
    property string setupKbQuery: ""
    property var setupPicks: []
    property bool setupPicksReady: false
    property bool setupNameSaved: false
    readonly property var setupAppIds: ["firefox", "google-chrome", "brave", "librewolf", "tor-browser",
        "discord", "vesktop", "telegram-desktop", "signal-desktop", "thunderbird",
        "spotify", "vlc", "mpv", "obs-studio", "prismlauncher",
        "gimp", "krita", "libreoffice-qt", "obsidian", "vscode",
        "bitwarden-desktop", "keepassxc", "qbittorrent"]
    readonly property var setupAppList: {
        let ids = setupAppIds.concat(apps.filter(a => setupAppIds.indexOf(a) < 0));
        return ids.map(id => {
            let c = (catalog.apps || []).find(x => x.attr === id);
            return { attr: id, name: c ? c.name : id, desc: c ? c.desc : "Already in your setup", icon: c ? c.icon : "" };
        });
    }
    readonly property var setupAdds: setupPicks.filter(a => apps.indexOf(a) < 0)
    readonly property var setupRemoves: apps.filter(a => setupPicks.indexOf(a) < 0)
    readonly property var setupTzMatches: {
        let q = setupTzQuery.trim().toLowerCase().replace(/ /g, "_");
        if (q.length < 2) return [];
        return setupTzAll.filter(z => z.toLowerCase().indexOf(q) !== -1).slice(0, 6);
    }
    readonly property var setupKbMatches: {
        let q = setupKbQuery.trim().toLowerCase();
        if (q.length < 2) return [];
        return layoutsAll.filter(l => (l.name + " " + l.code).toLowerCase().indexOf(q) !== -1 && layoutCodes.indexOf(l.code) < 0).slice(0, 5);
    }
    Cmd { id: setupTzCmd }
    Cmd { id: setupTzListCmd }
    function startSetup() {
        setupMode = true; setupStep = 0; setupPicksReady = false; setupNameSaved = false;
        refreshProfile(); refreshKeyboard(); refreshLook(); refreshUi(); refreshNet(); refreshCatalog(); refreshApps(); refreshAvatars();
        setupTzCmd.go(["sakura", "timezone", "get"], (c, out) => { setupTz = out.trim(); });
        setupTzListCmd.go(["sakura", "timezone", "list"], (c, out) => { setupTzAll = out.split("\n").filter(x => x !== ""); });
    }
    function setupNext() {
        if (setupStep === 1) {
            let n = setupNameDraft.trim();
            if (n === "") { toast("Type a name first", true); return; }
            enqueue(["sakura", "profile", "set", "name", n], (code) => { if (code === 0) { setupNameSaved = true; profileLoaded = false; refreshProfile(); } });
        }
        if (setupStep === 3 && !setupPicksReady) { setupPicks = apps.slice(); setupPicksReady = true; }
        if (setupStep === 5) refreshStatus();
        setupStep = Math.min(setupStep + 1, setupStepNames.length - 1);
    }
    function setupBack() { setupStep = Math.max(0, setupStep - 1); }
    function setupToggleApp(a) {
        let p = setupPicks.slice(), i = p.indexOf(a);
        if (i >= 0) p.splice(i, 1); else p.push(a);
        setupPicks = p;
    }
    function setupSetTz(z) {
        setupTz = z; setupTzQuery = ""; fieldSet("setupTzField", "");
        enqueue(["sakura", "timezone", "set", z], (code) => { if (code === 0) { toast("Time zone: " + z); refreshStatus(); } });
    }
    readonly property bool setupNeedsApply: setupAdds.length > 0 || setupRemoves.length > 0 || pending
    function finishSetup(applyNow) {
        if (setupAdds.length) enqueue(["sakura", "apps", "add"].concat(setupAdds), null);
        for (let a of setupRemoves) enqueue(["sakura", "apps", "remove", a], null);
        enqueue(["sakura", "setup", "done"], () => {
            refreshApps(); refreshStatus();
            setupMode = false;
            if (applyNow) { toast("Setting everything up, this can take a while"); startRebuild("switch"); }
            else { tab = pHome; toast("Welcome to Sakura 🌸"); }
        });
    }
    onActiveModeChanged: goTo(activeMode)

    property var sys: ({})
    property var live: ({ cpu: 0, ramPct: 0, ramGb: 0, temp: 0 })
    property var profile: ({})
    property bool profileLoaded: false
    property var avatarChoices: []
    property int avatarRev: 0
    property var status: ({})
    property var disk: ({})
    property string sakuraVersion: ""
    Cmd { id: diskCmd }
    Cmd { id: versionCmd }
    function refreshDisk() { diskCmd.go(["sakura", "clean", "info"], (c, out) => { try { disk = JSON.parse(out); } catch (e) {} }); }
    function openUrl(u) { Quickshell.execDetached(["xdg-open", u]); }
    readonly property string repoUrl: "https://github.com/wafflemuncher1/Nixos-hyprland-theme"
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
        { title: "Home",       icon: iHome,   group: "",
          sub: "Your system at a glance.",
          keys: "home about system info hardware specs cpu gpu ram memory disk storage screen display battery kernel version uptime" },
        { title: "Profile",    icon: iUser,   group: "YOU",
          sub: "Your name, picture and GitHub identity. Kept private on this computer.",
          keys: "profile me name avatar picture photo lock screen github git email username" },
        { title: "Appearance", icon: iPalette, group: "LOOK",
          sub: "Styles, colors, windows, see-through, cursor and motion. Changes show instantly.",
          keys: "appearance look theme colors color accent wallpaper style scale size gaps border rounding corners blur transparency opacity shadow animations speed styles themes saved cursor dim see-through transparent widgets bar color picker border color window style tiling floating free resize minimize like windows" },
        { title: "Bar & Dock", icon: iBar,    group: "LOOK",
          sub: "Your bar's colors and position, the dock, and what shows in them. Changes show instantly.",
          keys: "bar topbar top bottom panel position color colour main accent secondary picker opacity transparency clock time 24 hour seconds workspaces media music vpn crypto ticker modules dock taskbar apps most used running open hover pinned launcher" },
        { title: "Keyboard & Input", icon: iKeyboard, group: "DEVICE",
          sub: "Shortcuts, keyboard layouts, mouse and touchpad, apps that open at login.",
          keys: "keyboard shortcuts keybinds hotkeys keys layout language typing repeat mouse touchpad trackpad pointer speed scroll natural tap click startup autostart login launch" },
        { title: "Display & Power", icon: iMonitor, group: "DEVICE",
          sub: "Screens, brightness, night light, battery and sleep.",
          keys: "display screen monitor resolution refresh rate hz scale size brightness night light blue warm power battery charge limit performance saver sleep lock idle lid suspend gaming game mode fps" },
        { title: "Phone Link", icon: iPhone, group: "DEVICE",
          sub: "Your phone's notifications, clipboard and files, right here.",
          keys: "phone link kde connect android iphone notifications clipboard send files find my phone ring pair" },
        { title: "App Library", icon: iStore, group: "APPS",
          sub: "Hand-picked apps by category. Click Get, then Apply to install.",
          keys: "app library store browse discover install get apps games browsers music video creative office developer crypto wallet privacy" },
        { title: "My Apps",    icon: iApps,   group: "APPS",
          sub: "Everything installed on your computer. Uninstall apps you added; it takes effect when you apply.",
          keys: "apps app install programs software packages add remove uninstall browser chrome firefox discord" },
        { title: "Markets",    icon: iChart,  group: "APPS",
          sub: "Your crypto watchlist, currency and price alerts.",
          keys: "markets crypto coins bitcoin btc eth monero xmr watchlist ticker price alerts currency usd eur" },
        { title: "Network & Privacy", icon: iShield, group: "PRIVACY",
          sub: "VPN, private DNS, Tor and Wi-Fi privacy. Changes apply instantly.",
          keys: "network privacy vpn kill switch killswitch dns nextdns cloudflare quad9 mullvad adblock ads tor onion tailscale mac address wifi ip leak" },
        { title: "Keys & VPN", icon: iKey,    group: "PRIVACY",
          sub: "VPN profiles and private keys. Stored root-only, never pushed to GitHub.",
          keys: "keys key vpn proton wireguard mullvad secrets api token password nextdns privacy" },
        { title: "System",     icon: iSystem, group: "SYSTEM",
          sub: "Apply changes, update, roll back, back up to GitHub.",
          keys: "system rebuild apply update upgrade rollback generations github git save backup log nixos clean garbage collect free space disk storage" },
        { title: "About Sakura", icon: iFlower, group: "SYSTEM",
          sub: "Who made Sakura, what it's built on, and its license.",
          keys: "about sakura credits creator made by version license github thanks" }
    ]

    function gb(bytes) {
        let g = Number(bytes || 0) / 1073741824;
        if (g >= 1000) return (g / 1024).toFixed(1).replace(/\.0$/, "") + " TB";
        return (g >= 100 ? g.toFixed(0) : g.toFixed(1).replace(/\.0$/, "")) + " GB";
    }
    function upTime(sec) {
        sec = Number(sec || 0);
        let d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60);
        return d > 0 ? (d + "d " + h + "h") : (h > 0 ? (h + "h " + m + "m") : (m + "m"));
    }
    function greeting() {
        let h = new Date().getHours();
        return h < 5 ? "Up late" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening";
    }
    readonly property string firstName: String(profile.name || "").split(" ")[0]
    readonly property string avatarUrl: profile.avatar ? ("file://" + profile.avatar + "?v=" + avatarRev) : ""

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
        // One run at a time. Asking while it runs used to be ignored, so a
        // refresh right after a change could be dropped and the page showed the
        // old value as if the setting hadn't stuck. Now the newest request
        // waits and runs next.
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
                refreshApps(); refreshGens(); refreshLog(); refreshDisk();
                toast(st.rebuild.message, ns !== "success");
            }
            prevRbState = ns;
            st.canSudo = window.canSudo;
            status = st;
        });
        if (tab === pSystem || rebuilding) refreshLog();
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

    Cmd { id: sysCmd }
    Cmd { id: liveCmd }
    Cmd { id: profileCmd }
    Cmd { id: profileSaveCmd }
    Cmd { id: avatarsCmd }
    Cmd { id: avatarSetCmd }
    Cmd { id: specsCmd }
    function refreshSys() {
        sysCmd.go(["sakura", "sysinfo"], (code, out) => { try { sys = JSON.parse(out); } catch (e) {} });
    }
    function refreshLive() {
        liveCmd.go(["bash", "-c", "bash ~/.config/hypr/scripts/quickshell/watchers/sys_fetcher.sh"], (code, out) => {
            let p = String(out).trim().split("|");
            if (p.length >= 4) live = { cpu: parseInt(p[0]) || 0, ramPct: parseInt(p[1]) || 0, ramGb: parseFloat(p[2]) || 0, temp: parseInt(p[3]) || 0 };
        });
    }
    function refreshProfile() {
        profileCmd.go(["sakura", "profile", "get"], (code, out) => {
            let pr; try { pr = JSON.parse(out); } catch (e) { return; }
            profile = pr;
            if (!profileLoaded) {
                profileLoaded = true;
                fieldSet("pfName", pr.name || ""); fieldSet("pfTagline", pr.tagline || ""); fieldSet("pfGithub", pr.github || "");
                fieldSet("pfGitName", pr.gitName || ""); fieldSet("pfGitEmail", pr.gitEmail || "");
            }
        });
    }
    function refreshAvatars() {
        avatarsCmd.go(["sakura", "profile", "avatars"], (code, out) => { try { avatarChoices = JSON.parse(out); } catch (e) {} });
    }
    function saveProfile(v) {   // v: {name, tagline, github, gitName, gitEmail} from the Profile page
        profileSaveCmd.environment = {
            "P_NAME": String(v.name || "").trim(), "P_TAG": String(v.tagline || "").trim(), "P_GH": String(v.github || "").trim().replace(/^@/, ""),
            "P_GN": String(v.gitName || "").trim(), "P_GE": String(v.gitEmail || "").trim()
        };
        profileSaveCmd.go(["bash", "-c",
            "sakura profile set name \"$P_NAME\" && sakura profile set tagline \"$P_TAG\" && sakura profile set github \"$P_GH\"" +
            " && { [ -z \"$P_GN\" ] || sakura profile set gitName \"$P_GN\"; } && { [ -z \"$P_GE\" ] || sakura profile set gitEmail \"$P_GE\"; }"],
            (code, out, err) => {
                if (code === 0) { toast("Profile saved"); profileLoaded = false; refreshProfile(); }
                else toast(niceErr(out, err, "Couldn't save your profile"), true);
            });
    }
    function setAvatar(path) {
        path = String(path || "").trim().replace(/^file:\/\//, "").replace(/^~/, Quickshell.env("HOME"));
        if (path === "") return;
        avatarSetCmd.go(["sakura", "profile", "avatar", path], (code, out, err) => {
            if (code === 0) { toast("New picture set, lock screen too"); avatarRev++; fieldSet("avatarPath", ""); refreshProfile(); }
            else toast(niceErr(out, err, "Couldn't use that picture"), true);
        });
    }
    function copySpecs() {
        specsCmd.go(["bash", "-c", "sakura specs | wl-copy"], (code, out, err) => {
            if (code === 0) toast("Specs copied, paste them anywhere");
            else toast("Couldn't copy (is wl-clipboard installed?)", true);
        });
    }
    function startUpdate() { startTask(["sakura", "update"], "update"); }

    // ---- appearance / bar / markets state ----
    property var look: ({})
    property var theme: ({ mode: "wallpaper", accent: "#f5c2e7", style: "tonal-spot" })
    property var ui: ({ uiScale: 1, workspaceCount: 8, bar: {}, dock: {} })
    property var watchlist: []
    property var coinData: ({})
    property var coinResults: []
    property bool coinSearching: false
    property var markets: ({ currency: "usd", alerts: [] })
    property string alertCoin: ""
    property string alertType: "above"
    readonly property var bar: ui.bar || ({})
    readonly property var dockCfg: ui.dock || ({})
    readonly property var barMainSwatches: ["#11111b", "#1e1e2e", "#24273a", "#2a1f2d", "#3b2433", "#1f2a24", "#f4e8ee", "#ffffff"]
    readonly property var barAccentSwatches: ["#ff8fb1", "#f5c2e7", "#cba6f7", "#89b4fa", "#74c7ec", "#94e2d5", "#a6e3a1", "#f9e2af", "#fab387", "#f38ba8"]

    readonly property var accentSwatches: ["#f5c2e7", "#cba6f7", "#89b4fa", "#74c7ec", "#94e2d5", "#a6e3a1", "#f9e2af", "#fab387", "#f38ba8"]
    readonly property var styles: [
        { key: "tonal-spot", label: "Soft" }, { key: "vibrant", label: "Vivid" }, { key: "expressive", label: "Bold" },
        { key: "fidelity", label: "True" }, { key: "rainbow", label: "Rainbow" }, { key: "monochrome", label: "Mono" }
    ]
    readonly property var currencies: [
        { key: "usd", label: "$ USD" }, { key: "eur", label: "€ EUR" }, { key: "gbp", label: "£ GBP" }, { key: "cad", label: "C$ CAD" },
        { key: "aud", label: "A$ AUD" }, { key: "jpy", label: "¥ JPY" }, { key: "chf", label: "CHF" }, { key: "inr", label: "₹ INR" }
    ]

    // ---- App Library ----
    property var catalog: ({ categories: [], featured: [], apps: [] })
    property string libCat: "All"
    property string libQuery: ""
    readonly property var libShown: {
        let q = libQuery.trim().toLowerCase();
        return (catalog.apps || []).filter(a => (libCat === "All" || a.cat === libCat)
            && (q === "" || (a.name + " " + a.desc + " " + a.attr + " " + a.cat).toLowerCase().indexOf(q) !== -1));
    }
    readonly property var libSections: {
        let cats = libCat === "All" ? (catalog.categories || []) : [libCat];
        return cats.map(c => ({ cat: c, apps: libShown.filter(a => a.cat === c) })).filter(s => s.apps.length > 0);
    }
    readonly property var libFeatured: (catalog.featured || []).map(f => (catalog.apps || []).find(a => a.attr === f)).filter(a => a)
    Cmd { id: catalogCmd }
    function refreshCatalog() {
        if ((catalog.apps || []).length > 0) return;
        catalogCmd.go(["sakura", "apps", "catalog"], (c, out) => { try { catalog = JSON.parse(out); } catch (e) {} });
    }
    function searchEverything(q) {
        tab = pApps;
        Qt.callLater(() => { fieldSet("appSearch", q); search(q); });
    }

    // ---- Keyboard & Input ----
    property var keysList: []
    property string keysQuery: ""
    property var keyEdit: null            // {mode: "add"|"set", id, label, mods: [], key, cmd}
    property var input: ({ layouts: "us", "switch": "alt_shift", repeat_rate: 25, repeat_delay: 600, sensitivity: 0, accel: true,
                           natural_scroll: false, tap_to_click: true, dwt: true, scroll_factor: 100 })
    property var layoutsAll: []
    property string layoutQuery: ""
    property var startupList: []
    property var installedApps: []
    // ---- My Apps ----
    property string myAppsQuery: ""
    readonly property bool myAppsSearchMode: searching || results.length > 0 || (searchedOnce && myAppsQuery.trim() !== "")
    function normName(x) { return String(x || "").toLowerCase().replace(/[^a-z0-9]/g, ""); }
    readonly property var appAliases: ({ "vscode": "code", "vscodium": "codium", "jetbrains.idea": "idea", "libreoffice-qt": "libreoffice", "libreoffice": "libreoffice", "tor-browser": "torbrowser", "obs-studio": "obs" })
    function desktopFor(attr, cat) {
        let base = appAliases[attr] || String(attr).split(".").pop().replace(/-(bin|qt|qt6|stable|desktop|wayland)$/, "");
        let n = normName(base), nn = cat ? normName(cat.name) : "";
        let bin = a => normName(String(a.cmd || "").split(" ")[0].split("/").pop());
        return installedApps.find(a => normName(a.id) === n || bin(a) === n)
            || installedApps.find(a => (nn !== "" && normName(a.name) === nn) || normName(a.name) === n)
            || installedApps.find(a => normName(a.id).indexOf(n) !== -1 || bin(a).indexOf(n) === 0);
    }
    readonly property var myAppCards: {
        let q = myAppsQuery.trim().toLowerCase();
        let list = apps.map(attr => {
            let c = (catalog.apps || []).find(x => x.attr === attr);
            let d = desktopFor(attr, c);
            return { attr: attr, mine: true, deskId: d ? d.id : "",
                     name: c ? c.name : (d ? d.name : attr),
                     desc: c ? c.desc : (d ? "Added by you" : "Added by you · " + attr),
                     icon: c ? c.icon : "", sysIcon: d ? d.icon : "", cmd: d ? d.cmd : "" };
        });
        return list.filter(a => q === "" || (a.name + " " + a.attr + " " + a.desc).toLowerCase().indexOf(q) !== -1)
                   .sort((x, y) => x.name.toLowerCase() < y.name.toLowerCase() ? -1 : 1);
    }
    readonly property var builtInCards: {
        let q = myAppsQuery.trim().toLowerCase();
        let taken = {};
        apps.forEach(attr => { let d = desktopFor(attr, (catalog.apps || []).find(x => x.attr === attr)); if (d) taken[d.id] = true; });
        return installedApps.filter(a => !taken[a.id] && (q === "" || (a.name + " " + a.id).toLowerCase().indexOf(q) !== -1))
            .map(a => ({ attr: "", mine: false, name: a.name, desc: a.cmd.split(" ")[0].split("/").pop(), icon: "", sysIcon: a.icon, cmd: a.cmd }));
    }
    function refreshInstalled() { installedCmd.go(["sakura", "startup", "apps"], (c, out) => { try { installedApps = JSON.parse(out); } catch (e) {} }); }
    property string startupQuery: ""
    readonly property var layoutCodes: String(input.layouts || "us").split(",").filter(x => x !== "")
    readonly property var keysShown: {
        let q = keysQuery.trim().toLowerCase();
        if (q === "") return keysList;
        return keysList.filter(k => (k.label + " " + k.mods + " " + k.keyLabel + " " + (k.group || "")).toLowerCase().indexOf(q) !== -1);
    }
    function layoutName(code) { let l = layoutsAll.find(x => x.code === code); return l ? l.name : code.toUpperCase(); }
    function appMatches(q, limit) {
        q = String(q || "").trim().toLowerCase();
        if (q === "") return [];
        return installedApps.filter(a => a.name.toLowerCase().indexOf(q) !== -1 || a.cmd.toLowerCase().indexOf(q) !== -1).slice(0, limit || 6);
    }
    Cmd { id: keysCmd }
    Cmd { id: inputCmd }
    Cmd { id: layoutsCmd }
    Cmd { id: startupCmd }
    Cmd { id: installedCmd }
    function refreshKeys() { keysCmd.go(["sakura", "keys", "list"], (c, out) => { try { keysList = JSON.parse(out); } catch (e) {} }); }
    function refreshKeyboard() {
        refreshKeys();
        inputCmd.go(["sakura", "input", "get"], (c, out) => { try { input = JSON.parse(out); } catch (e) {} });
        startupCmd.go(["sakura", "startup", "list"], (c, out) => { try { startupList = JSON.parse(out); } catch (e) {} });
        if (layoutsAll.length === 0) layoutsCmd.go(["sakura", "input", "layouts"], (c, out) => { try { layoutsAll = JSON.parse(out); } catch (e) {} });
        if (installedApps.length === 0) installedCmd.go(["sakura", "startup", "apps"], (c, out) => { try { installedApps = JSON.parse(out); } catch (e) {} });
    }
    function keyAction(args, msg) {
        enqueue(["sakura", "keys"].concat(args), (code, out) => {
            if (code === 0) {
                let rep = String(out).split("\n").find(l => l.startsWith("replaced: "));
                toast(rep ? ("Done. Replaced \"" + rep.slice(10) + "\"") : msg);
            }
            refreshKeys();
        });
    }
    function startKeyEdit(k) {
        keyEdit = k ? { mode: "set", id: k.id, label: k.label, mods: k.mods === "" ? [] : k.mods.split(" "), key: k.key, cmd: "" }
                    : { mode: "add", id: "", label: "", mods: ["SUPER"], key: "", cmd: "" };
    }
    function toggleEditMod(m) {
        let e = Object.assign({}, keyEdit); let mods = e.mods.slice();
        let i = mods.indexOf(m); if (i >= 0) mods.splice(i, 1); else mods.push(m);
        e.mods = mods; keyEdit = e;
    }
    function saveKeyEdit(key, cmd) {
        key = String(key || "").trim(); cmd = String(cmd || "").trim();
        if (!/^[A-Za-z0-9_]{1,24}$/.test(key)) { toast("Type one key, like B, F5 or Return", true); return; }
        let mods = keyEdit.mods.join(" ");
        if (keyEdit.mode === "add") {
            if (cmd === "") { toast("Pick an app or type a command", true); return; }
            keyAction(["add", mods, key, cmd], "Shortcut added");
        } else keyAction(["set", keyEdit.id, mods, key], "Shortcut changed");
        keyEdit = null;
    }
    function setInput(k, v) {
        let i = Object.assign({}, input); i[k] = v; input = i;
        enqueue(["sakura", "input", "set", k, String(v)], (code) => { if (code !== 0) refreshKeyboard(); });
    }
    function addLayout(code) {
        if (layoutCodes.indexOf(code) !== -1) return;
        if (layoutCodes.length >= 4) { toast("Up to 4 layouts", true); return; }
        setInput("layouts", layoutCodes.concat([code]).join(","));
        layoutQuery = ""; toast("Added " + layoutName(code));
    }
    function removeLayout(code) {
        if (layoutCodes.length <= 1) return;
        setInput("layouts", layoutCodes.filter(c => c !== code).join(","));
    }
    function startupAdd(cmd, name) {
        enqueue(["sakura", "startup", "add", cmd, name], (code) => {
            if (code === 0) toast(name + " will open when you log in");
            startupCmd.go(["sakura", "startup", "list"], (c, out) => { try { startupList = JSON.parse(out); } catch (e) {} });
        });
        startupQuery = "";
    }
    function startupRemove(i) {
        let l = startupList.slice(); l.splice(i, 1); startupList = l;
        enqueue(["sakura", "startup", "remove", String(i)], () => {
            startupCmd.go(["sakura", "startup", "list"], (c, out) => { try { startupList = JSON.parse(out); } catch (e) {} });
        });
    }

    // ---- Display & Power ----
    property var disp: ({ monitors: [], brightness: -1, pending: null, night: { on: false, temp: 4500, available: true } })
    property var power: ({ idle: { lock: 5, screen: 0, sleep: 15 }, lid: "suspend", appliedLid: "suspend", profiles: [], profile: "",
                           canLimit: false, chargeLimit: 100, battery: null })
    property int pendingLeft: 0
    property bool gaming: false
    Cmd { id: dispCmd }
    Cmd { id: powerCmd }
    Cmd { id: gameCmd }
    function setGaming(on) {
        gaming = on;
        Quickshell.execDetached(["sakura", "game", on ? "on" : "off"]);
    }
    function refreshDisplay() {
        dispCmd.go(["sakura", "display", "get"], (c, out) => {
            try { disp = JSON.parse(out); pendingLeft = disp.pending ? disp.pending.left : 0; } catch (e) {}
        });
        powerCmd.go(["sakura", "power", "get"], (c, out) => { try { power = JSON.parse(out); } catch (e) {} });
        gameCmd.go(["sakura", "game", "status"], (c, out) => { try { gaming = JSON.parse(out).on === true; } catch (e) {} });
    }
    function displaySet(name, mode, scale) {
        enqueue(["sakura", "display", "set", name, mode, String(scale)], (code) => { refreshDisplay(); });
    }
    function displayKeep() { enqueue(["sakura", "display", "keep"], () => { toast("Screen settings kept"); refreshDisplay(); }); }
    function displayRevert() { enqueue(["sakura", "display", "revert"], () => refreshDisplay()); }
    function powerAction(args, msg, optimistic) {
        if (optimistic) power = optimistic(JSON.parse(JSON.stringify(power)));
        enqueue(["sakura", "power"].concat(args), (code) => { if (code === 0 && msg) toast(msg); refreshDisplay(); });
    }
    function nightAction(args, optimistic) {
        let d = JSON.parse(JSON.stringify(disp)); disp = optimistic(d);
        enqueue(["sakura", "display", "night"].concat(args), () => refreshDisplay());
    }
    Timer {
        interval: 1000; repeat: true; running: window.pendingLeft > 0
        onTriggered: { window.pendingLeft -= 1; if (window.pendingLeft <= 0) Qt.callLater(window.refreshDisplay); }
    }

    // ---- Phone Link ----
    property var phone: ({ wanted: false, applied: false, installed: false, devices: [] })
    Cmd { id: phoneCmd }
    Cmd { id: phoneActCmd }
    property string phoneTarget: ""
    function refreshPhone() {
        phoneCmd.go(["sakura", "phone", "status"], (c, out) => { try { phone = JSON.parse(out); } catch (e) {} });
    }
    function phoneAct(args, msg) {
        phoneActCmd.go(["sakura", "phone"].concat(args), (code, out, err) => {
            if (code === 0) { if (msg) toast(msg); } else toast(niceErr(out, err, "Your phone didn't answer"), true);
            refreshPhone();
        });
    }
    function setPhone(on) {
        enqueue(["sakura", "phone", on ? "enable" : "disable"], (code) => { refreshPhone(); refreshStatus(); if (code === 0) toast(on ? "Phone Link turns on when you Apply" : "Phone Link turns off when you Apply"); });
    }
    Timer { interval: 4000; running: window.tab === window.pPhone; repeat: true; onTriggered: window.refreshPhone() }
    FileDialog {
        id: styleFile
        title: "Import a Sakura style"
        nameFilters: ["Sakura styles (*.json)"]
        onAccepted: {
            let f = decodeURIComponent(String(selectedFile).replace(/^file:\/\//, ""));
            window.enqueue(["sakura", "style", "import", f], (code, out, err) => {
                window.toast(code === 0 ? "Style imported, click it to use it" : (err || out).trim().replace(/^sakura: /, ""), code !== 0);
                window.refreshStyles();
            });
        }
    }
    FileDialog {
        id: cursorFile
        title: "Import a cursor theme"
        nameFilters: ["Cursor themes (*.zip *.tar.gz *.tgz *.tar.xz *.tar.bz2 *.tar)"]
        onAccepted: {
            let f = decodeURIComponent(String(selectedFile).replace(/^file:\/\//, ""));
            window.enqueue(["sakura", "cursor", "import", f], (code, out, err) => {
                if (code === 0) {
                    let names = []; try { names = JSON.parse(out); } catch (e) {}
                    window.toast("Imported " + names.join(", "));
                    window.refreshCursor();
                    if (names.length) window.setCursorTheme(names[0]);
                } else window.toast((err || out).trim().replace(/^sakura: /, ""), true);
            });
        }
    }
    FileDialog {
        id: phoneFiles
        title: "Send to your phone"
        fileMode: FileDialog.OpenFiles
        onAccepted: {
            let files = selectedFiles.map(u => decodeURIComponent(String(u).replace(/^file:\/\//, "")));
            if (files.length) window.phoneAct(["send", window.phoneTarget].concat(files), "Sent " + files.length + (files.length === 1 ? " file" : " files"));
        }
    }

    // ---- Network & Privacy ----
    property var net: ({ vpn: { profile: "", autoconnect: false, killswitch: false }, dns: "auto", tor: true, tailscale: true,
                         mac: "preserve", profiles: [], live: {}, helper: true })
    property var pub: ({})
    property bool vpnBusy: false
    readonly property var dnsModes: [
        { key: "auto",       label: "Automatic",          sub: "Whatever your Wi-Fi hands out. Not encrypted." },
        { key: "cloudflare", label: "Cloudflare",         sub: "Fast and private (1.1.1.1)." },
        { key: "quad9",      label: "Quad9",              sub: "Also blocks known scam and malware sites." },
        { key: "mullvad",    label: "Mullvad",            sub: "No logs, run by a privacy VPN company." },
        { key: "adblock",    label: "Mullvad + ad block", sub: "Blocks ads and trackers in every app." },
        { key: "nextdns",    label: "NextDNS",            sub: "Your own filters from my.nextdns.io." }
    ]
    Cmd { id: netCmd }
    Cmd { id: pubCmd }
    Cmd { id: vpnCmd }
    function refreshNet() {
        netCmd.go(["sakura", "net", "get"], (c, out) => { try { net = JSON.parse(out); } catch (e) {} });
        pubCmd.go(["bash", "-c", "bash ~/.config/hypr/scripts/quickshell/vpn/vpn.sh public"], (c, out) => { try { pub = JSON.parse(out); } catch (e) {} });
    }
    function netAction(args, msg, optimistic) {
        if (optimistic) net = optimistic(JSON.parse(JSON.stringify(net)));
        enqueue(["sakura", "net"].concat(args), (code) => {
            if (code === 0 && msg) toast(msg);
            refreshNet();
        });
    }
    function vpnPower(on) {
        vpnBusy = true;
        vpnCmd.go(["bash", "-c", "bash ~/.config/hypr/scripts/quickshell/vpn/vpn.sh " + (on ? "connect" : "disconnect")], (code) => {
            vpnBusy = false;
            if (code !== 0) toast(on ? "Couldn't connect, check the VPN profile" : "Couldn't disconnect", true);
            pub = ({}); refreshNet();
        });
    }
    function setDns(mode) {
        if (mode === "nextdns" && !net.nextdnsId) { toast("Paste your NextDNS ID first", true); return; }
        netAction(["dns", mode], "DNS: " + dnsModes.find(d => d.key === mode).label, n => { n.dns = mode; return n; });
    }
    Timer { interval: 5000; running: window.tab === window.pNetwork; repeat: true; onTriggered: window.refreshNet() }

    // One queue for quick-fire changes (stepper clicks, toggles) so none get dropped.
    property var queue: []
    Cmd { id: queueCmd }
    function enqueue(args, done) {
        let q = queue.slice(); q.push({ args: args, done: done || null }); queue = q;
        pumpQueue();
    }
    function pumpQueue() {
        if (queueCmd.running || queue.length === 0) return;
        let job = queue[0];
        queueCmd.go(job.args, (code, out, err) => {
            queue = queue.slice(1);
            if (code !== 0) toast(niceErr(out, err, "That didn't work"), true);
            if (job.done) job.done(code, out, err);
            pumpQueue();
        });
    }

    Cmd { id: lookCmd }
    Cmd { id: themeCmd }
    Cmd { id: uiCmd }
    Cmd { id: watchCmd }
    Cmd { id: pricesCmd }
    Cmd { id: coinSearchCmd }
    Cmd { id: marketsCmd }
    function refreshLook() {
        lookCmd.go(["sakura", "look", "get"], (c, out) => { try { look = JSON.parse(out); } catch (e) {} });
        themeCmd.go(["sakura", "theme", "get"], (c, out) => { try { theme = JSON.parse(out); } catch (e) {} });
    }
    // ---- Language ----
    property var language: ({ locale: "en_US.UTF-8", ime: [] })
    Cmd { id: langCmd }
    readonly property var localeList: [
        ["en_US", "English"], ["es_ES", "Español"], ["es_MX", "Español (México)"], ["fr_FR", "Français"],
        ["de_DE", "Deutsch"], ["it_IT", "Italiano"], ["pt_BR", "Português (Brasil)"], ["pt_PT", "Português"],
        ["nl_NL", "Nederlands"], ["pl_PL", "Polski"], ["ru_RU", "Русский"], ["uk_UA", "Українська"],
        ["tr_TR", "Türkçe"], ["ar_SA", "العربية"], ["hi_IN", "हिन्दी"], ["ja_JP", "日本語"],
        ["zh_CN", "中文 (简体)"], ["zh_TW", "中文 (繁體)"], ["ko_KR", "한국어"], ["vi_VN", "Tiếng Việt"]]
    readonly property var imeList: [
        { key: "japanese", label: "Japanese", native: "日本語", layout: "jp" },
        { key: "chinese", label: "Chinese (Pinyin)", native: "中文", layout: "cn" },
        { key: "korean", label: "Korean", native: "한국어", layout: "kr" },
        { key: "vietnamese", label: "Vietnamese", native: "Tiếng Việt", layout: "vn" }]
    // layouts you added that only work with an input method you haven't turned on
    readonly property var imeMissing: imeList.filter(m => layoutCodes.indexOf(m.layout) !== -1 && (language.ime || []).indexOf(m.key) === -1)
    function refreshLanguage() { langCmd.go(["sakura", "language", "get"], (c, out) => { try { language = JSON.parse(out); } catch (e) {} }); }
    function setLocale(code, name) {
        let l = Object.assign({}, language); l.locale = code + ".UTF-8"; language = l;
        enqueue(["sakura", "language", "set", code], (c, out, err) => {
            toast(c === 0 ? name + ": Apply, then log out and back in" : (err || out).trim().replace(/^sakura: /, ""), c !== 0);
            refreshLanguage(); refreshStatus();
        });
    }
    function setIme(key, on) {
        let l = Object.assign({}, language), list = (l.ime || []).filter(x => x !== key);
        if (on) list.push(key);
        l.ime = list; language = l;
        enqueue(["sakura", "language", "ime", key, on ? "on" : "off"], (c, out, err) => {
            if (c !== 0) toast((err || out).trim().replace(/^sakura: /, ""), true);
            else toast(on ? "Apply to start typing it (switch with Ctrl + Space)" : "Turned off after you Apply");
            refreshLanguage(); refreshStatus();
        });
    }

    // ---- Styles & cursor ----
    property var lookStyles: []
    property int lookTab: 0
    readonly property var lookTabs: [
        { label: "Styles", icon: iPalette, hint: "Switch your whole desktop in one click: colors, bar, dock, widgets, windows and cursor. Save your own setup as a style too." },
        { label: "Colors", icon: iDrop, hint: "Pick colors for everything. \"Use theme\" puts a color back to match your wallpaper." },
        { label: "Windows", icon: iWindow, hint: "How windows open, resize and sit on your screen." },
        { label: "See-through", icon: iBlur, hint: "How see-through the bar, widgets and windows are." },
        { label: "Cursor", icon: iMouse, hint: "Your mouse pointer." },
        { label: "Motion", icon: iMotion, hint: "Animations and the Sakura intro." }]
    property var widgetLook: ({})
    property string windowStyle: "tiling"
    Cmd { id: winStyleCmd }
    function refreshWindowStyle() { winStyleCmd.go(["sakura", "window", "style", "get"], (c, out) => { if (c === 0 && out.trim()) windowStyle = out.trim(); }); }
    function setWindowStyle(v) {
        windowStyle = v;
        enqueue(["sakura", "window", "style", v], (code, out, err) => {
            if (code !== 0) { toast((err || out).trim().replace(/^sakura: /, ""), true); refreshWindowStyle(); }
            else toast(v === "free" ? "Free windows on: drag any edge to resize" : "Tiling on: windows arrange themselves");
        });
    }
    readonly property var widgetBgOptions: [{ key: "0", label: "None" }, { key: "30", label: "Light" }, { key: "55", label: "Glass" }, { key: "80", label: "Dark" }, { key: "95", label: "Solid" }]
    Cmd { id: widgetLookCmd }
    function refreshWidgetLook() { widgetLookCmd.go(["sakura", "widgets", "get"], (c, out) => { try { widgetLook = JSON.parse(out).look || {}; } catch (e) {} }); }
    function setWidgetLook(k, v) {
        let w = Object.assign({}, widgetLook); w[k] = v; widgetLook = w;
        enqueue(["sakura", "widgets", "look", k, String(v)], (code, out, err) => { if (code !== 0) { toast((err || out).trim().replace(/^sakura: /, ""), true); refreshWidgetLook(); } });
    }
    property string styleBusy: ""
    property var cursor: ({ kind: "theme", name: "", size: 24, base: "#ff8fb1", outline: "#ffffff" })
    property var cursorThemes: []
    property string cursorSvg: ""
    property bool cursorBuilding: false
    property bool savingStyle: false
    Cmd { id: styleListCmd }
    Cmd { id: cursorGetCmd }
    Cmd { id: cursorListCmd }
    Cmd { id: cursorSvgCmd }
    function refreshStyles() { styleListCmd.go(["sakura", "style", "list"], (c, out) => { try { lookStyles = JSON.parse(out); } catch (e) {} }); }
    function refreshCursor() {
        cursorGetCmd.go(["sakura", "cursor", "get"], (c, out) => { try { cursor = JSON.parse(out); } catch (e) {} });
        cursorListCmd.go(["sakura", "cursor", "list"], (c, out) => { try { cursorThemes = JSON.parse(out); } catch (e) {} });
        if (cursorSvg === "") cursorSvgCmd.go(["sakura", "cursor", "preview"], (c, out) => { if (c === 0) cursorSvg = out; });
    }
    // the arrow in any two colors, drawn from the same shape the real cursor uses
    function cursorPreview(base, outline) {
        if (cursorSvg === "") return "";
        let svg = cursorSvg.replace(/#00ff00/gi, "@B@").replace(/#0000ff/gi, "@O@").replace(/#ff0000/gi, "@B@")
                           .replace(/@B@/g, base).replace(/@O@/g, outline);
        return "data:image/svg+xml;utf8," + encodeURIComponent(svg);
    }
    function applyStyle(id, name) {
        styleBusy = id;
        enqueue(["sakura", "style", "apply", id], (code, out, err) => {
            styleBusy = "";
            if (code === 0) toast(out.trim().replace(/^applied /, "Style: "), out.indexOf("(") !== -1);
            else toast((err || out).trim().replace(/^sakura: /, "") || "Couldn't apply that style", true);
            refreshLook(); refreshUi(); refreshCursor(); refreshStyles(); refreshWidgetLook();
        });
    }
    function saveStyle(name) {
        if (name.trim() === "") { toast("Give your style a name", true); return; }
        enqueue(["sakura", "style", "save", name.trim()], (code, out, err) => {
            if (code === 0) { toast("Saved \"" + name.trim() + "\""); savingStyle = false; refreshStyles(); }
            else toast((err || out).trim().replace(/^sakura: /, ""), true);
        });
    }
    function exportStyle(id, name) {
        let dest = Quickshell.env("HOME") + "/Downloads/" + id + ".sakura-style.json";
        enqueue(["sakura", "style", "export", id, dest], (code, out, err) => {
            toast(code === 0 ? "Saved to Downloads: " + id + ".sakura-style.json" : (err || out).trim().replace(/^sakura: /, ""), code !== 0);
        });
    }
    function deleteStyle(id) { enqueue(["sakura", "style", "delete", id], (code) => { if (code === 0) toast("Style deleted"); refreshStyles(); }); }
    function setCursorTheme(name) {
        enqueue(["sakura", "cursor", "set", name], (code, out, err) => {
            toast(code === 0 ? "Cursor: " + name : (err || out).trim().replace(/^sakura: /, ""), code !== 0); refreshCursor();
        });
    }
    function setCursorColors(base, outline) {
        cursorBuilding = true;
        enqueue(["sakura", "cursor", "color", base, outline], (code, out, err) => {
            cursorBuilding = false;
            toast(code === 0 ? "New cursor ready" : (err || out).trim().replace(/^sakura: /, ""), code !== 0); refreshCursor();
        });
    }
    function setCursorSize(n) {
        let c = Object.assign({}, cursor); c.size = n; cursor = c;
        enqueue(["sakura", "cursor", "size", String(n)], () => refreshCursor());
    }
    function removeCursor(name) { enqueue(["sakura", "cursor", "remove", name], (code, out, err) => { toast(code === 0 ? "Removed " + name : (err || out).trim().replace(/^sakura: /, ""), code !== 0); refreshCursor(); }); }

    function refreshUi() {
        uiCmd.go(["sakura", "ui", "get"], (c, out) => { try { ui = JSON.parse(out); } catch (e) {} });
    }
    function refreshMarkets() {
        watchCmd.go(["sakura", "coins", "list"], (c, out) => {
            try { watchlist = JSON.parse(out); if (alertCoin === "" && watchlist.length) alertCoin = watchlist[0]; } catch (e) {}
        });
        marketsCmd.go(["sakura", "markets", "get"], (c, out) => { try { markets = JSON.parse(out); } catch (e) {} });
        pricesCmd.go(["bash", "-c", "bash ~/.config/hypr/scripts/quickshell/markets/crypto.sh coins"], (c, out) => {
            try { let m = {}; JSON.parse(out).forEach(x => m[x.id] = x); coinData = m; } catch (e) {}
        });
    }

    function setLook(k, v) {
        let l = Object.assign({}, look); l[k] = v; look = l;          // show it right away
        enqueue(["sakura", "look", "set", k, String(v)], (code) => { if (code !== 0) refreshLook(); });
    }
    function resetLook() {
        enqueue(["sakura", "look", "reset"], () => { refreshLook(); toast("Back to the default look"); });
        ["textColor", "accentColor"].forEach(k => enqueue(["sakura", "widgets", "look", k, ""], null));
        enqueue(["sakura", "widgets", "look", "bg", "55"], () => refreshWidgetLook());
    }
    function setTheme(kind, v) {
        let t = Object.assign({}, theme);
        if (kind === "accent") { t.accent = v; t.mode = "accent"; } else t[kind] = v;
        theme = t;
        toast("Updating colors…");
        enqueue(["sakura", "theme", kind, v], (code) => { if (code === 0) toast("Colors updated"); else refreshLook(); });
    }
    function setUi(k, v) {
        let u = JSON.parse(JSON.stringify(ui));
        let parts = k.split("."), o = u;
        for (let i = 0; i < parts.length - 1; i++) { o[parts[i]] = o[parts[i]] || {}; o = o[parts[i]]; }
        o[parts[parts.length - 1]] = v;
        ui = u;
        enqueue(["sakura", "ui", "set", k, String(v)], (code) => { if (code !== 0) refreshUi(); });
    }
    function searchCoins(q) {
        q = String(q || "").trim();
        if (q === "") { coinResults = []; return; }
        coinSearching = true;
        coinSearchCmd.go(["sakura", "coins", "search"].concat(q.split(/\s+/)), (c, out) => {
            coinSearching = false;
            try { coinResults = JSON.parse(out); } catch (e) { coinResults = []; }
            if (coinResults.length === 0) toast("No coins found for \"" + q + "\"", true);
        });
    }
    function coinAction(args, msg) {
        enqueue(["sakura", "coins"].concat(args), (code) => {
            if (code === 0 && msg) toast(msg);
            refreshMarkets();
        });
    }
    function setCurrency(cur) {
        let m = Object.assign({}, markets); m.currency = cur; markets = m;
        enqueue(["sakura", "markets", "currency", cur], () => refreshMarkets());
    }
    function addAlert(value) {
        value = String(value || "").trim().replace(/[$,%€£¥]/g, "");
        if (alertCoin === "" || value === "" || isNaN(Number(value))) { toast("Pick a coin and type a number", true); return; }
        enqueue(["sakura", "markets", "alert-add", alertCoin, alertType, value], (code) => {
            if (code === 0) { toast("Alert set"); fieldSet("alertValue", ""); }
            refreshMarkets();
        });
    }
    function removeAlert(id) { enqueue(["sakura", "markets", "alert-remove", id], () => refreshMarkets()); }
    function coinSym(id) { let d = coinData[id]; return d ? d.symbol : String(id).toUpperCase().slice(0, 5); }
    function money(p, sym) {
        p = Number(p) || 0;
        let d = p >= 1000 ? 0 : (p >= 1 ? 2 : 5);
        return (sym || "$") + p.toLocaleString(Qt.locale("en_US"), 'f', d);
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
        tab = pSystem;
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
    function cleanUp() { startTask(["sakura", "clean"], "free up space"); }

    function importVpn(path) {
        path = String(path || "").trim().replace(/^file:\/\//, "").replace(/^~/, Quickshell.env("HOME"));
        if (path === "") return;
        let args = ["sakura", "secrets", "import-vpn", path];
        if (deleteOriginal) args.push("--delete-original");
        importCmd.go(args, (code, out, err) => {
            if (code === 0) { toast(lastLine(out.split("\n")[0])); refreshSecrets(); fieldSet("manualPath", ""); }
            else toast(niceErr(out, err, "Import failed"), true);
        });
    }
    function saveKey(name, value) {
        name = String(name || "").trim(); value = String(value || "");
        if (name === "" || value === "") { toast("Give the key a name and a value", true); return; }
        secretSetCmd.environment = { "SAKURA_KEY_NAME": name, "SAKURA_KEY_VALUE": value };
        secretSetCmd.go(["bash", "-c", "printf '%s' \"$SAKURA_KEY_VALUE\" | sakura secrets set \"$SAKURA_KEY_NAME\""], (code, out, err) => {
            secretSetCmd.environment = { "SAKURA_KEY_NAME": null, "SAKURA_KEY_VALUE": null };
            if (code === 0) { toast("Saved key " + name); fieldSet("keyName", ""); fieldSet("keyValue", ""); refreshSecrets(); }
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
            if (code === 0) { toast(lastLine(out)); fieldSet("gitMsg", ""); refreshStatus(); }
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
        interval: 6000; running: window.tab === window.pKeys; repeat: true; triggeredOnStart: true
        onTriggered: window.refreshSecrets()
    }
    Timer { id: toastTimer; interval: 4200; onTriggered: window.toastText = "" }
    Cmd { id: sudoCmd }
    Timer { interval: 2000; running: window.tab === window.pHome; repeat: true; triggeredOnStart: true; onTriggered: window.refreshLive() }
    Timer { interval: 60000; running: window.tab === window.pHome; repeat: true; onTriggered: window.refreshSys() }
    Timer { interval: 30000; running: window.tab === window.pMarkets; repeat: true; triggeredOnStart: true; onTriggered: window.refreshMarkets() }
    Component.onCompleted: {
        console.info("sakura-timing settings-ready " + Date.now());
        if (widgetArg !== "") goTo(widgetArg);
        activeMode = pageKeys[tab];
        refreshSys(); refreshProfile(); refreshLook(); refreshUi();
        refreshApps(); refreshGens();
        sudoCmd.go(["sakura", "can-sudo"], (code, out) => { window.canSudo = out.trim() === "yes"; });
    }
    onTabChanged: {
        activeMode = pageKeys[tab];
        if (tab === pLook) { refreshLook(); refreshUi(); refreshStyles(); refreshCursor(); refreshWidgetLook(); refreshWindowStyle(); }
        if (tab === pBar) { refreshUi(); refreshMarkets(); }
        if (tab === pMarkets) { refreshMarkets(); refreshUi(); }
        if (tab === pSystem) { refreshLog(); refreshGens(); refreshDisk(); }
        if (tab === pAbout && sakuraVersion === "") versionCmd.go(["sakura", "version"], (c, out) => { sakuraVersion = out.trim().replace(/^sakura /, ""); });
        if (tab === pProfile) refreshAvatars();
        if (tab === pHome) refreshSys();
        if (tab === pNetwork) { refreshNet(); refreshSecrets(); }
        if (tab === pKeyboard) { refreshKeyboard(); refreshLanguage(); }
        if (tab === pDisplay) refreshDisplay();
        if (tab === pLibrary) { refreshCatalog(); refreshApps(); }
        if (tab === pApps) { refreshCatalog(); refreshApps(); refreshInstalled(); }
        if (tab === pPhone) refreshPhone();
    }

    // -------------------------------------------------------------------------
    // INTRO
    // -------------------------------------------------------------------------
    property real introMain: 0
    property real introContent: 0
    property real orbit: 0
    NumberAnimation on orbit { from: 0; to: Math.PI * 2; duration: 90000; loops: Animation.Infinite; running: false /* still: a full-window redraw every frame for a 90 s drift */ }
    ParallelAnimation {
        running: true
        NumberAnimation { target: window; property: "introMain"; from: 0; to: 1.0; duration: 260; easing.type: Easing.OutCubic }
        SequentialAnimation {
            PauseAnimation { duration: 40 }
            NumberAnimation { target: window; property: "introContent"; from: 0; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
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

    // (these used to live inside their pages; pages are now built only when open)
    component Pill: Rectangle {
        property alias text: pt.text
        property color fg: barPv.pvInk
        height: window.s(26); width: pt.implicitWidth + window.s(18); radius: window.s(8)
        color: window.alpha(barPv.pvMain, barPv.pvAlpha)
        border.width: 1; border.color: window.alpha(barPv.pvInk, 0.08)
        Text { id: pt; anchors.centerIn: parent; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: parent.fg }
    }

    component LibCard: Rectangle {
        id: lc
        property var app: ({})
        property bool big: false
        readonly property bool have: window.hasApp(lc.app.attr)
        readonly property bool busy: window.busyApp === lc.app.attr
        implicitHeight: lc.big ? window.s(150) : window.s(84)
        radius: window.s(16)
        color: lcMa.containsMouse ? window.alpha(window.surface1, 0.5) : window.alpha(window.surface0, 0.45)
        border.width: 1; border.color: lc.have ? window.alpha(window.green, 0.35) : window.alpha(window.text, 0.06)
        Behavior on color { ColorAnimation { duration: 140 } }
        MouseArea { id: lcMa; anchors.fill: parent; hoverEnabled: true }

        GridLayout {
            anchors.fill: parent
            anchors.margins: window.s(lc.big ? 16 : 12)
            columns: lc.big ? 1 : 3
            rowSpacing: window.s(8); columnSpacing: window.s(12)

            RowLayout {
                Layout.columnSpan: 1
                spacing: window.s(12)
                Layout.fillWidth: lc.big
                // icon, or a letter tile when there's no icon
                Item {
                    Layout.preferredWidth: window.s(lc.big ? 52 : 46); Layout.preferredHeight: Layout.preferredWidth
                    Image {
                        anchors.fill: parent
                        visible: lc.app.icon !== ""
                        source: lc.app.icon ? "assets/apps/" + lc.app.icon + ".svg" : ""
                        sourceSize.width: width * 2; sourceSize.height: height * 2
                        fillMode: Image.PreserveAspectFit; smooth: true
                    }
                    Rectangle {
                        anchors.fill: parent; visible: lc.app.icon === ""
                        radius: width * 0.28; color: window.alpha(window.pink, 0.22)
                        Text { anchors.centerIn: parent; text: (lc.app.name || "?").charAt(0); font.family: "JetBrains Mono"; font.pixelSize: parent.width * 0.48; font.weight: Font.Black; color: window.pink }
                    }
                }
                ColumnLayout {
                    visible: lc.big
                    Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.maximumWidth: 100000
                    spacing: 0
                    Text { text: lc.app.name || ""; font.family: "JetBrains Mono"; font.pixelSize: window.s(15); font.weight: Font.Black; color: window.text; elide: Text.ElideRight; Layout.fillWidth: true }
                    Text { text: lc.app.cat || ""; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.pink }
                }
            }
            ColumnLayout {
                visible: !lc.big
                Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.maximumWidth: 100000
                spacing: window.s(2)
                Text { text: lc.app.name || ""; font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text; elide: Text.ElideRight; Layout.fillWidth: true }
                Text { text: lc.app.desc || ""; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; Layout.fillWidth: true }
            }
            Text {
                visible: lc.big
                Layout.fillWidth: true
                Layout.preferredHeight: window.s(30)
                verticalAlignment: Text.AlignTop
                text: lc.app.desc || ""
                font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
            }
            Btn {
                Layout.alignment: lc.big ? Qt.AlignLeft : Qt.AlignVCenter
                primary: !lc.have
                tint: lc.have ? (lcMa.containsMouse ? window.red : window.green) : window.pink
                label: lc.have ? (lcMa.containsMouse ? "Remove" : "Added") : "Get"
                icon: lc.have ? (lcMa.containsMouse ? window.iClose : window.iCheck) : window.iPlus
                busy: lc.busy
                enabled: window.busyApp === "" || lc.busy
                onClicked: lc.have ? window.removeApp(lc.app.attr) : window.addApp(lc.app.attr)
            }
        }
    }

    component MyAppCard: Rectangle {
        id: mc
        property var app: ({})
        readonly property bool busy: window.busyApp === mc.app.attr
        implicitHeight: window.s(118)
        radius: window.s(16)
        color: mcMa.containsMouse ? window.alpha(window.surface1, 0.5) : window.alpha(window.surface0, 0.45)
        border.width: 1; border.color: mc.app.mine ? window.alpha(window.pink, 0.22) : window.alpha(window.text, 0.06)
        Behavior on color { ColorAnimation { duration: 140 } }
        MouseArea { id: mcMa; anchors.fill: parent; hoverEnabled: true }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: window.s(12)
            spacing: window.s(8)
            RowLayout {
                Layout.fillWidth: true
                spacing: window.s(12)
                Item {
                    Layout.preferredWidth: window.s(42); Layout.preferredHeight: window.s(42)
                    Image {
                        id: mcImg
                        anchors.fill: parent
                        source: mc.app.icon ? "assets/apps/" + mc.app.icon + ".svg"
                              : (mc.app.sysIcon ? (String(mc.app.sysIcon).startsWith("/") ? "file://" + mc.app.sysIcon : "image://icon/" + mc.app.sysIcon) : "")
                        sourceSize.width: width * 2; sourceSize.height: height * 2
                        fillMode: Image.PreserveAspectFit; smooth: true; asynchronous: true
                        visible: status === Image.Ready
                    }
                    Rectangle {
                        anchors.fill: parent; visible: mcImg.status !== Image.Ready
                        radius: width * 0.28; color: window.alpha(window.pink, 0.22)
                        Text { anchors.centerIn: parent; text: String(mc.app.name || "?").charAt(0).toUpperCase(); font.family: "JetBrains Mono"; font.pixelSize: parent.width * 0.46; font.weight: Font.Black; color: window.pink }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true; Layout.minimumWidth: 0
                    spacing: window.s(2)
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: mc.app.name || ""; font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text }
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: mc.app.desc || ""; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                }
            }
            Item { Layout.fillHeight: true }
            RowLayout {
                Layout.fillWidth: true
                spacing: window.s(6)
                Btn {
                    visible: !!mc.app.cmd
                    label: "Open"; icon: window.iRocket
                    onClicked: Quickshell.execDetached(["hyprctl", "dispatch", "exec", "--", mc.app.cmd])
                }
                Item { Layout.fillWidth: true }
                Btn {
                    visible: mc.app.mine
                    label: mc.busy ? "Removing" : "Uninstall"
                    icon: window.iDelete
                    tint: window.red
                    busy: mc.busy
                    confirm: true; confirmLabel: "Sure?"
                    enabled: window.busyApp === "" || mc.busy
                    onClicked: window.removeApp(mc.app.attr)
                }
                Text {
                    visible: !mc.app.mine
                    text: "Part of Sakura"
                    font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1
                }
            }
        }
    }

    component CreditRow: RowLayout {
        id: cr
        property string name: ""
        property string what: ""
        property string url: ""
        Layout.fillWidth: true
        spacing: window.s(10)
        Rectangle { Layout.preferredWidth: window.s(6); Layout.preferredHeight: window.s(6); radius: 3; color: window.pink }
        ColumnLayout {
            Layout.fillWidth: true; Layout.minimumWidth: 0
            spacing: 0
            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: cr.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
            Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: cr.what; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
        }
        Text {
            visible: cr.url !== ""
            text: "open ↗"
            font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Bold
            color: crMa.containsMouse ? window.pink : window.overlay1
            MouseArea { id: crMa; anchors.fill: parent; anchors.margins: -window.s(6); hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.openUrl(cr.url) }
        }
    }

    component StepTitle: ColumnLayout {
        property string title: ""
        property string sub: ""
        Layout.fillWidth: true
        spacing: window.s(6)
        Text { text: parent.title; font.family: "JetBrains Mono"; font.pixelSize: window.s(26); font.weight: Font.Black; color: window.text }
        Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: parent.sub; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); color: window.subtext0; lineHeight: 1.25 }
    }

    component PickRow: Rectangle {
        id: pr
        property string label: ""
        property string sub: ""
        property bool sel: false
        signal picked()
        Layout.fillWidth: true
        implicitHeight: window.s(46)
        radius: window.s(12)
        color: pr.sel ? window.alpha(window.pink, 0.14) : (prMa.containsMouse ? window.alpha(window.surface1, 0.5) : window.alpha(window.surface0, 0.4))
        border.width: 1; border.color: pr.sel ? window.alpha(window.pink, 0.5) : window.alpha(window.text, 0.05)
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: window.s(14); anchors.rightMargin: window.s(14)
            spacing: window.s(10)
            Rectangle {
                Layout.preferredWidth: window.s(16); Layout.preferredHeight: window.s(16); radius: width / 2
                color: "transparent"; border.width: 2; border.color: pr.sel ? window.pink : window.overlay0
                Rectangle { anchors.centerIn: parent; width: parent.width - window.s(8); height: width; radius: width / 2; color: window.pink; visible: pr.sel }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 0
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: pr.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                Text { visible: pr.sub !== ""; Layout.fillWidth: true; elide: Text.ElideRight; text: pr.sub; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
            }
        }
        MouseArea { id: prMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pr.picked() }
    }

    component Field: Rectangle {
        id: fld
        // Pages are only built while open, so shared code can't reach a
        // field by id. It calls window.fieldSet("key", "text") instead and
        // whichever field has that key (if its page is open) takes it.
        property string key: ""
        Connections { target: window; enabled: fld.key !== ""; function onFieldSet(k, v) { if (k === fld.key) fld.text = v; } }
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

    component Toggle: Rectangle {
        id: tg
        property bool checked: false
        signal toggled(bool on)
        implicitWidth: window.s(44); implicitHeight: window.s(24)
        radius: height / 2
        color: tg.checked ? window.pink : window.alpha(window.surface2, 0.8)
        opacity: tg.enabled ? 1 : 0.4
        Behavior on color { ColorAnimation { duration: 160 } }
        Rectangle {
            width: tg.height - window.s(6); height: width; radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: tg.checked ? tg.width - width - window.s(3) : window.s(3)
            color: tg.checked ? window.crust : window.text
            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; enabled: tg.enabled; onClicked: tg.toggled(!tg.checked) }
    }

    component Stepper: RowLayout {
        id: st
        property real value: 0
        property real from: 0
        property real to: 10
        property real stepSize: 1
        property string suffix: ""
        property int decimals: 0
        property real displayScale: 1          // e.g. 100 to show 1.15 as "115"
        property string zeroLabel: ""          // e.g. "Never" instead of "0 min"
        signal moved(real v)
        spacing: window.s(6)
        opacity: st.enabled ? 1 : 0.4
        function nudge(dir) {
            let v = Math.round((st.value + dir * st.stepSize) * 1000) / 1000;
            v = Math.max(st.from, Math.min(st.to, v));
            if (v !== st.value) st.moved(v);
        }
        Rectangle {
            Layout.preferredWidth: window.s(30); Layout.preferredHeight: window.s(30); radius: window.s(9)
            color: minusMa.containsMouse ? window.alpha(window.pink, 0.25) : window.alpha(window.surface1, 0.6)
            Text { anchors.centerIn: parent; text: "−"; font.family: "JetBrains Mono"; font.pixelSize: window.s(16); font.weight: Font.Black; color: window.text }
            MouseArea { id: minusMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: st.enabled; onClicked: st.nudge(-1); onPressAndHold: st.nudge(-5) }
        }
        Text {
            Layout.preferredWidth: window.s(58)
            horizontalAlignment: Text.AlignHCenter
            text: (st.zeroLabel !== "" && st.value === 0) ? st.zeroLabel : (st.value * st.displayScale).toFixed(st.decimals) + st.suffix
            font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text
        }
        Rectangle {
            Layout.preferredWidth: window.s(30); Layout.preferredHeight: window.s(30); radius: window.s(9)
            color: plusMa.containsMouse ? window.alpha(window.pink, 0.25) : window.alpha(window.surface1, 0.6)
            Text { anchors.centerIn: parent; text: "+"; font.family: "JetBrains Mono"; font.pixelSize: window.s(16); font.weight: Font.Black; color: window.text }
            MouseArea { id: plusMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: st.enabled; onClicked: st.nudge(1); onPressAndHold: st.nudge(5) }
        }
    }

    component Segmented: Rectangle {
        id: seg
        property var options: []               // [{key, label}]
        property string current: ""
        property color tint: window.pink
        signal picked(string key)
        implicitWidth: segRow.implicitWidth + window.s(8)
        implicitHeight: window.s(34)
        radius: window.s(11)
        color: window.alpha(window.surface1, 0.45)
        opacity: seg.enabled ? 1 : 0.4
        Row {
            id: segRow
            anchors.centerIn: parent
            spacing: window.s(2)
            Repeater {
                model: seg.options
                delegate: Rectangle {
                    id: opt
                    required property var modelData
                    readonly property bool on: seg.current === modelData.key
                    width: optT.implicitWidth + window.s(22); height: window.s(28)
                    radius: window.s(9)
                    color: opt.on ? seg.tint : (optMa.containsMouse ? window.alpha(window.surface2, 0.6) : "transparent")
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Text {
                        id: optT
                        anchors.centerIn: parent
                        text: opt.modelData.label
                        font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black
                        color: opt.on ? window.crust : window.subtext1
                    }
                    MouseArea { id: optMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: seg.enabled; onClicked: seg.picked(opt.modelData.key) }
                }
            }
        }
    }

    component SettingRow: RowLayout {
        id: sr
        default property alias control: slot.data
        property string label: ""
        property string sub: ""
        Layout.fillWidth: true
        spacing: window.s(14)
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: window.s(1)
            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: sr.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
            Text { visible: sr.sub !== ""; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: sr.sub; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
        }
        RowLayout { id: slot; spacing: window.s(6) }
    }

    component Gauge: Rectangle {
        id: gauge
        property real value: 0          // 0..1
        property string big: ""
        property string label: ""
        property string sub: ""
        property string icon: ""
        property color tint: window.pink
        Layout.fillWidth: true
        Layout.preferredHeight: window.s(96)
        radius: window.s(16)
        color: window.alpha(window.surface0, 0.42)
        border.width: 1; border.color: window.alpha(gauge.tint, 0.18)
        RowLayout {
            anchors.fill: parent
            anchors.margins: window.s(14)
            spacing: window.s(14)
            Item {
                Layout.preferredWidth: window.s(66); Layout.preferredHeight: window.s(66)
                Canvas {
                    id: arc
                    anchors.fill: parent
                    property real v: Math.max(0, Math.min(1, gauge.value))
                    property color c: gauge.tint
                    onVChanged: requestPaint()
                    onCChanged: requestPaint()
                    onPaint: {
                        let ctx = getContext("2d"); ctx.reset();
                        let r = width / 2 - window.s(5), cx = width / 2, cy = height / 2;
                        ctx.lineWidth = window.s(6); ctx.lineCap = "round";
                        ctx.beginPath(); ctx.arc(cx, cy, r, 0.75 * Math.PI, 2.25 * Math.PI);
                        ctx.strokeStyle = Qt.rgba(window.text.r, window.text.g, window.text.b, 0.08); ctx.stroke();
                        if (v > 0.005) {
                            ctx.beginPath(); ctx.arc(cx, cy, r, 0.75 * Math.PI, 0.75 * Math.PI + 1.5 * Math.PI * v);
                            ctx.strokeStyle = c; ctx.stroke();
                        }
                    }
                    Behavior on v { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                }
                Text { anchors.centerIn: parent; text: gauge.icon; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(20); color: gauge.tint }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: window.s(1)
                Text { text: gauge.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; font.letterSpacing: 1; color: window.subtext0 }
                Text { text: gauge.big; font.family: "JetBrains Mono"; font.pixelSize: window.s(22); font.weight: Font.Black; color: window.text }
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: gauge.sub; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1 }
            }
        }
    }

    component Spec: Rectangle {
        id: spec
        property string label: ""
        property string value: ""
        property string sub: ""
        property string icon: ""
        property color tint: window.blue
        Layout.fillWidth: true
        Layout.preferredHeight: window.s(74)
        radius: window.s(14)
        color: window.alpha(window.surface0, 0.38)
        border.width: 1; border.color: window.alpha(window.text, 0.05)
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: window.s(14); anchors.rightMargin: window.s(12)
            spacing: window.s(13)
            Rectangle {
                Layout.preferredWidth: window.s(40); Layout.preferredHeight: window.s(40)
                radius: window.s(12)
                color: window.alpha(spec.tint, 0.13)
                Text { anchors.centerIn: parent; text: spec.icon; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(20); color: spec.tint }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: window.s(1)
                Text { text: spec.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; font.letterSpacing: 1; color: window.subtext0 }
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: spec.value || "…"; font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text }
                Text { visible: spec.sub !== ""; Layout.fillWidth: true; elide: Text.ElideRight; text: spec.sub; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1 }
            }
        }
    }

    component Avatar: Item {
        id: av
        property string url: ""
        property string initial: "?"
        property color ring: window.pink
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: window.alpha(av.ring, 0.18)
            border.width: Math.max(2, av.width * 0.035); border.color: av.ring
            Text {
                anchors.centerIn: parent
                visible: avImg.status !== Image.Ready
                text: av.initial.toUpperCase()
                font.family: "JetBrains Mono"; font.pixelSize: av.width * 0.42; font.weight: Font.Black
                color: av.ring
            }
        }
        Image {
            id: avImg
            anchors.fill: parent
            anchors.margins: Math.max(3, av.width * 0.05)
            source: av.url
            cache: false
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 512; sourceSize.height: 512
            visible: false
        }
        Rectangle { id: avMask; anchors.fill: avImg; radius: width / 2; visible: false; layer.enabled: true }
        MultiEffect {
            anchors.fill: avImg
            source: avImg
            visible: avImg.status === Image.Ready
            maskEnabled: true
            maskSource: avMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
    }

    // A color picker: saved swatch + (when opened) a saturation/brightness
    // square, a hue strip, presets and a hex box. Emits `chosen` once you let
    // go, and `draft` follows the mouse so previews can update live.
    component ColorPick: ColumnLayout {
        id: cp
        property string label: ""
        property string sub: ""
        property string hex: ""              // saved value; "" = follow the theme
        property color fallback: window.base // what "theme" looks like right now
        property var swatches: []
        property bool open: false
        property string draft: ""
        property string resetLabel: "Use theme"
        property real hh: 0
        property real ss: 0
        property real vv: 0
        signal chosen(string hex)
        readonly property color current: draft !== "" ? draft : (hex !== "" ? hex : fallback)
        Layout.fillWidth: true
        spacing: window.s(9)
        function toHex(c) { let h = x => ("0" + Math.round(x * 255).toString(16)).slice(-2); return "#" + h(c.r) + h(c.g) + h(c.b); }
        function load() {
            let c = Qt.lighter(hex !== "" ? hex : fallback, 1.0);
            hh = c.hsvHue < 0 ? hh : c.hsvHue; ss = c.hsvSaturation; vv = c.hsvValue;
        }
        function push() { draft = toHex(Qt.hsva(hh, ss, vv, 1)); }
        function commit() { if (draft !== "") chosen(draft); }
        onOpenChanged: if (open) load()
        onHexChanged: { draft = ""; if (open) load(); }

        RowLayout {
            Layout.fillWidth: true
            spacing: window.s(12)
            Rectangle {
                Layout.preferredWidth: window.s(34); Layout.preferredHeight: window.s(34); radius: window.s(10)
                color: cp.current
                border.width: 2; border.color: window.alpha(window.text, cp.open ? 0.5 : 0.15)
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cp.open = !cp.open }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: window.s(1)
                Text { Layout.fillWidth: true; text: cp.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                Text {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                    text: cp.hex === "" && cp.draft === "" ? "From your theme · " + cp.sub : (cp.draft !== "" ? cp.draft : cp.hex).toUpperCase() + " · " + cp.sub
                    font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0
                }
            }
            Btn { label: cp.open ? "Done" : "Change"; onClicked: { if (cp.open) cp.commit(); cp.open = !cp.open; } }
        }

        ColumnLayout {
            visible: cp.open
            Layout.fillWidth: true
            spacing: window.s(9)

            // saturation (→) × brightness (↑)
            Rectangle {
                id: svBox
                Layout.fillWidth: true
                Layout.preferredHeight: window.s(130)
                radius: window.s(10)
                color: Qt.hsva(cp.hh, 1, 1, 1)
                clip: true
                Rectangle {
                    anchors.fill: parent; radius: parent.radius
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#ffffffff" } GradientStop { position: 1; color: "#00ffffff" } }
                }
                Rectangle {
                    anchors.fill: parent; radius: parent.radius
                    gradient: Gradient { GradientStop { position: 0; color: "#00000000" } GradientStop { position: 1; color: "#ff000000" } }
                }
                Rectangle {
                    width: window.s(16); height: width; radius: width / 2
                    x: cp.ss * svBox.width - width / 2
                    y: (1 - cp.vv) * svBox.height - height / 2
                    color: cp.current
                    border.width: 2; border.color: "#ffffff"
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.CrossCursor
                    function pick(m) {
                        cp.ss = Math.max(0, Math.min(1, m.x / width));
                        cp.vv = 1 - Math.max(0, Math.min(1, m.y / height));
                        cp.push();
                    }
                    onPressed: m => pick(m)
                    onPositionChanged: m => { if (pressed) pick(m); }
                    onReleased: cp.commit()
                }
            }

            // hue
            Rectangle {
                id: hueBar
                Layout.fillWidth: true
                Layout.preferredHeight: window.s(14)
                radius: height / 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.000; color: "#ff0000" }
                    GradientStop { position: 0.167; color: "#ffff00" }
                    GradientStop { position: 0.333; color: "#00ff00" }
                    GradientStop { position: 0.500; color: "#00ffff" }
                    GradientStop { position: 0.667; color: "#0000ff" }
                    GradientStop { position: 0.833; color: "#ff00ff" }
                    GradientStop { position: 1.000; color: "#ff0000" }
                }
                Rectangle {
                    width: window.s(8); height: parent.height + window.s(6); radius: window.s(4)
                    anchors.verticalCenter: parent.verticalCenter
                    x: cp.hh * hueBar.width - width / 2
                    color: "#ffffff"; border.width: 1; border.color: "#55000000"
                }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -window.s(6)
                    cursorShape: Qt.PointingHandCursor
                    function pick(m) { cp.hh = Math.max(0, Math.min(0.999, (m.x - window.s(6)) / hueBar.width)); if (cp.ss < 0.05) cp.ss = 0.6; if (cp.vv < 0.05) cp.vv = 0.6; cp.push(); }
                    onPressed: m => pick(m)
                    onPositionChanged: m => { if (pressed) pick(m); }
                    onReleased: cp.commit()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: window.s(6)
                Repeater {
                    model: cp.swatches
                    delegate: Rectangle {
                        required property var modelData
                        Layout.preferredWidth: window.s(22); Layout.preferredHeight: window.s(22); radius: window.s(7)
                        color: modelData
                        border.width: (cp.draft || cp.hex) === modelData ? 2 : 1
                        border.color: (cp.draft || cp.hex) === modelData ? window.text : window.alpha(window.text, 0.15)
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { cp.draft = modelData; cp.chosen(modelData); } }
                    }
                }
                Item { Layout.fillWidth: true }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: window.s(8)
                Rectangle {
                    Layout.preferredWidth: window.s(110); Layout.preferredHeight: window.s(32); radius: window.s(9)
                    color: window.alpha(window.surface1, 0.5)
                    border.width: 1; border.color: hexIn.activeFocus ? window.pink : window.alpha(window.text, 0.08)
                    TextInput {
                        id: hexIn
                        anchors.fill: parent; anchors.leftMargin: window.s(10); anchors.rightMargin: window.s(8)
                        verticalAlignment: TextInput.AlignVCenter
                        text: cp.toHex(cp.current).toUpperCase()
                        maximumLength: 7
                        selectByMouse: true
                        font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Bold
                        color: window.text
                        selectionColor: window.alpha(window.pink, 0.4)
                        onAccepted: {
                            let t = text.trim().toLowerCase();
                            if (!t.startsWith("#")) t = "#" + t;
                            if (/^#[0-9a-f]{6}$/.test(t)) { cp.draft = t; cp.load(); cp.chosen(t); }
                            else window.toast("Type a color like #FF8FB1", true);
                        }
                    }
                }
                Item { Layout.fillWidth: true }
                Btn { label: cp.resetLabel; enabled: cp.hex !== "" || cp.draft !== ""; onClicked: { cp.draft = ""; cp.chosen(""); } }
            }
        }
    }

    // a page on the Appearance screen: scrolls, and lays cards out in 2 columns when there's room
    component LookPage: Flickable {
        id: lp
        default property alias content: lpGrid.data
        property bool oneColumn: false
        contentWidth: width
        contentHeight: lpGrid.implicitHeight + window.s(8)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        GridLayout {
            id: lpGrid
            width: lp.width - window.s(8)
            columns: lp.oneColumn || lp.width < window.s(820) ? 1 : 2
            columnSpacing: window.s(14)
            rowSpacing: window.s(14)
        }
    }

    // one style in the Styles tab: a mini desktop preview, click to use it
    component StyleTile: Rectangle {
                                                    id: stile
                                                                                                        property var st: ({})
    property real tileW: 200
                                                    readonly property color acc: st.theme && st.theme.mode === "accent" ? st.theme.accent : window.pink
                                                    readonly property color barC: st.bar && st.bar.mainColor ? st.bar.mainColor : window.base
                                                    readonly property bool busy: window.styleBusy === st.id
                                                    width: tileW
                                                    height: window.s(150)
                                                    radius: window.s(14)
                                                    color: stMa.containsMouse ? window.alpha(window.surface1, 0.55) : window.alpha(window.surface0, 0.45)
                                                    border.width: stile.st.active ? 2 : 1
    border.color: stile.st.active ? stile.acc : (stMa.containsMouse ? window.alpha(stile.acc, 0.6) : window.alpha(window.text, 0.06))
                                                    MouseArea { id: stMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (window.styleBusy === "") window.applyStyle(stile.st.id, stile.st.name) }

                                                    // mini desktop
                                                    Rectangle {
                                                        id: mini
                                                        x: window.s(8); y: window.s(8); width: parent.width - window.s(16); height: window.s(78)
                                                        radius: window.s(10); clip: true
                                                        gradient: Gradient {
                                                            GradientStop { position: 0; color: Qt.tint(window.crust, window.alpha(stile.acc, 0.25)) }
                                                            GradientStop { position: 1; color: window.crust }
                                                        }
                                                        Rectangle {   // bar
                                                            x: window.s(5); width: parent.width - window.s(10); height: window.s(9)
                                                            y: stile.st.bar && stile.st.bar.position === "bottom" ? parent.height - height - window.s(4) : window.s(4)
                                                            radius: window.s(3)
                                                            color: window.alpha(stile.barC, stile.st.bar && stile.st.bar.opacity ? stile.st.bar.opacity : 0.75)
                                                            Rectangle { anchors.centerIn: parent; width: window.s(16); height: window.s(4); radius: 2; color: stile.st.bar && stile.st.bar.accentColor ? stile.st.bar.accentColor : stile.acc }
                                                        }
                                                        Rectangle {   // a window
                                                            readonly property int g: stile.st.look ? Math.min(14, stile.st.look.gaps_out || 4) : 4
                                                            x: window.s(10) + g * 0.6; y: window.s(18) + g * 0.3
                                                            width: parent.width * 0.55; height: parent.height - window.s(32)
                                                            radius: stile.st.look ? Math.min(window.s(10), (stile.st.look.rounding || 0) * 0.5) : 2
                                                            color: window.alpha(window.base, stile.st.look && stile.st.look.blur ? 0.7 : 0.95)
                                                            border.width: Math.max(1, stile.st.look ? Math.min(2, stile.st.look.border_size || 1) : 1)
                                                            border.color: stile.acc
                                                        }
                                                        Rectangle {
                                                            x: parent.width * 0.62 + window.s(6); y: window.s(18)
                                                            width: parent.width * 0.33 - window.s(10); height: parent.height - window.s(32)
                                                            radius: stile.st.look ? Math.min(window.s(10), (stile.st.look.rounding || 0) * 0.5) : 2
                                                            color: window.alpha(window.base, 0.85)
                                                            border.width: 1; border.color: window.alpha(window.text, 0.12)
                                                        }
                                                        Rectangle {   // a desktop widget
                                                            readonly property var w: stile.st.widgets || ({})
                                                            x: parent.width * 0.64; y: parent.height - height - window.s(10)
                                                            width: parent.width * 0.28; height: window.s(18); radius: window.s(5)
                                                            color: window.alpha(window.base, (w.bg === undefined ? 55 : w.bg) / 100)
                                                            Rectangle { x: window.s(4); anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.45; height: window.s(4); radius: 2; color: parent.w.textColor || window.text }
                                                            Rectangle { anchors.right: parent.right; anchors.rightMargin: window.s(4); anchors.verticalCenter: parent.verticalCenter; width: window.s(6); height: width; radius: width / 2; color: parent.w.accentColor || stile.acc }
                                                        }
                                                        Image {   // the style's cursor
                                                            visible: stile.st.cursor && stile.st.cursor.kind === "sakura" && window.cursorSvg !== ""
                                                            x: parent.width * 0.5; y: parent.height * 0.45
                                                            width: window.s(16); height: width
                                                            source: visible ? window.cursorPreview(stile.st.cursor.base, stile.st.cursor.outline) : ""
                                                            sourceSize.width: 64; sourceSize.height: 64
                                                        }
                                                    }
                                                    ColumnLayout {
                                                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: mini.bottom
                                                        anchors.margins: window.s(9); anchors.topMargin: window.s(7)
                                                        spacing: window.s(1)
                                                        RowLayout {
                                                            Layout.fillWidth: true
                                                            spacing: window.s(6)
                                                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: stile.busy ? "Applying…" : (stile.st.active ? "✓ " : "") + stile.st.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: stile.busy ? stile.acc : window.text }
                                                            Text {
                                                                text: window.iUpload; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(13)
                                                                color: shMa.containsMouse ? stile.acc : window.overlay1
                                                                MouseArea { id: shMa; anchors.fill: parent; anchors.margins: -window.s(4); hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.exportStyle(stile.st.id, stile.st.name) }
                                                            }
                                                            Text {
                                                                visible: !stile.st.builtin
                                                                text: window.iDelete; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(13)
                                                                color: dlMa.containsMouse ? window.red : window.overlay1
                                                                MouseArea { id: dlMa; anchors.fill: parent; anchors.margins: -window.s(4); hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.deleteStyle(stile.st.id) }
                                                            }
                                                        }
                                                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: stile.st.description || ""; font.family: "JetBrains Mono"; font.pixelSize: window.s(9); color: window.subtext0 }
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
                visible: !window.setupMode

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
                                Image {
                                    anchors.centerIn: parent
                                    width: parent.width * 1.12; height: parent.height * 1.12
                                    source: "assets/sakura-logo.svg"
                                    sourceSize.width: width * 2; sourceSize.height: height * 2
                                    fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true
                                    SequentialAnimation on rotation {
                                        loops: Animation.Infinite
                                        NumberAnimation { to: 3; duration: 3200; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: -3; duration: 3200; easing.type: Easing.InOutSine }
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
                            spacing: window.s(2)
                            Repeater {
                                model: window.pages
                                delegate: ColumnLayout {
                                  id: navWrap
                                  required property var modelData
                                  required property int index
                                  Layout.fillWidth: true
                                  spacing: window.s(2)
                                  Text {
                                    visible: navWrap.modelData.group !== "" && (navWrap.index === 0 || window.pages[navWrap.index - 1].group !== navWrap.modelData.group)
                                    Layout.topMargin: window.s(2)
                                    Layout.leftMargin: window.s(14)
                                    text: navWrap.modelData.group
                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black
                                    font.letterSpacing: 1.2
                                    color: window.overlay0
                                  }
                                  Rectangle {
                                    id: nav
                                    readonly property var modelData: navWrap.modelData
                                    readonly property int index: navWrap.index
                                    readonly property bool active: window.tab === index
                                    readonly property string q: navSearch.text.trim().toLowerCase()
                                    readonly property bool match: q === "" || modelData.keys.indexOf(q) !== -1 || modelData.title.toLowerCase().indexOf(q) !== -1
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: window.s(32)
                                    radius: window.s(11)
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
                                            visible: nav.index === window.pSystem && (window.pending || window.rebuilding)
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
                        // HOME
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pHome
                            visible: active
                            sourceComponent: Component {
                            Flickable {
                                id: homeFlick
                                anchors.fill: parent
                                visible: window.tab === window.pHome
                                contentWidth: width
                                contentHeight: homeCol.implicitHeight
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                ColumnLayout {
                                    id: homeCol
                                    width: homeFlick.width - window.s(4)
                                    spacing: window.s(14)

                                    // ---- hero ----
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: window.s(172)
                                        radius: window.s(20)
                                        clip: true
                                        border.width: 1; border.color: window.alpha(window.pink, 0.25)
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: window.alpha(window.pink, 0.17) }
                                            GradientStop { position: 0.55; color: window.alpha(window.mauve, 0.06) }
                                            GradientStop { position: 1.0; color: window.alpha(window.surface0, 0.3) }
                                        }

                                        Image {
                                            anchors.right: parent.right; anchors.rightMargin: -window.s(40)
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: window.s(420); height: window.s(220)
                                            source: "assets/sakura-logo.svg"
                                            sourceSize.width: width; sourceSize.height: height
                                            fillMode: Image.PreserveAspectFit; opacity: 0.08
                                            SequentialAnimation on rotation {
                                                loops: Animation.Infinite
                                                NumberAnimation { to: 2; duration: 5000; easing.type: Easing.InOutSine }
                                                NumberAnimation { to: -2; duration: 5000; easing.type: Easing.InOutSine }
                                            }
                                        }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: window.s(24)
                                            spacing: window.s(22)

                                            Item {
                                                Layout.preferredWidth: window.s(112); Layout.preferredHeight: window.s(112)
                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    width: parent.width * 1.25; height: width; radius: width / 2
                                                    color: window.pink; opacity: 0.1
                                                    SequentialAnimation on scale {
                                                        loops: Animation.Infinite
                                                        NumberAnimation { to: 1.1; duration: 2200; easing.type: Easing.InOutSine }
                                                        NumberAnimation { to: 1.0; duration: 2200; easing.type: Easing.InOutSine }
                                                    }
                                                }
                                                Rectangle {
                                                    anchors.fill: parent
                                                    radius: width / 2
                                                    color: window.alpha(window.pink, 0.16)
                                                    border.width: 2; border.color: window.alpha(window.pink, 0.55)
                                                    Image {
                                                        anchors.centerIn: parent
                                                        width: parent.width * 1.45; height: parent.height * 1.45
                                                        source: "assets/sakura-logo.svg"
                                                        sourceSize.width: width * 2; sourceSize.height: height * 2
                                                        fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true
                                                        SequentialAnimation on rotation {
                                                            loops: Animation.Infinite
                                                            NumberAnimation { to: 4; duration: 3400; easing.type: Easing.InOutSine }
                                                            NumberAnimation { to: -4; duration: 3400; easing.type: Easing.InOutSine }
                                                        }
                                                    }
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                Layout.minimumWidth: 0
                                                spacing: window.s(3)
                                                RowLayout {
                                                    spacing: window.s(10)
                                                    Text { text: "Sakura"; font.family: "JetBrains Mono"; font.pixelSize: window.s(38); font.weight: Font.Black; color: window.text }
                                                    Rectangle {
                                                        Layout.alignment: Qt.AlignVCenter
                                                        implicitWidth: verT.implicitWidth + window.s(14); implicitHeight: window.s(22)
                                                        radius: height / 2
                                                        color: window.alpha(window.pink, 0.2)
                                                        Text { id: verT; anchors.centerIn: parent; text: "v" + (window.sys.sakura || "…"); font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: window.pink }
                                                    }
                                                }
                                                Text {
                                                    Layout.fillWidth: true; elide: Text.ElideRight
                                                    text: "NixOS " + (window.sys.nixos ? window.sys.nixos.split(" ")[0].split(".").slice(0, 2).join(".") : "…")
                                                          + "  ·  Hyprland " + (window.sys.hyprland || "…")
                                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(12); color: window.subtext0
                                                }
                                                Item { Layout.preferredHeight: window.s(6) }
                                                RowLayout {
                                                    spacing: window.s(9)
                                                    Avatar {
                                                        Layout.preferredWidth: window.s(28); Layout.preferredHeight: window.s(28)
                                                        url: window.avatarUrl
                                                        initial: (window.firstName || window.sys.user || "?").charAt(0)
                                                    }
                                                    Text {
                                                        text: window.greeting() + (window.firstName ? ", " + window.firstName : "")
                                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(15); font.weight: Font.Black; color: window.text
                                                    }
                                                }
                                                Text {
                                                    Layout.fillWidth: true; elide: Text.ElideRight
                                                    text: (window.profile.tagline ? window.profile.tagline + "  ·  " : "")
                                                          + "up " + window.upTime(window.sys.uptime)
                                                          + (window.sys.packages ? "  ·  " + window.sys.packages + " packages" : "")
                                                          + (window.sys.generation ? "  ·  version #" + window.sys.generation : "")
                                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.overlay1
                                                }
                                            }

                                            ColumnLayout {
                                                spacing: window.s(8)
                                                Btn { Layout.fillWidth: true; label: "Copy specs"; icon: window.iCopy; busy: specsCmd.running; onClicked: window.copySpecs() }
                                                Btn { Layout.fillWidth: true; label: "Edit profile"; icon: window.iEdit; tint: window.mauve; onClicked: window.tab = window.pProfile }
                                            }
                                        }
                                    }

                                    // ---- live ----
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: window.s(12)
                                        Gauge {
                                            label: "CPU"; icon: window.iCpu; tint: window.blue
                                            value: window.live.cpu / 100
                                            big: window.live.cpu + "%"
                                            sub: window.sys.threads ? (window.sys.threads + " threads") : ""
                                        }
                                        Gauge {
                                            label: "MEMORY"; icon: window.iRam; tint: window.mauve
                                            value: window.live.ramPct / 100
                                            big: window.live.ramGb + " GB"
                                            sub: window.sys.ramBytes ? ("of " + window.gb(window.sys.ramBytes) + " used") : ""
                                        }
                                        Gauge {
                                            readonly property int t: window.live.temp
                                            label: "TEMP"; icon: window.iTemp
                                            tint: t >= 80 ? window.red : (t >= 60 ? window.peach : window.teal)
                                            value: t / 100
                                            big: t > 0 ? (t + "°C") : "…"
                                            sub: t <= 0 ? "" : (t >= 80 ? "hot" : (t >= 60 ? "warm" : "cool"))
                                        }
                                        Gauge {
                                            readonly property var d: window.sys.disk || ({ total: 0, used: 0, free: 0 })
                                            label: "STORAGE"; icon: window.iDisk
                                            tint: (d.total > 0 && d.used / d.total > 0.9) ? window.red : window.green
                                            value: d.total > 0 ? d.used / d.total : 0
                                            big: d.total > 0 ? window.gb(d.free) : "…"
                                            sub: d.total > 0 ? ("free of " + window.gb(d.total)) : ""
                                        }
                                    }

                                    // ---- hardware & software ----
                                    Text {
                                        Layout.topMargin: window.s(4)
                                        text: "THIS COMPUTER"
                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; font.letterSpacing: 1.2
                                        color: window.overlay1
                                    }
                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 3
                                        columnSpacing: window.s(12)
                                        rowSpacing: window.s(12)

                                        Spec { label: "DEVICE"; icon: window.iLaptop; tint: window.pink; value: window.sys.device || "Unknown device"; sub: window.sys.host || "" }
                                        Spec {
                                            label: "PROCESSOR"; icon: window.iCpu; tint: window.blue
                                            value: window.sys.cpu || ""
                                            sub: window.sys.cores ? (window.sys.cores + " cores · " + window.sys.threads + " threads") : ""
                                        }
                                        Spec {
                                            readonly property var g: window.sys.gpus || []
                                            label: "GRAPHICS"; icon: window.iGpu; tint: window.mauve
                                            value: g.length ? g[0] : "Unknown"
                                            sub: g.length > 1 ? ("+ " + g.slice(1).join(", ")) : ""
                                        }
                                        Spec { label: "MEMORY"; icon: window.iRam; tint: window.teal; value: window.sys.ramBytes ? window.gb(window.sys.ramBytes) + " RAM" : ""; sub: "" }
                                        Spec {
                                            readonly property var d: window.sys.disk || ({})
                                            label: "STORAGE"; icon: window.iDisk; tint: window.green
                                            value: d.total ? window.gb(d.total) + " drive" : ""
                                            sub: d.total ? (window.gb(d.free) + " free") : ""
                                        }
                                        Spec {
                                            readonly property var sc: (window.sys.screens || [])
                                            label: "DISPLAY"; icon: window.iMonitor; tint: window.blue
                                            value: sc.length ? (sc[0].width + "×" + sc[0].height + " @ " + sc[0].refresh + "Hz") : ""
                                            sub: sc.length ? ("scale " + sc[0].scale + (sc.length > 1 ? "  ·  +" + (sc.length - 1) + " more" : "")) : ""
                                        }
                                        Spec {
                                            readonly property var b: (window.sys.batteries || [])[0]
                                            visible: b !== undefined
                                            label: "BATTERY"; icon: window.iBattery; tint: window.green
                                            value: b ? (b.percent + "%  ·  " + String(b.status || "").toLowerCase()) : ""
                                            sub: b ? ((b.health !== null ? b.health + "% health" : "")
                                                      + (b.cycles !== null ? "  ·  " + b.cycles + " cycles" : "")
                                                      + (b.limit !== null && b.limit < 100 ? "  ·  max " + b.limit + "%" : "")) : ""
                                        }
                                        Spec {
                                            label: "SYSTEM"; icon: window.iNix; tint: window.blue
                                            value: window.sys.nixos ? "NixOS " + window.sys.nixos.split(" ")[0].split(".").slice(0, 2).join(".") : ""
                                            sub: window.sys.kernel ? "kernel " + window.sys.kernel : ""
                                        }
                                        Spec {
                                            label: "DESKTOP"; icon: window.iLinux; tint: window.peach
                                            value: window.sys.hyprland ? "Hyprland " + window.sys.hyprland : "Hyprland"
                                            sub: window.sys.shell ? (window.sys.shell + " shell") : ""
                                        }
                                    }
                                }
                            }
                            }
                        }

                        // =====================================================
                        // PROFILE
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pProfile
                            visible: active
                            sourceComponent: Component {
                            RowLayout {
                                anchors.fill: parent
                                spacing: window.s(16)
                                visible: window.tab === window.pProfile

                                Flickable {
                                    id: pfLeftFlick
                                    Layout.preferredWidth: window.s(360)
                                    Layout.maximumWidth: window.s(360)
                                    Layout.fillHeight: true
                                    contentWidth: width
                                    contentHeight: pfLeft.implicitHeight
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                    ColumnLayout {
                                        id: pfLeft
                                        width: pfLeftFlick.width - window.s(4)
                                        spacing: window.s(14)

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Picture"
                                            icon: window.iImage
                                            subtitle: "Shows here, on Home, and on your lock screen."

                                            Avatar {
                                                Layout.alignment: Qt.AlignHCenter
                                                Layout.preferredWidth: window.s(128); Layout.preferredHeight: window.s(128)
                                                url: window.avatarUrl
                                                initial: (window.firstName || window.profile.user || "?").charAt(0)
                                            }
                                            Text {
                                                Layout.alignment: Qt.AlignHCenter
                                                text: window.profile.name || "…"
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(17); font.weight: Font.Black; color: window.text
                                            }
                                            Text {
                                                Layout.alignment: Qt.AlignHCenter
                                                text: "@" + (window.profile.user || "…") + "  ·  " + (window.profile.host || "…")
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0
                                            }

                                            Text {
                                                Layout.topMargin: window.s(6)
                                                visible: window.avatarChoices.length > 0
                                                text: "PICK ONE FROM YOUR PICTURES & DOWNLOADS"
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1
                                            }
                                            GridLayout {
                                                visible: window.avatarChoices.length > 0
                                                Layout.fillWidth: true
                                                columns: 5
                                                columnSpacing: window.s(8); rowSpacing: window.s(8)
                                                Repeater {
                                                    model: window.avatarChoices.slice(0, 15)
                                                    delegate: Rectangle {
                                                        id: pic
                                                        required property var modelData
                                                        Layout.preferredWidth: window.s(56); Layout.preferredHeight: window.s(56)
                                                        radius: window.s(12)
                                                        color: window.alpha(window.surface1, 0.5)
                                                        border.width: picMa.containsMouse ? 2 : 0
                                                        border.color: window.pink
                                                        clip: true
                                                        Image {
                                                            anchors.fill: parent; anchors.margins: parent.border.width
                                                            source: "file://" + pic.modelData
                                                            fillMode: Image.PreserveAspectCrop
                                                            sourceSize.width: 128; sourceSize.height: 128
                                                            asynchronous: true
                                                        }
                                                        MouseArea { id: picMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.setAvatar(pic.modelData) }
                                                    }
                                                }
                                            }
                                            Text {
                                                visible: window.avatarChoices.length === 0
                                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                                text: "Save a picture in Pictures or Downloads and it shows up here to pick."
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: window.s(8)
                                                Field { id: avatarPath; key: "avatarPath"; Layout.fillWidth: true; icon: window.iImage; placeholder: "…or paste an image path"; onAccepted: window.setAvatar(text) }
                                                Btn { label: "Use"; enabled: avatarPath.text.trim() !== ""; busy: avatarSetCmd.running; onClicked: window.setAvatar(avatarPath.text) }
                                            }
                                        }
                                    }
                                }

                                Flickable {
                                    id: pfRightFlick
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    contentWidth: width
                                    contentHeight: pfRight.implicitHeight
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                    ColumnLayout {
                                        id: pfRight
                                        width: pfRightFlick.width - window.s(4)
                                        spacing: window.s(14)

                                        Card {
                                            Layout.fillWidth: true
                                            title: "About you"
                                            icon: window.iUser
                                            tint: window.mauve
                                            Text { text: "Display name"; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext1 }
                                            Field { id: pfName; key: "pfName"; Component.onCompleted: { text = window.profile.name || ""; pfTagline.text = window.profile.tagline || ""; pfGithub.text = window.profile.github || ""; pfGitName.text = window.profile.gitName || ""; pfGitEmail.text = window.profile.gitEmail || ""; } Layout.fillWidth: true; placeholder: "What should Sakura call you?" }
                                            Text { text: "Tagline"; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext1 }
                                            Field { id: pfTagline; key: "pfTagline"; Layout.fillWidth: true; placeholder: "A short line about you (shows on Home)" }
                                            Text { text: "GitHub username"; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext1 }
                                            Field { id: pfGithub; key: "pfGithub"; Layout.fillWidth: true; icon: window.iGit; placeholder: "your GitHub username" }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Git identity"
                                            icon: window.iBranch
                                            tint: window.teal
                                            subtitle: "The name and email on your commits when you Save & push. GitHub's private noreply email works here."
                                            Field { id: pfGitName; key: "pfGitName"; Layout.fillWidth: true; icon: window.iUser; placeholder: "Name on your commits" }
                                            Field { id: pfGitEmail; key: "pfGitEmail"; Layout.fillWidth: true; icon: window.iMail; placeholder: "Email on your commits" }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Item { Layout.fillWidth: true }
                                            Btn { primary: true; label: "Save profile"; icon: window.iCheck; busy: profileSaveCmd.running; onClicked: window.saveProfile({ name: pfName.text, tagline: pfTagline.text, github: pfGithub.text, gitName: pfGitName.text, gitEmail: pfGitEmail.text }) }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Kept private"
                                            icon: window.iLock
                                            tint: window.blue
                                            Text {
                                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                                text: "Your profile lives in ~/.config/sakura on this computer only. It's outside your config folder, so it never ends up on GitHub.\nUsername: " + (window.profile.user || "…") + "   ·   Computer name: " + (window.profile.host || "…")
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0; lineHeight: 1.3
                                            }
                                        }
                                    }
                                }
                            }
                            }
                        }

                        // =====================================================
                        // APPEARANCE  (tabs: Styles · Colors · Windows · See-through · Cursor · Motion)
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pLook
                            visible: active
                            sourceComponent: Component {
                            ColumnLayout {
                                anchors.fill: parent
                                spacing: window.s(12)
                                visible: window.tab === window.pLook

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: window.s(6)
                                    Repeater {
                                        model: window.lookTabs
                                        delegate: Rectangle {
                                            id: ltab
                                            required property var modelData
                                            required property int index
                                            readonly property bool sel: window.lookTab === index
                                            Layout.preferredHeight: window.s(36)
                                            Layout.preferredWidth: ltRow.implicitWidth + window.s(26)
                                            radius: height / 2
                                            color: sel ? window.pink : (ltMa.containsMouse ? window.alpha(window.pink, 0.16) : window.alpha(window.surface0, 0.5))
                                            border.width: 1; border.color: sel ? window.pink : window.alpha(window.text, 0.06)
                                            Behavior on color { ColorAnimation { duration: 140 } }
                                            Row {
                                                id: ltRow
                                                anchors.centerIn: parent
                                                spacing: window.s(7)
                                                Text { anchors.verticalCenter: parent.verticalCenter; text: ltab.modelData.icon; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); color: ltab.sel ? window.crust : window.subtext0 }
                                                Text { anchors.verticalCenter: parent.verticalCenter; text: ltab.modelData.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: ltab.sel ? window.crust : window.text }
                                            }
                                            MouseArea { id: ltMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.lookTab = ltab.index }
                                        }
                                    }
                                    Item { Layout.fillWidth: true }
                                    Btn { label: "Reset all"; icon: window.iRestore; tint: window.red; confirm: true; confirmLabel: "Click again to reset"; onClicked: window.resetLook() }
                                }
                                Text {
                                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                                    text: (window.lookTabs[window.lookTab] || {}).hint || ""
                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0
                                }

                                StackLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    currentIndex: window.lookTab

                                    // ---------------- STYLES ----------------
                                    LookPage {
                                        id: stylesPage
                                        oneColumn: true
                                        Card {
                                            Layout.fillWidth: true
                                            title: "Sakura styles"
                                            icon: window.iPalette
                                            tint: window.pink
                                            subtitle: "Ready-made looks. Click one to use it."
                                            Flow {
                                                id: builtinFlow
                                                Layout.fillWidth: true
                                                spacing: window.s(10)
                                                readonly property int cols: Math.max(2, Math.floor((width + spacing) / (window.s(210) + spacing)))
                                                Repeater {
                                                    model: window.lookStyles.filter(x => x.builtin)
                                                    delegate: StyleTile {
                                                        required property var modelData
                                                        st: modelData
                                                        tileW: (builtinFlow.width - builtinFlow.spacing * (builtinFlow.cols - 1)) / builtinFlow.cols
                                                    }
                                                }
                                            }
                                        }
                                        Card {
                                            Layout.fillWidth: true
                                            title: "Your styles"
                                            icon: window.iPlus
                                            tint: window.mauve
                                            subtitle: "Set things up how you like on the other tabs, then save it here. Your saved styles show up below so you can switch back any time."
                                            Flow {
                                                id: mineFlow
                                                Layout.fillWidth: true
                                                spacing: window.s(10)
                                                readonly property int cols: Math.max(2, Math.floor((width + spacing) / (window.s(210) + spacing)))
                                                readonly property real tw: (width - spacing * (cols - 1)) / cols
                                                Repeater {
                                                    model: window.lookStyles.filter(x => !x.builtin)
                                                    delegate: StyleTile {
                                                        required property var modelData
                                                        st: modelData
                                                        tileW: mineFlow.tw
                                                    }
                                                }
                                                Rectangle {   // "save" tile, always last
                                                    width: mineFlow.tw; height: window.s(150); radius: window.s(14)
                                                    color: svMa.containsMouse || window.savingStyle ? window.alpha(window.pink, 0.1) : "transparent"
                                                    border.width: 2; border.color: window.alpha(window.pink, svMa.containsMouse || window.savingStyle ? 0.6 : 0.25)
                                                    MouseArea {
                                                        id: svMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                        enabled: !window.savingStyle
                                                        onClicked: { styleName.text = ""; window.savingStyle = true; styleName.input.forceActiveFocus(); }
                                                    }
                                                    ColumnLayout {
                                                        anchors.centerIn: parent
                                                        width: parent.width - window.s(20)
                                                        spacing: window.s(8)
                                                        Text { Layout.alignment: Qt.AlignHCenter; visible: !window.savingStyle; text: window.iPlus; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(28); color: window.pink }
                                                        Text { Layout.alignment: Qt.AlignHCenter; visible: !window.savingStyle; text: "Save my current look"; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                                                        Field { id: styleName; visible: window.savingStyle; Layout.fillWidth: true; placeholder: "Name it"; onAccepted: window.saveStyle(text) }
                                                        RowLayout {
                                                            visible: window.savingStyle
                                                            Layout.fillWidth: true
                                                            spacing: window.s(6)
                                                            Btn { Layout.fillWidth: true; primary: true; label: "Save"; onClicked: window.saveStyle(styleName.text) }
                                                            Btn { label: "Cancel"; onClicked: window.savingStyle = false }
                                                        }
                                                    }
                                                }
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: window.s(8)
                                                Btn { label: "Import a style"; icon: window.iUpload; onClicked: styleFile.open() }
                                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "The share icon on a style saves it to Downloads as a small file anyone can import."; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1 }
                                            }
                                        }
                                    }

                                    // ---------------- COLORS ----------------
                                    LookPage {
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Main color"
                                            icon: window.iPalette
                                            tint: window.pink
                                            subtitle: "The bar, popups, terminal and apps all get their colors from this."
                                            SettingRow {
                                                label: "Colors come from"
                                                Segmented {
                                                    options: [{ key: "wallpaper", label: "Wallpaper" }, { key: "accent", label: "My color" }]
                                                    current: window.theme.mode
                                                    onPicked: key => window.setTheme("mode", key)
                                                }
                                            }
                                            ColorPick {
                                                label: "My color"
                                                sub: window.theme.mode === "accent" ? "your whole desktop is built from it" : "pick one to stop following the wallpaper"
                                                hex: window.theme.mode === "accent" ? (window.theme.accent || "") : ""
                                                fallback: window.pink
                                                swatches: window.accentSwatches
                                                resetLabel: "Use wallpaper"
                                                onChosen: h => h === "" ? window.setTheme("mode", "wallpaper") : window.setTheme("accent", h)
                                            }
                                            Text { text: "COLOR MOOD"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1 }
                                            Flow {
                                                Layout.fillWidth: true
                                                spacing: window.s(7)
                                                Repeater {
                                                    model: window.styles
                                                    delegate: Rectangle {
                                                        id: sty
                                                        required property var modelData
                                                        readonly property bool on: window.theme.style === modelData.key
                                                        height: window.s(32); width: styT.implicitWidth + window.s(24); radius: height / 2
                                                        color: sty.on ? window.pink : (styMa.containsMouse ? window.alpha(window.pink, 0.2) : window.alpha(window.surface1, 0.55))
                                                        Text { id: styT; anchors.centerIn: parent; text: sty.modelData.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: sty.on ? window.crust : window.text }
                                                        MouseArea { id: styMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.setTheme("style", sty.modelData.key) }
                                                    }
                                                }
                                            }
                                            Btn {
                                                Layout.fillWidth: true
                                                label: "Change wallpaper"
                                                icon: window.iWall
                                                tint: window.mauve
                                                onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle wallpaper"])
                                            }
                                        }
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Top bar"
                                            icon: window.iBar
                                            tint: window.blue
                                            ColorPick {
                                                label: "Background"
                                                sub: "the bar itself"
                                                hex: window.bar.mainColor || ""
                                                fallback: window.base
                                                swatches: window.barMainSwatches
                                                onChosen: h => window.setUi("bar.mainColor", h)
                                            }
                                            ColorPick {
                                                label: "Highlight"
                                                sub: "active workspace, clock, dock dots"
                                                hex: window.bar.accentColor || ""
                                                fallback: window.blue
                                                swatches: window.barAccentSwatches
                                                onChosen: h => window.setUi("bar.accentColor", h)
                                            }
                                        }
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Desktop widgets"
                                            icon: window.iGrid
                                            tint: window.teal
                                            subtitle: "For every widget at once. You can still give one widget its own colors in edit mode (Super + Shift + W)."
                                            ColorPick {
                                                label: "Text"
                                                sub: "words and numbers"
                                                hex: window.widgetLook.textColor || ""
                                                fallback: window.text
                                                swatches: ["#ffffff", "#f4e8ee", "#cdd6f4", "#1e1e2e", "#000000", "#ff8fb1", "#89b4fa", "#a6e3a1"]
                                                onChosen: h => window.setWidgetLook("textColor", h)
                                            }
                                            ColorPick {
                                                label: "Highlight"
                                                sub: "progress bars, today, icons"
                                                hex: window.widgetLook.accentColor || ""
                                                fallback: window.pink
                                                swatches: window.barAccentSwatches
                                                onChosen: h => window.setWidgetLook("accentColor", h)
                                            }
                                            SettingRow {
                                                label: "Card background"
                                                Segmented {
                                                    tint: window.teal
                                                    options: window.widgetBgOptions
                                                    current: String(window.widgetLook.bg === undefined ? 55 : window.widgetLook.bg)
                                                    onPicked: key => window.setWidgetLook("bg", Number(key))
                                                }
                                            }
                                        }
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Window border"
                                            icon: window.iWindow
                                            tint: window.mauve
                                            ColorPick {
                                                label: "Focused window"
                                                sub: "the outline around the window you're using"
                                                hex: window.look.border_color || ""
                                                fallback: window.pink
                                                swatches: window.barAccentSwatches
                                                onChosen: h => window.setLook("border_color", h)
                                            }
                                            SettingRow { label: "Border width"; Stepper { value: window.look.border_size || 0; from: 0; to: 8; suffix: "px"; onMoved: v => window.setLook("border_size", v) } }
                                        }
                                    }

                                    // ---------------- WINDOWS ----------------
                                    LookPage {
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            Layout.columnSpan: 2
                                            title: "Window style"
                                            icon: window.iWindow
                                            tint: window.pink
                                            subtitle: "How windows open and resize. Switches right away, open windows too."
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: window.s(10)
                                                Repeater {
                                                    model: [
                                                        { key: "tiling", t: "Tiling", d: "Windows fill the screen and share it side by side. Sakura sizes them for you." },
                                                        { key: "free", t: "Free (like Windows)", d: "Windows float. Drag any edge to resize, they snap to edges. Super + double-click to maximize." }]
                                                    delegate: Rectangle {
                                                        id: wsTile
                                                        required property var modelData
                                                        readonly property bool sel: window.windowStyle === modelData.key
                                                        Layout.fillWidth: true
                                                        Layout.preferredHeight: window.s(128)
                                                        radius: window.s(14)
                                                        color: sel ? window.alpha(window.pink, 0.14) : (wsMa.containsMouse ? window.alpha(window.surface0, 0.8) : window.alpha(window.surface0, 0.45))
                                                        border.width: sel ? 2 : 1
                                                        border.color: sel ? window.pink : window.alpha(window.text, 0.06)
                                                        RowLayout {
                                                            anchors.fill: parent; anchors.margins: window.s(12)
                                                            spacing: window.s(12)
                                                            Rectangle {   // little picture of the layout
                                                                Layout.preferredWidth: window.s(96); Layout.preferredHeight: window.s(68)
                                                                radius: window.s(8)
                                                                color: window.alpha(window.crust, 0.7)
                                                                Rectangle { visible: wsTile.modelData.key === "tiling"; x: window.s(5); y: window.s(5); width: window.s(42); height: window.s(58); radius: window.s(4); color: window.alpha(window.pink, 0.55) }
                                                                Rectangle { visible: wsTile.modelData.key === "tiling"; x: window.s(50); y: window.s(5); width: window.s(41); height: window.s(27); radius: window.s(4); color: window.alpha(window.mauve, 0.5) }
                                                                Rectangle { visible: wsTile.modelData.key === "tiling"; x: window.s(50); y: window.s(36); width: window.s(41); height: window.s(27); radius: window.s(4); color: window.alpha(window.blue, 0.5) }
                                                                Rectangle { visible: wsTile.modelData.key === "free"; x: window.s(8); y: window.s(10); width: window.s(52); height: window.s(36); radius: window.s(4); color: window.alpha(window.mauve, 0.5) }
                                                                Rectangle { visible: wsTile.modelData.key === "free"; x: window.s(34); y: window.s(24); width: window.s(54); height: window.s(38); radius: window.s(4); color: window.alpha(window.pink, 0.6); border.width: 1; border.color: window.pink }
                                                            }
                                                            ColumnLayout {
                                                                Layout.fillWidth: true
                                                                spacing: window.s(4)
                                                                Text { text: (wsTile.sel ? "✓ " : "") + wsTile.modelData.t; font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text }
                                                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: wsTile.modelData.d; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                                                            }
                                                        }
                                                        MouseArea { id: wsMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!wsTile.sel) window.setWindowStyle(wsTile.modelData.key) }
                                                    }
                                                }
                                            }
                                            Text {
                                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                                text: "Both styles: Super + H minimizes (click the app in the dock to bring it back). Super + right-click a window for its menu."
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1
                                            }
                                        }
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Spacing & shape"
                                            icon: window.iWindow
                                            tint: window.blue
                                            SettingRow { label: "Gap between windows"; Stepper { value: window.look.gaps_in || 0; from: 0; to: 30; suffix: "px"; onMoved: v => window.setLook("gaps_in", v) } }
                                            SettingRow { label: "Gap to screen edge"; Stepper { value: window.look.gaps_out || 0; from: 0; to: 60; suffix: "px"; onMoved: v => window.setLook("gaps_out", v) } }
                                            SettingRow { label: "Border width"; Stepper { value: window.look.border_size || 0; from: 0; to: 8; suffix: "px"; onMoved: v => window.setLook("border_size", v) } }
                                            SettingRow { label: "Corner rounding"; sub: "0 is square"; Stepper { value: window.look.rounding || 0; from: 0; to: 30; suffix: "px"; onMoved: v => window.setLook("rounding", v) } }
                                        }
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Focus"
                                            icon: window.iSun
                                            tint: window.peach
                                            SettingRow { label: "Dim other windows"; sub: "Darken the windows you're not using"; Stepper { value: window.look.dim || 0; from: 0; to: 50; stepSize: 5; suffix: "%"; onMoved: v => window.setLook("dim", v) } }
                                            SettingRow { label: "Shadows"; sub: "A soft shadow under windows"; Toggle { checked: window.look.shadow === true; onToggled: on => window.setLook("shadow", on) } }
                                        }
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Size"
                                            icon: window.iResize
                                            tint: window.peach
                                            SettingRow {
                                                label: "Interface size"
                                                sub: "Bar, popups and this window. Takes a second to resize."
                                                Stepper {
                                                    value: Number(window.ui.uiScale || 1)
                                                    from: 0.6; to: 1.6; stepSize: 0.05
                                                    displayScale: 100; suffix: "%"
                                                    onMoved: v => window.setUi("uiScale", v)
                                                }
                                            }
                                        }
                                    }

                                    // ---------------- SEE-THROUGH ----------------
                                    LookPage {
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Top bar"
                                            icon: window.iBar
                                            tint: window.blue
                                            Rectangle {   // live preview over a fake wallpaper
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: window.s(54)
                                                radius: window.s(12); clip: true
                                                gradient: Gradient {
                                                    orientation: Gradient.Horizontal
                                                    GradientStop { position: 0; color: Qt.tint(window.crust, window.alpha(window.pink, 0.55)) }
                                                    GradientStop { position: 0.5; color: Qt.tint(window.crust, window.alpha(window.mauve, 0.45)) }
                                                    GradientStop { position: 1; color: Qt.tint(window.crust, window.alpha(window.blue, 0.5)) }
                                                }
                                                Rectangle {
                                                    x: window.s(10); y: window.s(10); width: parent.width - window.s(20); height: window.s(24); radius: window.s(8)
                                                    color: window.alpha(window.bar.mainColor || window.base, window.bar.opacity === undefined ? 0.75 : window.bar.opacity)
                                                    Row {
                                                        anchors.centerIn: parent; spacing: window.s(6)
                                                        Repeater { model: 5; delegate: Rectangle { required property int index; width: index === 1 ? window.s(18) : window.s(7); height: window.s(7); radius: height / 2; color: index === 1 ? (window.bar.accentColor || window.blue) : window.alpha(window.text, 0.5) } }
                                                    }
                                                }
                                            }
                                            SettingRow {
                                                label: "Bar opacity"
                                                sub: "Lower is more see-through"
                                                Stepper { value: window.bar.opacity === undefined ? 0.75 : window.bar.opacity; from: 0.3; to: 1; stepSize: 0.05; displayScale: 100; suffix: "%"; onMoved: v => window.setUi("bar.opacity", v) }
                                            }
                                        }
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Desktop widgets"
                                            icon: window.iGrid
                                            tint: window.teal
                                            SettingRow {
                                                label: "Card background"
                                                sub: "None shows only the text"
                                                Segmented {
                                                    tint: window.teal
                                                    options: window.widgetBgOptions
                                                    current: String(window.widgetLook.bg === undefined ? 55 : window.widgetLook.bg)
                                                    onPicked: key => window.setWidgetLook("bg", Number(key))
                                                }
                                            }
                                        }
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Windows"
                                            icon: window.iWindow
                                            tint: window.mauve
                                            SettingRow { label: "Window you're using"; sub: "Lower is more see-through"; Stepper { value: window.look.active_opacity || 100; from: 50; to: 100; stepSize: 5; suffix: "%"; onMoved: v => window.setLook("active_opacity", v) } }
                                            SettingRow { label: "Other windows"; sub: "Windows you're not using, lower is more see-through"; Stepper { value: window.look.inactive_opacity || 100; from: 50; to: 100; stepSize: 5; suffix: "%"; onMoved: v => window.setLook("inactive_opacity", v) } }
                                        }
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Blur"
                                            icon: window.iBlur
                                            tint: window.mauve
                                            subtitle: "Frosts whatever is behind see-through windows."
                                            SettingRow { label: "Blur behind windows"; Toggle { checked: window.look.blur === true; onToggled: on => window.setLook("blur", on) } }
                                            SettingRow { label: "Blur strength"; Stepper { enabled: window.look.blur === true; value: window.look.blur_size || 6; from: 1; to: 12; onMoved: v => window.setLook("blur_size", v) } }
                                        }
                                    }

                                    // ---------------- CURSOR ----------------
                                    LookPage {
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            Layout.columnSpan: 2
                                            title: "Cursor"
                                            icon: window.iMouse
                                            tint: window.pink
                                            subtitle: "Sakura's own cursor in any colors, any cursor theme you have, or import one (.zip / .tar.gz)."
    RowLayout {
                                                Layout.fillWidth: true
                                                spacing: window.s(12)
                                                Rectangle {
                                                    Layout.preferredWidth: window.s(56); Layout.preferredHeight: window.s(56); radius: window.s(14)
                                                    color: window.alpha(window.surface1, 0.6)
                                                    Image {
                                                        anchors.centerIn: parent
                                                        width: window.s(34); height: width
                                                        visible: window.cursor.kind === "sakura" || cursorTabs.current === "sakura"
                                                        source: window.cursorPreview(cursorFill.toHex(cursorFill.current), cursorLine.toHex(cursorLine.current))
                                                        sourceSize.width: 96; sourceSize.height: 96
                                                    }
                                                    Text {
                                                        anchors.centerIn: parent
                                                        visible: !(window.cursor.kind === "sakura" || cursorTabs.current === "sakura")
                                                        text: window.iMouse; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(24); color: window.text
                                                    }
                                                }
                                                ColumnLayout {
                                                    Layout.fillWidth: true; spacing: window.s(2)
                                                    Text { text: window.cursorBuilding ? "Making your cursor…" : (window.cursor.kind === "sakura" ? "Sakura cursor" : (window.cursor.name || "Default")); font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.cursorBuilding ? window.pink : window.text }
                                                    Text { text: "Size " + (window.cursor.size || 24); font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                                                }
                                                Stepper { value: window.cursor.size || 24; from: 16; to: 64; stepSize: 4; onMoved: v => window.setCursorSize(v) }
                                            }
                                            Segmented {
                                                id: cursorTabs
                                                property string current: window.cursor.kind === "sakura" ? "sakura" : "themes"
                                                tint: window.pink
                                                options: [{ key: "sakura", label: "Sakura cursor" }, { key: "themes", label: "Themes" }]
                                                onPicked: key => current = key
                                            }
                                            ColumnLayout {
                                                visible: cursorTabs.current === "sakura"
                                                Layout.fillWidth: true
                                                spacing: window.s(10)
                                                ColorPick {
                                                    id: cursorFill
                                                    label: "Fill"
                                                    sub: "the inside of the arrow"
                                                    hex: window.cursor.kind === "sakura" ? (window.cursor.base || "") : ""
                                                    fallback: window.cursor.base || "#ff8fb1"
                                                    swatches: ["#ff8fb1", "#f5c2e7", "#cba6f7", "#89b4fa", "#00f5d4", "#a6e3a1", "#f9e2af", "#ffffff", "#1e1e2e", "#000000"]
                                                    onChosen: h => window.setCursorColors(h || "#ff8fb1", cursorLine.toHex(cursorLine.current))
                                                }
                                                ColorPick {
                                                    id: cursorLine
                                                    label: "Outline"
                                                    sub: "the edge, keep it opposite to the fill"
                                                    hex: window.cursor.kind === "sakura" ? (window.cursor.outline || "") : ""
                                                    fallback: window.cursor.outline || "#ffffff"
                                                    swatches: ["#ffffff", "#000000", "#1e1e2e", "#ff8fb1", "#89b4fa", "#00f5d4"]
                                                    onChosen: h => window.setCursorColors(cursorFill.toHex(cursorFill.current), h || "#ffffff")
                                                }
                                                Btn {
                                                    visible: window.cursor.kind !== "sakura"
                                                    Layout.fillWidth: true; primary: true
                                                    label: window.cursorBuilding ? "Making it" : "Use the Sakura cursor"
                                                    busy: window.cursorBuilding
                                                    onClicked: window.setCursorColors(cursorFill.toHex(cursorFill.current), cursorLine.toHex(cursorLine.current))
                                                }
                                            }
                                            ColumnLayout {
                                                visible: cursorTabs.current === "themes"
                                                Layout.fillWidth: true
                                                spacing: window.s(6)
                                                Repeater {
                                                    model: window.cursorThemes
                                                    delegate: Rectangle {
                                                        id: ctRow
                                                        required property var modelData
                                                        readonly property bool sel: window.cursor.kind !== "sakura" && window.cursor.name === modelData.name
                                                        Layout.fillWidth: true
                                                        implicitHeight: window.s(38); radius: window.s(10)
                                                        color: sel ? window.alpha(window.pink, 0.14) : (ctMa.containsMouse ? window.alpha(window.surface1, 0.5) : window.alpha(window.surface0, 0.4))
                                                        border.width: 1; border.color: sel ? window.alpha(window.pink, 0.5) : window.alpha(window.text, 0.05)
                                                        MouseArea { id: ctMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.setCursorTheme(ctRow.modelData.name) }
                                                        RowLayout {
                                                            anchors.fill: parent; anchors.leftMargin: window.s(12); anchors.rightMargin: window.s(12)
                                                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: ctRow.modelData.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.text }
                                                            Text { visible: ctRow.modelData.mine; text: "imported"; font.family: "JetBrains Mono"; font.pixelSize: window.s(9); color: window.overlay1 }
                                                            Text {
                                                                visible: ctRow.modelData.mine && !ctRow.sel
                                                                text: window.iDelete; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(13)
                                                                color: crx.containsMouse ? window.red : window.overlay1
                                                                MouseArea { id: crx; anchors.fill: parent; anchors.margins: -window.s(5); hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.removeCursor(ctRow.modelData.name) }
                                                            }
                                                        }
                                                    }
                                                }
                                                Btn { Layout.fillWidth: true; label: "Import a cursor theme"; icon: window.iUpload; onClicked: cursorFile.open() }
                                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "Find cursor themes on sites like gnome-look.org (XCursor themes). Download the .zip or .tar.gz and import it here."; font.family: "JetBrains Mono"; font.pixelSize: window.s(9); color: window.overlay1 }
                                            }
                                        }
                                    }

                                    // ---------------- MOTION ----------------
                                    LookPage {
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Animations"
                                            icon: window.iMotion
                                            tint: window.teal
                                            SettingRow { label: "Animations"; sub: "Turn off for a snappier feel on slow computers"; Toggle { checked: window.look.animations !== false; onToggled: on => window.setLook("animations", on) } }
                                            SettingRow {
                                                label: "Speed"
                                                Segmented {
                                                    enabled: window.look.animations !== false
                                                    tint: window.teal
                                                    options: [{ key: "fast", label: "Fast" }, { key: "normal", label: "Normal" }, { key: "relaxed", label: "Relaxed" }]
                                                    current: window.look.anim_speed || "normal"
                                                    onPicked: key => window.setLook("anim_speed", key)
                                                }
                                            }
                                        }
                                        Card {
                                            Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                            title: "Sakura intro"
                                            icon: window.iRocket
                                            tint: window.pink
                                            SettingRow { label: "Play the intro"; sub: "The blossom animation when you log in (not when unlocking)"; Toggle { checked: window.ui.intro !== false; onToggled: on => window.setUi("intro", on) } }
                                        }
                                    }
                                }
                            }
                            }
                        }
                        // =====================================================
                        // BAR & DOCK
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pBar
                            visible: active
                            sourceComponent: Component {
                            ColumnLayout {
                                anchors.fill: parent
                                spacing: window.s(14)
                                visible: window.tab === window.pBar

                                // live preview: a tiny screen with your bar and dock
                                Rectangle {
                                    id: barPv
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: window.s(170)
                                    radius: window.s(16)
                                    clip: true
                                    border.width: 1; border.color: window.alpha(window.text, 0.06)
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: Qt.tint(window.crust, window.alpha(window.mauve, 0.28)) }
                                        GradientStop { position: 1; color: window.crust }
                                    }

                                    readonly property color pvMain: mainPick.draft !== "" ? mainPick.draft : (window.bar.mainColor ? window.bar.mainColor : window.base)
                                    readonly property color pvAccent: accentPick.draft !== "" ? accentPick.draft : (window.bar.accentColor ? window.bar.accentColor : window.blue)
                                    readonly property bool pvCustom: mainPick.draft !== "" || !!window.bar.mainColor
                                    readonly property color pvInk: !pvCustom ? window.text
                                        : ((0.2126 * pvMain.r + 0.7152 * pvMain.g + 0.0722 * pvMain.b) > 0.55 ? "#1a1a1a" : "#f2f2f2")
                                    readonly property real pvAlpha: window.bar.opacity === undefined ? 0.75 : window.bar.opacity
                                    readonly property bool pvBottom: window.bar.position === "bottom"
                                    readonly property bool dockOn: window.dockCfg.enabled !== false
                                    readonly property string dockSide: window.dockCfg.position || "bottom"

                                    // the bar
                                    Item {
                                        id: pvBar
                                        x: window.s(12); width: parent.width - window.s(24); height: window.s(26)
                                        y: barPv.pvBottom ? parent.height - height - window.s(10) : window.s(10)
                                        Behavior on y { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                                        Row {
                                            anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                                            spacing: window.s(5)
                                            Rectangle {
                                                height: window.s(26); width: wsRow.implicitWidth + window.s(12); radius: window.s(8)
                                                color: window.alpha(barPv.pvMain, barPv.pvAlpha)
                                                border.width: 1; border.color: window.alpha(barPv.pvInk, 0.08)
                                                Row {
                                                    id: wsRow
                                                    anchors.centerIn: parent
                                                    spacing: window.s(3)
                                                    Repeater {
                                                        model: Math.min(window.ui.workspaceCount || 8, 10)
                                                        delegate: Rectangle {
                                                            required property int index
                                                            width: window.s(16); height: window.s(16); radius: window.s(5)
                                                            color: index === 0 ? barPv.pvAccent : window.alpha(barPv.pvInk, 0.1)
                                                            Text { anchors.centerIn: parent; text: index + 1; font.family: "JetBrains Mono"; font.pixelSize: window.s(8); font.weight: Font.Black; color: index === 0 ? barPv.pvMain : barPv.pvInk }
                                                        }
                                                    }
                                                }
                                            }
                                            Pill { visible: window.bar.showMedia !== false; text: "♪ now playing"; fg: window.alpha(barPv.pvInk, 0.75) }
                                        }
                                        Row {
                                            anchors.centerIn: parent
                                            spacing: window.s(5)
                                            Pill {
                                                fg: barPv.pvAccent
                                                text: Qt.formatDateTime(previewClock.now, window.bar.clock24h ? (window.bar.clockSeconds === false ? "HH:mm" : "HH:mm:ss") : (window.bar.clockSeconds === false ? "h:mm AP" : "h:mm:ss AP"))
                                                      + ((window.bar.showCrypto !== false && (window.bar.coins === undefined ? 3 : window.bar.coins) > 0)
                                                         ? "  │  " + window.watchlist.slice(0, window.bar.coins === undefined ? 3 : window.bar.coins).map(c => window.coinSym(c)).join("  ")
                                                         : "")
                                            }
                                            Pill { visible: window.bar.showVpn !== false; text: "VPN"; fg: window.green }
                                        }
                                        Row {
                                            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                            spacing: window.s(5)
                                            Pill { text: "wifi  vol  bat"; fg: window.alpha(barPv.pvInk, 0.7) }
                                        }
                                        Timer { id: previewClock; property var now: new Date(); interval: 1000; running: window.tab === window.pBar; repeat: true; onTriggered: now = new Date() }
                                    }

                                    // the dock
                                    Rectangle {
                                        id: pvDock
                                        visible: barPv.dockOn
                                        readonly property bool vert: barPv.dockSide !== "bottom"
                                        readonly property bool shareEdge: barPv.dockSide === "bottom" && barPv.pvBottom
                                        width: vert ? window.s(23) : pvDockRow.implicitWidth + window.s(10)
                                        height: vert ? pvDockRow.implicitHeight + window.s(10) : window.s(23)
                                        radius: window.s(8)
                                        color: window.alpha(barPv.pvMain, barPv.pvAlpha)
                                        border.width: 1; border.color: window.alpha(barPv.pvInk, 0.08)
                                        opacity: window.dockCfg.mode === "always" ? 1 : 0.6
                                        x: barPv.dockSide === "left" ? window.s(10) : (barPv.dockSide === "right" ? parent.width - width - window.s(10) : (parent.width - width) / 2)
                                        y: vert ? ((barPv.pvBottom ? window.s(8) : window.s(44)) + (barPv.pvBottom ? parent.height - window.s(44) : parent.height - window.s(8)) - height) / 2
                                                : parent.height - height - window.s(10) - (shareEdge ? window.s(2) : 0)
                                        Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                                        Behavior on y { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                                        Grid {
                                            id: pvDockRow
                                            anchors.centerIn: parent
                                            spacing: window.s(4)
                                            rows: pvDock.vert ? 6 : 1
                                            columns: pvDock.vert ? 1 : 6
                                            Repeater {
                                                model: [window.pink, window.blue, window.green, window.peach, window.mauve, window.alpha(barPv.pvInk, 0.25)]
                                                delegate: Rectangle {
                                                    required property var modelData
                                                    required property int index
                                                    width: window.s(13); height: window.s(13); radius: window.s(4)
                                                    color: modelData
                                                    Rectangle {
                                                        visible: window.dockCfg.indicators !== false && index < 2
                                                        width: index === 0 ? window.s(8) : window.s(3); height: window.s(2); radius: 1
                                                        color: index === 0 ? barPv.pvAccent : barPv.pvInk
                                                        anchors.horizontalCenter: parent.horizontalCenter
                                                        anchors.top: parent.bottom; anchors.topMargin: window.s(1)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    Text {
                                        visible: barPv.dockOn && window.dockCfg.mode !== "always"
                                        anchors.horizontalCenter: pvDock.horizontalCenter
                                        y: pvDock.vert ? pvDock.y + pvDock.height + window.s(4) : pvDock.y - height - window.s(4)
                                        text: "shows on hover"
                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(9); font.weight: Font.Bold
                                        color: window.alpha(window.text, 0.5)
                                    }
                                }

                                Flickable {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    contentWidth: width
                                    contentHeight: barCols.implicitHeight
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                    RowLayout {
                                        id: barCols
                                        width: parent.width - window.s(10)
                                        spacing: window.s(16)

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignTop
                                            spacing: window.s(14)
                                            Card {
                                                Layout.fillWidth: true
                                                title: "Colors"
                                                icon: window.iPalette
                                                subtitle: "For the bar and the dock. Text color is picked for you so it stays readable."
                                                ColorPick {
                                                    id: mainPick
                                                    objectName: "mainPick"
                                                    label: "Main color"
                                                    sub: "the background"
                                                    hex: window.bar.mainColor || ""
                                                    fallback: window.base
                                                    swatches: window.barMainSwatches
                                                    onChosen: h => window.setUi("bar.mainColor", h)
                                                }
                                                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: window.alpha(window.text, 0.06) }
                                                ColorPick {
                                                    id: accentPick
                                                    label: "Accent color"
                                                    sub: "active workspace, clock, dock highlights"
                                                    hex: window.bar.accentColor || ""
                                                    fallback: window.blue
                                                    swatches: window.barAccentSwatches
                                                    onChosen: h => window.setUi("bar.accentColor", h)
                                                }
                                                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: window.alpha(window.text, 0.06) }
                                                SettingRow {
                                                    label: "Opacity"
                                                    sub: "100% is fully solid"
                                                    Stepper { value: window.bar.opacity === undefined ? 0.75 : window.bar.opacity; from: 0.3; to: 1; stepSize: 0.05; displayScale: 100; suffix: "%"; onMoved: v => window.setUi("bar.opacity", v) }
                                                }
                                            }
                                            Card {
                                                Layout.fillWidth: true
                                                title: "Show in the bar"
                                                icon: window.iBar
                                                SettingRow { label: "Music player"; sub: "Only shows while something is playing"; Toggle { checked: window.bar.showMedia !== false; onToggled: on => window.setUi("bar.showMedia", on) } }
                                                SettingRow { label: "Crypto ticker"; sub: "Next to the clock"; Toggle { checked: window.bar.showCrypto !== false; onToggled: on => window.setUi("bar.showCrypto", on) } }
                                                SettingRow { label: "VPN button"; Toggle { checked: window.bar.showVpn !== false; onToggled: on => window.setUi("bar.showVpn", on) } }
                                            }
                                            Card {
                                                Layout.fillWidth: true
                                                title: "Clock"
                                                icon: window.iClock
                                                tint: window.blue
                                                SettingRow { label: "24-hour time"; sub: "14:30 instead of 2:30 PM"; Toggle { checked: window.bar.clock24h === true; onToggled: on => window.setUi("bar.clock24h", on) } }
                                                SettingRow { label: "Show seconds"; Toggle { checked: window.bar.clockSeconds !== false; onToggled: on => window.setUi("bar.clockSeconds", on) } }
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.preferredWidth: window.s(420)
                                            Layout.maximumWidth: window.s(420)
                                            Layout.fillWidth: false
                                            Layout.alignment: Qt.AlignTop
                                            spacing: window.s(14)
                                            Card {
                                                Layout.fillWidth: true
                                                title: "Position"
                                                icon: window.iResize
                                                tint: window.blue
                                                SettingRow {
                                                    label: "Bar sits at the"
                                                    Segmented {
                                                        options: [{ key: "top", label: "Top" }, { key: "bottom", label: "Bottom" }]
                                                        current: window.bar.position || "top"
                                                        tint: window.blue
                                                        onPicked: k => window.setUi("bar.position", k)
                                                    }
                                                }
                                            }
                                            Card {
                                                Layout.fillWidth: true
                                                title: "Dock"
                                                icon: window.iApps
                                                tint: window.mauve
                                                subtitle: "Your most-used apps plus anything open. Click to open an app or jump to it, right-click for more. The grid button opens Search."
                                                SettingRow { label: "Show the dock"; Toggle { checked: window.dockCfg.enabled !== false; onToggled: on => window.setUi("dock.enabled", on) } }
                                                SettingRow {
                                                    label: "Show it"
                                                    sub: window.dockCfg.mode === "always" ? "Stays up, floating over your windows" : "Slides in when the mouse touches the edge"
                                                    Segmented {
                                                        enabled: window.dockCfg.enabled !== false
                                                        options: [{ key: "hover", label: "On hover" }, { key: "always", label: "Always" }]
                                                        current: window.dockCfg.mode || "hover"
                                                        tint: window.mauve
                                                        onPicked: k => window.setUi("dock.mode", k)
                                                    }
                                                }
                                                SettingRow {
                                                    label: "Side"
                                                    Segmented {
                                                        enabled: window.dockCfg.enabled !== false
                                                        options: [{ key: "left", label: "Left" }, { key: "bottom", label: "Bottom" }, { key: "right", label: "Right" }]
                                                        current: window.dockCfg.position || "bottom"
                                                        tint: window.mauve
                                                        onPicked: k => window.setUi("dock.position", k)
                                                    }
                                                }
                                                SettingRow { label: "Mark open apps"; sub: "A dot per window, a bar for the one in front"; Toggle { enabled: window.dockCfg.enabled !== false; checked: window.dockCfg.indicators !== false; onToggled: on => window.setUi("dock.indicators", on) } }
                                                SettingRow { label: "Apps shown"; sub: "Most used first"; Stepper { enabled: window.dockCfg.enabled !== false; value: window.dockCfg.count || 6; from: 3; to: 12; onMoved: v => window.setUi("dock.count", v) } }
                                                Text {
                                                    visible: window.dockCfg.enabled !== false && window.dockCfg.mode !== "always" && (window.dockCfg.position || "bottom") === "bottom" && window.bar.position === "bottom"
                                                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                                                    text: "With the bar at the bottom too, the dock covers the middle of the bar while it's showing."
                                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.peach
                                                }
                                                Btn {
                                                    Layout.fillWidth: true
                                                    label: "Forget most-used apps"
                                                    confirm: true; confirmLabel: "Click again to forget"
                                                    onClicked: window.enqueue(["sakura", "dock", "forget", "all"], (code) => { if (code === 0) window.toast("The dock will learn your apps again"); })
                                                }
                                            }
                                            Card {
                                                Layout.fillWidth: true
                                                title: "Desktop widgets"
                                                icon: window.iGrid
                                                tint: window.pink
                                                subtitle: "Clock, now playing, lyrics, weather, calendar, system stats and notes on your wallpaper. Press Super + Shift + W anywhere to move, resize, add or remove them."
                                                SettingRow {
                                                    label: "Show widgets"
                                                    Toggle { checked: window.ui.widgetsOn !== false; onToggled: on => { let u = Object.assign({}, window.ui); u.widgetsOn = on; window.ui = u; window.enqueue(["sakura", "widgets", "show", on ? "on" : "off"], null); } }
                                                }
                                                Btn {
                                                    Layout.fillWidth: true; primary: true
                                                    label: "Edit widgets on screen"
                                                    icon: window.iGrid
                                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh close; sleep 0.3; sakura widgets edit on"])
                                                }
                                                Btn {
                                                    Layout.fillWidth: true
                                                    label: "Reset to the default widgets"
                                                    confirm: true; confirmLabel: "Click again to reset"
                                                    onClicked: window.enqueue(["sakura", "widgets", "reset"], (c) => { if (c === 0) window.toast("Widgets reset"); })
                                                }
                                            }
                                            Card {
                                                Layout.fillWidth: true
                                                title: "Workspaces"
                                                icon: window.iGrid
                                                tint: window.mauve
                                                SettingRow { label: "How many"; sub: "Buttons on the left of your bar"; Stepper { value: window.ui.workspaceCount || 8; from: 1; to: 10; onMoved: v => window.setUi("workspaceCount", v) } }
                                            }
                                            Card {
                                                Layout.fillWidth: true
                                                title: "Crypto in the bar"
                                                icon: window.iChart
                                                tint: window.peach
                                                SettingRow {
                                                    label: "Coins shown"
                                                    sub: "The first ones in your watchlist"
                                                    Stepper { enabled: window.bar.showCrypto !== false; value: window.bar.coins === undefined ? 3 : window.bar.coins; from: 0; to: 6; onMoved: v => window.setUi("bar.coins", v) }
                                                }
                                                Btn { Layout.fillWidth: true; label: "Pick which coins"; icon: window.iChart; tint: window.peach; onClicked: window.tab = window.pMarkets }
                                            }
                                        }
                                    }
                                }
                            }
                            }
                        }

                        // =====================================================
                        // MARKETS
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pMarkets
                            visible: active
                            sourceComponent: Component {
                            RowLayout {
                                anchors.fill: parent
                                spacing: window.s(16)
                                visible: window.tab === window.pMarkets

                                // ---- watchlist ----
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    spacing: window.s(12)

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: window.s(10)
                                        Field {
                                            id: coinSearch
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: window.s(44)
                                            icon: window.iSearch
                                            placeholder: "Add a coin… (monero, pepe, chainlink)"
                                            onAccepted: window.searchCoins(text)
                                            onTextChanged: if (text.trim() === "") window.coinResults = []
                                        }
                                        Btn {
                                            Layout.preferredHeight: window.s(44)
                                            primary: true
                                            label: window.coinResults.length ? "Done" : "Search"
                                            busy: window.coinSearching
                                            enabled: coinSearch.text.trim() !== "" || window.coinResults.length > 0
                                            onClicked: { if (window.coinResults.length) { window.coinResults = []; coinSearch.text = ""; } else window.searchCoins(coinSearch.text); }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: window.s(16)
                                        color: window.alpha(window.surface0, 0.3)
                                        border.width: 1; border.color: window.alpha(window.text, 0.05)

                                        // search results
                                        ListView {
                                            id: coinResultsList
                                            anchors.fill: parent; anchors.margins: window.s(8)
                                            visible: window.coinResults.length > 0
                                            clip: true; spacing: window.s(3)
                                            model: window.coinResults
                                            boundsBehavior: Flickable.StopAtBounds
                                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                                            delegate: Rectangle {
                                                id: cr
                                                required property var modelData
                                                readonly property bool have: window.watchlist.indexOf(modelData.id) !== -1
                                                width: coinResultsList.width - window.s(8); height: window.s(54); radius: window.s(11)
                                                color: crMa.containsMouse ? window.alpha(window.surface1, 0.4) : "transparent"
                                                MouseArea { id: crMa; anchors.fill: parent; hoverEnabled: true }
                                                RowLayout {
                                                    anchors.fill: parent; anchors.leftMargin: window.s(12); anchors.rightMargin: window.s(10)
                                                    spacing: window.s(12)
                                                    Avatar { Layout.preferredWidth: window.s(30); Layout.preferredHeight: window.s(30); url: cr.modelData.thumb || ""; initial: cr.modelData.symbol.charAt(0); ring: window.peach }
                                                    ColumnLayout {
                                                        Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.maximumWidth: 100000; spacing: 0
                                                        Text { text: cr.modelData.symbol + "  " + cr.modelData.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                                                        Text { text: cr.modelData.rank ? ("rank #" + cr.modelData.rank) : "unranked"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                                                    }
                                                    Btn {
                                                        label: cr.have ? "Added" : "Add"; icon: cr.have ? window.iCheck : window.iPlus
                                                        primary: !cr.have; tint: cr.have ? window.green : window.pink
                                                        enabled: !cr.have
                                                        onClicked: window.coinAction(["add", cr.modelData.id], "Added " + cr.modelData.symbol)
                                                    }
                                                }
                                            }
                                        }

                                        // watchlist
                                        ListView {
                                            id: watchList
                                            anchors.fill: parent; anchors.margins: window.s(8)
                                            visible: window.coinResults.length === 0
                                            clip: true; spacing: window.s(3)
                                            model: window.watchlist
                                            boundsBehavior: Flickable.StopAtBounds
                                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                                            header: Item {
                                                width: watchList.width; height: window.s(30)
                                                Text {
                                                    anchors.left: parent.left; anchors.leftMargin: window.s(12); anchors.verticalCenter: parent.verticalCenter
                                                    text: "YOUR WATCHLIST (" + window.watchlist.length + ")  ·  top " + (window.bar.coins === undefined ? 3 : window.bar.coins) + " show in the bar"
                                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1
                                                }
                                            }
                                            delegate: Rectangle {
                                                id: wc
                                                required property var modelData
                                                required property int index
                                                readonly property var d: window.coinData[modelData] || null
                                                readonly property bool inBar: window.bar.showCrypto !== false && index < (window.bar.coins === undefined ? 3 : window.bar.coins)
                                                readonly property bool up: wc.d ? Number(wc.d.ch24h) >= 0 : true
                                                width: watchList.width - window.s(8); height: window.s(56); radius: window.s(11)
                                                color: wcMa.containsMouse ? window.alpha(window.surface1, 0.4) : "transparent"
                                                MouseArea { id: wcMa; anchors.fill: parent; hoverEnabled: true }
                                                RowLayout {
                                                    anchors.fill: parent; anchors.leftMargin: window.s(12); anchors.rightMargin: window.s(8)
                                                    spacing: window.s(12)
                                                    Avatar { Layout.preferredWidth: window.s(30); Layout.preferredHeight: window.s(30); url: wc.d ? (wc.d.image || "") : ""; initial: window.coinSym(wc.modelData).charAt(0); ring: wc.inBar ? window.pink : window.overlay0 }
                                                    ColumnLayout {
                                                        Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.maximumWidth: 100000; spacing: 0
                                                        RowLayout {
                                                            spacing: window.s(7)
                                                            Text { text: window.coinSym(wc.modelData); font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text }
                                                            Rectangle {
                                                                visible: wc.inBar
                                                                implicitWidth: inBarT.implicitWidth + window.s(10); implicitHeight: window.s(17); radius: height / 2
                                                                color: window.alpha(window.pink, 0.2)
                                                                Text { id: inBarT; anchors.centerIn: parent; text: "in bar"; font.family: "JetBrains Mono"; font.pixelSize: window.s(9); font.weight: Font.Black; color: window.pink }
                                                            }
                                                        }
                                                        Text { text: wc.d ? wc.d.name : wc.modelData; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                                                    }
                                                    ColumnLayout {
                                                        Layout.fillWidth: false
                                                        Layout.preferredWidth: window.s(120)
                                                        spacing: 0
                                                        Text { Layout.alignment: Qt.AlignRight; text: wc.d ? window.money(wc.d.price, wc.d.sym) : "…"; font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text }
                                                        Text { Layout.alignment: Qt.AlignRight; visible: wc.d !== null; text: wc.d ? ((wc.up ? "▲ " : "▼ ") + Math.abs(Number(wc.d.ch24h)).toFixed(2) + "%") : ""; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Bold; color: wc.up ? window.green : window.red }
                                                    }
                                                    Item { Layout.preferredWidth: window.s(4) }
                                                    Btn { icon: window.iUp; tint: window.overlay1; implicitWidth: window.s(32); enabled: wc.index > 0; onClicked: window.coinAction(["move", wc.modelData, "up"], "") }
                                                    Btn { icon: window.iDownA; tint: window.overlay1; implicitWidth: window.s(32); enabled: wc.index < window.watchlist.length - 1; onClicked: window.coinAction(["move", wc.modelData, "down"], "") }
                                                    Btn { icon: window.iClose; tint: window.red; implicitWidth: window.s(32); confirm: true; confirmLabel: "?"; onClicked: window.coinAction(["remove", wc.modelData], "Removed " + window.coinSym(wc.modelData)) }
                                                }
                                            }
                                        }
                                    }
                                }

                                // ---- settings + alerts ----
                                Flickable {
                                    id: mkFlick
                                    Layout.preferredWidth: window.s(360)
                                    Layout.maximumWidth: window.s(360)
                                    Layout.fillHeight: true
                                    contentWidth: width
                                    contentHeight: mkCol.implicitHeight
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                    ColumnLayout {
                                        id: mkCol
                                        width: mkFlick.width - window.s(4)
                                        spacing: window.s(14)

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Currency"
                                            icon: window.iChart
                                            tint: window.green
                                            Flow {
                                                Layout.fillWidth: true
                                                spacing: window.s(6)
                                                Repeater {
                                                    model: window.currencies
                                                    delegate: Rectangle {
                                                        id: cu
                                                        required property var modelData
                                                        readonly property bool on: (window.markets.currency || "usd") === modelData.key
                                                        height: window.s(30); width: cuT.implicitWidth + window.s(20); radius: height / 2
                                                        color: cu.on ? window.green : (cuMa.containsMouse ? window.alpha(window.green, 0.2) : window.alpha(window.surface1, 0.55))
                                                        Text { id: cuT; anchors.centerIn: parent; text: cu.modelData.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: cu.on ? window.crust : window.text }
                                                        MouseArea { id: cuMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.setCurrency(cu.modelData.key) }
                                                    }
                                                }
                                            }
                                            SettingRow {
                                                label: "Coins in the bar"
                                                Stepper { enabled: window.bar.showCrypto !== false; value: window.bar.coins === undefined ? 3 : window.bar.coins; from: 0; to: 6; onMoved: v => window.setUi("bar.coins", v) }
                                            }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Price alerts"
                                            icon: window.iBell
                                            tint: window.yellow
                                            subtitle: "A notification pops up when it happens. Checked every minute while your bar is running."

                                            Repeater {
                                                model: window.markets.alerts || []
                                                delegate: RowLayout {
                                                    id: al
                                                    required property var modelData
                                                    Layout.fillWidth: true
                                                    spacing: window.s(10)
                                                    Text { text: window.iBell; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(16); color: window.yellow }
                                                    Text {
                                                        Layout.fillWidth: true; elide: Text.ElideRight
                                                        text: window.coinSym(al.modelData.coin) + (al.modelData.type === "above" ? " goes above " : al.modelData.type === "below" ? " drops below " : " moves ")
                                                              + (al.modelData.type === "move" ? (al.modelData.value + "% in an hour") : window.money(al.modelData.value, (window.coinData[al.modelData.coin] || {}).sym))
                                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.text
                                                    }
                                                    Btn { icon: window.iDelete; tint: window.red; implicitWidth: window.s(32); onClicked: window.removeAlert(al.modelData.id) }
                                                }
                                            }
                                            Rectangle { visible: (window.markets.alerts || []).length > 0; Layout.fillWidth: true; height: 1; color: window.alpha(window.text, 0.06) }

                                            Text { text: "NEW ALERT"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1 }
                                            Flow {
                                                Layout.fillWidth: true
                                                spacing: window.s(5)
                                                Repeater {
                                                    model: window.watchlist
                                                    delegate: Rectangle {
                                                        id: ac
                                                        required property var modelData
                                                        readonly property bool on: window.alertCoin === modelData
                                                        height: window.s(26); width: acT.implicitWidth + window.s(16); radius: height / 2
                                                        color: ac.on ? window.yellow : (acMa.containsMouse ? window.alpha(window.yellow, 0.2) : window.alpha(window.surface1, 0.55))
                                                        Text { id: acT; anchors.centerIn: parent; text: window.coinSym(ac.modelData); font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: ac.on ? window.crust : window.text }
                                                        MouseArea { id: acMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.alertCoin = ac.modelData }
                                                    }
                                                }
                                            }
                                            Segmented {
                                                tint: window.yellow
                                                options: [{ key: "above", label: "Goes above" }, { key: "below", label: "Drops below" }, { key: "move", label: "Moves %" }]
                                                current: window.alertType
                                                onPicked: key => window.alertType = key
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: window.s(8)
                                                Field {
                                                    id: alertValue; key: "alertValue"
                                                    Layout.fillWidth: true
                                                    placeholder: window.alertType === "move" ? "Percent, like 5" : ("Price, now " + ((window.coinData[window.alertCoin] || null) ? window.money(window.coinData[window.alertCoin].price, window.coinData[window.alertCoin].sym) : "…"))
                                                    onAccepted: window.addAlert(text)
                                                }
                                                Btn { primary: true; tint: window.yellow; label: "Add"; icon: window.iBell; enabled: alertValue.text.trim() !== ""; onClicked: window.addAlert(alertValue.text) }
                                            }
                                        }
                                    }
                                }
                            }
                            }
                        }

                        // =====================================================
                        // KEYBOARD & INPUT
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pKeyboard
                            visible: active
                            sourceComponent: Component {
                            RowLayout {
                                anchors.fill: parent
                                spacing: window.s(16)
                                visible: window.tab === window.pKeyboard

                                // ---- shortcuts ----
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    spacing: window.s(12)

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: window.s(10)
                                        Field {
                                            id: keysSearch
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: window.s(44)
                                            icon: window.iSearch
                                            placeholder: "Find a shortcut…"
                                            onTextChanged: window.keysQuery = text
                                        }
                                        Btn { Layout.preferredHeight: window.s(44); primary: true; label: "Add shortcut"; icon: window.iPlus; onClicked: window.startKeyEdit(null) }
                                    }

                                    // editor (add or change)
                                    Rectangle {
                                        visible: window.keyEdit !== null
                                        Layout.fillWidth: true
                                        implicitHeight: kedCol.implicitHeight + window.s(30)
                                        radius: window.s(16)
                                        color: window.alpha(window.pink, 0.08)
                                        border.width: 1; border.color: window.alpha(window.pink, 0.35)
                                        ColumnLayout {
                                            id: kedCol
                                            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                            anchors.margins: window.s(15)
                                            spacing: window.s(10)
                                            Text {
                                                text: window.keyEdit && window.keyEdit.mode === "set" ? ("New keys for \"" + window.keyEdit.label + "\"") : "New shortcut"
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: window.s(6)
                                                Repeater {
                                                    model: ["SUPER", "CTRL", "ALT", "SHIFT"]
                                                    delegate: Rectangle {
                                                        id: mk
                                                        required property var modelData
                                                        readonly property bool on: window.keyEdit !== null && window.keyEdit.mods.indexOf(modelData) !== -1
                                                        implicitWidth: mkT.implicitWidth + window.s(22); implicitHeight: window.s(34); radius: window.s(10)
                                                        color: mk.on ? window.pink : (mkMa.containsMouse ? window.alpha(window.pink, 0.2) : window.alpha(window.surface1, 0.6))
                                                        Text { id: mkT; anchors.centerIn: parent; text: mk.modelData === "SUPER" ? "Super" : mk.modelData.charAt(0) + mk.modelData.slice(1).toLowerCase(); font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: mk.on ? window.crust : window.text }
                                                        MouseArea { id: mkMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.toggleEditMod(mk.modelData) }
                                                    }
                                                }
                                                Text { text: "+"; font.family: "JetBrains Mono"; font.pixelSize: window.s(16); font.weight: Font.Black; color: window.overlay1 }
                                                Field {
                                                    id: kedKey
                                                    Layout.preferredWidth: window.s(150)
                                                    placeholder: "Key, like B"
                                                    text: window.keyEdit ? window.keyEdit.key : ""
                                                    onAccepted: kedSave.clicked()
                                                }
                                            }
                                            Field {
                                                id: kedCmd
                                                visible: window.keyEdit !== null && window.keyEdit.mode === "add"
                                                Layout.fillWidth: true
                                                placeholder: "What it opens: an app name or a command"
                                                onAccepted: kedSave.clicked()
                                            }
                                            Flow {
                                                visible: kedCmd.visible && window.appMatches(kedCmd.text, 6).length > 0
                                                Layout.fillWidth: true
                                                spacing: window.s(6)
                                                Repeater {
                                                    model: kedCmd.visible ? window.appMatches(kedCmd.text, 6) : []
                                                    delegate: Rectangle {
                                                        id: ksg
                                                        required property var modelData
                                                        height: window.s(28); width: ksgT.implicitWidth + window.s(18); radius: height / 2
                                                        color: ksgMa.containsMouse ? window.alpha(window.pink, 0.25) : window.alpha(window.surface1, 0.6)
                                                        Text { id: ksgT; anchors.centerIn: parent; text: ksg.modelData.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Bold; color: window.text }
                                                        MouseArea { id: ksgMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: kedCmd.text = ksg.modelData.cmd }
                                                    }
                                                }
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: window.s(8)
                                                Item { Layout.fillWidth: true }
                                                Btn { label: "Cancel"; tint: window.overlay1; onClicked: { window.keyEdit = null; kedCmd.text = ""; } }
                                                Btn { id: kedSave; primary: true; label: "Save"; icon: window.iCheck; onClicked: { window.saveKeyEdit(kedKey.text, kedCmd.text); kedCmd.text = ""; } }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: window.s(16)
                                        color: window.alpha(window.surface0, 0.3)
                                        border.width: 1; border.color: window.alpha(window.text, 0.05)

                                        ListView {
                                            id: keysView
                                            anchors.fill: parent; anchors.margins: window.s(8)
                                            clip: true; spacing: window.s(2)
                                            model: window.keysShown
                                            boundsBehavior: Flickable.StopAtBounds
                                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                                            section.property: "group"
                                            section.criteria: ViewSection.FullString
                                            section.delegate: Item {
                                                required property string section
                                                width: keysView.width; height: window.s(32)
                                                Text {
                                                    anchors.left: parent.left; anchors.leftMargin: window.s(12); anchors.bottom: parent.bottom; anchors.bottomMargin: window.s(6)
                                                    text: (section === "" ? "ADDED BY YOU" : section.toUpperCase())
                                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1
                                                }
                                            }
                                            delegate: Rectangle {
                                                id: kbr
                                                required property var modelData
                                                width: keysView.width - window.s(8); height: window.s(44); radius: window.s(10)
                                                color: kbrMa.containsMouse ? window.alpha(window.surface1, 0.4) : "transparent"
                                                opacity: kbr.modelData.off ? 0.5 : 1
                                                MouseArea { id: kbrMa; anchors.fill: parent; hoverEnabled: true }
                                                RowLayout {
                                                    anchors.fill: parent; anchors.leftMargin: window.s(12); anchors.rightMargin: window.s(8)
                                                    spacing: window.s(10)
                                                    Text {
                                                        Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.maximumWidth: 100000; elide: Text.ElideRight
                                                        text: kbr.modelData.label
                                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Bold; color: window.text
                                                    }
                                                    Rectangle {
                                                        visible: kbr.modelData.changed === true || kbr.modelData.custom === true || kbr.modelData.off === true
                                                        implicitWidth: ktag.implicitWidth + window.s(12); implicitHeight: window.s(18); radius: height / 2
                                                        color: window.alpha(kbr.modelData.off ? window.overlay1 : window.peach, 0.2)
                                                        Text { id: ktag; anchors.centerIn: parent; text: kbr.modelData.off ? "off" : (kbr.modelData.custom ? "yours" : "changed"); font.family: "JetBrains Mono"; font.pixelSize: window.s(9); font.weight: Font.Black; color: kbr.modelData.off ? window.subtext0 : window.peach }
                                                    }
                                                    Row {
                                                        spacing: window.s(4)
                                                        Repeater {
                                                            model: (kbr.modelData.mods === "" ? [] : kbr.modelData.mods.split(" ").map(m => m === "SUPER" ? "Super" : m.charAt(0) + m.slice(1).toLowerCase())).concat([kbr.modelData.keyLabel])
                                                            delegate: Rectangle {
                                                                id: kc
                                                                required property var modelData
                                                                height: window.s(24); width: Math.max(height, kcT.implicitWidth + window.s(14)); radius: window.s(7)
                                                                color: window.alpha(window.base, 0.8)
                                                                border.width: 1; border.color: window.alpha(window.text, 0.12)
                                                                Text { id: kcT; anchors.centerIn: parent; text: kc.modelData; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.subtext1 }
                                                            }
                                                        }
                                                    }
                                                    Btn { icon: window.iEdit; tint: window.overlay1; implicitWidth: window.s(32); enabled: !kbr.modelData.off; onClicked: window.startKeyEdit(kbr.modelData) }
                                                    Btn {
                                                        implicitWidth: window.s(32)
                                                        icon: kbr.modelData.custom ? window.iClose : (kbr.modelData.off || kbr.modelData.changed ? window.iRestore : window.iPower)
                                                        tint: kbr.modelData.custom || !(kbr.modelData.off || kbr.modelData.changed) ? window.red : window.green
                                                        onClicked: {
                                                            if (kbr.modelData.custom) window.keyAction(["remove", kbr.modelData.id], "Shortcut removed");
                                                            else if (kbr.modelData.off || kbr.modelData.changed) window.keyAction(["on", kbr.modelData.from || kbr.modelData.id], "Back to the original keys");
                                                            else window.keyAction(["off", kbr.modelData.id], "Shortcut turned off");
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                Flickable {
                                    id: kbRightFlick
                                    Layout.preferredWidth: window.s(400)
                                    Layout.maximumWidth: window.s(400)
                                    Layout.fillHeight: true
                                    contentWidth: width
                                    contentHeight: kbRight.implicitHeight
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                    ColumnLayout {
                                        id: kbRight
                                        width: kbRightFlick.width - window.s(4)
                                        spacing: window.s(14)

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Keyboard layouts"
                                            icon: window.iKeyboard
                                            tint: window.blue
                                            Flow {
                                                Layout.fillWidth: true
                                                spacing: window.s(6)
                                                Repeater {
                                                    model: window.layoutCodes
                                                    delegate: Rectangle {
                                                        id: lc
                                                        required property var modelData
                                                        height: window.s(32); width: lcRow.implicitWidth + window.s(20); radius: height / 2
                                                        color: window.alpha(window.blue, 0.18)
                                                        Row {
                                                            id: lcRow; anchors.centerIn: parent; spacing: window.s(8)
                                                            Text { text: lc.modelData.toUpperCase(); font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: window.blue; anchors.verticalCenter: parent.verticalCenter }
                                                            Text { text: window.layoutName(lc.modelData); font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.text; anchors.verticalCenter: parent.verticalCenter }
                                                            Text {
                                                                visible: window.layoutCodes.length > 1
                                                                text: "×"; font.family: "JetBrains Mono"; font.pixelSize: window.s(14); font.weight: Font.Black; color: lcx.containsMouse ? window.red : window.overlay1
                                                                anchors.verticalCenter: parent.verticalCenter
                                                                MouseArea { id: lcx; anchors.fill: parent; anchors.margins: -window.s(4); hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.removeLayout(lc.modelData) }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                            Field {
                                                Layout.fillWidth: true
                                                icon: window.iSearch
                                                placeholder: "Add a layout… (german, spanish)"
                                                text: window.layoutQuery
                                                onTextChanged: window.layoutQuery = text
                                            }
                                            Repeater {
                                                model: window.layoutQuery.trim().length < 2 ? [] : window.layoutsAll.filter(l => (l.name + " " + l.code).toLowerCase().indexOf(window.layoutQuery.trim().toLowerCase()) !== -1).slice(0, 5)
                                                delegate: Rectangle {
                                                    id: lr
                                                    required property var modelData
                                                    Layout.fillWidth: true; implicitHeight: window.s(34); radius: window.s(9)
                                                    color: lrMa.containsMouse ? window.alpha(window.blue, 0.15) : "transparent"
                                                    RowLayout {
                                                        anchors.fill: parent; anchors.leftMargin: window.s(10); anchors.rightMargin: window.s(10)
                                                        Text { text: lr.modelData.code.toUpperCase(); font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.blue; Layout.preferredWidth: window.s(36) }
                                                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: lr.modelData.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.text }
                                                        Text { text: window.iPlus; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); color: window.blue }
                                                    }
                                                    MouseArea { id: lrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.addLayout(lr.modelData.code) }
                                                }
                                            }
                                            SettingRow {
                                                visible: window.layoutCodes.length > 1
                                                label: "Switch with"
                                                Segmented {
                                                    tint: window.blue
                                                    options: [{ key: "alt_shift", label: "Alt+Shift" }, { key: "ctrl_shift", label: "Ctrl+Shift" }, { key: "caps", label: "Caps" }]
                                                    current: window.input["switch"]
                                                    onPicked: key => window.setInput("switch", key)
                                                }
                                            }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Language"
                                            icon: window.iGlobe
                                            tint: window.pink
                                            subtitle: "Apps and menus in your language (Sakura's own settings stay in English for now), and typing Japanese, Chinese, Korean or Vietnamese. These need Apply."

                                            Rectangle {
                                                visible: window.imeMissing.length > 0
                                                Layout.fillWidth: true
                                                implicitHeight: imeTip.implicitHeight + window.s(18); radius: window.s(10)
                                                color: window.alpha(window.peach, 0.12); border.width: 1; border.color: window.alpha(window.peach, 0.35)
                                                Text {
                                                    id: imeTip
                                                    anchors.fill: parent; anchors.margins: window.s(9)
                                                    wrapMode: Text.WordWrap
                                                    text: "The " + window.imeMissing.map(m => m.label.split(" ")[0]).join(" / ") + " keyboard layout only changes a few keys. To type actual "
                                                          + window.imeMissing.map(m => m.native).join(" / ") + " characters, turn it on below."
                                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.peach
                                                }
                                            }

                                            Text { text: "SYSTEM LANGUAGE"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1 }
                                            Flow {
                                                Layout.fillWidth: true
                                                spacing: window.s(6)
                                                Repeater {
                                                    model: window.localeList
                                                    delegate: Rectangle {
                                                        id: loc
                                                        required property var modelData
                                                        readonly property bool sel: String(window.language.locale || "en_US.UTF-8").indexOf(modelData[0]) === 0
                                                        height: window.s(30); width: locT.implicitWidth + window.s(20); radius: height / 2
                                                        color: sel ? window.alpha(window.pink, 0.22) : (locMa.containsMouse ? window.alpha(window.surface1, 0.6) : window.alpha(window.surface0, 0.5))
                                                        border.width: 1; border.color: sel ? window.alpha(window.pink, 0.6) : "transparent"
                                                        Text { id: locT; anchors.centerIn: parent; text: loc.modelData[1]; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: loc.sel ? Font.Black : Font.Normal; color: loc.sel ? window.pink : window.text }
                                                        MouseArea { id: locMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!loc.sel) window.setLocale(loc.modelData[0], loc.modelData[1]) }
                                                    }
                                                }
                                            }

                                            Text { Layout.topMargin: window.s(6); text: "TYPE IN"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1 }
                                            Repeater {
                                                model: window.imeList
                                                delegate: SettingRow {
                                                    required property var modelData
                                                    label: modelData.label + "  " + modelData.native
                                                    sub: (window.language.ime || []).indexOf(modelData.key) !== -1 ? "Switch to it with Ctrl + Space" : ""
                                                    Toggle { checked: (window.language.ime || []).indexOf(modelData.key) !== -1; onToggled: on => window.setIme(modelData.key, on) }
                                                }
                                            }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Typing"
                                            icon: window.iKeyboard
                                            tint: window.mauve
                                            SettingRow { label: "Repeat delay"; sub: "How long to hold a key before it repeats"; Stepper { value: window.input.repeat_delay || 600; from: 150; to: 1000; stepSize: 50; suffix: "ms"; onMoved: v => window.setInput("repeat_delay", v) } }
                                            SettingRow { label: "Repeat speed"; sub: "Letters per second while held"; Stepper { value: window.input.repeat_rate || 25; from: 10; to: 80; stepSize: 5; onMoved: v => window.setInput("repeat_rate", v) } }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Mouse & touchpad"
                                            icon: window.iMouse
                                            tint: window.peach
                                            SettingRow { label: "Pointer speed"; Stepper { value: window.input.sensitivity || 0; from: -100; to: 100; stepSize: 10; suffix: "%"; onMoved: v => window.setInput("sensitivity", v) } }
                                            SettingRow { label: "Acceleration"; sub: "Faster moves go further"; Toggle { checked: window.input.accel === true; onToggled: on => window.setInput("accel", on) } }
                                            SettingRow { label: "Natural scrolling"; sub: "Touchpad scrolls like a phone"; Toggle { checked: window.input.natural_scroll === true; onToggled: on => window.setInput("natural_scroll", on) } }
                                            SettingRow { label: "Tap to click"; Toggle { checked: window.input.tap_to_click !== false; onToggled: on => window.setInput("tap_to_click", on) } }
                                            SettingRow { label: "Ignore touchpad while typing"; Toggle { checked: window.input.dwt !== false; onToggled: on => window.setInput("dwt", on) } }
                                            SettingRow { label: "Scroll speed"; Stepper { value: window.input.scroll_factor || 100; from: 20; to: 300; stepSize: 10; suffix: "%"; onMoved: v => window.setInput("scroll_factor", v) } }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Open at login"
                                            icon: window.iRocket
                                            tint: window.green
                                            subtitle: "Apps that start by themselves when you log in."
                                            Repeater {
                                                model: window.startupList
                                                delegate: RowLayout {
                                                    id: su
                                                    required property var modelData
                                                    required property int index
                                                    Layout.fillWidth: true
                                                    spacing: window.s(10)
                                                    ColumnLayout {
                                                        Layout.fillWidth: true; Layout.minimumWidth: 0; spacing: 0
                                                        Text { text: su.modelData.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                                                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: su.modelData.cmd; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                                                    }
                                                    Btn { icon: window.iClose; tint: window.red; implicitWidth: window.s(32); onClicked: window.startupRemove(su.index) }
                                                }
                                            }
                                            Field {
                                                Layout.fillWidth: true
                                                icon: window.iSearch
                                                placeholder: "Add an app… (discord, steam)"
                                                text: window.startupQuery
                                                onTextChanged: window.startupQuery = text
                                                onAccepted: { let m = window.appMatches(text, 1); if (m.length) window.startupAdd(m[0].cmd, m[0].name); else if (text.trim() !== "") window.startupAdd(text.trim(), ""); }
                                            }
                                            Repeater {
                                                model: window.appMatches(window.startupQuery, 5)
                                                delegate: Rectangle {
                                                    id: sa
                                                    required property var modelData
                                                    Layout.fillWidth: true; implicitHeight: window.s(34); radius: window.s(9)
                                                    color: saMa.containsMouse ? window.alpha(window.green, 0.15) : "transparent"
                                                    RowLayout {
                                                        anchors.fill: parent; anchors.leftMargin: window.s(10); anchors.rightMargin: window.s(10)
                                                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: sa.modelData.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.text }
                                                        Text { text: window.iPlus; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); color: window.green }
                                                    }
                                                    MouseArea { id: saMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.startupAdd(sa.modelData.cmd, sa.modelData.name) }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            }
                        }

                        // =====================================================
                        // DISPLAY & POWER
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pDisplay
                            visible: active
                            sourceComponent: Component {
                            RowLayout {
                                anchors.fill: parent
                                spacing: window.s(16)
                                visible: window.tab === window.pDisplay

                                Flickable {
                                    id: dpLeftFlick
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    contentWidth: width
                                    contentHeight: dpLeft.implicitHeight
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                    ColumnLayout {
                                        id: dpLeft
                                        width: dpLeftFlick.width - window.s(4)
                                        spacing: window.s(14)

                                        // keep-or-undo banner
                                        Rectangle {
                                            visible: window.pendingLeft > 0
                                            Layout.fillWidth: true
                                            implicitHeight: window.s(64)
                                            radius: window.s(14)
                                            color: window.alpha(window.yellow, 0.14)
                                            border.width: 1; border.color: window.alpha(window.yellow, 0.45)
                                            RowLayout {
                                                anchors.fill: parent; anchors.margins: window.s(14)
                                                spacing: window.s(10)
                                                ColumnLayout {
                                                    Layout.fillWidth: true; spacing: 0
                                                    Text { text: "Keep these screen settings?"; font.family: "JetBrains Mono"; font.pixelSize: window.s(13); font.weight: Font.Black; color: window.text }
                                                    Text { text: "Going back in " + window.pendingLeft + "s"; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.yellow }
                                                }
                                                Btn { label: "Undo"; tint: window.overlay1; onClicked: window.displayRevert() }
                                                Btn { primary: true; tint: window.green; label: "Keep"; icon: window.iCheck; onClicked: window.displayKeep() }
                                            }
                                        }

                                        Repeater {
                                            model: window.disp.monitors
                                            delegate: Card {
                                                id: mon
                                                required property var modelData
                                                readonly property var resList: {
                                                    let seen = [], out = [];
                                                    (mon.modelData.modes || []).forEach(m => { let k = m.w + "x" + m.h; if (seen.indexOf(k) === -1) { seen.push(k); out.push({ w: m.w, h: m.h, key: k }); } });
                                                    return out.slice(0, 8);
                                                }
                                                readonly property var rates: (mon.modelData.modes || []).filter(m => m.w === mon.modelData.width && m.h === mon.modelData.height).map(m => m.r)
                                                Layout.fillWidth: true
                                                title: (mon.modelData.make + " " + mon.modelData.model).trim() || mon.modelData.name
                                                subtitle: mon.modelData.name + " · " + mon.modelData.width + "×" + mon.modelData.height + " at " + Math.round(mon.modelData.refresh) + "Hz · " + Math.round(mon.modelData.scale * 100) + "% size"
                                                icon: window.iMonitor
                                                tint: window.blue

                                                Text { text: "RESOLUTION"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1 }
                                                Flow {
                                                    Layout.fillWidth: true; spacing: window.s(6)
                                                    Repeater {
                                                        model: mon.resList
                                                        delegate: Rectangle {
                                                            id: rc
                                                            required property var modelData
                                                            readonly property bool on: rc.modelData.w === mon.modelData.width && rc.modelData.h === mon.modelData.height
                                                            height: window.s(30); width: rcT.implicitWidth + window.s(20); radius: height / 2
                                                            color: rc.on ? window.blue : (rcMa.containsMouse ? window.alpha(window.blue, 0.2) : window.alpha(window.surface1, 0.55))
                                                            Text { id: rcT; anchors.centerIn: parent; text: rc.modelData.w + "×" + rc.modelData.h; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: rc.on ? window.crust : window.text }
                                                            MouseArea {
                                                                id: rcMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                                onClicked: { if (rc.on) return; let best = mon.modelData.modes.find(m => m.w === rc.modelData.w && m.h === rc.modelData.h); window.displaySet(mon.modelData.name, best.mode, mon.modelData.scale); }
                                                            }
                                                        }
                                                    }
                                                }
                                                Text { text: "REFRESH RATE"; visible: mon.rates.length > 1; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1 }
                                                Flow {
                                                    visible: mon.rates.length > 1
                                                    Layout.fillWidth: true; spacing: window.s(6)
                                                    Repeater {
                                                        model: mon.rates
                                                        delegate: Rectangle {
                                                            id: rr
                                                            required property var modelData
                                                            readonly property bool on: Math.abs(rr.modelData - mon.modelData.refresh) < 0.5
                                                            height: window.s(30); width: rrT.implicitWidth + window.s(20); radius: height / 2
                                                            color: rr.on ? window.blue : (rrMa.containsMouse ? window.alpha(window.blue, 0.2) : window.alpha(window.surface1, 0.55))
                                                            Text { id: rrT; anchors.centerIn: parent; text: Math.round(rr.modelData) + " Hz"; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: rr.on ? window.crust : window.text }
                                                            MouseArea {
                                                                id: rrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                                onClicked: if (!rr.on) window.displaySet(mon.modelData.name, mon.modelData.width + "x" + mon.modelData.height + "@" + rr.modelData, mon.modelData.scale)
                                                            }
                                                        }
                                                    }
                                                }
                                                SettingRow {
                                                    label: "Size of everything"
                                                    sub: "Bigger is easier to read, smaller fits more"
                                                    Segmented {
                                                        tint: window.blue
                                                        options: [{ key: "1", label: "100%" }, { key: "1.25", label: "125%" }, { key: "1.5", label: "150%" }, { key: "1.75", label: "175%" }, { key: "2", label: "200%" }]
                                                        current: String(Math.round(mon.modelData.scale * 100) / 100)
                                                        onPicked: key => window.displaySet(mon.modelData.name, "same", key)
                                                    }
                                                }
                                            }
                                        }
                                        Btn {
                                            Layout.fillWidth: true
                                            label: (window.disp.monitors || []).length > 1 ? "Arrange your screens" : "Screen arranger"
                                            icon: window.iMonitor; tint: window.blue
                                            onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle monitors"])
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Brightness & night light"
                                            icon: window.iSun
                                            tint: window.yellow
                                            SettingRow {
                                                visible: window.disp.brightness >= 0
                                                label: "Brightness"
                                                Stepper {
                                                    value: window.disp.brightness; from: 5; to: 100; stepSize: 5; suffix: "%"
                                                    onMoved: v => { let d = Object.assign({}, window.disp); d.brightness = v; window.disp = d; window.enqueue(["sakura", "display", "brightness", String(v)], null); }
                                                }
                                            }
                                            SettingRow {
                                                label: "Night light"
                                                sub: window.disp.night.available === false ? "Apply your changes once to turn this on" : "Warmer colors that are easier on your eyes at night"
                                                Toggle {
                                                    enabled: window.disp.night.available !== false
                                                    checked: window.disp.night.on === true
                                                    onToggled: on => window.nightAction([on ? "on" : "off"], d => { d.night.on = on; return d; })
                                                }
                                            }
                                            SettingRow {
                                                label: "Warmth"
                                                sub: "Lower is warmer"
                                                Stepper {
                                                    enabled: window.disp.night.on === true
                                                    value: window.disp.night.temp || 4500; from: 2500; to: 6000; stepSize: 250; suffix: "K"
                                                    onMoved: v => window.nightAction(["temp", String(v)], d => { d.night.temp = v; return d; })
                                                }
                                            }
                                        }
                                    }
                                }

                                Flickable {
                                    id: dpRightFlick
                                    Layout.preferredWidth: window.s(400)
                                    Layout.maximumWidth: window.s(400)
                                    Layout.fillHeight: true
                                    contentWidth: width
                                    contentHeight: dpRight.implicitHeight
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                    ColumnLayout {
                                        id: dpRight
                                        width: dpRightFlick.width - window.s(4)
                                        spacing: window.s(14)

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Gaming Mode"
                                            icon: window.iGame
                                            tint: window.red
                                            SettingRow {
                                                label: window.gaming ? "On" : "Off"
                                                sub: "Also on Super+G and in the battery center"
                                                Toggle { checked: window.gaming; onToggled: on => window.setGaming(on) }
                                            }
                                            Text {
                                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                                text: "Performance power mode · no animations, blur or shadows · lower input lag · notifications quiet · screen won't lock or sleep. Turning it off puts everything back."
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0
                                            }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Power mode"
                                            icon: window.iPower
                                            tint: window.green
                                            visible: (window.power.profiles || []).length > 0
                                            Segmented {
                                                tint: window.green
                                                options: (window.power.profiles || []).map(p => ({ key: p, label: p === "power-saver" ? "Battery saver" : (p === "balanced" ? "Balanced" : "Performance") }))
                                                current: window.power.profile || ""
                                                onPicked: key => window.powerAction(["profile", key], "", p => { p.profile = key; return p; })
                                            }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Battery"
                                            icon: window.iBattery
                                            tint: window.teal
                                            visible: window.power.battery !== null && window.power.battery !== undefined
                                            Text {
                                                text: window.power.battery ? (window.power.battery.percent + "% · " + window.power.battery.status) : ""
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(15); font.weight: Font.Black; color: window.text
                                            }
                                            SettingRow {
                                                visible: window.power.canLimit === true
                                                label: "Stop charging at"
                                                sub: "80% keeps the battery healthy for more years"
                                                Segmented {
                                                    tint: window.teal
                                                    options: [{ key: "60", label: "60%" }, { key: "80", label: "80%" }, { key: "100", label: "100%" }]
                                                    current: String(window.power.chargeLimit || 100)
                                                    onPicked: key => window.powerAction(["charge-limit", key], "Charging stops at " + key + "%", p => { p.chargeLimit = Number(key); return p; })
                                                }
                                            }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "When you step away"
                                            icon: window.iClock
                                            tint: window.mauve
                                            SettingRow { label: "Lock the screen after"; Stepper { value: window.power.idle.lock; from: 0; to: 120; stepSize: 1; suffix: " min"; zeroLabel: "Never"; onMoved: v => window.powerAction(["idle", "lock", String(v)], "", p => { p.idle.lock = v; return p; }) } }
                                            SettingRow { label: "Turn the screen off after"; Stepper { value: window.power.idle.screen; from: 0; to: 120; stepSize: 1; suffix: " min"; zeroLabel: "Never"; onMoved: v => window.powerAction(["idle", "screen", String(v)], "", p => { p.idle.screen = v; return p; }) } }
                                            SettingRow { label: "Go to sleep after"; Stepper { value: window.power.idle.sleep; from: 0; to: 240; stepSize: 5; suffix: " min"; zeroLabel: "Never"; onMoved: v => window.powerAction(["idle", "sleep", String(v)], "", p => { p.idle.sleep = v; return p; }) } }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Closing the lid"
                                            icon: window.iLaptop
                                            tint: window.peach
                                            Segmented {
                                                tint: window.peach
                                                options: [{ key: "suspend", label: "Sleep" }, { key: "lock", label: "Just lock" }, { key: "ignore", label: "Nothing" }]
                                                current: window.power.lid || "suspend"
                                                onPicked: key => window.powerAction(["lid", key], key === "suspend" ? "Closing the lid: sleep" : (key === "lock" ? "Closing the lid: lock" : "Closing the lid: nothing"), p => { p.lid = key; return p; })
                                            }
                                        }
                                    }
                                }
                            }
                            }
                        }

                        // =====================================================
                        // PHONE LINK
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pPhone
                            visible: active
                            sourceComponent: Component {
                            RowLayout {
                                anchors.fill: parent
                                spacing: window.s(16)
                                visible: window.tab === window.pPhone

                                Flickable {
                                    id: phLeftFlick
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    contentWidth: width
                                    contentHeight: phLeft.implicitHeight
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                    ColumnLayout {
                                        id: phLeft
                                        width: phLeftFlick.width - window.s(4)
                                        spacing: window.s(14)

                                        // not set up yet
                                        Rectangle {
                                            visible: !window.phone.installed
                                            Layout.fillWidth: true
                                            implicitHeight: phHero.implicitHeight + window.s(44)
                                            radius: window.s(20)
                                            gradient: Gradient {
                                                orientation: Gradient.Horizontal
                                                GradientStop { position: 0; color: window.alpha(window.pink, 0.16) }
                                                GradientStop { position: 1; color: window.alpha(window.surface0, 0.35) }
                                            }
                                            border.width: 1; border.color: window.alpha(window.pink, 0.25)
                                            ColumnLayout {
                                                id: phHero
                                                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                                anchors.margins: window.s(22)
                                                spacing: window.s(12)
                                                Text { text: window.iPhone; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(44); color: window.pink }
                                                Text { text: "Your phone, on your laptop"; font.family: "JetBrains Mono"; font.pixelSize: window.s(20); font.weight: Font.Black; color: window.text }
                                                Text {
                                                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                                                    text: "See your phone's notifications here, share the clipboard, send files both ways and make your phone ring when you lose it. Works over your Wi-Fi with the free KDE Connect app."
                                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(12); color: window.subtext0
                                                }
                                                Repeater {
                                                    model: ["Install KDE Connect on your phone (Play Store, F-Droid or the App Store)",
                                                            "Make sure the phone is on the same Wi-Fi as this laptop",
                                                            "Turn on Phone Link here and press Apply, then tap Pair"]
                                                    delegate: RowLayout {
                                                        required property string modelData
                                                        required property int index
                                                        Layout.fillWidth: true
                                                        spacing: window.s(10)
                                                        Rectangle { Layout.preferredWidth: window.s(24); Layout.preferredHeight: window.s(24); radius: width / 2; color: window.alpha(window.pink, 0.25)
                                                                    Text { anchors.centerIn: parent; text: index + 1; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: window.pink } }
                                                        Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: modelData; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); color: window.text }
                                                    }
                                                }
                                                RowLayout {
                                                    spacing: window.s(10)
                                                    Btn {
                                                        visible: !window.phone.wanted
                                                        primary: true; label: "Turn on Phone Link"; icon: window.iPhone
                                                        onClicked: window.setPhone(true)
                                                    }
                                                    Btn {
                                                        visible: window.phone.wanted
                                                        primary: true; label: "Apply to finish"; icon: window.iRefresh
                                                        onClicked: window.tab = window.pSystem
                                                    }
                                                    Text {
                                                        visible: window.phone.wanted
                                                        text: "Turned on. It installs the next time you apply."
                                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.green
                                                    }
                                                }
                                            }
                                        }

                                        // devices
                                        RowLayout {
                                            visible: window.phone.installed
                                            Layout.fillWidth: true
                                            Text { text: "YOUR DEVICES"; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1; Layout.fillWidth: true }
                                            Btn { label: "Look for phones"; icon: window.iRefresh; onClicked: { window.phoneAct(["refresh"], ""); } }
                                        }
                                        Empty {
                                            visible: window.phone.installed && window.phone.devices.length === 0
                                            Layout.fillWidth: true; Layout.topMargin: window.s(30)
                                            icon: window.iPhone
                                            title: "No phones found yet"
                                            body: "Open KDE Connect on your phone (same Wi-Fi), then press Look for phones."
                                        }
                                        Repeater {
                                            model: window.phone.installed ? window.phone.devices : []
                                            delegate: Card {
                                                id: dev
                                                required property var modelData
                                                readonly property bool live: modelData.paired && modelData.reachable
                                                Layout.fillWidth: true
                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: window.s(14)
                                                    Rectangle {
                                                        Layout.preferredWidth: window.s(52); Layout.preferredHeight: window.s(52); radius: width / 2
                                                        color: window.alpha(dev.live ? window.green : window.surface2, 0.22)
                                                        Text { anchors.centerIn: parent; text: window.iPhone; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(26); color: dev.live ? window.green : window.subtext1 }
                                                    }
                                                    ColumnLayout {
                                                        Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.maximumWidth: 100000
                                                        spacing: window.s(2)
                                                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: dev.modelData.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(15); font.weight: Font.Black; color: window.text }
                                                        Text {
                                                            text: dev.live ? "Connected" : (dev.modelData.paired ? "Paired · not nearby" : "Found on your Wi-Fi · not paired")
                                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: dev.live ? window.green : window.subtext0
                                                        }
                                                    }
                                                    Rectangle {
                                                        visible: dev.modelData.battery !== null
                                                        implicitWidth: batT.implicitWidth + window.s(16); implicitHeight: window.s(26); radius: height / 2
                                                        color: window.alpha(dev.modelData.charging ? window.green : window.surface2, 0.3)
                                                        Text { id: batT; anchors.centerIn: parent; text: (dev.modelData.charging ? window.iBolt + " " : "") + dev.modelData.battery + "%"
                                                               font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(12); font.weight: Font.Bold; color: window.text }
                                                    }
                                                    Btn { visible: !dev.modelData.paired; primary: true; label: "Pair"; onClicked: window.phoneAct(["pair", dev.modelData.id], "Check your phone to accept") }
                                                }
                                                Flow {
                                                    visible: dev.live
                                                    Layout.fillWidth: true
                                                    spacing: window.s(8)
                                                    Btn { label: "Find my phone"; icon: window.iBell; tint: window.peach; onClicked: window.phoneAct(["ring", dev.modelData.id], "Ringing " + dev.modelData.name) }
                                                    Btn { label: "Send files"; icon: window.iUpload; onClicked: { window.phoneTarget = dev.modelData.id; phoneFiles.open(); } }
                                                    Btn { label: "Send clipboard"; icon: window.iCopy; onClicked: window.phoneAct(["clipboard", dev.modelData.id], "Clipboard sent") }
                                                    Btn { label: "Browse phone"; icon: window.iFolder; onClicked: window.phoneAct(["browse", dev.modelData.id], "") }
                                                }
                                                Btn {
                                                    visible: dev.modelData.paired
                                                    label: "Unpair"; tint: window.red; confirm: true; confirmLabel: "Click again to unpair"
                                                    onClicked: window.phoneAct(["unpair", dev.modelData.id], "Unpaired " + dev.modelData.name)
                                                }
                                            }
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.preferredWidth: window.s(360)
                                    Layout.maximumWidth: window.s(360)
                                    Layout.fillWidth: false
                                    Layout.alignment: Qt.AlignTop
                                    spacing: window.s(14)
                                    Card {
                                        Layout.fillWidth: true
                                        title: "What you get"
                                        icon: window.iPhone
                                        tint: window.pink
                                        Repeater {
                                            model: [{ g: window.iBell, t: "Phone notifications", s: "They show up in your battery center" },
                                                    { g: window.iCopy, t: "Shared clipboard", s: "Copy on one, paste on the other" },
                                                    { g: window.iUpload, t: "Send files", s: "Both ways, no cables" },
                                                    { g: window.iVolume, t: "Media control", s: "Pause music from your phone" },
                                                    { g: window.iPhone, t: "Find my phone", s: "Make it ring, even on silent" }]
                                            delegate: RowLayout {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                spacing: window.s(12)
                                                Text { text: modelData.g; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(18); color: window.pink; Layout.preferredWidth: window.s(22) }
                                                ColumnLayout {
                                                    Layout.fillWidth: true; spacing: 0
                                                    Text { text: modelData.t; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                                                    Text { text: modelData.s; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                                                }
                                            }
                                        }
                                    }
                                    Card {
                                        visible: window.phone.installed || window.phone.wanted
                                        Layout.fillWidth: true
                                        title: "Phone Link"
                                        icon: window.iShield
                                        tint: window.blue
                                        SettingRow {
                                            label: "Turned on"
                                            sub: "Opens ports 1714-1764 on your network so your phone can find this laptop"
                                            Toggle { checked: window.phone.wanted; onToggled: on => window.setPhone(on) }
                                        }
                                        Text {
                                            visible: window.phone.wanted !== window.phone.applied
                                            text: "Takes effect after you Apply."
                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Bold; color: window.peach
                                        }
                                    }
                                }
                            }
                            }
                        }

                        // =====================================================
                        // APP LIBRARY
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pLibrary
                            visible: active
                            sourceComponent: Component {
                            ColumnLayout {
                                anchors.fill: parent
                                spacing: window.s(12)
                                visible: window.tab === window.pLibrary

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: window.s(10)
                                    Field {
                                        id: libSearch
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: window.s(44)
                                        icon: window.iSearch
                                        placeholder: "Find an app… (music, games, password, video)"
                                        onTextChanged: window.libQuery = text
                                        onAccepted: if (window.libShown.length === 0 && text.trim() !== "") window.searchEverything(text.trim())
                                    }
                                    Btn {
                                        Layout.preferredHeight: window.s(44)
                                        label: "Search all 120,000"
                                        icon: window.iSearch
                                        tint: window.mauve
                                        onClicked: window.searchEverything(libSearch.text.trim())
                                    }
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    spacing: window.s(6)
                                    Repeater {
                                        model: ["All"].concat(window.catalog.categories || [])
                                        delegate: Rectangle {
                                            id: cc
                                            required property var modelData
                                            readonly property bool on: window.libCat === modelData
                                            height: window.s(30); width: ccT.implicitWidth + window.s(22); radius: height / 2
                                            color: cc.on ? window.pink : (ccMa.containsMouse ? window.alpha(window.pink, 0.18) : window.alpha(window.surface1, 0.5))
                                            Text { id: ccT; anchors.centerIn: parent; text: cc.modelData; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: cc.on ? window.crust : window.text }
                                            MouseArea { id: ccMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.libCat = cc.modelData }
                                        }
                                    }
                                }

                                Flickable {
                                    id: libFlick
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    contentWidth: width
                                    contentHeight: libCol.implicitHeight + window.s(10)
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                    ColumnLayout {
                                        id: libCol
                                        width: libFlick.width - window.s(10)
                                        spacing: window.s(10)
                                        readonly property real cardW: (width - window.s(12) * 2) / 3

                                        // popular picks
                                        Text {
                                            visible: window.libCat === "All" && window.libQuery.trim() === ""
                                            text: "POPULAR"; Layout.topMargin: window.s(4)
                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1
                                        }
                                        RowLayout {
                                            visible: window.libCat === "All" && window.libQuery.trim() === ""
                                            Layout.fillWidth: true
                                            spacing: window.s(12)
                                            Repeater {
                                                model: window.libFeatured
                                                delegate: LibCard { required property var modelData; app: modelData; big: true; Layout.fillWidth: true; Layout.preferredWidth: 1 }
                                            }
                                        }

                                        Repeater {
                                            model: window.libSections
                                            delegate: ColumnLayout {
                                                id: sec
                                                required property var modelData
                                                Layout.fillWidth: true
                                                spacing: window.s(8)
                                                Text {
                                                    Layout.topMargin: window.s(8)
                                                    text: sec.modelData.cat.toUpperCase() + "  ·  " + sec.modelData.apps.length
                                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1
                                                }
                                                Flow {
                                                    Layout.fillWidth: true
                                                    spacing: window.s(12)
                                                    Repeater {
                                                        model: sec.modelData.apps
                                                        delegate: LibCard { required property var modelData; app: modelData; width: libCol.cardW }
                                                    }
                                                }
                                            }
                                        }

                                        Empty {
                                            visible: window.libShown.length === 0
                                            Layout.fillWidth: true; Layout.topMargin: window.s(40)
                                            icon: window.iSearch
                                            title: "Not in the library"
                                            body: "Press Enter to search all 120,000+ apps for \"" + window.libQuery.trim() + "\"."
                                        }
                                    }
                                }
                            }
                            }
                        }

                        // =====================================================
                        // APPS
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pApps
                            visible: active
                            sourceComponent: Component {
                            ColumnLayout {
                                anchors.fill: parent
                                spacing: window.s(12)
                                visible: window.tab === window.pApps

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: window.s(10)
                                    Field {
                                        id: appSearch; key: "appSearch"
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: window.s(44)
                                        icon: window.iSearch
                                        placeholder: "Find one of your apps… (Enter searches 120,000+ to install)"
                                        onTextChanged: { window.myAppsQuery = text; if (text.trim() === "") { window.results = []; window.searchedOnce = false; } }
                                        onAccepted: if (text.trim() !== "") window.search(text)
                                    }
                                    Btn {
                                        Layout.preferredHeight: window.s(44)
                                        visible: window.myAppsSearchMode
                                        label: "My apps"
                                        icon: window.iApps
                                        onClicked: { appSearch.text = ""; window.results = []; window.searchedOnce = false; }
                                    }
                                    Btn {
                                        Layout.preferredHeight: window.s(44)
                                        label: window.searching ? "Searching" : "Find new apps"
                                        busy: window.searching
                                        icon: window.iSearch
                                        tint: window.mauve
                                        enabled: appSearch.text.trim() !== ""
                                        onClicked: window.search(appSearch.text)
                                    }
                                    Btn {
                                        Layout.preferredHeight: window.s(44)
                                        primary: true
                                        label: "App Library"
                                        icon: window.iStore
                                        onClicked: window.tab = window.pLibrary
                                    }
                                }

                                    Rectangle {
                                        visible: window.myAppsSearchMode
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

                                Flickable {
                                    id: myFlick
                                    visible: !window.myAppsSearchMode
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    contentWidth: width
                                    contentHeight: myCol.implicitHeight + window.s(10)
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                    ColumnLayout {
                                        id: myCol
                                        width: myFlick.width - window.s(10)
                                        spacing: window.s(10)
                                        readonly property real cardW: (width - window.s(12) * 2) / 3

                                        Text {
                                            visible: window.myAppCards.length > 0
                                            text: "INSTALLED BY YOU  ·  " + window.myAppCards.length
                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1
                                        }
                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: window.s(12)
                                            Repeater {
                                                model: window.myAppCards
                                                delegate: MyAppCard { required property var modelData; app: modelData; width: myCol.cardW }
                                            }
                                        }
                                        Text {
                                            visible: window.builtInCards.length > 0
                                            Layout.topMargin: window.s(10)
                                            text: "BUILT INTO YOUR SYSTEM  ·  " + window.builtInCards.length
                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Black; color: window.overlay1
                                        }
                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: window.s(12)
                                            Repeater {
                                                model: window.builtInCards
                                                delegate: MyAppCard { required property var modelData; app: modelData; width: myCol.cardW }
                                            }
                                        }
                                        Empty {
                                            visible: window.myAppCards.length === 0 && window.builtInCards.length === 0
                                            Layout.fillWidth: true; Layout.topMargin: window.s(50)
                                            icon: window.iSearch
                                            title: window.myAppsQuery.trim() === "" ? "Loading your apps…" : "None of your apps match \"" + window.myAppsQuery.trim() + "\""
                                            body: window.myAppsQuery.trim() === "" ? "" : "Press Enter to search everything you could install."
                                        }
                                    }
                                }
                            }
                            }
                        }


                        // =====================================================
                        // NETWORK & PRIVACY
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pNetwork
                            visible: active
                            sourceComponent: Component {
                            RowLayout {
                                anchors.fill: parent
                                spacing: window.s(16)
                                visible: window.tab === window.pNetwork

                                Flickable {
                                    id: netLeftFlick
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    contentWidth: width
                                    contentHeight: netLeft.implicitHeight
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                    ColumnLayout {
                                        id: netLeft
                                        width: netLeftFlick.width - window.s(4)
                                        spacing: window.s(14)

                                        // first-time notice: the root helper arrives with a rebuild
                                        Rectangle {
                                            visible: window.net.helper === false
                                            Layout.fillWidth: true
                                            implicitHeight: helperRow.implicitHeight + window.s(26)
                                            radius: window.s(14)
                                            color: window.alpha(window.yellow, 0.12)
                                            border.width: 1; border.color: window.alpha(window.yellow, 0.35)
                                            RowLayout {
                                                id: helperRow
                                                anchors.fill: parent; anchors.margins: window.s(13)
                                                spacing: window.s(12)
                                                Text { text: window.iShield; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(20); color: window.yellow }
                                                Text {
                                                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                                                    text: "Apply your changes once to switch these on. After that everything here works instantly."
                                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.text
                                                }
                                                Btn { label: "Go to System"; tint: window.yellow; onClicked: window.tab = window.pSystem }
                                            }
                                        }

                                        // ---- connection status ----
                                        Rectangle {
                                            id: netStatus
                                            Layout.fillWidth: true
                                            implicitHeight: statusCol.implicitHeight + window.s(36)
                                            radius: window.s(18)
                                            readonly property bool on: window.net.live && window.net.live.vpn === true
                                            readonly property color tone: on ? window.green : window.peach
                                            color: window.alpha(tone, 0.10)
                                            border.width: 1; border.color: window.alpha(tone, 0.3)
                                            ColumnLayout {
                                                id: statusCol
                                                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                                anchors.margins: window.s(18)
                                                spacing: window.s(12)
                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: window.s(14)
                                                    Rectangle {
                                                        Layout.preferredWidth: window.s(50); Layout.preferredHeight: window.s(50); radius: window.s(15)
                                                        color: window.alpha(netStatus.tone, 0.2)
                                                        Text { anchors.centerIn: parent; text: netStatus.on ? window.iShield : window.iShieldOff; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(26); color: netStatus.tone }
                                                    }
                                                    ColumnLayout {
                                                        Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.maximumWidth: 100000
                                                        spacing: window.s(2)
                                                        Text {
                                                            text: window.net.live && window.net.live.vpn ? "You're protected" : "Not using a VPN"
                                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(17); font.weight: Font.Black; color: window.text
                                                        }
                                                        Text {
                                                            Layout.fillWidth: true; elide: Text.ElideRight
                                                            text: window.net.live && window.net.live.vpn
                                                                  ? ("Through " + (window.net.live.sakuraVpn ? window.net.vpn.profile : (window.net.live.iface || "VPN")))
                                                                  : "Websites can see your real IP address."
                                                            font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0
                                                        }
                                                    }
                                                    Btn {
                                                        primary: !(window.net.live && window.net.live.vpn)
                                                        tint: window.net.live && window.net.live.vpn ? window.red : window.green
                                                        label: window.net.live && window.net.live.vpn ? "Disconnect" : "Connect"
                                                        icon: window.iPower
                                                        busy: window.vpnBusy
                                                        enabled: !window.vpnBusy && ((window.net.live && window.net.live.vpn) || window.net.vpn.profile !== "" || window.net.protonCli === true)
                                                        onClicked: window.vpnPower(!(window.net.live && window.net.live.vpn))
                                                    }
                                                }
                                                Flow {
                                                    Layout.fillWidth: true
                                                    spacing: window.s(8)
                                                    Repeater {
                                                        model: [
                                                            { k: "IP", v: window.pub.ip || "…" },
                                                            { k: "WHERE", v: window.pub.city ? (window.pub.city + ", " + window.pub.country) : "…" },
                                                            { k: "VIA", v: window.pub.org ? window.pub.org.replace(/^AS\d+\s*/, "") : "…" },
                                                            { k: "DNS", v: (window.dnsModes.find(d => d.key === (window.net.live ? window.net.live.dns : "auto")) || { label: "Automatic" }).label }
                                                        ]
                                                        delegate: Rectangle {
                                                            id: nchip
                                                            required property var modelData
                                                            height: window.s(30); width: nchipRow.implicitWidth + window.s(20); radius: window.s(9)
                                                            color: window.alpha(window.base, 0.6)
                                                            Row {
                                                                id: nchipRow; anchors.centerIn: parent; spacing: window.s(7)
                                                                Text { text: nchip.modelData.k; font.family: "JetBrains Mono"; font.pixelSize: window.s(9); font.weight: Font.Black; color: window.overlay1; anchors.verticalCenter: parent.verticalCenter }
                                                                Text { text: nchip.modelData.v; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.text; anchors.verticalCenter: parent.verticalCenter }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        // ---- VPN ----
                                        Card {
                                            Layout.fillWidth: true
                                            title: "VPN"
                                            icon: window.iVpn
                                            tint: window.green
                                            subtitle: "The VPN button in your bar connects to the one you pick here."

                                            Flow {
                                                Layout.fillWidth: true
                                                spacing: window.s(7)
                                                visible: (window.net.profiles || []).length > 0 || window.net.protonCli === true
                                                Repeater {
                                                    model: (window.net.profiles || []).concat(window.net.protonCli === true ? ["proton"] : [])
                                                    delegate: Rectangle {
                                                        id: nvp
                                                        required property var modelData
                                                        readonly property bool on: window.net.vpn.profile === modelData
                                                        height: window.s(34); width: nvpRow.implicitWidth + window.s(24); radius: height / 2
                                                        color: nvp.on ? window.green : (nvpMa.containsMouse ? window.alpha(window.green, 0.2) : window.alpha(window.surface1, 0.55))
                                                        Row {
                                                            id: nvpRow; anchors.centerIn: parent; spacing: window.s(7)
                                                            Text { text: nvp.on ? window.iCheck : window.iVpn; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); color: nvp.on ? window.crust : window.green; anchors.verticalCenter: parent.verticalCenter }
                                                            Text { text: nvp.modelData === "proton" ? "Proton VPN app" : nvp.modelData; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Black; color: nvp.on ? window.crust : window.text; anchors.verticalCenter: parent.verticalCenter }
                                                        }
                                                        MouseArea {
                                                            id: nvpMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                            onClicked: window.netAction(["vpn", "use", nvp.modelData], "Bar VPN button now uses " + (nvp.modelData === "proton" ? "the Proton app" : nvp.modelData),
                                                                                        n => { n.vpn.profile = nvp.modelData; return n; })
                                                        }
                                                    }
                                                }
                                            }
                                            Text {
                                                visible: (window.net.profiles || []).length === 0
                                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                                text: "No VPN profiles yet. Download a WireGuard file from your VPN (Proton, Mullvad…) and import it."
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0
                                            }
                                            Btn { Layout.fillWidth: true; label: "Import a VPN profile"; icon: window.iKey; tint: window.green; onClicked: window.tab = window.pKeys }

                                            Rectangle { Layout.fillWidth: true; height: 1; color: window.alpha(window.text, 0.06) }
                                            SettingRow {
                                                label: "Connect at startup"
                                                sub: "Turns the VPN on as soon as you're online"
                                                Toggle {
                                                    enabled: window.net.vpn.profile !== "" && window.net.vpn.profile !== "proton"
                                                    checked: window.net.vpn.autoconnect === true
                                                    onToggled: on => window.netAction(["vpn", "autoconnect", on ? "on" : "off"], on ? "VPN will connect at startup" : "", n => { n.vpn.autoconnect = on; return n; })
                                                }
                                            }
                                            SettingRow {
                                                label: "Kill switch"
                                                sub: "If the VPN drops, block the internet instead of leaking your real IP"
                                                Toggle {
                                                    enabled: window.net.vpn.profile !== "" && window.net.vpn.profile !== "proton"
                                                    checked: window.net.vpn.killswitch === true
                                                    onToggled: on => window.netAction(["vpn", "killswitch", on ? "on" : "off"], on ? "Kill switch on" : "Kill switch off", n => { n.vpn.killswitch = on; return n; })
                                                }
                                            }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Tailscale"
                                            icon: window.iLan
                                            tint: window.teal
                                            SettingRow {
                                                label: "Tailscale"
                                                sub: window.net.live && window.net.live.tailscaleIp ? ("Your Tailscale IP: " + window.net.live.tailscaleIp) : "Private network between your devices"
                                                Toggle { checked: window.net.tailscale !== false; onToggled: on => window.netAction(["tailscale", on ? "on" : "off"], on ? "Tailscale on" : "Tailscale off", n => { n.tailscale = on; return n; }) }
                                            }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Wi-Fi privacy"
                                            icon: window.iWifi
                                            tint: window.peach
                                            subtitle: "Hide your laptop's real hardware address (MAC) from Wi-Fi networks."
                                            Segmented {
                                                tint: window.peach
                                                options: [{ key: "preserve", label: "Real" }, { key: "stable", label: "Per network" }, { key: "random", label: "Every time" }]
                                                current: window.net.mac || "preserve"
                                                onPicked: key => window.netAction(["mac", key], "", n => { n.mac = key; return n; })
                                            }
                                            Text {
                                                visible: (window.net.mac || "preserve") !== (window.net.appliedMac || "preserve")
                                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                                text: "Takes effect after you Apply."
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(10); font.weight: Font.Bold; color: window.peach
                                            }
                                        }
                                    }
                                }

                                Flickable {
                                    id: netRightFlick
                                    Layout.preferredWidth: window.s(400)
                                    Layout.maximumWidth: window.s(400)
                                    Layout.fillHeight: true
                                    contentWidth: width
                                    contentHeight: netRight.implicitHeight
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                    ColumnLayout {
                                        id: netRight
                                        width: netRightFlick.width - window.s(4)
                                        spacing: window.s(14)

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Private DNS"
                                            icon: window.iDns
                                            tint: window.blue
                                            subtitle: "Who looks up website names for you. Everything except Automatic is encrypted."

                                            Repeater {
                                                model: window.dnsModes
                                                delegate: Rectangle {
                                                    id: ndm
                                                    required property var modelData
                                                    readonly property bool on: window.net.dns === modelData.key
                                                    Layout.fillWidth: true
                                                    implicitHeight: window.s(46)
                                                    radius: window.s(11)
                                                    color: ndm.on ? window.alpha(window.blue, 0.16) : (ndmMa.containsMouse ? window.alpha(window.surface1, 0.4) : "transparent")
                                                    border.width: ndm.on ? 1 : 0; border.color: window.alpha(window.blue, 0.45)
                                                    RowLayout {
                                                        anchors.fill: parent; anchors.leftMargin: window.s(12); anchors.rightMargin: window.s(12)
                                                        spacing: window.s(11)
                                                        Rectangle {
                                                            Layout.preferredWidth: window.s(16); Layout.preferredHeight: window.s(16); radius: width / 2
                                                            color: "transparent"; border.width: window.s(2); border.color: ndm.on ? window.blue : window.overlay0
                                                            Rectangle { anchors.centerIn: parent; width: window.s(8); height: width; radius: width / 2; color: window.blue; visible: ndm.on }
                                                        }
                                                        ColumnLayout {
                                                            Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.maximumWidth: 100000; spacing: 0
                                                            Text { text: ndm.modelData.label; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                                                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: ndm.modelData.sub; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                                                        }
                                                        Text { visible: ndm.modelData.key !== "auto"; text: window.iLock; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); color: ndm.on ? window.blue : window.overlay0 }
                                                    }
                                                    MouseArea { id: ndmMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.setDns(ndm.modelData.key) }
                                                }
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: window.s(8)
                                                Field {
                                                    id: nextdnsField
                                                    Layout.fillWidth: true
                                                    placeholder: window.net.nextdnsId ? "NextDNS ID saved · paste to change" : "Your NextDNS ID (like e1b2c3)"
                                                    onAccepted: saveNextdns.clicked()
                                                }
                                                Btn {
                                                    id: saveNextdns
                                                    label: "Save"; tint: window.blue
                                                    enabled: /^[a-fA-F0-9]{6}$/.test(nextdnsField.text.trim())
                                                    onClicked: { window.netAction(["nextdns-id", nextdnsField.text.trim()], "NextDNS on", n => { n.dns = "nextdns"; n.nextdnsId = true; return n; }); nextdnsField.text = ""; }
                                                }
                                            }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            title: "Tor"
                                            icon: window.iIncognito
                                            tint: window.mauve
                                            SettingRow {
                                                label: "Tor service"
                                                sub: window.net.live && window.net.live.tor ? "Running · apps can use 127.0.0.1:9050" : "Off"
                                                Toggle { checked: window.net.tor !== false; onToggled: on => window.netAction(["tor", on ? "on" : "off"], on ? "Tor on" : "Tor off", n => { n.tor = on; return n; }) }
                                            }
                                            Text {
                                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                                text: "Tor Browser has Tor built in, so it works even with this off."
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1
                                            }
                                            Btn {
                                                visible: window.net.torBrowser === true
                                                Layout.fillWidth: true; label: "Open Tor Browser"; icon: window.iIncognito; tint: window.mauve
                                                onClicked: Quickshell.execDetached(["tor-browser"])
                                            }
                                        }

                                    }
                                }
                            }
                            }
                        }

                        // =====================================================
                        // KEYS & VPN
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pKeys
                            visible: active
                            sourceComponent: Component {
                            RowLayout {
                                anchors.fill: parent
                                spacing: window.s(16)
                                visible: window.tab === window.pKeys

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
                                                    id: manualPath; key: "manualPath"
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

                                            Field { id: keyName; key: "keyName"; Layout.fillWidth: true; placeholder: "Name (e.g. nextdns-id)" ; onAccepted: keyValue.input.forceActiveFocus() }
                                            Field { id: keyValue; key: "keyValue"; Layout.fillWidth: true; placeholder: "Value"; password: true; onAccepted: window.saveKey(keyName.text, keyValue.text) }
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
                            }
                        }

                        // =====================================================
                        // ABOUT
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pAbout
                            visible: active
                            sourceComponent: Component {
                            Flickable {
                                id: aboutFlick
                                anchors.fill: parent
                                visible: window.tab === window.pAbout
                                contentWidth: width
                                contentHeight: aboutCol.implicitHeight + window.s(10)
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                ColumnLayout {
                                    id: aboutCol
                                    width: aboutFlick.width - window.s(10)
                                    spacing: window.s(14)

                                    // hero
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: window.s(210)
                                        radius: window.s(20)
                                        clip: true
                                        border.width: 1; border.color: window.alpha(window.pink, 0.18)
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: window.alpha(window.pink, 0.14) }
                                            GradientStop { position: 1.0; color: window.alpha(window.crust, 0.6) }
                                        }
                                        ColumnLayout {
                                            anchors.centerIn: parent
                                            spacing: window.s(6)
                                            Image {
                                                Layout.alignment: Qt.AlignHCenter
                                                Layout.preferredWidth: window.s(120); Layout.preferredHeight: window.s(96)
                                                source: "assets/sakura-logo.svg"
                                                sourceSize.width: width * 2; sourceSize.height: height * 2
                                                fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true
                                            }
                                            Text {
                                                Layout.alignment: Qt.AlignHCenter
                                                text: "S A K U R A"
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(22); font.weight: Font.Light
                                                color: window.text
                                            }
                                            Text {
                                                Layout.alignment: Qt.AlignHCenter
                                                text: "Version " + (window.sakuraVersion || "…")
                                                      + (window.status.nixos ? "  ·  NixOS " + window.status.nixos.split(" ")[0].split(".").slice(0, 2).join(".") : "")
                                                      + "  ·  Hyprland"
                                                font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: window.s(14)
                                        Layout.alignment: Qt.AlignTop

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            Layout.alignment: Qt.AlignTop
                                            spacing: window.s(14)
                                            Card {
                                                Layout.fillWidth: true
                                                title: "Made by"
                                                icon: window.iFlower
                                                CreditRow { name: "wafflemuncher1"; what: "Creator of Sakura: the design, settings app, dock, search and everything Sakura."; url: "https://github.com/wafflemuncher1" }
                                                Btn { Layout.fillWidth: true; primary: true; label: "Sakura on GitHub"; icon: window.iGit; onClicked: window.openUrl(window.repoUrl) }
                                                Btn { Layout.fillWidth: true; label: "Report a problem"; icon: window.iAlert; onClicked: window.openUrl(window.repoUrl + "/issues") }
                                                Btn { Layout.fillWidth: true; label: "Run first-time setup again"; icon: window.iFlower; onClicked: window.startSetup() }
                                            }
                                            Card {
                                                Layout.fillWidth: true
                                                title: "License"
                                                icon: window.iInfo
                                                tint: window.blue
                                                subtitle: "Sakura is free software under the GNU AGPL v3 (or later). You can use, change and share it, as long as you keep it free and keep these credits."
                                                Btn { Layout.fillWidth: true; label: "Read the license"; icon: window.iInfo; tint: window.blue; onClicked: window.openUrl(window.repoUrl + "/blob/main/LICENSE.md") }
                                            }
                                        }

                                        Card {
                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            Layout.alignment: Qt.AlignTop
                                            title: "Built on"
                                            icon: window.iLinux
                                            tint: window.mauve
                                            CreditRow { name: "Illia Miroshnichenko"; what: "The NixOS config Sakura started from"; url: "https://github.com/ilyamiro" }
                                            CreditRow { name: "NixOS"; what: "The system underneath: reliable, with rollbacks"; url: "https://nixos.org" }
                                            CreditRow { name: "Hyprland"; what: "The window manager and animations"; url: "https://hyprland.org" }
                                            CreditRow { name: "Quickshell"; what: "Powers the bar, dock, search and this app"; url: "https://quickshell.org" }
                                            CreditRow { name: "Matugen"; what: "Colors from your wallpaper"; url: "https://github.com/InioX/matugen" }
                                            CreditRow { name: "Papirus icons"; what: "App icons in the App Library (GPL-3.0)"; url: "https://github.com/PapirusDevelopmentTeam/papirus-icon-theme" }
                                            CreditRow { name: "JetBrains Mono & Iosevka"; what: "The fonts"; url: "" }
                                        }
                                    }
                                }
                            }
                            }
                        }

                        // =====================================================
                        // SYSTEM
                        // =====================================================
                        Loader {   // built only while this page is open
                            anchors.fill: parent
                            active: window.tab === window.pSystem
                            visible: active
                            sourceComponent: Component {
                            RowLayout {
                                anchors.fill: parent
                                spacing: window.s(16)
                                visible: window.tab === window.pSystem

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
                                                text: window.rb.mode ? (window.rb.mode === "dry-build" ? "test build" : window.rb.mode === "switch" ? "apply" : window.rb.mode) : ""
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
                                            Layout.preferredHeight: window.s(150)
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
                                        title: "Updates & space"
                                        icon: window.iUpdate
                                        tint: window.green
                                        subtitle: (window.disk.free ? window.gb(window.disk.free) + " free of " + window.gb(window.disk.total) + ". " : "")
                                                  + "Free up space deletes system versions older than 2 weeks."
                                        Btn {
                                            Layout.fillWidth: true
                                            primary: true; tint: window.green
                                            readonly property bool updating: window.rebuilding && window.rb.mode === "update"
                                            label: updating ? "Updating" : "Update everything"
                                            icon: window.iUpdate
                                            busy: updating
                                            enabled: !window.rebuilding || updating
                                            onClicked: window.startUpdate()
                                        }
                                        Btn {
                                            Layout.fillWidth: true
                                            tint: window.peach
                                            readonly property bool cleaning: window.rebuilding && window.rb.mode === "clean"
                                            label: cleaning ? "Cleaning up" : "Free up space"
                                            icon: window.iDelete
                                            busy: cleaning
                                            confirm: true
                                            confirmLabel: "Click again to clean up"
                                            enabled: !window.rebuilding || cleaning
                                            onClicked: window.cleanUp()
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
                                        Field { id: gitMsg; key: "gitMsg"; Layout.fillWidth: true; placeholder: "What changed? (optional)"; onAccepted: window.saveToGit(text) }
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
                }
            }

            // =================================================================
            // FIRST-LOGIN SETUP (sakura open setup)
            // =================================================================
            Loader {   // built only while this page is open
                anchors.fill: parent
                active: window.setupMode
                visible: active
                sourceComponent: Component {
                Item {
                    id: setupView
                    anchors.fill: parent
                    visible: window.setupMode

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: window.s(34)
                        spacing: window.s(22)

                        // header: logo + progress
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: window.s(12)
                            Image {
                                Layout.preferredWidth: window.s(40); Layout.preferredHeight: window.s(32)
                                source: "assets/sakura-logo.svg"
                                sourceSize.width: width * 2; sourceSize.height: height * 2
                                fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true
                            }
                            Text { text: "Sakura setup"; font.family: "JetBrains Mono"; font.pixelSize: window.s(14); font.weight: Font.Black; color: window.text }
                            Item { Layout.fillWidth: true }
                            Row {
                                visible: window.setupStep > 0
                                spacing: window.s(6)
                                Repeater {
                                    model: window.setupStepNames.length - 1
                                    delegate: Rectangle {
                                        required property int index
                                        readonly property int stepNo: index + 1
                                        width: stepNo === window.setupStep ? window.s(26) : window.s(8)
                                        height: window.s(8); radius: height / 2
                                        color: stepNo <= window.setupStep ? window.pink : window.alpha(window.text, 0.15)
                                        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                    }
                                }
                            }
                            Text {
                                visible: window.setupStep > 0
                                text: window.setupStepNames[window.setupStep]
                                font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext0
                            }
                        }

                        StackLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            currentIndex: window.setupStep

                            // 0 · Welcome
                            Item {
                                ColumnLayout {
                                    anchors.centerIn: parent
                                    width: Math.min(parent.width, window.s(620))
                                    spacing: window.s(14)
                                    Image {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.preferredWidth: window.s(190); Layout.preferredHeight: window.s(150)
                                        source: "assets/sakura-logo.svg"
                                        sourceSize.width: width * 2; sourceSize.height: height * 2
                                        fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true
                                    }
                                    Text { Layout.alignment: Qt.AlignHCenter; text: "Welcome to Sakura"; font.family: "JetBrains Mono"; font.pixelSize: window.s(30); font.weight: Font.Black; color: window.text }
                                    Text {
                                        Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; lineHeight: 1.3
                                        text: "Let's set things up. It takes about a minute.\nOnly your name is needed. Skip anything else, and change any of it later in Settings."
                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(13); color: window.subtext0
                                    }
                                    Rectangle {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.topMargin: window.s(6)
                                        implicitWidth: privRow.implicitWidth + window.s(28); implicitHeight: window.s(36); radius: height / 2
                                        color: window.alpha(window.green, 0.1); border.width: 1; border.color: window.alpha(window.green, 0.3)
                                        RowLayout {
                                            id: privRow
                                            anchors.centerIn: parent; spacing: window.s(8)
                                            Text { text: window.iShield; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(15); color: window.green }
                                            Text { text: "No accounts, no tracking. Nothing leaves your computer."; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.green }
                                        }
                                    }
                                }
                            }

                            // 1 · You
                            RowLayout {
                                spacing: window.s(30)
                                ColumnLayout {
                                    Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                                    spacing: window.s(16)
                                    StepTitle { title: "What should we call you?"; sub: "Shown on your Home page and lock screen. Your login name stays " + (window.profile.user || "the same") + "." }
                                    Field {
                                        id: setupNameField
                                        onTextChanged: window.setupNameDraft = text
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: window.s(48)
                                        icon: window.iUser
                                        placeholder: "Your name"
                                        onAccepted: window.setupNext()
                                        Component.onCompleted: text = window.profile.name || ""
                                        Connections { target: window; function onProfileChanged() { if (setupNameField.text === "") setupNameField.text = window.profile.name || ""; } }
                                    }
                                    Text { text: "The only thing that's required."; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1 }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                                    spacing: window.s(12)
                                    StepTitle { title: "A picture (optional)"; sub: window.avatarChoices.length ? "Pick one of your recent images, or add one later in Profile." : "No images found in Pictures, Downloads or Desktop. Add one later in Profile." }
                                    RowLayout {
                                        spacing: window.s(14)
                                        Rectangle {
                                            Layout.preferredWidth: window.s(72); Layout.preferredHeight: window.s(72); radius: width / 2
                                            color: window.alpha(window.pink, 0.16); clip: true
                                            border.width: 2; border.color: window.alpha(window.pink, 0.4)
                                            Image { anchors.fill: parent; anchors.margins: 2; visible: window.avatarUrl !== ""; source: window.avatarUrl; fillMode: Image.PreserveAspectCrop; sourceSize.width: 160; sourceSize.height: 160 }
                                            Text { anchors.centerIn: parent; visible: window.avatarUrl === ""; text: (setupNameField.text.trim() || "?").charAt(0).toUpperCase(); font.family: "JetBrains Mono"; font.pixelSize: window.s(28); font.weight: Font.Black; color: window.pink }
                                        }
                                        Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "Click an image to use it."; visible: window.avatarChoices.length > 0; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1 }
                                    }
                                    Flow {
                                        Layout.fillWidth: true
                                        spacing: window.s(8)
                                        Repeater {
                                            model: window.avatarChoices.slice(0, 10)
                                            delegate: Rectangle {
                                                required property var modelData
                                                width: window.s(56); height: width; radius: window.s(12); clip: true
                                                color: window.alpha(window.surface0, 0.6)
                                                border.width: avMa.containsMouse ? 2 : 1; border.color: avMa.containsMouse ? window.pink : window.alpha(window.text, 0.08)
                                                Image { anchors.fill: parent; anchors.margins: 1; source: "file://" + modelData; fillMode: Image.PreserveAspectCrop; sourceSize.width: 120; sourceSize.height: 120; asynchronous: true }
                                                MouseArea { id: avMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.setAvatar(modelData) }
                                            }
                                        }
                                    }
                                }
                            }

                            // 2 · Region
                            ColumnLayout {
                                spacing: window.s(18)
                                StepTitle { title: "Where are you?"; sub: "Your time zone and keyboard. Nothing is detected or sent anywhere. Skip to keep what you have." }
                                RowLayout {
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    spacing: window.s(24)
                                    ColumnLayout {
                                        Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                                        spacing: window.s(10)
                                        Text { text: window.iClock + "  Time zone"; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); font.weight: Font.Black; color: window.text }
                                        Text { text: "Now: " + (window.setupTz || "…").replace(/_/g, " "); font.family: "JetBrains Mono"; font.pixelSize: window.s(12); color: window.pink; font.weight: Font.Bold }
                                        Field {
                                            id: setupTzField; key: "setupTzField"
                                            Layout.fillWidth: true
                                            icon: window.iSearch
                                            placeholder: "Search a city, like Chicago or Berlin"
                                            onTextChanged: window.setupTzQuery = text
                                        }
                                        Repeater {
                                            model: window.setupTzMatches
                                            delegate: PickRow {
                                                required property var modelData
                                                label: modelData.split("/").pop().replace(/_/g, " ")
                                                sub: modelData.replace(/_/g, " ")
                                                sel: modelData === window.setupTz
                                                onPicked: window.setupSetTz(modelData)
                                            }
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                                        spacing: window.s(10)
                                        Text { text: window.iKeyboard + "  Keyboard"; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); font.weight: Font.Black; color: window.text }
                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: window.s(6)
                                            Repeater {
                                                model: window.layoutCodes
                                                delegate: Rectangle {
                                                    required property var modelData
                                                    width: kbRow.implicitWidth + window.s(20); height: window.s(32); radius: height / 2
                                                    color: window.alpha(window.pink, 0.14); border.width: 1; border.color: window.alpha(window.pink, 0.4)
                                                    RowLayout {
                                                        id: kbRow
                                                        anchors.centerIn: parent; spacing: window.s(8)
                                                        Text { text: window.layoutName(modelData); font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.text }
                                                        Text {
                                                            visible: window.layoutCodes.length > 1
                                                            text: "✕"; font.pixelSize: window.s(11); color: kbx.containsMouse ? window.red : window.overlay1
                                                            MouseArea { id: kbx; anchors.fill: parent; anchors.margins: -window.s(6); hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.removeLayout(modelData) }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                        Field {
                                            id: setupKbField
                                            Layout.fillWidth: true
                                            icon: window.iSearch
                                            placeholder: "Add a layout, like German or Dvorak"
                                            onTextChanged: window.setupKbQuery = text
                                        }
                                        Repeater {
                                            model: window.setupKbMatches
                                            delegate: PickRow {
                                                required property var modelData
                                                label: modelData.name
                                                sub: modelData.code
                                                onPicked: { window.addLayout(modelData.code); setupKbField.text = ""; }
                                            }
                                        }
                                        Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "With more than one, switch with Alt + Shift."; visible: window.layoutCodes.length > 1; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1 }
                                    }
                                }
                            }

                            // 3 · Look
                            ColumnLayout {
                                spacing: window.s(18)
                                StepTitle { title: "Make it yours"; sub: "Colors, the bar and the dock. You'll see changes right away." }
                                Card {
                                    Layout.fillWidth: true
                                    title: "Colors"
                                    icon: window.iPalette
                                    RowLayout {
                                        spacing: window.s(8)
                                        PickRow { Layout.fillWidth: false; Layout.preferredWidth: window.s(230); label: "From my wallpaper"; sub: "Changes with your wallpaper"; sel: window.theme.mode !== "accent"; onPicked: window.setTheme("mode", "wallpaper") }
                                        Repeater {
                                            model: window.accentSwatches
                                            delegate: Rectangle {
                                                required property var modelData
                                                readonly property bool sel: window.theme.mode === "accent" && String(window.theme.accent).toLowerCase() === modelData
                                                Layout.preferredWidth: window.s(34); Layout.preferredHeight: window.s(34); radius: width / 2
                                                color: modelData
                                                border.width: sel ? 3 : 0; border.color: window.text
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: window.setTheme("accent", modelData) }
                                            }
                                        }
                                    }
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: window.s(14)
                                    Card {
                                        Layout.fillWidth: true; Layout.preferredWidth: 1
                                        title: "Bar"
                                        icon: window.iBar
                                        tint: window.blue
                                        Segmented {
                                            tint: window.blue
                                            options: [{ key: "top", label: "Top" }, { key: "bottom", label: "Bottom" }]
                                            current: window.bar.position || "top"
                                            onPicked: key => window.setUi("bar.position", key)
                                        }
                                    }
                                    Card {
                                        Layout.fillWidth: true; Layout.preferredWidth: 1
                                        title: "Dock"
                                        icon: window.iApps
                                        tint: window.mauve
                                        Segmented {
                                            tint: window.mauve
                                            options: [{ key: "off", label: "Off" }, { key: "hover", label: "On hover" }, { key: "always", label: "Always" }]
                                            current: window.dockCfg.enabled === false ? "off" : (window.dockCfg.mode || "hover")
                                            onPicked: key => {
                                                if (key === "off") window.setUi("dock.enabled", false);
                                                else { window.setUi("dock.enabled", true); window.setUi("dock.mode", key); }
                                            }
                                        }
                                    }
                                }
                            }

                            // 4 · Apps
                            ColumnLayout {
                                spacing: window.s(16)
                                StepTitle {
                                    title: "Pick some apps"
                                    sub: "Tick what you want, untick what you don't. They install when you finish. Thousands more are in the App Library."
                                }
                                Flickable {
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    contentWidth: width; contentHeight: appFlow.implicitHeight
                                    clip: true; boundsBehavior: Flickable.StopAtBounds
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                                    Flow {
                                        id: appFlow
                                        width: parent.width - window.s(8)
                                        spacing: window.s(10)
                                        Repeater {
                                            model: window.setupAppList
                                            delegate: Rectangle {
                                                id: at
                                                required property var modelData
                                                readonly property bool picked: window.setupPicks.indexOf(modelData.attr) !== -1
                                                width: (appFlow.width - window.s(10) * 3) / 4
                                                height: window.s(58)
                                                radius: window.s(14)
                                                color: at.picked ? window.alpha(window.pink, 0.14) : (atMa.containsMouse ? window.alpha(window.surface1, 0.5) : window.alpha(window.surface0, 0.4))
                                                border.width: 1; border.color: at.picked ? window.alpha(window.pink, 0.5) : window.alpha(window.text, 0.05)
                                                RowLayout {
                                                    anchors.fill: parent; anchors.margins: window.s(10)
                                                    spacing: window.s(10)
                                                    Item {
                                                        Layout.preferredWidth: window.s(34); Layout.preferredHeight: window.s(34)
                                                        Image { id: atImg; anchors.fill: parent; source: at.modelData.icon ? "assets/apps/" + at.modelData.icon + ".svg" : ""; sourceSize.width: 68; sourceSize.height: 68; visible: status === Image.Ready }
                                                        Rectangle { anchors.fill: parent; visible: atImg.status !== Image.Ready; radius: window.s(9); color: window.alpha(window.pink, 0.2)
                                                            Text { anchors.centerIn: parent; text: at.modelData.name.charAt(0).toUpperCase(); font.family: "JetBrains Mono"; font.pixelSize: window.s(15); font.weight: Font.Black; color: window.pink } }
                                                    }
                                                    ColumnLayout {
                                                        Layout.fillWidth: true; Layout.minimumWidth: 0; spacing: 0
                                                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: at.modelData.name; font.family: "JetBrains Mono"; font.pixelSize: window.s(12); font.weight: Font.Black; color: window.text }
                                                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: at.modelData.desc; font.family: "JetBrains Mono"; font.pixelSize: window.s(9); color: window.subtext0 }
                                                    }
                                                    Rectangle {
                                                        Layout.preferredWidth: window.s(20); Layout.preferredHeight: window.s(20); radius: window.s(6)
                                                        color: at.picked ? window.pink : "transparent"; border.width: at.picked ? 0 : 2; border.color: window.overlay0
                                                        Text { anchors.centerIn: parent; visible: at.picked; text: window.iCheck; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(13); color: window.crust }
                                                    }
                                                }
                                                MouseArea { id: atMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: window.setupToggleApp(at.modelData.attr) }
                                            }
                                        }
                                    }
                                }
                                Text {
                                    text: window.setupPicks.length + " picked"
                                          + (window.setupAdds.length ? "  ·  " + window.setupAdds.length + " to install" : "")
                                          + (window.setupRemoves.length ? "  ·  " + window.setupRemoves.length + " to remove" : "")
                                    font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.subtext0
                                }
                            }

                            // 5 · Privacy
                            ColumnLayout {
                                spacing: window.s(16)
                                StepTitle { title: "Privacy"; sub: "All optional. Defaults are fine if you're not sure. VPNs can be added later in Keys & VPN." }
                                RowLayout {
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    spacing: window.s(20)
                                    ColumnLayout {
                                        Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                                        spacing: window.s(8)
                                        Text { text: window.iShield + "  Private DNS"; font.family: "Iosevka Nerd Font"; font.pixelSize: window.s(14); font.weight: Font.Black; color: window.text }
                                        Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "Who looks up website names for you. Encrypted options hide your browsing from your Wi-Fi and internet provider."; font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.subtext0 }
                                        Repeater {
                                            model: window.dnsModes.filter(d => d.key !== "nextdns")
                                            delegate: PickRow {
                                                required property var modelData
                                                label: modelData.label; sub: modelData.sub
                                                sel: (window.net.dns || "auto") === modelData.key
                                                onPicked: window.setDns(modelData.key)
                                            }
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                                        spacing: window.s(14)
                                        Card {
                                            Layout.fillWidth: true
                                            title: "Wi-Fi address (MAC)"
                                            icon: window.iWifi
                                            tint: window.blue
                                            subtitle: "A random address makes it harder for Wi-Fi networks to track you. Takes effect when you finish."
                                            Segmented {
                                                tint: window.blue
                                                options: [{ key: "preserve", label: "Real" }, { key: "stable", label: "Per network" }, { key: "random", label: "Every time" }]
                                                current: window.net.mac || "preserve"
                                                onPicked: key => window.netAction(["mac", key], "", n => { n.mac = key; return n; })
                                            }
                                        }
                                        Card {
                                            Layout.fillWidth: true
                                            title: "Services"
                                            icon: window.iShield
                                            tint: window.mauve
                                            SettingRow { label: "Tor"; sub: "For the Tor Browser and private apps"; Toggle { checked: window.net.tor !== false; onToggled: on => window.netAction(["tor", on ? "on" : "off"], "", n => { n.tor = on; return n; }) } }
                                            SettingRow { label: "Tailscale"; sub: "Private network between your devices"; Toggle { checked: window.net.tailscale !== false; onToggled: on => window.netAction(["tailscale", on ? "on" : "off"], "", n => { n.tailscale = on; return n; }) } }
                                        }
                                    }
                                }
                            }

                            // 6 · Done
                            Item {
                                ColumnLayout {
                                    anchors.centerIn: parent
                                    width: Math.min(parent.width, window.s(620))
                                    spacing: window.s(14)
                                    Text { Layout.alignment: Qt.AlignHCenter; text: "🌸"; font.pixelSize: window.s(48) }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: "You're all set" + ((window.profile.name || "") !== "" ? ", " + window.profile.name.split(" ")[0] : "")
                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(28); font.weight: Font.Black; color: window.text
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: sumCol.implicitHeight + window.s(28)
                                        radius: window.s(16)
                                        color: window.alpha(window.surface0, 0.45); border.width: 1; border.color: window.alpha(window.text, 0.06)
                                        ColumnLayout {
                                            id: sumCol
                                            anchors.fill: parent; anchors.margins: window.s(14)
                                            spacing: window.s(6)
                                            Repeater {
                                                model: [
                                                    ["Time zone", (window.setupTz || "unchanged").replace(/_/g, " ")],
                                                    ["Keyboard", window.layoutCodes.map(c => window.layoutName(c)).join(", ")],
                                                    ["Apps", window.setupAdds.length || window.setupRemoves.length
                                                        ? (window.setupAdds.length ? "+" + window.setupAdds.length + " to install" : "") + (window.setupAdds.length && window.setupRemoves.length ? ", " : "") + (window.setupRemoves.length ? "−" + window.setupRemoves.length + " to remove" : "")
                                                        : "no changes"],
                                                    ["Private DNS", ((window.dnsModes.find(d => d.key === (window.net.dns || "auto")) || {}).label || "Automatic")],
                                                    ["Wi-Fi address", ({ preserve: "Real", stable: "Per network", random: "Every time" })[window.net.mac || "preserve"]]
                                                ]
                                                delegate: RowLayout {
                                                    required property var modelData
                                                    Layout.fillWidth: true
                                                    Text { Layout.preferredWidth: window.s(150); text: modelData[0]; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0 }
                                                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData[1]; font.family: "JetBrains Mono"; font.pixelSize: window.s(11); font.weight: Font.Bold; color: window.text }
                                                }
                                            }
                                        }
                                    }
                                    Text {
                                        Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                                        text: window.setupNeedsApply
                                              ? "Some of this needs a quick install. You can do it now (a few minutes, keep using your computer) or later from Settings → System."
                                              : "Everything's already applied."
                                        font.family: "JetBrains Mono"; font.pixelSize: window.s(11); color: window.subtext0
                                    }
                                    RowLayout {
                                        Layout.alignment: Qt.AlignHCenter
                                        spacing: window.s(10)
                                        Btn { visible: window.setupNeedsApply; label: "Later"; onClicked: window.finishSetup(false) }
                                        Btn { primary: true; label: window.setupNeedsApply ? "Install & finish" : "Start using Sakura"; icon: window.iCheck; onClicked: window.finishSetup(window.setupNeedsApply) }
                                    }
                                }
                            }
                        }

                        // footer
                        RowLayout {
                            Layout.fillWidth: true
                            visible: window.setupStep < window.setupStepNames.length - 1
                            spacing: window.s(10)
                            Btn { visible: window.setupStep > 0; label: "Back"; onClicked: window.setupBack() }
                            Item { Layout.fillWidth: true }
                            Text {
                                visible: window.setupStep > 1
                                text: "You can change all of this later in Settings"
                                font.family: "JetBrains Mono"; font.pixelSize: window.s(10); color: window.overlay1
                            }
                            Btn { visible: window.setupStep > 1; label: "Skip"; onClicked: { if (window.setupStep === 4) window.setupPicks = window.apps.slice(); window.setupNext(); } }
                            Btn {
                                primary: true
                                label: window.setupStep === 0 ? "Get started" : "Next"
                                enabled: window.setupStep !== 1 || setupNameField.text.trim() !== ""
                                onClicked: window.setupNext()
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
