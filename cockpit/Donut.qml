import QtQuick

// Donut de medida con degradado verde → ámbar → rojo a lo largo del anillo (colores de estado: bueno, aviso, crítico).
// El arco llega hasta valor/maximo; el texto va dentro.
Item {
    id: d
    property real valor: 0
    property real maximo: 100
    property string texto: ""
    property string pie: ""
    implicitWidth: 92; implicitHeight: 92
    readonly property real frac: maximo > 0 ? Math.max(0, Math.min(1, valor / maximo)) : 0
    Behavior on valor { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    onFracChanged: lienzo.requestPaint()
    function mezcla(a, b, t) { return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t] }
    function color(p) {   // p 0..1 a lo largo del anillo completo
        var v = [52, 199, 89], a = [251, 191, 36], r = [255, 69, 58]
        var c = p < 0.55 ? mezcla(v, a, p / 0.55) : mezcla(a, r, (p - 0.55) / 0.45)
        return "rgb(" + Math.round(c[0]) + "," + Math.round(c[1]) + "," + Math.round(c[2]) + ")"
    }
    Canvas {
        id: lienzo
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d"); ctx.reset()
            var cx = width / 2, cy = height / 2, R = Math.min(width, height) / 2 - 7, w = 9
            var ini = Math.PI * 0.75, tot = Math.PI * 1.5          // anillo abierto por abajo (270°)
            ctx.lineCap = "round"; ctx.lineWidth = w
            ctx.strokeStyle = Tema.pista; ctx.beginPath(); ctx.arc(cx, cy, R, ini, ini + tot); ctx.stroke()
            var n = Math.max(2, Math.round(48 * d.frac))
            for (var i = 0; i < n; i++) {
                var t0 = i / 48, t1 = Math.min(d.frac, (i + 1.6) / 48)
                if (t0 >= d.frac) break
                ctx.strokeStyle = d.color(t0); ctx.beginPath(); ctx.arc(cx, cy, R, ini + tot * t0, ini + tot * t1); ctx.stroke()
            }
        }
    }
    Column {
        anchors.centerIn: parent; spacing: -2
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: d.texto; color: Tema.texto; font.pixelSize: 20; font.weight: Font.DemiBold; font.features: ({"tnum": 1}) }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: d.pie; color: Tema.gris; font.pixelSize: 11 }
    }
}
