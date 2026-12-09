import QtQuick
import Quickshell
import Quickshell.Io

// Runs a shell command every `cada` ms while `activo`, and emits its output. One at a time: runs never overlap.
// Demo mode: with COCKPIT_FIXTURES=<dir> set, a Lector that has a `fixture` name reads <dir>/<fixture> (or runs it, if it is
// executable, so counters can move) instead of running its command. This is how the screenshots are rendered, with sample data and no real machine behind them.
Item {
    id: l
    visible: false          // otherwise every Lector counts as one more slot in the tab's ColumnLayout
    property string orden: ""
    property string fixture: ""
    property int cada: 3000
    property bool activo: false
    readonly property string demoDir: Quickshell.env("COCKPIT_FIXTURES") || ""
    // Capture mode (to build fixtures from a real machine): COCKPIT_CAPTURE=<dir> copies each fixture-named command's output there.
    readonly property string capDir: Quickshell.env("COCKPIT_CAPTURE") || ""
    readonly property bool corriendo: p.running
    signal salida(string texto)
    function ahora() { if (!p.running) p.running = true }
    Process {
        id: p
        command: l.demoDir !== "" ? (l.fixture !== "" ? ["sh", "-c", "f=\"$1/$2\"; if [ -x \"$f\" ]; then \"$f\"; else cat \"$f\"; fi", "sh", l.demoDir, l.fixture] : ["true"])
               : (l.capDir !== "" && l.fixture !== "" ? ["sh", "-c", "( " + l.orden + " ) | tee \"" + l.capDir + "/" + l.fixture + "\""] : ["sh", "-c", l.orden])
        stdout: StdioCollector { onStreamFinished: l.salida(text) }
    }
    Timer { interval: l.demoDir !== "" ? Math.max(150, Math.round(l.cada / 8)) : l.cada; repeat: true; running: l.activo; triggeredOnStart: true; onTriggered: l.ahora() }
}
