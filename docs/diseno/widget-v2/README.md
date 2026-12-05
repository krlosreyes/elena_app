# Widget v2: propuestas de rediseño (SPEC-326)

Encargo de Carlos (5-dic-2026), después de ver el build 97 en su iPhone: "se ve
muy simple, no tiene un logo de Elena; que tenga una barra de estado o una barra
por pilar". Esta carpeta solo tiene diseño. No se tocó Swift, Dart ni el Asset
Catalog.

## Qué hay

| Archivo | Qué es |
|---|---|
| `vistas-previas/comparativa-ayunando-oscuro.png` | Hoy, A, B y C lado a lado (ayunando) |
| `vistas-previas/actual-*.png` | Cómo se ve hoy (build 97), para comparar |
| `vistas-previas/propuesta-{a,b,c}-inicio-{oscuro,claro,tintado}.png` | Pantalla de inicio en E1 Ayunando, E2 Meta cumplida, E3 Ventana abierta y E6 Sin ayuno |
| `vistas-previas/propuesta-{a,b,c}-bloqueo-{oscuro,claro}.png` | Pantalla de bloqueo, rectangular y circular, en los mismos estados más "Oculto" |
| `fuente/maquetas.swift` | Script que dibuja todas las maquetas (regenerar abajo) |

Las imágenes están a @3x, es decir, a los píxeles reales de un iPhone de 6,1":
pequeño 158 pt, mediano 338 × 158 pt, rectangular 172 × 76 pt y circular 76 pt.
Son maquetas aproximadas, no capturas de un iPhone. Los datos son de ejemplo.

No hay recursos gráficos nuevos. La marca es el `ElenaMark` aprobado (logo A),
que ya está en el Asset Catalog como imagen plantilla. Las barras, los anillos y
los íconos (SF Symbols) se dibujan con SwiftUI.

## Lo que cambia en las tres propuestas

- **El logo aparece siempre.** Va junto al título en todos los tamaños y en el
  hueco inferior del anillo del circular. Hoy solo aparece en el circular, en E0,
  E5, E6, E7 y Oculto.
- **Barra del ayuno hacia la meta.** Va de 0 a la meta efectiva con tope, la
  misma que usa Hoy (`fastTarget`). No tiene marcas de fase ni horas fijas
  (SPEC-329). En E2 la barra queda llena y el tiempo sigue contando. Se usa
  `ProgressView(timerInterval:)`, que avanza sola sin que la app se abra.
- **Metas por forma, no por color.** Una meta cumplida es un círculo relleno con
  el ícono calado. Una pendiente es un aro con el ícono. Así se distinguen
  también en la pantalla de bloqueo y en el modo tintado, que son de un solo
  color.
- **El circular ya no es un tenedor solo.** En E3 muestra la hora de cierre de la
  ventana ("9:16 PM"). En E6 muestra un anillo con 4 tramos, uno por meta, y
  "3 de 4".
- **Fondo y color de marca** en el pequeño (`bgSurface` y `accent` del tema).
  Hoy usa el fondo genérico del sistema.

## Las propuestas

### A: marca y barra del ayuno (recomendada)

Pequeño: el logo con el estado, el tiempo grande, la barra del ayuno y abajo
"Metas · 2 de 4" con los 4 círculos de los pilares. Rectangular: el logo con el
estado, el tiempo y la barra. En E3 dice "Hasta las 9:16 PM" y "Metas de hoy 3 de
4". En E6, una barra de 4 tramos.

- **No necesita datos nuevos.** Usa solo lo que el widget ya recibe: horas de
  inicio y de meta, fin de la ventana y si cada meta está cumplida o no.
- **Límite:** en la ventana abierta no hay barra, porque el widget no sabe a qué
  hora empezó la ventana. Muestra la hora de cierre en grande.

### B: barra por pilar

Es lo que pidió Carlos al pie de la letra: una barra por cada pilar que muestra
cuánto lleva (por ejemplo, 3 de 6 vasos de agua = media barra). Agrega el tamaño
**mediano**, donde caben las 4 barras con el nombre del pilar, y una barra de la
ventana abierta.

- En el **mediano** se lee muy bien. Es el único tamaño donde las 4 barras tienen
  sentido.
- En el **pequeño** las 4 barras quedan de 7 pt de alto y sin nombre. Se ven,
  pero dicen poco más que los círculos de A.
- En la **pantalla de bloqueo** probé las 4 barras a tamaño real (última fila de
  `propuesta-b-bloqueo-*.png`): cada barra mide unos 38 × 4 pt y los íconos 11 pt.
  Para una persona de 55+ **no son legibles**. Por eso, en el bloqueo B usa los
  4 círculos con "2 de 4", no barras.
- **Necesita ampliar la SPEC y revisar la privacidad** (ver abajo).

### C: anillos como en Hoy

Un anillo grande para el ayuno con las horas al centro, y 4 anillos chicos para
los pilares, como la fila de pilares de Hoy. Rectangular: el anillo a la
izquierda y el texto a la derecha.

- **No necesita datos nuevos.** Los anillos chicos están llenos o vacíos.
- **Límite:** en Hoy los anillos muestran un porcentaje. Aquí solo pueden estar
  llenos o vacíos, y eso puede confundir a quien conoce Hoy ("¿por qué está
  vacío si ya tomé agua?"). Además, el tiempo exacto queda pequeño (15 pt).

## Qué se puede en cada tamaño

| Tamaño | Color propio | Logo | Barra del ayuno | 4 barras por pilar |
|---|---|---|---|---|
| Circular (bloqueo) | No, un solo color | Sí, en el hueco del anillo | Sí, como anillo | No: no hay espacio |
| Rectangular (bloqueo) | No, un solo color | Sí, 15 pt junto al título | Sí, una barra | No legible. Sí caben 4 círculos |
| En línea (bloqueo, opcional) | No | Sí, un ícono | No, solo texto | No |
| Pequeño (inicio) | Sí, claro, oscuro y tintado | Sí, 18 pt | Sí | Apenas, sin nombres |
| Mediano (inicio, nuevo) | Sí | Sí | Sí, con "Meta 16 h" | Sí, con nombre y check |
| Grande | No lo recomiendo: repite el mediano con más aire y ocupa media pantalla | | | |

**En la pantalla de bloqueo iOS pinta todo de un solo color** (el que la persona
eligió para el reloj). No hay verde, ni colores por pilar, ni fondo propio. Por
eso, todo lo que se entiende ahí se entiende por forma: barra llena o vacía,
círculo relleno o aro.

**Con "Ocultar mis datos" activo y el iPhone bloqueado**, las tres propuestas
muestran solo el logo, "Elena" y "Desbloquea para ver tu día" (columna "Oculto").
No muestran barras, anillos ni círculos de metas, porque también son datos.

## Qué habría que ampliar en la SPEC-326

**Para A (recomendada):**
1. Sección 2 y decisión del logo: el logo aparece en los tres tamaños y en todos
   los estados, no solo en el circular.
2. Rectangular en E3: agregar la línea "Metas de hoy X de 4" (el dato ya está
   permitido). En E6, la barra de 4 tramos.
3. Circular: en E3, la hora de cierre en vez del tenedor solo. En E6, el anillo de
   4 tramos con "X de 4".
4. **Textos nuevos para aprobar:**
   - "Meta cumplida" (E2, pequeño y rectangular). El texto aprobado,
     "Ayuno: meta cumplida", no cabe en una línea junto al logo. VoiceOver sigue
     leyendo "Ayuno: meta cumplida". Alternativa sin texto nuevo: dejar el texto
     largo en dos líneas y quitar el logo solo en E2.
   - "Metas" (pequeño) en lugar de "Metas de hoy" junto a "X de 4". Los dos no
     caben en 126 pt. Hoy pasa lo mismo y el widget apila las dos líneas.
   - "Hasta las" y la hora en dos líneas, la hora en grande (mismo texto
     aprobado, partido en dos).
5. Colores del modo claro (ver abajo).

**Además, para B:**
6. **Campo nuevo en el contrato** (`WidgetSnapshot` v2): el avance de cada pilar,
   `progress: {sleep, water, exercise, meals}`, redondeado a cuartos (0; 0,25;
   0,5; 0,75; 1). Así se muestra lo mínimo y no se escriben cifras exactas (ni
   horas de sueño, ni vasos, ni minutos). Requiere revisión de privacidad
   (sección 6, CA-17) y una versión nueva del contrato y del ADR 0001.
7. **Campo nuevo `windowStartMs`** (hora en que terminó el ayuno), para la barra
   de la ventana. Es una hora, igual que las que ya se guardan.
8. **Ojo con Comida:** en Hoy, el anillo de Comida mide la calidad del plato o la
   Minuta, no cuántas comidas se registraron. Para el widget propongo
   "comidas registradas / comidas planeadas", la misma regla del check. Decide
   Carlos.
9. Familia nueva `systemMedium` (hoy está fuera de alcance) y textos nuevos:
   "Sueño", "Agua", "Ejercicio", "Comida" (los de Hoy) y "Meta {N} h".

**Opcional para cualquiera:** la familia "en línea" (una línea de texto sobre la
hora) con los mismos textos aprobados.

Ninguna propuesta muestra peso, IMR, % de grasa, glucosa, puntaje ni racha. No
hay textos de salud, nombres de fase ni horas fijas: la revisión de
ciencia-coherencia no aplica.

## Colores

- **Oscuro:** tokens de `AppColors` sin cambios (`bgSurface` #0C1422,
  `textPrimary`, `accent` #00C49A y los colores de pilar). Todos superan 6:1
  sobre el fondo.
- **Claro:** la app no tiene tema claro. Sobre blanco, el `accent` da 2,2:1 y los
  colores de pilar no llegan a 3:1. Propongo la misma familia un tono más oscuro:
  teal #00866A (4,6:1), índigo #4F46E5, azul #0284C7, menta #0D9488 y naranja
  #EA580C (todos ≥ 3,5:1). El texto usa `bgBase` (#020617) y #334155 (de
  `circadian_theme.dart`).
- **Tintado (iOS 18) y pantalla de bloqueo:** un solo color, lo pone iOS.
- Nada de texto gris pequeño: todo el texto de 13–15 pt va en el color principal.
  El texto mínimo es de 15 pt, salvo las etiquetas de 13 pt del circular.
- Nota: el color de Ejercicio (#2DD4BF) y el de marca (#00C49A) son muy
  parecidos. En el pequeño no se confunden porque la barra del ayuno y los
  círculos están en zonas distintas.

## Recomendación

**A.** Responde a lo que vio Carlos: el logo aparece en todos los tamaños, hay una
barra de estado del ayuno y cada pilar tiene su propio círculo de cumplido o
pendiente. Y lo hace **sin datos nuevos**: no cambia el contrato, no necesita
revisión de privacidad, solo aprobar 2 textos cortos y los colores del modo
claro. Es un cambio de las vistas de Swift (`WidgetViews.swift`) y puede entrar
en esta misma SPEC.

Si Carlos quiere ver cuánto lleva en cada pilar (no solo si cumplió), el camino
es **el mediano de B**, en una SPEC propia, porque necesita el campo de avance y
la revisión de privacidad. En la pantalla de bloqueo, las barras por pilar no
caben de forma legible en ningún caso.

Un apunte honesto: la guía de Apple pide usar el logo con moderación, porque iOS
ya pone "Elena" debajo del widget en la pantalla de inicio. Por eso, en A el logo
es chico (18 pt) y acompaña al título, y la marca se nota sobre todo por el fondo
y el color.

## Cómo se integraría (lo hace flutter-dev, si Carlos elige)

- `ElenaMark` ya existe (vectorial, plantilla). En el pequeño se tiñe con
  `accent` y en el bloqueo lo tiñe iOS.
- Barra del ayuno: `ProgressView(timerInterval: fastStart...fastTarget,
  countsDown: false)` con estilo lineal. Anillo del circular: forma propia
  (`Circle().trim`) con las entradas por hora que ya tiene la línea de tiempo.
- Círculos de metas: `Image(systemName:)` sobre `Circle()` relleno o con borde.
- Las cabeceras siguen con `ViewThatFits`: con texto grande del sistema, primero
  se quita el logo, después los círculos. El estado y "X de 4" se ven siempre.
- Fondo del pequeño: `containerBackground` con `bgSurface` en oscuro y blanco en
  claro (asset de color con variante clara y oscura en el catálogo del widget).

## Cómo regenerar

```bash
swiftc -O fuente/maquetas.swift -o /tmp/maquetas
/tmp/maquetas ../../../ios/ElenaWidget/Assets.xcassets/ElenaMark.imageset/ElenaMark.svg vistas-previas
```
