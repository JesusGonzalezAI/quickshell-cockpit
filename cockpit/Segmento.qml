import QtQuick
import QtQuick.Layouts

// Selector de 2-5 opciones excluyentes. opciones: [{id, t, i?, a?}] (i = icono, a = ayuda en la barra del pie).
// La elegida va con el acento y texto negro (Windows 11 / Legion Toolkit); las demás, texto sobre gris.
Rectangle {
    id: s
    property var    opciones: []
    property string valor: ""
    property bool   ocupado: false
    signal elegido(string id)
    property string ayuda: ""   // ayuda del selector entero; si una opción trae `a`, al pasar por ella manda la suya
    readonly property bool _opcionesConAyuda: { for (var k = 0; k < opciones.length; k++) if (opciones[k].a) return true; return false }
    HoverHandler { enabled: s.ayuda !== "" && !s._opcionesConAyuda; onHoveredChanged: hovered ? Tema.mostrarAyuda(s.ayuda) : Tema.quitarAyuda(s.ayuda) }
    implicitHeight: Tema.hSegmento; radius: Tema.radioBoton; color: Tema.elevado
    border.width: 1; border.color: Tema.linea
    opacity: ocupado ? 0.6 : 1
    RowLayout {
        anchors.fill: parent; anchors.margins: 3; spacing: 2
        Repeater {
            model: s.opciones
            Rectangle {
                id: op
                required property var modelData
                readonly property bool activo: s.valor === modelData.id
                Layout.fillWidth: true; Layout.fillHeight: true; radius: Tema.radioControl
                gradient: activo ? Tema.degradadoIA : null
                color: activo ? "transparent" : (m.containsMouse ? Tema.elevado2 : "transparent")
                Behavior on color { ColorAnimation { duration: Tema.durEstado } }
                Row { anchors.centerIn: parent; spacing: Tema.e2
                    Ico { visible: !!op.modelData.i; text: op.modelData.i || ""; lleno: op.activo; font.pixelSize: 18
                          color: op.activo ? Tema.sobreAcento : Tema.gris; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: op.modelData.t; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter
                           color: op.activo ? Tema.sobreAcento : Tema.texto; font.weight: op.activo ? Font.DemiBold : Font.Medium }
                }
                HoverHandler { enabled: !!op.modelData.a; onHoveredChanged: hovered ? Tema.mostrarAyuda(op.modelData.a) : Tema.quitarAyuda(op.modelData.a) }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            enabled: !s.ocupado; onClicked: s.elegido(op.modelData.id) }
            }
        }
    }
}
