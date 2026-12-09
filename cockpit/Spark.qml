import QtQuick

// Gráfica mínima de los últimos valores (línea + área)
Canvas {
    id: c
    property var datos: []
    property color tono: Tema.azul
    property real tope: 0          // 0 = automático
    property real piso: 0          // 01/12: el valor que va abajo del todo (temperatura: 30 °C, como en Casa)
    // 01/12: segunda serie solo de fondo (área, 0..100), detrás de la línea: el uso de CPU bajo la temperatura, como Casa
    property var  area: []
    property color tonoArea: Tema.verde
    implicitHeight: 40
    onDatosChanged: requestPaint()
    onAreaChanged: requestPaint()
    onTonoChanged: requestPaint()
    onWidthChanged: requestPaint()
    onPaint: {
        var ctx = getContext("2d"); ctx.reset()
        var w = width, h = height, a = c.area
        if (a && a.length >= 2) {
            ctx.beginPath(); ctx.moveTo(0, h)
            for (var j = 0; j < a.length; j++) ctx.lineTo(j * w / (a.length - 1), h - h * Math.max(0, Math.min(100, a[j])) / 100)
            ctx.lineTo(w, h); ctx.closePath()
            ctx.fillStyle = Qt.rgba(c.tonoArea.r, c.tonoArea.g, c.tonoArea.b, 0.22); ctx.fill()
        }
        var d = c.datos; if (!d || d.length < 2) return
        var mx = c.tope > 0 ? c.tope : Math.max.apply(null, d) * 1.15 + 0.001
        ctx.beginPath()
        for (var i = 0; i < d.length; i++) {
            var x = i * w / (d.length - 1), y = h - 2 - (h - 4) * Math.max(0, Math.min(1, (d[i] - c.piso) / Math.max(0.001, mx - c.piso)))
            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
        }
        ctx.strokeStyle = c.tono; ctx.lineWidth = 2; ctx.stroke()
        if (a && a.length >= 2) return     // con área de fondo, la línea va sola (como Casa)
        ctx.lineTo(w, h); ctx.lineTo(0, h); ctx.closePath()
        ctx.fillStyle = Qt.rgba(c.tono.r, c.tono.g, c.tono.b, 0.16); ctx.fill()
    }
}
