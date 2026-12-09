import QtQuick

// Icono Material Symbols Rounded (el mismo juego que la barra de DMS)
Text {
    property bool lleno: false
    font.family: "Material Symbols Rounded"
    font.pixelSize: 20
    font.variableAxes: ({"FILL": lleno ? 1 : 0})
    color: Tema.texto
    renderType: Text.NativeRendering
}
