import QtQuick
import QtQuick.Layouts

// Un servidor de casa (06/11, tarjeta Servidores de Red): cabecera con icono, nombre y ping; sus datos debajo (Fila, Barra…).
Rectangle {
    id: eq
    property string icono: ""
    property string nombre: ""
    property string ping: ""
    property color  tono: Tema.azul
    property bool   vivo: true
    property string ayuda: ""
    default property alias contenido: cuerpo.data
    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; Layout.minimumWidth: 0
    implicitHeight: col.implicitHeight + 2 * Tema.e3
    radius: Tema.radioControl; color: Tema.elevado
    ColumnLayout {
        id: col
        x: Tema.e3; y: Tema.e3; width: parent.width - 2 * Tema.e3; spacing: Tema.e2
        RowLayout {
            Layout.fillWidth: true; spacing: Tema.e2
            HoverHandler { enabled: eq.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(eq.ayuda) : Tema.quitarAyuda(eq.ayuda) }
            Ico { text: eq.icono; font.pixelSize: 26; color: eq.vivo ? eq.tono : Tema.rojo }
            ColumnLayout { Layout.fillWidth: true; spacing: 0
                Text { text: eq.nombre; color: Tema.texto; font.pixelSize: Tema.tTarjeta; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                Text { text: eq.ping; color: eq.vivo ? Tema.gris : Tema.rojo; font.pixelSize: Tema.tNota; font.features: ({"tnum": 1}); Layout.fillWidth: true; elide: Text.ElideRight }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Tema.linea }
        ColumnLayout { id: cuerpo; Layout.fillWidth: true; spacing: Tema.e2 }
    }
}
