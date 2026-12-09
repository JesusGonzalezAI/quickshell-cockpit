import QtQuick
import QtQuick.Layouts

// Cabecera de pestaña: el título, grande y fino, y a la derecha el TITULAR de la pestaña: `derecha` = un Chip con la conclusión (Todo bien, Enchufado, Sin internet…) y `nota` = un dato corto en gris
// («datos de hace 2 min»). Siempre mide lo mismo: el chip cabe en el alto del título. El estado pasajero («Aplicando…») NO
// se pinta aquí (empujaba la pestaña hacia abajo y parpadeaba, 03/11); va a la barra del pie por Tema.estado.
RowLayout {
    id: cab
    property string titulo: ""
    property string estado: ""
    property string nota: ""
    property alias  derecha: der.data
    readonly property bool activo: visible && estado !== ""
    onActivoChanged: Tema.estado = activo ? estado : (Tema.estado === estado ? "" : Tema.estado)
    onEstadoChanged: if (visible) Tema.estado = estado
    Layout.fillWidth: true; spacing: Tema.e3
    Layout.bottomMargin: Tema.e1
    Text { text: cab.titulo; color: Tema.texto; font.pixelSize: Tema.tPagina; font.weight: Font.Light }
    Item { Layout.fillWidth: true }
    Text { visible: cab.nota !== ""; text: cab.nota; color: Tema.gris2; font.pixelSize: Tema.tNota; Layout.alignment: Qt.AlignVCenter }
    Row { id: der; spacing: Tema.e2; Layout.alignment: Qt.AlignVCenter }
    // sitio para la chincheta y la X de la ventana (arriba a la derecha), solo si hay algo a la derecha
    Item { Layout.preferredWidth: der.children.length > 0 || cab.nota !== "" ? Tema.e6 + Tema.e5 : 0 }
}
