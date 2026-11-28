# SPEC-312 — % de grasa mayor de 100 y lo que queda del IMR con medidas no confiables (app + sitio)

Estado: BORRADOR (28-nov-2026, actualizado tras la corrección de SPEC-310) · pendiente de aprobación de Carlos · Versión: por definir

Relacionadas: SPEC-310 (quita el tope de 60 %, define "repetir medidas" y, desde la corrección tras auditoría, **CA-11**: con "repetir medidas" el IMR y la edad metabólica de la app se calculan sin %), SPEC-306 (motor metabólico único), SPEC-92 (relleno poblacional cuando no hay % de grasa), SPEC-311.

## Qué cambió (28-nov)
La salvaguarda mínima que esta SPEC proponía como opción B ya va en **SPEC-310, CA-11** (1.0.2): si la lectura R1 da "repetir medidas" (redondeado > 60,0 o no finito), el IMR y la edad metabólica de la app usan el camino sin % (relleno poblacional, IMR parcial, edad metabólica estructural). Eso cubre en la app el motor IMR con 72 %, con más de 100 % y con NaN o infinito, y quita el riesgo de cierre de `metabolicAge` con +∞.

La extensión de esa regla al motor IMR del sitio está **pendiente de confirmar por Carlos** en SPEC-310. Si la confirma, va en el commit 5 de SPEC-310; si no, entra aquí (punto 1 del problema).

Esta SPEC queda para el **% > 100** fuera del motor IMR de la app y para lo que CA-11 no cubre.

## Problema (lo que queda)
1. **Motor IMR del sitio** (solo si Carlos no confirma la extensión en SPEC-310). `src/lib/imr/engine.ts:223` usa siempre un % (explícito o US Navy), se lo pasa a `calculateSPEC705` (`src/utils/imr-engine.ts:37`, FFMI con `weight * (1 - bodyFat / 100)`) y a `metabolicAge` (`engine.ts:250-256`). Con 72 % la edad metabólica llega al tope de 80; con más de 100 % el FFMI sale negativo (el bloque queda en 0 por el `clamp`, sin cierre). La app y el sitio dan IMR distintos para la misma persona.
2. **Masa magra negativa guardada y mostrada** con un % > 100 (posible desde el check-in, que acepta cintura de 40 a 200 y cadera de 50 a 200: `biometric_checkin_sheet.dart:373`, `:409`; una mujer de 150 cm con cintura y cadera de 200 y cuello 30 da ≈ 114 %; la auditoría usó 150 % como caso de prueba):
   - App, espejo canónico: `user_profile_mapper.dart:119-121` escribe `bio.leanMassPct = 100 − %` en Firestore (−14 con 114 %). También escribe `bio.bodyFatPct` crudo.
   - Sitio: `src/lib/legacy/elenaAppAdapter.ts:153-155` calcula lo mismo al leer el documento de la app; `IMRQuiz.tsx:152-153` lo escribe desde el quiz.
   - Sitio, panel de la persona: `src/components/BioDashboard.tsx:397-406` muestra `Math.round(bodyFatPct)%` y `Math.round(leanMassPct)%` sin la lectura R1: "114%" y "-14%". También muestra "72%" con una medida que la app y la calculadora piden repetir.
   - App, historial: `progress/domain/biometric_checkin.dart:131-133` (`leanMass`) da kg negativos. Las gráficas no lo dibujan (`body_composition_metric.dart:80` filtra con `isBodyFatPlottable`); falta confirmar si algún otro lugar lo usa (p. ej. `progress_notifier.dart:90`).
3. **El API del sitio acepta cualquier %.** `src/pages/api/calculate-imr.ts:66` pasa `data.bodyFat` sin validar rango (solo valida que los campos obligatorios sean finitos).
4. **Panel interno.** `src/components/admin/AnaliticaIMR.tsx:100-108` recalcula el IMR con `userRecord.body_fat` crudo. Solo lo ve el equipo.
5. **Caso compartido.** `hombre_mayor_60` en `metabolic_cases.json` prueba la fórmula `metabolicAge` con 72 (resultado 80). Ver P5.

## Decisiones de Carlos
1. (28-nov) El tema del IMR con medidas no confiables se trata aparte de la primera versión de SPEC-310, para la app y el sitio.
2. (28-nov) La salvaguarda mínima en la app (repetir medidas → IMR y edad metabólica sin %) se movió a SPEC-310, CA-11. Su extensión al sitio está pendiente de confirmar en SPEC-310.

Nada más está decidido. Las opciones de abajo son para que Carlos elija.

## Propósito
Que ningún número derivado del % de grasa (masa magra, IMR, edad metabólica) salga imposible o contradiga el mensaje de repetir medidas, en la app ni en el sitio, y que los dos den lo mismo con las mismas medidas.

## Opciones a decidir
**Masa magra y % mostrados fuera del motor (problema 2):**
- **M-A. Sin cambio.** Se sigue guardando y mostrando lo que da la resta.
- **M-B. Aplicar R1 a lo derivado.** Con "repetir medidas", el espejo canónico escribe `leanMassPct: null` (el `bodyFatPct` crudo se sigue guardando, R3 de SPEC-310); el sitio, al leer, hace lo mismo; el panel del sitio muestra "—" y "Repite tus medidas" en grasa y masa magra.
- **M-C. Solo piso en cero.** `leanMassPct` y `leanMass` nunca bajan de 0; se sigue mostrando el % crudo.

**Entradas del check-in (origen del % > 100):**
- **E-A. Sin cambio.** Los rangos de cintura y cadera siguen en 40–200 y 50–200; la app pide repetir medidas después de guardar.
- **E-B. Avisar antes de guardar.** Si con las medidas escritas el % calculado da "repetir medidas", el sheet muestra "Revisemos tus medidas" y deja corregir o guardar igual.
- **E-C. Ajustar los rangos** de cintura y cadera a valores que no lleven a un % > 100.

**Motor IMR del sitio (solo si no se confirma en SPEC-310):**
- **S-A. Misma regla que la app (CA-11 de SPEC-310).**
- **S-B. Sin cambio**, aceptando que la app y el sitio difieran con medidas no confiables.

## Criterios de aceptación (comunes; se completan al elegir)
- Con un % guardado de 120, ningún valor de masa magra guardado o mostrado es negativo, en ninguno de los dos repos (salvo M-A).
- Con +∞, −∞ o NaN guardados, nada de lo de esta SPEC lanza excepción en ninguno de los dos repos.
- Con las mismas medidas (150 cm, cintura 190, cuello 30, hombre), la app y el sitio dan el mismo IMR y la misma edad metabólica (salvo S-B).
- Con un % válido (≤ 60,0 redondeado), nada cambia: los casos compartidos actuales siguen iguales.

## Casos borde
- **Usuarios existentes con 60,0 guardado** (tope de antes): válido según R1; nada cambia.
- **Usuarios con más de 60 guardado:** su IMR en la app ya cambia con SPEC-310 (CA-11). Con M-B, su `leanMassPct` pasa a null en el siguiente guardado del perfil; los documentos no se migran (P3).
- **IMR semanales ya guardados** (`weekly_imr_snapshot_service.dart`, `imr_persistence_provider.dart`): ver P4.
- **Cambio de cuenta:** el cálculo usa el usuario actual; sin estado que sobreviva al cierre de sesión (SPEC-308).
- **Sin red:** el cálculo es local con los datos en caché; mismas reglas. El espejo canónico se escribe al sincronizar, como hoy.
- **Zona horaria / varios ciclos el mismo día:** no aplica; la regla de una medición por semana del check-in no cambia.
- **Mujer sin cadera:** sin % de grasa, como hoy.

## Fuera de alcance
- La fórmula US Navy, los cortes ACE y el tope de 60 de la lectura R1 (SPEC-310).
- El IMR y la edad metabólica de la app con "repetir medidas" (SPEC-310, CA-11).
- El formato del %, los cambios, el ICE y el relleno del check-in (SPEC-311).
- Recalcular IMR históricos o migrar documentos, salvo lo que se decida en P3 y P4.
- Rediseñar el motor IMR (pesos de bloques, FFMI por edad).

## Restricciones
- **Coherencia con el sitio (CLAUDE.md, regla 3):** el cambio va en los dos repos con los mismos casos; si cambia el contrato compartido (`bio.leanMassPct`), se registra un ADR en `docs/adr/`.
- **Datos de salud (Ley 1581):** ni medidas ni % ni IMR van a registros, Crashlytics ni Analytics. Una medida no confiable no es un error; el API no la registra como fallo.
- **Legibilidad 55+ y texto:** si se muestra un mensaje, usa el texto de SPEC-310 ("Repite tus medidas" / "Revisemos tus medidas"), español neutro sin voseo, sin gris pequeño (SPEC-309).

## Archivos implicados (inventario inicial)
App:
- `lib/src/shared/data/mappers/user_profile_mapper.dart:118-121` (espejo canónico)
- `lib/src/features/progress/domain/biometric_checkin.dart:131-133` y quien use `leanMass` (`progress_notifier.dart:90`, por confirmar)
- `lib/src/features/progress/presentation/biometric_checkin_sheet.dart:373, 409` (si E-B o E-C)
- `lib/src/core/engine/weekly_imr_snapshot_service.dart`, `imr_persistence_provider.dart` (si se decide algo en P4)

Sitio (Web_Site/metamorfosis-web):
- `src/components/BioDashboard.tsx:397-406`
- `src/lib/legacy/elenaAppAdapter.ts:153-155`
- `src/components/IMRQuiz.tsx:110-153`
- `src/pages/api/calculate-imr.ts:58-66`
- `src/lib/imr/engine.ts:209-273` y `src/utils/imr-engine.ts:37` (solo si S-A y no se hizo en SPEC-310)
- `src/components/admin/AnaliticaIMR.tsx:100-108` (P6)
- `src/lib/imr/fixtures/metabolic_cases.json`, `src/lib/imr/sharedFixtures.test.ts`, `src/lib/imr/engine.test.ts`

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. Masa magra y % mostrados (M-A, M-B o M-C).** → Por defecto: **M-B**, porque aplica la misma lectura R1 que ya usan las pantallas y no guarda un número imposible.
- **P2. Entradas del check-in (E-A, E-B o E-C).** → Por defecto: **E-A** en esta SPEC (la app ya pide repetir medidas); E-B queda como mejora si Carlos la quiere.
- **P3. ¿Se reescriben `leanMassPct` negativos ya guardados?** → Por defecto: no; se corrigen solos en el siguiente guardado del perfil (R3 de SPEC-310: no se migra nada).
- **P4. IMR semanales ya guardados** con un % > 60: → Por defecto: no se recalculan ni se migran; solo cambian los cálculos nuevos.
- **P5. `hombre_mayor_60` en `metabolic_cases.json`.** → Por defecto: se queda con `metabolicAge: 80`, porque prueba la fórmula y no el motor (igual que en SPEC-310, C2).
- **P6. Panel interno `AnaliticaIMR.tsx`:** → Por defecto: aplica la misma regla que el motor del sitio si se elige S-A; si no, queda como deuda anotada (solo lo ve el equipo).
- **P7. Motor IMR del sitio (S-A o S-B),** solo si Carlos no lo confirma en SPEC-310. → Por defecto: **S-A**.
- **P8. Versión:** → Por defecto: la siguiente después de la 1.0.2.
- ~~P6 anterior: ¿`src/utils/imr-engine.ts` sigue en uso?~~ Respondida: sí, lo importa `src/lib/imr/engine.ts:13` (`calculateSPEC705`).
