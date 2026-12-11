// Synced lyrics from lrclib.net, the current line big and bright.
import QtQuick

Card {
    id: w
    property var opts: ({})
    property var media: ({ status: "none" })
    property var lyrics: ({ lines: [] })
    property real pos: 0
    readonly property var lines: (lyrics.lines || []).filter(l => l.l !== undefined)
    readonly property int cur: {
        let i = -1;
        for (let j = 0; j < lines.length; j++) { if (lines[j].t <= pos + 0.25) i = j; else break; }
        return i;
    }

    Text {
        visible: w.lines.length === 0
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        text: !(w.media.status === "playing" || w.media.status === "paused") ? "Lyrics show up here while music plays"
              : w.lyrics.instrumental ? "♪ Instrumental ♪"
              : w.lyrics.loading ? "Finding lyrics…"
              : "No synced lyrics for this song"
        font.family: "JetBrains Mono"; font.pixelSize: 15 * w.k; color: w.c.subtext0
    }

    ListView {
        id: list
        visible: w.lines.length > 0
        anchors.fill: parent
        clip: true
        interactive: false
        model: w.lines
        spacing: 8 * w.k
        currentIndex: Math.max(0, w.cur)
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: height / 2 - 20 * w.k
        preferredHighlightEnd: height / 2 + 20 * w.k
        highlightMoveDuration: 380
        delegate: Text {
            required property var modelData
            required property int index
            width: list.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: modelData.l === "" ? "♪" : modelData.l
            font.family: "JetBrains Mono"
            font.pixelSize: (index === w.cur ? 21 : 15) * w.k
            font.weight: index === w.cur ? Font.Black : Font.Normal
            color: index === w.cur ? w.c.pink : w.c.text
            opacity: index === w.cur ? 1 : Math.max(0.18, 0.6 - Math.abs(index - w.cur) * 0.14)
            Behavior on font.pixelSize { NumberAnimation { duration: 200 } }
            Behavior on opacity { NumberAnimation { duration: 250 } }
        }
    }
}
