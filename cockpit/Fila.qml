import QtQuick
import QtQuick.Layouts

// Fila de dato: punto de estado opcional, etiqueta a la izquierda, valor a la derecha
RowLayout {
    id: fl
    property string ayuda: ""
    HoverHandler { enabled: fl.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(fl.ayuda) : Tema.quitarAyuda(fl.ayuda) }
    property string etiqueta: ""
    property string valor: ""
    property color  punto: "transparent"
    property color  tonoValor: Tema.texto
    property bool   hueco: false     // 06/11: deja el sitio del punto aunque no lo haya (columnas alineadas, tarjeta Servidores)
    Layout.fillWidth: true; spacing: Tema.e3
    Rectangle { visible: punto.a > 0 || fl.hueco; width: 8; height: 8; radius: Tema.radioPastilla; color: punto }
    Text { text: etiqueta; color: Tema.gris; font.pixelSize: 13; Layout.fillWidth: true; elide: Text.ElideRight }
    Text { text: valor; color: tonoValor; font.pixelSize: 13; font.weight: Font.Medium; font.features: ({"tnum": 1})
           Layout.maximumWidth: 260; elide: Text.ElideRight }
}
