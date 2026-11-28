# SPEC-311 — Mismo número en todas partes: % de grasa con 1 decimal, cambios, ICE y relleno del check-in (app + sitio)

Estado: BORRADOR (28-nov-2026) · pendiente de aprobación de Carlos · Versión: por definir (después de SPEC-310, que va en la 1.0.2; el punto prioritario, ver P4)

Nombre de archivo: se conserva `SPEC-311-grasa-un-decimal-y-cambios.md` para no romper referencias. Si Carlos quiere que el nombre refleje el contenido, propuesta: `SPEC-311-mismo-numero-grasa-ice-checkin.md` (`git mv`, en el commit de aprobación).

Relacionadas: SPEC-310 (redondeo único, R1, R2 y R3; de ahí salen esta SPEC: antes P3 y la segunda parte de P8), SPEC-309 (legibilidad 55+), SPEC-312.

## Problema
Con SPEC-310 la pantalla de composición corporal, la tarjeta de Perfil y la silueta muestran "25,0 %", pero otros lugares siguen mostrando el % sin decimales, sacado del mismo valor redondeado:
1. Perfil, fila "Grasa": `auth/presentation/profile_screen.dart:460` (`toStringAsFixed(0)`). Con 24,95 guardado se ve "25 %" en Perfil y "25,0 %" en la tarjeta; con 24,45 se ve "24 %" o "25 %" según cómo redondee Dart, frente a "24,5 %".
2. Progreso: `progress/presentation/widgets/biometric_evolution_section.dart:104` ("25%") y `:208` ("25% grasa").
3. Objetivo de grasa: el texto `goal_suggestion_engine.dart:186` ("Estás en zona Obesidad (25%)") y el valor actual de la tarjeta `goals/presentation/goal_setup_screen.dart:333` (`_fmt` con `toStringAsFixed(0)`, que se usa tanto para el valor actual como para la meta).
4. **PRIORITARIO — el relleno del check-in escribe un entero en Firestore.** `progress/presentation/biometric_checkin_sheet.dart:79` rellena el campo manual de % con el valor redondeado **a entero** (`roundedOrNull` → `toStringAsFixed(0)`). Al guardar, ese texto es el valor que se escribe cuando el % no se puede recalcular con las medidas (`:136-170`: sin cintura escrita, sin cuello, o mujer sin cadera, que da 0). Así, 24,95 guardado pasa a 25 en `users/{uid}` y en `biometric_history` sin que la persona toque el campo. Esto choca con **R3 de SPEC-310** ("nunca se escribe redondeado") y ya pasa en la 1.0.2.
   - Relacionado: la cintura, el cuello y la cadera también se rellenan en entero (`:81`, `:84`, y la cadera más abajo), y el % se recalcula con esa cintura redondeada (99,2 → "99"). Ver P6.
5. **Los cambios no cuadran con los números que se ven.** `analysis/presentation/widgets/body_composition_trend_chart.dart:228` resta los valores crudos (`last.value - first.value`). Ejemplo: primero 26,24 ("26,2 %"), último 24,96 ("25,0 %"): la resta cruda da −1,28 y se muestra "−1,3", pero la persona ve que bajó 1,2. Lo mismo puede pasar en `transformation_card.dart:190, 216` y en los textos de `analysis/application/transformation_narrator.dart:94`.
6. **ICE: el número y la categoría se contradicen, en los dos repos.** Se muestra con 2 decimales y se clasifica con el valor exacto:
   - Sitio: `src/lib/calculators/bodyComposition.ts:139` redondea a 2 decimales para mostrar y `:140` clasifica con el valor sin redondear (`whtrCategory(rawWhtr)`); la página lo pinta en `calculadora-grasa-corporal.astro:257`.
   - App: `profile/presentation/widgets/body_composition_card.dart:33-46` (`whtrColor` y `whtrLabel` con el valor exacto), usado en la tarjeta (`:162`, `:249`, `:329-334`) y en la pantalla de composición corporal (`body_composition_screen.dart:264`, `:662`, `:700`).
   - Ejemplo: cintura 88,5 y estatura 178 → 0,4972. Se ve "0,50" junto a "Saludable (0,40–0,49)".
7. **Texto gris pequeño en el aviso del sitio.** El cuerpo del mensaje "Revisemos tus medidas" de SPEC-310 usa `text-sm text-gray-300` (`calculadora-grasa-corporal.astro:100`). Choca con la legibilidad 55+ (SPEC-309). Las líneas `:109` y `:111` usan el mismo estilo (ver P7).

## Decisiones de Carlos (28-nov)
1. Los lugares que hoy muestran el % de grasa sin decimales pasan a 1 decimal, con el mismo número de la pantalla de composición corporal (antes P3 de SPEC-310; se aceptó el valor por defecto y se movió aquí).
2. Los cambios ("−1,2 %") se calculan entre los dos valores redondeados que se ven (antes P8 de SPEC-310, segunda parte).

Los puntos 4 (relleno del check-in), 6 (ICE) y 7 (texto gris del sitio) se agregaron después de la auditoría de SPEC-310. No tienen decisión de Carlos todavía: van con respuesta por defecto en "Preguntas abiertas".

## Propósito
Que la persona vea el mismo número de grasa y de ICE, con el mismo formato, en todos los lugares de la app y del sitio; que la categoría del ICE corresponda al número que se ve; que el cambio que se le muestra sea la resta de los dos números que tiene delante; y que abrir y guardar el check-in sin tocar nada no cambie lo que está guardado.

## Reglas
- **R1 y R2 de SPEC-310 se aplican a todos los lugares de esta SPEC.** El número sale del valor redondeado a 1 decimal y se escribe "25,0 %" (coma, 1 decimal, espacio de no separación antes del "%").
- **Metas de grasa:** siguen en enteros, como pide el selector de paso 1, con el formato "20 %" (decisión 1, valor por defecto aceptado de la antigua P3).
- **Cambio:** cambio = redondeado(último) − redondeado(primero), que da un número exacto de décimas. Se escribe con coma y 1 decimal.
- **Guardado:** no cambia nada de lo que se guarda (R3 de SPEC-310). En particular, guardar el check-in sin tocar el campo de % no escribe un valor redondeado (P1).
- **ICE (propuesta, P5):** se redondea a 2 decimales y se clasifica **ese** valor, en los dos repos. 0,4972 → "0,50" y "Riesgo aumentado".

## Alcance
### App (commits con prefijo `SPEC-311:`)
- **Prioritario:** relleno del campo manual de % del check-in sin escritura redondeada (P1, P4).
- Perfil "Grasa", Progreso (resumen y lista), texto y tarjeta del objetivo de grasa (valor actual), relleno del campo manual del check-in: 1 decimal con R2.
- Cambios de % de grasa en la gráfica de composición corporal, la tarjeta de transformación y los textos del narrador: calculados entre valores redondeados.
- ICE: número y categoría del mismo valor redondeado a 2 decimales (P5).

### Sitio (repo Web_Site, commit con prefijo `SPEC-311:`)
- ICE: número y categoría del mismo valor redondeado a 2 decimales (P5).
- Texto del aviso "Revisemos tus medidas" legible para 55+ (P7).

## Criterios de aceptación
**CA-1. Mismo número en todas partes.** Con 24,95 guardado (hombre), Perfil "Grasa", Progreso (resumen y lista), el texto del objetivo y el valor actual de la tarjeta de objetivo muestran "25,0 %" ("25,0 % grasa" en la lista de Progreso), igual que la pantalla de composición corporal. Con 24,45 guardado, todos muestran "24,5 %". Con 19,21, todos "19,2 %".

**CA-2. Metas en entero.** La meta sugerida y el selector de meta de grasa muestran "20 %", "17 %", "28 %", "24 %" (sin decimal, con espacio).

**CA-3. Relleno del check-in (prioritario).**
- Con 24,95 guardado, el campo manual aparece con "25,0".
- Si la persona guarda sin tocar el campo y el % no se recalcula con las medidas (p. ej. mujer sin cadera), lo que se escribe en `users/{uid}` y en `biometric_history` es 24,95, no 25 ni 25,0 (P1). Prueba de widget con un repositorio falso que captura lo escrito.
- Si la persona cambia el campo (p. ej. a "24,0"), se guarda 24,0.
- Con "repetir medidas" o sin %, el campo aparece vacío, como en SPEC-310.

**CA-4. Cambios entre valores redondeados.** Primero 26,24 y último 24,96 → la gráfica muestra un cambio de "−1,2" (en la unidad de hoy, ver P2). Primero 24,96 y último 25,04 → los dos se ven "25,0 %" y el cambio se muestra como "sin cambio" (el mismo estado de hoy para cambio cero). Primero 18,04 y último 17,96 → "18,0 %" y "18,0 %", sin cambio.

**CA-5. Puntos fuera de rango.** Los puntos que SPEC-310 excluye (no finitos o > 60,0) tampoco cuentan como primero ni último para el cambio.

**CA-6. Formato fijo.** Con el iPhone en inglés se ve igual. Con el texto del sistema al máximo, el número y el "%" no se separan.

**CA-7. ICE coherente (si se acepta P5).** Cintura 88,5 y estatura 178 (0,4972): la app (tarjeta y pantalla de composición corporal) y la calculadora del sitio muestran "0,50" y "Riesgo aumentado", con el color de esa categoría. Cintura 88,9 / 178 (0,4994) → "0,50" y "Riesgo aumentado". Cintura 88,8 / 178 (0,4989) → "0,50" y "Riesgo aumentado". Cintura 87,9 / 178 (0,4938) → "0,49" y "Saludable". Cortes exactos (0,40; 0,50; 0,60) caen en la categoría superior, como hoy. Mismos casos en `metabolic_cases.json` de los dos repos (P5).

**CA-8. Aviso del sitio legible (si se acepta P7).** El cuerpo de "Revisemos tus medidas" en la calculadora no usa `text-sm` ni `text-gray-300`: usa al menos el tamaño y el color del texto de cuerpo principal de la página (definido por SPEC-309).

## Casos borde
- **Un solo punto válido en la serie:** no hay cambio que mostrar; se comporta como hoy con un solo punto.
- **Primero y último iguales al redondear:** "sin cambio", aunque los crudos difieran (CA-4).
- **Valor guardado por el sitio con 2 decimales** (24,95): se muestra "25,0 %" en todas partes.
- **Usuarios existentes:** solo cambia cómo se ve; no se reescribe ningún documento.
- **Usuarios que ya guardaron un entero por el relleno** (1.0.2 sin el punto prioritario): no se migra; su valor entero se muestra tal cual ("25,0 %").
- **Mujer sin cadera en el check-in:** es el caso más común en que se escribe el valor del campo manual (el recálculo da 0). Debe cumplir CA-3.
- **Persona que borra el campo de % y guarda:** como hoy (no se envía %, y si se puede recalcular, se recalcula).
- **ICE en un corte al redondear:** 0,4955 → "0,50" Riesgo aumentado; 0,4944 → "0,49" Saludable. (Los valores que caen justo en ,xx5 dependen de la representación binaria; las pruebas usan valores a más de 0,0004 del medio.)
- **ICE en el motor IMR** (bloque Estructura, `score_engine.dart`) y en el motor de objetivos (`goal_suggestion_engine.dart:162-164, 394`): ver P8.
- **Cambio de cuenta / sin red:** sin efecto nuevo; los números salen del usuario actual y de la caché de Firestore, como en SPEC-310. El relleno del check-in se toma del usuario actual al abrir el sheet.
- **Zona horaria / varios ciclos el mismo día:** no aplica al número. El orden de los puntos para elegir primero y último no cambia. La regla de una medición por semana del check-in no cambia.
- **Texto grande:** las filas de Perfil y Progreso con "25,0 %" no se cortan.

## Fuera de alcance
- Las reglas R1/R2, el estado "repetir medidas" y el tope de 60: SPEC-310.
- Cambios de peso, cintura y otras métricas (solo % de grasa).
- El sitio, salvo el ICE y el texto del aviso: la calculadora no muestra cambios.
- Las zonas propias de `body_composition_trend_chart.dart:482-497` (otra SPEC).
- El IMR y la edad metabólica: SPEC-310 (CA-11) y SPEC-312.
- Migrar valores enteros que ya haya escrito el relleno del check-in.

## Restricciones
- **Legibilidad 55+ (SPEC-309):** ningún texto nuevo gris pequeño; se conservan los tamaños actuales de cada lugar; se corrige el gris pequeño del aviso del sitio (P7).
- **Coherencia con el sitio (CLAUDE.md, regla 3):** mismo formato de número que la calculadora ("25,0 %"); mismo redondeo y clasificación del ICE en los dos repos, con casos compartidos.
- **Datos de salud (Ley 1581):** ni el %, ni el ICE, ni los cambios van a registros, Crashlytics ni Analytics.
- **Texto:** español neutro, sin voseo, cercano y no clínico.

## Pruebas requeridas
- **Prioritario:** prueba de widget del check-in (CA-3) con repositorio falso: 24,95 guardado, mujer sin cadera, guardar sin tocar → se escribe 24,95; cambiar a "24,0" → se escribe 24,0.
- Pruebas de widget de Perfil, Progreso y tarjeta de objetivo con 24,95, 24,45 y 19,21 (CA-1); metas en entero (CA-2).
- Prueba del motor de objetivos: el texto dice "(25,0 %)" con 24,95 H.
- Prueba de la función de cambio (dominio puro) con los tres pares de CA-4 y con puntos excluidos (CA-5).
- Caracterización antes del cambio de los cambios actuales con series lejos de los cortes: deben quedar iguales en valor.
- ICE (si P5): `metabolic_formulas_test.dart` y `bodyComposition.test.ts` con los casos de CA-7, leídos del archivo compartido en los dos repos. Se reemplaza la prueba de SPEC-310 "la categoría del ICE usa el valor exacto" (no regresión 6 de SPEC-310), que fija justo el comportamiento que esta SPEC cambia.
- Sitio: `npm test` y `npm run build` en verde.

## Protocolo de no regresión
1. Todas las pruebas de SPEC-310 siguen en verde, salvo la del ICE con valor exacto, que se reemplaza (ver arriba) en su propio commit y con la razón en el mensaje.
2. Las metas de los 8 casos compartidos no cambian (solo el formato del número actual en el texto).
3. Los cambios de series cuyos crudos y redondeados dan la misma resta quedan iguales.
4. ICE lejos de los cortes (p. ej. 0,485 de `mujer_sin_cadera`, 0,557 de `hombre_corte_obesidad`): mismo número, misma categoría y mismo color.
5. Check-in con medidas completas (el % se recalcula): guarda lo mismo que hoy.
6. Los 5 goldens quedan idénticos, salvo que alguno pinte uno de estos lugares (la implementación lo confirma; si cambia, se revisa la imagen en el mismo commit).
7. `dart format`, `flutter analyze` y `flutter test` en verde (app); `npm test` y `npm run build` en verde (sitio).

## Archivos afectados (inventario; la implementación confirma con búsqueda)
App:
- **Prioritario:** `lib/src/features/progress/presentation/biometric_checkin_sheet.dart:68-90` (relleno), `:136-170` (qué se guarda).
- `lib/src/features/auth/presentation/profile_screen.dart:460`
- `lib/src/features/progress/presentation/widgets/biometric_evolution_section.dart:104, 208`
- `lib/src/features/goals/application/goal_suggestion_engine.dart:186` (y `:162-164`, `:394` si se acepta P8)
- `lib/src/features/goals/presentation/goal_setup_screen.dart:328-344` (separar formato del valor actual y de la meta)
- `lib/src/features/analysis/presentation/widgets/body_composition_trend_chart.dart:228-330`
- `lib/src/features/analysis/presentation/widgets/transformation_card.dart:190, 216`
- `lib/src/features/analysis/application/transformation_narrator.dart:94`
- ICE: `lib/src/core/engine/metabolic_formulas.dart:109-120` (`whtr`, `whtrCategory`), `lib/src/features/profile/presentation/widgets/body_composition_card.dart:33-46, 162, 249, 329-334`, `lib/src/features/profile/presentation/body_composition_screen.dart:264, 662, 700`.
- `test/fixtures/metabolic_cases.json` (casos de ICE, si P5).

Sitio (Web_Site/metamorfosis-web):
- `src/lib/calculators/bodyComposition.ts:139-140` y `bodyComposition.test.ts`.
- `src/pages/calculadora-grasa-corporal.astro:100` (y `:109`, `:111` si P7 los incluye), `:257`.
- `src/lib/imr/fixtures/metabolic_cases.json` y `src/lib/imr/sharedFixtures.test.ts` (si P5).

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. Relleno del check-in (prioritario):** si la persona guarda sin tocar el campo relleno con "25,0", ¿se guarda 25,0 o se conserva el 24,95 original? → Por defecto: si el texto no cambió, se conserva el valor original (no se escribe redondeado, R3 de SPEC-310).
- **P2. Unidad del cambio:** hoy se escribe con "%". Estrictamente son puntos porcentuales. → Por defecto: se mantiene el texto de hoy, con coma ("−1,2 %"); cambiar a "puntos" sería otra SPEC.
- **P3. Textos del narrador** que comparan cambios con umbrales (p. ej. "bajaste más de 1 %"): → Por defecto: comparan el cambio entre redondeados, igual que lo que se ve.
- **P4. Versión.** → Por defecto: **el punto prioritario (relleno del check-in, CA-3) va en la 1.0.2**, en un commit `SPEC-311:` propio después de los de SPEC-310, porque sin él la 1.0.2 escribe enteros en Firestore y contradice R3. El resto de la SPEC va en la versión siguiente.
- **P5. ICE.** → Por defecto: redondear a 2 decimales y clasificar ese valor, en los dos repos, con casos de ICE en `metabolic_cases.json` (sección nueva o casos en `cases`, idénticos en los dos repos).
- **P6. Relleno de cintura, cuello y cadera en entero** en el check-in (99,2 → "99"; el % se recalcula con 99). → Por defecto: se rellenan con 1 decimal y coma, como el peso, en el mismo commit prioritario. Si Carlos prefiere no tocarlo, queda anotado como deuda.
- **P7. Texto gris pequeño del sitio.** → Por defecto: el cuerpo del aviso (`:100`) usa el estilo de texto de cuerpo de SPEC-309; `:109` (consejo) y `:111` (invitación a la app) se corrigen en el mismo commit, porque tienen el mismo problema en la misma tarjeta.
- **P8. ICE en motores.** ¿El motor de objetivos (estado "Riesgo alto/aumentado", riesgo visceral) clasifica también con el ICE redondeado? → Por defecto: sí, para que el estado del objetivo coincida con la tarjeta. El bloque de Estructura del IMR usa el ICE como número continuo y no cambia.
