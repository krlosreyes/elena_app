# SPEC-310 — Coherencia del % de grasa corporal (app + sitio)

Estado: APROBADA (28-nov-2026) por Carlos · Corrección tras auditoría aprobada por Carlos (28-nov-2026), ver la sección al final · Versión: 1.0.2

Relacionadas: SPEC-306 (motor metabólico único; el commit 537674a metió el redondeo en `fatCategory` y ya fue revertido en b51b080), SPEC-308 (cambio de cuenta), SPEC-309 (legibilidad 55+), SPEC-311 (1 decimal en todos los lugares, cambios entre valores redondeados, ICE y relleno del check-in), SPEC-312 (lo que queda del IMR con medidas no confiables: % > 100 y lo no cubierto por CA-11).

Implementación: 565704b y f2fc93e (app), 7ba67a3 (sitio). Pendiente: la corrección tras auditoría (commits 4 y, si aplica, 5 del plan técnico).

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
- **IMR y edad metabólica con un % > 60 o no finito** (antes P6): se aprobó fuera de alcance, pero **la corrección tras auditoría (28-nov) mete en esta SPEC la salvaguarda mínima**: con la lectura "repetir medidas", el IMR y la edad metabólica se calculan como si no hubiera % (CA-11). Lo que queda (el % > 100 fuera del motor IMR de la app y lo que CA-11 no cubra) sigue en **SPEC-312**.
- **Extensión de CA-11 al sitio:** **pendiente de confirmar por Carlos: extensión al sitio por regla 3.** El motor IMR del sitio sí usa el % de grasa (ver "Corrección tras auditoría", punto 4). Hasta que Carlos confirme, el commit 5 del plan no se hace.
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
- **R4. IMR y edad metabólica** *(corrección tras auditoría, CA-11)*. Si la lectura R1 es "repetir medidas", el IMR y la edad metabólica se calculan igual que cuando no hay % de grasa: relleno poblacional de SPEC-92 para la masa magra y el FFMI, IMR marcado como parcial y edad metabólica por la aproximación estructural. Con una lectura válida o "sin medir", nada cambia.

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
- *(Corrección tras auditoría)* IMR y edad metabólica sin % cuando la lectura es "repetir medidas" (R4, CA-11).

### Parte B — Sitio (repo Web_Site, commit con prefijo `SPEC-310:`)
- La calculadora `/calculadora-grasa-corporal` aplica R1: por encima de 60,0 % o con un valor no finito muestra el mensaje de repetir medidas en lugar de la cifra y la categoría. El ICE se sigue mostrando, porque no depende de la grasa.
- El número de grasa se muestra siempre con 1 decimal y coma: "25,0 %".
- `sharedFixtures.test.ts` redondea antes de `fatCategory` y prueba los casos nuevos, incluida la sección `fatCategoryCases`.
- `src/lib/imr/fixtures/metabolic_cases.json` queda idéntico al de la app.
- *(Corrección tras auditoría; **pendiente de confirmar por Carlos: extensión al sitio por regla 3**)* El motor IMR del sitio aplica la misma regla R4: si la lectura de la grasa da "repetir medidas", el IMR y la edad metabólica se calculan como en la app sin % (mismo relleno poblacional para el FFMI y misma aproximación estructural para la edad metabólica). Afecta `computeImr` y a quienes lo llaman (`IMRQuiz.tsx`, `api/calculate-imr.ts`). Hoy el sitio no tiene un camino "sin %": `computeImr` siempre usa un % (explícito o US Navy), así que este punto agrega ese camino. Si Carlos no lo confirma, el sitio queda como hoy y la diferencia app–sitio con medidas no confiables pasa a SPEC-312.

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
- *Objetivos de peso y de ejercicio:* se calculan como hoy cuando no hay % de grasa.
- *Otros lugares que muestran el % (Perfil "Grasa", Biométricos, Progreso, Análisis):* muestran "—".
- El mismo comportamiento se ve con NaN, +∞ y −∞.

**CA-5. Objetivos coherentes con la categoría.** El motor de objetivos clasifica, elige la meta y decide si activar con el valor redondeado. El tope de 5–50 solo se usa por dentro para la meta de peso y la masa magra; nunca para el % que se ve ni para la categoría.
- Hombre 24,96 → estado "Obesidad", meta 20 %, se activa. El texto menciona Obesidad.
- Hombre 17,96 → estado "Promedio", meta 17 %, se activa. El texto no dice que ya está en zona ni que solo hay que mantener. El objetivo de peso lo marca fuera del rango óptimo: el objetivo de peso compara con `>=` 18 (hombre) y `>=` 25 (mujer) sobre el valor redondeado, igual que el de grasa.
- Hombre 18,0 exacto → grasa "Promedio" y peso fuera del rango óptimo (los dos de acuerdo).
- Hombre 17,94 → "Fitness", mantener, no se activa.
- Mujer 31,96 → "Obesidad", meta 28 %. Mujer 24,96 → "Promedio", meta 24 %.
- *(Decisión del implementador validada en auditoría, b)* El objetivo de peso compara con `>=` solo cuando hay un % medido (lectura válida). Sin % (sin medir o repetir medidas) compara con `>` como hoy, porque en ese caso usa el relleno 25,0 de mujer sin cadera y con `>=` una mujer sin cadera quedaría siempre fuera de rango (CA-4 y no regresión 2).
- *(Decisión del implementador validada en auditoría, c)* La masa magra y el peso meta del objetivo usan el % **guardado** con el tope 5–50 interno; la zona, la meta de grasa y la activación usan el **redondeado**.
- Ejercicio: hombre 24,95 recibe el protocolo de zona Alto; hombre 17,95, el de zona Promedio; mujer 31,95, el de zona Alto. El plan semanal (`bodyZoneFor`) da la misma zona en esos casos.
- El % actual que se ve en la tarjeta de objetivo y en su texto sale del valor redondeado real, sin el tope de 50: hombre 55,0 guardado → la tarjeta muestra 55, no 50. Se conserva el formato entero de hoy; el paso a 1 decimal es SPEC-311.

**CA-6. Sin tope de 60.** Un hombre de 150 cm, cintura 190 y cuello 30 (medidas que el sitio acepta) da ≈ 72 % por US Navy. Al registrarlo en el check-in se guarda ese valor, no 60, y la app aplica CA-4.
- *(Corrección tras auditoría)* El servicio del check-in (`BiometricHistoryService.updateFromCheckInSheet`) recibe 72,01 y lo pasa al repositorio tal cual: ni redondeado ni con tope. Prueba dedicada con un repositorio falso que captura lo escrito.
- *(Corrección tras auditoría)* **El guardado del perfil no falla con un % alto.** `UserProfileMapper.toMap` (y por tanto `saveProfile`) guarda sin error un perfil con 72 % (check-in) y con 75,65 % (onboarding: mujer, 155 cm, cintura 130, cadera 150, cuello 32, 100 kg). Lo mismo vale para el onboarding, la edición de datos básicos y cualquier otro guardado del perfil (`profile_controller.dart:76`, `:147`, `:248`; `onboarding_controller.dart:60`). Un % negativo sigue rechazado con el mismo error de hoy (`OutOfRange`).

**CA-7. Sin migración ni escritura redondeada.** Ninguna escritura a Firestore guarda el valor redondeado. Ninguna lectura reescribe el documento. Un valor de 2 decimales guardado por el quiz del sitio (p. ej. 24,95) se muestra según CA-1 sin tocar el documento.
- *(Corrección tras auditoría)* Prueba dedicada: leer un perfil con 24,95 y con 72,01 (y pintar las pantallas de CA-1) no llama a ningún método de escritura del repositorio de perfil ni del de biometría; el documento falso queda igual byte a byte.

**CA-8. Casos compartidos idénticos.** `test/fixtures/metabolic_cases.json` (app) y `src/lib/imr/fixtures/metabolic_cases.json` (sitio) son idénticos byte a byte (`diff` vacío). Las dos suites prueban todos los casos, `cases` y `fatCategoryCases`, y pasan en verde.

**CA-9. Sitio.**
- 178 cm / cuello 40 / cintura 99,2, hombre → la calculadora muestra "25,0 %" y la categoría Obesidad.
- Un resultado con decimal cero se muestra con el decimal: "25,0 %", nunca "25".
- 150 / 190 / 30, hombre → muestra el mensaje de repetir medidas, sin número ni categoría de grasa. El ICE se muestra y el consejo se basa solo en el ICE.
- `computeBodyComposition` con un resultado no finito no lanza excepción y devuelve el estado de repetir medidas.
- `sharedFixtures.test.ts` redondea antes de `fatCategory`.

**CA-10. Campo manual de % en el check-in.** Si la persona escribe o pega un valor no finito ("NaN", "Infinity", "-Infinity"), el campo muestra el mensaje actual "Valor fuera de rango" y no se guarda nada. El rango aceptado (3–60) no cambia. Prueba de widget o de validador con esos tres textos y con 3, 60, 2,9 y 60,1 (estos dos últimos, rechazados como hoy).

**CA-11. IMR y edad metabólica con "repetir medidas"** *(corrección tras auditoría; condición de Carlos, que la llamó "CA-10"; se numera CA-11 para no pisar el CA-10 existente)*. Cuando la lectura R1 da "repetir medidas" (redondeado > 60,0 o no finito), el IMR y la edad metabólica se calculan como si no hubiera % de grasa (R4):
- La masa magra y el FFMI del bloque de Estructura usan el relleno poblacional de hoy (15 % hombre, 25 % mujer). Nunca sale una masa magra negativa.
- El IMR queda marcado como parcial (`isPartialBiometrics: true`), igual que sin %.
- La edad metabólica usa la aproximación estructural, no `MetabolicFormulas.metabolicAge`.
- Aplica en el IMR diario (`calculateIMR`), en el de onboarding (`calculateBaseline`) y en el longitudinal, que parte del diario.
- Prueba: un perfil con 72 % y otro con 150 % dan el mismo IMR, el mismo FFMI y la misma edad metabólica que el mismo perfil sin %, con masa magra ≥ 0 e IMR parcial. Lo mismo con NaN, +∞ y −∞, sin excepción (hoy `metabolicAge` con +∞ lanza `UnsupportedError`; con esta regla ya no se llega a llamarla con un no finito).
- Con 60,0 y 60,04 (lectura válida) el IMR y la edad metabólica no cambian respecto de hoy: usan el valor guardado. Con 0, negativo o sin valor, como hoy.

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
- *(Corrección tras auditoría)* **Onboarding con medidas extremas:** mujer 155 cm, cintura 130, cadera 150, cuello 32, 100 kg da 75,65 %. Antes del arreglo el guardado fallaba (tope de 70 en el mapper) y la persona no podía terminar el onboarding. Ahora se guarda, la app pide repetir medidas (CA-4) y el IMR de onboarding sale parcial (CA-11).
- *(Corrección tras auditoría)* **Edición de datos básicos con un % alto ya guardado:** cualquier guardado del perfil (nombre, protocolo, etc.) vuelve a escribir el % existente; con el tope de 70 fallaba aunque la persona no tocara sus medidas. Ahora no falla.
- *(Corrección tras auditoría)* **% guardado mayor de 100** (posible desde el check-in, con cintura y cadera de hasta 200): el IMR de la app ya no da masa magra negativa (CA-11). El `leanMassPct` negativo del espejo canónico y la masa magra del historial siguen en SPEC-312.
- *(Corrección tras auditoría)* **Usuarios existentes con más de 60 guardado:** su IMR y su edad metabólica cambian al abrir la 1.0.2 (pasan a parcial y estructural). No reciben aviso, igual que con la categoría. Los IMR semanales ya guardados no se recalculan (decisión 2).
- *(Corrección tras auditoría)* **App y sitio con la misma medida no confiable:** mientras Carlos no confirme la extensión al sitio, el quiz del sitio calcula el IMR con el % crudo y la app, sin %: pueden dar IMR y edad metabólica distintos para la misma persona.

## Fuera de alcance
- Migrar, recalcular o reescribir datos guardados (decisión 2).
- La fórmula US Navy (incluido su piso de 2 % y que deje pasar NaN) y los cortes ACE.
- Revisar qué hacer con valores entre 0 y 2 % junto con el sitio: otra SPEC.
- La etiqueta "Por mejorar" de la tarjeta de Perfil.
- **Pasar a 1 decimal los lugares que hoy muestran el % sin decimales** (Perfil "Grasa", Progreso, texto y tarjeta del objetivo, relleno del campo en el check-in): **SPEC-311**.
- **Calcular los cambios ("−1,2 %") entre los valores redondeados que se ven:** **SPEC-311**. En esta SPEC los cambios se siguen calculando como hoy; solo excluyen los puntos de CA-2 y usan coma si ya muestran decimal.
- ~~El IMR y la edad metabólica con un % > 60 o no finito~~: *(corrección tras auditoría)* la salvaguarda mínima sale de "Fuera de alcance" y entra en esta SPEC (R4, CA-11). Sigue fuera, en **SPEC-312**: el % > 100 fuera del motor IMR de la app (`leanMassPct` negativo en el espejo canónico, masa magra del historial, panel del sitio), los límites de cintura y cadera del check-in y, si Carlos no confirma la extensión, el motor IMR del sitio.
- Las zonas propias de `body_composition_trend_chart.dart:482-497` ("Saludable ✓ / Por mejorar / Riesgo", con cortes que no son los ACE). Es otra incoherencia y va en otra SPEC.
- Los valores de relleno del motor de objetivos cuando no hay % (15/25 y 20/28), que contradicen la decisión 4 de SPEC-306. Van en otra SPEC.
- La detección de sexo distinta entre pantallas (`toUpperCase() == 'M'` en la tarjeta y la pantalla; 'masculino'/'male'/'m' en objetivos y plan).
- El quiz del sitio (`IMRQuiz.tsx`) y lo que escribe; el export interno `api/admin/leads.ts:79` (`toFixed(1)`, mismo efecto de 24,95 → "24.9", pero solo lo ve el equipo).
- Avisar a las personas cuya categoría cambie.

## Restricciones
- **Legibilidad 55+ (SPEC-309):** el texto del bloque "Revisemos tus medidas" va con el mismo estilo de `_MissingMeasures`: título de 20 pt en blanco, cuerpo de 16 pt en `AppColors.textSecondary` y botón de alto mínimo, no fijo. La línea corta "Repite tus medidas" usa el estilo de la etiqueta de categoría de cada lugar, nunca con opacidad < 0,7. Respeta Dynamic Type.
- **Coherencia con el sitio:** misma regla (R1), mismo texto del mensaje y mismos casos compartidos. Si cambia la regla en un repo, cambia en el otro (CLAUDE.md, regla 3). *(Corrección tras auditoría)* R4 cambia el cálculo del IMR y de la edad metabólica, que el sitio también hace: su extensión al sitio está **pendiente de confirmar por Carlos** (ver "Decisiones de aprobación").
- **Datos de salud (Ley 1581):** ni el % de grasa ni las medidas van a registros, Crashlytics ni Analytics. Un valor fuera de rango es un caso esperado: no se reporta como error ni como fallo.
- **Texto:** español neutro, sin voseo, cercano y no clínico.

## Texto: "repetir medidas"
App, pantalla de composición corporal:
- Título: **Revisemos tus medidas**
- Cuerpo (hombre): *Con estas medidas el cálculo no da un resultado confiable, así que no te mostramos una cifra. Suele pasar cuando la cinta quedó floja o apretada, o cuando un número se escribió mal. Mide otra vez tu cintura y tu cuello y regístralos de nuevo.*
- Cuerpo (mujer): *Con estas medidas el cálculo no da un resultado confiable, así que no te mostramos una cifra. Suele pasar cuando la cinta quedó floja o apretada, o cuando un número se escribió mal. Mide otra vez tu cintura, tu cuello y tu cadera y regístralos de nuevo.*
- Botón: **Registrar mis medidas**

App, línea corta (tarjeta de Perfil, silueta, objetivo de grasa): **Repite tus medidas**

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
- *(Corrección tras auditoría)* CA-11 en `score_engine` (`calculateIMR` y `calculateBaseline`): 72 %, 150 %, NaN, +∞ y −∞ → mismo resultado que sin %, `ffmi` ≥ 0, `isPartialBiometrics: true`, sin excepción. 60,0 y 60,04 → igual que hoy.
- *(Corrección tras auditoría)* Pruebas de las decisiones validadas (b)–(f) de la sección de corrección, si alguna aún no tiene la suya.

Sitio (`npm test`, `npm run build`):
- `sharedFixtures.test.ts`: redondea antes de `fatCategory`, prueba `cases` (incluido `remeasure`) y `fatCategoryCases`.
- `bodyComposition.test.ts`: 178/40/99,2 → 25 y `obesidad`, con texto "25,0"; 150/190/30 → repetir medidas; resultado no finito → repetir medidas sin excepción.
- *(Solo si Carlos confirma la extensión al sitio)* `engine.test.ts`: `computeImr` con 150/190/30 hombre (≈ 72 %) y con `bodyFatPct` 150 da el mismo IMR, FFMI y edad metabólica que la app sin % para las mismas medidas; con un % válido, igual que hoy.

## Protocolo de no regresión
Lo que funciona hoy y cómo se protege. Las pruebas de caracterización van **antes** de cambiar el comportamiento, en su propio commit (ver "Orden de implementación"):
1. **Los 8 casos compartidos actuales** siguen en verde en los dos repos, sin cambiar sus valores esperados.
2. **Las sugerencias de objetivos de los 8 casos** (estado, meta, activar sí/no y texto) se fijan con una prueba de caracterización antes del cambio y no cambian después: ninguno está a menos de 0,05 de un corte, y el texto del objetivo conserva su número entero (SPEC-311 lo cambia después).
3. **Sin medidas / mujer sin cadera:** "Aún no tenemos tus medidas", "Sin medir" y "Falta cadera" se fijan con prueba de widget antes del cambio y quedan iguales.
4. **Valores lejos de los cortes** (19,21 H Promedio, 31,89 M Promedio, 12,05 H Atletas): misma categoría y mismo color. En los lugares con decimal solo pasan de "19.2%" a "19,2 %"; los lugares sin decimal quedan iguales.
5. **"Por mejorar" en la tarjeta de Perfil** para Obesidad: se fija con prueba antes del cambio.
6. **ICE:** valor, categoría y colores sin cambios en tarjeta, pantalla y sitio (incluida la prueba "la categoría del ICE usa el valor exacto").
7. **IMR y edad metabólica:** las pruebas actuales (`onboarding_baseline_imr_test.dart`, `daily_score_provider_test.dart` y los casos compartidos) siguen en verde sin tocar los valores esperados. *(Corrección tras auditoría)* Antes de CA-11 se fija con caracterización el IMR, el FFMI, la edad metabólica y `isPartialBiometrics` de un perfil con % válido lejos del 60 (p. ej. 19,21 H), de uno con 60,0 y de uno sin %; después de CA-11 los tres quedan iguales.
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

Sitio (Web_Site/metamorfosis-web):
- `src/lib/calculators/bodyComposition.ts` y `bodyComposition.test.ts`.
- `src/pages/calculadora-grasa-corporal.astro:92-93, 235-246`.
- `src/lib/imr/fixtures/metabolic_cases.json` y `src/lib/imr/sharedFixtures.test.ts`.

Sitio, solo si Carlos confirma la extensión de CA-11 (commit 5):
- `src/lib/imr/engine.ts:209-273` (`computeImr`: hoy siempre usa un % explícito o US Navy en `:223`, se lo pasa al motor SPEC-70.5 en `:232` y a `metabolicAge` en `:250-256`). Se agrega el camino "sin %" con la lectura de `bodyComposition.ts`.
- `src/utils/imr-engine.ts:37` (`calculateSPEC705`: FFMI con `weight * (1 - bodyFat / 100)`, sí está en uso: lo importa `engine.ts:13`).
- `src/components/IMRQuiz.tsx:110-136` y `src/pages/api/calculate-imr.ts:58-66` (llaman a `computeImr` con el %).
- `src/lib/imr/engine.test.ts`.

---

## Plan técnico (orden de implementación obligatorio; el diseño interno es orientativo)

**Orden obligatorio de commits** (cada uno con todo en verde antes del siguiente):
1. App: `SPEC-310: pruebas de caracterización`. Solo pruebas que fijan el comportamiento de hoy (no regresión 2, 3, 5 y 8), como 8e66379 en SPEC-308. Sin cambios de código de producción.
2. App: `SPEC-310: redondeo único, repetir medidas sobre 60 % y coma decimal`. El cambio completo de la Parte A, con los casos compartidos nuevos y el golden regenerado.
3. Web_Site: `SPEC-310: redondeo único, repetir medidas sobre 60 % y 1 decimal`. La Parte B, con el mismo `metabolic_cases.json` (byte a byte).

Los commits 1–3 ya están hechos (565704b, f2fc93e y 7ba67a3). **Pendientes, tras la auditoría:**

4. App: `SPEC-310: corrección tras auditoría: guardado sin tope de 70, formato redondeado e IMR sin % al repetir medidas`. Primero la caracterización de la no regresión 7 (corrección), luego el cambio. Incluye las pruebas dedicadas de CA-6, CA-7 y CA-11. No toca `metabolic_cases.json` (ver C2).
5. Web_Site: `SPEC-310: IMR y edad metabólica sin % al repetir medidas`. **Solo si Carlos confirma la extensión al sitio** (punto 4 de la corrección). Si no la confirma, no se hace y el tema pasa a SPEC-312.

**Diseño orientativo (no es requisito):**
- `MetabolicFormulas.roundBodyFat(double) → double?`: `null` si no es finito; si no, `(x * 10).round() / 10`. Es el único punto de redondeo.
- Lectura R1 en Dart puro, en `core/engine`, sin Flutter: un tipo con tres estados (`sinMedida`, `repetirMedidas`, `valor(redondeado)`) que construye una función a partir de `double?`. Lo consumen pantalla, tarjeta, silueta, gráficas, `bodyZoneFor` y el motor de objetivos. `fatCategory` sigue aceptando el valor crudo y redondea por dentro, para no romper a quien ya la llama.
- Formateador único `formatBodyFatPct(double)` → `"25,0 %"` (coma y espacio de no separación), sin depender del idioma del sistema. *(Corrección)* Recibe cualquier valor y redondea por dentro con `roundBodyFat`.
- Sitio: exportar `roundBodyFat` desde `bodyComposition.ts`. `computeBodyComposition` devuelve un estado `ok | repetir`. La página muestra el mensaje con `role="status"` y formatea con 1 decimal fijo.
- *(Corrección, CA-11)* En `score_engine`, un solo helper decide el % que entra al motor: `BodyFatReading.from(stored)`; con `BodyFatRemeasure` se comporta como `null` en `_effectiveBodyFatPct`, en `isPartial` y en `_metabolicAgeFor`. Así las tres decisiones no pueden divergir. Con `BodyFatValue` se sigue usando el valor guardado (no el redondeado), para no mover el IMR de nadie con un % válido (no regresión 7).
- *(Corrección, sitio, solo si se confirma)* En `computeImr`, la misma lectura de `bodyComposition.ts`; con `repetir`, FFMI con el relleno 15/25 y edad metabólica estructural, portadas de la app con el mismo caso de prueba en los dos repos.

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

Por eso la Parte B incluye la misma regla, **pendiente de confirmar por Carlos: extensión al sitio por regla 3**. Mientras tanto, con una medida no confiable la app y el sitio dan IMR y edad metabólica distintos (casos borde).

### 5. Decisiones del implementador que los auditores validaron
Se anotan para que no se discutan de nuevo. Letras de la auditoría.
- **(b)** El objetivo de peso usa `>=` solo con un % medido; sin %, `>` como hoy, por el relleno 25,0 de mujer sin cadera (CA-4, CA-5 y no regresión 2).
- **(c)** La masa magra y el peso meta del objetivo usan el % guardado con el tope 5–50 interno; la zona, la meta de grasa y la activación usan el redondeado (CA-5).
- **(d)** `BodyFatCalculator` devuelve 0,0 (sin dato) si la fórmula no da un valor finito.
- **(e)** `fatCategory` con un no finito devuelve `esencial` como último recurso, para no lanzar. Todos los llamadores pasan antes por `BodyFatReading`, así que no se ve.
- **(f)** La silueta con un % ≤ 0 no dibuja pin.

### 6. Orden de commits pendiente
4. App: `SPEC-310: corrección tras auditoría: …`.
5. Sitio: `SPEC-310: …`, solo si Carlos confirma la extensión del punto 4. Detalle en el plan técnico.

### Preguntas abiertas de la corrección (cada una con respuesta por defecto)
- **C1. Formateador con un no finito.** Con el redondeo por dentro, `roundBodyFat` devuelve null. → Por defecto: el formateador devuelve "—" y no lanza. Los llamadores siguen pasando antes por `BodyFatReading`, así que no debería verse.
- **C2. `hombre_mayor_60` en `metabolic_cases.json`.** Su `metabolicAge: 80` prueba la fórmula, no el motor. → Por defecto: no se toca en el commit 4 (el archivo sigue idéntico en los dos repos sin commit del sitio). CA-11 se prueba en `score_engine_test.dart`. Si Carlos confirma la extensión al sitio, tampoco se cambia; el caso de motor va en las pruebas de cada repo con las mismas medidas y el mismo valor esperado.
- **C3. Extensión al sitio** (pendiente de confirmar). → Por defecto, si Carlos no responde: no se hace el commit 5 en la 1.0.2 y la diferencia app–sitio pasa a SPEC-312.
- **C4. Aviso a quien ve cambiar su IMR** (usuarios con más de 60 guardado). → Por defecto: no, igual que con la categoría (SPEC-312, P3).
