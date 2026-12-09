pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Sistema de diseño del panel (03/11): estructura de Lenovo Legion Toolkit (raíl estrecho, una tarjeta por ajuste) con el
// color de Lenovo Vantage (azul marino, botones en pastilla azul, títulos grandes y finos). Elegido por the owner; desde el 15/11
// los colores siguen la paleta del día (abajo) y el azul marino queda de reserva. ÚNICA fuente de colores,
// tamaños y tiempos: una pestaña no escribe un #hex ni un radio/espacio suelto, usa esto o un componente
// (Tarjeta, Ajuste, Opcion, Metrica, Chip, Boton, BotonConfirma, Segmento, Interruptor, Deslizador, Barra, Fila, Cabecera).
// Referencia: capturas de github.com/BartoszCichecki/LenovoLegionToolkit (en _scratch/ref-ui/) y
// Infra/maquinas/yoga/escritorio-wow/referencias-rediseno-1103.md.
Singleton {
    id: tema
    // ── Paleta del día (15/11, PLAN-FABLE-YOGA C1; the owner: «la opción entera»): superficies, texto y acento salen del tema
    // dinámico de DMS (matugen sobre el fondo del día: ~/.cache/dms/dms-colors.json, modo oscuro) y cambian solos al
    // cambiar el fondo. Los colores de estado (verde/ámbar/rojo) y las series de datos siguen fijos. Sin ese fichero
    // (DMS en un tema fijo), el azul marino de Lenovo Vantage de siempre.
    property var p: null
    FileView {
        path: Quickshell.env("COCKPIT_THEME") || (Quickshell.env("HOME") + "/.cache/dms/dms-colors.json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { tema.p = JSON.parse(text()).colors.dark } catch (e) { tema.p = null } }
        onLoadFailed: tema.p = null
    }
    function de(k, siNo) { return tema.p && tema.p[k] ? tema.p[k] : siNo }

    // ── Superficies: raíl → zona de contenido → tarjeta → control ──
    // 03/11: cada nivel solo un 4-5 % más claro que el anterior, como Windows 11.
    // Con la paleta del día el raíl va casi en negro (OLED) y cada nivel sube un escalón de los contenedores de Material.
    readonly property color fondo:    de("surface_container_lowest", "#151C2A")   // ventana y raíl
    readonly property color lateral:  de("surface_container_lowest", "#151C2A")   // raíl de navegación
    readonly property color area:     de("surface", "#1A2232")                    // zona de contenido (un punto más clara que el raíl)
    readonly property color tarjeta:  de("surface_container_low", "#1F283A")      // tarjeta
    readonly property color elevado:  de("surface_container", "#253044")          // control o fila dentro de una tarjeta
    readonly property color elevado2: de("surface_container_high", "#2C384F")     // hover / pulsado
    readonly property color hundido:  de("surface_container_lowest", "#151C29")   // campos de texto, fondo de selectores
    readonly property color linea:    Qt.rgba(1, 1, 1, 0.045)   // borde casi invisible (Windows 11 / Linear «hairline», 03/11)
    readonly property color lineaFuerte: de("outline_variant", "#8C9AB5")       // aro del interruptor apagado, borde de campo
    // ── Texto ──
    readonly property color texto:    de("on_surface", "#FFFFFF")           // primario
    readonly property color gris:     de("on_surface_variant", "#B7C1D6")   // secundario (descripciones)
    readonly property color gris2:    de("outline_variant", "#7D89A3")      // terciario (deshabilitado)
    readonly property color sobreAcento: de("on_primary", "#FFFFFF")        // texto encima del acento (oscuro si el acento es claro)
    readonly property color velo:     "#B2000000" // oscurece el escritorio detrás del panel
    readonly property color pista:    de("surface_container_highest", "#3A4660")   // pista de barras y deslizadores
    // ── Acento: el del día (sin paleta, el azul de los botones de Lenovo Vantage) ──
    readonly property color acento:   de("primary", "#3F7CF6")
    readonly property color tintaIA:  de("primary", "#7EA6FF")   // icono/texto de lo elegido sobre oscuro (= acento)
    readonly property color morado:   "#7B5CF6"   // serie (no acento): rendimiento, Copilot
    readonly property color iaAzul:   acento
    readonly property color iaCian:   acento
    readonly property color azul:     "#2CBCE4"   // NPU y datos (serie)
    readonly property color rosa:     "#F472B6"   // serie (no estado): memoria en el desglose de vatios
    readonly property color seleccion: suave(acento, 0.16)   // fondo de lo elegido (raíl, fila, opción)
    // Rellenos de acento: se llaman «degradado» por historia, pero son el acento liso (Legion Toolkit no usa degradados)
    readonly property Gradient degradadoIA: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: tema.acento }
        GradientStop { position: 1.0; color: tema.acento }
    }
    readonly property Gradient degradadoIAVertical: Gradient {
        GradientStop { position: 0.0; color: tema.acento }
        GradientStop { position: 1.0; color: tema.acento }
    }
    // ── Estado (siempre con icono o texto, nunca solo color) ──
    // 15/11: con paleta, cada estado gira su tono hacia el acento
    // como mucho 12° y pierde un 15 % de viveza (el «harmonize» de Material, en HSL): el verde sigue verde y el rojo rojo.
    // Sin paleta, los de siempre. Lo mismo para las series de color que usa el Copilot (armoniza()).
    function armoniza(c) {
        c = Qt.lighter(c, 1.0)              // admite "#rrggbb" o un color
        if (!tema.p || c.hslHue < 0) return c
        var ha = acento.hslHue
        if (ha < 0 || acento.hslSaturation < 0.08) return Qt.hsla(c.hslHue, c.hslSaturation * 0.85, c.hslLightness, c.a)
        var d = ha - c.hslHue
        if (d > 0.5) d -= 1
        if (d < -0.5) d += 1
        var h = c.hslHue + Math.max(-12 / 360, Math.min(12 / 360, d * 0.35))
        return Qt.hsla(h < 0 ? h + 1 : h >= 1 ? h - 1 : h, c.hslSaturation * 0.85, c.hslLightness, c.a)
    }
    readonly property color verdeBase:  "#34C759"
    readonly property color ambarBase:  "#FBBF24"
    readonly property color naranjaBase: "#F59E0B"
    readonly property color rojoBase:   "#FF453A"
    readonly property color verdeSuaveBase: "#4ADE80"
    readonly property color verde:    armoniza(verdeBase)
    readonly property color ambar:    armoniza(ambarBase)
    readonly property color naranja:  armoniza(naranjaBase)   // enchufado
    readonly property color rojo:     armoniza(rojoBase)
    readonly property color verdeSuave: armoniza(verdeSuaveBase) // cargando (texto sobre oscuro)
    readonly property color tintaOscura: "#1F1300" // texto encima de una pastilla ámbar/naranja
    function semaforo(p) { return p <= 0 ? gris : p < 60 ? verde : p < 85 ? ambar : rojo }
    // who is thinking → colour and name: NPU purple, a remote server red, the laptop (iGPU/CPU) blue, cloud = accent.
    // Los usan el aura (hypr/yoga-copilot/Aura.qml) y la cabecera de pensar de la tarjeta (Piensa.qml): un solo sitio.
    function colorCerebro(c) { return c === "npu" ? morado : c === "server" ? rojoBase : c === "arc" ? azul : acento }
    function nombreCerebro(c) { return c === "npu" ? "NPU" : c === "server" ? "Server" : c === "arc" ? "iGPU" : c === "nube" ? "Nube" : "" }
    function suave(c, a) { c = Qt.lighter(c, 1.0); return Qt.rgba(c.r, c.g, c.b, a === undefined ? 0.16 : a) }   // fondo tintado de un color («#rrggbb» o color)

    // ── Forma ──
    readonly property int radioVentana: 8
    readonly property int radioTarjeta: 6
    readonly property int radioControl: 4       // fila, campo, mini-tarjeta dentro de una tarjeta
    readonly property int radioBoton: 6         // botón y selector, poco redondeados (Legion Toolkit; the owner 03/11: «tan redondeados rompen»)
    readonly property int radioPastilla: 999    // interruptor, chip, puntos (Qt lo recorta a media altura)
    // ── Espacio (escala de 4) ──
    readonly property int e1: 4
    readonly property int e2: 8
    readonly property int e3: 12
    readonly property int e4: 16
    readonly property int e5: 24
    readonly property int e6: 32
    // ── Texto (px «de portátil»; el lienzo se escala) ──
    readonly property int tPagina: 32          // título de pestaña, fino (Vantage)
    readonly property int tSeccion: 18
    readonly property int tTarjeta: 16
    readonly property int tCuerpo: 14
    readonly property int tNota: 12
    readonly property int tMin: 11
    readonly property int tDato: 20             // valor de una Métrica
    readonly property int tCifra: 28            // cifra destacada dentro de una fila (vatios, red)
    readonly property int tDatoGrande: 40       // la cifra protagonista de una tarjeta
    readonly property int iconoTarjeta: 20
    readonly property int iconoControl: 20
    // ── Alturas de control ──
    readonly property int hBoton: 40
    readonly property int hControl: 36
    readonly property int hSegmento: 40
    readonly property int hAjuste: 64           // fila tipo SettingsCard
    readonly property int hOpcion: 56
    readonly property int hNav: 64            // raíl: icono encima del nombre
    // ── Barras estilo btop: cuadraditos dentro de una caja ──
    readonly property int hBarra: 15            // con caja
    readonly property int hBarraFina: 9         // sin caja (filas densas: servidores, métricas, raíl)
    readonly property int celdaPaso: 10         // ancho de un cuadradito + su hueco
    readonly property int celdaHueco: 2
    readonly property color bordeBarra: Qt.rgba(1, 1, 1, 0.10)

    // ── Movimiento (03/11): duraciones con nombre; nada en bucle. `entrada` sube al abrir o cambiar de pestaña (Aparece.qml) ──
    readonly property int durEntrada: 280          // panel y tarjetas al aparecer
    readonly property int retrasoEntradaMax: 260   // la última tarjeta empieza como mucho a los 260 ms
    readonly property int desplazaEntrada: 12      // px que suben las tarjetas al entrar
    readonly property int durHover: 110            // botones al pasar el ratón
    readonly property int durEstado: 140           // cambio de color/posición de un control
    readonly property int durValor: 400            // barras que crecen
    readonly property real alzaHover: 1.5          // px que sube un botón al pasar el ratón
    // El muelle (15/11, PLAN-FABLE-YOGA C4): un solo movimiento para lo que entra o se mueve en Cabina, Copilot y la isla
    // de tareas (la de Sancho usa estos mismos): `SpringAnimation { spring: Tema.muelleFuerza; damping: Tema.muelleFreno }`.
    // Rebota apenas (sube un pelo de más y vuelve). Las ventanas de niri van aparte (modo «genio» de yoga-animacion).
    readonly property real muelleFuerza: 3.2
    readonly property real muelleFreno: 0.35
    property int entrada: 0
    // Ayuda (03/11): el control bajo el ratón pone aquí su explicación y la barra del pie la enseña (una línea).
    // Regla: en pantalla solo nombre (1-3 palabras), valor y estado; lo que explica va en `ayuda`.
    property string ayuda: ""
    function mostrarAyuda(t) { if (t) ayuda = t }
    function quitarAyuda(t) { if (ayuda === t) ayuda = "" }
    // Estado pasajero de la pestaña visible («Aplicando…»): sale en la barra del pie con prioridad sobre la ayuda.
    property string estado: ""
}
