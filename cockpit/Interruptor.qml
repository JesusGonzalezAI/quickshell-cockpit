import QtQuick

// Interruptor de Ajustes de Windows 11, con el estado escrito a la izquierda («Activado» / «Desactivado»).
// Encendido = pista del acento y bola negra; apagado = aro gris claro y bola gris (Windows 11 / Legion Toolkit).
Item {
    id: i
    property bool   activo: false
    property bool   ocupado: false
    property bool   conTexto: true
    property string textoSi: "Activado"
    property string textoNo: "Desactivado"
    signal cambiado(bool valor)
    property string ayuda: ""        // explicación en la barra del pie al pasar el ratón
    HoverHandler { enabled: i.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(i.ayuda) : Tema.quitarAyuda(i.ayuda) }
    implicitWidth: (conTexto ? etiqueta.implicitWidth + Tema.e3 : 0) + pista.width
    implicitHeight: 24
    opacity: ocupado ? 0.5 : 1
    Text { id: etiqueta; visible: i.conTexto; anchors.verticalCenter: parent.verticalCenter; anchors.right: pista.left; anchors.rightMargin: Tema.e3
           text: i.activo ? i.textoSi : i.textoNo; color: Tema.gris; font.pixelSize: 13 }
    Rectangle {
        id: pista
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: 44; height: 22; radius: Tema.radioPastilla
        gradient: i.activo ? Tema.degradadoIA : null
        color: i.activo ? "transparent" : (ma.containsMouse ? Tema.elevado : "transparent")
        border.width: i.activo ? 0 : 1; border.color: Tema.lineaFuerte
        Rectangle {
            readonly property real lado: i.activo ? 14 : 12
            y: (parent.height - lado) / 2; width: lado; height: lado; radius: Tema.radioPastilla
            color: i.activo ? Tema.sobreAcento : Tema.lineaFuerte
            x: i.activo ? parent.width - width - 4 : 5
            Behavior on x { NumberAnimation { duration: Tema.durEstado; easing.type: Easing.OutCubic } }
        }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: !i.ocupado
                onClicked: i.cambiado(!i.activo) }
}
