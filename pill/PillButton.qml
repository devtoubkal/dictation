// Small Catppuccin-tinted action button: copies `copyText` with wl-copy and flashes a confirmation.
import QtQuick
import Quickshell

Rectangle {
    id: btn

    property string label: "Bouton"
    property string copyText: ""
    property var command: []
    property string doneLabel: Qt.locale().name.startsWith("fr") ? "Copié ✓" : "Copied ✓"
    property bool enabled: true
    property string shownLabel: label
    property color ink: "#1e1e2e"

    width: btnLabel.implicitWidth + 28
    height: 30
    radius: 15
    opacity: enabled ? 1 : 0.45
    color: btnArea.containsMouse && enabled ? "#33f5c2e7" : "#241e1e2e"
    border.width: 1
    border.color: "#1a1e1e2e"

    onLabelChanged: shownLabel = label

    Text {
        id: btnLabel
        anchors.centerIn: parent
        color: btn.ink
        font.pixelSize: 12
        text: btn.shownLabel
    }

    MouseArea {
        id: btnArea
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
            btn.shownLabel = btn.doneLabel;
            resetTimer.restart();
        }
    }

    Timer {
        id: resetTimer
        interval: 1400
        onTriggered: btn.shownLabel = btn.label
    }
}
