// Glass card every widget sits in. Hyprland blurs what's behind it
// (layerrule for the sakura-widgets namespace).
import QtQuick

Rectangle {
    id: card
    property var c                    // theme colors
    property real k: 1                // size factor
    property bool glass: true
    default property alias content: inner.data
    radius: 22 * k
    readonly property real bgA: c.cardAlpha !== undefined ? c.cardAlpha : 0.55
    color: glass && bgA > 0 ? Qt.rgba(c.base.r, c.base.g, c.base.b, bgA) : "transparent"
    border.width: glass && bgA > 0 ? 1 : 0
    border.color: Qt.rgba(c.text.r, c.text.g, c.text.b, 0.08)
    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: 18 * card.k
    }
}
