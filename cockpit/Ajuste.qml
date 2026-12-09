import QtQuick
import QtQuick.Layouts

// Fila de ajuste tipo SettingsCard de Windows 11: icono, título, descripción corta y el control a la derecha.
// Va dentro de una Tarjeta (fondo elevado) o suelta en la pestaña (`suelta: true`, fondo de tarjeta con borde).
// Uso: Ajuste { icono: "shield"; titulo: "Cargar solo hasta el 80 %"; descripcion: "…"; Interruptor { … } }
Rectangle {
    id: a
    property string icono: ""
    property string titulo: ""
    property string descripcion: ""
    property color  tono: Tema.morado
    property bool   encendido: false        // tiñe el icono con el tono (p. ej. interruptor activo)
    property bool   suelta: false
    default property alias control: der.data
    property string ayuda: ""        // explicación en la barra del pie al pasar el ratón
    HoverHandler { enabled: a.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(a.ayuda) : Tema.quitarAyuda(a.ayuda) }
    Layout.fillWidth: true
    implicitHeight: Math.max(descripcion !== "" ? Tema.hAjuste : Tema.hAjuste - 12, fila.implicitHeight + 2 * Tema.e3)
    radius: Tema.radioControl
    property bool plana: false
    color: plana ? "transparent" : (suelta ? Tema.tarjeta : Tema.elevado)
    border.width: suelta ? 1 : 0; border.color: Tema.linea
    RowLayout { id: fila; anchors.fill: parent; anchors.leftMargin: Tema.e4; anchors.rightMargin: Tema.e4; spacing: Tema.e3
        Ico { visible: a.icono !== ""; text: a.icono; lleno: a.encendido; font.pixelSize: 22
              color: a.encendido ? Tema.tintaIA : Tema.texto }
        ColumnLayout { Layout.fillWidth: true; spacing: 2
            Text { text: a.titulo; color: Tema.texto; font.pixelSize: Tema.tCuerpo; font.weight: Font.Medium; Layout.fillWidth: true; elide: Text.ElideRight }
            Text { visible: a.descripcion !== ""; text: a.descripcion; color: Tema.gris; font.pixelSize: Tema.tNota; Layout.fillWidth: true; elide: Text.ElideRight }
        }
        Row { id: der; spacing: Tema.e2; Layout.alignment: Qt.AlignVCenter }
    }
}
