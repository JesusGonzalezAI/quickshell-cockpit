import QtQuick
import QtQuick.Layouts

// Pestaña Gráfica (2026-11-11, the owner: «¿hay algo como el Intel Graphics Command Center en Linux?»; móntalo): la Arc 140V
// en vivo. Ahora (uso, MHz, vatios, vídeo + 2 min) · Frecuencia (3D y vídeo, mínimo puesto y recorte) · Motores · Quién la usa.
// Solo mira; el mínimo lo pone yoga-arc-enchufado. Datos: bin/yoga-grafica (una línea JSON cada 2 s mientras está abierta).
ColumnLayout {
    id: g
    property bool activa: false
    property var r: null            // ShellRoot: lGrafica (qué modelo usa la Arc, «libre» si ninguno)
    spacing: Tema.e3

    property var d: ({})
    property var hUso: []
    property var hW: []
    readonly property bool ancha: g.width > 820
    readonly property var rd: d.render || ({})
    readonly property var md: d.media || ({})
    readonly property real uso: d.uso || 0
    readonly property bool dormida: (rd.mhz || 0) === 0
    readonly property var limita: (rd.limita || []).concat(md.limita || [])
    readonly property string ocupa: g.r && g.r.lGrafica && g.r.lGrafica !== "libre" ? g.r.lGrafica : ""

    function push(a, v) { var n = a.slice(-59); n.push(v); return n }
    function n1(x) { return (x || 0).toFixed(1).replace(".", ",") }
    function mhz(x) { return x >= 1000 ? Math.floor(x / 1000) + "." + ("00" + (x % 1000)).slice(-3) : String(x) }
    function pct(x) { return x === null || x === undefined ? "·" : Math.round(x) + " %" }
    // Motivos de recorte del driver (freq0/throttle/reason_*) en palabras
    function motivo(k) {
        return k.indexOf("pl") === 0 ? "vatios" : k === "thermal" || k === "prochot" ? "calor"
             : k.indexOf("vr_") === 0 ? "alimentación" : k === "ratl" ? "corriente" : k
    }
    readonly property string txtRecorte: {
        var v = []
        for (var i = 0; i < g.limita.length; i++) { var m = g.motivo(g.limita[i]); if (v.indexOf(m) < 0) v.push(m) }
        return v.length ? "Recortada por " + v.join(" y ") : ""
    }
    readonly property color colEstado: g.txtRecorte !== "" ? Tema.ambar : Tema.verde
    readonly property string txtEstado: g.txtRecorte !== "" ? g.txtRecorte : g.dormida ? "Dormida" : g.uso >= 60 ? "A tope" : "Trabajando"

    Lector {
        fixture: "grafica"; activo: g.activa; cada: 2000
        orden: "PATH=$HOME/.local/bin:$PATH; yoga-grafica"
        onSalida: function(t) {
            try { g.d = JSON.parse(t.trim().split("\n")[0]) } catch (e) { return }
            if (g.d.uso !== null && g.d.uso !== undefined) g.hUso = g.push(g.hUso, g.d.uso)
            if (g.d.w !== null && g.d.w !== undefined) g.hW = g.push(g.hW, g.d.w)
        }
    }

    Cabecera { titulo: "Gráfica"   // 11/11: el titular, antes en la tarjeta Intel Arc 140V
        derecha: Row { spacing: Tema.e2
            Chip { visible: g.ocupa !== ""; pequeno: true; icono: "neurology"; texto: g.ocupa; tono: Tema.morado
                   ayuda: "Modelo que usa ahora la gráfica" }
            Chip { icono: g.colEstado === Tema.verde ? (g.dormida ? "bedtime" : "check_circle") : "warning"; texto: g.txtEstado
                   tono: g.colEstado; lleno: g.colEstado !== Tema.verde } } }

    GridLayout {
        Layout.fillWidth: true; columns: g.ancha ? 2 : 1; columnSpacing: Tema.e3; rowSpacing: Tema.e3

        // ── Ahora: la cifra que importa y su evolución ──
        Tarjeta {
            Layout.columnSpan: g.ancha ? 2 : 1; Layout.fillWidth: true
            titulo: "Intel Arc 140V"; icono: "developer_board"; tono: Tema.azul
            RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                Text { text: g.d.uso === null || g.d.uso === undefined ? "·" : Math.round(g.uso); color: Tema.texto
                       font.pixelSize: Tema.tDatoGrande; font.weight: Font.Light; font.features: ({"tnum": 1}) }
                Text { text: "% en uso"; color: Tema.gris; font.pixelSize: Tema.tCuerpo; Layout.alignment: Qt.AlignBaseline }
                Item { Layout.fillWidth: true }
            }
            GridLayout { Layout.fillWidth: true; columns: g.ancha ? 4 : 2; columnSpacing: Tema.e2; rowSpacing: Tema.e2
                Metrica { Layout.fillHeight: true; icono: "apps"; valor: String(g.d.n_apps || 0); etiqueta: "Programas"
                          tono: Tema.verde; ayuda: "Programas con la gráfica abierta; el % de arriba es el motor más ocupado" }
                Metrica { icono: "network_check"; valor: g.dormida ? "Dormida" : g.mhz(g.rd.mhz) + " MHz"; etiqueta: "Frecuencia 3D"
                          lleno: (g.rd.mhz || 0) / Math.max(1, g.rd.tope || 1950); tono: Tema.azul
                          ayuda: "Tope " + g.mhz(g.rd.tope || 0) + " MHz" }
                Metrica { icono: "bolt"; valor: g.d.w === null || g.d.w === undefined ? "·" : g.n1(g.d.w) + " W"; etiqueta: "Consumo"
                          lleno: g.d.w_chip ? Math.min(1, (g.d.w || 0) / g.d.w_chip) : -1; tono: Tema.azul
                          ayuda: g.d.w_chip ? "De " + g.n1(g.d.w_chip) + " W de todo el chip" : "Lo mide cpustat-daemon" }
                Metrica { icono: "movie"; valor: g.pct((g.d.motores || {}).video); etiqueta: "Vídeo"
                          lleno: ((g.d.motores || {}).video || 0) / 100; tono: Tema.tintaIA
                          ayuda: "Descodificar vídeo por hardware (YouTube, reproductores)" }
            }
            Text { text: "Uso y vatios, 2 min"; color: Tema.gris; font.pixelSize: Tema.tNota }
            Item { Layout.fillWidth: true; implicitHeight: 52
                Spark { anchors.fill: parent; datos: g.hUso; tono: Tema.verde; tope: 100 }
                Spark { anchors.fill: parent; datos: g.hW; tono: Tema.azul }
            }
        }

        // ── Frecuencia: dónde está, el mínimo puesto y el tope ──
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true
            titulo: "Frecuencia"; icono: "network_check"; tono: Tema.azul
            derecha: Chip { pequeno: true; icono: g.d.enchufado ? "power" : "battery_full"; texto: g.d.enchufado ? "Enchufado" : "Batería"
                            tono: g.d.enchufado ? Tema.ambar : Tema.verde }
            Repeater {
                model: [{ n: "3D y cómputo", k: "render" }, { n: "Vídeo", k: "media" }]
                ColumnLayout {
                    required property var modelData
                    readonly property var f: g.d[modelData.k] || ({})
                    Layout.fillWidth: true; spacing: Tema.e1
                    RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                        Text { text: modelData.n; color: Tema.texto; font.pixelSize: Tema.tCuerpo; Layout.fillWidth: true }
                        Text { text: (parent.parent.f.mhz || 0) === 0 ? "dormida" : g.mhz(parent.parent.f.mhz) + " MHz"
                               color: Tema.texto; font.pixelSize: Tema.tCuerpo; font.weight: Font.Medium; font.features: ({"tnum": 1}) }
                    }
                    Barra { Layout.fillWidth: true; lleno: (parent.f.mhz || 0) / Math.max(1, parent.f.tope || 1)
                            marca: (parent.f.min || 0) / Math.max(1, parent.f.tope || 1); tono: Tema.azul }
                    Text { text: "mínimo " + g.mhz(parent.f.min || 0) + " · tope " + g.mhz(parent.f.tope || 0) + " MHz"
                           color: Tema.gris; font.pixelSize: Tema.tNota; font.features: ({"tnum": 1}) }
                }
            }
            Item { Layout.fillHeight: true }
            Fila { etiqueta: "Mínimo puesto"; valor: g.mhz(g.rd.min || 0) + " MHz" + (g.d.enchufado ? " al estar enchufado" : " con batería")
                   ayuda: "Lo pone yoga-arc-enchufado: 1.000 enchufado (menos tirones en Firefox), 400 con batería" }
            Fila { etiqueta: "Recorte"; valor: g.txtRecorte !== "" ? g.txtRecorte.replace("Recortada por ", "") : "Ninguno"
                   tonoValor: g.txtRecorte !== "" ? Tema.ambar : Tema.texto }
        }

        // ── Motores: qué parte de la gráfica trabaja ──
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true
            titulo: "Motores"; icono: "view_module"; tono: Tema.azul
            Repeater {
                model: [{ k: "3d", n: "3D" }, { k: "computo", n: "Cómputo" }, { k: "video", n: "Vídeo" },
                        { k: "mejora", n: "Mejora de vídeo" }, { k: "copia", n: "Copia" }]
                ColumnLayout {
                    required property var modelData
                    readonly property var v: (g.d.motores || {})[modelData.k]
                    Layout.fillWidth: true; spacing: Tema.e1
                    RowLayout { Layout.fillWidth: true
                        Text { text: modelData.n; color: Tema.texto; font.pixelSize: Tema.tCuerpo; Layout.fillWidth: true }
                        Text { text: g.pct(parent.parent.v); color: Tema.texto; font.pixelSize: Tema.tCuerpo; font.weight: Font.Medium
                               font.features: ({"tnum": 1}) }
                    }
                    Barra { Layout.fillWidth: true; implicitHeight: Tema.hBarraFina; lleno: (parent.v || 0) / 100
                            tono: (parent.v || 0) >= 90 ? Tema.ambar : Tema.verde }
                }
            }
            Item { Layout.fillHeight: true }
        }

        // ── Quién la usa: programas con la gráfica abierta ──
        Tarjeta {
            Layout.columnSpan: g.ancha ? 2 : 1; Layout.fillWidth: true
            titulo: "Quién la usa"; icono: "apps"; tono: Tema.azul
            nota: (g.d.n_apps || 0) > 6 ? "y " + ((g.d.n_apps || 0) - 6) + " más" : ""
            GridLayout { Layout.fillWidth: true; columns: g.ancha ? 2 : 1; columnSpacing: Tema.e5; rowSpacing: Tema.e2
                Repeater { model: g.d.apps || []
                    ColumnLayout { required property var modelData; Layout.fillWidth: true; Layout.preferredWidth: 1; spacing: Tema.e1
                        RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                            Text { text: modelData.n; color: Tema.texto; font.pixelSize: Tema.tCuerpo; Layout.fillWidth: true; elide: Text.ElideRight }
                            Text { text: modelData.mb >= 1024 ? g.n1(modelData.mb / 1024) + " GB" : modelData.mb + " MB"; color: Tema.gris
                                   font.pixelSize: Tema.tNota; font.features: ({"tnum": 1}) }
                            Text { text: g.pct(modelData.pct); color: Tema.texto; font.pixelSize: Tema.tCuerpo; font.weight: Font.Medium
                                   font.features: ({"tnum": 1}); Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight }
                        }
                        Barra { Layout.fillWidth: true; implicitHeight: Tema.hBarraFina; lleno: (modelData.pct || 0) / 100; tono: Tema.azul }
                    }
                }
            }
        }
    }
}
