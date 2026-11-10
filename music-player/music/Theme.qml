import QtQuick
import Quickshell
import Quickshell.Io

// Palette and motion for the music player (used as `Theme { id: look }` in shell.qml).
// Adapted from elifouts/Dotfiles (GPL-3.0).
// The colours follow the album cover: art-color.py writes ~/.cache/music-player/palette.json
// whenever the cover changes, and the player calls reload() when it is done.
Scope {
    id: root

    // Needs a Nerd Font: the buttons are font glyphs. The installer picks one that is installed.
    readonly property string sans: "FantasqueSansM Nerd Font Propo"
    readonly property int pad: 14
    readonly property int fast: 160
    // Shared motion: everything that moves into place uses the same curve.
    readonly property int move: 280
    readonly property var settle: [0.2, 0.9, 0.3, 1, 1, 1]

    function reload() { paletteFile.reload() }

    FileView {
        id: paletteFile
        path: Quickshell.env("HOME") + "/.cache/music-player/palette.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    readonly property var pal: {
        try { return JSON.parse(paletteFile.text()) } catch (e) { return null }
    }

    // Used until the first cover has been analysed, or if anything about it fails.
    readonly property var defaultSpectrum: ["#5f87af", "#8fd3ff", "#c3a6ff", "#87afd7", "#9fe0d0"]

    readonly property color accent: pal ? pal.accent : "#8fd3ff"
    readonly property color fg: pal ? pal.fg : "#c7c6c2"
    readonly property color bright: pal ? pal.bright : "#ffffff"
    readonly property color bg: pal ? pal.bg : "#101418"
    // Derived from the text colour so it stays readable on every palette.
    readonly property color dim: Qt.rgba(fg.r, fg.g, fg.b, 0.5)
    readonly property color warn: "#e06c75"
    // The visualizer's gradient, left to right.
    readonly property var spectrum: pal && pal.spectrum && pal.spectrum.length > 1 ? pal.spectrum : defaultSpectrum

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a)
    }

    // A color f (0-1) of the way along a list of stops.
    function along(stops, f) {
        if (!stops || stops.length === 0) return accent
        if (stops.length === 1) return stops[0]
        const x = Math.max(0, Math.min(1, f)) * (stops.length - 1)
        const i = Math.min(stops.length - 2, Math.floor(x))
        const a = Qt.color(stops[i]), b = Qt.color(stops[i + 1]), m = x - i
        return Qt.rgba(a.r + (b.r - a.r) * m, a.g + (b.g - a.g) * m, a.b + (b.b - a.b) * m, 1)
    }
}
