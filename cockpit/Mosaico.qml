import QtQuick
import QtQuick.Layouts

// Mosaico elegible (05/11, Super+P al estilo G-Helper): icono grande encima del nombre, en una fila de 2-4 que se reparte
// el ancho a partes iguales. El elegido: fondo de selección, borde del acento e icono relleno en tintaIA; el resto, hover.
Rectangle {
    id: m
    property string icono: ""
    property string titulo: ""
    property string tecla: ""            // atajo de teclado mientras la ventana está abierta («1», «2»…), en gris al pie
    property bool   elegido: false
    property bool   ocupado: false
    property string ayuda: ""
    signal pulsado()
    HoverHandler { enabled: m.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(m.ayuda) : Tema.quitarAyuda(m.ayuda) }
    Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 92
    radius: Tema.radioTarjeta
    color: elegido ? Tema.seleccion : (raton.containsMouse ? Tema.elevado2 : Tema.elevado)
    border.width: elegido ? 2 : 1
    border.color: elegido ? Tema.acento : Tema.linea
    opacity: ocupado && !elegido ? 0.6 : 1
    Behavior on color { ColorAnimation { duration: Tema.durHover } }
    transform: Translate { y: raton.containsMouse && !m.elegido ? -Tema.alzaHover : 0
                           Behavior on y { NumberAnimation { duration: Tema.durHover } } }
    Column {
        anchors.centerIn: parent; spacing: Tema.e2
        Ico { anchors.horizontalCenter: parent.horizontalCenter; text: m.icono; lleno: m.elegido; font.pixelSize: 30
              color: m.elegido ? Tema.tintaIA : Tema.texto }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: m.titulo; color: Tema.texto
               font.pixelSize: Tema.tCuerpo; font.weight: m.elegido ? Font.DemiBold : Font.Medium }
    }
    Text { visible: m.tecla !== ""; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: Tema.e2
           text: m.tecla; color: Tema.gris2; font.pixelSize: Tema.tMin; font.features: ({"tnum": 1}) }
    MouseArea { id: raton; anchors.fill: parent; hoverEnabled: true; enabled: !m.ocupado; cursorShape: Qt.PointingHandCursor; onClicked: m.pulsado() }
}
