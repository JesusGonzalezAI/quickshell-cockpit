import QtQuick
import QtQuick.Layouts

// Mini dato (tipo Legion Space): icono en círculo tintado, valor en grande y etiqueta debajo. Opcional: barra 0..1.
Rectangle {
    id: mt
    property string icono: ""
    property string valor: "·"
    property string etiqueta: ""
    property color  tono: Tema.azul
    property real   lleno: -1            // >= 0: barra fina debajo
    property color  tonoBarra: tono
    property string ayuda: ""        // explicación en la barra del pie al pasar el ratón
    HoverHandler { enabled: mt.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(mt.ayuda) : Tema.quitarAyuda(mt.ayuda) }
    Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.minimumWidth: 0
    implicitHeight: lleno >= 0 ? 76 : 62; radius: Tema.radioControl; color: plana ? "transparent" : Tema.elevado
    property bool plana: false
    ColumnLayout { anchors.fill: parent; anchors.leftMargin: Tema.e3; anchors.rightMargin: Tema.e3; anchors.topMargin: Tema.e2; anchors.bottomMargin: Tema.e2; spacing: Tema.e2
        RowLayout { Layout.fillWidth: true; spacing: Tema.e3
            Ico { visible: mt.icono !== ""; text: mt.icono; font.pixelSize: 22; color: mt.tono }
            ColumnLayout { Layout.fillWidth: true; spacing: 0
                Text { text: mt.valor; color: Tema.texto; font.pixelSize: Tema.tDato; font.weight: Font.DemiBold; font.features: ({"tnum": 1}); Layout.fillWidth: true; elide: Text.ElideRight }
                Text { text: mt.etiqueta; color: Tema.gris; font.pixelSize: Tema.tNota; Layout.fillWidth: true; elide: Text.ElideRight }
            }
        }
        Barra { visible: mt.lleno >= 0; Layout.fillWidth: true; implicitHeight: Tema.hBarraFina; lleno: Math.max(0, mt.lleno); tono: mt.tonoBarra }
    }
}
