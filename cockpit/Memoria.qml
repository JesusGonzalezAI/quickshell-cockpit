import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Pestaña Memoria (rehecha 2026-11-08, tirones ya resueltos): En uso arriba; debajo Quién la usa · Salud · Tirones · Swap.
// Fuera: colchón (fijo en 500), tarjeta grande de kswapd (ahora aviso + Despertar solo si se rinde), plegable de caché,
// fragmentación suelta y textos de ayuda. Datos: bin/yoga-memoria; acciones: yoga-memoria-ajuste (NPU) y yoga-memoria-root.
ColumnLayout {
    id: m
    property bool activa: false
    spacing: Tema.e3

    property var d: ({})
    property var tr: ({})
    property var parones: ({})
    property var hPsi: []
    property var hLib: []
    property bool cambiando: false
    property string resultado: ""

    function g1(x) { return (x || 0).toFixed(1).replace(".", ",") }
    function push(a, v) { var n = a.slice(-59); n.push(v); return n }
    readonly property bool ancha: m.width > 820
    readonly property real total: d.total || 32
    readonly property real psi: d.psi || 0
    readonly property real lib: d.liberador_pct || 0
    readonly property real fuerza: d.liberado_fuerza_min || 0
    readonly property real bloques: d.bloques_mb || 0
    readonly property bool rendido: d.kswapd_rendido || false
    readonly property real npuGb: tr.npu || 0
    readonly property color colEstado: rendido || psi >= 10 || lib >= 30 ? Tema.rojo : psi >= 2 || lib >= 8 ? Tema.ambar : Tema.verde
    readonly property string txtEstado: rendido ? "kswapd rendido" : psi >= 10 || lib >= 30 ? "Apretada" : psi >= 2 || lib >= 8 ? "Liberando" : "Tranquila"

    Lector {
        fixture: "memoria"; activo: m.activa; cada: 2000
        orden: "PATH=$HOME/.local/bin:$PATH; yoga-memoria"
        onSalida: function(t) {
            try { m.d = JSON.parse(t.trim().split("\n")[0]) } catch (e) { return }
            m.tr = m.d.tramos || ({})
            m.parones = m.d.parones || ({})
            m.ahora = Date.now() / 1000
            if (!m.cambiandoParones) m.grabando = Qt.binding(function() { return m.parones.detector === "activo" })
            m.hPsi = m.push(m.hPsi, m.d.psi || 0); m.hLib = m.push(m.hLib, m.d.liberador_pct || 0)
        }
    }
    // Tirones por hora, últimas 24 h (barrita de la tarjeta Tirones): una vez por minuto, lee el fichero entero
    property var horas: []
    Lector {
        fixture: "memoria-horas"; activo: m.activa; cada: 60000
        orden: "PATH=$HOME/.local/bin:$PATH; yoga-memoria horas"
        onSalida: function(t) { try { m.horas = JSON.parse(t.trim()).horas || [] } catch (e) {} }
    }
    Process { id: accion; property string orden: ""
              command: ["sh", "-c", orden]
              stdout: StdioCollector { onStreamFinished: m.resultado = text.trim().split("\n").pop() }
              onExited: m.cambiando = false }
    function hacer(o) { m.cambiando = true; m.resultado = ""; accion.orden = o; accion.running = true }
    function descargarNpu() { hacer("PATH=$HOME/.local/bin:$PATH yoga-memoria-ajuste npu-descargar 2>&1") }
    function despertar() { hacer("sudo -n /usr/local/sbin/yoga-memoria-root despertar 2>&1") }
    // 14/11 (PLAN-FABLE-YOGA A1): el vigilante de parones va a demanda; «on» graba 1 h y se apaga solo
    property bool grabando: m.parones.detector === "activo"
    property bool cambiandoParones: false
    property string errParones: ""
    property real ahora: Date.now() / 1000
    Process { id: accionParones; property string orden: ""
              command: ["sh", "-c", orden]
              onExited: function(codigo) {
                  m.cambiandoParones = false
                  m.errParones = codigo === 0 ? "" : "No se pudo"
                  m.grabando = Qt.binding(function() { return m.parones.detector === "activo" }) } }
    function grabarParones(v) { m.cambiandoParones = true; m.grabando = v
                                accionParones.orden = "sudo -n /usr/local/sbin/yoga-memoria-root parones " + (v ? "on" : "off") + " 2>&1"
                                accionParones.running = true }
    readonly property string txtGrabando: {
        if (!m.grabando) return m.errParones
        var h = m.parones.hasta
        if (!h) return "Grabando"
        var q = Math.max(0, Math.round((h - m.ahora) / 60))
        return "Hasta las " + Qt.formatTime(new Date(h * 1000), "HH:mm") + " · quedan " + q + " min"
    }
    readonly property string txtResultado: {
        if (m.resultado === "") return ""
        try {
            var r = JSON.parse(m.resultado)
            if (r.error) return "Error: " + r.error
            if (r.orden === "despertar") return r.despues === 1 ? "Sigue rendido" : "Despertado · " + r.duracion_s + " s"
        } catch (e) {}
        return m.resultado
    }

    Cabecera { titulo: "Memoria"   // 11/11: el titular, antes en la tarjeta En uso
               derecha: Chip { icono: m.colEstado === Tema.verde ? "check_circle" : "warning"; texto: m.txtEstado
                               tono: m.colEstado; lleno: m.colEstado !== Tema.verde } }

    // ── Aviso: solo si kswapd se rinde (antes era una tarjeta fija) ──
    Tarjeta {
        visible: m.rendido
        Layout.fillWidth: true
        titulo: "kswapd rendido"; icono: "warning"; tono: Tema.rojo
        derecha: Chip { icono: "error"; texto: "Tirones"; tono: Tema.rojo; lleno: true }
        Ajuste { icono: "restart_alt"; titulo: "Los programas liberan a la fuerza"; descripcion: m.txtResultado
                 tono: Tema.rojo; encendido: true
            Boton { width: 140; icono: "restart_alt"; texto: m.cambiando ? "Despertando…" : "Despertar"; tono: Tema.azul
                    activo: !m.cambiando; onPulsado: m.despertar() } }
    }

    GridLayout {
        Layout.fillWidth: true; columns: m.ancha ? 2 : 1; columnSpacing: Tema.e3; rowSpacing: Tema.e3

        // ── En uso: en qué se va la memoria (suma el total) ──
        Tarjeta {
            Layout.columnSpan: m.ancha ? 2 : 1; Layout.fillWidth: true
            titulo: "En uso"; icono: "memory_alt"
            RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                Text { text: m.g1(m.d.disponible); color: Tema.texto; font.pixelSize: Tema.tDatoGrande; font.weight: Font.Light; font.features: ({"tnum": 1}) }
                Text { text: "GB disponibles de " + Math.round(m.total / 4) * 4; color: Tema.gris; font.pixelSize: Tema.tCuerpo; Layout.alignment: Qt.AlignBaseline }
                Item { Layout.fillWidth: true }
                Text { text: m.g1(m.total - (m.d.disponible || 0)) + " GB ocupados"; color: Tema.gris; font.pixelSize: Tema.tCuerpo
                       font.features: ({"tnum": 1}); Layout.alignment: Qt.AlignBaseline }
            }
            Rectangle {
                id: regla
                Layout.fillWidth: true; implicitHeight: 34; radius: Tema.radioControl; color: Tema.hundido; clip: true
                readonly property var tramos: [
                    { k: "npu", n: "NPU fija", c: Tema.azul }, { k: "gpu", n: "Gráfica", c: Tema.morado },
                    { k: "programas", n: "Programas", c: Tema.tintaIA }, { k: "sistema", n: "Sistema", c: Tema.rosa },
                    { k: "cache", n: "Caché", c: Tema.gris2 }, { k: "libre", n: "Libre", c: Tema.verde }]
                Row { anchors.fill: parent
                    Repeater { model: regla.tramos
                        Rectangle {
                            required property var modelData
                            readonly property real gb: m.tr[modelData.k] || 0
                            width: regla.width * gb / m.total; height: regla.height
                            color: modelData.k === "libre" ? "transparent" : Tema.suave(modelData.c, 0.24)
                            Behavior on width { NumberAnimation { duration: Tema.durValor; easing.type: Easing.OutCubic } }
                            Rectangle { width: parent.width; height: 2; color: modelData.c; opacity: modelData.k === "libre" ? 0.5 : 1 }
                            Text { visible: parent.width > 84; anchors.verticalCenter: parent.verticalCenter; x: Tema.e2
                                   text: modelData.n + " " + m.g1(parent.gb); color: Tema.texto; font.pixelSize: Tema.tNota; font.features: ({"tnum": 1}) }
                            HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda(modelData.n + ": " + m.g1(parent.gb) + " GB")
                                                                     : Tema.quitarAyuda(modelData.n + ": " + m.g1(parent.gb) + " GB") }
                        }
                    }
                }
            }
            // Marcas en su sitio real (el total es ~30,9 GB, no 32)
            Item { id: eje; Layout.fillWidth: true; implicitHeight: 14
                Repeater { model: [0, 8, 16, 24]
                    Text { required property var modelData
                           x: Math.min(eje.width - width, eje.width * modelData / m.total)
                           text: modelData + (modelData === 24 ? " GB" : ""); color: Tema.gris2; font.pixelSize: Tema.tMin } }
            }
            Flow { Layout.fillWidth: true; spacing: Tema.e4
                Repeater { model: regla.tramos
                    Row { required property var modelData; spacing: Tema.e1
                        Rectangle { width: 8; height: 8; radius: Tema.radioPastilla; color: modelData.c; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: modelData.n; color: Tema.gris; font.pixelSize: Tema.tNota }
                        Text { text: m.g1(m.tr[modelData.k]) + " GB"; color: Tema.texto; font.pixelSize: Tema.tNota; font.weight: Font.Medium; font.features: ({"tnum": 1}) } } }
            }
        }

        // ── Tirones (detector yoga-parones); 14/11: arriba, justo bajo En uso ──
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.columnSpan: m.ancha ? 2 : 1
            id: tTirones
            titulo: "Tirones"; icono: "speed"
            readonly property int n10: m.parones.parones_10min || 0
            readonly property bool conDatos: m.parones.parones_10min !== undefined
            derecha: Chip { visible: m.grabando && tTirones.conDatos; pequeno: true
                            icono: tTirones.n10 > 10 ? "error" : tTirones.n10 > 0 ? "warning" : "check_circle"
                            texto: tTirones.n10 + " en 10 min"
                            tono: tTirones.n10 > 10 ? Tema.rojo : tTirones.n10 > 0 ? Tema.ambar : Tema.verde }
            Ajuste { icono: "radio_button_checked"; titulo: "Grabar parones"; descripcion: m.txtGrabando
                     tono: Tema.rojo; encendido: m.grabando
                Interruptor { activo: m.grabando; ocupado: m.cambiandoParones || m.parones.detector === "error"
                              onCambiado: function(v) { m.grabarParones(v) } } }
            Fila { visible: tTirones.conDatos; etiqueta: "Último parón"
                   valor: m.parones.ultimo ? m.parones.ultimo.quien + " · " + Math.round(m.parones.ultimo.ms) + " ms" : "—" }
            Fila { visible: tTirones.conDatos && !!m.parones.ultimo; etiqueta: "Causa"
                   valor: m.parones.ultimo ? (m.parones.ultimo.causa || "—") : "" }
            Fila { visible: tTirones.conDatos; etiqueta: "Último «sin responder»"
                   valor: m.parones.ultimo_sin_responder ? m.parones.ultimo_sin_responder.desde + " · "
                          + Math.round(m.parones.ultimo_sin_responder.s || 0) + " s" : "—" }
            Item { Layout.fillHeight: true }
            // Barrita de 24 h: rojo = tirón que se nota (congelón o parón ≥500 ms), ámbar = parones de 200-500 ms,
            // gris = solo parones cortos; alto = parones ≥200 ms (raíz, para que una hora mala no aplaste el resto)
            Text { text: "Últimas 24 h"; color: Tema.gris; font.pixelSize: Tema.tNota }
            Item { id: tira; Layout.fillWidth: true; implicitHeight: 44
                readonly property real tope: Math.sqrt(Math.max(20, Math.max.apply(null, m.horas.map(function(x) { return x.n200 }).concat([0]))))
                Row { anchors.fill: parent; spacing: 3
                    Repeater { model: m.horas
                        Item {
                            required property var modelData
                            readonly property bool rojo: modelData.congelado_s > 0 || modelData.n500 > 0
                            readonly property color tono: rojo ? Tema.rojo : modelData.n200 > 0 ? Tema.ambar : Tema.gris2
                            readonly property string ayuda: modelData.h + " h · " + (modelData.n === 0 ? "sin parones"
                                : modelData.n + " parones, " + modelData.n200 + " de ≥200 ms, " + modelData.n500 + " de ≥500 ms")
                                + (modelData.congelado_s > 0 ? " · congelado " + modelData.congelado_s + " s" : "")
                            width: (tira.width - 23 * 3) / 24; height: tira.height
                            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; radius: 1
                                        color: Tema.hundido }
                            Rectangle { anchors.bottom: parent.bottom; width: parent.width; radius: 2
                                        visible: modelData.n > 0; color: parent.tono
                                        height: Math.max(parent.rojo ? 8 : 3, parent.height * Math.sqrt(modelData.n200) / tira.tope)
                                        Behavior on height { NumberAnimation { duration: Tema.durValor; easing.type: Easing.OutCubic } } }
                            HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda(parent.ayuda) : Tema.quitarAyuda(parent.ayuda) }
                        }
                    }
                }
            }
            Item { Layout.fillWidth: true; implicitHeight: 14
                Repeater { model: m.horas.length === 24 ? [0, 6, 12, 18, 23] : []
                    Text { required property var modelData
                           x: Math.min(parent.width - width, (tira.width + 3) * modelData / 24)
                           text: modelData === 23 ? "ahora" : m.horas[modelData].h + " h"; color: Tema.gris2; font.pixelSize: Tema.tMin } }
            }
        }

        // ── Quién la usa (grupos de systemd, con su caché) + NPU ──
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.rowSpan: m.ancha ? 2 : 1
            titulo: "Quién la usa"; icono: "apps"
            Repeater { model: m.d.grupos || []
                ColumnLayout { required property var modelData; Layout.fillWidth: true; spacing: Tema.e1
                    RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                        Text { text: modelData.n; color: Tema.texto; font.pixelSize: Tema.tCuerpo; Layout.fillWidth: true; elide: Text.ElideRight }
                        Chip { visible: modelData.swap >= 0.2; pequeno: true; icono: "swap_vert"; texto: m.g1(modelData.swap) + " en swap"; tono: Tema.ambar }
                        Text { text: m.g1(modelData.gb) + " GB"; color: Tema.texto; font.pixelSize: Tema.tCuerpo; font.weight: Font.Medium; font.features: ({"tnum": 1}) }
                    }
                    Barra { Layout.fillWidth: true; implicitHeight: Tema.hBarraFina; lleno: modelData.gb / m.total
                            tono: modelData.c === "npu" ? Tema.azul : modelData.c === "brave" ? Tema.tintaIA : modelData.c === "otro" ? Tema.gris2 : Tema.morado }
                }
            }
            // 11/11: quién la ocupa, sin contar dos veces
            Text { visible: (m.d.grafica || []).length > 0; Layout.topMargin: Tema.e2
                   text: "En la gráfica · " + m.g1(m.tr.gpu) + " GB"; color: Tema.gris; font.pixelSize: Tema.tNota; font.weight: Font.DemiBold }
            Repeater { model: m.d.grafica || []
                RowLayout { required property var modelData; Layout.fillWidth: true; spacing: Tema.e2
                    Text { text: modelData.n; color: Tema.texto; font.pixelSize: Tema.tNota; Layout.preferredWidth: 150; elide: Text.ElideRight }
                    Barra { Layout.fillWidth: true; implicitHeight: Tema.hBarraFina; lleno: modelData.gb / Math.max(1, m.tr.gpu || 1); tono: Tema.morado }
                    Text { text: m.g1(modelData.gb) + " GB"; color: Tema.texto; font.pixelSize: Tema.tNota; font.weight: Font.Medium
                           font.features: ({"tnum": 1}); Layout.preferredWidth: 56; horizontalAlignment: Text.AlignRight }
                }
            }
            Item { Layout.fillHeight: true }
            Ajuste { visible: m.d.npu_activo || false
                     icono: "neurology"; titulo: "NPU"; tono: Tema.azul; encendido: m.npuGb > 0.5
                     descripcion: m.cambiando && !m.rendido ? "Descargando…" : m.npuGb > 0.5 ? m.g1(m.npuGb) + " GB fijos" : "Sin modelo"
                Boton { width: 140; icono: "eject"; texto: "Descargar"; tono: Tema.azul; activo: !m.cambiando && m.npuGb > 0.5
                        ayuda: "Suelta el modelo y su caché; vuelve solo al usar el Copilot"; onPulsado: m.descargarNpu() } }
        }

        // ── Salud del núcleo: presión, liberador, a la fuerza, trozos grandes ──
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true
            titulo: "Salud"; icono: "monitor_heart"
            derecha: Chip { pequeno: true; icono: m.rendido ? "error" : "check_circle"; texto: m.rendido ? "kswapd rendido" : "kswapd vivo"
                            tono: m.rendido ? Tema.rojo : Tema.verde
                            ayuda: "kswapd libera memoria en segundo plano; rendido = los programas lo hacen a la fuerza (tirones)" }
            GridLayout { Layout.fillWidth: true; columns: 2; columnSpacing: Tema.e2; rowSpacing: Tema.e2
                Metrica { icono: "compress"; valor: Math.round(m.psi) + " %"; etiqueta: "Presión"
                          tono: m.psi >= 10 ? Tema.rojo : m.psi >= 2 ? Tema.ambar : Tema.verde
                          ayuda: "Tiempo que algún programa esperó por memoria (últimos 10 s)" }
                Metrica { icono: "cleaning_services"; valor: Math.round(m.lib) + " %"; etiqueta: "kswapd liberando"
                          tono: m.lib >= 30 ? Tema.rojo : m.lib >= 8 ? Tema.ambar : Tema.verde
                          ayuda: "CPU del núcleo liberando: " + m.g1(m.d.pgsteal_kswapd_mb_s) + " MB/s" }
                Metrica { icono: "warning"; valor: m.g1(m.fuerza); etiqueta: "A la fuerza /min"
                          tono: m.fuerza >= 10 ? Tema.rojo : m.fuerza > 0 ? Tema.ambar : Tema.verde
                          ayuda: "Veces por minuto que un programa tuvo que liberar él (0 es lo bueno)" }
                Metrica { icono: "view_module"; valor: m.bloques >= 1024 ? m.g1(m.bloques / 1024) + " GB" : Math.round(m.bloques) + " MB"
                          etiqueta: "Trozos grandes libres"
                          tono: m.bloques >= 1024 ? Tema.verde : m.bloques >= 512 ? Tema.ambar : Tema.rojo
                          ayuda: "Bloques de 2-4 MB libres, los que pide la gráfica para pintar" }
            }
            Text { text: "Presión y liberador, 2 min"; color: Tema.gris; font.pixelSize: Tema.tNota }
            Item { Layout.fillWidth: true; Layout.fillHeight: true; implicitHeight: 48
                Spark { anchors.fill: parent; datos: m.hLib; tono: Tema.ambar; tope: 100 }
                Spark { anchors.fill: parent; datos: m.hPsi; tono: Tema.rojo; tope: 100 }
            }
        }

        // ── Swap ──
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true
            id: tSwap
            titulo: "Swap"; icono: "swap_vert"
            readonly property real mb: m.d.swap_total_mb || 0
            derecha: Chip { pequeno: true; icono: "swap_vert"; texto: tSwap.mb < 1 ? "Vacío" : Math.round(tSwap.mb) + " MB"
                            tono: tSwap.mb >= 512 ? Tema.ambar : Tema.verde }
            GridLayout { Layout.fillWidth: true; columns: 2; columnSpacing: Tema.e2; rowSpacing: Tema.e2
                Metrica { icono: "compress"; valor: m.g1((m.d.zram || [0])[0]) + " GB"; etiqueta: "zram de " + Math.round((m.d.zram || [0, 8])[1])
                          lleno: (m.d.zram || [0, 1])[0] / Math.max(1, (m.d.zram || [0, 1])[1]); tono: Tema.azul
                          ayuda: "RAM comprimida; ocupa " + m.g1(m.d.zram_compr) + " GB reales" }
                Metrica { icono: "hard_drive"; valor: m.g1((m.d.swapfile || [0])[0]) + " GB"; etiqueta: "disco de " + Math.round((m.d.swapfile || [0, 32])[1])
                          lleno: (m.d.swapfile || [0, 1])[0] / Math.max(1, (m.d.swapfile || [0, 1])[1]); tono: Tema.gris2 }
                Metrica { icono: "upload"; valor: m.g1(m.d.swap_sale_mb_s) + " MB/s"; etiqueta: "Sale"
                          tono: (m.d.swap_sale_mb_s || 0) >= 5 ? Tema.ambar : Tema.verde }
                Metrica { icono: "download"; valor: m.g1(m.d.swap_entra_mb_s) + " MB/s"; etiqueta: "Vuelve"
                          tono: (m.d.swap_entra_mb_s || 0) >= 5 ? Tema.ambar : Tema.verde
                          ayuda: "Si sube al volver a un programa, estaba en el swap: tirón" }
            }
        }

    }
}
