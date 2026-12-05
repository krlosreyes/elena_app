# Capturas del widget v2 (diseño A, SPEC-326)

Rendidas el 5-dic-2026 en el simulador (iPhone 17, iOS 26.5, español).

- `vistas-reales/`: las vistas REALES de `ios/ElenaWidget/WidgetViews.swift` dibujadas
  por el arnés `../herramienta-capturas/` (no son el widget colocado: no hay
  `AccessoryWidgetBackground` ni fondo del sistema; el arnés pone un círculo o
  recuadro translúcido). Nombre: `{tamaño}-{estado}-{claro|oscuro}[-texto-grande|-texto-max]`.
  `texto-grande` = xxxLarge; `texto-max` = accessibility5. Estados: e1 Ayunando, e2 Meta
  cumplida, e3 Ventana abierta, e4 Cierra tu día, e6 Sin ayuno, e0 Sin sesión, oculto
  (Ocultar mis datos + bloqueado). `pequeno-*-tintado`: modo tintado (iOS 18) simulado.
- `widget-real/`: el widget de verdad, instalado y colocado en el simulador (galería
  y pantalla de inicio, claro, con el ayuno de ejemplo a 13 h 20 min).

Regenerar: `docs/diseno/widget-v2/herramienta-capturas/build.sh <UDID> <salida>`.
