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

## Mediano de la pantalla de inicio (ampliación V3, 7-dic-2026)

66 capturas `vistas-reales/mediano-*`, rendidas con el mismo arnés en el simulador
(iPhone 17, iOS 26.5, español), en un marco de 338 × 158 pt (iPhone de 6,1"):

- Estados E1, E2, E3, E4, E5, E6, E7, E0 y Oculto, en oscuro y claro, con texto Large (sin
  sufijo), xxxLarge (`-texto-grande`) y accesibilidad 5 (`-texto-max`): 54 capturas.
- `mediano-e3-hora-vencida-*` (la hora de la ventana ya pasó y aún no llega el aviso) y
  `mediano-e1-metas-vencidas-*`, en oscuro y claro: 4 capturas.
- `mediano-{e1,e2,e3,e6}-tintado`: modo tintado (iOS 18) simulado: 4 capturas.
- `mediano-{e1,e6}-claro-se` (321 × 148 pt) y `mediano-{e1,e6}-claro-promax` (364 × 170 pt): 4 capturas.

En `mediano-e4-*` el arnés usa metas ya vencidas (como ocurre en el widget real, donde las metas
vencen a la hora de "Cierra tu día"); en el pequeño el arnés conserva su dato de la v2.
Con texto xxxLarge o más, la lista de pilares no cabe en 126 pt de alto y el mediano pasa al
último recurso: los 4 círculos sin nombre (la variante de dos columnas de dos no cabe a lo
ancho: cada celda con "Ejercicio" mide más de 95 pt y la columna 150 pt).


## Avance por pilar (ampliación V4, 10-dic-2026)

136 capturas `vistas-reales/v4-*`, rendidas con el mismo arnés (`HARNESS_ONLY=v4`, ver abajo) en el
simulador (iPhone 17), con las vistas reales de `WidgetViews.swift`:

- `v4-{pequeno,mediano}-{e1,e6}-{cero,parcial,cumplido,mas100,estimado,sin-progress}-{oscuro,claro,tintado}`:
  los seis juegos de avance. `parcial` incluye Ejercicio 29 de 30 min (pendiente al 90 %, sin ✓);
  `mas100` es 10 h de 8 h, 3,1 de 2,5 L, 45 de 30 min y 3 de 2; `estimado` es "8 h est. de 8 h"
  con arco discontinuo y suave; `sin-progress` es el payload del build 100.
- `v4-{pequeno,mediano}-e1-sin-sueno-*` (Sueño sin ningún dato: anillo vacío sin cifra),
  `v4-*-e1-metas-vencidas-*` y `v4-*-oculto-*`.
- `v4-mediano-{largas,largas-hecha,largas-est,largas-todo-hecho}-{xsmall,large,xxxl,ax5}-{338,se,promax}`:
  texto xSmall, Large, xxxLarge y accesibilidad 5 en 338 × 158, 321 × 148 (SE) y 364 × 170 pt, con las
  cifras más largas ("6 h 40 min de 7,5 h", "7 h 30 min est. de 7,5 h", "1,25 de 2,45 L",
  "120 de 120 min"). En ninguna aparece el nombre de un pilar.
- `v4-{rectangular,circular}-{e1,e6}`: sin cambios respecto de V3 (CA-V4-14).

Regenerar solo las V4: `SIMCTL_CHILD_HARNESS_ONLY=v4 docs/diseno/widget-v2/herramienta-capturas/build.sh <UDID> <salida>`
(el simulador conserva las PNG anteriores en su carpeta: copia solo `v4-*`).
