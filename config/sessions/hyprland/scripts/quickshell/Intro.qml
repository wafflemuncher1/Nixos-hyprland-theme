// Sakura intro: plays the blossom animation full-screen right when Hyprland
// starts, then fades to your wallpaper and quits. intro.sh starts the bar,
// dock and the rest once this is gone. Only runs at login (exec-once), never
// when you unlock the screen. Click anywhere to skip.
import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: root
    readonly property int frames: 111
    readonly property int fps: 25
    readonly property string dir: Qt.resolvedUrl("sakura/assets/boot/")

    property int frame: 0
    property bool leaving: false
    property real fade: 1          // 1 = black screen, 0 = gone

    function finish() {
        if (leaving) return;
        leaving = true;
        fadeOut.start();
    }

    Timer {
        id: player
        interval: Math.round(1000 / root.fps)
        repeat: true
        running: true
        onTriggered: {
            if (root.frame < root.frames - 1) root.frame++;
            else { stop(); hold.start(); }
        }
    }
    Timer { id: hold; interval: 700; onTriggered: root.finish() }
    Timer { interval: 9000; running: true; onTriggered: root.finish() }   // never hang the login

    NumberAnimation {
        id: fadeOut
        target: root; property: "fade"; to: 0
        duration: 650; easing.type: Easing.InOutCubic
        onFinished: Qt.quit()
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            PanelWindow {
                id: win
                required property var modelData
                screen: modelData
                WlrLayershell.namespace: "sakura-intro"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                exclusionMode: ExclusionMode.Ignore
                anchors { top: true; bottom: true; left: true; right: true }
                color: "transparent"

                Rectangle {
                    anchors.fill: parent
                    color: "#000000"
                    opacity: root.fade

                    Image {
                        readonly property real w: Math.min(parent.width * 0.34, 915 * 1.25)
                        width: w
                        height: w * 645 / 915
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -parent.height * 0.04
                        source: root.dir + "frame-" + root.frame + ".png"
                        sourceSize.width: width
                        sourceSize.height: height
                        asynchronous: false      // swap frames instantly, no flicker
                        cache: false
                        smooth: true
                        scale: 1 + (1 - root.fade) * 0.04
                    }
                }

                MouseArea { anchors.fill: parent; onClicked: root.finish() }
            }
        }
    }
}
