import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Pestaña Sesiones (2026-11-01): las sesiones de tmux de esta máquina y de las que configures (COCKPIT_SESSION_HOSTS), la más reciente arriba (como Alt+Tab),
// lo mismo que `yoga sesiones`: elegir una enseña todo lo último que ha escrito (vista previa con scroll), entrar
// (kitty + tmux attach), cerrarla (con confirmación) y abrir el gestor completo. Crear y renombrar, en `yoga sesiones`.
ColumnLayout {
    id: s
    property bool activa: false
    spacing: Tema.e3

    property var  sesiones: []
    property var  caidas: []
    property var  sel: null            // la sesión marcada: { maquina, nombre, actividad, adjunta, programa }
    property string previa: ""
    property bool cargando: true
    property bool grande: false         // vista previa a pantalla completa (sin la lista); el botón vuelve
    property real ahora: Date.now() / 1000
    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"

    property bool _estaba: false        // para no resetear «grande» al arrancar (el primer enlace de activa también avisa)
    onActivaChanged: {
        if (s.activa) s._estaba = true
        else if (s._estaba) { s._estaba = false; s.grande = false }
    }
    function tono(m) { if (m === "local") return Tema.azul; var h = 0; for (var i = 0; i < m.length; i++) h += m.charCodeAt(i); return [Tema.verde, Tema.ambar, Tema.morado][h % 3] }
    function corto(t) {
        var m = (s.ahora - t) / 60
        if (!(m >= 0)) return "·"
        return m < 1 ? "ahora" : m < 60 ? Math.round(m) + " min" : m < 2880 ? Math.round(m / 60) + " h" : Math.round(m / 1440) + " d"
    }
    function misma(a, b) { return !!a && !!b && a.maquina === b.maquina && a.nombre === b.nombre }
    function shq(t) { return "'" + String(t).replace(/'/g, "'\\''") + "'" }
    function elegir(x) {
        if (s.misma(s.sel, x)) return
        s.sel = x; s.previa = ""; prev.ahora()
    }
    function entrar(x) { if (!x) return; entra.orden = [s.bin + "yoga-panel-sesiones", "entrar", x.maquina, x.nombre]; entra.running = true }
    function cerrar(x) { if (!x) return; mata.orden = [s.bin + "yoga-panel-sesiones", "cerrar", x.maquina, x.nombre]; mata.running = true }

    Lector {
        id: lee
        fixture: "sesiones-lista"; activo: s.activa; cada: 5000
        orden: "PATH=$HOME/.local/bin:$PATH yoga-panel-sesiones listar"
        onSalida: function(t) {
            var ss = [], cs = [], ls = t.split("\n"), hay = false
            for (var i = 0; i < ls.length; i++) {
                var p = ls[i].split("\t")
                if (p[0] === "S" && p.length >= 6)
                    ss.push({ maquina: p[1], nombre: p[2], actividad: parseFloat(p[3]) || 0, adjunta: p[4] === "1", programa: p[5] })
                else if (p[0] === "X" && p[1])
                    cs.push(p[1])
            }
            ss.sort(function(a, b) { return b.actividad - a.actividad })
            s.sesiones = ss; s.caidas = cs; s.cargando = false; s.ahora = Date.now() / 1000
            for (var j = 0; j < ss.length; j++) if (s.misma(ss[j], s.sel)) { s.sel = ss[j]; hay = true }
            if (!hay) {
                s.sel = ss.length ? ss[0] : null; s.previa = ""
                if (s.sel) prev.ahora()
            }
        }
    }
    Lector {
        id: prev
        fixture: "sesiones-previa"; activo: s.activa && s.sel !== null; cada: 2500
        orden: s.sel ? "PATH=$HOME/.local/bin:$PATH yoga-panel-sesiones previa " + s.shq(s.sel.maquina) + " " + s.shq(s.sel.nombre) : ""
        onSalida: function(t) { s.previa = t.replace(/\s+$/, "") }
    }
    Process {
        id: entra
        property var orden: []
        command: orden
        onExited: function(codigo, estado) { lee.ahora() }
    }
    Process {
        id: mata
        property var orden: []
        command: orden
        onExited: function(codigo, estado) { s.previa = ""; lee.ahora() }
    }
    // El gestor completo (Textual): crear, renombrar, cerrar y vista previa
    Process { id: gestor; command: ["kitty", "--class", "yoga-sesiones", "sh", "-c", "PATH=$HOME/.local/bin:$PATH yoga sesiones"] }

    Cabecera { titulo: "Sesiones" }

    ColumnLayout {
        Layout.fillWidth: true; Layout.fillHeight: true; spacing: Tema.e3

        // ── Lista de sesiones abiertas (compacta) ──
        Tarjeta {
            titulo: "Abiertas"; icono: "terminal"; tono: Tema.morado; ayuda: "Sesiones tmux abiertas en las 3 máquinas, con la más reciente arriba"
            derecha: [ Rectangle {
                implicitWidth: 32; implicitHeight: 32; radius: Tema.radioBoton
                color: rm.containsMouse ? Tema.pista : "transparent"
                Ico { anchors.centerIn: parent; text: "refresh"; font.pixelSize: Tema.iconoControl; color: rm.containsMouse ? Tema.texto : Tema.gris }
                MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: lee.ahora() }
            } ]

            Text { visible: s.cargando && s.sesiones.length === 0; text: "Buscando…"; color: Tema.gris; font.pixelSize: Tema.tCuerpo }
            Text { visible: !s.cargando && s.sesiones.length === 0; text: "Sin sesiones"; color: Tema.gris; font.pixelSize: Tema.tCuerpo }
            GridLayout {
                visible: s.sesiones.length > 0
                Layout.fillWidth: true; columns: 2; columnSpacing: Tema.e3; rowSpacing: Tema.e2
                Repeater {
                    model: s.caidas
                    RowLayout {
                        id: caida
                        required property var modelData
                        Layout.columnSpan: 2; Layout.fillWidth: true; spacing: Tema.e3
                        Rectangle { Layout.preferredWidth: 8; Layout.preferredHeight: 8; radius: Tema.radioPastilla; color: Tema.ambar }
                        Text { text: caida.modelData; color: Tema.texto; font.pixelSize: Tema.tCuerpo; font.weight: Font.Medium; Layout.preferredWidth: 70 }
                        Text { text: "no responde"; color: Tema.ambar; font.pixelSize: Tema.tCuerpo; Layout.fillWidth: true }
                    }
                }
                Repeater {
                    model: s.sesiones
                    Rectangle {
                        id: fila
                        required property var modelData
                        readonly property color tono: s.tono(modelData.maquina)
                        readonly property bool marcada: s.misma(s.sel, modelData)
                        Layout.fillWidth: true; implicitHeight: 40; radius: Tema.radioControl
                        color: marcada ? Tema.seleccion : (fm.containsMouse ? Tema.elevado : Tema.tarjeta)
                        border.width: marcada ? 1 : 0; border.color: Tema.morado
                        Behavior on color { ColorAnimation { duration: Tema.durHover } }
                        Rectangle {
                            visible: fila.marcada; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 3; height: parent.height - Tema.e5; radius: Tema.radioPastilla
                            gradient: Tema.degradadoIAVertical
                        }
                        MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: s.elegir(fila.modelData)
                                    onDoubleClicked: s.entrar(fila.modelData) }
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: Tema.e3; anchors.rightMargin: Tema.e2; spacing: Tema.e2
                            Chip { texto: fila.modelData.maquina; tono: fila.tono; pequeno: true }
                            Text { text: fila.modelData.nombre; color: Tema.texto; font.pixelSize: Tema.tNota; font.weight: Font.DemiBold
                                   Layout.fillWidth: true; elide: Text.ElideRight }
                            Row { visible: fila.modelData.adjunta; spacing: 3
                                Rectangle { width: 6; height: 6; radius: Tema.radioPastilla; color: Tema.verde; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: "Viendo"; color: Tema.verde; font.pixelSize: Tema.tMin; anchors.verticalCenter: parent.verticalCenter }
                            }
                            Text { text: s.corto(fila.modelData.actividad); color: Tema.gris2; font.pixelSize: Tema.tMin
                                   horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 40; font.features: ({"tnum": 1}) }
                            Rectangle {
                                implicitWidth: 28; implicitHeight: 28; radius: Tema.radioBoton
                                color: em.containsMouse ? Tema.suave(Tema.morado, 0.35) : "transparent"
                                Ico { anchors.centerIn: parent; text: "login"; font.pixelSize: 16
                                      color: em.containsMouse ? Qt.lighter(Tema.morado, 1.5) : Tema.gris }
                                MouseArea { id: em; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: s.entrar(fila.modelData) }
                                HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda("Entrar en esta sesión") : Tema.quitarAyuda("Entrar en esta sesión") }
                            }
                        }
                    }
                }
            }
            Rectangle { visible: s.sesiones.length > 0; Layout.fillWidth: true; height: 1; color: Tema.linea }
            Boton { icono: "view_list"; texto: "Gestor"; tono: Tema.morado; ayuda: "Abrir el gestor completo de sesiones (crear, renombrar, cerrar)"
                    onPulsado: gestor.running = true }
        }

        // ── Vista previa (ocupa todo el alto restante) ──
        Tarjeta {
            relleno: true; Layout.fillHeight: true
            titulo: "Vista previa"; icono: "preview"; tono: Tema.azul; ayuda: "Últimas líneas escritas en la sesión elegida"
            nota: s.sel ? s.sel.maquina + " · " + s.sel.nombre + (s.sel.programa ? " · " + s.sel.programa : "") : ""
            derecha: [
                Rectangle {
                    implicitWidth: 32; implicitHeight: 32; radius: Tema.radioBoton
                    color: prm.containsMouse ? Tema.pista : "transparent"
                    Ico { anchors.centerIn: parent; text: "refresh"; font.pixelSize: Tema.iconoControl; color: prm.containsMouse ? Tema.texto : Tema.gris }
                    MouseArea { id: prm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: prev.ahora() }
                }
            ]
            Rectangle {
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 200
                radius: Tema.radioControl; color: Tema.hundido; border.width: 1; border.color: Tema.lineaFuerte; clip: true
                Flickable {
                    id: fl
                    anchors.fill: parent; anchors.margins: Tema.e2
                    contentWidth: Math.max(width, texto.implicitWidth); contentHeight: texto.implicitHeight
                    clip: true; boundsBehavior: Flickable.StopAtBounds
                    flickableDirection: Flickable.HorizontalAndVerticalFlick
                    property bool seguir: true
                    onContentYChanged: seguir = contentY + height >= contentHeight - 6
                    onContentHeightChanged: if (seguir) contentY = Math.max(0, contentHeight - height)
                    Text {
                        id: texto
                        text: !s.sel ? "Elige una sesión en la lista" : (s.previa === "" ? "…" : s.previa)
                        color: s.sel ? Tema.texto : Tema.gris
                        font.family: "monospace"; font.pixelSize: Tema.tNota; textFormat: Text.PlainText
                        wrapMode: Text.NoWrap
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: Tema.e3
                Boton { Layout.fillWidth: true; icono: "login"; texto: "Entrar"; tono: Tema.morado; flecha: false; ayuda: "Abrir kitty y entrar en esta sesión"
                        opacity: s.sel ? 1 : 0.5; primario: true
                        onPulsado: s.entrar(s.sel) }
                BotonConfirma { Layout.fillWidth: true; icono: "close"; texto: "Cerrar"; detalle: ""; ayuda: "Cerrar esta sesión (matar el proceso tmux)"
                                opacity: s.sel ? 1 : 0.5
                                onLanzar: s.cerrar(s.sel) }
            }
        }
    }
}
