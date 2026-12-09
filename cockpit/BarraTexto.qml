import QtQuick

// Barra con el texto dentro (01/12): lo usado sobre la parte
// encendida y lo libre sobre la apagada; si un trozo es corto para su texto, los dos van juntos en el otro.
Item {
    id: bt
    property real   f: 0              // 0..1 usado
    property color  tono: Tema.verde
    property string usado: ""         // «665 GB»
    property string libre: ""         // «1,3 TB»
    implicitHeight: 22
    readonly property real ff: Math.max(0, Math.min(1, f))
    readonly property real corte: width * ff
    readonly property bool junto: ff < 0.25 || ff > 0.78
    Barra { anchors.fill: parent; lleno: bt.ff; tono: bt.tono }
    component Pastilla: Rectangle {
        property string texto: ""
        property real centro: 0
        property real desde: 0
        property real hasta: 0
        height: bt.height - 6; y: 3; width: t.implicitWidth + 2 * Tema.e2
        x: Math.max(desde + 2, Math.min(hasta - width - 2, centro - width / 2))
        radius: Tema.radioControl; color: Tema.suave(Tema.hundido, 0.92); border.width: 1; border.color: Tema.bordeBarra
        Text { id: t; anchors.centerIn: parent; text: parent.texto; color: Tema.texto; font.pixelSize: Tema.tMin; font.weight: Font.DemiBold; font.features: ({"tnum": 1}) }
    }
    Pastilla {   // todo junto, en el trozo largo
        visible: bt.junto && bt.usado !== ""
        texto: bt.usado + " usados · " + bt.libre + " libres"
        desde: bt.ff > 0.78 ? 0 : bt.corte; hasta: bt.ff > 0.78 ? bt.corte : bt.width
        centro: (desde + hasta) / 2
    }
    Pastilla { visible: !bt.junto && bt.usado !== ""; texto: bt.usado; desde: 0; hasta: bt.corte; centro: bt.corte / 2 }
    Pastilla { visible: !bt.junto && bt.usado !== ""; texto: bt.libre + " libres"; desde: bt.corte; hasta: bt.width; centro: (bt.corte + bt.width) / 2 }
}
