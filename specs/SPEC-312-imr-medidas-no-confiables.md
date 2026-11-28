# SPEC-312 — IMR y edad metabólica con medidas no confiables (app + sitio)

Estado: BORRADOR (28-nov-2026) · pendiente de aprobación de Carlos · Versión: por definir

Relacionadas: SPEC-310 (quita el tope de 60 % y define "repetir medidas"; dejó este tema fuera de alcance, antes P6), SPEC-306 (motor metabólico único y edad metabólica del sitio), SPEC-92 (relleno poblacional cuando no hay % de grasa), SPEC-311.

## Problema
1. **La pantalla pide repetir medidas, pero el IMR usa la cifra.** Hasta la 1.0.1 la app limitaba el % de grasa a 60 antes de guardarlo. SPEC-310 (versión 1.0.2) quita ese tope: un hombre de 150 cm, cintura 190 y cuello 30 guarda ≈ 72 %. La pantalla de composición corporal muestra "Revisemos tus medidas", pero el IMR y la edad metabólica siguen calculándose con 72:
   - Edad metabólica: `score_engine.dart:643-656` (`_metabolicAgeFor`) llama a `MetabolicFormulas.metabolicAge` (`metabolic_formulas.dart:85-98`) con el valor guardado si es `> 0`. Con 72 el resultado llega al tope de 80 años.
   - Bloque de Estructura del IMR: `score_engine.dart:283-288` (`_effectiveBodyFatPct`) y `:309-311`, `:489-490` calculan masa magra y FFMI con el valor guardado. Con 72 la masa magra queda en el 28 % del peso y el bloque cae.
   - Resultado: la persona ve una edad metabólica y un IMR muy malos que salen de una medida que la misma app le dice que no es confiable.
2. **El sitio ya lo hace hoy.** El quiz (`Web_Site/metamorfosis-web/src/components/IMRQuiz.tsx:110-136`) calcula la grasa con US Navy sin tope, la redondea a 2 decimales y se la pasa a `computeImr` (`src/lib/imr/engine.ts:209-256`), que la usa en el motor SPEC-70.5 (`:226-241`) y en `metabolicAge` (`:183-202`). Lo guarda en `bio.bodyFatPct` y `leanMassPct: 100 - bodyFat` (`IMRQuiz.tsx:152-153`). La app lo lee después.
   - También pasan grasa al motor `src/pages/api/calculate-imr.ts:58-66` y existe un motor anterior en `src/utils/imr-engine.ts` (por confirmar si sigue en uso).
3. **Riesgo de cierre con +∞.** En Dart, `(age + offset).round()` lanza `UnsupportedError` si `offset` es infinito. NaN guardado no llega ahí (`bf > 0` es falso con NaN y se usa la vía estructural), pero un +∞ guardado sí. Hoy no se conoce ninguna vía que guarde +∞ (JSON no lo admite), pero Firestore sí acepta el valor.
4. **Caso compartido afectado.** SPEC-310 agrega `hombre_mayor_60` a `metabolic_cases.json` con una edad metabólica calculada con el valor crudo. Si esta SPEC cambia la regla, ese valor esperado cambia en los dos repos.

## Decisiones de Carlos (28-nov)
1. El tema queda fuera de SPEC-310 y se trata en esta SPEC, para la app y el sitio.

Nada más está decidido. Las opciones de abajo son para que Carlos elija.

## Propósito
Que el IMR y la edad metabólica no se calculen con un % de grasa que Elena considera no confiable, y que la app y el sitio den el mismo resultado con las mismas medidas.

## Opciones a decidir
- **A. Sin cambio.** El IMR y la edad metabólica usan el valor guardado, como hoy. Coherente con el sitio, pero contradice el mensaje de repetir medidas.
- **B. Tratar la medida no confiable como "sin % de grasa".** Si la lectura R1 de SPEC-310 da "repetir medidas", el IMR usa el mismo camino que hoy cuando no hay % (relleno poblacional de SPEC-92 y aviso de IMR parcial) y la edad metabólica usa la aproximación estructural. El sitio hace lo mismo en `computeImr`.
- **C. No mostrar IMR ni edad metabólica** mientras la medida no sea confiable; en su lugar, el mismo mensaje "Repite tus medidas".
- **D. Limitar a 60 solo para el IMR** (volver al comportamiento de la 1.0.1 dentro del motor), sin tocar lo que se guarda ni lo que se ve.

## Criterios de aceptación (comunes a cualquier opción salvo A; se completan al elegir)
- Con +∞, −∞ o NaN guardados, el cálculo del IMR y de la edad metabólica no lanza excepción en ninguno de los dos repos.
- Con las mismas medidas (150 cm, cintura 190, cuello 30, hombre), la app y el sitio dan el mismo IMR y la misma edad metabólica (o los dos no los muestran).
- Con un % válido (≤ 60,0 redondeado), el IMR y la edad metabólica no cambian: los 8 casos compartidos actuales y los de SPEC-310 (salvo `hombre_mayor_60`) siguen iguales.
- El caso `hombre_mayor_60` de `metabolic_cases.json` se actualiza igual en los dos repos según la opción elegida.

## Casos borde
- **Usuarios existentes con 60,0 guardado** (tope de antes): es válido según R1; su IMR no cambia.
- **Usuarios con más de 60 guardado por el sitio:** con B, C o D su IMR y edad metabólica cambian al abrir la 1.0.x que incluya esta SPEC. Ver P3.
- **IMR semanales ya guardados** (`weekly_imr_snapshot_service.dart`, `imr_persistence_provider.dart`): ver P4.
- **Cambio de cuenta:** el cálculo usa el usuario actual; sin estado que sobreviva al cierre de sesión (SPEC-308).
- **Sin red:** el cálculo es local con los datos en caché; mismas reglas.
- **Zona horaria / varios ciclos el mismo día:** el bloque de Estructura no depende de la hora; los bloques de ayuno y circadiano no cambian con esta SPEC.
- **Mujer sin cadera:** sin % de grasa, como hoy.

## Fuera de alcance
- La fórmula US Navy, los cortes ACE y el tope de 60 de la lectura R1 (SPEC-310).
- El formato del % y los cambios (SPEC-311).
- Recalcular IMR históricos, salvo lo que se decida en P4.
- Rediseñar el motor IMR (pesos de bloques, FFMI por edad).

## Restricciones
- **Coherencia con el sitio (CLAUDE.md, regla 3):** el cambio va en los dos repos con el mismo caso compartido; el contrato del motor es compartido, así que si cambia el resultado se registra un ADR en `docs/adr/`.
- **Datos de salud (Ley 1581):** ni medidas ni % ni IMR van a registros, Crashlytics ni Analytics. Una medida no confiable no es un error.
- **Legibilidad 55+ y texto:** si la opción elegida muestra un mensaje, usa el texto de SPEC-310 ("Repite tus medidas"), español neutro sin voseo.

## Archivos implicados (inventario inicial)
App:
- `lib/src/core/engine/score_engine.dart:283-288, 309-311, 433-438, 489-490, 510-516, 643-656`
- `lib/src/core/engine/metabolic_formulas.dart:85-98` (`metabolicAge`)
- `lib/src/core/engine/weekly_imr_snapshot_service.dart`, `imr_persistence_provider.dart` (si se decide algo en P4)
- `test/fixtures/metabolic_cases.json` y pruebas del motor (`onboarding_baseline_imr_test.dart`, `daily_score_provider_test.dart`)

Sitio (Web_Site/metamorfosis-web):
- `src/lib/imr/engine.ts:183-202, 209-256`
- `src/components/IMRQuiz.tsx:110-153`
- `src/pages/api/calculate-imr.ts:58-66`
- `src/utils/imr-engine.ts` (confirmar si sigue en uso)
- `src/lib/imr/fixtures/metabolic_cases.json`, `src/lib/imr/sharedFixtures.test.ts`, `src/lib/imr/engine.test.ts`

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. ¿Qué opción (A, B, C o D)?** → Por defecto: **B**, porque reutiliza el camino que ya existe para "sin % de grasa" en los dos repos y no muestra una cifra que contradiga el mensaje de repetir medidas.
- **P2. En el sitio, ¿qué ve la persona en el resultado del quiz** si la medida no es confiable? → Por defecto: el IMR con el aviso de "parcial" y, junto al % de grasa, el mensaje de SPEC-310 "Revisemos tus medidas".
- **P3. ¿Se avisa a quien ve cambiar su IMR o edad metabólica** por esta regla? → Por defecto: no, igual que en SPEC-310 con la categoría.
- **P4. IMR semanales ya guardados** con un % > 60: → Por defecto: no se recalculan ni se migran; solo cambian los cálculos nuevos.
- **P5. ¿Qué guarda el quiz del sitio** en `bio.bodyFatPct` y `leanMassPct` cuando la medida no es confiable? → Por defecto: lo mismo que hoy (sin tope, sin migración), coherente con R3 de SPEC-310.
- **P6. ¿`src/utils/imr-engine.ts` sigue en uso?** → Por defecto: si no lo usa ninguna página, queda fuera y se anota como deuda.
- **P7. Versión:** → Por defecto: la siguiente después de la 1.0.2, salvo que Carlos la quiera junto con SPEC-310 para no publicar el periodo en que la pantalla pide repetir y el IMR usa 72.
