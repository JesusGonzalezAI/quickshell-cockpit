import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Pestaña «LLM Local» (antes Funciones; id de sección "funciones" para no romper `yoga-panel funciones`/IPC).
// 04/11: solo el LLM local. No dormir, tapa, hibernar e informes → Energía; escritorio remoto y modo viaje → Red.
ColumnLayout {
    id: f
    property bool activa: false
    spacing: Tema.e3

    property string modelo: "mellum"
    property bool llmVivo: false
    property bool ocupado: false
    property var modelosCargados: []
    property real npuRamTotal: 0.0
    property bool npuActiva: false
    property bool arcActiva: false
    // Uso en directo de la NPU
    property real npuUsoPct: 0.0
    property int npuFreqMhz: 0
    property int npuFreqMaxMhz: 1900
    property real npuMemGb: 0.0
    property bool npuActivaHw: false
    property string npuMotor: "minicpm"     // motor único de la NPU (yoga-npu-motor, 06/11)

    Lector {
        id: lee
        fixture: "llm-modelo"; activo: f.activa; cada: 4000
        orden: "cat ~/.config/llm-yoga/modelo 2>/dev/null || echo mellum; systemctl --user is-active llm-yoga"
        onSalida: function(t) {
            var ls = t.trim().split("\n")
            if (ls[0]) f.modelo = ls[0].trim().split(":")[0]   // el fichero guarda «mellum:512» (modelo:contexto)
            f.llmVivo = (ls[1] || "").trim() === "active"
            f.ocupado = false
        }
    }
    Lector {
        id: leeModelos
        fixture: "llm-modelos"; activo: f.activa; cada: 4000
        orden: "PATH=$HOME/.local/bin:$PATH yoga-panel-modelos-llm"
        onSalida: function(t) {
            try {
                var d = JSON.parse(t.trim())
                f.modelosCargados = d.modelos || []
                f.npuRamTotal = d.npu_ram_total_gb || 0.0
                f.npuActiva = d.npu_activa || false
                f.arcActiva = d.arc_activa || false
            } catch (e) {
                f.modelosCargados = []
            }
        }
    }
    Lector {
        id: leeNpuUso
        fixture: "llm-npu-uso"; activo: f.activa; cada: 2000
        orden: "PATH=$HOME/.local/bin:$PATH yoga-panel-npu-uso"
        onSalida: function(t) {
            try {
                var d = JSON.parse(t.trim())
                f.npuUsoPct = d.uso_pct || 0.0
                f.npuFreqMhz = d.freq_mhz || 0
                f.npuFreqMaxMhz = d.freq_max_mhz || 1900
                f.npuMemGb = d.mem_gb || 0.0
                f.npuActivaHw = d.activa || false
            } catch (e) {
                f.npuUsoPct = 0.0
                f.npuFreqMhz = 0
            }
        }
    }
    Lector {
        id: leeMotor
        fixture: "llm-motor"; activo: f.activa; cada: 4000
        orden: "PATH=$HOME/.local/bin:$PATH yoga-npu-motor --id"
        onSalida: function(t) { if (t.trim()) f.npuMotor = t.trim(); f.ocupado = false }
    }
    Process {
        id: pon
        property string orden: ""
        command: ["sh", "-c", "PATH=$HOME/.local/bin:$PATH " + orden]
        onExited: lee.ahora()
    }
    function hacer(o) { f.ocupado = true; pon.orden = o; pon.running = true }
    // órdenes que enseñan lo que hacen: en una terminal (kitty), esperando Enter
    Process { id: term; property string orden: ""
              command: ["kitty", "--class", "yoga-funciones", "sh", "-c", "PATH=$HOME/.local/bin:$PATH " + orden + "; echo; printf 'Terminado. Pulsa Enter para cerrar… '; read x"] }
    // Preguntar al LLM local (yoga pregunta): la respuesta sale aquí
    property string respuestaIA: ""
    property bool   pensando: pregunta.running
    Process { id: pregunta; property string texto: ""
              command: ["sh", "-c", "export PATH=$HOME/.local/bin:$PATH; yoga pregunta \"$1\" 2>&1 | sed 's/\\x1b\\[[0-9;]*m//g'", "sh", texto]
              stdout: StdioCollector { onStreamFinished: f.respuestaIA = text.trim() } }
    function preguntar(t) { if (t.trim() === "" || pregunta.running) return; f.respuestaIA = ""; pregunta.texto = t; pregunta.running = true }
    function terminal(o) { term.orden = o; term.running = true }

    Cabecera { titulo: "LLM Local" }

    GridLayout {
        Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
        columns: 2; columnSpacing: Tema.e3; rowSpacing: Tema.e3

        // 06/11: Modelos cargados ARRIBA (lo primero de la pestaña), protagonista
        Tarjeta {
            Layout.columnSpan: 2
            titulo: "Modelos cargados"; icono: "memory"; tono: Tema.azul
            nota: f.npuActiva || f.arcActiva ? (f.npuRamTotal > 0 ? f.npuRamTotal.toFixed(1) + " GB en NPU" : "") : "todo apagado"
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Tema.e2
                Repeater {
                    model: f.modelosCargados
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Tema.e3
                        Rectangle {
                            width: 6; height: 6; radius: 3
                            color: modelData.donde === "NPU" ? Tema.azul : modelData.donde.indexOf("Arc") >= 0 ? Tema.verde : Tema.gris
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: modelData.nombre + (modelData.ram_gb > 0 ? " · " + modelData.ram_gb.toFixed(1) + " GB" : "")
                                color: Tema.texto
                                font.pixelSize: Tema.tCuerpo
                                font.weight: Font.Medium
                            }
                            Text {
                                text: modelData.donde + (modelData.capacidades && modelData.capacidades.length > 0 ? " · " + modelData.capacidades.join(", ") : "")
                                color: Tema.gris
                                font.pixelSize: Tema.tNota
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
                Text {
                    visible: f.modelosCargados.length === 0
                    text: "Ningún modelo cargado · se encienden al pedirlos"
                    color: Tema.gris2
                    font.pixelSize: Tema.tNota
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Tema.e2
                }
                // 06/11: qué modelo lleva la NPU para todo (texto e imagen); cambiarlo recarga 4-25 s
                Text { text: "Motor de la NPU"; color: Tema.gris; font.pixelSize: Tema.tNota; Layout.topMargin: Tema.e2 }
                Segmento { Layout.fillWidth: true; valor: f.npuMotor; ocupado: f.ocupado
                           opciones: [ { id: "minicpm", t: "MiniCPM", a: "MiniCPM-V-4.5: el más completo (ajustes 36/38, reescribir 17/15, pantalla 5/5); 1.ª palabra 2-3 s; 4,4 GB" },
                                       { id: "gemma-e2b", t: "Gemma E2B", a: "Gemma-4-E2B: el más rápido (0,8 s) y el que mejor reescribe (18/17); ajustes 33/38, pantalla 4/5; 2-3 GB" },
                                       { id: "clasico", t: "Phi+Qwen", a: "Como antes del 06/11: Phi-3.5 fija y Qwen3-8B a demanda (sin visión fija; ~8 GB con los dos)" } ]
                           onElegido: function(id) { f.hacer("yoga-npu-motor " + id) } }
            }
        }

        // 06/11: Uso en directo de la NPU (medidor Donut morado, 06/11 noche)
        Tarjeta {
            Layout.columnSpan: 2
            titulo: "Uso NPU"; icono: "analytics"; tono: Tema.morado
            nota: f.npuActivaHw ? "activa" : "suspendida"
            RowLayout {
                Layout.fillWidth: true
                spacing: Tema.e4
                // Donut morado (componente inline para la NPU)
                Item {
                    id: donutNpu
                    Layout.preferredWidth: 96
                    Layout.preferredHeight: 96
                    Layout.alignment: Qt.AlignVCenter
                    property real valor: f.npuUsoPct
                    property real maximo: 100
                    readonly property real frac: maximo > 0 ? Math.max(0, Math.min(1, valor / maximo)) : 0
                    Behavior on valor { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                    onFracChanged: lienzo.requestPaint()
                    Canvas {
                        id: lienzo
                        anchors.fill: parent
                        onWidthChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d"); ctx.reset()
                            var cx = width / 2, cy = height / 2, R = Math.min(width, height) / 2 - 7, w = 9
                            var ini = Math.PI * 0.75, tot = Math.PI * 1.5
                            ctx.lineCap = "round"; ctx.lineWidth = w
                            ctx.strokeStyle = Tema.pista; ctx.beginPath(); ctx.arc(cx, cy, R, ini, ini + tot); ctx.stroke()
                            var n = Math.max(2, Math.round(48 * donutNpu.frac))
                            for (var i = 0; i < n; i++) {
                                var t0 = i / 48, t1 = Math.min(donutNpu.frac, (i + 1.6) / 48)
                                if (t0 >= donutNpu.frac) break
                                ctx.strokeStyle = Tema.morado; ctx.beginPath(); ctx.arc(cx, cy, R, ini + tot * t0, ini + tot * t1); ctx.stroke()
                            }
                        }
                    }
                    Column {
                        anchors.centerIn: parent; spacing: -2
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: donutNpu.valor.toFixed(1) + "%"; color: Tema.texto; font.pixelSize: 20; font.weight: Font.DemiBold; font.features: ({"tnum": 1}) }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "uso"; color: Tema.gris; font.pixelSize: 11 }
                    }
                    HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda("Uso de la NPU en este momento (%)") : Tema.quitarAyuda("Uso de la NPU en este momento (%)") }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Tema.e2
                    Metrica {
                        etiqueta: "Frecuencia"
                        valor: f.npuFreqMhz > 0 ? f.npuFreqMhz + " MHz" : "—"
                        icono: "bolt"
                        tono: Tema.verde
                    }
                    Metrica {
                        etiqueta: "Máx. freq."
                        valor: f.npuFreqMaxMhz + " MHz"
                        icono: "trending_up"
                        tono: Tema.gris
                    }
                    Metrica {
                        etiqueta: "Memoria"
                        valor: f.npuMemGb > 0 ? f.npuMemGb.toFixed(2) + " GB" : "—"
                        icono: "memory"
                        tono: Tema.azul
                    }
                }
            }
        }

        // 04/11: Modelo a todo lo ancho y Preguntar debajo (ahora DESPUÉS de modelos cargados y uso NPU)
        Tarjeta {
            Layout.columnSpan: 2
            titulo: "Modelo"; icono: "psychology"; tono: Tema.azul
            nota: f.llmVivo ? "cargado" : "apagado (se enciende solo)"
            Segmento { Layout.fillWidth: true; valor: f.modelo; ocupado: f.ocupado
                       opciones: [ { id: "qwen", t: "Qwen", a: "Qwen: modelo equilibrado de Alibaba, 8B de parámetros" }, { id: "lfm", t: "LFM", a: "LFM: modelo ligero y rápido, bueno para consultas cortas" }, { id: "mellum", t: "Mellum", a: "Mellum: modelo avanzado con mejor razonamiento" } ]
                       onElegido: function(id) { f.hacer("yoga modelo " + id) } }
            RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                Boton { Layout.preferredWidth: 1; icono: "chat"; texto: "Abrir chat"; tono: Tema.azul; onPulsado: f.hacer("yoga chat") }
                Boton { Layout.preferredWidth: 1; icono: "speed"; texto: "Medir velocidad"; tono: Tema.azul; onPulsado: f.terminal("yoga probar") }
                Boton { Layout.preferredWidth: 1; icono: "power_settings_new"; texto: "Apagar"; tono: Tema.rojo; opacity: f.llmVivo ? 1 : 0.4; enabled: f.llmVivo; onPulsado: f.hacer("yoga apagar-llm") }
            }
        }

        Tarjeta {
            Layout.columnSpan: 2
            titulo: "Preguntar"; icono: "forum"; tono: Tema.morado
            nota: f.pensando ? "pensando…" : ""
            Rectangle { Layout.fillWidth: true; implicitHeight: 120; radius: Tema.radioControl; color: Tema.hundido; border.width: 1; border.color: ti.activeFocus ? Tema.morado : Tema.linea
                Flickable { id: fl; anchors.fill: parent; anchors.margins: Tema.e2; contentWidth: width; contentHeight: ti.implicitHeight; clip: true
                    TextEdit { id: ti; width: fl.width; wrapMode: TextEdit.Wrap; color: Tema.texto; font.pixelSize: 14; selectByMouse: true
                               Keys.onPressed: function(ev) { if ((ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) && !(ev.modifiers & Qt.ShiftModifier)) { f.preguntar(text); text = ""; ev.accepted = true } }
                               onCursorRectangleChanged: { var y = cursorRectangle.y; if (y < fl.contentY) fl.contentY = y; else if (y + cursorRectangle.height > fl.contentY + fl.height) fl.contentY = y + cursorRectangle.height - fl.height } } }
                Text { visible: ti.text === "" && !ti.activeFocus; x: 10; y: 10; text: "Escribe tu pregunta · Enter envía, Mayús+Enter salto de línea"; color: Tema.gris2; font.pixelSize: 14 } }
            Boton { icono: "send"; texto: "Enviar"; onPulsado: { f.preguntar(ti.text); ti.text = "" } }
            Rectangle { visible: f.respuestaIA !== "" || f.pensando; Layout.fillWidth: true; implicitHeight: ra.implicitHeight + 20; radius: Tema.radioControl; color: Tema.hundido
                Text { id: ra; x: 12; y: 10; width: parent.width - 24; wrapMode: Text.WordWrap; color: Tema.texto; font.pixelSize: 13
                       text: f.pensando ? "…" : f.respuestaIA; maximumLineCount: 14; elide: Text.ElideRight } }
        }

    }
}
