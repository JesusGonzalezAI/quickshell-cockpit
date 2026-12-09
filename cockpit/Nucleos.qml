import QtQuick
import QtQuick.Layouts

// Un bloque de núcleos del procesador (01/12): «4 grandes», la frecuencia de
// ahora sobre el tope y una casilla por núcleo con sus hilos encendidos según lo que trabajan ahora (verde más vivo = más).
Rectangle {
    id: nb
    property int    cuantos: 0
    property string nombre: ""          // grandes | compactos
    property real   ghzAhora: 0
    property real   ghzTope: 0
    property var    nucleos: []         // [[% de cada hilo], …]: un array por núcleo
    property string ayuda: ""
    Layout.fillWidth: true; Layout.preferredWidth: 1
    implicitHeight: col.implicitHeight + 2 * Tema.e2
    radius: Tema.radioControl; color: Tema.hundido; border.width: 1; border.color: Tema.bordeBarra
    function coma(x) { return x.toFixed(1).replace(".", ",") }
    function tono(p) { return p < 5 ? Tema.suave(Tema.pista, 0.55) : p < 40 ? Tema.suave(Tema.verde, 0.45) : p < 75 ? Tema.suave(Tema.verde, 0.75) : Tema.verde }
    HoverHandler { enabled: nb.ayuda !== ""; onHoveredChanged: hovered ? Tema.mostrarAyuda(nb.ayuda) : Tema.quitarAyuda(nb.ayuda) }
    ColumnLayout {
        id: col; x: Tema.e2; y: Tema.e2; width: parent.width - 2 * Tema.e2; spacing: Tema.e2
        RowLayout { Layout.fillWidth: true; spacing: Tema.e2
            Text { text: "<b>" + nb.cuantos + "</b> " + nb.nombre; textFormat: Text.StyledText; color: Tema.texto; font.pixelSize: Tema.tNota; Layout.fillWidth: true }
            Text { text: nb.coma(nb.ghzAhora) + "/" + nb.coma(nb.ghzTope) + " GHz"; color: Tema.gris; font.pixelSize: Tema.tNota; font.features: ({"tnum": 1}) }
        }
        Row { spacing: Tema.e1
            Repeater { model: nb.nucleos
                Rectangle {
                    required property var modelData
                    width: hilos.implicitWidth + 2 * Tema.e1; height: 26
                    radius: Tema.radioControl; color: Tema.elevado; border.width: 1; border.color: Tema.bordeBarra
                    Row { id: hilos; anchors.centerIn: parent; spacing: Tema.celdaHueco
                        Repeater { model: modelData
                            Rectangle { required property var modelData
                                width: 7; height: 16; radius: Tema.radioControl / 2; color: nb.tono(modelData)
                                Behavior on color { ColorAnimation { duration: Tema.durEstado } } }
                        }
                    }
                }
            }
        }
    }
}
