import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Pestaña Energía: cuánto queda. Batería (con el tope del 80 %) y Autonomía según el gasto; No dormir, Tapa e
// Informes (de la antigua Funciones, 04/11). Desde el 04/11 (paso 111) sin Perfil ni Consumo: la energía va de serie;
// del Consumo se queda «En qué se gasta» (solo lectura, 05/11).
ColumnLayout {
    id: e
    property bool activa: false
    spacing: Tema.e4

    // ── estado ───────────────────────────────────────────────
    property bool   cambiando: false
    property int    nivel: 0
    property string estadoCarga: ""
    property real   vatios: 0
    property real   whAhora: 0
    property real   whLlena: 0
    property real   whDiseno: 0
    property int    ciclos: -1
    property bool   proteccion: false
    property bool   proteccionDisponible: false
    property bool   enchufado: false
    property var    bat: null
    // 04/11 (de Funciones): no dormir, tapa e informes (hibernar fuera el 10/11). Estado de `yoga-control corto` (servidor|nodormir|proteccion|remoto|cargador)
    property bool   servidor: false
    property string nodormir: "off"       // off · inf · minutos · rN (solo el del escritorio remoto)
    property bool   ocupadoCtl: false
    // ndIndice (13/11): 0 = No · 1..8 = horas · 9 = ∞. nodormir llega como off · inf · minutos que quedan · rN (remoto).
    readonly property int ndIndice: nodormir === "off" || nodormir.charAt(0) === "r" ? 0
                                    : nodormir === "inf" ? 9
                                    : Math.max(1, Math.min(8, Math.ceil((parseInt(nodormir) || 0) / 60)))
    readonly property bool ndActivo: ndIndice > 0
    function ndEtiqueta(i) { return i === 0 ? "No" : i === 9 ? "∞" : i + " h" }
    function quedan(m) { var n = parseInt(m); return isNaN(n) ? "" : (n >= 60 ? Math.floor(n / 60) + " h " + (n % 60) + " min" : n + " min") }
    readonly property bool cargando: estadoCarga === "Charging"
    readonly property int  tope: proteccion ? 80 : 100
    readonly property real quedaH: {
        if (cargando || vatios < 0.5) return -1
        if (bat && bat.quedan_h) return bat.quedan_h
        return whAhora / vatios
    }
    readonly property real faltaH: (cargando && vatios > 0.5) ? Math.max(0, (whLlena * tope / 100 - whAhora) / vatios) : -1

    // Autonomía: la tabla de referencia + una fila «Actual» con el gasto de ahora, ordenadas por vatios (la actual se mueve entre ellas)
    // 05/11: con batería, el equipo entero; con el cable el
    // equipo no se mide (la batería no se descarga) y se usa el chip de cpustat, marcado «≈ chip»: dura algo menos de lo que dice.
    readonly property bool gastoEsChip: enchufado && wChip > 0.3
    readonly property real gastoVivo: (!enchufado && vatios > 0.3) ? vatios : (gastoEsChip ? wChip : -1)
    // 05/11: las barras se rehacen cada 5 s, no a cada lectura (2-3 s): una foto del gasto y de la energía.
    // La primera foto se toma en cuanto hay dato, para que «Actual» no tarde 5 s en salir al abrir.
    property real gastoFoto: -1
    property real whFoto: 0
    function fotoAuto() { e.gastoFoto = e.gastoVivo; e.whFoto = e.whAhora }
    onGastoVivoChanged: if (e.gastoFoto < 0 && e.gastoVivo > 0 && e.whAhora > 0) e.fotoAuto()
    Timer { interval: 5000; running: e.activa; repeat: true; triggeredOnStart: true; onTriggered: e.fotoAuto() }
    readonly property var filasAuto: {
        var rows = (bat && bat.tabla ? bat.tabla : []).map(function(x) { return { w: x.w, h: x.ahora_h, que: x.que, actual: false } })
        if (gastoFoto > 0 && whFoto > 0) rows.push({ w: gastoFoto, h: whFoto / gastoFoto, que: "ahora mismo", actual: true })
        rows.sort(function(a, b) { return a.w - b.w })
        return rows
    }
    readonly property real maxH: { var m = 1; for (var i = 0; i < filasAuto.length; i++) if (filasAuto[i].h > m) m = filasAuto[i].h; return m }
    function horas(h) {
        if (h < 0) return "·"
        var m = Math.round(h * 60)
        return m < 60 ? m + " min" : Math.floor(m / 60) + " h " + String(m % 60).padStart(2, "0")
    }
    function coma(x, d) { return x.toFixed(d) }
    // icono y nombre corto de cada fila de la tabla de autonomía (los vatios de bateria_historia.py)
    function cortoGasto(w) {
        var t = { 3: ["bedtime", "Reposo"], 5: ["terminal", "Terminal"], 7: ["person", "Tu media"],
                  10: ["smart_display", "Vídeo"], 15: ["build", "Compilar"], 20: ["local_fire_department", "Máximo"] }
        return t[w] || ["bolt", w + " W"]
    }
    property var    historiaW: []              // últimos ~60 valores del total para el Spark (de Consumo, 05/11)
    // 2026-11-01: desglose de vatios de cpustat-daemon (root lee RAPL): equipo (solo con batería), chip y sus partes, NPU.
    property var des: ({})
    function w(k) { var v = e.des[k]; return (v === undefined || v === "-") ? -1 : parseFloat(v) }
    readonly property real wEquipo: w("equipo")
    readonly property real wChip: w("chip")
    // pantalla, wifi, disco…: lo calcula cpustat con el chip medio de 10 s («portatil»); sin esa clave (versión vieja), la resta
    readonly property real wResto: e.des["portatil"] !== undefined ? w("portatil")
                                 : ((wEquipo >= 0 && wChip >= 0) ? Math.max(0, wEquipo - wChip) : -1)
    readonly property var partes: [
        { k: "nucleos", t: "Núcleos de la CPU", c: Tema.morado },
        { k: "grafica", t: "Gráfica",           c: Tema.azul },
        { k: "memoria", t: "Memoria",           c: Tema.rosa },
        { k: "resto",   t: "Resto del chip",    c: Tema.gris2 }
    ]
    readonly property real totalBarra: wEquipo > 0 ? wEquipo : (wChip > 0 ? wChip : 1)
    function vw(x) { return x < 0 ? "·" : (x < 10 ? x.toFixed(1) : Math.round(x)) + " W" }
    Lector {
        fixture: "energia-desglose"; activo: e.activa; cada: 2000
        orden: "cat /run/cpustat/desglose 2>/dev/null"
        onSalida: function(t) {
            var o = {}
            t.trim().split("\n").forEach(function(l) { var p = l.trim().split(/\s+/); if (p.length === 2) o[p[0]] = p[1] })
            e.des = o
            // guardar el total para el Spark (últimos 60 valores, ~2 min)
            var totalActual = e.wEquipo >= 0 ? e.wEquipo : e.wChip
            if (totalActual >= 0) {
                var h = e.historiaW.slice()
                h.push(totalActual)
                if (h.length > 60) h.shift()
                e.historiaW = h
            }
        }
    }

    // ── lectura ──────────────────────────────────────────────
    Lector {
        id: lee
        fixture: "energia-bateria"; activo: e.activa; cada: 3000
        orden: "B=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1); " +
               "[ -n \"$B\" ] && echo \"$(cat $B/capacity)|$(cat $B/status)|$(cat $B/power_now)|$(cat $B/energy_now)|$(cat $B/energy_full)|" +
               "$(cat /sys/bus/platform/drivers/ideapad_acpi/VPC2004:00/conservation_mode 2>/dev/null)|$(cat /sys/class/power_supply/ACAD/online 2>/dev/null)|" +
               "$(cat $B/energy_full_design)|$(cat $B/cycle_count 2>/dev/null)\""
        onSalida: function(t) {
            var b = t.trim().split("|")
            if (b.length >= 9) {
                e.nivel = parseInt(b[0]) || 0; e.estadoCarga = b[1]
                e.vatios = (parseInt(b[2]) || 0) / 1e6
                e.whAhora = (parseInt(b[3]) || 0) / 1e6; e.whLlena = (parseInt(b[4]) || 0) / 1e6
                e.proteccionDisponible = b[5] === "0" || b[5] === "1"; e.proteccion = b[5] === "1"
                e.enchufado = b[6] === "1" || e.estadoCarga === "Charging" || e.estadoCarga === "Full" || e.estadoCarga === "Not charging"
                e.whDiseno = (parseInt(b[7]) || 0) / 1e6
                e.ciclos = b[8] === "" ? -1 : parseInt(b[8])
            }
            e.cambiando = false
        }
    }
    Lector {
        fixture: "energia-autonomia"; activo: e.activa; cada: 60000
        orden: "python3 $HOME/.local/share/yoga-tui/bateria_historia.py --barra"
        onSalida: function(t) { try { e.bat = JSON.parse(t) } catch (x) { e.bat = null } }
    }

    Lector {
        id: leeCtl
        fixture: "energia-control"; activo: e.activa; cada: 4000
        orden: "PATH=$HOME/.local/bin:$PATH yoga-control corto"
        onSalida: function(t) {
            var c = t.trim().split("|")
            if (c.length >= 5) { e.servidor = c[0] === "on"; e.nodormir = c[1] }
            e.ocupadoCtl = false
        }
    }

    // ── escritura (solo comandos que ya existen) ─────────────
    Process {
        id: pon
        property string destino: ""
        command: ["sh", "-c", destino]
        onExited: lee.ahora()
    }
    function ejecutar(c) { e.cambiando = true; pon.destino = c; pon.running = true }
    Process {
        id: ponCtl
        property string orden: ""
        command: ["sh", "-c", "PATH=$HOME/.local/bin:$PATH " + orden]
        onExited: leeCtl.ahora()
    }
    function hacer(o) { e.ocupadoCtl = true; ponCtl.orden = o; ponCtl.running = true }
    // órdenes que enseñan lo que hacen: en una terminal (kitty), esperando Enter
    Process { id: term; property string orden: ""
              command: ["kitty", "--class", "yoga-funciones", "sh", "-c", "PATH=$HOME/.local/bin:$PATH " + orden + "; echo; printf 'Terminado. Pulsa Enter para cerrar… '; read x"] }
    function terminal(o) { term.orden = o; term.running = true }
    // 04/11 (paso 111): la tarjeta Perfil se retiró; el perfil de serie se elige en la barra de DMS
    function elegirTope(on)  { ejecutar("echo " + (on ? 1 : 0) + " | sudo -n tee /sys/bus/platform/drivers/ideapad_acpi/VPC2004:00/conservation_mode >/dev/null") }

    // ── cabecera ─────────────────────────────────────────────
    Cabecera { titulo: "Energía"; estado: e.cambiando ? "Aplicando…" : ""
               derecha: Chip { lleno: e.enchufado; tono: e.enchufado ? Tema.naranja : Tema.azul; icono: e.enchufado ? "power" : "battery_full"
                               texto: e.enchufado ? "Enchufado" : "Con batería" } }   // 11/11: el titular, antes en la tarjeta Batería

    GridLayout {
        Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
        columns: 2; columnSpacing: Tema.e3; rowSpacing: Tema.e3

        // ── fila 1: Batería | Autonomía ──
        Tarjeta {
            Layout.fillHeight: true
            titulo: "Batería"; icono: "battery_full"; tono: e.enchufado ? Tema.naranja : Tema.azul
            RowLayout { Layout.fillWidth: true; spacing: Tema.e4
                // batería pequeña de 5 barras
                Item {
                    Layout.preferredWidth: 62; Layout.preferredHeight: 32; Layout.alignment: Qt.AlignBaseline; baselineOffset: 31
                    readonly property color tono: e.cargando ? Tema.verdeSuave : (e.nivel < 20 ? Tema.rojo : (e.nivel < 40 ? Tema.ambar : Tema.texto))
                    readonly property int llenas: e.nivel > 0 ? Math.ceil(e.nivel / 20) : 0
                    Rectangle { id: cb; width: parent.width - 5; height: parent.height; radius: Tema.radioControl; color: "transparent"; border.width: 2; border.color: parent.tono
                        Row { anchors.fill: parent; anchors.margins: Tema.e1; spacing: 2
                            Repeater { model: 5
                                Rectangle { width: (parent.width - 2 * Tema.e1) / 5; height: parent.height; radius: 2; color: parent.parent.parent.tono
                                            opacity: index < parent.parent.parent.llenas ? 1 : 0.12 } } } }
                    Rectangle { anchors.left: cb.right; anchors.verticalCenter: parent.verticalCenter; width: 5; height: 12; radius: 2; color: parent.tono }
                    Ico { visible: e.cargando; anchors.centerIn: cb; text: "bolt"; lleno: true; font.pixelSize: 22; color: Tema.hundido }
                    Ico { visible: e.cargando; anchors.centerIn: cb; text: "bolt"; lleno: true; font.pixelSize: 17; color: Tema.sobreAcento }
                }
                // 05/11: el % en grande junto a la pila y los vatios a la derecha (antes al revés)
                Text { Layout.alignment: Qt.AlignBaseline; text: e.nivel + " %"
                       color: Tema.texto; font.pixelSize: Tema.tDatoGrande; font.weight: Font.DemiBold; font.features: ({"tnum": 1}) }
                Item { Layout.fillWidth: true }
                ColumnLayout { spacing: Tema.e1; Layout.alignment: Qt.AlignVCenter
                    // lo que entra (cargando) o gasta; con el cable y sin cargar la batería marca 0: el chip, como la barra
                    Text { Layout.alignment: Qt.AlignRight
                           readonly property real wVer: (e.enchufado && !e.cargando && e.wChip > 0) ? e.wChip : e.vatios
                           text: (wVer < 10 ? e.coma(wVer, 1) : Math.round(wVer)) + " W"
                           color: e.cargando ? Tema.verdeSuave : Tema.texto; font.pixelSize: Tema.tPagina; font.weight: Font.DemiBold; font.features: ({"tnum": 1}) }
                    Text { Layout.alignment: Qt.AlignRight; color: e.enchufado ? Tema.ambar : Tema.gris; font.pixelSize: Tema.tNota
                           text: e.cargando ? "Cargando" + (e.faltaH >= 0 ? " · faltan " + e.horas(e.faltaH) : "")
                               : e.enchufado ? (e.proteccion && e.nivel >= 80 ? "Parada en el 80 %" : e.estadoCarga === "Full" ? "Llena" : "Sin carga")
                               : (e.quedaH >= 0 ? "Quedan " + e.horas(e.quedaH) : "") }
                }
            }
            Barra { Layout.fillWidth: true; lleno: e.nivel / 100; marca: e.proteccion ? 0.8 : -1; tono: e.cargando ? Tema.verdeSuave : Tema.azul }
            Ajuste {
                icono: "shield"; titulo: "Tope del 80 %"
                ayuda: "Deja de cargar en el 80 % para alargar la vida de la batería"
                descripcion: e.proteccionDisponible ? "" : "no disponible"
                encendido: e.proteccion; tono: Tema.verde
                Interruptor { activo: e.proteccion; ocupado: !e.proteccionDisponible || e.cambiando; onCambiado: function(v) { e.elegirTope(v) } }
            }
            GridLayout { Layout.fillWidth: true; columns: 2; columnSpacing: Tema.e2; rowSpacing: Tema.e2
                Metrica { icono: "favorite"; tono: Tema.verde
                          valor: e.whDiseno > 0 ? Math.round(e.whLlena / e.whDiseno * 100) + " %" : "·"
                          etiqueta: "Salud"; ayuda: "Capacidad de la batería hoy frente a la de fábrica" }
                Metrica { icono: "autorenew"; tono: Tema.azul
                          valor: e.ciclos >= 0 ? String(e.ciclos) : "·"
                          etiqueta: "Ciclos"; ayuda: "Cargas completas acumuladas" }
                Metrica { icono: "battery_charging_full"; tono: Tema.ambar
                          valor: Math.round(e.whAhora) + " de " + Math.round(e.whLlena) + " Wh"
                          etiqueta: "Carga"; ayuda: "Energía que queda ahora frente a la batería llena" }
                Metrica { icono: "history"; tono: Tema.morado
                          valor: e.bat ? e.horas(e.bat.habitual_h) : "·"
                          etiqueta: "Habitual"; ayuda: "Lo que suele durar con tu uso real" }
            }
        }

        Tarjeta {
            Layout.fillHeight: true
            titulo: "Autonomía"; icono: "timelapse"; tono: Tema.ambar
            Text { visible: !e.bat; text: "Calculando…"; color: Tema.gris; font.pixelSize: Tema.tCuerpo }
            Repeater {
                model: e.filasAuto
                RowLayout {
                    id: filaAuto
                    required property var modelData
                    // 03/11: icono y una palabra; la frase larga («todo a tope», «tu media real»…) va a la barra de ayuda
                    readonly property var corto: modelData.actual ? ["my_location", "Ahora"] : e.cortoGasto(modelData.w)
                    readonly property string ayuda: modelData.actual ? (e.gastoEsChip ? "Con el cable solo se mide el chip: sin cable duraría algo menos (pantalla, wifi y disco aparte)"
                                                                                       : "Lo que gasta ahora mismo y cuánto duraría a ese ritmo")
                                                                     : modelData.w + " W, " + modelData.que + ": " + e.horas(modelData.h)
                    HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda(filaAuto.ayuda) : Tema.quitarAyuda(filaAuto.ayuda) }
                    Layout.fillWidth: true; spacing: Tema.e2
                    Text { text: modelData.actual ? "Actual" : modelData.w + " W"; Layout.preferredWidth: 50; horizontalAlignment: Text.AlignRight
                           color: modelData.actual ? Tema.tintaIA : Tema.texto; font.pixelSize: Tema.tCuerpo; font.weight: Font.DemiBold; font.features: ({"tnum": 1}) }
                    Rectangle { Layout.fillWidth: true; implicitHeight: modelData.actual ? 32 : 28; radius: Tema.radioControl
                        color: modelData.actual ? Tema.seleccion : Tema.elevado
                        border.width: modelData.actual ? 1.5 : 0; border.color: Tema.acento
                        Rectangle { width: Math.max(parent.height, parent.width * modelData.h / e.maxH); height: parent.height; radius: Tema.radioControl
                                    color: modelData.actual ? Tema.suave(Tema.acento, 0.55) : Tema.suave(Tema.texto, 0.10)
                                    Behavior on width { NumberAnimation { duration: Tema.durValor; easing.type: Easing.OutCubic } } }
                        Row { anchors.left: parent.left; anchors.leftMargin: Tema.e3; anchors.verticalCenter: parent.verticalCenter; spacing: Tema.e2
                            Ico { text: filaAuto.corto[0]; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter
                                  color: modelData.actual ? Tema.sobreAcento : Tema.gris }
                            Text { text: modelData.actual ? filaAuto.corto[1] + " · " + (e.gastoEsChip ? "≈ chip " : "") + e.coma(modelData.w, 1) + " W" : filaAuto.corto[1]
                                   anchors.verticalCenter: parent.verticalCenter
                                   color: modelData.actual ? Tema.sobreAcento : Tema.gris; font.pixelSize: Tema.tNota; font.weight: modelData.actual ? Font.DemiBold : Font.Normal } }
                    }
                    // la prevista con el gasto de ahora, resaltada en el color de lo elegido (05/11)
                    Text { text: e.horas(modelData.h); Layout.preferredWidth: 74; horizontalAlignment: Text.AlignRight
                           color: modelData.actual ? Tema.tintaIA : Tema.texto; font.pixelSize: modelData.actual ? Tema.tTarjeta + 2 : Tema.tCuerpo
                           font.weight: modelData.actual ? Font.Bold : Font.DemiBold; font.features: ({"tnum": 1}) }
                }
            }
        }

        // ── fila 2: En qué se gasta (de la antigua Consumo, solo lectura; 05/11) ──
        Tarjeta {
            Layout.rowSpan: 2; Layout.fillWidth: true; Layout.fillHeight: true
            titulo: "En qué se gasta"; icono: "pie_chart"; tono: Tema.morado
            Text { visible: e.wChip < 0; text: "Sin datos de cpustat"; color: Tema.gris; font.pixelSize: Tema.tCuerpo }
            RowLayout { visible: e.wChip >= 0; Layout.fillWidth: true; spacing: Tema.e2
                Text { Layout.alignment: Qt.AlignBaseline; text: e.vw(e.wEquipo >= 0 ? e.wEquipo : e.wChip)
                       color: Tema.texto; font.pixelSize: Tema.tCifra; font.weight: Font.DemiBold; font.features: ({"tnum": 1}) }
                Text { Layout.alignment: Qt.AlignBaseline; Layout.fillWidth: true; text: e.wEquipo >= 0 ? "equipo" : "chip"
                       color: Tema.gris; font.pixelSize: Tema.tCuerpo }
            }
            // una barra apilada: las partes del chip y, con batería, el resto del portátil
            Item {
                visible: e.wChip >= 0
                Layout.fillWidth: true; Layout.preferredHeight: 12
                Rectangle { anchors.fill: parent; radius: Tema.radioControl; color: Tema.pista }
                Row {
                    anchors.fill: parent; clip: true
                    Repeater {
                        model: e.partes.concat(e.wResto >= 0 ? [{ k: "_portatil", c: Tema.gris }] : [])
                        Rectangle {
                            required property var modelData
                            readonly property real x0: modelData.k === "_portatil" ? e.wResto : Math.max(0, e.w(modelData.k))
                            width: parent.width * Math.min(1, x0 / e.totalBarra); height: parent.height; color: modelData.c
                            Behavior on width { NumberAnimation { duration: Tema.durValor; easing.type: Easing.OutCubic } }
                        }
                    }
                }
            }
            Fila { visible: e.wEquipo >= 0 && e.wChip >= 0; etiqueta: "Chip"; valor: e.vw(e.wChip) }
            Repeater {
                model: e.wChip >= 0 ? e.partes : []
                Fila { required property var modelData; etiqueta: modelData.t; valor: e.vw(e.w(modelData.k)); punto: modelData.c }
            }
            Fila { visible: e.wEquipo >= 0; etiqueta: "Resto"; valor: e.vw(e.wResto); punto: Tema.gris; ayuda: "Pantalla, wifi, disco y el resto del portátil fuera del chip" }
            Rectangle { visible: e.wChip >= 0; Layout.fillWidth: true; height: 1; color: Tema.linea }
            Fila {
                readonly property real pct: e.w("npu")
                etiqueta: "NPU"
                valor: pct > 0 ? Math.round(pct) + " % · " + (e.des["npu_mhz"] || "·") + " MHz" : (pct === 0 ? "parada" : "·")
                ayuda: "Uso de la NPU (la que mueve Copilot en el portátil) y su frecuencia"
                punto: pct > 0 ? Tema.verde : Tema.gris2
            }
            Rectangle { visible: e.wChip >= 0 && e.historiaW.length > 1; Layout.fillWidth: true; height: 1; color: Tema.linea }
            ColumnLayout { visible: e.wChip >= 0 && e.historiaW.length > 1; Layout.fillWidth: true; spacing: Tema.e1
                Text { text: "Últimos 2 min"; color: Tema.gris; font.pixelSize: Tema.tNota }
                Spark { Layout.fillWidth: true; implicitHeight: 48; datos: e.historiaW; tono: Tema.morado }
            }
        }

        // ── fila 3: No dormir | Tapa ──
        Tarjeta {
            Layout.fillHeight: true
            titulo: "No dormir"; icono: "bedtime_off"; tono: Tema.azul
            nota: e.nodormir === "inf" ? "hasta quitarlo" : (e.ndActivo ? "quedan " + e.quedan(e.nodormir) : (e.nodormir.charAt(0) === "r" ? "por el escritorio remoto" : "apagado"))
            RowLayout { Layout.fillWidth: true
                Text { Layout.fillWidth: true; font.features: ({"tnum": 1}); font.weight: Font.DemiBold
                       font.pixelSize: e.ndActivo ? 30 : Tema.tCuerpo
                       color: e.ndActivo ? Tema.ambar : Tema.gris
                       text: e.ndActivo ? (e.nodormir === "inf" ? "Hasta quitarlo" : e.quedan(e.nodormir)) : "Ni tapa ni reposo" }
                Text { text: e.ndEtiqueta(e.ndIndice); color: Tema.texto; font.pixelSize: Tema.tTarjeta; font.weight: Font.DemiBold }
            }
            Barra { visible: e.ndActivo; Layout.fillWidth: true; tono: Tema.ambar
                    lleno: e.nodormir === "inf" ? 1 : Math.max(0, Math.min(1, (parseInt(e.nodormir) || 0) / (e.ndIndice * 60))) }
            Deslizador { id: nd; Layout.fillWidth: true; minimo: 0; maximo: 9; tono: Tema.azul; opacity: e.ocupadoCtl ? 0.5 : 1
                         ayuda: "Evitar que el Yoga se apague o entre en reposo: útil para descargas largas o servirlo desde otro sitio"
                         marcas: [ {v: 0, t: "No"}, {v: 1, t: "1 h"}, {v: 2, t: "2 h"}, {v: 3, t: "3 h"}, {v: 4, t: "4 h"},
                                   {v: 5, t: "5 h"}, {v: 6, t: "6 h"}, {v: 7, t: "7 h"}, {v: 8, t: "8 h"}, {v: 9, t: "∞"} ]
                         valor: e.ndIndice
                         onSoltado: function(v) { var m = Math.round(v); e.hacer("yoga-control nodormir " + (m === 0 ? "off" : m === 9 ? "inf" : (m * 60)))
                                                   nd.valor = Qt.binding(function() { return e.ndIndice }) } }
        }

        Tarjeta {
            Layout.fillHeight: true
            titulo: "Tapa"; icono: "bedtime"; tono: Tema.verde
            Ajuste {
                icono: "dns"
                titulo: "Sin dormir con tapa"
                ayuda: "Con la tapa cerrada, el Yoga sigue corriendo en vez de dormirse: modo servidor"
                tono: Tema.verde
                encendido: e.servidor
                Interruptor { activo: e.servidor; ocupado: e.ocupadoCtl; onCambiado: function(v) { e.hacer("yoga-control servidor " + (v ? "on" : "off")) } }
            }
            // 10/11: sin botón Hibernar (hibernación quitada; swap solo zram)
        }

        // ── fila 4: Informes (todo el ancho, 3 botones en una fila) ──
        Tarjeta {
            Layout.columnSpan: 2
            titulo: "Informes"; icono: "monitoring"; tono: Tema.ambar
            RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                Boton { Layout.preferredWidth: 1; icono: "battery_profile"; texto: "Informe semanal"; tono: Tema.ambar; onPulsado: e.hacer("yoga informe")
                        ayuda: "Resumen de la semana: autonomía, ciclos, consumo y momentos de gasto" }
                Boton { Layout.preferredWidth: 1; icono: "query_stats"; texto: "¿Quién gasta?"; tono: Tema.ambar; onPulsado: e.hacer("yoga consumo")
                        ayuda: "Qué procesos están gastando más batería ahora" }
                Boton { Layout.preferredWidth: 1; icono: "health_and_safety"; texto: "Salud de la batería"; tono: Tema.ambar; onPulsado: e.terminal("yoga bateria")
                        ayuda: "Salud de la batería frente a la de fábrica y cuántos ciclos lleva" }
            }
        }
    }
}
