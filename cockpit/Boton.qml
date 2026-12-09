import QtQuick
import QtQuick.Layouts

// Botón de Windows 11 / Legion Toolkit, con icono y texto.
// · primario: true  → relleno del acento y texto negro (la acción principal de una tarjeta: una por tarjeta).
// · por defecto     → gris neutro con borde finísimo; el icono lleva el `tono` como pista de qué hace.
// Se levanta un poco al pasar el ratón y baja al pulsar.
Rectangle {
    id: b
    property string icono: "play_arrow"
    property string texto: ""
    property color  tono: Tema.morado
    property bool   primario: false
    property bool   flecha: false
    property bool   activo: true          // false = gris y sin respuesta (Windows: botón deshabilitado), no medio transparente
    signal pulsado()
    property string ayuda: ""        // explicación en la barra del pie al pasar el ratón
    HoverHandler { enabled: b.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(b.ayuda) : Tema.quitarAyuda(b.ayuda) }
    Layout.fillWidth: true; implicitHeight: Tema.hBoton; radius: Tema.radioBoton
    // Sin implicitWidth propio: en una fila, los botones se reparten el sitio a partes iguales (como antes del 03/11).
    // El texto se mide con TextMetrics, que no depende del ancho del botón: así no hay bucle de layout.
    TextMetrics { id: tm; font: txt.font; text: b.texto }
    gradient: primario && activo ? Tema.degradadoIA : null
    color: !activo ? Tema.elevado : primario ? "transparent" : (m.pressed ? Tema.elevado : (m.containsMouse ? Tema.elevado2 : Tema.elevado))
    border.width: primario ? 0 : 1; border.color: Tema.linea
    Behavior on color { ColorAnimation { duration: Tema.durHover } }
    transform: Translate { y: b.activo && m.containsMouse && !m.pressed ? -Tema.alzaHover : 0
                           Behavior on y { NumberAnimation { duration: Tema.durHover; easing.type: Easing.OutCubic } } }
    Rectangle {   // brillo del primario al pasar el ratón (sin animación continua)
        visible: b.primario && b.activo; anchors.fill: parent; radius: parent.radius
        color: m.pressed ? Qt.rgba(0, 0, 0, 0.12) : (m.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent")
        Behavior on color { ColorAnimation { duration: Tema.durHover } }
    }
    RowLayout { id: fila; anchors.fill: parent; anchors.leftMargin: Tema.e4; anchors.rightMargin: Tema.e4; spacing: Tema.e2
        Item { Layout.fillWidth: true }
        Ico { visible: b.icono !== ""; text: b.icono; font.pixelSize: Tema.iconoControl; lleno: true
              color: !b.activo ? Tema.gris2 : b.primario ? Tema.sobreAcento : Qt.lighter(b.tono, 1.5) }
        Text { id: txt; text: b.texto; color: !b.activo ? Tema.gris2 : b.primario ? Tema.sobreAcento : Tema.texto; font.pixelSize: Tema.tCuerpo; font.weight: Font.DemiBold
               elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
               Layout.preferredWidth: Math.max(0, Math.min(Math.ceil(tm.advanceWidth) + 2,
                   fila.width - (b.icono !== "" ? Tema.iconoControl + Tema.e2 : 0) - (b.flecha ? Tema.iconoControl + Tema.e2 : 0))) }
        Ico { visible: b.flecha; text: "chevron_right"; font.pixelSize: Tema.iconoControl; color: b.primario ? Tema.sobreAcento : Qt.lighter(b.tono, 1.5) }
        Item { Layout.fillWidth: true }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; enabled: b.activo; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
}
