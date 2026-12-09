import QtQuick
import QtQuick.Layouts

// Opción elegible de una lista (perfiles de energía, modos…): icono en círculo, título, descripción y marca de elegida.
// La elegida lleva fondo más claro, barrita del acento a la izquierda y la marca (Windows 11); el resto, gris con hover.
Rectangle {
    id: o
    property string icono: ""
    property string titulo: ""
    property string descripcion: ""
    property color  tono: Tema.morado       // color del icono
    property bool   elegida: false
    property bool   disponible: true
    property bool   ocupado: false      // mientras algo se aplica: no admite otro toque (sin atenuar)
    signal pulsada()
    property string ayuda: ""        // explicación en la barra del pie al pasar el ratón
    HoverHandler { enabled: o.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(o.ayuda) : Tema.quitarAyuda(o.ayuda) }
    Layout.fillWidth: true; implicitHeight: descripcion !== "" ? Tema.hOpcion : 44; radius: Tema.radioControl
    property bool plana: false
    color: elegida ? (plana ? Tema.seleccion : Tema.elevado2) : (m.containsMouse && disponible ? (plana ? Qt.rgba(1, 1, 1, 0.04) : Tema.elevado2) : (plana ? "transparent" : Tema.elevado))
    opacity: disponible ? 1 : 0.4
    Behavior on color { ColorAnimation { duration: Tema.durHover } }
    Rectangle {   // borde morado de la elegida (1,5 px)
        visible: o.elegida; anchors.fill: parent; radius: parent.radius; color: "transparent"
        border.width: 1; border.color: Tema.suave(Tema.acento, 0.55)
    }
    Rectangle {   // barrita de acento a la izquierda (como el raíl de Windows 11)
        visible: o.elegida; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 3; height: parent.height - 24; radius: Tema.radioPastilla
        gradient: Tema.degradadoIAVertical
    }
    RowLayout { anchors.fill: parent; anchors.leftMargin: Tema.e3; anchors.rightMargin: Tema.e4; spacing: Tema.e3
        Item { width: 28; height: 28
            Ico { anchors.centerIn: parent; text: o.icono; lleno: o.elegida; font.pixelSize: 22; color: o.elegida ? Tema.tintaIA : o.tono } }
        ColumnLayout { Layout.fillWidth: true; spacing: 1
            Text { text: o.titulo; color: Tema.texto; font.pixelSize: 15; font.weight: o.elegida ? Font.DemiBold : Font.Medium; Layout.fillWidth: true; elide: Text.ElideRight }
            Text { visible: o.descripcion !== ""; Layout.fillWidth: true; elide: Text.ElideRight; text: o.descripcion; color: Tema.gris; font.pixelSize: Tema.tNota }
        }
        Ico { visible: o.elegida; text: "check"; font.pixelSize: 22; color: Tema.tintaIA }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; enabled: o.disponible && !o.ocupado; cursorShape: Qt.PointingHandCursor; onClicked: o.pulsada() }
}
