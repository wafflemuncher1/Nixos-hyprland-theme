import QtQuick

Card {
    id: w
    property var opts: ({})
    property date now: new Date()
    Timer { interval: 60000; running: true; repeat: true; onTriggered: w.now = new Date() }
    readonly property bool mon: w.opts.weekStart === "mon"
    readonly property var cells: {
        let y = now.getFullYear(), m = now.getMonth();
        let first = new Date(y, m, 1).getDay(); if (mon) first = (first + 6) % 7;
        let days = new Date(y, m + 1, 0).getDate(), out = [];
        for (let i = 0; i < 42; i++) { let d = i - first + 1; out.push(d >= 1 && d <= days ? d : 0); }
        return out;
    }

    Column {
        anchors.fill: parent
        spacing: 10 * w.k
        Row {
            width: parent.width
            Text { text: Qt.formatDate(w.now, "MMMM"); font.family: "JetBrains Mono"; font.pixelSize: 22 * w.k; font.weight: Font.Black; color: w.c.text }
            Text { text: "  " + w.now.getFullYear(); font.family: "JetBrains Mono"; font.pixelSize: 22 * w.k; color: w.c.pink; font.weight: Font.Light }
        }
        Grid {
            columns: 7
            spacing: 0
            Repeater {
                model: w.mon ? ["M", "T", "W", "T", "F", "S", "S"] : ["S", "M", "T", "W", "T", "F", "S"]
                delegate: Text {
                    required property var modelData
                    width: (w.width - 36 * w.k) / 7; height: 22 * w.k
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData; font.family: "JetBrains Mono"; font.pixelSize: 11 * w.k; font.weight: Font.Black; color: w.c.overlay1
                }
            }
            Repeater {
                model: w.cells
                delegate: Item {
                    required property var modelData
                    readonly property bool today: modelData === w.now.getDate()
                    width: (w.width - 36 * w.k) / 7; height: 30 * w.k
                    Rectangle { anchors.centerIn: parent; width: 26 * w.k; height: width; radius: width / 2; color: w.c.pink; visible: parent.today }
                    Text {
                        anchors.centerIn: parent
                        text: modelData > 0 ? modelData : ""
                        font.family: "JetBrains Mono"; font.pixelSize: 12 * w.k; font.weight: parent.today ? Font.Black : Font.Normal
                        color: parent.today ? w.c.crust : w.c.text
                    }
                }
            }
        }
    }
}
