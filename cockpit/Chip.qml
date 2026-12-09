import QtQuick

// Pastilla de estado con icono y texto («Enchufado», «NPU», «En marcha»…). Siempre con texto: nunca solo color.
// · lleno: true  → fondo del color y texto oscuro (el estado importante, uno por tarjeta)
// · por defecto  → fondo tintado y texto del color
// · ia: true     → fondo con el degradado IA y texto blanco
Rectangle {
    id: c
    property string icono: ""
    property string texto: ""
    property color  tono: Tema.morado
    property bool   lleno: false
    property bool   ia: false
    property bool   pequeno: false
    property string ayuda: ""        // explicación en la barra del pie al pasar el ratón
    HoverHandler { enabled: c.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(c.ayuda) : Tema.quitarAyuda(c.ayuda) }
    implicitWidth: fila.implicitWidth + (pequeno ? 16 : 24); implicitHeight: pequeno ? 22 : 28
    radius: Tema.radioControl
    gradient: ia ? Tema.degradadoIA : null
    color: ia ? "transparent" : (lleno ? tono : Tema.suave(tono, 0.16))
    border.width: lleno || ia ? 0 : 1; border.color: Tema.suave(tono, 0.40)
    readonly property color tinta: ia ? Tema.sobreAcento : (lleno ? Tema.tintaOscura : Qt.lighter(tono, 1.25))
    Row { id: fila; anchors.centerIn: parent; spacing: Tema.e1
        Ico { visible: c.icono !== ""; text: c.icono; lleno: true; font.pixelSize: c.pequeno ? 14 : 17; color: c.tinta; anchors.verticalCenter: parent.verticalCenter }
        Text { text: c.texto; color: c.tinta; font.pixelSize: c.pequeno ? Tema.tMin : 13; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
    }
}
