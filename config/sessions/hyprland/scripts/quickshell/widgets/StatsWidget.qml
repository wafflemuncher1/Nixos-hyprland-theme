import QtQuick

Card {
    id: w
    property var opts: ({})
    property var stats: ({})
    readonly property var gauges: [
        { label: "CPU", v: stats.cpu || 0, txt: (stats.cpu || 0) + "%", col: w.c.pink },
        { label: "RAM", v: stats.ram || 0, txt: (stats.ramGb !== undefined ? stats.ramGb + "G" : "–"), col: w.c.mauve },
        { label: "TEMP", v: Math.min(100, stats.temp || 0), txt: stats.temp ? stats.temp + "°" : "–", col: (stats.temp || 0) > 80 ? w.c.red : w.c.peach },
        stats.battery >= 0 ? { label: "BATTERY", v: stats.battery, txt: stats.battery + "%", col: stats.battery < 20 ? w.c.red : w.c.green }
                           : { label: "DISK", v: stats.disk || 0, txt: (stats.disk || 0) + "%", col: w.c.blue }
    ]
    Row {
        anchors.centerIn: parent
        spacing: 12 * w.k
        Repeater {
            model: w.gauges
            delegate: Column {
                required property var modelData
                spacing: 6 * w.k
                Canvas {
                    id: ring
                    width: 66 * w.k; height: width
                    property real val: modelData.v
                    property color col: modelData.col
                    onValChanged: requestPaint(); onColChanged: requestPaint()
                    Behavior on val { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                    onPaint: {
                        let g = getContext("2d"), r = width / 2 - 5 * w.k;
                        g.reset(); g.lineWidth = 6 * w.k; g.lineCap = "round";
                        g.beginPath(); g.arc(width / 2, height / 2, r, 0.75 * Math.PI, 2.25 * Math.PI);
                        g.strokeStyle = Qt.rgba(w.c.text.r, w.c.text.g, w.c.text.b, 0.12); g.stroke();
                        g.beginPath(); g.arc(width / 2, height / 2, r, 0.75 * Math.PI, (0.75 + 1.5 * Math.max(0.001, val / 100)) * Math.PI);
                        g.strokeStyle = col; g.stroke();
                    }
                    Text { anchors.centerIn: parent; text: modelData.txt; font.family: "JetBrains Mono"; font.pixelSize: 14 * w.k; font.weight: Font.Black; color: w.c.text }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; font.family: "JetBrains Mono"; font.pixelSize: 10 * w.k; font.weight: Font.Black; color: w.c.subtext0 }
            }
        }
    }
}
