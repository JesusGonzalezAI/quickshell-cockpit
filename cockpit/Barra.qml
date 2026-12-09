import QtQuick

// Barra de progreso (0..1), estilo btop (11/11, la «C» de hypr/maquetas/barras-btop.png): cuadraditos dentro de una caja
// hundida, encendidos del color de estado `tono`; con `ia: true`, del acento. Alto ≥ 12 = con caja; más fina, solo los
// cuadraditos (filas densas). Cuántos caben sale del ancho (`Tema.celdaPaso`), así todas las barras tienen el mismo grano.
Rectangle {
    id: b
    property real lleno: 0
    property color tono: Tema.verde
    property bool  ia: false
    property real marca: -1          // 0..1: raya vertical (p. ej. el tope del 80 %)
    // 01/12: varios tramos seguidos, cada uno de su color ([{ f: 0..1, tono }]); manda sobre `lleno`
    property var  partes: []
    readonly property var _cortes: { var a = [], s = 0; for (var i = 0; i < partes.length; i++) { s += Math.max(0, partes[i].f || 0); a.push(Math.round(Math.min(1, s) * n)) } return a }
    function colorCelda(i) { for (var k = 0; k < _cortes.length; k++) if (i < _cortes[k]) return partes[k].tono; return "" }
    implicitHeight: Tema.hBarra
    readonly property bool caja: height >= 12
    readonly property int  borde: caja ? 3 : 0
    readonly property int  n: Math.max(4, Math.round((width - 2 * borde + Tema.celdaHueco) / Tema.celdaPaso))
    readonly property real lado: (width - 2 * borde - (n - 1) * Tema.celdaHueco) / n
    readonly property color encendido: ia ? Tema.acento : tono
    // el valor crece suave y los cuadraditos se van encendiendo uno a uno
    property real _v: Math.max(0, Math.min(1, lleno))
    Behavior on _v { NumberAnimation { duration: Tema.durValor; easing.type: Easing.OutCubic } }
    readonly property int nOn: _v > 0.004 ? Math.max(1, Math.round(_v * n)) : 0   // cuántos encendidos (los cuadraditos solo se enteran al cambiar)

    radius: 3; color: caja ? Tema.hundido : "transparent"
    border.width: caja ? 1 : 0; border.color: Tema.bordeBarra
    Row {
        x: b.borde; y: b.borde; spacing: Tema.celdaHueco
        Repeater {
            model: b.n
            Rectangle {
                required property int index
                readonly property string deParte: b.partes.length ? b.colorCelda(index) : ""
                readonly property bool on: b.partes.length ? deParte !== "" : index < b.nOn
                width: b.lado; height: b.height - 2 * b.borde; radius: 1.5
                color: on ? (deParte !== "" ? deParte : b.encendido) : Tema.suave(Tema.pista, b.caja ? 0.45 : 0.55)
            }
        }
    }
    Rectangle { visible: b.marca >= 0; x: b.width * b.marca - 1; y: -3; width: 2; height: b.height + 6; radius: 1; color: Tema.texto; opacity: 0.7 }
}
