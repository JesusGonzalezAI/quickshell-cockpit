import QtQuick
import QtQuick.Layouts

// Un NVMe en su ranura M.2 (01/12): foto, marca y nombre, temperatura; tipo de
// memoria, enlace PCIe y ranura; horas, escrito y vida (el desgaste); debajo, el volumen que lleva con su barra.
Rectangle {
    id: m
    property string foto: ""
    property string marca: ""
    property string nombre: ""
    property real   temp: -1
    property string nand: ""            // TLC | QLC
    property string gen: ""
    property string ancho: ""
    property string anchoMax: ""
    property string ranura: ""          // «M.2 2242 · sistema»
    property real   horas: -1
    property real   escritoTb: -1
    property real   vida: -1
    property real   reserva: -1
    property real   errores: -1
    property real   apagados: -1
    property string volNombre: ""
    property string volRuta: ""
    property real   volUsadoGb: 0
    property real   volTotalGb: 0
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 2 * Tema.e3
    radius: Tema.radioControl; color: Tema.tarjeta; border.width: 1; border.color: Tema.linea

    function coma(x, d) { return x.toFixed(d === undefined ? 1 : d).replace(".", ",") }
    function gb(n) { return n >= 1000 ? coma(n / 1000) + " TB" : Math.round(n) + " GB" }
    function horasTxt(h) { return h < 0 ? "" : h < 48 ? Math.round(h) + " h" : h < 24 * 730 ? Math.round(h / 24) + " días" : coma(h / 24 / 365) + " años" }
    function tbTxt(t) { return t < 0 ? "" : (t < 10 ? coma(t) : Math.round(t)) + " TB escritos" }
    readonly property color tonoVida: vida < 0 ? Tema.gris : vida >= 80 ? Tema.gris : vida >= 50 ? Tema.ambar : Tema.rojo
    readonly property color tonoTemp: temp < 0 ? Tema.texto : temp < 60 ? Tema.texto : temp < 70 ? Tema.ambar : Tema.rojo
    readonly property real fVol: volTotalGb > 0 ? volUsadoGb / volTotalGb : 0
    readonly property bool sano: errores <= 0 && (vida < 0 || vida >= 50)

    // los contactos dorados del M.2 (izquierda) y el tornillo que lo sujeta (derecha), como en Casa
    Rectangle { x: 0; y: Tema.e3; width: 5; height: parent.height - 2 * Tema.e3; radius: Tema.radioControl / 2; color: Tema.suave(Tema.ambarBase, 0.45) }
    Rectangle { width: 9; height: 9; radius: Tema.radioPastilla; anchors.right: parent.right; anchors.rightMargin: Tema.e1
                anchors.verticalCenter: parent.verticalCenter; color: Tema.hundido; border.width: 1; border.color: Tema.gris2 }

    ColumnLayout {
        id: col; x: Tema.e3 + Tema.e1; y: Tema.e3; width: parent.width - 2 * Tema.e3 - 2 * Tema.e1; spacing: Tema.e2
        RowLayout { Layout.fillWidth: true; spacing: Tema.e3
            Image { visible: m.foto !== ""; source: m.foto; Layout.preferredWidth: 164; Layout.preferredHeight: 118
                    fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true; asynchronous: true
                    HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda("The laptop SSD") : Tema.quitarAyuda("SK hynix PVC10 de 1 TB: el disco de fábrica del Yoga, M.2 2242 (más corto que el 2280 de sobremesa)") } }
            ColumnLayout { Layout.fillWidth: true; spacing: Tema.e1
                RowLayout { Layout.fillWidth: true; spacing: Tema.e2
                    Text { text: "<b>" + m.marca + "</b>  " + m.nombre; textFormat: Text.StyledText; color: Tema.texto; font.pixelSize: Tema.tCuerpo; Layout.fillWidth: true; elide: Text.ElideRight }
                    Text { text: m.temp < 0 ? "·" : Math.round(m.temp) + " °C"; color: m.tonoTemp; font.pixelSize: Tema.tCuerpo; font.weight: Font.Bold; font.features: ({"tnum": 1}) }
                }
                Row { spacing: Tema.e1
                    Chip { visible: m.nand !== ""; pequeno: true; texto: m.nand; tono: m.nand === "QLC" ? Tema.ambar : Tema.verde
                           ayuda: m.nand === "TLC" ? "TLC: 3 bits por celda; aguanta más escrituras que QLC" : "QLC: 4 bits por celda; aguanta menos escrituras" }
                    Chip { visible: m.gen !== ""; pequeno: true; texto: "Gen" + m.gen + " x" + m.ancho + (m.anchoMax !== "" && m.anchoMax !== m.ancho ? "/" + m.anchoMax : ""); tono: Tema.azul
                           ayuda: "Enlace PCIe de ahora: PCIe " + m.gen + ".0 con " + m.ancho + " carriles" }
                    Text { text: m.ranura; color: Tema.gris; font.pixelSize: Tema.tNota; anchors.verticalCenter: parent.verticalCenter; leftPadding: Tema.e1 }
                }
                Text { text: [m.horasTxt(m.horas), m.tbTxt(m.escritoTb), m.vida < 0 ? "" : "vida " + Math.round(m.vida) + " %"].filter(function(x) { return x !== "" }).join("  ·  ") || "leyendo la salud…"
                       color: m.tonoVida; font.pixelSize: Tema.tNota; font.features: ({"tnum": 1})
                       HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda("Horas encendido, datos escritos en toda su vida y vida que le queda (SMART, lo lee udisks)") : Tema.quitarAyuda("Horas encendido, datos escritos en toda su vida y vida que le queda (SMART, lo lee udisks)") } }
                Text { visible: m.errores >= 0; text: (m.errores === 0 ? "sin errores" : Math.round(m.errores) + " errores") + (m.apagados >= 0 ? "  ·  " + Math.round(m.apagados) + " apagados bruscos" : "") + (m.reserva >= 0 ? "  ·  reserva " + Math.round(m.reserva) + " %" : "")
                       color: m.errores > 0 ? Tema.rojo : Tema.gris2; font.pixelSize: Tema.tNota; font.features: ({"tnum": 1})
                       HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda("Errores de lectura del disco, veces que se apagó sin avisar (cuelgue, batería a cero, botón) y celdas de repuesto") : Tema.quitarAyuda("Errores de lectura del disco, veces que se apagó sin avisar (cuelgue, batería a cero, botón) y celdas de repuesto") } }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Tema.linea }
        RowLayout { Layout.fillWidth: true
            Text { text: "<b>" + m.volNombre + "</b>  " + m.volRuta; textFormat: Text.StyledText; color: Tema.texto; font.pixelSize: Tema.tCuerpo; Layout.fillWidth: true }
            Text { text: Math.round(m.fVol * 100) + " % usado"; color: Tema.gris; font.pixelSize: Tema.tNota; font.features: ({"tnum": 1}) }
        }
        RowLayout { Layout.fillWidth: true; spacing: Tema.e3
            BarraTexto { Layout.fillWidth: true; f: m.fVol; tono: m.fVol < 0.8 ? Tema.verde : m.fVol < 0.92 ? Tema.ambar : Tema.rojo
                         usado: m.volTotalGb > 0 ? m.gb(m.volUsadoGb) : ""; libre: m.gb(m.volTotalGb - m.volUsadoGb)
                         HoverHandler { onHoveredChanged: hovered ? Tema.mostrarAyuda("Espacio usado en el disco raíz (/) sin contar snapshots de snapper") : Tema.quitarAyuda("Espacio usado en el disco raíz (/) sin contar snapshots de snapper") } }
            Text { text: m.volTotalGb > 0 ? m.gb(m.volTotalGb) : "·"; color: Tema.texto; font.pixelSize: Tema.tCuerpo; font.weight: Font.Bold; font.features: ({"tnum": 1}) }
        }
    }
}
