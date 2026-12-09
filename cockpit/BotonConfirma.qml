import QtQuick
import QtQuick.Layouts

// Botón de dos pasos para acciones que cambian cosas: el primer clic pide confirmar (4 s), el segundo lanza.
// Pastilla ámbar (rojo al armarse), icono en círculo, texto y, si hay, detalle debajo.
Rectangle {
    id: b
    property string icono: "play_arrow"
    property string texto: ""
    property string detalle: ""
    property string avisoArmado: "Se abre una terminal con lo que hace, paso a paso"   // lo que pasa al pulsar otra vez
    property bool   armado: false
    signal lanzar()
    property string ayuda: ""        // explicación en la barra del pie al pasar el ratón
    HoverHandler { enabled: b.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(b.ayuda) : Tema.quitarAyuda(b.ayuda) }
    readonly property color tono: armado ? Tema.rojo : Tema.ambar
    Layout.fillWidth: true; implicitHeight: detalle !== "" || armado ? 56 : Tema.hBoton; radius: Tema.radioBoton
    color: armado ? Tema.suave(Tema.rojo, 0.22) : (m.pressed ? Tema.elevado : (m.containsMouse ? Tema.elevado2 : Tema.elevado))
    border.width: 1; border.color: armado ? Tema.rojo : Tema.linea
    Behavior on color { ColorAnimation { duration: Tema.durHover } }
    transform: Translate { y: m.containsMouse && !m.pressed ? -Tema.alzaHover : 0
                           Behavior on y { NumberAnimation { duration: Tema.durHover; easing.type: Easing.OutCubic } } }
    Timer { id: t; interval: 4000; onTriggered: b.armado = false }
    RowLayout { anchors.fill: parent; anchors.leftMargin: Tema.e2; anchors.rightMargin: Tema.e4; spacing: Tema.e3
        Item { width: 28; height: 28
            Ico { anchors.centerIn: parent; text: b.armado ? "warning" : b.icono; font.pixelSize: Tema.iconoControl; color: b.tono } }
        ColumnLayout { Layout.fillWidth: true; spacing: 0
            Text { text: b.armado ? "¿Seguro? Pulsa otra vez" : b.texto; color: Tema.texto; font.pixelSize: Tema.tCuerpo; font.weight: Font.DemiBold
                   Layout.fillWidth: true; elide: Text.ElideRight }
            Text { visible: b.armado || b.detalle !== ""; Layout.fillWidth: true; elide: Text.ElideRight
                   text: b.armado ? b.avisoArmado : b.detalle; color: Tema.gris; font.pixelSize: Tema.tNota }
        }
        Ico { text: b.armado ? "bolt" : "chevron_right"; font.pixelSize: Tema.iconoControl; color: b.armado ? Tema.rojo : Tema.gris }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: { if (b.armado) { b.armado = false; t.stop(); b.lanzar() } else { b.armado = true; t.restart() } } }
}
