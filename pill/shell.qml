// Floating dictation pill for dictate.
//
//   collapsed : red pulsing dot · chrono · word count        (click to open)
//   expanded  : same header + everything dictated so far, scrollable,
//               with Stop, Copy all, Copy selection (drag to select) and ✕ (close).
//
// State: $XDG_RUNTIME_DIR/dictate.state — {"on","words","secs","text","until"}
// written by the script at 4 Hz. `"open": true` is accepted so the panel can be opened for a test.
// Palette: Catppuccin Mocha (pink f5c2e7, rosewater f5e0dc, red f38ba8, text 1e1e2e, muted 6c7086).
//
// Run with: quickshell -c dictation-pill   (systemd unit: dictation-pill.service)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    // French on a French desktop, English everywhere else.
    readonly property bool fr: Qt.locale().name.startsWith("fr")

    property bool recording: false
    property bool expanded: false
    property int seconds: 0
    property int words: 0
    property string transcript: ""
    property double until: 0
    property bool dismissed: false // ✕ was pressed: stay hidden until a new take starts

    readonly property color pink: "#f5c2e7"
    readonly property color rosewater: "#f5e0dc"
    readonly property color ink: "#1e1e2e"
    readonly property color red: "#f38ba8"
    readonly property color muted: "#6c7086"

    readonly property bool show: recording || (transcript.length > 0 && Date.now() / 1000 < until)
    readonly property string statePath: Quickshell.env("XDG_RUNTIME_DIR") + "/dictate.state"
    readonly property string chrono: Math.floor(seconds / 60) + ":" + (seconds % 60 < 10 ? "0" : "") + (seconds % 60)

    function apply(raw) {
        try {
            const d = JSON.parse(raw);
            const wasRecording = root.recording;
            root.recording = d.on === true;
            root.seconds = d.secs || 0;
            root.words = d.words || 0;
            root.dismissed = root.recording ? false : root.dismissed;
            root.transcript = root.dismissed ? "" : (d.text || "");
            root.until = d.until || 0;
            if (root.recording && !wasRecording)
                root.expanded = false; // new session starts collapsed
            if (d.open === true)
                root.expanded = true;
        } catch (e) {
            // half-written file: keep the last good state
        }
    }

    function stopDictation() {
        Quickshell.execDetached(["dictate", "--stop"]);
    }

    function close() {
        if (root.recording)
            root.stopDictation(); // same path as the keybind: flush, then on:false
        root.recording = false;
        root.transcript = "";
        root.until = 0;
        root.expanded = false;
        root.dismissed = true; // the lingering state must not pop it back
    }

    FileView {
        id: state
        path: root.statePath
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.apply(state.text())
    }

    // the script replaces the file atomically, which breaks the inode watch: poll instead
    Timer {
        interval: 250
        running: true
        repeat: true
        onTriggered: {
            state.reload();
            if (!root.recording && root.transcript.length > 0 && Date.now() / 1000 >= root.until)
                root.transcript = "";
        }
    }

    PanelWindow {
        id: window
        visible: root.show
        color: "transparent"
        anchors.bottom: true
        margins.bottom: 48
        implicitHeight: root.expanded ? 38 + 8 + panel.height : 38
        implicitWidth: root.expanded ? 580 : headerRow.implicitWidth + actionsRow.implicitWidth + 84
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "dictate"
        WlrLayershell.keyboardFocus: root.expanded ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        Column {
            anchors.fill: parent
            spacing: 8

            // ── header: the pill itself ───────────────────────────────────────
            Rectangle {
                width: parent.width
                height: 38
                radius: 19
                color: root.pink
                border.width: 1
                border.color: "#1a1e1e2e"

                Row {
                    id: headerRow
                    anchors.left: parent.left
                    anchors.leftMargin: 18
                    anchors.right: actionsRow.left
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12

                    Item {
                        width: 12
                        height: 12
                        anchors.verticalCenter: parent.verticalCenter

                        // soft halo, breathing
                        Rectangle {
                            anchors.centerIn: parent
                            width: 12
                            height: 12
                            radius: 6
                            color: root.recording ? root.red : root.muted
                            opacity: 0.25
                            scale: 0.9

                            SequentialAnimation on scale {
                                running: root.recording
                                loops: Animation.Infinite
                                NumberAnimation { to: 1.5; duration: 900; easing.type: Easing.OutQuad }
                                NumberAnimation { to: 0.9; duration: 0 }
                            }

                            SequentialAnimation on opacity {
                                running: root.recording
                                loops: Animation.Infinite
                                NumberAnimation { to: 0.05; duration: 900; easing.type: Easing.OutQuad }
                                NumberAnimation { to: 0.25; duration: 0 }
                            }
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 9
                            height: 9
                            radius: 4.5
                            color: root.recording ? root.red : root.muted

                            SequentialAnimation on opacity {
                                running: root.recording
                                loops: Animation.Infinite
                                NumberAnimation { to: 0.35; duration: 650; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1.0; duration: 650; easing.type: Easing.InOutSine }
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.ink
                        font.pixelSize: 14
                        font.bold: true
                        font.letterSpacing: 0.5
                        text: root.chrono
                    }

                    Rectangle {
                        width: 1
                        height: 14
                        color: "#1f1e1e2e"
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.ink
                        opacity: 0.7
                        font.pixelSize: 13
                        text: root.words + (root.fr ? (root.words === 1 ? " mot" : " mots") : (root.words === 1 ? " word" : " words"))
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.ink
                        opacity: 0.45
                        font.pixelSize: 11
                        text: root.expanded ? "▾" : "▴"
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.expanded = !root.expanded
                }

                Row {
                    id: actionsRow
                    anchors.right: closeBtn.left
                    anchors.rightMargin: 2
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    IconButton {
                        visible: root.recording
                        glyph: "■"
                        command: ["dictate", "--stop"]
                    }

                    IconButton {
                        visible: !root.recording
                        enabled: root.transcript.length > 0
                        glyph: "▶"
                        command: ["dictate", "--resume"]
                    }

                    IconButton {
                        enabled: root.transcript.length > 0
                        copyIcon: true
                        copyText: root.transcript
                    }
                }

                // ✕ always on top of the header click area
                Rectangle {
                    id: closeBtn
                    width: 22
                    height: 22
                    radius: 11
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    color: closeArea.containsMouse ? "#2d1e1e2e" : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        color: root.ink
                        opacity: 0.55
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }
            }

            // ── transcript panel, opens upwards ──────────────────────────────
            Rectangle {
                id: panel
                width: parent.width
                // fit the transcript, capped; 38 = margins and spacing
                height: root.expanded ? Math.min(330, Math.max(96, body.contentHeight + actionRow.height + 38)) : 0
                visible: root.expanded
                radius: 18
                color: root.rosewater
                border.width: 1
                border.color: "#1a1e1e2e"

                Column {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    Flickable {
                        width: parent.width
                        height: parent.height - actionRow.height - parent.spacing
                        clip: true
                        contentHeight: body.contentHeight
                        boundsBehavior: Flickable.StopAtBounds

                        TextEdit {
                            id: body
                            width: parent.width
                            text: root.transcript
                            readOnly: true
                            selectByMouse: true
                            wrapMode: TextEdit.Wrap
                            color: root.ink
                            selectionColor: root.pink
                            selectedTextColor: root.ink
                            font.pixelSize: 13
                            onTextChanged: if (root.expanded) forceActiveFocus()
                        }
                    }

                    // ── actions ──────────────────────────────────────────────
                    Row {
                        id: actionRow
                        spacing: 8

                        // Stop: same as the keybind, it just asks the script to stop
                        Rectangle {
                            visible: root.recording
                            width: stopLabel.implicitWidth + 28
                            height: 30
                            radius: 15
                            color: stopArea.containsMouse ? "#ef7f9b" : root.red

                            Text {
                                id: stopLabel
                                anchors.centerIn: parent
                                text: root.fr ? "■  Arrêter" : "■  Stop"
                                color: root.ink
                                font.pixelSize: 12
                                font.bold: true
                            }

                            MouseArea {
                                id: stopArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.stopDictation()
                            }
                        }

                        // Resume: continue the transcript that is still on screen
                        PillButton {
                            visible: !root.recording
                            enabled: root.transcript.length > 0
                            label: root.fr ? "▶  Reprendre" : "▶  Resume"
                            doneLabel: root.fr ? "Reprise…" : "Resuming…"
                            command: ["dictate", "--resume"]
                            ink: root.ink
                        }

                        PillButton {
                            label: root.fr ? "Tout copier" : "Copy all"
                            ink: root.ink
                            copyText: root.transcript
                        }

                        PillButton {
                            label: root.fr ? "Copier la sélection" : "Copy selection"
                            ink: root.ink
                            copyText: body.selectedText
                            enabled: body.selectedText.length > 0
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            color: root.ink
                            opacity: 0.45
                            font.pixelSize: 11
                            text: root.recording ? (root.fr ? "dicte, le texte s'ajoute en direct" : "keep talking, text is added live")
                                                : (root.fr ? "Reprendre continue ce texte" : "Resume continues this text")
                        }
                    }
                }
            }
        }
    }
}
