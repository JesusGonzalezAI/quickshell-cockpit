// Demo renderer: shows each tab in a plain window with sample data (fixtures/) and saves one PNG per tab, then quits.
//   COCKPIT_FIXTURES=$PWD/fixtures COCKPIT_THEME=/nonexistent QT_QPA_PLATFORM=offscreen \
//   COCKPIT_OUT=/tmp/shots qs -p demo.qml
// The tabs live in ./cockpit (imported below).
import QtQuick
import Quickshell
import "cockpit"

ShellRoot {
    id: root
    readonly property string outDir: Quickshell.env("COCKPIT_OUT") || "/tmp"
    readonly property var cuales: (Quickshell.env("COCKPIT_TABS") || "energia,red,funciones,sistema,grafica,memoria,sesiones").split(",")
    property int paso: 0

    FloatingWindow {
        id: win
        visible: true
        implicitWidth: 1280; implicitHeight: Number(Quickshell.env("COCKPIT_H") || 1100)
        color: "#000000"
        Cockpit {
            id: cab
            anchors.fill: parent
            seccion: root.cuales[0]
            lNpu: ({ activo: true, pct: 18, mhz: 760, max_mhz: 1900, mem_gb: 4.1 })
            lGrafica: "libre"
        }
        Timer {
            id: tic
            interval: 9000; running: true; repeat: true
            onTriggered: {
                cab.grabToImage(function(r) {
                    r.saveToFile(root.outDir + "/" + root.cuales[root.paso] + ".png")
                    root.paso++
                    if (root.paso >= root.cuales.length) Qt.quit()
                    else cab.seccion = root.cuales[root.paso]
                })
            }
        }
    }
}
