import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Pestaña Red (2026-10-31): lo que ya sabe `yoga red` y el widget de casa, a la vista. Solo mira; el diagnóstico largo, a pulsación.
// Network tab: connection (wifi/cable), live traffic and reachability of a few hosts you configure.
// Hosts to ping: COCKPIT_HOSTS="gateway=192.0.2.1,example=1.1.1.1" (names without spaces). Read-only.
ColumnLayout {
    id: r
    property bool activa: false
    spacing: Tema.e3

    property var  d: ({})

    function num(x) { var n = parseFloat(x); return isNaN(n) ? -1 : n }
    readonly property bool wifi: (d.wifi || "") !== ""
    readonly property var  wf: (d.wifi || "||").split("|")        // ssid|señal|velocidad
    readonly property int  senal: wf.length > 1 ? (parseInt(wf[1]) || 0) : 0
    // 06/11: cable (adaptador USB-C) a la vez que el wifi; manda el que lleva la ruta por defecto
    readonly property var  cb: (d.cable || "|").split("|")        // dispositivo|Mb/s
    readonly property bool cable: cb[0] !== ""
    readonly property int  mbps: parseInt(cb[1]) || 0
    readonly property bool porCable: cable && (d.dev === cb[0] || !wifi)
    function velocidad(m) { return m <= 0 ? "·" : m >= 1000 ? String(m / 1000).replace(".", ",") + " Gb/s" : m + " Mb/s" }
    readonly property bool conectado: (d.ip || "") !== ""
    readonly property string internet: d.conn === "full" ? "Sale a internet" : d.conn === "portal" ? "Página de acceso (hotel)" : d.conn === "limited" ? "Sin salida" : d.conn === "none" ? "Sin conexión" : "No se sabe"
    readonly property color  colInternet: d.conn === "full" ? Tema.verde : d.conn === "portal" ? Tema.ambar : Tema.rojo
    function ms(v) { var n = num(v); return n < 0 ? "no responde" : (n < 10 ? n.toFixed(1) : Math.round(n)) + " ms" }
    function iconoSenal() { return !conectado ? "signal_wifi_off" : porCable || !wifi ? "settings_ethernet" : senal > 75 ? "signal_wifi_4_bar" : senal > 50 ? "network_wifi_3_bar" : senal > 25 ? "network_wifi_2_bar" : "network_wifi_1_bar" }

    readonly property var hostNames: (d.hostlist || "").split(",").filter(function(x) { return x !== "" })
    Lector {
        id: leeRed
        fixture: "red-estado"; activo: r.activa; cada: 6000
        orden: "export LC_ALL=C; DEV=$(ip route | awk '/^default/{print $5; exit}'); GW=$(ip route | awk '/^default/{print $3; exit}'); " +
               "echo \"wifi=$(nmcli -t -f active,ssid,signal,rate dev wifi 2>/dev/null | grep '^yes:' | head -1 | cut -d: -f2- | tr : '|')\"; " +
               "E=$(nmcli -t -f DEVICE,TYPE,STATE dev 2>/dev/null | awk -F: '$2==\"ethernet\" && $3==\"connected\"{print $1; exit}'); S=; [ -n \"$E\" ] && S=$(cat /sys/class/net/$E/speed 2>/dev/null); echo \"cable=${E:+$E|$S}\"; " +
               "echo \"ip=$(ip -4 -o addr show ${DEV:+dev $DEV} scope global | awk '{print $4; exit}')\"; echo \"gw=$GW\"; echo \"dev=$DEV\"; " +
               "echo \"dns=$(nmcli -g IP4.DNS dev show $DEV 2>/dev/null | head -1)\"; echo \"conn=$(nmcli networking connectivity 2>/dev/null)\"; " +
               "echo \"ping=$([ -n \\\"$GW\\\" ] && ping -c1 -W1 $GW 2>/dev/null | sed -n 's/.*time=\\([0-9.]*\\).*/\\1/p')\"; " +
               "L=; for e in $(echo \"${COCKPIT_HOSTS:-}\" | tr ',' ' '); do n=${e%%=*}; a=${e#*=}; L=\"$L,$n\"; echo \"h_$n=$(ping -c1 -W1 $a 2>/dev/null | sed -n 's/.*time=\\([0-9.]*\\).*/\\1/p')\"; done; echo \"hostlist=${L#,}\""
        onSalida: function(t) {
            var o = {}, ls = t.split("\n")
            for (var i = 0; i < ls.length; i++) { var k = ls[i].indexOf("="); if (k > 0) o[ls[i].substring(0, k)] = ls[i].substring(k + 1) }
            r.d = o
        }
    }
    Process { id: hotel; command: ["xdg-open", "http://neverssl.com"] }
    readonly property bool leido: d.ip !== undefined
    // la ristra de bolas: verde va, rojo no va, gris sin datos
    readonly property var bolas: !leido ? [{ n: "Internet", c: Tema.gris2, a: "Internet: leyendo…" }] : [
        { n: "Internet", c: d.conn === "full" ? Tema.verde : Tema.rojo, a: "Internet: " + internet },
        { n: "Router", c: num(d.ping) >= 0 ? Tema.verde : Tema.rojo, a: "Router: " + ms(d.ping) }
    ].concat(hostNames.map(function(n) { return { n: n, c: num(d["h_" + n]) >= 0 ? Tema.verde : Tema.rojo, a: n + ": " + ms(d["h_" + n]) } }))
    readonly property var malas: leido ? bolas.filter(function(b) { return b.c === Tema.rojo }) : []
    readonly property var titular: !leido ? { t: "Leyendo", c: Tema.gris, i: "hourglass_empty" }
        : d.conn !== "full" ? { t: d.conn === "portal" ? "Página del hotel" : "Sin internet", c: Tema.rojo, i: "wifi_off" }
        : malas.length ? { t: malas.length + " sin conexión", c: Tema.ambar, i: "warning" }
        : { t: "Todo conectado", c: Tema.verde, i: "check_circle" }

    // Tráfico (06/11): contadores del núcleo de la conexión en uso, cada segundo y solo con la pestaña a la vista
    property real baja: 0              // Mb/s
    property real sube: 0
    property var  hBaja: []
    property var  hSube: []
    property real rx0: -1              // bytes desde que existe la interfaz
    property real tx0: -1
    property var  prev: null           // { cnt: {dev: {t, rx, tx}}, t }
    readonly property real maxBaja: hBaja.length ? Math.max.apply(null, hBaja) : 0
    readonly property real maxSube: hSube.length ? Math.max.apply(null, hSube) : 0
    readonly property real topeT: Math.max(maxBaja, maxSube, 0.05) * 1.15
    readonly property real enlace: porCable ? mbps : wifi ? (parseInt(wf[2]) || 0) : 0
    function bits(m) { return m < 1 ? Math.round(m * 1000) + " kb/s" : m < 100 ? m.toFixed(1).replace(".", ",") + " Mb/s"
                              : m < 1000 ? Math.round(m) + " Mb/s" : (m / 1000).toFixed(1).replace(".", ",") + " Gb/s" }
    function bytes(b) { return b < 1e9 ? Math.round(b / 1e6) + " MB" : (b / 1e9).toFixed(1).replace(".", ",") + " GB" }
    function empuja(h, v) { var n = h.concat([v]); return n.length > 60 ? n.slice(n.length - 60) : n }
    // 06/11 tarde: TODAS las conexiones físicas (cable y wifi), no solo la principal: una copia del NAS montado antes de
    // enchufar el cable va por el wifi (42 GB así) y la tarjeta no la veía
    property var  porDev: ({})         // { "c": {b, s}, "w": {b, s} }  c = cable, w = wifi (Mb/s)
    Lector {
        fixture: "red-trafico"; activo: r.activa; cada: 1000
        // la hora va en la misma lectura (/proc/uptime): con el Yoga cargado, la salida llega tarde y daba picos falsos
        orden: "read up _ < /proc/uptime; echo t $up; for i in /sys/class/net/*; do [ -e $i/device ] || continue; read rx < $i/statistics/rx_bytes; read tx < $i/statistics/tx_bytes; " +
               "[ -d $i/wireless ] && t=w || t=c; echo ${i##*/} $t $rx $tx; done"
        onSalida: function(t) {
            var ls = t.trim().split("\n"), ahora = -1, cnt = {}, rxT = 0, txT = 0
            for (var k = 0; k < ls.length; k++) {
                var c = ls[k].split(" ")
                if (c[0] === "t") { ahora = parseFloat(c[1]); continue }
                if (c.length < 4) continue
                var rx = parseFloat(c[2]), tx = parseFloat(c[3]); if (isNaN(rx) || isNaN(tx)) continue
                cnt[c[0]] = { t: c[1], rx: rx, tx: tx }; rxT += rx; txT += tx
            }
            if (!(ahora > 0)) return
            var p = r.prev
            if (p && ahora - p.t >= 0.5) {
                var dt = ahora - p.t, b = 0, sb = 0, tipos = { c: { b: 0, s: 0 }, w: { b: 0, s: 0 } }
                for (var n in cnt) {
                    var a = p.cnt[n]; if (!a || cnt[n].rx < a.rx || cnt[n].tx < a.tx) continue
                    var vb = (cnt[n].rx - a.rx) * 8 / dt / 1e6, vs = (cnt[n].tx - a.tx) * 8 / dt / 1e6
                    b += vb; sb += vs; tipos[cnt[n].t].b += vb; tipos[cnt[n].t].s += vs
                }
                r.baja = b; r.sube = sb; r.porDev = tipos
                r.hBaja = r.empuja(r.hBaja, b); r.hSube = r.empuja(r.hSube, sb)
            }
            r.prev = { cnt: cnt, t: ahora }; r.rx0 = rxT; r.tx0 = txT
        }
    }
    readonly property bool dos: cable && wifi
    function sentido(x) { return x ? "↓ " + bits(x.b) + "  ·  ↑ " + bits(x.s) : "·" }
    onActivaChanged: if (!activa) prev = null    // al volver, no mezclar el hueco con una velocidad falsa
    Cabecera { titulo: "Red"
               derecha: Chip { texto: r.titular.t; tono: r.titular.c; icono: r.titular.i; lleno: r.titular.c === Tema.rojo
                               ayuda: r.malas.length ? r.malas.map(function(b) { return b.a }).join(" · ") : "" } }

    GridLayout {
        Layout.fillWidth: true; columns: 2; columnSpacing: Tema.e3; rowSpacing: Tema.e3

        // ── Fila 1: Conexión | Tráfico (06/11; Servidores, abajo a todo lo ancho) ──
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true
            titulo: "Conexión"; icono: r.iconoSenal(); tono: r.conectado ? Tema.azul : Tema.rojo
            nota: r.wifi && !r.porCable ? r.velocidad(parseInt(r.wf[2]) || 0) : ""
            RowLayout { Layout.fillWidth: true; spacing: Tema.e3
                Ico { text: r.iconoSenal(); font.pixelSize: 36; color: !r.leido ? Tema.gris2 : r.conectado ? Tema.azul : Tema.rojo }
                ColumnLayout { Layout.fillWidth: true; spacing: 2
                    Text { text: !r.leido ? "Leyendo…" : r.porCable ? "Cable" : r.wifi ? r.wf[0] : (r.conectado ? "Cable" : "Sin red"); color: Tema.texto; font.pixelSize: Tema.tDato; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                    Text { visible: r.leido; text: r.internet; color: r.colInternet; font.pixelSize: 13; font.weight: Font.Medium }
                }
                Text { visible: r.porCable || r.wifi; text: r.porCable ? r.velocidad(r.mbps) : r.senal + " %"; color: Tema.texto; font.pixelSize: Tema.tDato; font.weight: Font.DemiBold; font.features: ({"tnum": 1}) }
            }
            Barra { visible: r.wifi && !r.porCable; Layout.fillWidth: true; lleno: r.senal / 100; tono: r.senal > 50 ? Tema.verde : r.senal > 25 ? Tema.ambar : Tema.rojo }
            Fila { visible: r.cable && r.wifi; etiqueta: r.porCable ? "Wifi de reserva" : "Cable de reserva"
                   valor: r.porCable ? r.wf[0] + " · " + r.senal + " %" : r.velocidad(r.mbps)
                   ayuda: "También conectado; se usa si se quita el otro" }
            Fila { etiqueta: "IP"; valor: r.d.ip || "·"; ayuda: "Dirección IP de este Yoga en la red local" }
            Fila { etiqueta: "Router"; valor: (r.d.gw || "·") + (r.d.ping !== undefined && r.d.gw ? "  ·  " + r.ms(r.d.ping) : ""); ayuda: "Puerta de enlace de la red y su tiempo de respuesta" }
            Fila { etiqueta: "DNS"; valor: r.d.dns || "·"; ayuda: "Servidor DNS que usa ahora para resolver nombres" }
            Boton { visible: r.d.conn === "portal"; icono: "hotel"; texto: "Abrir página del hotel"; tono: Tema.ambar
                    ayuda: "Abre en el navegador la página de acceso del wifi del hotel para aceptarla"
                    onPulsado: hotel.running = true }
        }

        // Tráfico: bajada y subida en directo de la conexión en uso, último minuto, máximos y total
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true
            titulo: "Tráfico"; icono: "swap_vert"; tono: Tema.azul
            nota: !r.leido ? "" : r.dos ? "cable + wifi" : r.porCable ? "cable" : r.wifi ? "wifi" : ""
            RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                Metrica { icono: "download"; tono: Tema.azul; valor: r.bits(r.baja); etiqueta: "Bajada" }
                Metrica { icono: "upload"; tono: Tema.morado; valor: r.bits(r.sube); etiqueta: "Subida" }
            }
            Item {   // las dos curvas con la misma escala: un solo eje
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 56; implicitHeight: 64
                Spark { anchors.fill: parent; datos: r.hBaja; tono: Tema.azul; tope: r.topeT }
                Spark { anchors.fill: parent; datos: r.hSube; tono: Tema.morado; tope: r.topeT }
            }
            Fila { etiqueta: "Máximo (1 min)"; valor: "↓ " + r.bits(r.maxBaja) + "  ·  ↑ " + r.bits(r.maxSube) }
            Fila { visible: r.dos; etiqueta: "Por el cable"; valor: r.sentido(r.porDev.c) }
            Fila { visible: r.dos; etiqueta: "Por el wifi"; valor: r.sentido(r.porDev.w) }
            Fila { visible: !r.dos; etiqueta: r.porCable ? "Uso del cable" : "Uso del wifi"; valor: r.enlace > 0 ? Math.round(100 * Math.max(r.baja, r.sube) / r.enlace) + " % de " + r.bits(r.enlace) : "·"
                   ayuda: "Lo que va ahora frente a la velocidad de la conexión" }
            Fila { etiqueta: "Total"; valor: r.rx0 >= 0 ? "↓ " + r.bytes(r.rx0) + "  ·  ↑ " + r.bytes(r.tx0) : "·"
                   ayuda: "Cable y wifi juntos, desde que se encendió el Yoga o se enchufó el adaptador" }
        }

        // ── Fila 3: la ristra de bolas, todo a la vista (04/11): qué hay y qué no ──
        Tarjeta {
            Layout.columnSpan: 2; Layout.fillWidth: true
            RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                Repeater {
                    model: r.bolas
                    Item {
                        id: bola
                        required property var modelData
                        Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 24
                        HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda(bola.modelData.a) : Tema.quitarAyuda(bola.modelData.a) }
                        Row { anchors.centerIn: parent; spacing: Tema.e2
                            Rectangle { width: 12; height: 12; radius: Tema.radioPastilla; color: bola.modelData.c; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: bola.modelData.n; color: Tema.texto; font.pixelSize: Tema.tNota; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                }
            }
        }
    }
}
