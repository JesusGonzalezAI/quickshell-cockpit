import QtQuick
import QtQuick.Layouts

// Tarjeta (Legion Toolkit / Windows 11): cabecera con icono de línea blanco, título y nota/estado a la derecha; contenido debajo.
Rectangle {
    id: t
    property string titulo: ""
    property string icono: ""
    property string nota: ""
    property color  tono: Tema.morado
    property string ayuda: ""             // para qué es la tarjeta, en la barra del pie al pasar por su título
    property bool   relleno: false
    property bool   plana: false            // 03/11 (prueba): sin fondo ni borde; el título hace de encabezado de sección         // ocupa el alto del layout y el cuerpo se estira (vista previa de sesiones)
    default property alias contenido: cuerpo.data
    property alias derecha: der.data          // lo que va arriba a la derecha (chips de estado)
    // 15/11 (PLAN-YOGA-IMAGEN-1115 C3): plegable = clic en la cabecera abre/cierra el cuerpo (flecha a la derecha). Sin
    // plegable, igual que siempre.
    property bool   plegable: false
    property bool   abierta: true
    Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1
    implicitHeight: col.implicitHeight + (plana ? 0 : 2 * Tema.e4)
    radius: Tema.radioTarjeta; color: plana ? "transparent" : Tema.tarjeta
    border.width: plana ? 0 : 1; border.color: Tema.linea
    clip: true
    transform: Translate { id: entTr }
    property Aparece _entrada: Aparece { objetivo: t; tr: entTr }
    ColumnLayout {
        id: col
        x: t.plana ? 0 : Tema.e4; y: t.plana ? 0 : Tema.e4; width: parent.width - (t.plana ? 0 : 2 * Tema.e4); spacing: Tema.e3
        height: t.relleno ? parent.height - (t.plana ? 0 : 2 * Tema.e4) : implicitHeight
        RowLayout {
            visible: t.titulo !== ""
            Layout.fillWidth: true; spacing: Tema.e3
            HoverHandler { enabled: t.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(t.ayuda) : Tema.quitarAyuda(t.ayuda) }
            Ico { visible: t.icono !== ""; text: t.icono; font.pixelSize: 22; color: Tema.texto; lleno: false }
            Text { text: t.titulo; color: Tema.texto; font.pixelSize: t.plana ? Tema.tSeccion : Tema.tTarjeta; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
            Text { visible: t.nota !== ""; text: t.nota; color: Tema.gris; font.pixelSize: Tema.tNota }
            Row { id: der; spacing: Tema.e2 }
            Ico { visible: t.plegable; text: t.abierta ? "expand_less" : "expand_more"; font.pixelSize: 22; color: Tema.gris; lleno: false }
            TapHandler { enabled: t.plegable; onTapped: t.abierta = !t.abierta }
            HoverHandler { enabled: t.plegable; cursorShape: Qt.PointingHandCursor }
        }
        ColumnLayout { id: cuerpo; visible: !t.plegable || t.abierta; Layout.fillWidth: true; spacing: Tema.e3 }
    }
}
