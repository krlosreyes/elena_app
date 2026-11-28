# SPEC-310 — Coherencia del % de grasa corporal (app + sitio)

Estado: APROBADA (28-nov-2026) por Carlos · Corrección tras auditoría aprobada por Carlos (28-nov-2026) · Segunda corrección tras auditoría aprobada por Carlos (28-nov-2026); ver las dos secciones al final · Versión: 1.0.2

Relacionadas: SPEC-306 (motor metabólico único; el commit 537674a metió el redondeo en `fatCategory` y ya fue revertido en b51b080), SPEC-308 (cambio de cuenta), SPEC-309 (legibilidad 55+), SPEC-311 (1 decimal en todos los lugares, cambios entre valores redondeados, ICE y relleno del check-in), SPEC-312 (lo que queda del IMR con medidas no confiables: % > 100, el relleno 15/25 sin fuente del caso "sin medir" y lo no cubierto por CA-11).

Implementación: 565704b y f2fc93e (app), 7ba67a3 (sitio), 6b1407d (app, corrección tras auditoría; su CA-11 fue rechazado por ciencia-coherencia y lo reemplaza la segunda corrección). Pendiente: commits 5 a 9 del plan técnico (segunda corrección en la app, commit del sitio, merge y versión).

## Problema (hallazgos verificados sobre 537674a)
1. **Número y categoría se contradicen.** Las pantallas pintan `fat.toStringAsFixed(1)` sobre el valor sin redondear (`body_composition_screen.dart:378`, `widgets/body_composition_card.dart:205`), pero `fatCategory` redondea antes de clasificar. En Dart `24.95.toStringAsFixed(1)` = "24.9" y `roundBodyFat(24.95)` = 25,0, así que se ve **"24.9%" + "Obesidad"**. Igual con 17,95 y 31,95. Es un caso real: el quiz del sitio guarda la grasa con 2 decimales (`IMRQuiz.tsx:110-118`) y la app la lee tal cual (`canonical_to_legacy_adapter.dart:81`).
2. **Cierre de la app.** `(double.nan * 10).round()` lanza `UnsupportedError`. `bodyFatNavy` deja pasar NaN (`metabolic_formulas.dart:42, 57-58`). Hoy lo tapa el `clamp`, que convierte NaN en 60.
3. **La silueta y el plan de ejercicio clasifican sin redondear.** `bodyZoneFor` (`analysis/domain/body_zone.dart:56`), usado en `body_silhouette.dart:27/60` y `weekly_exercise_plan_providers.dart:28`.
4. **Los objetivos se contradicen.** `goal_suggestion_engine.dart:174-211` y `395, 434, 469` deciden con el valor sin redondear y etiquetan con el redondeado. Hombre 24,96: etiqueta "Obesidad" pero meta 17 % (la de Promedio). Hombre 17,96: etiqueta "Promedio" pero dice que ya está en zona y solo hay que mantener. Además hay un tope en 5–50 (`:174`).
5. **Tope silencioso de 60 %** en la app (`body_fat_calculator.dart:36`, `body_composition_screen.dart:213`, `body_composition_card.dart:149`). El sitio no tiene tope (`bodyComposition.ts:56-61`).
6. **Formato distinto.** La app muestra "24.9%" (punto, sin espacio); el sitio, "24,9" con coma (`calculadora-grasa-corporal.astro:237`).
7. **Los casos compartidos no cubren los cortes.** `test/fixtures/metabolic_cases.json` es idéntico al del sitio, pero ningún caso cae cerca de un corte, y `sharedFixtures.test.ts:29` llama `fatCategory` sin redondear.

## Decisiones de Carlos (28-nov)
1. SPEC nueva: 310.
2. Una sola función `roundBodyFat`: valida que el valor sea finito y redondea a 1 decimal. La usan la pantalla (número mostrado), `fatCategory`, `bodyZoneFor` y `goal_suggestion_engine`. Se redondea al mostrar o usar el valor. **Nunca se escribe redondeado en Firestore ni se migra nada.**
3. Se quita el tope de 60 %. Por encima de 60 % la app no muestra cifra ni categoría y pide repetir las medidas, con un texto cercano, no clínico, en español neutro sin voseo y legible para 55+. El sitio hace lo mismo en un commit aparte en el repo Web_Site. Esta SPEC define también qué hacen la silueta, el plan de ejercicio y el objetivo en ese caso y con valores no finitos.
4. Coma decimal: "24,9 %", como el sitio. Va en esta SPEC.
5. A `metabolic_cases.json` se agregan, idénticos en los dos repos: hombre 178 cm, cuello 40, cintura 99,2 (→ 25,0 % Obesidad) y casos de borde en 17,95, 24,95 y 31,95. Se ajustan las pruebas de los dos lados (incluido que `sharedFixtures.test.ts` redondee antes de `fatCategory`). Peso y edad, si el formato los exige, los decide y documenta esta SPEC.

## Decisiones de aprobación (28-nov)
Carlos aprobó la SPEC con estos ajustes. Ya están incorporados en las reglas y criterios; no se reabren.
- **Límite de 60 con el valor redondeado** (antes P1): 60,04 se muestra como "60,0 %"; 60,1 pide repetir. Queda en R1.
- **Valores entre 0 y 2 %** (antes P2): se muestran tal cual (p. ej. "2,0 %" Esencial); los finitos ≤ 0 siguen como "Sin medir". Queda en R1 y CA-1.
- **1 decimal en los lugares que hoy muestran el % sin decimales** (antes P3): pasa completo a **SPEC-311**. En esta SPEC esos lugares conservan su formato actual (entero) y solo cambian de dónde sale el número (R1).
- **Formato del sitio** (antes P4): el sitio muestra siempre 1 decimal, "25,0 %". Queda en R2 y CA-9.
- **Sección `fatCategoryCases`** en el archivo compartido (antes P5): sí, y las dos suites la leen. Queda en "Casos compartidos" y CA-8.
- **IMR y edad metabólica con un % > 60 o no finito** (antes P6): se aprobó fuera de alcance, pero **la corrección tras auditoría (28-nov) mete en esta SPEC la salvaguarda mínima** (CA-11). ~~Con "repetir medidas", el IMR y la edad metabólica se calculan como si no hubiera %~~: *(segunda corrección)* esa versión se rechazó (daba un IMR mejor con peores medidas). Vale la **segunda corrección**: con "repetir medidas", la Estructura usa solo el ICE, la edad metabólica no se calcula ("—") y el objetivo de peso no propone meta (R4, CA-11). Lo que queda (el % > 100 fuera del motor IMR, el relleno 15/25 del caso "sin medir" y lo que CA-11 no cubra) sigue en **SPEC-312**.
- **Extensión de CA-11 al sitio:** *(segunda corrección)* **confirmada por Carlos (28-nov).** El motor IMR del sitio aplica la misma regla que la app (Parte B). El commit del sitio pasa a **obligatorio** y **puede publicarse antes de la 1.0.2** (ver "Casos borde": el panel del sitio decide con la lectura R1 de `bio.bodyFatPct`, así que publicarlo antes no deja datos incoherentes).
- **Versión y orden de publicación** *(segunda corrección, decisión C de Carlos)*: el build **1.0.1+91** (664200e) ya existe y **no se sube mientras el 90 esté en revisión**; solo se usa si Apple rechaza el 90. **No se corre `release_ios.sh` desde la rama de la 1.0.2 hasta el final** (paso 9 del plan). Cuando las auditorías de SPEC-310 estén aprobadas: **merge (no rebase)** de `fix/apple-1-4-1-fuentes` en `spec-310-coherencia-grasa`, y luego el commit `chore(release): versión 1.0.2+92`. Detalle en el orden de commits.
- **Campo manual de % en el check-in** (antes P7): rechaza cualquier valor no finito con el mensaje actual "Valor fuera de rango"; el rango 3–60 no cambia. Queda en CA-10.
- **Historial y gráficas** (antes P8): se divide. Se queda aquí que no dibujan, no promedian y no se cierran con puntos no finitos o mayores de 60 (CA-2). Calcular los cambios ("−1,2 %") entre valores redondeados pasa a **SPEC-311**.
- **Tope de 5–50 del motor de objetivos** (antes P9): se mantiene solo para calcular por dentro la meta de peso y la masa magra. El % que se ve y la categoría usan el valor redondeado real. Queda en CA-5.
- **Objetivo de peso con `>=`** (antes P10): se iguala a `>=` sobre el valor redondeado. Queda en CA-5.
- **Versión:** va en la 1.0.2. La 1.0.1 sale sin esta SPEC.

## Propósito
Que una persona vea el mismo % de grasa y la misma categoría en todas las pantallas de Elena (composición corporal, tarjeta, silueta, objetivos, plan de ejercicio) y en la calculadora del sitio. Que una medida imposible no muestre una cifra falsa ni cierre la app, sino que pida repetir las medidas.

## Reglas (lo que recibe la persona)
- **R1. Valor que se usa.** Del % guardado se obtiene una sola lectura:
  - *Sin medir*: no hay valor, o el valor es finito y ≤ 0. Se comporta como hoy ("—", "Sin medir", "Falta cadera", "Aún no tenemos tus medidas").
  - *Repetir medidas*: el valor no es finito (NaN, +∞, −∞), o el valor redondeado a 1 decimal es mayor que 60,0.
  - *Válido*: cualquier otro caso, incluidos los valores entre 0 y 2 (se muestran tal cual). El número visible, la categoría ACE, la zona de la silueta, el plan de ejercicio y los objetivos salen **todos** del valor redondeado a 1 decimal.
- **R2. Formato.** Todo % de grasa visible **que hoy ya se muestra con decimal** se escribe con coma decimal, 1 decimal y un espacio antes del signo: "25,0 %". El número y el "%" nunca quedan en líneas distintas. El formato es el mismo con el iPhone en cualquier idioma. Los lugares que hoy muestran el % sin decimales conservan su formato actual hasta SPEC-311. En el sitio, el resultado se muestra siempre con 1 decimal: "25,0 %". *(Corrección tras auditoría)* El formateador del % redondea por dentro con `roundBodyFat`, así que da el mismo número aunque reciba el valor guardado sin redondear (24,95 → "25,0 %"). Redondear dos veces no cambia el resultado. Los promedios y las diferencias se pueden seguir calculando sin redondear; solo se redondean al mostrarse (calcular los cambios entre valores redondeados es de SPEC-311).
- **R3. Guardado.** Lo que se guarda en Firestore es lo que da la fórmula, sin redondear y sin tope. No se migra ni se reescribe ningún documento existente. *(Corrección tras auditoría)* El guardado del perfil (onboarding, datos básicos y cualquier otro guardado) acepta cualquier % mayor o igual a 0, sin tope superior; solo rechaza los negativos.
- **R4. IMR, edad metabólica y objetivo de peso con "repetir medidas"** *(segunda corrección tras auditoría, CA-11; reemplaza la versión anterior, que usaba el relleno poblacional)*. Si la lectura R1 es "repetir medidas":
  1. **Estructura solo con el ICE.** El bloque de Estructura es `E = 0,65 × s1`, con `s1` calculado como hoy desde cintura y estatura (`clamp((0,60 − ICE) / 0,15, 0, 1)`, umbrales 0,45–0,60 de Browning 2010, SPEC-70 §2.3; sin cintura, `s1 = 0,5` como hoy). La parte del FFMI **no se calcula y aporta 0**: no hay relleno de %, ni masa magra, ni FFMI. El peso 0,65 es el de hoy (SPEC-70 §2.1–2.2) y no se renormaliza (ver "Segunda corrección", punto 2: es lo que garantiza que el IMR nunca sea mejor que con 60,0 %). El resto del IMR (pesos macro, Metabolismo, Conducta) no cambia. El IMR queda marcado como parcial.
  2. **Sin edad metabólica.** No se calcula por ninguna vía (ni la fórmula del sitio ni la aproximación estructural). Donde se muestra, se ve "—" con la línea "Repite tus medidas", igual que el %.
  3. **Objetivo de peso sin meta.** No dice "ya está en rango" ni propone un peso meta hasta que haya una medida válida (CA-11, punto 3).
  
  Con una lectura válida o "sin medir", nada cambia (el caso "sin medir" sigue con el relleno 15/25; su revisión es de SPEC-312).

## Alcance

### Parte A — App (repo elena_app, commits con prefijo `SPEC-310:`)
- `roundBodyFat` único, con validación de finitud; R1 aplicada en pantalla de composición corporal, tarjeta de Perfil, silueta, plan de ejercicio semanal, motor de objetivos y demás lugares que muestran el %.
- Sin tope de 60 % en el cálculo ni en las pantallas.
- Estado "Repetir medidas" en cada lugar que muestra o usa el % (detalle en CA-4).
- Coma decimal (R2) en los lugares que ya muestran el % con decimal: ver el inventario en "Archivos afectados".
- Historial y gráficas de % de grasa: no dibujan, no promedian y no se cierran con puntos no finitos o mayores de 60 (CA-2).
- Campo manual de % del check-in: rechaza valores no finitos (CA-10).
- Nuevos casos en `test/fixtures/metabolic_cases.json` y pruebas.
- *(Corrección tras auditoría)* El guardado del perfil deja de rechazar un % mayor de 70 (R3, CA-6).
- *(Corrección tras auditoría)* El formateador del % redondea por dentro (R2, CA-1).
- ~~*(Corrección tras auditoría)* IMR y edad metabólica sin % cuando la lectura es "repetir medidas" (R4, CA-11).~~
- *(Segunda corrección)* Con "repetir medidas": Estructura solo con el ICE, sin FFMI; edad metabólica no calculada y guardada como `null` en `imr.current`; objetivo de peso sin meta ni "ya está en rango" (R4, CA-11).
- *(Segunda corrección)* Nueva sección `structureCases` en `metabolic_cases.json` (idéntica en los dos repos).

### Parte B — Sitio (repo Web_Site, commits con prefijo `SPEC-310:`)
- La calculadora `/calculadora-grasa-corporal` aplica R1: por encima de 60,0 % o con un valor no finito muestra el mensaje de repetir medidas en lugar de la cifra y la categoría. El ICE se sigue mostrando, porque no depende de la grasa.
- El número de grasa se muestra siempre con 1 decimal y coma: "25,0 %".
- `sharedFixtures.test.ts` redondea antes de `fatCategory` y prueba los casos nuevos, incluida la sección `fatCategoryCases`.
- `src/lib/imr/fixtures/metabolic_cases.json` queda idéntico al de la app.
- *(Segunda corrección; **confirmado por Carlos el 28-nov**, reemplaza la versión "pendiente de confirmar" que usaba el relleno poblacional)* El motor IMR del sitio aplica la misma regla R4 que la app: si la lectura R1 (`readBodyFat`) del % que usa `computeImr` (explícito o US Navy) da `repetir`, la Estructura es `0,65 × s1` (solo ICE, sin FFMI), `ffmi` y `metabolicAge` salen `null`, y el resto del IMR se calcula como hoy. Afecta `computeImr` (`engine.ts:223`, `:250-256`), `calculateSPEC705` (`utils/imr-engine.ts`), el tipo `ImrResult` (`lib/types/user.ts`), sus llamadores (`IMRQuiz.tsx:110-134`, `api/calculate-imr.ts:58-66`) y el panel `BioDashboard.tsx:397-412`, que muestra la edad metabólica de `imr.current`.
- *(Segunda corrección)* El panel de la persona (`BioDashboard.tsx`), en la celda "Edad metab.", muestra "—" y "Repite tus medidas" cuando la lectura R1 de `bio.bodyFatPct` da `repetir`, aunque `imr.current.metabolicAge` tenga un número guardado de antes. *(D3, Carlos 28-nov)* Las celdas "% Grasa" y "Masa magra" aplican la misma lectura R1 en esta SPEC: con `repetir` muestran "—" y "Repite tus medidas"; con lectura válida, el % se muestra con el formato R2 ("25,0 %").
- *(Segunda corrección)* Este commit es **obligatorio** y **puede publicarse antes de la 1.0.2**.

## Criterios de aceptación

**CA-1. Mismo número y misma categoría en todas partes (app).** Con estos valores guardados en `bodyFatPercentage`, la pantalla de composición corporal, la tarjeta de Perfil y la silueta muestran el número y la categoría de la tabla. El objetivo de grasa usa la misma categoría (CA-5).

| Guardado | Sexo | Número | Categoría / zona | Tarjeta de Perfil |
|---|---|---|---|---|
| 24,95 | H | 25,0 % | Obesidad | 25,0 % · Por mejorar |
| 24,94 | H | 24,9 % | Promedio | 24,9 % · Promedio |
| 17,95 | H | 18,0 % | Promedio | 18,0 % · Promedio |
| 17,94 | H | 17,9 % | Fitness | 17,9 % · Fitness |
| 31,95 | M | 32,0 % | Obesidad | 32,0 % · Por mejorar |
| 24,95 | M | 25,0 % | Promedio | 25,0 % · Promedio |
| 24,9937 (178 cm / cuello 40 / cintura 99,2) | H | 25,0 % | Obesidad | 25,0 % · Por mejorar |
| 1,5 | H | 1,5 % | Esencial | 1,5 % · etiqueta de hoy para Esencial |
| 60,0 | H | 60,0 % | Obesidad | 60,0 % · Por mejorar |
| 60,04 | H | 60,0 % | Obesidad | 60,0 % · Por mejorar |
| 60,1 | H | no se muestra | Repetir medidas (CA-4) | — · Repite tus medidas |
| NaN, +∞, −∞ | H/M | no se muestra | Repetir medidas (CA-4) | — · Repite tus medidas |
| 0 o negativo | H/M | — | Sin medir (como hoy) | como hoy |

La tarjeta de Perfil conserva su etiqueta neutra "Por mejorar" para Obesidad. El color de la tarjeta y del hero sale de la misma categoría.

*(Corrección tras auditoría)* **Mismo número también donde se formatea el valor guardado.** Con 24,95 guardado (y en una serie cuyo último punto es 24,95), estas superficies muestran "25,0 %" (o "25,0" donde hoy se muestra sin signo), igual que Perfil: el detalle de Resultados (`resultados_detail_screen.dart:124`), la tarjeta de transformación (`transformation_card.dart:192` y `:225`), las etiquetas y diferencias de la métrica de composición corporal (`body_composition_metric.dart:125` y `:155`), la tarjeta de comparación de tendencia (`trend_comparison_card.dart:253`) y la meta de la gráfica (`goal_for_chart_provider.dart:98`). Ninguna muestra "24,9 %" con 24,95 guardado. Los promedios y diferencias se calculan como hoy (sin redondear) y solo se redondean al mostrarse.

**CA-2. Sin cierres, también en historial y gráficas.**
- Con NaN, +∞ o −∞ guardados, ninguna pantalla lanza excepción ni muestra pantalla de error. Una prueba de widget que pinta la pantalla de composición corporal, la tarjeta y la silueta con cada uno de esos valores termina sin excepciones.
- El historial y las gráficas de % de grasa no dibujan, no promedian y no se cierran con puntos no finitos o mayores de 60 (comparando el valor redondeado, como R1). El resto de los puntos se dibuja igual que hoy. Prueba de widget: la gráfica de % de grasa con una serie que mezcla valores válidos, 60,1, NaN e infinito termina sin excepción, no dibuja esos puntos y no los cuenta en los promedios (el promedio que se ve es el de los puntos válidos).
- Si todos los puntos de la serie quedan fuera, la gráfica se comporta como hoy cuando no hay datos.

**CA-3. Coma decimal.** Todo % de grasa visible de la app que hoy se muestra con decimal cumple R2. Ejemplos: el hero muestra "25,0 %"; la silueta, "25,0 % grasa"; el pin del medidor, "25,0 %"; la fila "% Grasa est." de Biométricos, "25,0 %"; la entrada de Biométricos, "… · 25,0 % grasa". Ningún lugar del inventario de "Archivos afectados" muestra un % de grasa con punto decimal. Con el idioma del iPhone en inglés se ve igual. Con el tamaño de texto del sistema al máximo, el número y el "%" no se separan en dos líneas. Los lugares que hoy muestran el % sin decimales no cambian de formato (SPEC-311).

**CA-4. Repetir medidas (valor redondeado > 60,0 o no finito).**
- *Pantalla de composición corporal:* en lugar del contenido muestra el bloque "Revisemos tus medidas" (texto exacto más abajo) con el botón "Registrar mis medidas", que abre el registro de medidas. No muestra % de grasa, categoría, masa magra, FFMI ni impacto en el IMR.
- *Tarjeta de Perfil:* "% GRASA" muestra "—" con la línea "Repite tus medidas"; "MASA MAGRA" y FFMI muestran "—"; el ICE se muestra como hoy.
- *Silueta (Análisis):* no muestra zona ni pin. En lugar de "Registra tu % de grasa" muestra "Repite tus medidas". El medidor de zonas se ve sin pin.
- *Plan de ejercicio semanal:* no se genera, igual que hoy cuando no hay % de grasa (la tarjeta del plan no aparece).
- *Objetivo de grasa corporal:* no muestra % ni zona ni propone meta; su estado dice "Repite tus medidas" y no se activa solo. Si la persona ya tenía una meta de grasa activa, la meta se conserva sin cambios y su progreso muestra "—" hasta que haya una medida válida.
- *Objetivo de ejercicio:* se calcula como hoy cuando no hay % de grasa.
- *Objetivo de peso:* ~~se calcula como hoy cuando no hay % de grasa~~ *(segunda corrección)* no propone meta ni dice "ya está en rango" (CA-11, punto 3).
- *Otros lugares que muestran el % (Perfil "Grasa", Biométricos, Progreso, Análisis):* muestran "—".
- El mismo comportamiento se ve con NaN, +∞ y −∞.

**CA-5. Objetivos coherentes con la categoría.** El motor de objetivos clasifica, elige la meta y decide si activar con el valor redondeado. El tope de 5–50 solo se usa por dentro para la meta de peso y la masa magra; nunca para el % que se ve ni para la categoría.
- Hombre 24,96 → estado "Obesidad", meta 20 %, se activa. El texto menciona Obesidad.
- Hombre 17,96 → estado "Promedio", meta 17 %, se activa. El texto no dice que ya está en zona ni que solo hay que mantener. El objetivo de peso lo marca fuera del rango óptimo: el objetivo de peso compara con `>=` 18 (hombre) y `>=` 25 (mujer) sobre el valor redondeado, igual que el de grasa.
- Hombre 18,0 exacto → grasa "Promedio" y peso fuera del rango óptimo (los dos de acuerdo).
- Hombre 17,94 → "Fitness", mantener, no se activa.
- Mujer 31,96 → "Obesidad", meta 28 %. Mujer 24,96 → "Promedio", meta 24 %.
- *(Decisión del implementador validada en auditoría, b)* El objetivo de peso compara con `>=` solo cuando hay un % medido (lectura válida). Sin medir, compara con `>` como hoy, porque en ese caso usa el relleno 25,0 de mujer sin cadera y con `>=` una mujer sin cadera quedaría siempre fuera de rango (CA-4 y no regresión 2). *(Segunda corrección)* Con "repetir medidas" ya no compara: no propone meta (CA-11, punto 3).
- *(Decisión del implementador validada en auditoría, c)* La masa magra y el peso meta del objetivo usan el % **guardado** con el tope 5–50 interno; la zona, la meta de grasa y la activación usan el **redondeado**.
- Ejercicio: hombre 24,95 recibe el protocolo de zona Alto; hombre 17,95, el de zona Promedio; mujer 31,95, el de zona Alto. El plan semanal (`bodyZoneFor`) da la misma zona en esos casos.
- El % actual que se ve en la tarjeta de objetivo y en su texto sale del valor redondeado real, sin el tope de 50: hombre 55,0 guardado → la tarjeta muestra 55, no 50. Se conserva el formato entero de hoy; el paso a 1 decimal es SPEC-311.

**CA-6. Sin tope de 60.** Un hombre de 150 cm, cintura 190 y cuello 30 (medidas que el sitio acepta) da ≈ 72 % por US Navy. Al registrarlo en el check-in se guarda ese valor, no 60, y la app aplica CA-4.
- *(Corrección tras auditoría)* El servicio del check-in (`BiometricHistoryService.updateFromCheckInSheet`) recibe 72,01 y lo pasa al repositorio tal cual: ni redondeado ni con tope. Prueba dedicada con un repositorio falso que captura lo escrito.
- *(Corrección tras auditoría)* **El guardado del perfil no falla con un % alto.** `UserProfileMapper.toMap` (y por tanto `saveProfile`) guarda sin error un perfil con 72 % (check-in) y con 75,65 % (onboarding: mujer, 155 cm, cintura 130, cadera 150, cuello 32, 100 kg). Lo mismo vale para el onboarding, la edición de datos básicos y cualquier otro guardado del perfil (`profile_controller.dart:76`, `:147`, `:248`; `onboarding_controller.dart:60`). Un % negativo sigue rechazado con el mismo error de hoy (`OutOfRange`).

**CA-7. Sin migración ni escritura redondeada.** Ninguna escritura a Firestore guarda el valor redondeado. Ninguna lectura reescribe el documento. Un valor de 2 decimales guardado por el quiz del sitio (p. ej. 24,95) se muestra según CA-1 sin tocar el documento.
- *(Corrección tras auditoría)* Prueba dedicada: leer un perfil con 24,95 y con 72,01 (y pintar las pantallas de CA-1) no llama a ningún método de escritura del repositorio de perfil ni del de biometría; el documento falso queda igual byte a byte.

**CA-8. Casos compartidos idénticos.** `test/fixtures/metabolic_cases.json` (app) y `src/lib/imr/fixtures/metabolic_cases.json` (sitio) son idénticos byte a byte (`diff` vacío). Las dos suites prueban todos los casos, `cases` y `fatCategoryCases` *(segunda corrección: y `structureCases`)*, y pasan en verde.

**CA-9. Sitio.**
- 178 cm / cuello 40 / cintura 99,2, hombre → la calculadora muestra "25,0 %" y la categoría Obesidad.
- Un resultado con decimal cero se muestra con el decimal: "25,0 %", nunca "25".
- 150 / 190 / 30, hombre → muestra el mensaje de repetir medidas, sin número ni categoría de grasa. El ICE se muestra y el consejo se basa solo en el ICE.
- `computeBodyComposition` con un resultado no finito no lanza excepción y devuelve el estado de repetir medidas.
- `sharedFixtures.test.ts` redondea antes de `fatCategory`.
- *(Segunda corrección)* IMR, edad metabólica y panel con "repetir medidas": CA-11, punto 4.

**CA-10. Campo manual de % en el check-in.** Si la persona escribe o pega un valor no finito ("NaN", "Infinity", "-Infinity"), el campo muestra el mensaje actual "Valor fuera de rango" y no se guarda nada. El rango aceptado (3–60) no cambia. Prueba de widget o de validador con esos tres textos y con 3, 60, 2,9 y 60,1 (estos dos últimos, rechazados como hoy).

**CA-11. IMR, edad metabólica y objetivo de peso con "repetir medidas"** *(segunda corrección tras auditoría, 28-nov; **reemplaza por completo** la versión de la primera corrección, que calculaba "como si no hubiera %" con el relleno 15/25 y fue rechazada. Carlos llamó al criterio original "CA-10"; se numeró CA-11 para no pisar el CA-10 existente)*. Cuando la lectura R1 da "repetir medidas" (redondeado > 60,0 o no finito), se aplica R4.

*Personas de prueba* (las mismas en la app, en el sitio y en `structureCases`):
- **P72** = `hombre_mayor_60`: hombre, 45 años, 95 kg, 150 cm, cintura 190, cuello 30 (US Navy ≈ 72 %; IMC 42,2; ICE 1,267, así que `s1 = 0`).
- **P50**: hombre, 45 años, 95 kg, 175 cm, cintura 87,5, cuello 40 (ICE 0,500, así que `s1 = 0,6667`). Sirve para probar que el peso 0,65 no se renormaliza.

*1. Estructura e IMR (app: `calculateIMR`, `calculateBaseline` y `calculateLongitudinalIMR`, que parte del diario).*
- Con un % guardado de 60,05, 61, 72,01, 150, NaN, +∞ o −∞: `structureScore = 0,65 × s1`. P72 → 0,000 e IMR de onboarding 0. P50 → 0,4333 e IMR de onboarding 22.
- **Sin salto a mejor:** para la misma persona y el mismo estado metabólico, el IMR (diario, de onboarding y longitudinal) y el bloque de Estructura con cualquiera de esos valores **no son mayores** que con 60,0. En P72 y P50 son **iguales** a los de 60,0 (con 60,0 el FFMI es 16,89 en P72 y 12,41 en P50, los dos bajo la base de 17,0, así que la parte del FFMI ya aporta 0). Nunca vuelve a salir E 0,350 / IMR de onboarding 18 / FFMI 35,89 en P72.
- El FFMI no se calcula: `IMRv2Result.ffmi` es `null` y nunca se usa el relleno 15/25 en este caso.
- `isPartialBiometrics: true`. El longitudinal copia `ffmi` y `metabolicAge` del diario (también `null`).
- Ninguno de estos cálculos lanza excepción con NaN, +∞ ni −∞ (hoy `metabolicAge` con +∞ lanza `UnsupportedError`; con esta regla no se llama).

*2. Edad metabólica.*
- Con esos mismos valores, `IMRv2Result.metabolicAge` es `null` en los tres cálculos. No se llama a `MetabolicFormulas.metabolicAge` ni a la aproximación estructural.
- `imrToCanonicalMap` escribe en `imr.current` las claves `metabolicAge: null` y `ffmi: null` (presentes, con valor nulo; ver pregunta D1). El resto del mapa (`imrScore`, `blocks`, `ica`, `imc`, `tmb`, `whtr`, `schemaVersion`, `scoreVariant`) se escribe como hoy, con `blocks.E` = la Estructura solo-ICE.
- **Edad metabólica ya guardada:** `updateCurrentImr` reemplaza todo el mapa `imr.current`, así que en la siguiente escritura de la app el número anterior desaparece. No se migra ni se reescribe nada por esta SPEC (decisión 2): hasta esa escritura el número viejo sigue en el documento, y por eso el panel del sitio no se fía de él (punto 4). Los IMR semanales de `imr_history` ya guardados no se tocan.
- **App:** hoy ninguna pantalla de la app muestra la edad metabólica ni el FFMI de `IMRv2Result` (verificado: solo los lee `imrToCanonicalMap`). Si una pantalla los mostrara, con `null` debe mostrar "—" y "Repite tus medidas", nunca "0" ni "null".

*3. Objetivo de peso (app, `goal_suggestion_engine.dart` `_weightSuggestion` y `goal_setup_screen.dart`).*
- Con "repetir medidas", el objetivo de peso: muestra el peso actual real; **no propone peso meta** (no se ve ningún número de meta, tampoco "0 kg"); no se activa solo (`shouldActivate: false`); su texto no dice "ya está en rango" ni "mantener el peso"; no calcula masa magra (no usa el relleno 15/25 de `:139`).
- Texto: *Con tus medidas actuales no podemos estimar tu masa magra, así que todavía no te proponemos un peso meta. Mide otra vez y registra tus medidas para ver tu meta.*
- Estado: el del ICE si hay cintura y el ICE es ≥ 0,50 ("Riesgo alto" ≥ 0,60, "Riesgo aumentado" ≥ 0,50, cortes NICE de hoy); si no, "Repite tus medidas".
- Si la persona ya tenía una meta de peso activa, se conserva sin cambios (igual que la de grasa en CA-4).
- P72 con 72,01 guardado (IMC 42,2, ICE 1,27): estado "Riesgo alto", sin peso meta, sin activar, y en ningún lugar de la pantalla de objetivos aparece "Tu composición ya está en rango". Lo mismo con 61, NaN y +∞.
- La meta basada en IMC (proponer un peso por IMC e ICE) no se hace en esta SPEC (pregunta D2).

*4. Sitio (Parte B).*
- `computeImr` con P72 (sin `bodyFatPct`, o sea US Navy ≈ 72) y con `bodyFatPct` 61, 72,01 y 150: `blocks.E` = 0,00, `ffmi: null`, `metabolicAge: null`; `imrScore` no es mayor que con `bodyFatPct` 60,0 y los mismos hábitos (en P72, igual). Con P50 y 61: `blocks.E` = 0,43. Con un número no finito en `bodyFatPct` (llamada directa en prueba), lo mismo y sin excepción ni `NaN` en el resultado.
- Con 60,0 y 60,04 y cualquier % válido, `computeImr` da lo mismo que hoy (FFMI y edad metabólica incluidos).
- `api/calculate-imr` con `bodyFat: 150` responde 200 con `ffmi: null` y `metabolicAge: null`; no registra el caso como error.
- El quiz (`IMRQuiz.tsx`) con P72 envía `imrResult.metabolicAge: null` y `ffmi: null` a `/api/users/onboard`, que los guarda tal cual en `imr.current` y en `imr.history`.
- Panel (`BioDashboard.tsx`): si la lectura R1 de `bio.bodyFatPct` da `repetir`, la celda "Edad metab." muestra "—" y debajo "Repite tus medidas", aunque `imr.current.metabolicAge` traiga un número (p. ej. 80 guardado por la 1.0.1). Si la lectura es válida, muestra el número como hoy; si `metabolicAge` es `null` y la lectura es válida (no debería pasar), la celda se oculta como hoy.

*5. Sin cambios.*
- Con 60,0 y 60,04 (lectura válida), el IMR, la Estructura, el FFMI, la edad metabólica y el objetivo de peso son los de hoy, en la app y en el sitio (P72 con 60,0: E 0,000, IMR de onboarding 0, FFMI 16,89, edad metabólica 80).
- Con 0, negativo o sin valor ("sin medir"), todo como hoy, incluido el relleno 15/25 (SPEC-312).

## Casos borde
- **Varios decimales desde el sitio:** el quiz guarda 2 decimales y la app, el valor completo. Los dos se leen con R1. Es el caso real de 24,95.
- **Valor exacto en un corte (25,0; 18,0; 32,0):** cae en la categoría superior, igual que hoy y que el sitio.
- **60,04 frente a 60,1:** se compara el valor redondeado. 60,04 se muestra como "60,0 %"; 60,1 pide repetir.
- **Entre 0 y 2 %:** solo llega de datos viejos (US Navy no baja de 2 y el campo manual exige al menos 3). Se muestra tal cual.
- **Usuarios existentes con 60,0 guardado** (el tope de antes): siguen viendo "60,0 %" Obesidad hasta que registren medidas nuevas. No se migra (decisión 2).
- **Usuarios existentes con más de 60 guardado por el sitio:** antes la app mostraba "60.0%"; ahora pide repetir medidas.
- **Historial con puntos viejos > 60 o no finitos:** esos puntos dejan de dibujarse y de contar en promedios; los demás siguen igual (CA-2).
- **Usuarios cuya categoría cambia** (p. ej. 24,95 guardado: "24.9%" Promedio hoy en la 1.0.1; "25,0 %" Obesidad en la 1.0.2): no reciben aviso (fuera de alcance).
- **Mujer sin cadera:** sigue sin cálculo y con "Falta cadera" (SPEC-306), sin cambios.
- **NaN pegado en el campo manual de % del check-in:** hoy pasa el validador (las comparaciones con NaN dan falso). Se rechaza (CA-10).
- **Cambio de cuenta:** la lectura sale del usuario actual en cada pintado. No se guarda en ningún estado que sobreviva al cierre de sesión, así que la cuenta nueva nunca ve el % de la anterior (mismo riesgo que SPEC-308).
- **Sin red:** el redondeo y la validación son locales. Con el valor en caché de Firestore se aplican las mismas reglas.
- **Zona horaria / varios ciclos el mismo día:** no aplica, porque el % no depende de la hora.
- **Texto grande (Dynamic Type):** "25,0 %" en el hero de 64 pt y en las celdas de la tarjeta no se corta ni se parte en dos líneas.
- *(Corrección tras auditoría)* **Onboarding con medidas extremas:** mujer 155 cm, cintura 130, cadera 150, cuello 32, 100 kg da 75,65 %. Antes del arreglo el guardado fallaba (tope de 70 en el mapper) y la persona no podía terminar el onboarding. Ahora se guarda, la app pide repetir medidas (CA-4) y el IMR de onboarding sale parcial, con la Estructura solo del ICE y sin edad metabólica (CA-11).
- *(Corrección tras auditoría)* **Edición de datos básicos con un % alto ya guardado:** cualquier guardado del perfil (nombre, protocolo, etc.) vuelve a escribir el % existente; con el tope de 70 fallaba aunque la persona no tocara sus medidas. Ahora no falla.
- *(Corrección tras auditoría)* **% guardado mayor de 100** (posible desde el check-in, con cintura y cadera de hasta 200): el IMR de la app ya no da masa magra negativa (CA-11). El `leanMassPct` negativo del espejo canónico y la masa magra del historial siguen en SPEC-312.
- *(Segunda corrección)* **Usuarios existentes con más de 60 guardado:** al abrir la 1.0.2 su IMR pasa a parcial con la Estructura solo del ICE (nunca sube respecto de lo que daría 60,0), su edad metabólica pasa a "—" y su objetivo de peso deja de proponer meta. No reciben aviso, igual que con la categoría. Los IMR semanales ya guardados no se recalculan (decisión 2).
- *(Segunda corrección)* **Edad metabólica vieja en `imr.current`:** la 1.0.1, el quiz anterior o el sitio pueden haber dejado un número (p. ej. 80 para P72). Se borra solo en la siguiente escritura de `imr.current` (la app escribe solo cuando hay datos de comportamiento, `imr_persistence_provider.dart:125`; el onboarding no pisa un `imr.current` del sitio, `onboarding_controller.dart:89-104`). Mientras tanto el panel del sitio no lo muestra, porque decide con la lectura R1 de `bio.bodyFatPct` (CA-11, punto 4).
- *(Segunda corrección)* **Sitio publicado antes de la 1.0.2:** las personas con la 1.0.1 siguen escribiendo `metabolicAge` con el % crudo; el panel igual muestra "—" con "Repite tus medidas" por la regla anterior. App 1.0.1 y sitio pueden dar un IMR distinto hasta que la persona actualice; con la 1.0.2 y el sitio publicados, dan la misma Estructura y la misma edad metabólica ("—") para las mismas medidas.
- *(Segunda corrección)* **"Repetir medidas" sin cintura** (un % > 60 o no finito guardado sin cintura, posible desde datos viejos o el API del sitio): `s1 = 0,5` como hoy, Estructura 0,325; con 60,0 y sin cintura sería ≥ 0,325, así que tampoco hay salto a mejor. El objetivo de peso muestra "Repite tus medidas" como estado.
- *(Segunda corrección)* **Mujer con "repetir medidas":** misma regla; el FFMI de mujer (base 14,5 / rango 5) tampoco se calcula.
- *(Segunda corrección)* **Cambio de cuenta:** la Estructura, la edad metabólica y el objetivo de peso se recalculan con el usuario actual; el panel del sitio lee el documento del usuario de la sesión. Nada de esto se guarda en un estado que sobreviva al cierre de sesión (SPEC-308).
- *(Segunda corrección)* **Sin red:** el cálculo es local; la escritura de `imr.current` con `null` sale cuando vuelva la red, como hoy.

## Fuera de alcance
- Migrar, recalcular o reescribir datos guardados (decisión 2).
- La fórmula US Navy (incluido su piso de 2 % y que deje pasar NaN) y los cortes ACE.
- Revisar qué hacer con valores entre 0 y 2 % junto con el sitio: otra SPEC.
- La etiqueta "Por mejorar" de la tarjeta de Perfil.
- **Pasar a 1 decimal los lugares que hoy muestran el % sin decimales** (Perfil "Grasa", Progreso, texto y tarjeta del objetivo, relleno del campo en el check-in): **SPEC-311**.
- **Calcular los cambios ("−1,2 %") entre los valores redondeados que se ven:** **SPEC-311**. En esta SPEC los cambios se siguen calculando como hoy; solo excluyen los puntos de CA-2 y usan coma si ya muestran decimal.
- ~~El IMR y la edad metabólica con un % > 60 o no finito~~: *(corrección tras auditoría)* la salvaguarda mínima sale de "Fuera de alcance" y entra en esta SPEC (R4, CA-11). Sigue fuera, en **SPEC-312**: el % > 100 fuera del motor IMR de la app (`leanMassPct` negativo en el espejo canónico, masa magra del historial, celdas "% Grasa" y "Masa magra" del panel del sitio) y los límites de cintura y cadera del check-in. ~~Si Carlos no confirma la extensión, el motor IMR del sitio~~ *(segunda corrección: confirmada, va en la Parte B)*.
- *(Segunda corrección)* **El caso "sin medir" no cambia en esta SPEC:** sigue con el relleno 15 % H / 25 % M (`score_engine.dart:295-300`) para el FFMI y con la edad metabólica estructural. Ese relleno no tiene fuente (el comentario de `score_engine.dart:298` dice NHANES, pero NHANES con DXA da ≈ 28 % H / 40 % M; `IMR_BIBLIOGRAPHY.md:103` lo llama "Fallback seguro") y la edad estructural es "provisional" (`IMR_BIBLIOGRAPHY.md` §12.5): va a **SPEC-312**. También el relleno 15/25 del objetivo de peso sin medir (`goal_suggestion_engine.dart:135-140`, que puede decir "ya está en rango" a una mujer sin cadera con ICE alto).
- *(Segunda corrección)* Mostrar o guardar `isPartialBiometrics` y que `calculateLongitudinalIMR` lo propague (`score_engine.dart:619-640`; sin efecto visible mientras `kEnableLongitudinalImr = false`): **SPEC-312**.
- *(Segunda corrección)* Proponer una meta de peso por IMC e ICE cuando no hay % confiable (pregunta D2).
- Las zonas propias de `body_composition_trend_chart.dart:482-497` ("Saludable ✓ / Por mejorar / Riesgo", con cortes que no son los ACE). Es otra incoherencia y va en otra SPEC.
- Los valores de relleno del motor de objetivos cuando no hay % (15/25 y 20/28), que contradicen la decisión 4 de SPEC-306. Van en otra SPEC *(segunda corrección: el 15/25 sin medir, en SPEC-312; con "repetir medidas" el objetivo de peso ya no lo usa)*.
- La detección de sexo distinta entre pantallas (`toUpperCase() == 'M'` en la tarjeta y la pantalla; 'masculino'/'male'/'m' en objetivos y plan).
- El quiz del sitio (`IMRQuiz.tsx`) y lo que escribe; el export interno `api/admin/leads.ts:79` (`toFixed(1)`, mismo efecto de 24,95 → "24.9", pero solo lo ve el equipo).
- Avisar a las personas cuya categoría cambie.

## Restricciones
- **Legibilidad 55+ (SPEC-309):** el texto del bloque "Revisemos tus medidas" va con el mismo estilo de `_MissingMeasures`: título de 20 pt en blanco, cuerpo de 16 pt en `AppColors.textSecondary` y botón de alto mínimo, no fijo. La línea corta "Repite tus medidas" usa el estilo de la etiqueta de categoría de cada lugar, nunca con opacidad < 0,7. Respeta Dynamic Type.
- **Coherencia con el sitio:** misma regla (R1), mismo texto del mensaje y mismos casos compartidos. Si cambia la regla en un repo, cambia en el otro (CLAUDE.md, regla 3). *(Segunda corrección)* R4 cambia el cálculo del IMR y de la edad metabólica, que el sitio también hace: Carlos confirmó la extensión al sitio (Parte B) y los dos repos prueban las mismas personas con la sección `structureCases`. El cambio de tipo de `imr.current.metabolicAge` y `imr.current.ffmi` (pueden ser `null`) toca el contrato compartido app–sitio (ver pregunta D4, ADR).
- **Legibilidad 55+ en el panel del sitio** *(segunda corrección)*: la línea "Repite tus medidas" de la celda "Edad metab." va a 14 px como mínimo y con un color de texto principal o secundario, nunca `text-text-muted` ni opacidad < 0,7. El "—" usa el mismo estilo que el número de la celda. No se parte "Repite tus" / "medidas" en una palabra por línea con el ancho mínimo del panel (si no cabe, se permite que ocupe dos líneas completas).
- **Datos de salud (Ley 1581):** ni el % de grasa ni las medidas van a registros, Crashlytics ni Analytics. Un valor fuera de rango es un caso esperado: no se reporta como error ni como fallo.
- **Texto:** español neutro, sin voseo, cercano y no clínico.

## Texto: "repetir medidas"
App, pantalla de composición corporal:
- Título: **Revisemos tus medidas**
- Cuerpo (hombre): *Con estas medidas el cálculo no da un resultado confiable, así que no te mostramos una cifra. Suele pasar cuando la cinta quedó floja o apretada, o cuando un número se escribió mal. Mide otra vez tu cintura y tu cuello y regístralos de nuevo.*
- Cuerpo (mujer): *Con estas medidas el cálculo no da un resultado confiable, así que no te mostramos una cifra. Suele pasar cuando la cinta quedó floja o apretada, o cuando un número se escribió mal. Mide otra vez tu cintura, tu cuello y tu cadera y regístralos de nuevo.*
- Botón: **Registrar mis medidas**

App, línea corta (tarjeta de Perfil, silueta, objetivo de grasa; *segunda corrección:* estado del objetivo de peso sin ICE alto): **Repite tus medidas**

*(Segunda corrección)* App, texto del objetivo de peso con "repetir medidas": *Con tus medidas actuales no podemos estimar tu masa magra, así que todavía no te proponemos un peso meta. Mide otra vez y registra tus medidas para ver tu meta.*

*(Segunda corrección)* Sitio, panel de la persona, celda "Edad metab.": **—** y debajo **Repite tus medidas**.

Sitio, en lugar del resultado de grasa:
- Título: **Revisemos tus medidas**
- Cuerpo: *Con estas medidas el cálculo no da un resultado confiable, así que no te mostramos una cifra. Suele pasar cuando la cinta quedó floja o apretada, o cuando un número se escribió mal. Revisa las medidas y vuelve a calcular.*

## Casos compartidos (`metabolic_cases.json`, idéntico en los dos repos)
El formato actual exige, en cada caso, sexo, edad, peso, estatura, cintura, cuello y cadera, y espera grasa, edad metabólica, ICE, categoría del ICE, categoría ACE y TMB. `engineVersion` no cambia (la fórmula es la misma). Se actualiza el campo `note`.

1. **Casos por medidas** (en `cases`, formato actual):
   - `hombre_corte_obesidad`: hombre, 50 años, 90 kg, 178 cm, cintura 99,2, cuello 40. Esperado: grasa 24,99 (US Navy da 24,9937), edad metabólica 57, ICE 0,557 (aumentado), categoría `obesidad`, TMB 1767,5.
   - `hombre_corte_promedio`: hombre, 40 años, 80 kg, 178 cm, cuello 40. La implementación busca la cintura (con 1 decimal) que dé un resultado US Navy en [17,95; 18,0), que se redondea a 18,0 y da `promedio`.
   - `mujer_corte_obesidad`: mujer, 55 años, 75 kg, 162 cm, cuello 34. La implementación busca cintura y cadera (con 1 decimal) que den un resultado en [31,95; 32,0), que se redondea a 32,0 y da `obesidad`.
   - En los tres, el resto de valores esperados se calculan con las fórmulas actuales y se confirman en los dos repos. Si la edad metabólica queda a menos de 0,05 de un ,5, se cambia el peso en 1 kg y se documenta.
   - `hombre_mayor_60`: hombre, 45 años, 95 kg, 150 cm, cintura 190, cuello 30. Grasa ≈ 72, `fatCategory: null`, `remeasure: true`. Edad metabólica, ICE y TMB se calculan como en los demás casos; la edad metabólica usa el valor crudo (fuera de alcance; si SPEC-312 cambia esa regla, actualiza este caso en los dos repos).
   - *(Corrección tras auditoría)* El `metabolicAge` de este caso (80) prueba la **fórmula** (`MetabolicFormulas.metabolicAge` / `metabolicAge` del sitio), que no cambia. CA-11 cambia el **motor** (qué fórmula se elige), y se prueba en las pruebas del motor de la app, no en este archivo. Por eso el caso no se toca en el commit 4 y el archivo sigue idéntico en los dos repos sin un commit del sitio. Ver pregunta abierta C2.
   - *(Segunda corrección)* Este caso **sigue igual** (`metabolicAge: 80` es el resultado de la fórmula con 72 %). Que el **motor** no la llame con "repetir medidas" se prueba en la sección nueva `structureCases` (punto 3). Se añade al `note` del caso: "metabolicAge prueba la fórmula; el motor da null con remeasure (ver structureCases)".
3. *(Segunda corrección)* **Casos del motor** (sección nueva `structureCases`, idéntica en los dos repos; la leen `score_engine_test.dart` en la app y `engine.test.ts` o `sharedFixtures.test.ts` en el sitio). Cada caso lleva `gender`, `age`, `weightKg`, `heightCm`, `waistCm`, `neckCm`, `bodyFatPct` (el % guardado o explícito) y lo esperado: `remeasure`, `structureE` (2 decimales), `ffmi` (2 decimales o `null`) y `metabolicAge` (entero o `null`). Las dos suites comparan `structureE` y `ffmi` redondeados a 2 decimales (el sitio ya redondea `blocks.E` con `toFixed(2)`). No se compara `imrScore`, porque los bloques Metabolismo y Conducta usan entradas distintas en cada repo; la igualdad del IMR completo "no mayor que con 60,0" se prueba dentro de cada repo (CA-11).

   | name | persona | % | remeasure | structureE | ffmi | metabolicAge |
   |---|---|---|---|---|---|---|
   | p72_repetir_72 | P72 | 72,01 | true | 0,00 | null | null |
   | p72_repetir_61 | P72 | 61 | true | 0,00 | null | null |
   | p72_valido_60 | P72 | 60,0 | false | 0,00 | 16,89 | 80 |
   | p50_repetir_61 | P50 | 61 | true | 0,43 | null | null |
   | p50_repetir_150 | P50 | 150 | true | 0,43 | null | null |
   | p50_valido_60 | P50 | 60,0 | false | 0,43 | 12,41 | 80 |
   | p50_valido_30 | P50 | 30 | false | 0,71 | 21,71 | 60 |

   P72: hombre, 45 a, 95 kg, 150 cm, cintura 190, cuello 30. P50: hombre, 45 a, 95 kg, 175 cm, cintura 87,5, cuello 40. Los valores esperados están calculados con las fórmulas actuales y la regla R4; la implementación los confirma en los dos repos antes de fijarlos (si alguno no coincide, se corrige el número aquí y en el JSON en el mismo commit, y se anota). NaN y ±∞ no caben en JSON: se prueban aparte en cada repo con P72 y P50. `engineVersion` no cambia (pregunta D5).
2. **Casos directos desde el %** (sección nueva `fatCategoryCases`). Son necesarios porque unas medidas reales no dan exactamente 24,95, mientras que el quiz sí guarda 24,95. Cada caso lleva `gender`, `bodyFatPct` y lo esperado: `roundedPct`, `display` (el número con coma, sin "%") y `fatCategory`, o `remeasure: true`. Las dos suites leen esta sección.

   | name | sexo | % | redondeado | display | categoría |
   |---|---|---|---|---|---|
   | hombre_17_95 | H | 17,95 | 18,0 | "18,0" | promedio |
   | hombre_17_94 | H | 17,94 | 17,9 | "17,9" | fitness |
   | hombre_24_95 | H | 24,95 | 25,0 | "25,0" | obesidad |
   | hombre_24_94 | H | 24,94 | 24,9 | "24,9" | promedio |
   | mujer_31_95 | M | 31,95 | 32,0 | "32,0" | obesidad |
   | mujer_31_94 | M | 31,94 | 31,9 | "31,9" | promedio |
   | mujer_24_95 | M | 24,95 | 25,0 | "25,0" | promedio |
   | hombre_60_0 | H | 60,0 | 60,0 | "60,0" | obesidad |
   | hombre_60_04 | H | 60,04 | 60,0 | "60,0" | obesidad |
   | hombre_60_1 | H | 60,1 | — | null | null, `remeasure: true` |

   JSON no admite NaN ni infinito: esos casos se prueban por separado en cada repo, no en el archivo compartido.

## Pruebas requeridas
App (`flutter test`):
- `test/core/engine/metabolic_formulas_test.dart`: `roundBodyFat` con NaN, +∞ y −∞ no lanza excepción y devuelve "sin valor"; 24,95 → 25,0; 17,95 → 18,0; 31,95 → 32,0. Lee y prueba `cases` (incluido `remeasure`) y `fatCategoryCases`, también el número con coma.
- Prueba de `bodyZoneFor`: 24,95 H → alto; 17,95 H → promedio; 31,95 M → alto; 60,0 → alto; 60,1, NaN e ∞ → sin zona.
- Prueba del motor de objetivos: todos los casos de CA-5 (incluido 18,0 exacto con peso y grasa de acuerdo, y 55,0 sin tope de 50 en el % que se ve), y 60,1 / NaN → objetivo de grasa "Repite tus medidas", sin activar y sin excepción.
- `body_fat_calculator_test.dart`: 150/190/30 H devuelve ≈ 72 (sin tope); los casos de 0,0 = sin dato siguen igual.
- Pruebas de widget: pantalla de composición corporal, tarjeta y silueta con 24,95 H ("25,0 %", Obesidad / Por mejorar), 1,5, 60,0, 60,1 (texto de repetir medidas, sin "%"), NaN e ∞ (sin excepción). La tarjeta del plan semanal no aparece con 60,1.
- Prueba de widget de la gráfica de % de grasa (CA-2): serie con valores válidos, 60,1, NaN e infinito → sin excepción, esos puntos no se dibujan y el promedio que se ve es el de los válidos. Serie solo con puntos inválidos → estado sin datos de hoy.
- Prueba del campo manual de % del check-in (CA-10).
- Formato: el formateador da "24,9 %" con espacio de no separación, también con el idioma del sistema en inglés.
- *(Corrección tras auditoría)* Mapper del perfil: `UserProfileMapper.toMap` con 72 % y con 75,65 % devuelve el mapa sin error y con el valor tal cual en `bodyFatPercentage` y `bio.bodyFatPct`; con −0,1 sigue lanzando `OutOfRange`. Prueba de `saveProfile` del repositorio con un origen falso: los mismos tres casos.
- *(Corrección tras auditoría)* Formateador: `formatBodyFatPct(24.95)` = "25,0 %" y `formatBodyFatNumber(24.95)` = "25,0"; aplicado dos veces da lo mismo (`formatBodyFatPct(25.0)` = "25,0 %"); 17,95 → "18,0 %"; con un no finito no lanza (pregunta C1). Pruebas de widget o de función de las superficies de CA-1 (corrección) con 24,95 guardado → "25,0 %".
- *(Corrección tras auditoría)* CA-6 dedicada: `BiometricHistoryService.updateFromCheckInSheet` con 72,01 escribe 72,01 (repositorio falso).
- *(Corrección tras auditoría)* CA-7 dedicada: leer y pintar un perfil con 24,95 y con 72,01 no escribe nada.
- ~~*(Corrección tras auditoría)* CA-11 en `score_engine`: 72 %, 150 %, NaN, +∞ y −∞ → mismo resultado que sin %…~~ *(segunda corrección: esas pruebas de 6b1407d se reemplazan; ya no deben pasar, porque fijan el relleno 15/25)*.
- *(Segunda corrección)* CA-11 en `test/core/engine/score_engine_test.dart`, para `calculateIMR`, `calculateBaseline` y `calculateLongitudinalIMR`, con P72 y P50 y los valores 60,05, 61, 72,01, 150, NaN, +∞ y −∞: `structureScore = 0,65 × s1` (P72 0,000; P50 0,4333), `ffmi == null`, `metabolicAge == null`, `isPartialBiometrics: true`, sin excepción; y para cada uno, con el mismo `MetabolicState`, `totalScore` ≤ el de 60,0 (en P72 y P50, igual). Con 60,0 y 60,04 → igual que hoy (P72: E 0,000, IMR de onboarding 0, FFMI 16,89, edad 80). Lee `structureCases`.
- *(Segunda corrección)* `test/shared/data/mappers/user_profile_mapper_test.dart`: `imrToCanonicalMap` de un resultado con "repetir medidas" contiene las claves `metabolicAge` y `ffmi` con `null` y `blocks.E` = la Estructura solo-ICE; con un resultado válido, igual que hoy.
- *(Segunda corrección)* Motor de objetivos (`goal_suggestion_engine_test.dart`): P72 con 72,01, 61, NaN y +∞ → objetivo de peso con `currentValue` 95, sin meta, `shouldActivate: false`, estado "Riesgo alto", texto de R4 (no contiene "ya está en rango" ni "mantener"). P50 con 61 → estado "Riesgo aumentado". Sin cintura y con 61 → estado "Repite tus medidas". Con 60,0 → como hoy. Prueba de widget de `goal_setup_screen.dart` con P72 y 72,01: no aparece "Tu composición ya está en rango" ni un peso meta; con una meta de peso activa guardada, se conserva.
- *(Corrección tras auditoría)* Pruebas de las decisiones validadas (b)–(f) de la sección de corrección, si alguna aún no tiene la suya.

Sitio (`npm test`, `npm run build`):
- `sharedFixtures.test.ts`: redondea antes de `fatCategory`, prueba `cases` (incluido `remeasure`) y `fatCategoryCases`.
- `bodyComposition.test.ts`: 178/40/99,2 → 25 y `obesidad`, con texto "25,0"; 150/190/30 → repetir medidas; resultado no finito → repetir medidas sin excepción.
- ~~*(Solo si Carlos confirma la extensión al sitio)* `engine.test.ts`: … igual que la app sin %…~~ *(segunda corrección: confirmada y redefinida)*
- *(Segunda corrección)* `engine.test.ts`: `computeImr` con P72 sin `bodyFatPct` (US Navy ≈ 72) y con `bodyFatPct` 61, 72,01, 150, `NaN` e `Infinity` → `blocks.E` 0,00, `ffmi: null`, `metabolicAge: null`, ningún campo `NaN`, sin excepción, `imrScore` ≤ el de `bodyFatPct` 60,0 con los mismos hábitos (igual en P72). P50 con 61 → `blocks.E` 0,43. Con 60,0, 60,04 y 30 → igual que hoy. Lee `structureCases`.
- *(Segunda corrección)* Prueba del API `calculate-imr` con `bodyFat: 150` → 200, `ffmi: null`, `metabolicAge: null`.
- *(Segunda corrección)* Prueba del quiz (función `quizToPayload` o equivalente) con P72 → `imrResult.metabolicAge` y `ffmi` `null`.
- *(Segunda corrección)* Prueba de `BioDashboard` (o de la función que decide la celda): `bio.bodyFatPct` 72 con `imr.current.metabolicAge` 80 → "—" y "Repite tus medidas"; `bio.bodyFatPct` 25 con 52 → "52"; `bio.bodyFatPct` 25 con `metabolicAge` `null` → celda oculta, como hoy. *(D3)* Con `bio.bodyFatPct` 72, las celdas "% Grasa" y "Masa magra" muestran "—" y "Repite tus medidas" (nunca "72%" ni "28%"); con 24,95, "% Grasa" muestra "25,0 %".
- *(Segunda corrección)* `npm run check` (si existe) y `npm run build` en verde: el tipo `ImrResult` con `metabolicAge` y `ffmi` como `number | null` compila en todos sus usos (incluido `api/admin/leads.ts:97`).

## Protocolo de no regresión
Lo que funciona hoy y cómo se protege. Las pruebas de caracterización van **antes** de cambiar el comportamiento, en su propio commit (ver "Orden de implementación"):
1. **Los 8 casos compartidos actuales** siguen en verde en los dos repos, sin cambiar sus valores esperados.
2. **Las sugerencias de objetivos de los 8 casos** (estado, meta, activar sí/no y texto) se fijan con una prueba de caracterización antes del cambio y no cambian después: ninguno está a menos de 0,05 de un corte, y el texto del objetivo conserva su número entero (SPEC-311 lo cambia después).
3. **Sin medidas / mujer sin cadera:** "Aún no tenemos tus medidas", "Sin medir" y "Falta cadera" se fijan con prueba de widget antes del cambio y quedan iguales.
4. **Valores lejos de los cortes** (19,21 H Promedio, 31,89 M Promedio, 12,05 H Atletas): misma categoría y mismo color. En los lugares con decimal solo pasan de "19.2%" a "19,2 %"; los lugares sin decimal quedan iguales.
5. **"Por mejorar" en la tarjeta de Perfil** para Obesidad: se fija con prueba antes del cambio.
6. **ICE:** valor, categoría y colores sin cambios en tarjeta, pantalla y sitio (incluida la prueba "la categoría del ICE usa el valor exacto").
7. **IMR y edad metabólica:** las pruebas actuales (`onboarding_baseline_imr_test.dart`, `daily_score_provider_test.dart` y los casos compartidos) siguen en verde sin tocar los valores esperados. *(Corrección tras auditoría)* Antes de CA-11 se fija con caracterización el IMR, el FFMI, la edad metabólica y `isPartialBiometrics` de un perfil con % válido lejos del 60 (p. ej. 19,21 H), de uno con 60,0 y de uno sin %; después de CA-11 los tres quedan iguales. *(Segunda corrección)* Esa caracterización (hecha en 6b1407d) debe seguir en verde tras la segunda corrección **sin tocar sus valores**; en particular, el perfil **sin %** sigue usando el relleno 15/25 y la edad estructural. Si no existe para 60,04 y para P50 con 30 %, se agrega antes del cambio.
   - *(Segunda corrección)* **Objetivo de peso:** las sugerencias de los 8 casos compartidos, de un perfil sin % (hombre y mujer sin cadera) y de P72 con 60,0 quedan iguales (estado, meta, activar y texto).
   - *(Segunda corrección)* **Sitio:** `engine.test.ts` actual y los 8 casos de `cases` siguen en verde sin cambiar valores; el quiz y el API con medidas válidas devuelven lo mismo que hoy, `ffmi` y `metabolicAge` incluidos. El panel con `bio.bodyFatPct` válido muestra la edad metabólica como hoy.
8. **Gráficas con datos válidos:** una serie de % de grasa con solo valores válidos se dibuja igual antes y después (mismos puntos, mismo promedio, mismo cambio). Se fija con prueba de caracterización.
9. **Goldens:** de los 5 que hay (`imr_trend_week_full`, `period_hero_typical_week`, `period_hero_empty`, `data_group_card_mixed`, `fasting_hero_idle`), ninguno pinta un % calculado desde el usuario. `data_group_card_test.dart` usa el texto fijo `'33.9%'`, que imita la fila "% Grasa est." de Biométricos. Se cambia a `'33,9 %'` y se regenera `goldens/data_group_card_mixed.png` en el mismo commit, revisando la imagen. Los otros 4 deben quedar idénticos byte a byte: si cambian, es una regresión.
10. **Prueba de cambio de cuenta de SPEC-308:** sigue en verde.
11. Antes de declarar terminado: `dart format`, `flutter analyze` y `flutter test` en verde (app); `npm test` y `npm run build` en verde (sitio).

## Archivos afectados
App:
- `lib/src/core/engine/metabolic_formulas.dart`: `roundBodyFat` valida finitud; `fatCategory`.
- `lib/src/features/profile/domain/body_fat_calculator.dart:36`: se quita el `clamp(2, 60)`.
- `lib/src/features/profile/presentation/body_composition_screen.dart:204-213, 378`: lectura R1, sin `clamp(1, 60)`, estado de repetir medidas, formato.
- `lib/src/features/profile/presentation/widgets/body_composition_card.dart:145-213`: lo mismo.
- `lib/src/features/analysis/domain/body_zone.dart:56`: `bodyZoneFor` redondea y aplica R1.
- `lib/src/features/analysis/presentation/widgets/body_silhouette.dart:27, 60, 70-77, 138`.
- `lib/src/features/exercise/application/weekly_exercise_plan_providers.dart:28` (lo cubre `bodyZoneFor`).
- `lib/src/features/goals/application/goal_suggestion_engine.dart:122-215, 328-469`: clasificación, meta y activación con el valor redondeado; tope 5–50 solo interno; objetivo de peso con `>=`.
- Lectura R1 (sin cambio de formato, siguen en entero hasta SPEC-311) en los lugares que muestran el % sin decimal: `auth/presentation/profile_screen.dart:460`, `progress/presentation/widgets/biometric_evolution_section.dart:104, 208`, `goals/presentation/goal_setup_screen.dart:333`.
- Coma decimal R2 en los lugares que ya muestran decimal (inventario; la implementación confirma con búsqueda que no falte ninguno): `auth/presentation/biometricos_detail_screen.dart:304-306`, `auth/presentation/widgets/biometricos_entry_card.dart:31`, `analysis/presentation/resultados_detail_screen.dart:121`, y las tarjetas y gráficas genéricas cuando la serie es % de grasa (`line_chart_card`, `bar_chart_card`, `chart_card_header`, `metric_row`, `chart_tooltip`, `transformation_card`, `body_composition_trend_chart`).
- Historial y gráficas de % de grasa (CA-2): `analysis/presentation/widgets/body_composition_trend_chart.dart` y las gráficas genéricas anteriores cuando la serie es % de grasa.
- `lib/src/features/progress/presentation/biometric_checkin_sheet.dart:355-362`: validador del campo manual (CA-10).
- `test/fixtures/metabolic_cases.json`, `test/core/engine/metabolic_formulas_test.dart`, `test/features/profile/domain/body_fat_calculator_test.dart`, `test/features/auth/presentation/widgets/data_group_card_test.dart` y su golden, y pruebas nuevas.

App, corrección tras auditoría (commit 4):
- `lib/src/shared/data/mappers/user_profile_mapper.dart:66-73`: se quita el rechazo de % > 70; se mantiene el de negativos (R3, CA-6). Lo usan `UserProfileRepositoryImpl.saveProfile` y, a través de él, `auth/application/profile_controller.dart:76, 147, 248` y `onboarding/application/onboarding_controller.dart:60`.
- `lib/src/core/engine/body_fat_reading.dart:80-85`: `formatBodyFatNumber` y `formatBodyFatPct` redondean por dentro con `roundBodyFat` (R2, CA-1).
- Superficies que pasan el valor guardado al formateador (no necesitan cambio propio, se verifican con prueba): `analysis/presentation/resultados_detail_screen.dart:124`, `analysis/presentation/widgets/transformation_card.dart:192, 225`, `analysis/domain/body_composition_metric.dart:125, 155`, `analysis/presentation/widgets/trend_comparison_card.dart:253`, `analysis/application/goal_for_chart_provider.dart:98`. También usan el formateador, y ganan el mismo redondeo: `goals/application/goal_progress_computer.dart:176`, `goals/presentation/goals_progress_dashboard.dart:232`, `progress/presentation/widgets/goal_progress_section.dart:96`.
- `lib/src/core/engine/score_engine.dart` (R4, CA-11): `_effectiveBodyFatPct` (`:283-288`) usa la lectura R1 y cae al relleno con "repetir medidas"; masa magra y FFMI en `calculateIMR` (`:309-311`) y `calculateBaseline` (`:489-491`) salen de ese valor; `isPartialBiometrics` (`:436-438` y `:514-516`) se marca también con "repetir medidas"; `_metabolicAgeFor` (`:643-656`) usa la vía estructural con "repetir medidas". `calculateLongitudinalIMR` (`:571`, `:621`) hereda el cambio desde `calculateIMR`.
- `lib/src/core/engine/metabolic_formulas.dart:85-98` (`metabolicAge`): la fórmula no cambia (es la del sitio); con CA-11 ya no recibe no finitos. Se prueba que el motor no la llama con +∞.
- Masa magra fuera del motor IMR (no cambian en esta SPEC; ya no se muestran con "repetir medidas" por CA-4 y CA-2): `profile/presentation/body_composition_screen.dart:223-226`, `profile/presentation/widgets/body_composition_card.dart:155-159`, `progress/domain/biometric_checkin.dart:131-133`, `goals/application/goal_suggestion_engine.dart:137-147` (decisión c), y el espejo canónico `user_profile_mapper.dart:119-121` (`leanMassPct`, SPEC-312).
- Pruebas: `test/shared/data/mappers/user_profile_mapper_test.dart` (mapper y `saveProfile`), prueba del formateador, `test/features/progress/application/biometric_history_service_test.dart` (CA-6), prueba nueva de lectura sin escritura (CA-7), `test/core/engine/score_engine_test.dart` (CA-11).

App, segunda corrección tras auditoría (commit 5):
- `lib/src/core/engine/score_engine.dart`: `IMRv2Result.metabolicAge` pasa a `int?` y `ffmi` a `double?` (`:46-48`, `==`/`hashCode`, `empty()`); en `calculateIMR` (`:312-334`) y `calculateBaseline` (`:494-508`), con "repetir medidas" la Estructura es `0,65 × s1` y no se calculan masa magra ni FFMI; `_effectiveBodyFatPct` (`:295-300`) deja de usarse en ese caso (solo queda para "sin medir"); `_metabolicAgeFor` (`:655-668`) devuelve `null` con "repetir medidas"; `calculateLongitudinalIMR` (`:619-640`) copia los `null` del diario. Hace falta distinguir "sin medir" de "repetir medidas" donde hoy `_measuredBodyFat` (`:283-286`) los junta.
- `lib/src/shared/data/mappers/user_profile_mapper.dart:185-186` (`imrToCanonicalMap`): escribe `metabolicAge: null` y `ffmi: null`.
- `lib/src/features/goals/application/goal_suggestion_engine.dart:126-185` (`_weightSuggestion`): rama "repetir medidas" sin meta, sin masa magra y con el texto de R4.
- `lib/src/features/goals/presentation/goal_setup_screen.dart:96-121` (y donde pinte la meta de peso; la implementación lo ubica): sin peso meta con "repetir medidas"; conserva una meta de peso activa.
- Lectores de `IMRv2Result.metabolicAge`/`ffmi` que hay que revisar por el cambio a nulable (hoy solo el mapper en `lib/`; en `test/`, los que los comparen).
- `test/fixtures/metabolic_cases.json` (sección `structureCases` y `note` de `hombre_mayor_60`), `test/core/engine/score_engine_test.dart`, `test/shared/data/mappers/user_profile_mapper_test.dart`, pruebas del motor de objetivos y de `goal_setup_screen`.
- `docs/adr/` (solo si se acepta D4).

Sitio (Web_Site/metamorfosis-web):
- `src/lib/calculators/bodyComposition.ts` y `bodyComposition.test.ts`.
- `src/pages/calculadora-grasa-corporal.astro:92-93, 235-246`.
- `src/lib/imr/fixtures/metabolic_cases.json` y `src/lib/imr/sharedFixtures.test.ts`.

Sitio, CA-11 *(segunda corrección: confirmada por Carlos; commit 6, obligatorio)*:
- `src/lib/imr/engine.ts:209-273` (`computeImr`): tras obtener el % en `:223` (explícito o US Navy), aplica `readBodyFat` de `src/lib/calculators/bodyComposition.ts:69`; con `repetir`, pide al motor la Estructura solo-ICE y no llama a `metabolicAge` (`:250-256`); devuelve `ffmi: null` y `metabolicAge: null` (`:269-270`).
- `src/utils/imr-engine.ts:22-95` (`calculateSPEC705`, en uso: lo importa `engine.ts:13`): acepta "sin FFMI" (por ejemplo `bodyFat: null`); entonces `s2` aporta 0, `E = 0,65 × s1` (`:55`) y `ffmi` sale `null` (`:37`, `:92`). Con un % válido, idéntico a hoy.
- `src/lib/types/user.ts:36-38`: `metabolicAge: number | null`, `ffmi: number | null` en `ImrResult` (y por herencia en `ImrHistoryEntry`).
- `src/components/IMRQuiz.tsx:110-136` y `src/pages/api/calculate-imr.ts:58-66` (llaman a `computeImr`; no cambian su lógica, solo propagan los `null`). `src/pages/api/users/onboard.ts:144, 181` guarda el `imrResult` tal cual (verificar que no valide `metabolicAge` como número).
- `src/components/BioDashboard.tsx:94-101, 395-416`: celdas "Edad metab.", "% Grasa" y "Masa magra" con la lectura R1 de `bio.bodyFatPct` (D3).
- `src/pages/api/admin/leads.ts:97`: solo compila con el tipo nuevo (export interno; un `null` sale vacío).
- `src/lib/imr/engine.test.ts`, `src/lib/imr/sharedFixtures.test.ts` y `src/lib/imr/fixtures/metabolic_cases.json` (idéntico al de la app), prueba del panel.

---

## Plan técnico (orden de implementación obligatorio; el diseño interno es orientativo)

**Orden obligatorio de commits** (cada uno con todo en verde antes del siguiente):
1. App: `SPEC-310: pruebas de caracterización`. Solo pruebas que fijan el comportamiento de hoy (no regresión 2, 3, 5 y 8), como 8e66379 en SPEC-308. Sin cambios de código de producción.
2. App: `SPEC-310: redondeo único, repetir medidas sobre 60 % y coma decimal`. El cambio completo de la Parte A, con los casos compartidos nuevos y el golden regenerado.
3. Web_Site: `SPEC-310: redondeo único, repetir medidas sobre 60 % y 1 decimal`. La Parte B, con el mismo `metabolic_cases.json` (byte a byte).

Los commits 1–3 ya están hechos (565704b, f2fc93e y 7ba67a3).

4. App: `SPEC-310: corrección tras auditoría: guardado sin tope de 70, formato redondeado e IMR sin % al repetir medidas`. **Hecho: 6b1407d.** Su parte de CA-11 (relleno 15/25) fue rechazada por ciencia-coherencia; se corrige hacia adelante en el commit 5, sin revertir 6b1407d (el resto del commit se mantiene).

*(Segunda corrección)* **Pendientes:**

5. App: `SPEC-310: segunda corrección: Estructura solo con ICE, sin edad metabólica ni peso meta al repetir medidas`. Primero, si faltan, las caracterizaciones de la no regresión 7 (segunda corrección); luego el cambio, con `structureCases` en `metabolic_cases.json` y las pruebas de CA-11 que reemplazan las de 6b1407d. `dart format`, `flutter analyze` y `flutter test` en verde.
6. Web_Site: `SPEC-310: IMR y edad metabólica con repetir medidas, igual que la app`. **Obligatorio.** Mismo `metabolic_cases.json` byte a byte que el commit 5. `npm test` y `npm run build` en verde. **Puede publicarse antes de la 1.0.2** (no depende de que la app esté en la tienda; ver casos borde).
7. Puerta: auditorías de SPEC-310 (commits 5 y 6) aprobadas. Sin esto no se sigue.
8. Merge **(no rebase)** de `fix/apple-1-4-1-fuentes` en `spec-310-coherencia-grasa`. Trae el build 1.0.1+91 (664200e); si hay conflicto en `pubspec.yaml`, se resuelve dejando lo de `fix/apple-1-4-1-fuentes` y el número sube en el paso 9. Después del merge, `flutter test` en verde.
9. App: `chore(release): versión 1.0.2+92`. Solo después de este commit se corre `release_ios.sh` desde la rama de la 1.0.2.

Reglas de versión (decisión C de Carlos): el build **1.0.1+91** (664200e) no se sube mientras el 90 esté en revisión; solo se usa si Apple rechaza el 90. **No se corre `release_ios.sh` desde la rama de la 1.0.2 antes del paso 9.**

**Diseño orientativo (no es requisito):**
- `MetabolicFormulas.roundBodyFat(double) → double?`: `null` si no es finito; si no, `(x * 10).round() / 10`. Es el único punto de redondeo.
- Lectura R1 en Dart puro, en `core/engine`, sin Flutter: un tipo con tres estados (`sinMedida`, `repetirMedidas`, `valor(redondeado)`) que construye una función a partir de `double?`. Lo consumen pantalla, tarjeta, silueta, gráficas, `bodyZoneFor` y el motor de objetivos. `fatCategory` sigue aceptando el valor crudo y redondea por dentro, para no romper a quien ya la llama.
- Formateador único `formatBodyFatPct(double)` → `"25,0 %"` (coma y espacio de no separación), sin depender del idioma del sistema. *(Corrección)* Recibe cualquier valor y redondea por dentro con `roundBodyFat`.
- Sitio: exportar `roundBodyFat` desde `bodyComposition.ts`. `computeBodyComposition` devuelve un estado `ok | repetir`. La página muestra el mensaje con `role="status"` y formatea con 1 decimal fijo.
- *(Corrección, CA-11)* En `score_engine`, un solo helper decide el % que entra al motor: `BodyFatReading.from(stored)`; con `BodyFatRemeasure` se comporta como `null` en `_effectiveBodyFatPct`, en `isPartial` y en `_metabolicAgeFor`. Así las tres decisiones no pueden divergir. Con `BodyFatValue` se sigue usando el valor guardado (no el redondeado), para no mover el IMR de nadie con un % válido (no regresión 7).
- ~~*(Corrección, sitio, solo si se confirma)* … FFMI con el relleno 15/25 y edad metabólica estructural…~~ *(segunda corrección: reemplazado)*
- *(Segunda corrección)* En `score_engine`, un helper que devuelva la lectura R1 completa (`BodyFatReading`) en lugar de `double?`, para que "sin medir" (relleno, como hoy) y "repetir medidas" (solo ICE, sin edad) no se confundan. Un helper puro para la Estructura (`structureBlock(s1, s2?)`) compartido por `calculateIMR` y `calculateBaseline` evitaría que las dos copias diverjan; si se hace, va en un commit de reestructuración aparte, antes del cambio (regla 7 de la base senior).
- *(Segunda corrección)* En el sitio, `calculateSPEC705` con `bodyFat: number | null`; `computeImr` pasa `null` con `repetir`. La celda del panel, en una función pura pequeña (`metabolicAgeCell(bodyFatPct, metabolicAge)`) que se pueda probar sin montar el componente.

---

## Corrección tras auditoría (28-nov)

Las auditorías de 565704b, f2fc93e (app) y 7ba67a3 (sitio) encontraron dos bloqueantes. Carlos aprobó esta corrección el 28-nov; se aplica tal cual y no se reabre. Las secciones de arriba (reglas, alcance, CA, casos borde, fuera de alcance, pruebas, no regresión, archivos afectados y orden de commits) ya la incorporan, marcadas con *(corrección tras auditoría)*.

### 1. Bloqueante: el guardado del perfil rechazaba un % mayor de 70
`user_profile_mapper.dart:66-73` lanzaba `OutOfRange` con un % > 70. Con el tope de 60 eso no pasaba; sin él, un ≈ 72 % del check-in o un 75,65 % del onboarding (mujer, 155 cm, cintura 130, cadera 150, cuello 32, 100 kg) hacía fallar `saveProfile` en el onboarding, en la edición de datos básicos y en cualquier guardado del perfil (`profile_controller.dart:76, 147, 248`). La persona no podía terminar el onboarding ni guardar cambios.
**Corrección:** el mapper deja de rechazar % > 70 y sigue rechazando los negativos (R3, CA-6). El mapper entra en "Archivos afectados".

### 2. Bloqueante: el formateador no redondeaba
`formatBodyFatNumber` y `formatBodyFatPct` (`core/engine/body_fat_reading.dart`) recibían en varios lugares el valor guardado, no el redondeado: `resultados_detail_screen.dart:124`, `transformation_card.dart:192, 225`, `body_composition_metric.dart:125, 155`, `trend_comparison_card.dart:253` y `goal_for_chart_provider.dart:98`. Con 24,95 guardado se veía "24,9 %" ahí y "25,0 %" en Perfil.
**Corrección:** el formateador redondea por dentro con `roundBodyFat`, que da lo mismo si se aplica dos veces (R2, CA-1). Los promedios y diferencias se pueden seguir calculando sin redondear; calcular los cambios entre valores redondeados es de SPEC-311.

### 3. Pruebas dedicadas de CA-6 y CA-7
CA-6: el servicio del check-in guarda 72 sin redondear ni tope. CA-7: leer el perfil no reescribe el documento. Ver "Pruebas requeridas".

### 4. Nuevo criterio CA-11 (condición de Carlos)
Carlos lo pidió como "CA-10"; ya existía un CA-10 (el check-in rechaza no finitos), así que se numeró **CA-11** para no pisarlo. Cuando la lectura R1 da "repetir medidas", el IMR y la edad metabólica se calculan como si no hubiera % de grasa (aproximación estructural, IMR parcial). Esto saca de "Fuera de alcance" la parte de la antigua P6 que ahora cubre esta SPEC; el resto queda en SPEC-312.

Dónde entra el % al IMR en la app: `score_engine.dart` `_effectiveBodyFatPct` (`:283-288`), masa magra y FFMI (`:309-311`, `:489-491`), `isPartialBiometrics` (`:436-438`, `:514-516`), `_metabolicAgeFor` (`:643-656`) → `MetabolicFormulas.metabolicAge` (`metabolic_formulas.dart:85-98`). Ningún otro lugar de `lib/` llama a `metabolicAge`.

**Coherencia con el sitio (CLAUDE.md, regla 3).** Revisado en Web_Site/metamorfosis-web: **el motor IMR del sitio sí usa el % de grasa.**
- `src/lib/imr/engine.ts:223`: `computeImr` toma el % explícito o lo calcula con US Navy; nunca trabaja sin %.
- `:232` se lo pasa a `calculateSPEC705` (`src/utils/imr-engine.ts:37`), que calcula el FFMI con `weight * (1 - bodyFat / 100)`. Ese archivo sí está en uso (lo importa `engine.ts:13`), lo que responde la P6 de SPEC-312.
- `:250-256` se lo pasa a `metabolicAge` (`engine.ts:183-202`).
- Lo llaman `IMRQuiz.tsx:120-136` (con el % de US Navy redondeado a 2 decimales) y `api/calculate-imr.ts:58-66` (con el `bodyFat` que llegue, sin validar rango).
- El sitio no tiene camino "sin %" ni aproximación estructural de la edad metabólica: aplicar la regla allí es agregarlos.

Por eso la Parte B incluye la misma regla, ~~pendiente de confirmar por Carlos~~ *(confirmada el 28-nov; ver la segunda corrección)*.

> *(Segunda corrección)* La regla de este punto ("como si no hubiera %", con el relleno 15/25) **quedó reemplazada**. Vale la versión de CA-11 y R4 de la sección "Segunda corrección tras auditoría (28-nov)".

### 5. Decisiones del implementador que los auditores validaron
Se anotan para que no se discutan de nuevo. Letras de la auditoría.
- **(b)** El objetivo de peso usa `>=` solo con un % medido; sin %, `>` como hoy, por el relleno 25,0 de mujer sin cadera (CA-4, CA-5 y no regresión 2).
- **(c)** La masa magra y el peso meta del objetivo usan el % guardado con el tope 5–50 interno; la zona, la meta de grasa y la activación usan el redondeado (CA-5).
- **(d)** `BodyFatCalculator` devuelve 0,0 (sin dato) si la fórmula no da un valor finito.
- **(e)** `fatCategory` con un no finito devuelve `esencial` como último recurso, para no lanzar. Todos los llamadores pasan antes por `BodyFatReading`, así que no se ve.
- **(f)** La silueta con un % ≤ 0 no dibuja pin.

### 6. Orden de commits pendiente
4. App: `SPEC-310: corrección tras auditoría: …` (hecho: 6b1407d).
5. ~~Sitio: solo si Carlos confirma~~ *(segunda corrección: el orden vigente es el del plan técnico, pasos 5 a 9)*.

### Preguntas abiertas de la corrección (cada una con respuesta por defecto)
- **C1. Formateador con un no finito.** Con el redondeo por dentro, `roundBodyFat` devuelve null. → Por defecto: el formateador devuelve "—" y no lanza. Los llamadores siguen pasando antes por `BodyFatReading`, así que no debería verse.
- **C2. `hombre_mayor_60` en `metabolic_cases.json`.** Su `metabolicAge: 80` prueba la fórmula, no el motor. → Por defecto: no se toca en el commit 4. *(Segunda corrección)* Sigue sin tocarse su valor; el caso a nivel motor va en la sección nueva `structureCases`, idéntica en los dos repos.
- ~~**C3. Extensión al sitio**~~ *(segunda corrección: resuelta, Carlos la confirmó; commit 6 obligatorio)*.
- **C4. Aviso a quien ve cambiar su IMR** (usuarios con más de 60 guardado). → Por defecto: no, igual que con la categoría (SPEC-312, P3). *(Segunda corrección)* Vale también para la edad metabólica que pasa a "—".

---

## Segunda corrección tras auditoría (28-nov)

ciencia-coherencia rechazó la CA-11 de 6b1407d. Carlos aprobó esta segunda corrección el 28-nov; se aplica tal cual y no se reabre. Las secciones de arriba (decisiones de aprobación, reglas, alcance, CA, casos borde, fuera de alcance, restricciones, textos, casos compartidos, pruebas, no regresión, archivos afectados y plan) ya la incorporan, marcadas con *(segunda corrección)*.

### 1. Hallazgos que la motivan
- **Mejor resultado con peores medidas.** P72 (hombre 45 a, 95 kg, 150 cm, cintura 190): con 60,0 % → E 0,000, IMR de onboarding 0, FFMI 16,89, edad metabólica 80; con 60,05 % o más, NaN o ±∞ (relleno 15 %) → E 0,350, IMR de onboarding 18, FFMI 35,89 (sobre el límite natural ≈ 25, Kouri 1995), edad metabólica 58. El FFMI se guarda en `imr.current.ffmi` (`user_profile_mapper.dart:186`) y el panel del sitio muestra `imr.current` (`BioDashboard.tsx:409-412`).
- **El relleno 15/25 no tiene fuente.** `score_engine.dart:298` dice NHANES; NHANES con DXA da ≈ 28 % H / 40 % M. `IMR_BIBLIOGRAPHY.md:103` lo llama "Fallback seguro". La edad estructural es "provisional" (`IMR_BIBLIOGRAPHY.md` §12.5).
- **Seguridad (desde f2fc93e).** Con "repetir medidas", `goal_suggestion_engine.dart:139, 158, 180` usa el relleno 15 % y `goal_setup_screen.dart:115` muestra "Tu composición ya está en rango. El objetivo es mantener el peso…" a una persona con IMC 42 e ICE 1,27.
- `isPartialBiometrics` no se muestra ni se guarda, y `calculateLongitudinalIMR` (`score_engine.dart:619-640`) no lo propaga (`kEnableLongitudinalImr = false`). Queda en SPEC-312.

### 2. Decisión A de Carlos (app): nueva CA-11 / R4
Con "repetir medidas": (1) Estructura solo con el ICE, sin relleno ni FFMI; (2) edad metabólica no calculada: "—" con "Repite tus medidas"; (3) el objetivo de peso no dice "ya está en rango". El caso "sin medir" no cambia (SPEC-312).

**Cómo se pondera la Estructura solo-ICE** (lo pidió definir Carlos): `E = 0,65 × s1`, con la normalización y los umbrales que ya tiene el motor (`_kWhtrUpperThreshold` 0,60, `_kWhtrRange` 0,15, Browning 2010; `_kStructureWhtrWeight` 0,65, SPEC-70 §2.1–2.2). No hay valores nuevos. Alternativa descartada: renormalizar (`E = s1`), porque rompe el criterio de Carlos de "sin salto a mejor": en P50, con 61 % daría E 0,667 frente a 0,433 con 60,0 %. Con `0,65 × s1` el criterio se cumple para **cualquier** persona, porque la parte del FFMI con 60,0 % es siempre ≥ 0.

**Qué se guarda:** `imr.current.metabolicAge: null` y `imr.current.ffmi: null` (D1). **Lo ya guardado:** no se migra; se reemplaza en la siguiente escritura de `imr.current`, y el panel del sitio no lo muestra mientras la lectura R1 de `bio.bodyFatPct` sea `repetir`.

**Objetivo de peso:** de las dos salidas que dio Carlos ("se basa en IMC e ICE, o no propone meta hasta que haya medidas válidas"), por defecto se toma **no proponer meta**, con el estado del ICE (D2).

### 3. Decisión B de Carlos (sitio)
Misma regla en el motor IMR del sitio, con prueba del caso de 72 %. Se quita la marca "pendiente de confirmar". El commit del sitio (paso 6) es obligatorio y puede publicarse antes de la 1.0.2. Se agrega `structureCases` a `metabolic_cases.json`, idéntico en los dos repos.

### 4. Decisión C de Carlos (versión y orden)
Build 1.0.1+91 (664200e): existe, no se sube mientras el 90 esté en revisión; solo si Apple rechaza el 90. `release_ios.sh` no se corre desde la rama de la 1.0.2 hasta el final. Con las auditorías aprobadas: merge (no rebase) de `fix/apple-1-4-1-fuentes` en `spec-310-coherencia-grasa` y luego `chore(release): versión 1.0.2+92`. Queda en "Decisiones de aprobación" y en el plan (pasos 7 a 9).

### Preguntas abiertas de la segunda corrección (cada una con respuesta por defecto)
*Respuestas de Carlos (28-nov): D3 → corregir ya en SPEC-310; D2 → no proponer meta (valor por defecto). D1, D4, D5 y D6: valores por defecto.*

- **D1. `null` explícito o clave ausente** en `imr.current.metabolicAge` y `ffmi`. → Por defecto: **`null` explícito**. El mapa tiene siempre las mismas claves, `current?.metabolicAge ?? null` del panel lo lee igual, y se distingue de un documento viejo al que le falta la clave.
- **D2. Meta de peso por IMC e ICE** con "repetir medidas". → Por defecto: **no en esta SPEC**; no se propone meta hasta que haya una medida válida. Proponer un peso por IMC (p. ej. IMC 25) es una regla clínica nueva que necesita fuente y la decisión de Carlos; si la quiere, va en SPEC-312.
- **D3. Celdas "% Grasa" y "Masa magra" del panel del sitio** con "repetir medidas" (hoy muestran "72%" y "28%" junto a la nueva "—" de la edad). → Por defecto: **quedan en SPEC-312 (opción M-B)**, porque Carlos acotó la Parte B a la edad metabólica y el FFMI de `imr.current`. Si prefiere que el panel quede coherente ya en este commit, se aplican las mismas "—" y "Repite tus medidas" a esas dos celdas con la misma lectura R1.
- **D4. ADR por el cambio de contrato** (`imr.current.metabolicAge` y `ffmi` pueden ser `null`). → Por defecto: **sí**, un ADR corto en `docs/adr/` de la app dentro del commit 5 (regla 12 de la base senior: contrato compartido app–sitio), con la alternativa descartada (clave ausente) y la consecuencia negativa (todo lector nuevo debe tratar `null`).
- **D5. `engineVersion` / `ENGINE_VERSION`** (`spec-118-v1`, `engine.ts:276`, que etiqueta `imr.history`). → Por defecto: **no cambia**, porque con medidas válidas el motor da lo mismo; las entradas con "repetir medidas" se reconocen por `metabolicAge: null`.
- **D6. Objetivo de peso sin cintura** con "repetir medidas". → Por defecto: estado "Repite tus medidas" (no hay ICE para mostrar riesgo).
