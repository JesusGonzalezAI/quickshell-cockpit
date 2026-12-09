import QtQuick

// Deslizador (Fluent): pista fina, tramo hecho con el degradado IA (o el `tono` si se da), bola con punto de color.
// Arrastrar cambia `valor`; al soltar emite `soltado(valor)`. marcas: [{v, t}] rayas y etiqueta bajo la pista.
Item {
    id: d
    property real minimo: 0
    property real maximo: 100
    property real valor: 0
    property color tono: Tema.morado
    property bool  ia: Qt.colorEqual(tono, Tema.morado)     // morado = degradado IA
    property var marcas: []
    signal soltado(real valor)
    property string ayuda: ""        // explicación en la barra del pie al pasar el ratón
    HoverHandler { enabled: d.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(d.ayuda) : Tema.quitarAyuda(d.ayuda) }
    implicitHeight: marcas.length ? 52 : 28
    readonly property real frac: maximo > minimo ? Math.max(0, Math.min(1, (valor - minimo) / (maximo - minimo))) : 0
    Rectangle { id: pista; x: 10; y: 12; height: 4; width: parent.width - 20; radius: Tema.radioPastilla; color: Tema.pista
        Rectangle { width: Math.max(height, parent.width * d.frac); height: parent.height; radius: Tema.radioPastilla
                    gradient: d.ia ? Tema.degradadoIA : null; color: d.ia ? "transparent" : d.tono } }
    Repeater { model: d.marcas
        Item { required property var modelData
               readonly property real fx: 10 + (d.width - 20) * (modelData.v - d.minimo) / (d.maximo - d.minimo)
               Rectangle { x: parent.fx - 1; y: 22; width: 2; height: 6; radius: 1; color: Tema.gris2 }
               Text { x: parent.fx - width / 2; y: 31; text: modelData.t; color: Tema.gris; font.pixelSize: Tema.tMin; font.features: ({"tnum": 1}) } } }
    Rectangle { x: 10 + pista.width * d.frac - width / 2; y: 4
                width: 20; height: 20; radius: Tema.radioPastilla; color: Tema.elevado2; border.width: 1; border.color: Tema.lineaFuerte
        Rectangle { anchors.centerIn: parent; readonly property real lado: ma.pressed ? 8 : (ma.containsMouse ? 12 : 10)
                    width: lado; height: lado; radius: Tema.radioPastilla; color: d.ia ? Tema.iaAzul : d.tono
                    Behavior on width { NumberAnimation { duration: Tema.durHover } }
                    Behavior on height { NumberAnimation { duration: Tema.durHover } } } }
    MouseArea {
        id: ma
        x: 0; y: 0; width: parent.width; height: 28; cursorShape: Qt.PointingHandCursor; hoverEnabled: true
        function poner(x) { d.valor = Math.round(d.minimo + Math.max(0, Math.min(1, (x - 10) / (d.width - 20))) * (d.maximo - d.minimo)) }
        onPressed: function(e) { poner(e.x) }
        onPositionChanged: function(e) { if (pressed) poner(e.x) }
        onReleased: d.soltado(d.valor)
    }
}
