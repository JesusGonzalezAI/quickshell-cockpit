// Cockpit as a Quickshell overlay panel. Run with:  qs -p /path/to/cockpit/shell.qml   (or qs -c cockpit after copying the folder to ~/.config/quickshell/cockpit)
// Toggle it from your compositor:  qs -c cockpit ipc call panel alternar     (bind it to Super+K in niri)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root
    property bool abierta: false

    IpcHandler {
        target: "panel"
        function abrir(): void { root.abierta = true }
        function cerrar(): void { root.abierta = false }
        function alternar(): void { root.abierta = !root.abierta }
        function seccion(nombre: string): void { cab.seccion = nombre }
    }

    PanelWindow {
        id: win
        visible: root.abierta
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "cockpit"
        WlrLayershell.keyboardFocus: root.abierta ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None   // OnDemand, never Exclusive: a hung panel must not trap the keyboard
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }

        readonly property real u: Math.max(1, Math.min(1.7, height / 1440, width / 1350))
        Rectangle { anchors.fill: parent; color: Tema.velo }
        MouseArea { anchors.fill: parent; onClicked: root.abierta = false }

        Cockpit {
            id: cab
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.95 / win.u, 1280)
            height: Math.min(parent.height * 0.95 / win.u, 1100)
            scale: win.u
            focus: root.abierta
            Keys.onEscapePressed: root.abierta = false
        }
    }
}
