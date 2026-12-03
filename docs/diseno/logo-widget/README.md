# Logo del widget (SPEC-326)

Símbolo de Elena para la extensión `ElenaWidget`. Hoy `ElenaMark` usa el
símbolo del sistema `leaf.fill` como marcador temporal
(`ios/ElenaWidget/WidgetViews.swift`, `struct ElenaMark`, con `.font(.title2)`).
Según la sección 2 de la SPEC, el logo aparece en el widget **circular** de la
pantalla de bloqueo en los estados E0, E5, E6, E7 y Oculto. Hoy no aparece en
el pequeño ni en el rectangular.

Encargo del 3-dic-2026: entregar 2 o 3 propuestas para que Carlos elija. Esta
carpeta solo tiene diseño. No se tocó Swift, Dart ni el Asset Catalog.

## Qué contiene

| Archivo | Qué es |
|---|---|
| `propuesta-a-helice-e.svg` | A: hélice-E (recomendada) |
| `propuesta-b-aro.svg` | B: hélice-E dentro del aro |
| `propuesta-c-simple.svg` | C: hélice-E simplificada |
| `vistas-previas/comparativa-*.png` | Las tres lado a lado: grande, tamaños y widget pequeño |
| `vistas-previas/<propuesta>-tamanos-{claro,oscuro,oscuro-acento}.png` | 12, 16, 20 y 24 pt a @3x |
| `vistas-previas/<propuesta>-widget-pequeno-{claro,oscuro,tintado}.png` | Maqueta aproximada del pequeño (158 pt @3x) con la marca a 18 pt junto a "Ayunando 13:20" |
| `vistas-previas/<propuesta>-pantalla-bloqueo.png` | Circular (marca a unos 26 pt) y una línea de texto con la marca a 15 pt |
| `fuente/generar_svg.py`, `fuente/vistas_previas.swift` | Scripts que generan los SVG y las vistas previas, para ajustar medidas sin dibujar a mano |

Todos los SVG cumplen lo mismo: `viewBox="0 0 24 24"` (24 pt de tamaño
natural), formas rellenas sin trazos, un solo color (negro, para que iOS lo
tiña), sin degradados, sin brillo y sin texto. El neón queda para el ícono de
la app.

Las maquetas son aproximadas: el fondo, la tipografía y el tinte imitan iOS,
pero no son capturas de un dispositivo.

## Las propuestas

Las tres salen del mismo gesto del logo: la hélice de ADN hace de columna de
la "E" y las tres barras de la E salen de ella hacia la derecha, como en el
ícono.

### A: hélice-E (recomendada)

Dos hebras que se cruzan dos veces, con un hueco en cada cruce para que se lea
cuál pasa por encima. Las tres barras nacen de los puntos donde una hebra toca
el borde derecho: arriba, al centro y abajo. La columna de la E es la propia
hélice.

- **Por qué funciona a 16–24 pt:** a 18 pt, junto a "Ayunando", se ven las dos
  hebras y la E. En el circular, a unos 22–26 pt, es la versión más fiel al
  ícono.
- **Límite:** a 12 pt las dos puntas sueltas de la izquierda se vuelven ruido y
  queda un "XE" algo apretado. Sigue leyéndose como E, pero pierde detalle.

### B: hélice-E en aro

La misma figura de A, reducida, dentro del aro del ícono.

- **Por qué podría servir:** es la silueta más parecida al ícono (aro y hélice)
  y funciona bien a 20–24 pt junto a texto.
- **Por qué no la recomiendo:**
  1. A 12–16 pt el interior ocupa unos 10 pt y la hélice se convierte en una
     mancha (ver `comparativa-tamanos-claro.png`).
  2. En el widget circular el aro queda dentro del círculo de fondo del
     sistema y se ven dos círculos.

### C: hélice-E simplificada

Como A, pero sin las dos puntas sueltas de la izquierda. Queda una sola hebra
completa con un tramo que la cruza: una E con la columna torcida.

- **Por qué funciona a 12 pt:** tiene menos piezas y trazo más grueso (2,9 de
  24). Es la que mejor se lee como "E" a 12 pt.
- **Límite:** se parece menos al ADN. A 16 pt la columna puede leerse como un
  signo "<", y los huecos de los cruces la hacen ver partida.

## Recomendación

**A (hélice-E).** Es la única que a la vez dice "Elena" (la E) y conserva la
hélice del ícono a los tamaños reales del widget. Esos tamaños son 22–26 pt en
el circular y 15–18 pt si algún día va junto al texto. Funciona en claro,
oscuro, tintado y pantalla de bloqueo porque no depende del color.

Si Carlos quiere usar la marca a 12–14 pt, la mejor opción es C. Dentro del
widget, A no baja de 15 pt.

Nada de las tres se parece a la cruz roja, al caduceo ni a la vara de Esculapio.
Tampoco usan una hoja ni la doble hélice "genérica" de otras marcas. La E y las
barras las distinguen.

## Cómo se integraría (lo hace flutter-dev dentro de SPEC-326)

1. **Asset Catalog de la extensión.** `ios/ElenaWidget/` todavía no tiene uno.
   Hay que crear `ios/ElenaWidget/Assets.xcassets` y agregarlo al target
   `ElenaWidget`, no a `Runner`. Adentro va un Image Set `ElenaMark` con el SVG
   elegido, renombrado `ElenaMark.svg`, en "Single Scale". Xcode 12 o posterior
   acepta SVG en iOS 13 o posterior. Si se prefiere PDF, se exporta el mismo
   SVG a PDF vectorial y el resultado es igual.
2. En el inspector de atributos del Image Set:
   - **Render As: Template Image.** iOS lo tiñe con el color del texto, el tono
     de la pantalla de bloqueo o el tinte de iOS 18.
   - **Preserve Vector Data: activado.** Se ve nítido a cualquier tamaño y con
     texto grande.
   - **Scales: Single Scale.**
3. **Cambio en Swift** (`struct ElenaMark` en `WidgetViews.swift`). Una imagen
   propia no toma tamaño de `.font(...)` como un símbolo del sistema, así que
   hay que darle un marco:

   ```swift
   // Antes
   Image(systemName: "leaf.fill")
       .font(.title2)

   // Después
   Image("ElenaMark")
       .renderingMode(.template)   // por si el catálogo no lo marca
       .resizable()
       .scaledToFit()
       .frame(width: 24, height: 24) // ≈ .title2 en el circular
   ```

   Para que acompañe al texto grande de iOS, el 24 puede salir de
   `@ScaledMetric(relativeTo: .title2) var size: CGFloat = 24`. El color lo pone
   `foregroundStyle` o el sistema. No hace falta `.widgetAccentable()` porque la
   marca es parte del contenido.
4. **Ponerlo junto a "Ayunando" en el widget pequeño** (las maquetas
   `*-widget-pequeno-*`) **no está en la SPEC**. Hoy el pequeño no muestra el
   logo. Las maquetas solo muestran cómo se vería. Si Carlos lo quiere, es una
   decisión de la SPEC y debe probarse con texto grande, porque la cabecera ya
   usa `ViewThatFits`.

## Cómo regenerar

```bash
python3 fuente/generar_svg.py <carpeta-salida>      # escribe los 3 SVG
swiftc -O fuente/vistas_previas.swift -o /tmp/vp     # compila el renderizador
/tmp/vp <svg> <carpeta-png> <nombre-base>             # vistas previas de un SVG
```
