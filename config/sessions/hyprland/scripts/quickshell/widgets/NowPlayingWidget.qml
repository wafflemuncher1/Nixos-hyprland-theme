import QtQuick
import Quickshell

Card {
    id: w
    property var opts: ({})
    property var media: ({ status: "none" })
    property real pos: 0                       // smooth position from the host
    readonly property bool has: media.status === "playing" || media.status === "paused"
    function fmt(t) { t = Math.max(0, Math.floor(t)); return Math.floor(t / 60) + ":" + ("0" + t % 60).slice(-2); }

    Row {
        anchors.fill: parent
        spacing: 16 * w.k
        Rectangle {
            id: artBox
            width: parent.height; height: width
            radius: 14 * w.k; clip: true
            color: Qt.rgba(w.c.surface1.r, w.c.surface1.g, w.c.surface1.b, 0.6)
            Image {
                id: art
                anchors.fill: parent
                source: w.has && w.media.art ? w.media.art : ""
                fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true
                sourceSize.width: 256; sourceSize.height: 256
                visible: status === Image.Ready
            }
            Text { anchors.centerIn: parent; visible: !art.visible; text: "󰎈"; font.family: "Iosevka Nerd Font"; font.pixelSize: 40 * w.k; color: w.c.pink }
        }
        Column {
            width: parent.width - artBox.width - parent.spacing
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6 * w.k
            Text { width: parent.width; elide: Text.ElideRight; text: w.has ? (w.media.title || "Unknown song") : "Nothing playing"; font.family: "JetBrains Mono"; font.pixelSize: 18 * w.k; font.weight: Font.Black; color: w.c.text }
            Text { width: parent.width; elide: Text.ElideRight; text: w.has ? (w.media.artist || w.media.player || "") : "Play something and it shows up here"; font.family: "JetBrains Mono"; font.pixelSize: 13 * w.k; color: w.c.subtext0 }
            Item { width: 1; height: 2 * w.k }
            Rectangle {
                width: parent.width; height: 5 * w.k; radius: height / 2
                color: Qt.rgba(w.c.text.r, w.c.text.g, w.c.text.b, 0.12)
                Rectangle {
                    width: w.media.length > 0 ? parent.width * Math.min(1, w.pos / w.media.length) : 0
                    height: parent.height; radius: height / 2; color: w.c.pink
                }
            }
            Row {
                width: parent.width
                Text { text: w.fmt(w.pos); font.family: "JetBrains Mono"; font.pixelSize: 11 * w.k; color: w.c.subtext0 }
                Item { width: parent.width - 2 * 46 * w.k; height: 1 }
                Text { width: 46 * w.k; horizontalAlignment: Text.AlignRight; text: w.media.length > 0 ? w.fmt(w.media.length) : ""; font.family: "JetBrains Mono"; font.pixelSize: 11 * w.k; color: w.c.subtext0 }
            }
            Row {
                spacing: 18 * w.k
                Repeater {
                    model: [["󰒮", "previous"], [w.media.status === "playing" ? "󰏤" : "󰐊", "play-pause"], ["󰒭", "next"]]
                    delegate: Text {
                        required property var modelData
                        text: modelData[0]; font.family: "Iosevka Nerd Font"; font.pixelSize: (modelData[1] === "play-pause" ? 30 : 22) * w.k
                        color: bMa.containsMouse ? w.c.pink : w.c.text
                        anchors.verticalCenter: parent.verticalCenter
                        MouseArea { id: bMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["playerctl", modelData[1]]) }
                    }
                }
            }
        }
    }
}
