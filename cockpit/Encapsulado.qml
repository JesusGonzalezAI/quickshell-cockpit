import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

// El encapsulado de un chip (01/12): borde discontinuo con una
// patilla en cada esquina; dentro, lo que vive en el chip (en el Yoga, CPU, gráfica, NPU y también la memoria).
Item {
    id: e
    default property alias contenido: cuerpo.data
    Layout.fillWidth: true
    implicitHeight: cuerpo.implicitHeight + 2 * Tema.e4
    Shape {
        anchors.fill: parent
        ShapePath {
            strokeColor: Tema.gris2; strokeWidth: 1.5; fillColor: "transparent"
            strokeStyle: ShapePath.DashLine; dashPattern: [3, 2]
            startX: 1; startY: 1
            PathLine { x: e.width - 1; y: 1 }
            PathLine { x: e.width - 1; y: e.height - 1 }
            PathLine { x: 1; y: e.height - 1 }
            PathLine { x: 1; y: 1 }
        }
    }
    Repeater {
        model: 4
        Rectangle { required property int index
            width: 6; height: 6; radius: Tema.radioPastilla; color: "transparent"; border.width: 1; border.color: Tema.gris2
            x: index % 2 ? e.width - width - Tema.e1 : Tema.e1; y: index < 2 ? Tema.e1 : e.height - height - Tema.e1 }
    }
    ColumnLayout { id: cuerpo; x: Tema.e4; y: Tema.e4; width: parent.width - 2 * Tema.e4; spacing: Tema.e3 }
}
