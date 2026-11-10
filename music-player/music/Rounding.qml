import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Hyprland's live corner rounding, so the wallpaper cards match your windows.
// Adapted from elifouts/Dotfiles (GPL-3.0). Falls back to 10 if hyprctl can't answer.
Scope {
    id: r

    property real value: 10

    function refresh() { proc.running = true }
    Component.onCompleted: refresh()

    Process {
        id: proc
        command: ["hyprctl", "-j", "getoption", "decoration:rounding"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const d = JSON.parse(text); if (typeof d.int === "number") r.value = d.int } catch (e) {}
            }
        }
    }

    // Re-read when Hyprland reloads its config.
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "configreloaded") r.refresh() }
    }
}
