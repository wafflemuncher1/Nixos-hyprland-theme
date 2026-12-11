// A sticky note and a to-do list, saved only on this computer (sakura notes).
import QtQuick
import Quickshell

Card {
    id: w
    property var opts: ({})
    property var notes: ({ note: "", todos: [] })
    property bool editing: false
    signal changed()
    function run(args) { Quickshell.execDetached(["sakura", "notes"].concat(args)); refreshSoon.restart(); }
    Timer { id: refreshSoon; interval: 250; onTriggered: w.changed() }
    Timer { id: saveNote; interval: 700; onTriggered: w.run(["note", noteEdit.text]) }

    Column {
        anchors.fill: parent
        spacing: 10 * w.k
        Text { text: "Notes"; font.family: "JetBrains Mono"; font.pixelSize: 15 * w.k; font.weight: Font.Black; color: w.c.pink }
        Rectangle {
            width: parent.width; height: Math.max(54 * w.k, parent.height * 0.3)
            radius: 10 * w.k
            color: Qt.rgba(w.c.surface0.r, w.c.surface0.g, w.c.surface0.b, 0.45)
            Flickable {
                anchors.fill: parent; anchors.margins: 8 * w.k
                contentHeight: noteEdit.contentHeight; clip: true
                TextEdit {
                    id: noteEdit
                    width: parent.width
                    enabled: !w.editing
                    wrapMode: TextEdit.Wrap
                    font.family: "JetBrains Mono"; font.pixelSize: 12 * w.k; color: w.c.text
                    selectionColor: Qt.rgba(w.c.pink.r, w.c.pink.g, w.c.pink.b, 0.4)
                    Component.onCompleted: text = w.notes.note || ""
                    onTextChanged: if (activeFocus) saveNote.restart()
                    Connections { target: w; function onNotesChanged() { if (!noteEdit.activeFocus) noteEdit.text = w.notes.note || ""; } }
                    Text { visible: !noteEdit.text && !noteEdit.activeFocus; text: "Write something…"; font: noteEdit.font; color: w.c.overlay1 }
                }
            }
        }
        ListView {
            width: parent.width
            height: parent.height - y - addBox.height - 10 * w.k
            clip: true
            spacing: 2 * w.k
            model: w.notes.todos || []
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                width: ListView.view.width; height: 28 * w.k
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 9 * w.k
                    Rectangle {
                        width: 16 * w.k; height: width; radius: 5 * w.k
                        anchors.verticalCenter: parent.verticalCenter
                        color: row.modelData.done ? w.c.pink : "transparent"
                        border.width: row.modelData.done ? 0 : 2; border.color: w.c.overlay1
                        Text { anchors.centerIn: parent; visible: row.modelData.done; text: "✓"; font.pixelSize: 11 * w.k; font.weight: Font.Black; color: w.c.crust }
                    }
                    Text {
                        width: row.width - 60 * w.k; elide: Text.ElideRight
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.t
                        font.family: "JetBrains Mono"; font.pixelSize: 12 * w.k; font.strikeout: row.modelData.done
                        color: row.modelData.done ? w.c.overlay1 : w.c.text
                    }
                }
                MouseArea { anchors.fill: parent; anchors.rightMargin: 26 * w.k; enabled: !w.editing; cursorShape: Qt.PointingHandCursor; onClicked: w.run(["toggle", String(row.index)]) }
                Text {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    text: "×"; font.pixelSize: 16 * w.k; color: xMa.containsMouse ? w.c.red : w.c.overlay0
                    MouseArea { id: xMa; anchors.fill: parent; anchors.margins: -5; enabled: !w.editing; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.run(["remove", String(row.index)]) }
                }
            }
        }
        Rectangle {
            id: addBox
            width: parent.width; height: 32 * w.k; radius: 10 * w.k
            color: Qt.rgba(w.c.surface0.r, w.c.surface0.g, w.c.surface0.b, 0.45)
            border.width: 1; border.color: addIn.activeFocus ? w.c.pink : "transparent"
            TextInput {
                id: addIn
                anchors.fill: parent; anchors.leftMargin: 10 * w.k; anchors.rightMargin: 10 * w.k
                verticalAlignment: TextInput.AlignVCenter
                enabled: !w.editing
                font.family: "JetBrains Mono"; font.pixelSize: 12 * w.k; color: w.c.text
                maximumLength: 200
                onAccepted: { if (text.trim() !== "") { w.run(["add", text.trim()]); text = ""; } }
                Text { visible: !addIn.text && !addIn.activeFocus; anchors.verticalCenter: parent.verticalCenter; text: "+ Add a to-do"; font: addIn.font; color: w.c.overlay1 }
            }
        }
    }
}
