# SPEC-312 — % de grasa mayor de 100, relleno sin fuente y lo que queda del IMR con medidas no confiables (app + sitio)

Estado: BORRADOR (28-nov-2026, actualizado tras la segunda corrección de SPEC-310) · pendiente de aprobación de Carlos · Versión: por definir

Relacionadas: SPEC-310 (quita el tope de 60 %, define "repetir medidas" y, desde la segunda corrección tras auditoría, **CA-11**: con "repetir medidas" la Estructura usa solo el ICE, la edad metabólica no se calcula y el objetivo de peso no propone meta, en la app y en el sitio), SPEC-306 (motor metabólico único), SPEC-92 (relleno poblacional cuando no hay % de grasa), SPEC-70 (pesos del bloque Estructura), SPEC-311.

## Qué cambió (28-nov)
- **Primera corrección de SPEC-310:** la salvaguarda "repetir medidas → IMR como si no hubiera %" pasó a SPEC-310. ciencia-coherencia la rechazó porque usaba el relleno 15/25 y daba un IMR mejor con peores medidas.
- **Segunda corrección de SPEC-310 (aprobada por Carlos):** con "repetir medidas", Estructura solo con el ICE (`0,65 × s1`), sin FFMI ni edad metabólica (`null`, "—"), y objetivo de peso sin meta. **Carlos confirmó la extensión al sitio**: va en SPEC-310 (commit 6). Por eso aquí ya no están el problema 1 anterior (motor IMR del sitio) ni las opciones S-A / S-B.
- **Pasa aquí, por decisión de Carlos:** el caso **"sin medir"** (sin % de grasa) **no cambia en SPEC-310** y sigue con el relleno 15/25, que no tiene fuente. Su revisión es de esta SPEC (problema 1).

Esta SPEC queda para el relleno del caso "sin medir", el % > 100 fuera del motor IMR y lo que CA-11 de SPEC-310 no cubre.

## Problema (lo que queda)
1. **Relleno 15 % H / 25 % M sin fuente en el caso "sin medir".**
   - Motor IMR de la app: `score_engine.dart:295-300` (`_effectiveBodyFatPct`) lo usa para la masa magra y el FFMI cuando no hay %. El comentario de `:298` dice "NHANES, adultos sedentarios", pero NHANES con DXA da ≈ 28 % H / 40 % M. `IMR_BIBLIOGRAPHY.md:103` lo llama "Fallback seguro", sin cita. Con 15 %, un hombre sin % recibe un FFMI alto y una Estructura mejor que con su % real (mismo efecto que rechazó la auditoría con "repetir medidas").
   - Edad metabólica sin %: aproximación estructural "provisional" (`IMR_BIBLIOGRAPHY.md` §12.5; `score_engine.dart:670-673`).
   - Objetivo de peso sin medir: `goal_suggestion_engine.dart:135-140` usa el mismo 15/25; una mujer sin cadera con ICE alto puede recibir "Tu composición ya está en rango. El objetivo es mantener el peso…" (`:180`, `goal_setup_screen.dart:115`). Con "repetir medidas" eso ya lo corrige SPEC-310; sin medir, no.
   - Objetivo de grasa sin medir: `goal_suggestion_engine.dart:217` (15/25 con tope 5–50).
2. **`isPartialBiometrics`** se calcula pero no se muestra ni se guarda en `imr.current`, y `calculateLongitudinalIMR` (`score_engine.dart:619-640`) no lo propaga (sin efecto visible mientras `kEnableLongitudinalImr = false`).
3. **Masa magra negativa guardada y mostrada** con un % > 100 (posible desde el check-in, que acepta cintura de 40 a 200 y cadera de 50 a 200: `biometric_checkin_sheet.dart:373`, `:409`; una mujer de 150 cm con cintura y cadera de 200 y cuello 30 da ≈ 114 %; la auditoría usó 150 % como caso de prueba):
   - App, espejo canónico: `user_profile_mapper.dart:119-121` escribe `bio.leanMassPct = 100 − %` en Firestore (−14 con 114 %). También escribe `bio.bodyFatPct` crudo.
   - Sitio: `src/lib/legacy/elenaAppAdapter.ts:153-155` calcula lo mismo al leer el documento de la app; `IMRQuiz.tsx:152-153` lo escribe desde el quiz.
   - Sitio, panel de la persona: `src/components/BioDashboard.tsx:397-408` muestra `Math.round(bodyFatPct)%` y `Math.round(leanMassPct)%` sin la lectura R1: "114%" y "-14%". También "72%" y "28%" junto a la edad metabólica, que desde SPEC-310 ya muestra "—" y "Repite tus medidas" (SPEC-310, pregunta D3).
   - App, historial: `progress/domain/biometric_checkin.dart:131-133` (`leanMass`) da kg negativos. Las gráficas no lo dibujan (`body_composition_metric.dart:80` filtra con `isBodyFatPlottable`); falta confirmar si algún otro lugar lo usa (p. ej. `progress_notifier.dart:90`).
4. **El API del sitio acepta cualquier %.** `src/pages/api/calculate-imr.ts:66` pasa `data.bodyFat` sin validar rango. Desde SPEC-310, un % > 60 da "repetir medidas" en el motor; un % finito ≤ 0 sigue entrando al cálculo (el sitio no tiene estado "sin medir").
5. **Panel interno.** `src/components/admin/AnaliticaIMR.tsx:100-108` recalcula el IMR con `userRecord.body_fat` crudo. Solo lo ve el equipo. Si usa `computeImr`, ya hereda la regla de SPEC-310; si recalcula por su cuenta, no.

## Decisiones de Carlos
1. (28-nov) El tema del IMR con medidas no confiables se trata aparte de la primera versión de SPEC-310, para la app y el sitio.
2. (28-nov) La salvaguarda con "repetir medidas" va en SPEC-310, CA-11 (segunda corrección), en la app y en el sitio.
3. (28-nov) El caso "sin medir" no cambia en SPEC-310: sigue con el relleno 15/25, y el relleno sin fuente se revisa en esta SPEC.

Nada más está decidido. Las opciones de abajo son para que Carlos elija.

## Propósito
Que ningún número derivado del % de grasa (masa magra, FFMI, IMR, edad metabólica, meta de peso) salga imposible, se apoye en un valor sin fuente o contradiga el mensaje de repetir medidas, en la app ni en el sitio, y que los dos den lo mismo con las mismas medidas.

## Opciones a decidir
**Relleno sin medir (problema 1):**
- **R-A. Misma regla que "repetir medidas"** (SPEC-310, CA-11): sin %, Estructura `0,65 × s1`, sin FFMI ni edad metabólica, objetivo de peso sin meta. Sin valores nuevos; el IMR de quien no tiene % baja o se queda igual, nunca sube.
- **R-B. Relleno con fuente:** cambiar 15/25 por valores con cita (p. ej. medianas NHANES DXA ≈ 28/40, por confirmar con la fuente exacta). Cambia el IMR de todos los usuarios sin %.
- **R-C. Sin cambio**, corrigiendo solo el comentario de `score_engine.dart:298` y la bibliografía para que no citen NHANES.

**`isPartialBiometrics` (problema 2):**
- **I-A. Sin cambio.**
- **I-B. Guardarlo en `imr.current` y propagarlo en el longitudinal**, sin mostrarlo.
- **I-C. I-B y además mostrar** una línea "Calculado sin todas tus medidas" donde se ve el IMR.

**Masa magra y % mostrados fuera del motor (problema 3):**
- **M-A. Sin cambio.** Se sigue guardando y mostrando lo que da la resta.
- **M-B. Aplicar R1 a lo derivado.** Con "repetir medidas", el espejo canónico escribe `leanMassPct: null` (el `bodyFatPct` crudo se sigue guardando, R3 de SPEC-310); el sitio, al leer, hace lo mismo; el panel del sitio muestra "—" y "Repite tus medidas" en grasa y masa magra.
- **M-C. Solo piso en cero.** `leanMassPct` y `leanMass` nunca bajan de 0; se sigue mostrando el % crudo.

**Entradas del check-in (origen del % > 100):**
- **E-A. Sin cambio.** Los rangos de cintura y cadera siguen en 40–200 y 50–200; la app pide repetir medidas después de guardar.
- **E-B. Avisar antes de guardar.** Si con las medidas escritas el % calculado da "repetir medidas", el sheet muestra "Revisemos tus medidas" y deja corregir o guardar igual.
- **E-C. Ajustar los rangos** de cintura y cadera a valores que no lleven a un % > 100.

## Criterios de aceptación (comunes; se completan al elegir)
- Con un % guardado de 120, ningún valor de masa magra guardado o mostrado es negativo, en ninguno de los dos repos (salvo M-A).
- Con +∞, −∞ o NaN guardados, nada de lo de esta SPEC lanza excepción en ninguno de los dos repos.
- Sin % (sin medir), con R-A o R-B: el IMR y el bloque de Estructura no son mayores que con el % real que esa persona tendría con 60,0 (R-A) o se calculan con el valor citado (R-B), y el comentario del código y la bibliografía citan la fuente real.
- Sin %, el objetivo de peso no dice "ya está en rango" a una persona con ICE ≥ 0,60 (salvo R-C).
- Con un % válido (≤ 60,0 redondeado), nada cambia: los casos compartidos actuales (`cases`, `fatCategoryCases`, `structureCases`) siguen iguales.

## Casos borde
- **Usuarios existentes con 60,0 guardado** (tope de antes): válido según R1; nada cambia.
- **Usuarios con más de 60 guardado:** ya cubiertos por SPEC-310 (CA-11). Con M-B, su `leanMassPct` pasa a null en el siguiente guardado del perfil; los documentos no se migran (P3).
- **Usuarios sin %** (mujer sin cadera, perfiles sin cuello o cintura): con R-A o R-B su IMR y su edad metabólica cambian al actualizar; ver P9 (aviso).
- **IMR semanales ya guardados** (`weekly_imr_snapshot_service.dart`, `imr_persistence_provider.dart`): ver P4.
- **Cambio de cuenta:** el cálculo usa el usuario actual; sin estado que sobreviva al cierre de sesión (SPEC-308).
- **Sin red:** el cálculo es local con los datos en caché; mismas reglas. El espejo canónico se escribe al sincronizar, como hoy.
- **Zona horaria / varios ciclos el mismo día:** no aplica; la regla de una medición por semana del check-in no cambia.
- **Mujer sin cadera:** sin % de grasa, como hoy (con R-A, Estructura solo con el ICE).

## Fuera de alcance
- La fórmula US Navy, los cortes ACE y el tope de 60 de la lectura R1 (SPEC-310).
- El IMR, la edad metabólica y el objetivo de peso con "repetir medidas", en la app y en el sitio (SPEC-310, CA-11).
- El formato del %, los cambios, el ICE y el relleno del check-in (SPEC-311).
- Recalcular IMR históricos o migrar documentos, salvo lo que se decida en P3 y P4.
- Rediseñar el motor IMR (pesos de bloques, FFMI por edad).
- Proponer una meta de peso por IMC (SPEC-310, pregunta D2), salvo que Carlos la pida aquí.

## Restricciones
- **Coherencia con el sitio (CLAUDE.md, regla 3):** el cambio va en los dos repos con los mismos casos; si cambia el contrato compartido (`bio.leanMassPct`, `imr.current`), se registra un ADR en `docs/adr/`.
- **Datos de salud (Ley 1581):** ni medidas ni % ni IMR van a registros, Crashlytics ni Analytics. Una medida no confiable no es un error; el API no la registra como fallo.
- **Fuentes:** todo valor de relleno o umbral que se agregue lleva cita verificable en el código y en `IMR_BIBLIOGRAPHY.md`.
- **Legibilidad 55+ y texto:** si se muestra un mensaje, usa el texto de SPEC-310 ("Repite tus medidas" / "Revisemos tus medidas"), español neutro sin voseo, sin gris pequeño (SPEC-309).

## Archivos implicados (inventario inicial)
App:
- `lib/src/core/engine/score_engine.dart:288-300` (`_effectiveBodyFatPct`, comentario de `:298`), `:447-450` y `:524-528` (`isPartial`), `:619-640` (longitudinal), `:670-673` (edad estructural)
- `lib/src/features/goals/application/goal_suggestion_engine.dart:135-140, 215-217` (relleno sin medir)
- `lib/src/shared/data/mappers/user_profile_mapper.dart:118-121` (espejo canónico) y `:173-211` (`imrToCanonicalMap`, si I-B)
- `lib/src/features/progress/domain/biometric_checkin.dart:131-133` y quien use `leanMass` (`progress_notifier.dart:90`, por confirmar)
- `lib/src/features/progress/presentation/biometric_checkin_sheet.dart:373, 409` (si E-B o E-C)
- `lib/src/core/engine/weekly_imr_snapshot_service.dart`, `imr_persistence_provider.dart` (si se decide algo en P4)
- `IMR_BIBLIOGRAPHY.md:103` y §12.5

Sitio (Web_Site/metamorfosis-web):
- `src/components/BioDashboard.tsx:397-408` (celdas "% Grasa" y "Masa magra")
- `src/lib/legacy/elenaAppAdapter.ts:153-155`
- `src/components/IMRQuiz.tsx:110-153`
- `src/pages/api/calculate-imr.ts:58-66`
- `src/components/admin/AnaliticaIMR.tsx:100-108` (P6)
- `src/lib/imr/fixtures/metabolic_cases.json`, `src/lib/imr/sharedFixtures.test.ts`, `src/lib/imr/engine.test.ts`

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. Masa magra y % mostrados (M-A, M-B o M-C).** → Por defecto: **M-B**, porque aplica la misma lectura R1 que ya usan las pantallas y no guarda un número imposible.
- **P2. Entradas del check-in (E-A, E-B o E-C).** → Por defecto: **E-A** en esta SPEC (la app ya pide repetir medidas); E-B queda como mejora si Carlos la quiere.
- **P3. ¿Se reescriben `leanMassPct` negativos ya guardados?** → Por defecto: no; se corrigen solos en el siguiente guardado del perfil (R3 de SPEC-310: no se migra nada).
- **P4. IMR semanales ya guardados** con un % > 60 o calculados con el relleno: → Por defecto: no se recalculan ni se migran; solo cambian los cálculos nuevos.
- **P5. `hombre_mayor_60` en `metabolic_cases.json`.** → Por defecto: se queda con `metabolicAge: 80`, porque prueba la fórmula; el motor ya se prueba en `structureCases` (SPEC-310).
- **P6. Panel interno `AnaliticaIMR.tsx`:** → Por defecto: que use `computeImr` (y con eso la regla de SPEC-310); si no es posible, queda como deuda anotada (solo lo ve el equipo).
- ~~**P7. Motor IMR del sitio (S-A o S-B)**~~ Respondida: Carlos confirmó la extensión; va en SPEC-310 (commit 6).
- **P8. Versión:** → Por defecto: la siguiente después de la 1.0.2.
- **P9. Relleno sin medir (R-A, R-B o R-C).** → Por defecto: **R-A**, porque no agrega valores nuevos sin fuente, usa la misma regla que ya aprobó Carlos para "repetir medidas" y nunca sube el IMR de nadie. Va con aviso a quien vea cambiar su IMR: por defecto **no**, igual que en SPEC-310 (C4).
- **P10. `isPartialBiometrics` (I-A, I-B o I-C).** → Por defecto: **I-B** (guardar y propagar, sin texto nuevo), para que el sitio y el longitudinal puedan distinguir un IMR parcial cuando se active `kEnableLongitudinalImr`.
- **P11. API con % finito ≤ 0** (`calculate-imr.ts`). → Por defecto: se trata como "sin medir" (se ignora el `bodyFat` y se calcula con US Navy), igual que la app con un valor ≤ 0.
- ~~P6 anterior: ¿`src/utils/imr-engine.ts` sigue en uso?~~ Respondida: sí, lo importa `src/lib/imr/engine.ts:13` (`calculateSPEC705`).
