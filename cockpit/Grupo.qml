import QtQuick
import QtQuick.Layouts

// Encabezado de grupo (Windows 11): una o dos palabras en gris encima de un bloque de controles, en vez de una frase.
// Si lleva `ayuda`, al pasar el ratón la explica en la barra del pie.
Text {
    id: g
    property string ayuda: ""
    Layout.fillWidth: true; Layout.topMargin: Tema.e1
    color: Tema.gris; font.pixelSize: Tema.tNota; font.weight: Font.DemiBold
    elide: Text.ElideRight
    HoverHandler { enabled: g.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(g.ayuda) : Tema.quitarAyuda(g.ayuda) }
}
