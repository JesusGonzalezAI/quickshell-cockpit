import QtQuick
import QtQuick.Layouts

// The cockpit window content: a narrow tab rail on the left, the selected tab on the right, a help bar at the bottom.
// Used by shell.qml (overlay panel, toggled by IPC) and by demo/demo.qml (plain window, for screenshots).
// Everything is drawn in "laptop pixels" (about 1280 x 1100) and the caller scales it with `u`.
Rectangle {
    id: cab
    property string seccion: "energia"
    property bool abierta: true
    // Shared state the tabs read (the "r" of the original panel). NPU = the laptop's AI chip; `lGrafica` = what the iGPU is busy with.
    property var    lNpu: ({ activo: false })
    property string lGrafica: "libre"

    color: Tema.fondo; radius: Tema.radioVentana
    implicitWidth: 1280; implicitHeight: 1100

    readonly property var pestanas: [
        { id: "energia",   nombre: "Energía",   icono: "bolt" },
        { id: "red",       nombre: "Red",       icono: "wifi" },
        { id: "funciones", nombre: "LLM Local", icono: "psychology" },
        { id: "sistema",   nombre: "Sistema",   icono: "memory" },
        { id: "grafica",   nombre: "Gráfica",   icono: "developer_board" },
        { id: "memoria",   nombre: "Memoria",   icono: "memory_alt" },
        { id: "sesiones",  nombre: "Sesiones",  icono: "terminal" }
    ]

    Keys.onPressed: function(e) {
        if (e.key === Qt.Key_Up || e.key === Qt.Key_Down) {
            var i = 0
            for (var k = 0; k < pestanas.length; k++) if (pestanas[k].id === cab.seccion) i = k
            var n = e.key === Qt.Key_Up ? i - 1 : i + 1
            if (n >= 0 && n < pestanas.length) { cab.seccion = pestanas[n].id; e.accepted = true }
        }
    }

    RowLayout { anchors.fill: parent; spacing: 0

        // ── Rail ──
        Item {
            Layout.fillHeight: true; Layout.preferredWidth: 104
            ColumnLayout {
                anchors.fill: parent; anchors.margins: Tema.e2; anchors.topMargin: Tema.e3; spacing: Tema.e1
                Ico { Layout.alignment: Qt.AlignHCenter; Layout.bottomMargin: Tema.e2; text: "laptop_chromebook"; font.pixelSize: 26; color: Tema.acento }
                Repeater {
                    model: cab.pestanas
                    Rectangle {
                        required property var modelData
                        readonly property bool sel: cab.seccion === modelData.id
                        Layout.fillWidth: true; Layout.preferredHeight: Tema.hNav - 6; radius: Tema.radioBoton
                        color: sel ? Tema.seleccion : (lsm.containsMouse ? Qt.rgba(1, 1, 1, 0.04) : "transparent")
                        Behavior on color { ColorAnimation { duration: Tema.durHover } }
                        Rectangle { visible: parent.sel; x: 0; anchors.verticalCenter: parent.verticalCenter
                                    width: 3; height: 18; radius: Tema.radioPastilla; color: Tema.acento }
                        Column { anchors.centerIn: parent; spacing: 3
                            Ico { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.icono; lleno: sel; font.pixelSize: 22
                                  color: sel ? Tema.tintaIA : Tema.texto }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.nombre; font.pixelSize: Tema.tMin
                                   color: sel ? Tema.texto : Tema.gris }
                        }
                        MouseArea { id: lsm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: cab.seccion = modelData.id }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }

        // ── Content ──
        Flickable {
            id: scroll
            Layout.fillWidth: true; Layout.fillHeight: true
            contentHeight: mainCol.implicitHeight + 44 + 46
            clip: true; boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            Connections { target: cab; function onSeccionChanged() { scroll.contentY = 0 } }
            Rectangle {   // content area: one notch lighter than the rail
                parent: scroll; z: -1; anchors.fill: parent; anchors.topMargin: Tema.e2; anchors.rightMargin: Tema.e2; anchors.bottomMargin: Tema.e2
                radius: Tema.radioVentana; color: Tema.area }
            Rectangle {   // help bar: explains the control under the pointer, or shows the keys
                parent: scroll; z: 5
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                anchors.rightMargin: Tema.e2; anchors.bottomMargin: Tema.e2
                height: 38; radius: Tema.radioVentana; color: Tema.area
                Rectangle { width: parent.width; height: 1; color: Tema.linea }
                Row { x: Tema.e5; anchors.verticalCenter: parent.verticalCenter; spacing: Tema.e2; width: parent.width - 2 * Tema.e5
                    Ico { id: icoAyuda; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 18
                          text: Tema.estado !== "" ? "hourglass_top" : (Tema.ayuda !== "" ? "info" : "keyboard")
                          color: Tema.estado !== "" ? Tema.ambar : (Tema.ayuda !== "" ? Tema.tintaIA : Tema.gris2) }
                    Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width - icoAyuda.width - Tema.e2; elide: Text.ElideRight
                           text: Tema.estado !== "" ? Tema.estado : (Tema.ayuda !== "" ? Tema.ayuda : "Esc closes · up/down switches tab · hover a control to see what it does")
                           color: Tema.estado !== "" ? Tema.ambar : (Tema.ayuda !== "" ? Tema.texto : Tema.gris2); font.pixelSize: Tema.tNota }
                }
            }
            ColumnLayout {
                id: mainCol
                x: 28; y: 22; width: parent.width - 56; spacing: Tema.e4

                Energia  { visible: cab.seccion === "energia";   Layout.fillWidth: true; activa: cab.abierta && cab.seccion === "energia" }
                Red      { visible: cab.seccion === "red";       Layout.fillWidth: true; activa: cab.abierta && cab.seccion === "red" }
                Funciones { visible: cab.seccion === "funciones"; Layout.fillWidth: true; activa: cab.abierta && cab.seccion === "funciones" }
                Sistema  { visible: cab.seccion === "sistema";   Layout.fillWidth: true; activa: cab.abierta && cab.seccion === "sistema"; r: cab }
                Grafica  { visible: cab.seccion === "grafica";   Layout.fillWidth: true; activa: cab.abierta && cab.seccion === "grafica"; r: cab }
                Memoria  { visible: cab.seccion === "memoria";   Layout.fillWidth: true; activa: cab.abierta && cab.seccion === "memoria" }
                Sesiones { visible: cab.seccion === "sesiones";  Layout.fillWidth: true; activa: cab.abierta && cab.seccion === "sesiones" }
            }
        }
    }
}
