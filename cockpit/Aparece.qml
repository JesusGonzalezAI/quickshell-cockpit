import QtQuick

// Entrada escalonada (03/11): al abrir el panel o cambiar de pestaña (Tema.entrada cambia), el objetivo aparece
// subiendo unos px, con un retraso según su sitio en pantalla (arriba-izquierda primero). Dura ~0,5 s y se para:
// nada se anima con el panel quieto. Uso: `transform: Translate { id: tr }` y `property Aparece ent: Aparece { objetivo: x; tr: tr }`.
QtObject {
    id: a
    required property Item objetivo
    required property Translate tr

    function lanzar() {
        if (!a.objetivo.visible) return
        var p = a.objetivo.mapToItem(null, 0, 0)
        pausa.duration = Math.min(Tema.retrasoEntradaMax, Math.max(0, Math.round(p.y * 0.22 + p.x * 0.05)))
        anim.stop()
        a.objetivo.opacity = 0
        a.tr.y = Tema.desplazaEntrada
        anim.start()
    }

    property Connections _c: Connections {
        target: Tema
        function onEntradaChanged() { a.lanzar() }
    }
    property SequentialAnimation _anim: SequentialAnimation {
        id: anim
        PauseAnimation { id: pausa; duration: 0 }
        ParallelAnimation {
            NumberAnimation { target: a.objetivo; property: "opacity"; to: 1; duration: Tema.durEntrada; easing.type: Easing.OutCubic }
            // 15/11 (C4): sube con el muelle común (antes una curva OutCubic de durEntrada)
            SpringAnimation { target: a.tr; property: "y"; to: 0; spring: Tema.muelleFuerza; damping: Tema.muelleFreno; epsilon: 0.2 }
        }
    }
}
