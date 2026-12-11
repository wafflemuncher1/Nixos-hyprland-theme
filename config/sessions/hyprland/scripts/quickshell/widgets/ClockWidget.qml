import QtQuick

Card {
    id: w
    property var opts: ({})
    readonly property string style: opts.style || "digital"
    readonly property bool h24: opts.h24 === true
    readonly property bool secs: opts.seconds === true
    property date now: new Date()
    Timer { interval: w.secs || w.style === "analog" ? 1000 : 10000; running: true; repeat: true; triggeredOnStart: true; onTriggered: w.now = new Date() }

    function words(d) {
        const n = ["twelve", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"];
        let h = d.getHours() % 12, m = Math.round(d.getMinutes() / 5) * 5;
        if (m === 60) { m = 0; h = (h + 1) % 12; }
        let next = n[(h + 1) % 12], cur = n[h];
        switch (m) {
            case 0: return "It's " + cur + "\no'clock";
            case 15: return "It's quarter\npast " + cur;
            case 30: return "It's half\npast " + cur;
            case 45: return "It's quarter\nto " + next;
            default: return m < 30 ? "It's " + (m === 20 ? "twenty" : m === 25 ? "twenty-five" : m === 10 ? "ten" : "five") + "\npast " + cur
                                   : "It's " + (m === 40 ? "twenty" : m === 35 ? "twenty-five" : m === 50 ? "ten" : "five") + "\nto " + next;
        }
    }

    // digital
    Column {
        visible: w.style === "digital"
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2 * w.k
        Row {
            spacing: 6 * w.k
            Text {
                text: Qt.formatTime(w.now, w.h24 ? "HH:mm" : "h:mm")
                font.family: "JetBrains Mono"; font.pixelSize: 72 * w.k; font.weight: Font.Light
                color: w.c.text
            }
            Column {
                anchors.bottom: parent.bottom; anchors.bottomMargin: 14 * w.k
                Text { visible: w.secs; text: Qt.formatTime(w.now, "ss"); font.family: "JetBrains Mono"; font.pixelSize: 20 * w.k; color: w.c.pink }
                Text { visible: !w.h24; text: Qt.formatTime(w.now, "AP"); font.family: "JetBrains Mono"; font.pixelSize: 16 * w.k; font.weight: Font.Bold; color: w.c.subtext0 }
            }
        }
        Text { text: Qt.formatDate(w.now, "dddd, MMMM d"); font.family: "JetBrains Mono"; font.pixelSize: 17 * w.k; color: w.c.pink; font.weight: Font.Bold }
    }

    // analog
    Row {
        visible: w.style === "analog"
        anchors.verticalCenter: parent.verticalCenter
        spacing: 20 * w.k
        Canvas {
            id: face
            width: 124 * w.k; height: width
            property date t: w.now
            onTChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), r = width / 2;
                g.reset(); g.translate(r, r);
                g.beginPath(); g.arc(0, 0, r - 2, 0, Math.PI * 2);
                g.fillStyle = Qt.rgba(w.c.crust.r, w.c.crust.g, w.c.crust.b, 0.5); g.fill();
                g.lineWidth = 2; g.strokeStyle = Qt.rgba(w.c.text.r, w.c.text.g, w.c.text.b, 0.15); g.stroke();
                for (let i = 0; i < 12; i++) {
                    let a = i * Math.PI / 6;
                    g.beginPath(); g.moveTo(Math.sin(a) * (r - 8), -Math.cos(a) * (r - 8)); g.lineTo(Math.sin(a) * (r - (i % 3 === 0 ? 18 : 13)), -Math.cos(a) * (r - (i % 3 === 0 ? 18 : 13)));
                    g.lineWidth = i % 3 === 0 ? 3 : 1.5; g.strokeStyle = w.c.subtext0; g.stroke();
                }
                let h = t.getHours() % 12 + t.getMinutes() / 60, m = t.getMinutes() + t.getSeconds() / 60, s = t.getSeconds();
                function hand(a, len, wd, col) { g.beginPath(); g.moveTo(0, 0); g.lineTo(Math.sin(a) * len, -Math.cos(a) * len); g.lineWidth = wd; g.lineCap = "round"; g.strokeStyle = col; g.stroke(); }
                hand(h * Math.PI / 6, r * 0.5, 5, w.c.text);
                hand(m * Math.PI / 30, r * 0.74, 3.5, w.c.text);
                if (w.secs) hand(s * Math.PI / 30, r * 0.8, 1.5, w.c.pink);
                g.beginPath(); g.arc(0, 0, 4, 0, Math.PI * 2); g.fillStyle = w.c.pink; g.fill();
            }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4 * w.k
            Text { text: Qt.formatDate(w.now, "dddd"); font.family: "JetBrains Mono"; font.pixelSize: 26 * w.k; font.weight: Font.Black; color: w.c.text }
            Text { text: Qt.formatDate(w.now, "MMMM d"); font.family: "JetBrains Mono"; font.pixelSize: 18 * w.k; color: w.c.pink; font.weight: Font.Bold }
            Text { text: Qt.formatTime(w.now, w.h24 ? "HH:mm" : "h:mm AP"); font.family: "JetBrains Mono"; font.pixelSize: 15 * w.k; color: w.c.subtext0 }
        }
    }

    // words
    Column {
        visible: w.style === "words"
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8 * w.k
        Text { text: w.words(w.now); font.family: "JetBrains Mono"; font.pixelSize: 36 * w.k; font.weight: Font.Black; color: w.c.text; lineHeight: 0.95 }
        Text { text: Qt.formatDate(w.now, "dddd, MMMM d").toLowerCase(); font.family: "JetBrains Mono"; font.pixelSize: 15 * w.k; color: w.c.pink; font.weight: Font.Bold }
    }
}
