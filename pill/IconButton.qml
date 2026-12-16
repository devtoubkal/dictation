// Compact icon button for the pill header (Catppuccin ink on the pink pill).
// Either copies `copyText` (wl-copy) or runs `command`; flashes `doneGlyph` on success.
import QtQuick
import Quickshell

Rectangle {
    id: btn

    property string glyph: "◼"
    property string doneGlyph: "✓"
    property color glyphColor: "#1e1e2e"
    property var command: []
    property string copyText: ""
    property bool enabled: true
    property string shownGlyph: glyph
    property bool copyIcon: false // drawn, because ⧉ is missing from most sans fonts

    width: 26
    height: 26
    radius: 13
    opacity: enabled ? 1 : 0.35
    color: area.containsMouse && enabled ? "#2d1e1e2e" : "transparent"

    onGlyphChanged: shownGlyph = glyph

    Text {
        anchors.centerIn: parent
        visible: !btn.copyIcon
        text: btn.shownGlyph
        color: btn.glyphColor
        font.pixelSize: 12
    }

    Item {
        anchors.centerIn: parent
        visible: btn.copyIcon
        width: 13
        height: 13

        Rectangle {
            x: 0
            y: 0
            width: 9
            height: 10
            radius: 2
            color: "transparent"
            border.width: 1.2
            border.color: btn.glyphColor
            opacity: 0.85
        }

        Rectangle {
            x: 4
            y: 3
            width: 9
            height: 10
            radius: 2
            color: "#f5c2e7"
            border.width: 1.2
            border.color: btn.glyphColor
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (!btn.enabled)
                return;
            if (btn.command.length > 0)
                Quickshell.execDetached(btn.command);
            else if (btn.copyText !== "")
                Quickshell.execDetached(["wl-copy", btn.copyText]);
            btn.shownGlyph = btn.doneGlyph;
            resetTimer.restart();
        }
    }

    Timer {
        id: resetTimer
        interval: 1200
        onTriggered: btn.shownGlyph = btn.glyph
    }
}
