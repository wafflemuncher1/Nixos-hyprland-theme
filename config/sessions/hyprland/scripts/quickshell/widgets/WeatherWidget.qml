import QtQuick

Card {
    id: w
    property var opts: ({})
    property var weather: ({})
    readonly property string u: weather.units === "c" ? "°C" : "°F"

    Text {
        visible: !w.weather.city
        anchors.centerIn: parent
        width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        text: w.weather.error || (w.opts.city ? "Loading weather…" : "Pick your city: Super + Shift + W, then the gear on this widget")
        font.family: "JetBrains Mono"; font.pixelSize: 14 * w.k; color: w.c.subtext0
    }

    Column {
        visible: !!w.weather.city
        anchors.fill: parent
        spacing: 10 * w.k
        Row {
            spacing: 14 * w.k
            Text { text: w.weather.icon || ""; font.family: "Iosevka Nerd Font"; font.pixelSize: 54 * w.k; color: w.c.pink; anchors.verticalCenter: parent.verticalCenter }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: (w.weather.temp !== undefined ? w.weather.temp : "–") + w.u; font.family: "JetBrains Mono"; font.pixelSize: 40 * w.k; font.weight: Font.Light; color: w.c.text }
                Text { text: (w.weather.desc || "") + "  ·  " + (w.weather.city || ""); font.family: "JetBrains Mono"; font.pixelSize: 13 * w.k; font.weight: Font.Bold; color: w.c.subtext0 }
            }
        }
        Text {
            text: "Feels " + w.weather.feels + w.u + "   💧 " + w.weather.humidity + "%   " + w.weather.wind + (w.weather.units === "c" ? " km/h" : " mph")
            font.family: "JetBrains Mono"; font.pixelSize: 12 * w.k; color: w.c.subtext0
        }
        Row {
            spacing: 6 * w.k
            Repeater {
                model: (w.weather.days || []).slice(1, 5)
                delegate: Rectangle {
                    required property var modelData
                    width: (w.width - 36 * w.k - 18 * w.k) / 4; height: 62 * w.k; radius: 12 * w.k
                    color: Qt.rgba(w.c.surface0.r, w.c.surface0.g, w.c.surface0.b, 0.5)
                    Column {
                        anchors.centerIn: parent
                        spacing: 1 * w.k
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(new Date(modelData.day + "T12:00:00"), "ddd"); font.family: "JetBrains Mono"; font.pixelSize: 11 * w.k; font.weight: Font.Bold; color: w.c.subtext0 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.icon; font.family: "Iosevka Nerd Font"; font.pixelSize: 18 * w.k; color: w.c.text }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.hi + "° " + modelData.lo + "°"; font.family: "JetBrains Mono"; font.pixelSize: 10 * w.k; color: w.c.text }
                    }
                }
            }
        }
    }
}
