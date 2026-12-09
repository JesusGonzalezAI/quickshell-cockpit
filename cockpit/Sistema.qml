import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Pestaña Sistema (2026-10-31): lo del widget de vatios con historia, la salud de `yoga salud`, los que más gastan y el equipo.
// 01/12: arriba, la placa del portátil (chip, memoria, NVMe)
// en Casa: el chip (núcleos por bloque, temperatura con uso debajo, Arc, NPU y la memoria, que en Lunar Lake va en el propio
// chip) y el NVMe en su ranura con foto y desgaste (bin/yoga-panel-disco, por udisks, sin root).
ColumnLayout {
    id: s
    property bool activa: false
    property var  r: null          // ShellRoot: lNpu, lRam, lGrafica…
    spacing: Tema.e3

    property real w: 0
    property real temp: 0
    property real ghz: 0
    property real libreGb: 0
    property real fan: 0
    property var  hW: []
    property var  hT: []
    property var  hG: []
    property real memTotal: 0
    property real memUsada: 0
    property var  gastan: []
    property string carga: ""
    property var  salud: ({})
    property string kernel: ""
    property string arriba: ""
    property real discoTotal: 0
    property real discoUsado: 0
    property var  pantallas: []
    property real cpuBase: 2.2
    property real cpuMax: 4.7
    property real cpuTope: 4.7       // máximo permitido ahora (con el turbo apagado, la base)
    property real gpuAct: 0
    property real gpuMax: 1950
    property real gpuMin: 0
    property real gpuCarga: 0          // % de uso: ciclos de render/compute de todos los programas (fdinfo de DRM, como nvtop) entre dos lecturas
    property real _r0: -1              // 04/11: antes salía de gtidle, que se congela si la gráfica no duerme (mín 1500) y daba 0 o 100
    property real _c0: 0
    property real _t0: 0
    readonly property int memInstalada: Math.ceil(memTotal / 4) * 4   // 30,9 GB que ve Linux = 32 GB de placa
    // 01/12: lo de la placa (como Casa)
    property var  hilos: []            // % de cada hilo ahora (delta de /proc/stat)
    property var  _st: ({})            // última lectura de /proc/stat por hilo: { busy, tot }
    property var  frec: []             // MHz de cada hilo ahora
    property var  fmax: []             // MHz máximos de cada hilo (grandes 4,7-4,8; compactos 3,7)
    property var  hU: []               // uso medio de CPU (%) para el área bajo la temperatura
    property real cpuPct: 0
    property var  nv: ({})             // el NVMe: yoga-panel-disco
    readonly property real cargaN: parseFloat((carga || "0").split(" ")[0]) || 0
    readonly property real npuGb: r && r.lNpu && r.lNpu.activo ? (r.lNpu.mem_gb || 0) : 0
    // bloques de núcleos: los que llegan a ~el máximo son los grandes; el resto, compactos (Lunar Lake: 4 + 4, un hilo cada uno)
    readonly property var grupos: {
        if (!fmax.length) return []
        var tope = Math.max.apply(null, fmax), g = [{ n: "grandes", i: [] }, { n: "compactos", i: [] }]
        for (var k = 0; k < fmax.length; k++) g[fmax[k] >= tope - 500 ? 0 : 1].i.push(k)
        return g.filter(function(x) { return x.i.length }).map(function(x) {
            var ahora = 0, max = 0
            for (var j = 0; j < x.i.length; j++) { ahora += (s.frec[x.i[j]] || 0); max = Math.max(max, s.fmax[x.i[j]]) }
            return { nombre: x.n, cuantos: x.i.length, ahora: ahora / x.i.length / 1000, tope: Math.min(max / 1000, x.n === "grandes" ? s.cpuTope : 99),
                     nucleos: x.i.map(function(h) { return [s.hilos[h] || 0] }) }
        })
    }

    function push(a, v) { var n = a.slice(-59); n.push(v); return n }
    function f1(x) { return x.toFixed(1) }
    function coma(x, d) { return x.toFixed(d === undefined ? 1 : d).replace(".", ",") }
    function tonoTemp(t) { return t > 85 ? Tema.rojo : t > 70 ? Tema.ambar : Tema.texto }
    function horas(h) { var n = parseFloat(h); return isNaN(n) ? "·" : n < 48 ? Math.round(n) + " h" : Math.round(n / 24) + " d" }

    Lector {
        fixture: "sistema-vivo"; activo: s.activa; cada: 2000
        orden: "cat /run/cpustat/panel 2>/dev/null | head -1; " +
               "d=$(dirname $(grep -l '^lenovo_wmi_other$' /sys/class/hwmon/hwmon*/name 2>/dev/null) 2>/dev/null); echo \"fan $(cat $d/fan1_input $d/fan4_input 2>/dev/null | sort -n | tail -1)\"; " +
               "awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{print \"mem\", t, a}' /proc/meminfo; echo \"load $(cut -d' ' -f1-3 /proc/loadavg)\"; " +
               "P=/sys/devices/system/cpu/cpu0/cpufreq; echo \"cpu $(cat $P/base_frequency) $(cat $P/scaling_max_freq) $(cat $P/cpuinfo_max_freq) $(cat /sys/devices/system/cpu/intel_pstate/no_turbo)\"; " +
               "G=/sys/class/drm/card0/device/tile0/gt0/freq0; echo \"gpu $(cat $G/act_freq) $(cat $G/max_freq) $(cat $G/min_freq) " +
               "$(grep -hs -E '^drm-(client-id|cycles-rcs|cycles-ccs|total-cycles-rcs):' /proc/[0-9]*/fdinfo/* | awk '/^drm-client-id/{id=$2} /^drm-cycles-rcs/{r[id]=$2} " +
               "/^drm-cycles-ccs/{c[id]=$2} /^drm-total-cycles-rcs/{t=$2} END{for(i in r)R+=r[i]; for(i in c)C+=c[i]; print R+0, C+0, t+0}')\"; " +
               // 11/11: CPU de AHORA (delta de /proc/<pid>/stat, como top). `ps pcpu` es la media desde que nació:
               // un python recién lanzado salía siempre al 100 %
               "PATH=$HOME/.local/bin:$PATH yoga-procesos 6; " +
               // 01/12: lo de cada hilo para los bloques de núcleos (el glob cpu[0-9]* vale hasta 10 hilos: el Yoga tiene 8)
               "grep '^cpu[0-9]' /proc/stat | sed 's/^/st /'; C=/sys/devices/system/cpu; " +
               "echo \"frec $(cat $C/cpu[0-9]*/cpufreq/scaling_cur_freq | tr '\\n' ' ')\"; echo \"fmax $(cat $C/cpu[0-9]*/cpufreq/cpuinfo_max_freq | tr '\\n' ' ')\""
        onSalida: function(t) {
            var ls = t.split("\n"), tp = [], st = ({}), pct = [], hay = false
            for (var i = 0; i < ls.length; i++) {
                var l = ls[i]
                if (i === 0) {
                    var f = l.trim().split(/\s+/)
                    if (f.length === 8) { s.w = parseFloat(f[1]) || 0; s.temp = parseFloat(f[3]) || 0; s.ghz = parseFloat(f[5]) || 0; s.libreGb = parseFloat(f[7]) || 0
                        s.hW = s.push(s.hW, s.w); s.hT = s.push(s.hT, s.temp); s.hG = s.push(s.hG, s.ghz) }
                } else if (l.indexOf("fan ") === 0) s.fan = (parseInt(l.substring(4)) || 0) / 1000
                else if (l.indexOf("mem ") === 0) { var m = l.split(" "); s.memTotal = (parseInt(m[1]) || 0) / 1048576; s.memUsada = s.memTotal - (parseInt(m[2]) || 0) / 1048576 }
                else if (l.indexOf("load ") === 0) s.carga = l.substring(5)
                else if (l.indexOf("cpu ") === 0) { var c = l.split(" "); s.cpuBase = (parseInt(c[1]) || 2200000) / 1e6; s.cpuMax = (parseInt(c[3]) || 4700000) / 1e6
                                                    s.cpuTope = c[4] === "1" ? s.cpuBase : (parseInt(c[2]) || 4700000) / 1e6 }
                else if (l.indexOf("gpu ") === 0) { var g = l.split(" "); s.gpuAct = parseInt(g[1]) || 0; s.gpuMax = parseInt(g[2]) || 1950; s.gpuMin = parseInt(g[3]) || 0
                                                    var cr = parseFloat(g[4]), cc = parseFloat(g[5]), tt = parseFloat(g[6])
                                                    // un programa que cierra resta sus ciclos: ese salto se ignora (max con 0)
                                                    if (!isNaN(tt) && s._r0 >= 0 && tt > s._t0)
                                                        s.gpuCarga = Math.max(0, Math.min(100, 100 * Math.max(cr - s._r0, cc - s._c0, 0) / (tt - s._t0)))
                                                    if (!isNaN(tt) && tt > 0) { s._r0 = cr; s._c0 = cc; s._t0 = tt } }
                else if (l.indexOf("top ") === 0) { var p = l.substring(4).trim().split(/\s+/); tp.push({ c: parseFloat(p[0]) || 0, m: (parseInt(p[1]) || 0) / 1048576, k: parseInt(p[2]) || 1, n: p.slice(3).join(" ") }) }   // 11/11: por programa (k = procesos que suma) y memoria propia
                else if (l.indexOf("st cpu") === 0) {   // user nice system idle iowait irq softirq steal
                    var q = l.split(/\s+/), h = parseInt(q[1].substring(3)), v = q.slice(2, 10).map(Number)
                    var tot = v.reduce(function(a, b) { return a + (b || 0) }, 0), busy = tot - (v[3] || 0) - (v[4] || 0)
                    st[h] = { busy: busy, tot: tot }
                    var pr = s._st[h]
                    pct[h] = pr && tot > pr.tot ? Math.max(0, Math.min(100, 100 * (busy - pr.busy) / (tot - pr.tot))) : 0
                    if (pr) hay = true
                }
                else if (l.indexOf("frec ") === 0) s.frec = l.substring(5).trim().split(/\s+/).map(function(x) { return (parseInt(x) || 0) / 1000 })
                else if (l.indexOf("fmax ") === 0) s.fmax = l.substring(5).trim().split(/\s+/).map(function(x) { return (parseInt(x) || 0) / 1000 })
            }
            s._st = st
            if (hay) {
                s.hilos = pct
                s.cpuPct = pct.length ? pct.reduce(function(a, b) { return a + (b || 0) }, 0) / pct.length : 0
                s.hU = s.push(s.hU, s.cpuPct)
            }
            // 11/11: sin lectura anterior (primera vez, pestaña cerrada >10 s) llega vacío: se dejan los de antes
            if (tp.length) s.gastan = tp.slice(0, 5)
        }
    }
    Lector {
        fixture: "sistema-salud"; activo: s.activa; cada: 30000
        orden: "PATH=$HOME/.local/bin:$PATH yoga-salud corto 2>/dev/null | head -1; echo \"kernel $(uname -r)\"; awk '{d=int($1/86400); h=int($1%86400/3600); m=int($1%3600/60); printf \"up %s%d h %d min\\n\", (d>0 ? d\" d \" : \"\"), h, m}' /proc/uptime; " +
               "echo \"disco $(df -B1 --output=size,used / | tail -1)\"; echo \"pant $(NIRI_SOCKET=${NIRI_SOCKET:-$(ls $XDG_RUNTIME_DIR/niri.*.sock 2>/dev/null | head -1)} niri msg --json outputs 2>/dev/null | python3 -c \"import json,sys\n" +
               "try:\n d=json.load(sys.stdin)\n def m(v, c): return v['modes'][v['current_mode']][c] if v.get('current_mode') is not None else 0\n" +
               " print(';'.join('%s|%s|%s|%s|%d' % (k, m(v, 'width'), m(v, 'height'), (v.get('logical') or {}).get('scale', 0), round(m(v, 'refresh_rate') / 1000)) for k, v in d.items()))\n" +
               "except Exception: pass\")\"; PATH=$HOME/.local/bin:$PATH yoga-panel-disco 2>/dev/null"
        onSalida: function(t) {
            var ls = t.split("\n")
            var f = (ls[0] || "").split("|")
            if (f.length >= 7) s.salud = { nivel: f[0], resumen: f[1], copiaH: f[2], copiaTam: f[3], caidas: f[4], fallidos: f[5], libre: f[6] }
            for (var i = 1; i < ls.length; i++) {
                var l = ls[i]
                if (l.indexOf("kernel ") === 0) s.kernel = l.substring(7)
                else if (l.indexOf("up ") === 0) s.arriba = l.substring(3)
                else if (l.indexOf("disco ") === 0) { var d = l.substring(6).trim().split(/\s+/); s.discoTotal = (parseFloat(d[0]) || 0) / 1e9; s.discoUsado = (parseFloat(d[1]) || 0) / 1e9 }
                else if (l.indexOf("nvme ") === 0) {   // modelo|°C|gen|x|x máx|horas|TB escritos|vida|reserva|errores|apagados
                    var n = l.substring(5).split("|"), nu = function(x) { var v = parseFloat(x); return isNaN(v) ? -1 : v }
                    if (n.length >= 11) s.nv = { modelo: n[0], temp: nu(n[1]), gen: n[2], x: n[3], xMax: n[4], horas: nu(n[5]), tb: nu(n[6]),
                                                vida: nu(n[7]), reserva: nu(n[8]), errores: nu(n[9]), apagados: nu(n[10]) }
                }
                else if (l.indexOf("pant ") === 0) {
                    var ps = l.substring(5).split(";"), o = []
                    for (var j = 0; j < ps.length; j++) { var q = ps[j].split("|"); if (q.length >= 4 && q[0]) o.push({ n: q[0], w: q[1], h: q[2], e: q[3], hz: q[4] || "0" }) }
                    s.pantallas = o
                }
            }
        }
    }
    Process { id: monitor; command: ["flatpak", "run", "net.nokyan.Resources"] }
    // Mantenimiento: abre una terminal (kitty) que ejecuta la orden de `yoga` y espera Enter; nunca se lanza sin el segundo clic.
    Process { id: term; property string orden: ""
              command: ["kitty", "--class", "yoga-mantenimiento", "sh", "-c", "PATH=$HOME/.local/bin:$PATH " + orden + "; echo; printf 'Terminado. Pulsa Enter para cerrar… '; read x"] }
    function lanzarTerminal(o) { term.orden = o; term.running = true }

    readonly property color colSalud: salud.nivel === "ok" ? Tema.verde : salud.nivel === "aviso" ? Tema.ambar : salud.nivel === "mal" ? Tema.rojo : Tema.gris

    Cabecera { titulo: "Sistema"   // 11/11: el titular = el semáforo de yoga salud (el detalle, en la tarjeta Salud)
               derecha: Chip { texto: s.salud.nivel === "ok" ? "Sano" : s.salud.nivel === "aviso" ? "Aviso" : s.salud.nivel === "mal" ? "Revisar" : "Leyendo"
                               icono: s.salud.nivel === "ok" ? "check_circle" : s.salud.nivel ? "warning" : "hourglass_empty"
                               tono: s.colSalud; lleno: s.salud.nivel === "mal"; ayuda: s.salud.resumen || "" } }

    // ── La placa (01/12): a la izquierda el chip con todo lo que vive en él; a la derecha el
    // NVMe en su ranura y, debajo, potencia y ventilador (hélice quieta: azul si va) ──
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: placa.implicitHeight + 2 * Tema.e3
        radius: Tema.radioTarjeta; color: Tema.hundido; border.width: 1; border.color: Tema.linea
        GridLayout {
            id: placa; x: Tema.e3; y: Tema.e3; width: parent.width - 2 * Tema.e3
            columns: s.width > 820 ? 2 : 1; columnSpacing: Tema.e3; rowSpacing: Tema.e3

            Encapsulado {
                Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                Rectangle {   // el procesador
                    Layout.fillWidth: true
                    implicitHeight: die.implicitHeight + 2 * Tema.e3
                    radius: Tema.radioControl; color: Tema.tarjeta; border.width: 1; border.color: Tema.linea
                    ColumnLayout {
                        id: die; x: Tema.e3; y: Tema.e3; width: parent.width - 2 * Tema.e3; spacing: Tema.e2
                        RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                            Rectangle { implicitWidth: marca.implicitWidth + 2 * Tema.e1 + 2; implicitHeight: marca.implicitHeight + 2
                                        radius: Tema.radioControl / 2; color: "transparent"; border.width: 1; border.color: Tema.gris
                                Text { id: marca; anchors.centerIn: parent; text: "intel"; color: Tema.texto; font.pixelSize: Tema.tMin; font.weight: Font.Bold } }
                            Text { text: "CORE ULTRA 7 258V"; color: Tema.gris; font.pixelSize: Tema.tNota; font.weight: Font.DemiBold; font.letterSpacing: 1; Layout.fillWidth: true; elide: Text.ElideRight }
                            Text { text: Math.round(s.cpuPct) + " %  ·  " + (s.hilos.length || 8) + " hilos"; color: Tema.gris; font.pixelSize: Tema.tNota; font.features: ({"tnum": 1}) }
                        }
                        RowLayout { Layout.fillWidth: true; spacing: Tema.e3
                            Text { text: Math.round(s.temp) + " °C"; color: s.tonoTemp(s.temp); font.pixelSize: Tema.tCifra; font.weight: Font.DemiBold; font.features: ({"tnum": 1}) }
                            ColumnLayout { Layout.fillWidth: true; spacing: 0
                                Spark { Layout.fillWidth: true; Layout.preferredHeight: 36; datos: s.hT; area: s.hU; piso: 30; tope: 100; tono: Tema.ambar; tonoArea: Tema.verde
                                        HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda("Temperatura del chip (línea) y uso de CPU (área) de los últimos 2 minutos") : Tema.quitarAyuda("Temperatura del chip (línea) y uso de CPU (área) de los últimos 2 minutos") } }
                                Text { Layout.alignment: Qt.AlignRight; visible: s.hT.length > 1
                                       text: Math.max(1, Math.round(s.hT.length * 2 / 60)) + " min  ·  " + Math.round(Math.min.apply(null, s.hT.length ? s.hT : [0])) + "-" + Math.round(Math.max.apply(null, s.hT.length ? s.hT : [0])) + " °C"
                                       color: Tema.gris; font.pixelSize: Tema.tMin; font.features: ({"tnum": 1}) }
                            }
                        }
                        RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                            Repeater { model: s.grupos
                                Nucleos { required property var modelData
                                          cuantos: modelData.cuantos; nombre: modelData.nombre; ghzAhora: modelData.ahora; ghzTope: modelData.tope; nucleos: modelData.nucleos
                                          ayuda: modelData.nombre === "grandes" ? "Núcleos grandes (Lion Cove): frecuencia media ahora / máximo permitido" : "Núcleos compactos de bajo consumo (Skymont): frecuencia media ahora / máximo" }
                            }
                        }
                        RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                            Text { text: "carga"; color: Tema.gris; font.pixelSize: Tema.tNota }
                            Barra { Layout.fillWidth: true; implicitHeight: Tema.hBarraFina; lleno: s.cargaN / Math.max(1, s.hilos.length || 8)
                                    tono: s.cargaN / Math.max(1, s.hilos.length || 8) > 0.9 ? Tema.ambar : Tema.verde
                                    HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda("Carga del último minuto sobre los hilos que hay (1, 5 y 15 min: " + s.carga + ")") : Tema.quitarAyuda("Carga del último minuto sobre los hilos que hay (1, 5 y 15 min: " + s.carga + ")") } }
                            Text { text: s.coma(s.cargaN) + " / " + (s.hilos.length || 8); color: Tema.gris; font.pixelSize: Tema.tNota; font.features: ({"tnum": 1}) }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: Tema.linea }
                        RowLayout { Layout.fillWidth: true; spacing: Tema.e2   // 11/11: el detalle vive en la pestaña Gráfica; esta fila lleva allí
                            Text { text: "Arc 140V"; color: Tema.texto; font.pixelSize: Tema.tCuerpo; font.weight: Font.Medium; Layout.preferredWidth: 84 }
                            Barra { Layout.fillWidth: true; implicitHeight: Tema.hBarraFina; lleno: s.gpuCarga / 100; tono: s.r && s.r.lGrafica && s.r.lGrafica !== "libre" ? Tema.ambar : Tema.verde }
                            Text { text: Math.round(s.gpuCarga) + " %  ·  " + (s.gpuAct > 0 ? s.gpuAct + " MHz" : "dormida") + (s.gpuMin > 0 ? "  ·  mín " + s.gpuMin : "") + (s.r && s.r.lGrafica && s.r.lGrafica !== "libre" ? "  ·  " + s.r.lGrafica : "")
                                   color: Tema.gris; font.pixelSize: Tema.tNota; font.features: ({"tnum": 1}) }
                            Ico { text: "chevron_right"; font.pixelSize: 18; color: Tema.tintaIA }
                            HoverHandler { cursorShape: Qt.PointingHandCursor
                                           onHoveredChanged: hovered ? Tema.mostrarAyuda("Uso de la gráfica integrada, frecuencia ahora y mínimo puesto en Consumo (sirve el escritorio, embed y rerank)") : Tema.quitarAyuda("Uso de la gráfica integrada, frecuencia ahora y mínimo puesto en Consumo (sirve el escritorio, embed y rerank)") }
                            TapHandler { onTapped: if (s.r) s.r.seccion = "grafica" }
                        }
                        RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                            Text { text: "NPU"; color: Tema.texto; font.pixelSize: Tema.tCuerpo; font.weight: Font.Medium; Layout.preferredWidth: 84 }
                            Barra { Layout.fillWidth: true; implicitHeight: Tema.hBarraFina; lleno: s.r && s.r.lNpu && s.r.lNpu.activo ? s.r.lNpu.pct / 100 : 0; tono: Tema.morado }
                            Text { text: s.r && s.r.lNpu ? (s.r.lNpu.activo ? s.r.lNpu.pct + " %  ·  " + s.f1(s.r.lNpu.mem_gb || 0) + " GB" : "parada") : "·"
                                   color: Tema.gris; font.pixelSize: Tema.tNota; font.features: ({"tnum": 1}) }
                            HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda("Uso de la NPU y memoria que ocupa (sirve Copilot y el reescribir)") : Tema.quitarAyuda("Uso de la NPU y memoria que ocupa (sirve Copilot y el reescribir)") }
                        }
                    }
                }
                // la memoria va DENTRO del encapsulado: en Lunar Lake son dos pastillas LPDDR5X pegadas al chip (no ampliable)
                RowLayout { Layout.fillWidth: true
                    Text { text: "MEMORIA  ·  EN EL CHIP"; color: Tema.gris; font.pixelSize: Tema.tNota; font.weight: Font.DemiBold; font.letterSpacing: 1; Layout.fillWidth: true }
                    Text { text: s.coma(s.memUsada) + " / " + s.memInstalada + " GB"; color: Tema.texto; font.pixelSize: Tema.tCuerpo; font.features: ({"tnum": 1}) }
                }
                Barra { Layout.fillWidth: true
                        partes: s.memTotal > 0 ? [ { f: Math.max(0, s.memUsada - s.npuGb) / s.memTotal, tono: s.memUsada / s.memTotal > 0.85 ? Tema.ambar : Tema.verde },
                                                   { f: s.npuGb / s.memTotal, tono: Tema.morado } ] : []
                        HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda("Memoria en uso del total disponible (sin contar caché del sistema); en morado, la que tiene la NPU") : Tema.quitarAyuda("Memoria en uso del total disponible (sin contar caché del sistema); en morado, la que tiene la NPU") } }
                Row { spacing: Tema.e4
                    Repeater {
                        model: [ { t: "programas " + s.coma(Math.max(0, s.memUsada - s.npuGb)) + " GB", c: s.memTotal > 0 && s.memUsada / s.memTotal > 0.85 ? Tema.ambar : Tema.verde },
                                 { t: "NPU " + s.coma(s.npuGb) + " GB", c: Tema.morado },
                                 { t: "libre " + s.coma(Math.max(0, s.memTotal - s.memUsada)) + " GB", c: Tema.pista } ]
                        Row { required property var modelData; spacing: Tema.e1
                            Rectangle { width: 8; height: 8; radius: Tema.radioPastilla; color: modelData.c; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: modelData.t; color: Tema.gris; font.pixelSize: Tema.tNota; font.features: ({"tnum": 1}) } }
                    }
                }
                RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                    Repeater { model: 2
                        Rectangle { Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: mod.implicitHeight + 2 * Tema.e2
                                    radius: Tema.radioControl; color: Tema.tarjeta; border.width: 1; border.color: Tema.linea
                            RowLayout { id: mod; x: Tema.e2; y: Tema.e2; width: parent.width - 2 * Tema.e2; spacing: Tema.e2
                                Text { text: "<b>" + (s.memInstalada / 2) + " GB</b>  LPDDR5X-8533"; textFormat: Text.StyledText; color: Tema.texto; font.pixelSize: Tema.tNota; Layout.fillWidth: true }
                                Row { spacing: Tema.celdaHueco
                                    Repeater { model: 4; Rectangle { width: 7; height: 12; radius: Tema.radioControl / 2; color: Tema.elevado2 } } }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; spacing: Tema.e3
                RanuraM2 {
                    foto: ""; marca: "NVMe"; nombre: "SSD 1 TB"; nand: "TLC"
                    temp: s.nv.temp !== undefined ? s.nv.temp : -1; gen: s.nv.gen || ""; ancho: s.nv.x || ""; anchoMax: s.nv.xMax || ""
                    ranura: "M.2 2242  ·  sistema"
                    horas: s.nv.horas !== undefined ? s.nv.horas : -1; escritoTb: s.nv.tb !== undefined ? s.nv.tb : -1; vida: s.nv.vida !== undefined ? s.nv.vida : -1
                    reserva: s.nv.reserva !== undefined ? s.nv.reserva : -1; errores: s.nv.errores !== undefined ? s.nv.errores : -1; apagados: s.nv.apagados !== undefined ? s.nv.apagados : -1
                    volNombre: "Sistema"; volRuta: "/  ·  btrfs"; volUsadoGb: s.discoUsado; volTotalGb: s.discoTotal
                }
                RowLayout { Layout.fillWidth: true; Layout.fillHeight: true; spacing: Tema.e3
                    Rectangle {   // Potencia
                        Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; implicitHeight: 128; radius: Tema.radioTarjeta; color: Tema.tarjeta; border.width: 1; border.color: Tema.linea
                        RowLayout { anchors.fill: parent; anchors.margins: Tema.e3; spacing: Tema.e3
                            ColumnLayout { Layout.fillWidth: true; spacing: Tema.e1; Layout.alignment: Qt.AlignTop
                                RowLayout { spacing: Tema.e2
                                    Ico { text: "bolt"; font.pixelSize: 16; color: Tema.ambar; lleno: true }
                                    Text { text: "Potencia"; color: Tema.gris; font.pixelSize: Tema.tCuerpo; font.weight: Font.Medium } }
                                Text { text: "boost 37 W"; color: Tema.gris2; font.pixelSize: Tema.tNota }
                            }
                            Donut { Layout.preferredWidth: 96; Layout.preferredHeight: 96; Layout.alignment: Qt.AlignVCenter; valor: s.w; maximo: 37; texto: s.f1(s.w); pie: "W"
                                    HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda("Vatios del chip en este momento (boost máximo: 37 W)") : Tema.quitarAyuda("Vatios del chip en este momento (boost máximo: 37 W)") } }
                        }
                    }
                    Rectangle {   // Ventilador: hélice quieta, azul si va y gris si está parado; las revoluciones al lado
                        Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; implicitHeight: 128; radius: Tema.radioTarjeta; color: Tema.tarjeta; border.width: 1; border.color: Tema.linea
                        ColumnLayout { anchors.fill: parent; anchors.margins: Tema.e3; spacing: Tema.e1
                            Text { text: "Ventilador"; color: Tema.gris; font.pixelSize: Tema.tCuerpo; font.weight: Font.Medium }
                            RowLayout { Layout.fillWidth: true; Layout.fillHeight: true; spacing: Tema.e3
                                Item { Layout.preferredWidth: 56; Layout.preferredHeight: 56; Layout.alignment: Qt.AlignVCenter
                                    Ico { anchors.centerIn: parent; text: "mode_fan"; lleno: true; font.pixelSize: 52; color: s.fan > 0.05 ? Tema.azul : Tema.gris2 }   // 11/11: sin girar. Girando, el panel se
                                                                    // redibujaba a 240 Hz: un tercio de núcleo con Sistema a la vista (y ~20 % en cualquier pestaña antes de pararla fuera de vista)
                                }
                                ColumnLayout { spacing: 0; Layout.alignment: Qt.AlignVCenter
                                    Text { text: s.fan > 0.05 ? s.f1(s.fan) : "Parado"; color: Tema.texto; font.pixelSize: Tema.tDato; font.weight: Font.DemiBold; font.features: ({"tnum": 1}) }
                                    Text { visible: s.fan > 0.05; text: "krpm"; color: Tema.gris; font.pixelSize: Tema.tNota } }
                            }
                        }
                    }
                }
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true; columns: 2; columnSpacing: Tema.e3; rowSpacing: Tema.e3

        Grupo { text: "Equipo"; ayuda: "Lo que más gasta, mantenimiento (todo pide confirmar), pantallas conectadas y salud"; Layout.columnSpan: 2 }
        Tarjeta {
            Layout.fillHeight: true
            titulo: "Procesos"; icono: "monitoring"; tono: Tema.ambar
            nota: "CPU · memoria"
            Repeater {
                model: s.gastan
                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true; spacing: Tema.e2
                    Text { text: modelData.n + (modelData.k > 1 ? "  ×" + modelData.k : ""); color: Tema.texto; font.pixelSize: Tema.tCuerpo; Layout.preferredWidth: 130; elide: Text.ElideRight }
                    Barra { Layout.fillWidth: true; lleno: modelData.c / 100; tono: modelData.c > 60 ? Tema.rojo : modelData.c > 25 ? Tema.ambar : Tema.azul }
                    Text { text: modelData.c.toFixed(1) + " %"; color: Tema.gris; font.pixelSize: Tema.tNota; Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight; font.features: ({"tnum": 1}) }
                    // 05/11: la memoria que gasta cada uno (RSS: la que ocupa de verdad en RAM)
                    Text { text: modelData.m >= 1 ? modelData.m.toFixed(1) + " GB" : Math.round(modelData.m * 1024) + " MB"
                           color: Tema.gris; font.pixelSize: Tema.tNota; Layout.preferredWidth: 60; horizontalAlignment: Text.AlignRight; font.features: ({"tnum": 1}) }
                }
            }
            Boton { icono: "open_in_new"; texto: "Abrir monitor"; tono: Tema.azul; ayuda: "Abrir Resources (Flatpak) con el detalle completo"
                    onPulsado: monitor.running = true }
        }

        Tarjeta {
            Layout.fillHeight: true
            titulo: "Mantenimiento"; icono: "build"; tono: Tema.ambar
            BotonConfirma { icono: "system_update_alt"; texto: "Actualizar"; detalle: ""; ayuda: "Actualizar el sistema con garuda-update (demora unos minutos)"
                            onLanzar: s.lanzarTerminal("yoga actualizar") }
            BotonConfirma { icono: "cleaning_services"; texto: "Liberar espacio"; detalle: ""; ayuda: "Quitar cachés y paquetes huérfanos para hacer sitio en el disco"
                            onLanzar: s.lanzarTerminal("yoga limpiar") }
            BotonConfirma { icono: "history"; texto: "Deshacer"; detalle: ""; ayuda: "Deshacer la última actualización con snapper (vuelve al snapshot anterior)"
                            onLanzar: s.lanzarTerminal("yoga deshacer") }
        }

        Tarjeta {
            Layout.fillHeight: true
            titulo: "Pantallas"; icono: "desktop_windows"; tono: Tema.azul
            Text { visible: s.pantallas.length === 0; text: "Sin datos"; color: Tema.gris; font.pixelSize: Tema.tCuerpo }
            Repeater {
                model: s.pantallas
                Fila { required property var modelData
                       etiqueta: modelData.n === "eDP-1" ? "Portátil" : modelData.n
                       valor: modelData.w > 0 ? modelData.w + "×" + modelData.h + (parseInt(modelData.hz) > 0 ? "  ·  " + modelData.hz + " Hz" : "") + "  ·  escala " + parseFloat(modelData.e).toFixed(2) : "apagada"
                       ayuda: modelData.n === "eDP-1" ? "Pantalla del portátil (" + modelData.n + ")" : "Pantalla externa " + modelData.n
                       punto: modelData.w > 0 ? Tema.verde : Tema.gris }
            }
        }

        Tarjeta { id: tSalud;
            Layout.fillHeight: true
            titulo: "Salud"; icono: s.salud.nivel === "ok" ? "check_circle" : "warning"; tono: s.colSalud
            nota: "health summary"
            // Extraer números del resumen con expresiones regulares
            property var saludParsed: {
                var r = s.salud.resumen || ""
                var fallidos = r.match(/(\d+)\s+servicios?\s+fallidos?/i)
                var caidas = r.match(/(\d+)\s+caídas?\s+repetidas?\s+hoy/i)
                var seguridad = r.match(/(\d+)\s+de\s+seguridad/i)
                return {
                    fallidos: fallidos ? parseInt(fallidos[1]) : 0,
                    caidas: caidas ? parseInt(caidas[1]) : 0,
                    seguridad: seguridad ? parseInt(seguridad[1]) : 0
                }
            }
            GridLayout { Layout.fillWidth: true; columns: 3; columnSpacing: Tema.e3; rowSpacing: Tema.e2
                Metrica { icono: "error"; tono: tSalud.saludParsed.fallidos > 0 ? Tema.rojo : Tema.verde
                          valor: String(tSalud.saludParsed.fallidos); etiqueta: "Fallidos"
                          ayuda: "Servicios systemd fallidos (si >0, mirar journalctl)" }
                Metrica { icono: "warning"; tono: tSalud.saludParsed.caidas > 0 ? Tema.ambar : Tema.verde
                          valor: String(tSalud.saludParsed.caidas); etiqueta: "Caídas hoy"
                          ayuda: "Programas que han caído hoy (sin contar reinicios propios)" }
                Metrica { icono: "security"; tono: tSalud.saludParsed.seguridad > 0 ? Tema.rojo : Tema.verde
                          valor: String(tSalud.saludParsed.seguridad); etiqueta: "Seguridad"
                          ayuda: "Caídas de seguridad detectadas hoy" }
            }
        }
    }
}
