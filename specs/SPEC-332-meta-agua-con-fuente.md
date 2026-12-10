# SPEC-332 — Meta de agua con fuente: 1,6 L mujeres, 2,0 L hombres, y sin meta si hay que limitar líquidos

Estado: **APROBADA por Carlos el 10-dic-2026 (revisión 3), con los valores por defecto de P1 a P15 y la mención de los diuréticos en T1 (CDC: "water pills")**. Historia: tiene las decisiones 1 a 4 de Carlos del 10-dic-2026, las correcciones de la primera revisión de ciencia-coherencia (**NO COHERENTE**, bloqueantes B1 a B6) y las de la segunda revisión del mismo día (**NO COHERENTE**, un bloqueante en T5 y nueve sugerencias). La tercera lectura de ciencia-coherencia dejó un solo bloqueante (el nombre "Condiciones médicas" en T6), ya corregido. Cambia el literal de la frase de seguridad de la decisión 3 (P14). Lo demás es propuesta y va en "Preguntas abiertas", cada una con su valor por defecto · Prioridad: ALTA (cifra de salud sin fuente en todas las pantallas; seguridad en insuficiencia renal y cardíaca) · Versión: **1.0.2**, junto con SPEC-326 (widget) y SPEC-331 (sueño), rama `spec-326-widget` · Revisión de ciencia-coherencia: **obligatoria** (cifra de salud, textos de salud, cribado e IMR) · Requiere la enmienda **V4.1** de SPEC-326 (widget) y una SPEC hermana en `Web_Site` (sección "Cambio en Web_Site").

Base: informe de ciencia-coherencia del 10-dic-2026 (inventario) y su revisión de esta SPEC, del mismo día. Relacionadas: SPEC-14 (objetivos), SPEC-150 (hidratación y recordatorios), SPEC-154/168 (progreso de objetivos y gráficos), SPEC-161/190 (tarjeta semanal), SPEC-67/70.5 (hidratación en el IMR), SPEC-76 (aviso de salud versionado), SPEC-307 (metas del onboarding), SPEC-317/328 (cribado y decisiones de salud), SPEC-326 V4 y V4.1 (formato único de litros y widget), SPEC-330 (emulador y cuenta de prueba).

Líneas citadas: worktree `elena_app-spec326`, rama `spec-326-widget`, el 10-dic-2026. flutter-dev trabaja en SPEC-326 V4 en el mismo árbol; las líneas de `watch_state_sync.dart`, de la carga del widget y de `liters_format.dart` pueden moverse.

## Decisiones de Carlos (10-dic-2026)
1. **Regla nueva de la meta de bebida:** mujeres **1,6 L/día**, hombres **2,0 L/día**. Fuentes: EFSA NDA 2010 (EFSA Journal 2010;8(3):1459; agua total 2,0 L mujeres y 2,5 L hombres, mismos valores para mayores) × 0,8 (IOM/National Academies 2004: cerca del 80 % del agua viene de bebidas), y la guía ESPEN de nutrición e hidratación en geriatría (Volkert et al., Clin Nutr 2019;38:10-47, y guía práctica 2022, Clin Nutr 41:958-989: ofrecer al menos 1,6 L de bebidas a mujeres y 2,0 L a hombres mayores, salvo condición clínica). **Sin peso ni edad.** Sexo no registrado u otro: **1,6 L**. Se guardan cifras exactas. El reloj usa **ceil(meta / 0,25)** vasos. Sin ajuste por calor ni ejercicio. **Se retira 35 ml/kg** (no tiene fuente). *Revisión 2: la cifra sigue sin ajuste por calor ni ejercicio, pero la frase "bebe según tu sed" se cambia por el texto de la decisión 3 corregida (P14).*
2. **Metas ya guardadas: se cambian todas** a la regla nueva (migración), aunque no se puede distinguir quién la ajustó a mano. Esta SPEC define cómo (al abrir la app o con una función en la nube, idempotente, con registro), sin datos reales en pruebas, y qué ve la persona: un aviso breve de que su meta cambió y por qué, con la frase de seguridad.
3. **Seguridad.** Con "Insuficiencia renal" en el cribado, la meta de agua no se activa, se muestra la frase de seguridad en lugar de la cifra y no hay recordatorios de agua. Se agrega al cribado **"Insuficiencia cardíaca o te indicaron limitar líquidos"** con la misma regla y **sin bloquear el ayuno**. Frase de seguridad que dio Carlos: "Si tu médico te indicó limitar los líquidos (por ejemplo, por el corazón o los riñones), sigue su indicación: esa cantidad manda sobre esta meta. Con calor o ejercicio, bebe según tu sed." *Revisión 2 (ciencia-coherencia B1): la segunda oración contradice a ESPEN 2019 (en los mayores la sed disminuye), a los CDC (no esperar a tener sed) y al propio recordatorio de la app (`hydration_message_pool.dart:89-90`, "No esperes a tener sed"). El texto por defecto nuevo está en T1; Carlos puede cambiarlo (P14).*
4. **Publicación:** 1.0.2, junto con SPEC-326 y SPEC-331, en la rama `spec-326-widget`. Es una excepción de Carlos al congelamiento de la 1.0.2.

El encargo también pide: el texto "Tu cuerpo necesita…" pasa a "Referencia para adultos: 1,6 L al día en bebidas", con la cita ajustada a "(EFSA y ESPEN)" en la revisión 2 (B6); se reutiliza en todas las pantallas el formateador de litros de SPEC-326 V4 (coma decimal, 1 decimal si es exacto y 2 si no); se agregan IOM 2004 y ESPEN 2019/2022 a las fuentes; y se corrigen los textos sin fuente del inventario.

## Revisión de ciencia-coherencia del 10-dic-2026 (NO COHERENTE): qué se corrigió

| Hallazgo | Qué decía | Dónde queda resuelto |
|---|---|---|
| B1 | "Con calor o ejercicio, bebe según tu sed" contradice ESPEN, CDC y `hydration_message_pool.dart:89-90` | T1 nuevo, decisión 3 anotada, R6 (CDC), P14 |
| B2 | Subir `kHealthDisclaimerVersion` no vuelve a mostrar el paso 0 a perfiles completos | R4 (pregunta de líquidos dentro del aviso), R5, T17, CA-13, CA-13b, CA-28, P2 |
| B3 | Faltaba la tarjeta Análisis → hidratación (2,5 L por defecto, punto decimal, frases sin fuente) | L27, T14, CA-6, CA-7, CA-19, CA-23, P12 |
| B4 | Textos que contradicen la meta o no tienen fuente (`hydration_weekly_insight.dart:116, 123`; `weekly_coaching_insight.dart:60`) | T7, T8, CA-23 |
| B5 | P5 ("X de 3") chocaba con SPEC-326 V4 aprobada | Enmienda V4.1 en SPEC-326, P5 |
| B6 | La cita "(EFSA)" sola era injusta para EFSA × 0,8 | T2, T7, T8 y T10 citan EFSA y ESPEN |
| S1 a S11 | Sugerencias | Se adoptan todas: T3 (S1), T5 (S2), T6 (S3), T15 (S4), R5 (S5), Web_Site (S6, S7, S10), CA-27 (S7), L28 y CA-24 (S8), T16 (S9), R6 (S11) |
| Fuentes | Citar los DOI primarios, no las revisiones de Nutrients | R6 |

## Segunda revisión de ciencia-coherencia del 10-dic-2026 (NO COHERENTE): qué se corrigió

| Hallazgo | Qué decía | Dónde queda resuelto |
|---|---|---|
| Bloqueante T5 | "Antes la calculábamos con tu peso" es falso para quien ajustó la meta a mano o no tenía peso (se usaban 75 kg por defecto); "es la referencia de la EFSA" exagera (la EFSA da 2,0 L de agua total; 1,6 L de bebidas sale de × 0,8; ESPEN sí da 1,6 L); "Puedes ajustarla" sugería volver a cifras viejas que el deslizador ya no permite (P1) | T5 nuevo |
| Sugerencia 1 | T1 citaba "ESPEN 2019 y CDC"; lo del ejercicio lo respalda la EFSA (los CDC solo hablan de calor) | T1: "ESPEN 2019, CDC y EFSA 2010" |
| Sugerencia 2 | T1 decía "manda sobre esta meta" (no hay meta con la condición) y no decía qué hacer con calor si hay restricción | T1 nuevo |
| Sugerencia 3 | Fuente de los CDC sin título, URL ni fecha | R6 |
| Sugerencia 4 | T6 no decía cómo corregir un "Sí" por error | T6, casos borde |
| Sugerencia 5 | T13 decía "la meta de agua de la app no aplica para ti" (lenguaje técnico) | T13, igual que T15 |
| Sugerencia 6 | R7 suponía un reloj fuera del repo | R7, prueba manual, H1 |
| Sugerencia 7 | T1 completo en la tarjeta del pilar de Hoy puede no caber | P15 |
| Sugerencia 8 | Con insuficiencia renal, "Sí" guarda la etiqueta de la condición nueva | Casos borde (detalle aceptado) |
| Sugerencia 9 | CA-5 incluía cifras que el deslizador ya no da | CA-5 |
| Enmienda V4.1 (10 a 12) | `waterNA` en Swift aceptaba 1; `allowedKeys` no ve las llaves de `goals`; el total 4 también está en Dart y hay vistas que recorren metas por posición | SPEC-326, sección V4.1 |

## Problema (verificado en el código)

Hoy hay **cinco cálculos distintos** de la meta de agua, ninguno con fuente, y cada pantalla la escribe con su propio formato. La misma persona puede ver 2,0 L en Hoy, 2,1 L en la tarjeta semanal, 8 vasos en el reloj y 2,5 L en Análisis.

### Dónde se calcula, se muestra o se usa la meta

| # | Lugar | Qué hace hoy | Decisión |
|---|---|---|---|
| L1 | `goals/application/pillar_goal_resolver.dart:33-41` | Meta activa de "Mis objetivos"; si no hay, peso × 0,035 con 2 decimales y 75 kg si no hay peso | **Entra**: llama a la función única (R1) |
| L2 | `goals/application/goal_suggestion_engine.dart:656-678` | Sugerencia `round(peso × 0,035 × 4) / 4`, tope 1–4 L, `shouldActivate: true`, consumo actual inventado 1,5 L "sedentario" (`:664-665`), texto "Tu cuerpo necesita X L/día: 35 ml × N kg… transporte de cetonas… reduce el cortisol" (`:671-674`). Cabecera `:7` y `:658` dicen "35 ml × kg" | **Entra**: R1, T2, T3, P10 |
| L3 | `onboarding/application/onboarding_goals_controller.dart:72-94, 127-` | El onboarding guarda la sugerencia de L2 como meta activa para todos | **Entra**: guarda la regla nueva y la marca de regla (CA-16) |
| L4 | `hydration/application/last_week_hydration_provider.dart:19-24` | Tarjeta semanal: peso × 0,035 en bruto, 2,5 L sin peso. **Ignora "Mis objetivos"** | **Entra**: R1 |
| L5 | `goals/application/goal_progress_computer.dart:24-33, 47, 71` | Reconstruye los litros de la semana con peso × 0,035 en bruto. **Ignora "Mis objetivos"** | **Entra**: R1 |
| L6 | `hydration/application/hydration_notifier.dart:42, 52-53, 96-106, 145-153` | Estado inicial 2,5 L; `goalFormatted` y `currentFormatted` con `toStringAsFixed(1)` (punto) | **Entra**: R1, R2, sin 2,5 L de arranque (casos borde) |
| L7 | `dashboard/presentation/widgets/hydration_pillar_card.dart:31, 42` | Hoy: "1.2 L" y "/ 2.0 L" (punto) | **Entra**: R2, T4 |
| L8 | `auth/presentation/widgets/todays_progress_section.dart:113-114` | "1.2L de 2.0L sugeridos" | **Entra**: R2, T4 |
| L9 | `goals/presentation/goal_setup_screen.dart:346-347, 369-378, 392-393`; `goals/domain/user_goal.dart:106-107, 126-127, 145-146` | "2.00 L/día"; deslizador ±25 % de la sugerencia dentro de 1–4 L, pasos de 0,25 L. **1,6 no está en la rejilla**: al mover el deslizador cae en 1,5 o 1,75 | **Entra**: R2, P1 |
| L10 | `goals/domain/user_goal.dart:177-188` (`progress`) | Progreso = (actual − `startValue`) / (meta − `startValue`). Con `startValue` 1,5 (L2) y meta 1,5, el progreso es **siempre 100 %** | **Entra**: P10, CA-9 |
| L11 | `progress/presentation/widgets/goal_progress_section.dart:76-77`; `goals/presentation/goals_progress_dashboard.dart:222`; `goal_progress_computer.dart:152-153` | Progreso y "Casi llegas. Suma N ml más por día." | **Entra**: misma meta (R1) y P10 |
| L12 | `dashboard/presentation/widgets/hydration_weekly_card.dart:121, 146, 182` | "1.4L", "85% del target (2.1L)" | **Entra**: R2, T9 |
| L13 | `analysis/application/goal_for_chart_provider.dart:5, 81`; `analysis_series_providers.dart:459-479` | Línea de meta del gráfico = meta activa; comentario viejo "% vs 2.5 L meta" | **Entra**: R1; comentario corregido |
| L14 | `core/services/watch_state_sync.dart:58-73` | Reloj: meta = `round(meta / 0,25)` vasos; vasos bebidos = **número de registros** (`history.length`), no litros | **Entra**: R3, P6, riesgo R7 |
| L15 | Widget SPEC-326 V4 (carga `progress.water`, ml de la meta = `dailyGoalLiters` × 1000) y `hydration/domain/liters_format.dart:1-27` (`formatLiters`) | El widget ya usa el formateador único. `WidgetGoals.total = 4` fijo (`ios/ElenaWidget/WidgetSnapshot.swift:16`), barra de 4 tramos (`GoalSegments` en `WidgetViews.swift`) | **Entra**: misma meta (R1); sin agua con la condición según la enmienda **V4.1 de SPEC-326** (P5) |
| L16 | `core/engine/metabolic_state_builder.dart:173-179`; `score_engine.dart:251-258, 384-411`; `coherence_engine.dart:35-62` | IMR de la app: hidratación = litros / meta personal (10 % del bloque Conducta). Con meta 0, `hydrationLevel` = 0 (`metabolic_state_builder.dart:176-179`). Coherencia: −0,15 si < 50 % de la meta (`coherence_engine.dart:53`) y −0,10 si ayuno > 16 h con hidratación < 0,6 (`:62`) | **Entra**: P4, P13, CA-27 |
| L17 | `streak/application/streak_notifier.dart:418, 503, 526-527, 602-649`; `streak/domain/rest_day_policy.dart:266, 274`; `analysis/application/daily_summary_provider.dart:135` | Racha, día de descanso y puntaje usan el progreso de agua | **Entra**: misma meta (R1); con la condición, P4 |
| L18 | `core/services/notification_scheduler.dart:666-711`; `hydration_notifier.dart:201-215, 279-288`; `core/providers/notification_provider.dart:180` | Un recordatorio diario de agua (si la persona activó el tipo "agua") | **Entra**: sin recordatorios con la condición (R5) |
| L19 | `coaching/application/orchestrator_generator.dart:50-68`; `coaching/application/interactive_prompt_orchestrator.dart:36, 84`; `metabolic_cycle/domain/cycle_feedback.dart:105-107, 151-157, 257-261`; `analysis/domain/weekly_coaching_insight.dart:42-43, 59-60, 76-77` | Tarjetas y mensajes que invitan a beber; "mañana 2L" fijo; "35ml/kg es la base mínima" (`:43`); "Bebe un vaso de agua cada 90 min hasta las 21:00" (`:60`), que contradice T1 y no tiene fuente | **Entra**: textos (T7, T10–T12) y P12 |
| L20 | `hydration/domain/hydration_weekly_insight.dart:42, 98-125` | "Compromete cetonas y cortisol", "Baja el café y el mate", "Riesgo de retención", "El ayuno saca más agua que la comida", "regula el sistema linfático", "Mantén ≥1 vaso cada 90 min. Beber ≤21:00 protege tu sueño" (`:116`), "es la base que sostiene los otros 4 pilares" (`:123`) | **Entra**: T8 |
| L21 | `auth/domain/health_disclaimer.dart:17-27, 33-46, 71-107, 218-224` | Cribado de 5 condiciones, versión 2. "Insuficiencia renal" existe con texto clínico ("restricción hídrica clínica", `:89-90`), pero **la meta de agua no lo lee**. `needsDisclaimerReprompt` solo se usa en `onboarding_screen.dart:564` y `disclaimer_screen.dart:48`; el router decide por `profileStatus` (`app_account.dart:79-81`) y manda un perfil completo de `/onboarding` a `/dashboard` (`router_redirect.dart:84`). **Subir la versión no vuelve a mostrar el paso 0 a perfiles completos** | **Entra**: R4, R5, T15, P2 |
| L22 | `science/domain/scientific_source.dart:568-594` | Fuentes de hidratación: EFSA 2010 y Popkin 2010. Ninguna de los CDC | **Entra**: IOM 2004, ESPEN 2019 y 2022, CDC (R6) |
| L23 | `shared/domain/models/user_model.dart:26` (`gender`, texto libre); `account_screen.dart:227-229` ('M'/'F'); `canonical_to_legacy_adapter.dart:56-61`; `goal_suggestion_engine.dart:94-96` (no reconoce "hombre"); `protein_target_service.dart:68-76` (lectura tolerante) | El sexo llega con varios formatos | **Entra**: lectura tolerante en R1 |
| L24 | `docs/AUDITORIA_RECOMENDACIONES_ONBOARDING.md:44` | Documenta 35 ml/kg | **Entra**: se actualiza |
| L25 | `firestore.rules:73-78` | `users/{uid}` admite cualquier campo del dueño | Sin cambio (la migración escribe en el documento propio) |
| L26 | Sitio: `src/lib/imr/quizImr.ts:52`, `src/lib/imr/engine.ts:244`, `src/utils/imr-engine.ts:78`, `src/pages/api/calculate-imr.ts:66, 72`, `src/lib/imr/weakPillar.ts:150-152` | IMR del sitio con meta fija de 3 L; la API acepta `hydrationGoal` del cliente y convierte en `male` todo lo que no es `female` (`:66`). Texto "0.5 L al despertar… termogénesis" sin fuente (`weakPillar.ts:150-152`). El sitio no muestra la meta (solo `api/admin/leads.ts:84` lee `profile.goals`, que es otra cosa) | **SPEC hermana** (sección "Cambio en Web_Site") |
| L27 | `analysis/presentation/widgets/pillar_analysis_feedback_sections.dart:89-134` (Análisis → hidratación) | Meta 2,5 L por defecto si no hay meta (`:102`); `toStringAsFixed(1)` (punto decimal, `:118, 125, 132-134`); frases sin fuente: "El agua potencia la termogénesis celular y mejora el transporte de nutrientes" (`:119-120`), "puede sumar hasta 0.6 L sin esfuerzo" (`:126-127`), "La deshidratación leve reduce el metabolismo y puede confundirse con hambre" (`:133-134`) | **Entra**: R1, R2, T14, P12 |
| L28 | `auth/presentation/disclaimer_screen.dart:49, 144-168, 271-286` (Perfil → aviso de salud) | Lista las condiciones del cribado con título a 13 pt y cuerpo a **12 pt** gris (`:274, 283-284`). El aviso "Condiciones actualizadas" (12 pt) lleva a `/onboarding` (`:168`), que con perfil completo rebota a `/dashboard` | **Entra**: CA-24 (14 pt) y P2 |
| L29 | `hydration/domain/hydration_message_pool.dart:72-77, 104-111` | "Energía sin café… Mucho cansancio de la tarde es solo falta de agua" y "A veces el antojo de la noche es sed disfrazada", sin fuente. `:86-91` ("No esperes a tener sed") es coherente con T1 y se queda | **Entra**: T16 |

## Definiciones
- **Meta de bebida.** Litros al día de bebidas (agua, café, té, leche, caldo y otras) que la app propone. No incluye el agua de los alimentos.
- **Regla vigente.** La de la decisión 1. Se identifica con el número **2** (la regla de 35 ml/kg es la 1).
- **Sexo registrado.** `UserModel.gender` leído sin distinguir mayúsculas ni espacios: hombre = `m`, `h`, `male`, `masculino`, `hombre`; mujer = `f`, `female`, `femenino`, `mujer`. Cualquier otro valor o vacío = **no registrado**.
- **Condición de líquidos.** "Insuficiencia renal" (`DisclaimerOnlyFlags.insuficienciaRenal`) o la nueva "Insuficiencia cardíaca o te indicaron limitar líquidos" presente en `pathologies`.
- **Meta ajustada.** Meta de agua guardada en "Mis objetivos" con la regla 2 (después de la migración o creada con la regla nueva).
- **Vasos.** 1 vaso = 0,25 L (`kHydrationGlassLiters`).
- **Perfil completo.** `profileStatus` completo: el router no lo manda al onboarding.

## Propósito
Que toda la app use una sola meta de agua con fuente citable (1,6 L para mujeres y 2,0 L para hombres, a cualquier edad y peso) y la escriba igual en todas partes. Que las personas que deben limitar líquidos no reciban una cifra ni recordatorios que contradigan a su médico, también quienes ya usan la app. Y que quien ya tenía una meta sepa que cambió y por qué.

## Historias
- Como mujer de 68 años, quiero una meta de agua que venga de una guía para personas de mi edad, para confiar en ella.
- Como persona con insuficiencia cardíaca que ya usa Elena, quiero que la app me pregunte si debo limitar líquidos antes de mostrarme una meta nueva, para no beber más de lo que mi médico me indicó.
- Como persona que usa Elena hace meses, quiero que me avisen si mi meta cambió y por qué, para no pensar que es un error.
- Como Carlos, quiero ver la misma cifra en Hoy, Mis objetivos, la tarjeta semanal, Análisis, el widget y el reloj, y que el IMR coincida con el del sitio.

## Alcance
1. Una sola función pura de dominio para la meta (R1); todo la usa.
2. Un solo formateador de litros en todas las pantallas (R2).
3. Vasos del reloj con `ceil` (R3).
4. Migración de las metas guardadas, idempotente, con registro y un aviso que pregunta primero por los líquidos (R4).
5. Seguridad: condición de líquidos, nueva condición en el cribado, sin recordatorios (R5).
6. Fuentes nuevas y textos sin fuente corregidos (R6, textos T1–T17).
7. Widget sin agua con la condición: enmienda V4.1 de SPEC-326.
8. Documento `docs/AUDITORIA_RECOMENDACIONES_ONBOARDING.md:44`.

## Requisitos

**R1. Una función, una meta.** Una función pura de dominio recibe el sexo, las condiciones declaradas, la meta guardada (si hay) y la regla con la que se guardó, y devuelve:
- **"No aplica"**, con la condición que lo causa, si hay una condición de líquidos (gana sobre todo lo demás).
- Si no, **la meta ajustada**, si existe, está activa, se guardó con la regla 2 y no es menor que la regla del sexo (P1).
- Si no, **la regla**: 2,0 L si el sexo es hombre; 1,6 L si es mujer o no está registrado.
- Una meta guardada con regla 1 (o sin regla) **se ignora** aunque la migración todavía no la haya reescrito. Así la cifra nueva aparece desde la primera pantalla, también sin red.
- Devuelve también los vasos (R3) y de dónde sale la cifra (regla o ajustada).
- **"No aplica" es un estado propio, nunca una meta de 0 L.** Quien lo recibe no divide entre la meta ni compara contra ella (CA-27).
No usa peso ni edad. No importa Flutter, Firebase ni Riverpod. Todos los lugares L1–L19 y L27 la usan; ningún otro archivo de `lib/` calcula una meta de agua.

**R2. Un formateador.** Toda cifra de litros visible usa `formatLiters` / `formatLitersFromMl` de `hydration/domain/liters_format.dart` (SPEC-326 V4): coma decimal, 1 decimal si es exacta ("1,6", "2,0"), 2 si no ("1,75"). La unidad va separada por un espacio: "1,6 L". No se duplica la lógica.

**R3. Vasos del reloj.** Meta en vasos = `ceil(ml de la meta / 250)`, calculada en mililitros enteros para evitar errores de coma flotante: 1,6 L → 7; 2,0 L → 8; 1,75 L → 7; 2,25 L → 9. Los vasos bebidos, según P6.

**R4. Migración (definida aquí, según la decisión 2).**
- **Dónde:** en la app, al abrir sesión (al iniciar y al volver a primer plano), cuando ya cargaron el perfil y las metas. **No** con una función en la nube. Motivos: (a) la meta solo se ve en la app (el sitio no la lee, L26); (b) no requiere tocar en bloque documentos de producción ni credenciales de administrador; (c) funciona sin red con la caché de Firestore, como el resto de la app (SPEC-206); (d) el aviso se muestra justo cuando la persona ve la cifra nueva y le permite declarar la condición. Alternativa descartada: función programada en `elena-functions` que reescribe todos los usuarios. Cubriría a quien no abre la app, pero esas personas no ven la meta, y una escritura en bloque sobre datos reales sale cara si falla.
- **Cuándo aplica:** si `users/{uid}` no tiene la marca de regla o es menor que 2.
- **Qué escribe**, en una sola actualización del documento del usuario:
  - si hay meta de agua guardada: `targetValue` = la regla según el sexo (1,6 o 2,0; con condición de líquidos también se escribe la regla, para que esté lista si la persona quita la condición). `isActive` y `createdAt` no cambian. `startValue`, según P10;
  - la marca de regla = 2;
  - el registro (P8): valor anterior (si había meta guardada), valor nuevo, hora del servidor, plataforma `ios`, y si se mostró el aviso.
  Si no hay meta guardada, no se crea ninguna: solo se escriben la marca y el registro.
- **Idempotente:** con la marca en 2 no se escribe nada. Abrir la app 10 veces escribe una sola vez. Dos teléfonos que migran a la vez escriben los mismos valores.
- **Si falla la escritura** (por ejemplo, un permiso), la pantalla ya muestra la regla nueva (R1) y se reintenta en la próxima apertura. El error se registra sin cifras.
- **Aviso, a todas las personas con perfil completo que migran (P7), una vez por cuenta.** Es una pantalla completa y opaca sobre Hoy: mientras está abierta, la cifra de la meta no se ve detrás.
  1. **Si ya tiene una condición de líquidos en `pathologies`** (hoy solo puede ser "Insuficiencia renal"): muestra T6 directamente.
  2. **Si no:** primero la **pregunta de líquidos** (T17), antes de mostrar cualquier cifra. Sin botón de cerrar: se responde "Sí" o "No".
     - **"Sí":** agrega a `pathologies` el literal de la nueva condición (R5), cancela los recordatorios de agua pendientes (CA-20) y muestra T6. Desde ese momento R1 devuelve "No aplica".
     - **"No":** no escribe nada en `pathologies`. Si la cifra visible cambia, muestra T5. Si no cambia (por ejemplo, hombre con 2,0 L guardados), el aviso se cierra.
  3. Al tocar "Entendido" (o al responder "No" sin cambio de cifra) se guarda que lo vio (`noticeSeenAt`) y no vuelve a aparecer en ningún dispositivo con red. Si la app se cierra antes de responder, la pregunta vuelve en la próxima apertura.
  4. La respuesta "No" no se guarda como dato: `pathologies` sigue siendo la única fuente de la condición.
- **Personas nuevas y perfiles incompletos:** pasan por el paso 0 del onboarding (versión 3, con la nueva condición). El onboarding guarda la meta con la regla 2 y la marca; no ven el aviso.
- **Sin datos reales:** las pruebas usan Firestore falso y, para la prueba manual, el emulador y la cuenta de prueba de SPEC-330. Nunca credenciales de producción (regla 5).

**R5. Seguridad.**
- Se agrega al cribado del paso 0 una sexta condición con el título literal **"Insuficiencia cardíaca o te indicaron limitar líquidos"** y el cuerpo T13 (P11). Se guarda en `pathologies` como las otras del aviso (sin flag de ayuno). **El literal es una sola constante** (`DisclaimerOnlyFlags`), igual al título, y la usan el cribado, la pregunta del aviso (R4), la función de R1 y las pruebas; no hay otra copia del texto en `lib/` ni en `test/` (S5). **No cambia** `FastingEligibility.assess` ni el tope del ayuno.
- `kHealthDisclaimerVersion` sube a **3**. Eso hace que el paso 0 vuelva a aparecer a quien entra al onboarding (personas nuevas y perfiles incompletos, `onboarding_screen.dart:564`). **No alcanza a los perfiles completos** (L21); para ellos la condición se declara en la pregunta del aviso (R4) y en Perfil → aviso de salud (P2).
- El cuerpo de "Insuficiencia renal" cambia a T15 (S4).
- Con una condición de líquidos, R1 devuelve "No aplica" y en **todas** las pantallas de L7–L15 y L27 se muestra T1 (frase de seguridad) en lugar de la cifra de meta. No hay deslizador ni interruptor de la meta de agua en "Mis objetivos" ni en el paso de metas del onboarding.
- **Sin recordatorios de agua:** el recordatorio diario no se programa y los pendientes (incluido el de "más tarde", id 450) se cancelan en cuanto se declara la condición (en el paso 0, en Perfil o en la pregunta del aviso). Qué más cuenta como recordatorio, según P12.
- Si la persona quita la condición, la meta vuelve (ajustada o regla) y el recordatorio vuelve a programarse solo si la persona tiene activado el tipo "agua", como hoy.
- Registrar agua, racha, puntaje, IMR y widget con la condición: P3, P4, P5.

**R6. Fuentes.** `scientific_source.dart` agrega, en la categoría hidratación, con autores, año, título, revista y enlace por **DOI primario** (no las revisiones de *Nutrients*):
- **IOM 2004.** Institute of Medicine (National Academies). *Dietary Reference Intakes for Water, Potassium, Sodium, Chloride, and Sulfate.* Washington, DC: National Academies Press; 2004. DOI 10.17226/10925. `supports`: "Cerca del 80 % del agua viene de las bebidas, también las que tienen cafeína." (S11)
- **ESPEN 2019.** Volkert D, et al. *ESPEN guideline on clinical nutrition and hydration in geriatrics.* Clin Nutr 2019;38(1):10-47. DOI 10.1016/j.clnu.2018.05.024. `supports`: "Cuánta bebida ofrecer a mujeres y hombres mayores, y que en los mayores la sed disminuye."
- **ESPEN 2022.** Volkert D, et al. *ESPEN practical guideline: Clinical nutrition and hydration in geriatrics.* Clin Nutr 2022;41(4):958-989. DOI 10.1016/j.clnu.2022.01.024. `supports`: "Al menos 1,6 L de bebidas al día para mujeres y 2,0 L para hombres mayores, salvo una condición clínica."
- **CDC, calor.** Centers for Disease Control and Prevention. *Heat and Older Adults (Aged 65+).* https://www.cdc.gov/heat-health/risk-factors/heat-and-older-adults-aged-65.html. Consultada el 10-dic-2026 (verificada por la sesión principal). `supports`: "Con calor, toma más líquidos sin esperar a tener sed; si tu médico te limitó los líquidos, pregúntale cuánto tomar."
- **EFSA 2010** ya existe: se verifica que su enlace sea el DOI 10.2903/j.efsa.2010.1459 y su `supports` cambia a "Cuánta agua total necesita un adulto al día, también después de los 65 años."
- Popkin 2010 se conserva como fuente, pero ninguna cifra de meta ni ningún texto de esta SPEC la cita.

## Textos (exactos; revisión de ciencia-coherencia)

Todos en español neutro, segunda persona, sin voseo, a 14 pt o más, en color opaco (no gris ni blanco con opacidad menor a 0,7), y legibles completos con el texto más grande del sistema (pueden ocupar varias líneas). `{meta}` = la meta formateada con R2, sin unidad ("1,6", "2,0"). `{prom}` = promedio formateado con R2.

- **T1. Frase de seguridad** (revisión 2, B1; revisión 3, sugerencias 1 y 2; reemplaza el literal de la decisión 3; P14, P15). "Si tu médico te indicó limitar los líquidos (por ejemplo, por el corazón o los riñones), sigue su indicación: esa cantidad manda sobre cualquier meta de la app. Con calor o ejercicio pierdes más agua: toma un poco más sin esperar a tener sed, salvo que tu médico te haya limitado los líquidos o te haya recetado pastillas para orinar. En ese caso, pregúntale cuánto tomar cuando hace calor." Fuentes: ESPEN 2019, CDC y EFSA 2010.
- **T2. Referencia** (reemplaza "Tu cuerpo necesita…"). Mujer o no registrado: "Referencia para adultos: 1,6 L al día en bebidas (EFSA y ESPEN)". Hombre: "Referencia para adultos: 2,0 L al día en bebidas (EFSA y ESPEN)".
- **T3. Explicación en "Mis objetivos"** (debajo de T2, reemplaza el resto de `:671-674`): "La referencia no depende de tu edad ni de tu peso. Cuentan todas las bebidas: agua, café, té, leche o caldo." y debajo T1.
- **T4. Pilar de Hoy y "Resumen de hoy"**: "{bebido} L de {meta} L" (por ejemplo, "1,25 L de 1,6 L"). En el pilar, el formato de dos líneas actual con coma: "{bebido} L" y "de {meta} L".
- **T5. Aviso de cambio** (una vez, R4, después de responder "No").
  - Título: "Tu meta de agua cambió"
  - Cuerpo: "Ahora es de {meta} L al día en bebidas. Sale de las referencias para adultos de la Autoridad Europea de Seguridad Alimentaria (EFSA) y de la guía de nutrición para personas mayores (ESPEN). Cambiamos la forma de calcular la meta de agua para usar solo referencias con fuente, y por eso actualizamos la tuya."
  - Después: T1.
  - Después: "Si quieres una meta más alta, puedes ajustarla en Mis objetivos."
  - Botón: "Entendido".
  - *Revisión 3 (bloqueante de la segunda revisión):* no dice "antes la calculábamos con tu peso" (falso para quien la ajustó a mano o no tenía peso registrado), no dice que la cifra "es" la de la EFSA (la EFSA da agua total; la cifra de bebidas sale de × 0,8 y de ESPEN) y solo ofrece subir la meta, porque el deslizador no baja de la regla (P1).
- **T6. Aviso con condición de líquidos** (una vez, R4).
  - Título: "Tu meta de agua"
  - Cuerpo: "Como indicaste insuficiencia renal o cardíaca, o que debes limitar los líquidos, la app ya no te propone una cantidad de agua ni te envía recordatorios para beber."
  - Después: T1.
  - Después: "Si respondiste o marcaste por error, puedes cambiarlo en Perfil → Condiciones médicas." (En la SPEC se llama "aviso de salud"; en pantalla, la fila de Perfil y la pantalla se llaman "Condiciones médicas": `profile_legal_section.dart:22`, `disclaimer_screen.dart:30`. Revisión 3, bloqueante de la tercera lectura de ciencia-coherencia.) Esto funciona porque T17 no sube `healthDisclaimerVersion`: la persona queda en la versión 2 y conserva el botón de CA-28.
  - Botón: "Entendido".
- **T7. Insight semanal de coaching** (`weekly_coaching_insight.dart`):
  - Diagnóstico (`:43`): "Tu hidratación está por debajo de tu meta de agua."
  - Acción (`:60`, B4): "Suma un vaso a media mañana y otro a media tarde. El café, el té y la leche también cuentan."
  - Cita (`:77`): "EFSA 2010 + ESPEN 2022 + IOM 2004".
- **T8. Tarjeta semanal de hidratación** (`hydration_weekly_insight.dart`):
  - Muy baja: título "Esta semana bebiste mucho menos que tu meta." · acción "Empieza con un vaso (250 ml) a media mañana y otro a media tarde. El café, el té y la leche también cuentan." · cita "EFSA 2010 + ESPEN 2022 + IOM 2004".
  - Baja: título "Estás por debajo de tu meta de agua." · acción "Suma 2 vasos al día, uno en la mañana y otro en la tarde." · cita "EFSA 2010 + ESPEN 2022".
  - En rango: título "Vas en tu meta de agua." · acción (`:116`, B4) "Sigue repartiendo las bebidas a lo largo del día." · cita "EFSA 2010 + ESPEN 2022".
  - Óptima: título "Excelente. Cumpliste tu meta de agua con constancia." · acción (`:123`, B4) "Sigue así: reparte las bebidas a lo largo del día." · cita "EFSA 2010 + ESPEN 2022".
- **T9. Tarjeta semanal, línea de meta** (`hydration_weekly_card.dart:146`): "{pct} % de tu meta ({meta} L)". Promedio y días: "{litros} L".
- **T10. Logros del ciclo** (`cycle_feedback.dart:107`): "Meta de agua cumplida (EFSA 2010 + ESPEN 2022)".
- **T11. Pendientes del ciclo** (`cycle_feedback.dart:156`): "Agua: {pct} % de tu meta. Mañana intenta llegar a {meta} L." (hoy dice "mañana 2L" fijo, que contradice la meta de 1,6 L).
- **T12. Coaching durante el ayuno** (`orchestrator_generator.dart:54-56`): razón "Mientras ayunas no recibes el agua de los alimentos; beber ayuda a cubrirla." · cita "· IOM 2004".
- **T13. Cuerpo de la nueva condición del cribado** (propuesta, P11; revisión 3, igual que el inicio de T15): "Si la marcas, la app no te propone una meta de agua ni te envía recordatorios para beber. Sigue la cantidad que te indicó tu médico."
- **T14. Análisis → hidratación** (`pillar_analysis_feedback_sections.dart:114-134`, B3). Títulos sin cambio; sin cita (no afirman efectos):
  - En meta: "Cumpliste tu meta de {meta} L la mayoría de los días. Sigue así."
  - En progreso: "Tu promedio de {prom} L está cerca de tu meta de {meta} L. Un vaso más en la mañana y otro en la tarde suman 0,5 L."
  - Por debajo: "Tu promedio de {prom} L está por debajo de tu meta de {meta} L. El café, el té y la leche también cuentan." (IOM 2004)
  - Con condición de líquidos: solo el promedio ("{prom} L"), sin días en la meta ni cumplimiento, y T1 como cuerpo (P12).
- **T15. Cuerpo de "Insuficiencia renal"** en el cribado (`health_disclaimer.dart:89-90`, S4): "Si la marcas, la app no te propone una meta de agua ni te envía recordatorios para beber. Las metas de proteína pueden no ser adecuadas para ti: sigue la indicación de tu médico."
- **T16. Recordatorios sin fuente** (`hydration_message_pool.dart`, S9):
  - `hyd-afternoon-00` (`:74-76`): título "💧 Un vaso en la tarde" · cuerpo "Buen momento para un vaso de agua, té o lo que prefieras."
  - `hyd-evening-01` (`:107-109`): título "💧 Agua con la cena" · cuerpo "Acompaña la cena con un vaso de agua."
- **T17. Pregunta de líquidos** (aviso de migración, R4, B2).
  - Título: "Tu meta de agua"
  - Pregunta: "¿Tu médico te indicó limitar los líquidos, o tienes insuficiencia cardíaca o renal?"
  - Botones: "Sí" y "No", del mismo tamaño y peso visual (ninguno preseleccionado).
- **Mensaje de progreso** ("Casi llegas. Suma N ml más por día.", `goal_progress_computer.dart:153`): sin cambio de texto; usa la meta de R1.

## Criterios de aceptación

**Regla (dominio)**
- **CA-1.** La función de R1 devuelve 2,0 L para `M`, `m`, ` male `, `Masculino`, `hombre` y `H`; 1,6 L para `F`, `female`, `Femenino`, `mujer`; 1,6 L para `""`, `otro`, `X` y cualquier otro valor. Una prueba con pesos de 40, 60, 80 y 150 kg (y peso 0) y edades de 18, 58, 75 y 95 años da la misma cifra para el mismo sexo.
- **CA-2.** Con "Insuficiencia renal" o con la nueva condición en las condiciones, devuelve "No aplica" con esa condición, para los tres sexos, con o sin meta guardada, con regla 1 o 2.
- **CA-3.** Mujer con meta guardada activa de 1,8 L y regla 2: devuelve 1,8 L ("ajustada"). Con la misma meta y regla 1 o sin regla, devuelve 1,6. Con la meta inactiva, devuelve 1,6. Hombre con meta guardada de 1,8 L y regla 2 (menor que su regla): devuelve 2,0 (P1).
- **CA-4.** Una búsqueda en `lib/` de `0.035` solo encuentra `fasting_ring_painter.dart` (grosor del trazo); de "35 ml", "35ml" y "35 ml/kg", ninguna. Una prueba en `test/` lo fija.

**Vasos y formato**
- **CA-5.** Vasos de la meta: 1,6 → 7; 2,0 → 8; 1,75 → 7; 2,25 → 9; 1,0 → 4; 1,7 → 7; 4,0 → 16 (calculado en ml enteros). 1,75, 2,25 y 4,0 L ya no salen del deslizador (P1: pasos de 0,1 L desde la regla), pero la función de vasos debe resolverlos igual: es pura y no depende de dónde viene la cifra.
- **CA-6.** Ninguna pantalla de L7–L13 ni L27 usa `toStringAsFixed` para litros de agua: una prueba de búsqueda sobre esos archivos lo fija. Las cifras usan R2 ("1,6 L", "2,0 L", "1,75 L"); nunca "1.6", "1,60", "2.00", "0.6 L" ni "2L". `pillar_analysis_feedback_sections.dart` no contiene `2.5` como meta.
- **CA-7. La misma cifra en todas las pantallas.** Una prueba recorre, para cada caso de la tabla "Casos" con meta, estas superficies y comprueba que todas muestran la misma meta, carácter por carácter: pilar de Hoy, "Resumen de hoy", "Mis objetivos" (tarjeta de agua), paso de metas del onboarding, Progreso, tablero de objetivos, tarjeta semanal, línea de meta del gráfico de Análisis, **tarjeta Análisis → hidratación**, datos del widget (ml de la meta) y datos del reloj (vasos de la meta). Para los casos con condición, comprueba que **ninguna** muestra una cifra de meta y que las que muestran texto muestran T1.

**Mis objetivos**
- **CA-8.** La sugerencia de agua es 1,6 o 2,0 según el sexo, con T2 y T3. No aparece "1,5 L" ni "Nivel estimado (sin registro)" (P10). Guardar sin mover el deslizador guarda exactamente 1,6 (no 1,5 ni 1,75). El deslizador, según P1: su valor más bajo es la regla del sexo.
- **CA-9.** El progreso de la meta de agua en Progreso y en el tablero de objetivos es litros bebidos ÷ meta, igual que el pilar de Hoy (P10). Mujer de 45 kg con meta 1,6 y 0,8 L bebidos: 50 % en las tres pantallas (hoy, con meta 1,5 y `startValue` 1,5, Progreso muestra 100 % sin beber nada).

**Migración y aviso**
- **CA-10.** Usuario con meta guardada 2,75 L, regla ausente, sexo `M`: al abrir la app, `goals.hydrationLitersPerDay.targetValue` pasa a 2,0, la marca de regla a 2 y se escribe el registro con anterior 2,75 y nuevo 2,0. Abrir la app 10 veces más no escribe nada (prueba con contador de escrituras del Firestore falso).
- **CA-11.** Usuario sin meta guardada: no se crea meta; se escriben la marca y el registro sin valor anterior. Hoy muestra la regla.
- **CA-12.** Antes de que termine la escritura (Firestore lento o sin red), los datos que alimentan Hoy, el widget y el reloj ya usan la regla (R1, regla 1 ignorada).
- **CA-13. Aviso, camino "No".** Perfil completo, sin condición, con meta vieja: al abrir aparece la pantalla del aviso con T17 y **ninguna cifra de meta visible** (ni en el aviso ni detrás). No hay forma de cerrarla sin responder. Al tocar "No", aparece T5 con la cifra nueva; "Entendido" la cierra. Al cerrar y abrir la app no vuelve. En un segundo teléfono con la misma cuenta y con red, no aparece. Si la app se cierra antes de responder, T17 vuelve en la próxima apertura.
- **CA-13b. Aviso, camino "Sí".** Mismo perfil: al tocar "Sí", `pathologies` queda con el literal de la nueva condición (y conserva las que tenía), los recordatorios de agua pendientes se cancelan, aparece T6 y, al cerrarlo, Hoy muestra T1 sin cifra. La escritura usa la misma constante que el cribado (prueba que compara el valor guardado con la constante).
- **CA-14.** Si la cifra visible antes y después es la misma (por ejemplo, hombre con meta guardada 2,0), aparece T17 igual; con "No", el aviso se cierra sin T5 y se guarda `noticeSeenAt`.
- **CA-15. Sin red:** la pregunta, la cifra nueva y el aviso aparecen; las escrituras (marca, registro y, si respondió "Sí", la condición) quedan en la caché y suben al volver la conexión. **Cambio de cuenta:** al cerrar sesión con la cuenta A (migrada) y entrar con B (sin migrar), B migra y ve su pregunta y su aviso; A no se vuelve a migrar; B nunca ve la cifra, la respuesta ni el aviso de A.
- **CA-16.** Persona nueva: el paso 0 muestra las 6 condiciones; al terminar el onboarding queda la meta de la regla (o "No aplica" si marcó una condición de líquidos), la marca 2 y la versión 3 del aviso de salud; no ve el aviso de migración.
- **CA-17.** Ningún log, evento de Analytics ni reporte de Crashlytics de la migración, de la pregunta o del aviso lleva litros, sexo, condiciones ni la respuesta a T17. El evento de Analytics (si se agrega) solo dice que se aplicó la regla.

**Seguridad**
- **CA-18.** El paso 0 y la pantalla Perfil → aviso de salud muestran 6 condiciones; la nueva se llama "Insuficiencia cardíaca o te indicaron limitar líquidos", con T13, e "Insuficiencia renal" lleva T15. Para todas las combinaciones de condiciones y biometría de las pruebas actuales de `FastingEligibility.assess`, el resultado con y sin la nueva condición es idéntico.
- **CA-19.** Con una condición de líquidos: el pilar de Hoy muestra lo bebido según P3 y T1 en lugar de "de {meta} L"; "Resumen de hoy", la tarjeta semanal, la línea de meta del gráfico y la tarjeta Análisis → hidratación no muestran meta, días en la meta ni porcentaje de meta (Análisis según T14); "Mis objetivos" y el paso de metas del onboarding muestran T1 sin deslizador ni interruptor; widget según SPEC-326 V4.1 y reloj según P5.
- **CA-20.** Con una condición de líquidos, `scheduleHydrationReminders` no programa nada, y al marcar la condición (paso 0, Perfil o T17) se cancelan los recordatorios de agua pendientes (ids 400–449 y 450). Una prueba con el servicio de notificaciones falso lo comprueba. Lo demás, según P12.
- **CA-21.** Al quitar la condición, la meta vuelve (ajustada si la había, si no la regla) en todas las pantallas sin reiniciar la app, y el recordatorio vuelve solo si el tipo "agua" está activado.
- **CA-22.** Usuario existente con "Insuficiencia renal" ya declarada: al abrir, ve T6 una vez, sin T17; deja de tener meta y recordatorio de agua.
- **CA-28. Perfil completo y el aviso de salud (P2).** Con perfil completo y versión aceptada 2: desde Perfil → aviso de salud, el botón de "Condiciones actualizadas" abre solo el paso 0, nunca el resto del onboarding ni `/dashboard` sin aviso. Al aceptar, se escriben únicamente `healthDisclaimerAccepted`, `healthDisclaimerVersion` = 3, `healthDisclaimerAcceptedAt` y, en `pathologies`, se agregan o quitan solo los literales de las 6 condiciones del aviso; cualquier otro valor de `pathologies`, la biometría, las metas y el resto del perfil quedan iguales (prueba con Firestore falso que compara el documento antes y después).

**Textos y fuentes**
- **CA-23.** Ninguno de estos textos aparece en `lib/`: "35ml/kg", "35 ml ×", "Tu cuerpo necesita", "transporte de cetonas", "reduce el cortisol", "Compromete cetonas", "Baja el café", "Riesgo de retención", "El ayuno saca más agua", "sistema linfático", "termorregulación óptima", "limpieza celular", "mañana 2L", "del target", "bebe según tu sed", "termogénesis", "confundirse con hambre", "sin esfuerzo", "cada 90 min", "protege tu sueño", "sostiene los otros 4 pilares", "solo falta de agua", "sed disfrazada", "restricción hídrica clínica". Una prueba de búsqueda sobre cadenas de `lib/` (no comentarios) lo fija.
- **CA-24.** T1–T17 aparecen carácter por carácter donde dice la sección de textos, a 14 pt o más, opacos, sin cortarse con el texto más grande del sistema (prueba de widget con `textScaler` máximo). Incluye la pantalla Perfil → aviso de salud: los títulos y cuerpos de las 6 condiciones y el aviso "Condiciones actualizadas" pasan de 12–13 pt a 14 pt o más (`disclaimer_screen.dart:147, 155, 274, 283`). `no_voseo_test.dart` sigue en verde.
- **CA-25.** La pantalla de fuentes muestra IOM 2004, ESPEN 2019, ESPEN 2022 y CDC con su enlace (DOI en las tres primeras), y las citas de T1, T7, T8, T10, T12 y T14 se resuelven a una fuente de la lista.

**IMR y coherencia**
- **CA-26.** El IMR de la app usa la meta de P13 (por defecto, la regla) como denominador de la hidratación. Mujer, 1,5 L bebidos: el componente pasa de 1,5/2,0 = 0,75 (meta vieja de 60 kg) a 1,5/1,6 = 0,9375. Con los demás datos fijos, el IMR sube 0,25 × 0,10 × 0,1875 × 100 ≈ 0,47 puntos. Prueba de dominio con esos valores.
- **CA-27. "No aplica" no es meta 0** (S7). Con una condición de líquidos y 0 L bebidos: `hydrationLevel` no se calcula como 0 (hoy `metabolic_state_builder.dart:176-179` daría 0); la coherencia no resta los −0,15 de `coherence_engine.dart:53` ni los −0,10 de `:62` (este último también con ayuno de más de 16 h); el bloque Conducta del IMR se calcula sin hidratación y con los otros pesos divididos entre 0,90; el puntaje del día y la racha no cuentan el agua. Pruebas de dominio con casos que comparten app y sitio (sección Web_Site). Una prueba falla si algún consumidor recibe una meta de 0 L en lugar del estado "No aplica".

## Casos (los que pidió Carlos)

"Hoy" = lo que muestra la app antes de esta SPEC. Sin condición, salvo los dos últimos. Todos con perfil completo.

| Caso | Hoy: meta guardada (onboarding) | Hoy: respaldo / tarjeta semanal / reloj / Análisis | Después | Vasos | Aviso |
|---|---|---|---|---|---|
| Mujer, 60 kg, 58 años | 2,0 L (`round(2,1 × 4)/4`); "2.00 L/día" en Mis objetivos, "2.0 L" en Hoy | 2,1 L / "2.1L" / 8 vasos / "2.0 L" | **1,6 L** | 7 | T17 → "No" → T5 |
| Hombre, 80 kg, 62 años | 2,75 L ("2.75 L/día") | 2,8 L / "2.8L" / 11 vasos / "2.8 L" | **2,0 L** | 8 | T17 → "No" → T5 |
| Mujer, 45 kg, 75 años | 1,5 L; Progreso siempre en 100 % (L10) | 1,58 L / "1.6L" / 6 vasos / "1.5 L" | **1,6 L** (sube) | 7 | T17 → "No" → T5 |
| Sexo no registrado, 70 kg | 2,5 L (`round(2,45 × 4)/4`) | 2,45 L / "2.5L" / 10 vasos / "2.5 L" | **1,6 L** | 7 | T17 → "No" → T5 |
| Insuficiencia renal (mujer, 60 kg) | 2,0 L, con recordatorio si activó "agua" | igual que el primer caso | **Sin meta**: T1 en lugar de la cifra, sin recordatorios | — (P5) | T6 (sin T17) |
| Insuficiencia cardíaca (hombre, 80 kg) | 2,75 L (la condición no existe hoy) | igual que el segundo caso | Responde **"Sí"** a T17: **sin meta**, T1, sin recordatorios. El ayuno no cambia | — (P5) | T17 → "Sí" → T6 |

## Casos borde
- **Antes de que cargue el perfil:** hoy el estado arranca en 2,5 L (`hydration_notifier.dart:42`) y puede verse un instante. Mientras no haya perfil, ninguna pantalla muestra una cifra de meta. Lo mismo en Análisis (`pillar_analysis_feedback_sections.dart:102` deja de usar 2,5 L).
- **Pregunta pendiente y widget o reloj:** mientras la persona no abre la app, el widget y el reloj muestran lo último que la app escribió. Al abrir, la app recalcula con la regla y muestra T17. Si responde "Sí", el widget pasa a 3 pilares y el reloj deja de recibir la meta en la siguiente escritura (el mismo refresco de SPEC-326). Entre abrir la app y responder, el widget puede mostrar la cifra nueva durante unos segundos; se acepta.
- **Tiene insuficiencia renal y responde "Sí":** no aplica, porque con una condición ya declarada no se pregunta (R4, paso 1).
- **Tiene insuficiencia renal sin declarar y responde "Sí":** se guarda la nueva condición, no "Insuficiencia renal". El efecto en la meta es el mismo; el ayuno no cambia (la renal tampoco lo bloquea hoy: es de `DisclaimerOnlyFlags`). *Detalle aceptado (revisión 3):* Perfil → aviso de salud muestra marcada "Insuficiencia cardíaca o te indicaron limitar líquidos" aunque la causa sea renal; el título incluye "te indicaron limitar líquidos", así que la etiqueta es correcta, y el efecto (sin meta ni recordatorios) también.
- **Responde "No" por error:** puede marcar la condición después en Perfil → aviso de salud (CA-28). T1 aparece en T5 y en "Mis objetivos" para todos (riesgo R6).
- **Responde "Sí" por error:** T6 le dice que puede cambiarlo en Perfil → Condiciones médicas. Al desmarcar la condición ahí (CA-28), la meta vuelve en todas las pantallas y el recordatorio vuelve solo si tiene activado el tipo "agua" (CA-21). El aviso de migración no se repite: ya se guardó `noticeSeenAt`.
- **Meta ajustada a mano antes de la migración:** se reemplaza (decisión 2). El valor anterior queda en el registro (P8). El aviso dice dónde ajustarla.
- **La persona ajusta la meta en otro teléfono justo después de migrar:** gana su ajuste, porque ya tiene regla 2. La migración no vuelve a correr.
- **Dos teléfonos con la pregunta abierta a la vez:** si responde "Sí" en uno y "No" en el otro, gana la condición: "Sí" agrega el literal a `pathologies` y "No" no escribe nada en `pathologies`, así que no puede quitarla.
- **Cambia el sexo en Perfil:** P9.
- **Varios ciclos el mismo día:** la meta no depende del ciclo; el conteo de lo bebido sigue anclado al ciclo (SPEC-149.2) y no cambia.
- **Zona horaria y medianoche:** la meta no depende de la hora. El aviso usa la hora del servidor en el registro; nada se calcula con la hora local.
- **Semana de transición:** `daily_summary` guarda el progreso de agua (0–1), no los litros. `goal_progress_computer.dart:71` reconstruye los litros multiplicando por la meta: los días anteriores a la migración se reconstruyen con la meta nueva, así que el promedio de la semana en "Mis objetivos" puede salir distinto de lo que se bebió durante hasta 7 días. No se recalcula el pasado (riesgo R3).
- **Puntajes, rachas e IMR guardados:** no se recalculan. Desde la migración, con el mismo consumo, la mayoría de personas cumple antes la meta (baja de 2,0–2,8 L a 1,6–2,0 L); quien pesaba menos de 46 kg ve su meta subir.
- **Registro en el sitio sin pasar por el onboarding de la app:** entra como perfil incompleto, pasa por el paso 0 versión 3 y no tiene meta guardada; usa la regla (CA-11, CA-16).
- **Condición declarada en el sitio:** el sitio guarda `profile.pathologies`, no `pathologies` (ver SPEC-328); esta SPEC solo lee `pathologies`. Queda fuera de alcance.
- **Persona con "Sarcopenia severa o fragilidad (>75 años)":** no es condición de líquidos; usa la regla (ESPEN recomienda justo esa cantidad para mayores).
- **El reloj ya alcanzó la meta en vasos pero la app no** (o al revés): P6.
- **Dos cuentas en el mismo iPhone:** la marca y la respuesta son por cuenta (CA-15).
- **Desinstalar y volver a instalar:** la marca está en Firestore, no en el teléfono; no se repite el aviso.

## Cambio en Web_Site (SPEC hermana)

La regla 3 de `CLAUDE.md` exige que el IMR coincida. Hoy **ya no coincide**: el sitio usa 3 L fijos y la app usa la meta personal (35 ml/kg o la de "Mis objetivos"). Con esta SPEC y su hermana, los dos usan la regla por sexo.

La SPEC hermana en `~/Proyectos/Web_Site/metamorfosis-web` debe:
1. Crear una sola función pura en `src/lib/imr/` que devuelva la meta de bebida por sexo del quiz: `female` → 1,6; `male` → 2,0; ausente u otro → 1,6. **Recibe el sexo tal como llega, antes de la conversión de `src/pages/api/calculate-imr.ts:66`** (hoy todo lo que no es `female` pasa a `male`); un sexo no registrado da 1,6, no 2,0 (S6).
2. Usarla en `src/lib/imr/quizImr.ts:52` (hoy `hydrationGoal: 3`) y como valor por defecto en `src/lib/imr/engine.ts:244` (hoy `?? 3`). `src/utils/imr-engine.ts:78` (`hid = min(1, litros / meta)`, 10 % del bloque C) no cambia de fórmula.
3. Decidir qué hace `src/pages/api/calculate-imr.ts:72` con un `hydrationGoal` que mande el cliente. Propuesta para esa SPEC: ignorarlo y usar la regla, para que nadie pueda volver a 3 L.
4. **Si el sitio llega a recibir "no aplica"** (hoy no lee condiciones), el bloque Conducta se calcula sin hidratación y con los otros pesos divididos entre 0,90, igual que la app (P4, CA-27). La función del sitio implementa ese reescalado aunque hoy no se use, para que los casos compartidos pasen en los dos repos (S7).
5. Actualizar fixtures y pruebas del IMR, y agregar un archivo de casos compartido con la app (sexo tal como llega, condición sí/no, litros bebidos, componente de hidratación esperado, bloque Conducta esperado), como `liters_format_cases.json` de SPEC-326.
6. Revisar si algún texto del quiz o del blog dice 3 L o 35 ml/kg como meta (fuera del IMR), y corregir `src/lib/imr/weakPillar.ts:150-152` ("0.5 L al despertar… termogénesis"), que no tiene fuente (S10).

**Qué pasa con el IMR de quien ya tiene uno.** El componente de hidratación es `min(1, litros / meta)` con peso 0,10 en Conducta, que pesa 0,25 en el total: **cada punto de ese componente vale 2,5 puntos de IMR**. Al bajar la meta, el componente sube o se queda igual (nunca baja para quien pasa de 3 L a 1,6/2,0):
- Sitio, mujer que bebe 1,5 L: de 1,5/3 = 0,50 a 1,5/1,6 = 0,94 → **+1,1 puntos**. El máximo para una mujer es +1,2 (bebiendo 1,6 L o más); para un hombre, +0,8 (bebiendo 2,0 L o más).
- Sitio, sexo no registrado que bebe 1,6 L: con la conversión actual a `male` daría 1,6/2,0 = 0,8; con S6, 1,6/1,6 = 1,0 (+0,5 puntos de diferencia entre las dos lecturas).
- App: depende de la meta vieja; por ejemplo, hombre de 80 kg que bebe 2,0 L: de 2,0/2,75 = 0,73 a 1,0 → +0,7 puntos. Mujer de 45 kg que bebe 1,5 L: de 1,0 a 0,94 → −0,2 puntos.
- Un IMR cerca del límite de zona puede cambiar de zona (por ejemplo, de 74 "Funcional" a 75 "Eficiente"). Los IMR guardados (`imr_history`, resultados del quiz) no se recalculan; el cambio aparece en el próximo cálculo.
- Las dos SPEC deben publicarse la misma semana. Mientras tanto, la diferencia entre app y sitio es la de hoy.

## Lo que revisa ciencia-coherencia (tercera revisión)
1. Que B1–B6 y el bloqueante de T5 de la segunda revisión quedaron resueltos como dicen las dos tablas de revisión.
2. T1 (revisión 3) con sus tres fuentes, y la fuente de los CDC de R6.
3. T5 (S2), T6 (S3), T13, T14, T15, T16 y T17, en especial que la pregunta T17 sea clara para 55+ y no clínica.
4. La regla del deslizador (P1: mínimo = la regla, por el "al menos" de ESPEN).
5. El reescalado ÷0,90 y la exclusión de las dos penalizaciones de coherencia (CA-27), en app y sitio.
6. Las referencias completas con DOI primario (R6).
7. Que ningún texto que queda (pool de recordatorios, coaching, Análisis) prometa efectos sin fuente.
8. La enmienda V4.1 de SPEC-326 (widget con 3 pilares).

## Fuera de alcance
- Ajustar la **cifra** de la meta por calor, ejercicio, peso o edad (decisión 1). T1 menciona el calor y el ejercicio solo como consejo, sin cifra.
- El sitio `Web_Site` (va en la SPEC hermana).
- Cambiar el horario o la cantidad del recordatorio diario de agua, y sus textos, salvo los dos de T16 y no programarlo con la condición.
- Guardar litros en `daily_summary` o recalcular días, rachas, puntajes o IMR pasados.
- El error del reloj que suma 250 L en lugar de 0,25 L (H1).
- Leer condiciones declaradas en el sitio (`profile.pathologies`).
- Cambiar `FastingEligibility.assess` o los topes del ayuno.
- Rediseñar Perfil → aviso de salud más allá del botón de "Condiciones actualizadas" (P2) y los tamaños de letra (CA-24).
- Borrar campos o documentos de Firestore.
- Android.

## Restricciones
- **Legibilidad 55+:** textos nuevos y cambiados a 14 pt o más, opacos, sin gris; la pregunta y el aviso con botones de 44 × 44 pt o más; "Sí" y "No" del mismo tamaño; legible con el texto más grande del sistema y con VoiceOver (que lea título, pregunta o cuerpo, T1 y botones, en ese orden). La pantalla Perfil → aviso de salud sube a 14 pt (CA-24).
- **Coherencia con el sitio:** la meta y el reescalado sin hidratación son la misma función en los dos repos (SPEC hermana); los casos compartidos se prueban en los dos.
- **Datos de salud:** el sexo, las condiciones, la respuesta a T17 y los litros no salen del documento del usuario: ni logs, ni Analytics, ni Crashlytics (CA-17). El registro de la migración vive solo en `users/{uid}` (Ley 1581: dato de salud del titular, finalidad la misma de la app). La marca de "agua no aplica" del widget es un dato de salud en el App Group: se documenta en la enmienda del ADR 0001 (SPEC-326 V4.1).
- **Dominio puro:** la función de R1, el cálculo de vasos y el reescalado del IMR no importan Flutter, Firebase ni Riverpod, y no leen la hora.
- **Esquema:** campos nuevos en `users/{uid}` (marca de regla y registro) y un literal nuevo en `pathologies`. Las reglas de Firestore no cambian. No es un contrato con el sitio (el sitio no los lee).
- **Puerta de publicación:** `docs/RELEASE_CHECKLIST.md` completa, con el veredicto de ciencia-coherencia.

## Riesgos
- **R1. Una pantalla nueva el mismo día** para usuarios existentes (la pregunta y el aviso). Mitigación: es una sola pantalla con una pregunta y un texto corto; los perfiles completos no vuelven a pasar por el paso 0.
- **R2. Quien ajustó la meta a mano la pierde** (decisión 2). Mitigación: el valor anterior queda en el registro (P8) y el aviso dice dónde ajustarla.
- **R3. Promedios de la semana de transición** reconstruidos con la meta nueva (casos borde). Se acepta; dura hasta 7 días.
- **R4. IMR que salta de zona** al publicar (sección Web_Site). Se acepta; es la corrección de una meta sin fuente.
- **R5. Choque con SPEC-326 V4** en el mismo árbol (carga del widget, `watch_state_sync.dart`, `liters_format.dart`) y con la enmienda V4.1. Mitigación: SPEC-332 se implementa después de que flutter-dev cierre los commits de V4, sobre su HEAD; V4.1 va en los commits de SPEC-332.
- **R6. Personas que no saben que deben limitar líquidos** responden "No". Mitigación: T1 aparece en T5 y en "Mis objetivos" para todos, y la condición se puede marcar después en Perfil (CA-28).
- **R7. El lado nativo del reloj no existe** (revisión 3): el canal `elena/watch_connectivity` no tiene código nativo ni app de reloj en `ios/`. R3, P5 y P6 cambian solo la función de Dart (`watch_state_sync.dart`) y sus pruebas; la marca `hydrationGoalApplies: false` queda como contrato para un reloj futuro, que necesitará su propia SPEC. Por lo mismo, H1 (un toque que suma 250 L) no puede ocurrir hoy.

## Pruebas

**Existentes que cambian (en el mismo commit que la regla):** las de `pillar_goal_resolver`, `goal_suggestion_engine` (agua), `goal_progress_computer` (litros reconstruidos), `last_week_hydration_provider` / `hydration_weekly_computer` (meta), `watch_state_sync` (vasos), `health_disclaimer` (5 → 6 condiciones, versión 3, texto de "Insuficiencia renal"), `hydration_weekly_insight` y `weekly_coaching_insight` (textos), `cycle_feedback` (textos), `hydration_message_pool` (dos textos), las de la tarjeta de Análisis si existen, y las que fijan "2.0 L" o "2.00 L/día" en pantallas.

**Nuevas** (deben fallar sin el cambio; anotarlo en el registro de verificación):
1. Dominio R1: CA-1, CA-2, CA-3 (tabla de sexo × peso × edad × condición × meta guardada × regla).
2. Vasos: CA-5.
3. Búsquedas: CA-4, CA-6, CA-23.
4. **Todas las pantallas, misma cifra (CA-7):** una prueba que monta cada superficie, incluida Análisis → hidratación, con los 6 casos de la tabla "Casos" (usuarios de prueba inventados, sin datos reales) y compara la cifra de meta contra la de la función de R1, carácter por carácter. Con condición, comprueba T1 y la ausencia de cifra. Se suma a `test/router/todas_las_pantallas_test.dart` o va al lado, sin romperlo.
5. Mis objetivos y progreso: CA-8, CA-9.
6. Migración y aviso con Firestore falso y reloj inyectado: CA-10 a CA-16, contando escrituras; los dos caminos de T17 y el cierre de la app con la pregunta pendiente.
7. Privacidad: CA-17 (los logs y eventos capturados no contienen litros, sexo, condiciones ni la respuesta).
8. Seguridad: CA-18 (todas las combinaciones de `assess` iguales), CA-19 a CA-22 (servicio de notificaciones falso), CA-28 (documento antes y después).
9. Textos y legibilidad: CA-24 (texto grande, incluida Perfil → aviso de salud); fuentes: CA-25.
10. IMR y coherencia: CA-26, CA-27, con el archivo de casos compartido con el sitio.
11. Widget: las pruebas de la enmienda V4.1 de SPEC-326.

## Protocolo de no regresión
1. Antes de tocar `lib/`: `flutter test` completo en verde, número de pruebas anotado.
2. Caracterización primero, en verde con el código de hoy: la meta que hoy sale en Hoy, la tarjeta semanal, Análisis y el reloj para los cuatro casos sin condición (documenta las cifras distintas); `assess` con las 5 condiciones actuales; qué hace hoy el botón "Condiciones actualizadas" con perfil completo (rebota a `/dashboard`). La primera se cambia en el mismo commit que la regla; la de `assess` debe seguir en verde.
3. Pruebas nuevas vistas en rojo antes del cambio.
4. `git diff --stat` contra la base: solo los archivos del plan.
5. ciencia-coherencia sobre la sección de textos, el IMR y la enmienda V4.1; qa-auditor sobre todos los commits.
6. Prueba manual de Carlos en TestFlight, con la cuenta de prueba de SPEC-330: cuenta con meta vieja ("No" en T17: T5 y cifra nueva en todas las pantallas; "Sí": T6, sin cifra, widget con 3 pilares y sin recordatorio), sin red, cambio de cuenta, con "Insuficiencia renal" (T6 sin pregunta), Perfil → aviso de salud con perfil completo, texto grande y VoiceOver. No hay prueba manual del reloj: no existe app de reloj (R7).
7. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.

## Publicación
- 1.0.2, rama `spec-326-widget`, junto con SPEC-326 (con V4.1) y SPEC-331 (decisión 4). Commits con prefijo `SPEC-332:`.
- Puerta completa de `docs/RELEASE_CHECKLIST.md`.
- La SPEC hermana de `Web_Site` se publica la misma semana.

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. Deslizador de "Mis objetivos".** Hoy va de 1 a 4 L en pasos de 0,25 L y ±25 % de la sugerencia; 1,6 no está en la rejilla. → Por defecto (revisión 2): **pasos de 0,1 L y valor mínimo = la regla del sexo** (1,6 L mujeres y no registrado, 2,0 L hombres), porque ESPEN dice "al menos". Máximo sin cambio de lógica: +25 % (2,0 L mujeres, 2,5 L hombres). Una meta ajustada menor que la regla (por ejemplo, tras cambiar el sexo) se trata como la regla (R1, CA-3). Alternativa: permitir bajar de la regla con T1 visible.
- **P2. Versión del aviso de salud y perfiles completos.** Subir `kHealthDisclaimerVersion` a 3 solo alcanza a quien entra al onboarding (L21). → Por defecto: **se sube a 3** para personas nuevas y perfiles incompletos; los perfiles completos declaran la condición en T17 (R4). Además, en Perfil → aviso de salud, con perfil completo y versión menor que 3, el botón de "Condiciones actualizadas" abre **solo el paso 0** y al aceptar escribe únicamente los campos de CA-28; nunca lleva al resto del onboarding ni sobrescribe datos. El texto del aviso cambia a "Revisa las condiciones actualizadas" con un botón visible "Revisar" de 44 × 44 pt (hoy es una flecha sola y dice "Volveremos a pedirte aceptación cuando abras la próxima sección", que no ocurre con perfil completo). Alternativa: ocultar ese aviso a los perfiles completos y depender solo de T17.
- **P3. Con la condición, ¿se puede registrar agua?** → Por defecto: **sí**. El pilar muestra lo bebido ("1,25 L") con T1 debajo, sin meta, sin anillo de avance y sin check.
- **P4. Con la condición, ¿qué pasa con la racha, el puntaje del día, el día de descanso, el IMR y la coherencia?** → Por defecto: **el agua queda fuera** (no suma ni resta). La racha y el día de descanso no la exigen; el puntaje del día se calcula con los demás pilares; en el IMR, el bloque Conducta se calcula sin hidratación y con los otros pesos reescalados (divididos entre 0,90), igual en el sitio; la coherencia no aplica **ninguna** de las dos penalizaciones por agua: −0,15 por hidratación < 50 % (`coherence_engine.dart:53`) y −0,10 por ayuno > 16 h con hidratación < 0,6 (`:62`). "No aplica" nunca se modela como meta 0 (CA-27). Alternativa: contar el agua como cumplida; es más simple, pero sube el IMR sin dato.
- **P5. Con la condición, widget (SPEC-326) y reloj.** → Por defecto: el widget cuenta **"X de 3"** metas, sin Agua, según la **enmienda V4.1 de SPEC-326** (contrato compatible, vistas de 3 pilares, VoiceOver "2 de 3", capturas). Para el reloj, la función de Dart no manda meta en vasos y manda la marca explícita `hydrationGoalApplies: false` de R7, nunca una meta 0. No hay app de reloj que la lea hoy (R7).
- **P6. Vasos bebidos en el reloj.** Hoy cuenta registros, no litros: un registro de 500 ml cuenta como 1 vaso. → Por defecto: **vasos bebidos = floor(ml bebidos / 250)**, y el reloj marca la meta cumplida cuando la app la marca (no por vasos). Así nunca dice "cumplida" antes que Hoy.
- **P7. ¿A quién se le muestra el aviso?** → Por defecto (revisión 2): **a todas las personas con perfil completo que migran**, al menos con la pregunta T17. Si responden "No" y la cifra visible no cambia (por ejemplo, hombre con 2,0 L guardados), el aviso se cierra sin T5.
- **P8. ¿El registro guarda el valor anterior?** → Por defecto: **sí**, solo en `users/{uid}` (nunca en logs ni Analytics), para poder explicar o revertir un caso. La respuesta a T17 no se guarda en el registro; si es "Sí", queda en `pathologies`.
- **P9. Si la persona cambia el sexo en Perfil después de migrar.** → Por defecto: si la meta guardada es igual a la regla del sexo anterior (nunca la ajustó), se cambia a la del sexo nuevo; si la ajustó, se respeta, salvo que quede por debajo de la regla nueva (P1). Sin aviso.
- **P10. Consumo inventado y punto de partida.** La sugerencia guarda 1,5 L "sedentario" como valor de partida (`goal_suggestion_engine.dart:664-665`), sin fuente, y eso deforma el progreso (L10). → Por defecto: se quita la cifra y la etiqueta "Nivel estimado (sin registro)"; el punto de partida de la meta de agua es 0 (también en la migración) y el progreso es litros ÷ meta en todas las pantallas (CA-9).
- **P11. Cuerpo de la nueva condición en el paso 0.** Carlos dio el título. → Por defecto: T13, sujeto a ciencia-coherencia. Ícono: un corazón con contorno.
- **P12. ¿Qué cuenta como "recordatorio de agua"?** → Por defecto: además de la notificación diaria y la de "más tarde", con la condición tampoco aparecen las tarjetas y mensajes que invitan a beber más: coaching "Te falta agua hoy" e "Hidrátate mientras ayunas", preguntas interactivas de agua, insight semanal de agua como pilar débil (incluida la acción de `weekly_coaching_insight.dart:60`), pendientes del ciclo de agua, el insight de hidratación baja con ejercicio alto (`cycle_feedback.dart:257-261`) y los textos de meta de la tarjeta Análisis → hidratación (queda según T14). Los logros de agua tampoco aparecen.
- **P13. ¿El IMR usa la meta ajustada o la regla?** Hoy el IMR de la app usa la meta personal; el sitio no conoce los ajustes. → Por defecto: **la regla por sexo**, para que app y sitio den el mismo IMR con los mismos datos (regla 3). Hoy, la racha y los pilares usan la meta ajustada.
- **P14. Frase de seguridad (T1).** Carlos dio "Con calor o ejercicio, bebe según tu sed"; ciencia-coherencia la marcó como bloqueante (B1). → Por defecto: **el texto nuevo de T1**. Carlos puede cambiarlo; cualquier texto nuevo vuelve a ciencia-coherencia.
- **P15. T1 en la tarjeta del pilar de agua en Hoy.** Con una condición de líquidos, la tarjeta muestra T1 completo (68 palabras) a 14 pt o más y legible con el texto más grande del sistema (CA-19, CA-24). ¿Cabe así en la tarjeta o se prefiere una versión corta? → Por defecto: **T1 completo**. Si no cabe en la tarjeta, se muestra una línea "Sigue la indicación de tu médico" y, al tocarla, se abre T1 completo. Esa versión corta tendría que volver a ciencia-coherencia antes de implementarse.

## Hallazgos (fuera de alcance, para que Carlos decida)
- **H1.** El reloj encola agua con 250,0 por defecto (`watch_action_handler.dart:33`) y `addWater` lo trata como litros: un toque podría sumar 250 L. Ya anotado en SPEC-326 V4. Hoy no puede ocurrir, porque no hay app de reloj que envíe esa acción (R7); queda para la SPEC de un reloj futuro.
- **H2.** *Resuelto en la revisión 2 con T16* (`hydration_message_pool.dart:74-76` y `:108-109`).
- **H3.** Perfil muestra "Femenino" para cualquier sexo que no sea `M` (`biometricos_detail_screen.dart:189`), y el gráfico de composición corporal da `M` por defecto (`body_composition_trend_chart.dart:92`). Con esta SPEC, un sexo no registrado recibe 1,6 L, coherente con lo que muestra Perfil, pero no con el gráfico.
- **H4.** `goal_progress_computer.dart:66-69` reconstruye horas de sueño con 8 h fijas, igual que hacía con el agua.
- **H5.** *Resuelto en la revisión 2 con T15* (texto de "Insuficiencia renal").
- **H6.** Los cuerpos de las otras condiciones del cribado usan lenguaje técnico ("triggers de recaída", "régimen de crecimiento, no de resiliencia", `health_disclaimer.dart:83, 97`). Esta SPEC solo sube su tamaño de letra (CA-24); el texto queda para otra SPEC.

---

## Plan técnico (orientativo, no es requisito)

**Dominio** (`lib/src/features/hydration/domain/meta_de_bebida.dart`, puro):
```dart
const int kReglaMetaBebida = 2;

sealed class MetaDeBebida {}
class MetaEnLitros extends MetaDeBebida {
  final int ml;            // 1600, 2000 o el ajuste (nunca menor que la regla)
  final bool ajustada;
  int get vasos => (ml + 249) ~/ 250;
}
class MetaNoAplica extends MetaDeBebida {
  final String condicion;  // la constante guardada en pathologies
}

MetaDeBebida metaDeBebida({
  required String sexo,
  required List<String> condiciones,
  double? metaGuardadaLitros,
  bool metaGuardadaActiva = false,
  int? reglaGuardada,
});
```
Trabajar en ml enteros evita los errores de coma flotante en vasos y en el formato. La lectura tolerante del sexo puede compartirse con `protein_target_service.dart:68-76`. `MetaNoAplica` obliga a cada consumidor a tratar el caso con un `switch` exhaustivo, lo que impide pasar una meta 0 por descuido (CA-27).

**Bordes.** `PillarGoalResolver.hydrationLiters` pasa a envolver `metaDeBebida` (o se reemplaza por un provider `metaDeBebidaProvider` que lean todos). `last_week_hydration_provider`, `goal_progress_computer`, `goal_for_chart_provider`, la tarjeta de Análisis, `watch_state_sync`, la carga del widget y `metabolic_state_builder` leen ese provider. `HydrationState` agrega "sin meta" y deja de arrancar en 2,5. `metabolic_state_builder` pasa a `CoherenceEngine.calculate` un nivel de hidratación opcional (nulo = no aplica) en lugar de 0.

**Cribado.** `DisclaimerOnlyFlags.restriccionLiquidos = 'Insuficiencia cardíaca o te indicaron limitar líquidos'` (una sola constante, igual al título; S5), nueva entrada en `kHealthDisclaimerConditions`, `kHealthDisclaimerVersion = 3`. Una ruta propia para el paso 0 en modo revisión (perfil completo), que reutiliza el widget del paso 0 del onboarding y escribe solo los campos de CA-28.

**Migración** (`hydration/application/migracion_meta_bebida.dart`): recibe el repositorio de metas, el documento del usuario y un reloj inyectado. Una sola escritura `update` con `goals.hydrationLitersPerDay.targetValue`, `.startValue`, `hydrationGoalRule` y `hydrationGoalMigration {from, to, at: serverTimestamp, platform, noticeSeenAt}`. La respuesta "Sí" de T17 se escribe con `FieldValue.arrayUnion` sobre `pathologies` (no reemplaza la lista). La dispara el mismo punto que hoy recalcula la meta en `HydrationNotifier._init`, una vez por cuenta y por sesión. El aviso lee `noticeSeenAt`.

**Recordatorios.** `NotificationScheduler.scheduleHydrationReminders` recibe la meta resuelta y sale sin programar si es `MetaNoAplica`. Al guardar `pathologies` con la condición (paso 0, Perfil o T17), se cancela el rango 400–450.

**Reloj.** Solo `watch_state_sync.dart` y sus pruebas: vasos con `ceil` (R3), vasos bebidos por ml (P6) y, sin meta, sin llave de meta en vasos y con `hydrationGoalApplies: false` (R7). No se crea código nativo.

**Orden de commits** (cada uno con `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde):
1. `SPEC-332: SPEC aprobada` (con la enmienda V4.1 de SPEC-326).
2. `SPEC-332: caracterización de la meta de agua`.
3. `SPEC-332: meta de bebida por sexo (dominio)`.
4. `SPEC-332: todas las pantallas usan la misma meta y el mismo formato` (incluye Análisis).
5. `SPEC-332: vasos del reloj`.
6. `SPEC-332: condición de líquidos en el cribado y sin recordatorios` (incluye Perfil → aviso de salud y 14 pt).
7. `SPEC-332: migración de metas guardadas, pregunta de líquidos y aviso`.
8. `SPEC-332: widget sin agua con la condición (SPEC-326 V4.1)`.
9. `SPEC-332: textos con fuente e IOM/ESPEN/CDC`.
10. `SPEC-332: IMR y coherencia sin hidratación cuando no aplica`.
11. `SPEC-332: registro de verificación`.

**Comandos para Carlos al terminar** (regla 6), propuesta:
```bash
cd ~/Proyectos/ElenaApp/elena_app-spec326
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test test/features/hydration/ test/features/goals/ test/features/auth/ test/core/ test/features/streak/ test/features/analysis/ test/features/metabolic_cycle/ test/features/coaching/ test/features/home_widget/
flutter test test/router/todas_las_pantallas_test.dart
flutter test
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```
El último paso compila el .ipa y solo se corre con `docs/RELEASE_CHECKLIST.md` completo. Las pruebas de Swift del widget (`ElenaWidgetTests`) se corren desde Xcode, como en SPEC-326.
