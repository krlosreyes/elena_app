# SPEC-332 — Meta de agua con fuente: 1,6 L mujeres, 2,0 L hombres, y sin meta si hay que limitar líquidos

Estado: **APROBADA en lo decidido por Carlos el 10-dic-2026** (decisiones 1 a 4). Lo demás es propuesta y va en "Preguntas abiertas", cada una con su valor por defecto · Prioridad: ALTA (cifra de salud sin fuente en todas las pantallas; seguridad en insuficiencia renal y cardíaca) · Versión: **1.0.2**, junto con SPEC-326 (widget) y SPEC-331 (sueño), rama `spec-326-widget` · Revisión de ciencia-coherencia: **obligatoria** (cifra de salud, textos de salud, cribado e IMR) · Requiere SPEC hermana en `Web_Site` (sección "Cambio en Web_Site").

Base: informe de ciencia-coherencia del 10-dic-2026. Relacionadas: SPEC-14 (objetivos), SPEC-150 (hidratación y recordatorios), SPEC-154/168 (progreso de objetivos y gráficos), SPEC-161/190 (tarjeta semanal), SPEC-67/70.5 (hidratación en el IMR), SPEC-76 (aviso de salud versionado), SPEC-307 (metas del onboarding), SPEC-317/328 (cribado y decisiones de salud), SPEC-326 V4 (formato único de litros y widget), SPEC-330 (emulador y cuenta de prueba).

Líneas citadas: worktree `elena_app-spec326`, rama `spec-326-widget`, el 10-dic-2026. flutter-dev trabaja en SPEC-326 V4 en el mismo árbol; las líneas de `watch_state_sync.dart`, de la carga del widget y de `liters_format.dart` pueden moverse.

## Decisiones de Carlos (10-dic-2026)
1. **Regla nueva de la meta de bebida:** mujeres **1,6 L/día**, hombres **2,0 L/día**. Fuentes: EFSA NDA 2010 (EFSA Journal 2010;8(3):1459; agua total 2,0 L mujeres y 2,5 L hombres, mismos valores para mayores) × 0,8 (IOM/National Academies 2004: cerca del 80 % del agua viene de bebidas), y la guía ESPEN de nutrición e hidratación en geriatría (Volkert et al., Clin Nutr 2019;38:10-47, y guía práctica 2022, Clin Nutr 41:958-989: ofrecer al menos 1,6 L de bebidas a mujeres y 2,0 L a hombres mayores, salvo condición clínica). **Sin peso ni edad.** Sexo no registrado u otro: **1,6 L**. Se guardan cifras exactas. El reloj usa **ceil(meta / 0,25)** vasos. Sin ajuste por calor ni ejercicio: frase "bebe según tu sed". **Se retira 35 ml/kg** (no tiene fuente).
2. **Metas ya guardadas: se cambian todas** a la regla nueva (migración), aunque no se puede distinguir quién la ajustó a mano. Esta SPEC define cómo (al abrir la app o con una función en la nube, idempotente, con registro), sin datos reales en pruebas, y qué ve la persona: un aviso breve de que su meta cambió y por qué, con la frase de seguridad.
3. **Seguridad.** Con "Insuficiencia renal" en el cribado, la meta de agua no se activa, se muestra la frase de seguridad en lugar de la cifra y no hay recordatorios de agua. Se agrega al cribado **"Insuficiencia cardíaca o te indicaron limitar líquidos"** con la misma regla y **sin bloquear el ayuno**. Frase de seguridad (literal): "Si tu médico te indicó limitar los líquidos (por ejemplo, por el corazón o los riñones), sigue su indicación: esa cantidad manda sobre esta meta. Con calor o ejercicio, bebe según tu sed."
4. **Publicación:** 1.0.2, junto con SPEC-326 y SPEC-331, en la rama `spec-326-widget`. Es una excepción de Carlos al congelamiento de la 1.0.2.

Además, del encargo: el texto "Tu cuerpo necesita…" pasa a "Referencia para adultos: 1,6 L al día en bebidas (EFSA)"; se reutiliza en todas las pantallas el formateador de litros de SPEC-326 V4 (coma decimal, 1 decimal si es exacto y 2 si no); se agregan IOM 2004 y ESPEN 2019/2022 a las fuentes; y se corrigen los textos sin fuente del inventario.

## Problema (verificado en el código)

Hoy hay **cuatro cálculos distintos** de la meta de agua, ninguno con fuente, y cada pantalla la escribe con su propio formato. La misma persona puede ver 2,0 L en Hoy, 2,1 L en la tarjeta semanal y 8 vasos en el reloj.

### Dónde se calcula, se muestra o se usa la meta

| # | Lugar | Qué hace hoy | Decisión |
|---|---|---|---|
| L1 | `goals/application/pillar_goal_resolver.dart:33-41` | Meta activa de "Mis objetivos"; si no hay, peso × 0,035 con 2 decimales y 75 kg si no hay peso | **Entra**: llama a la función única (R1) |
| L2 | `goals/application/goal_suggestion_engine.dart:656-678` | Sugerencia `round(peso × 0,035 × 4) / 4`, tope 1–4 L, `shouldActivate: true`, consumo actual inventado 1,5 L "sedentario" (`:664-665`), texto "Tu cuerpo necesita X L/día: 35 ml × N kg… transporte de cetonas… reduce el cortisol" (`:671-674`). Cabecera `:7` y `:658` dicen "35 ml × kg" | **Entra**: R1, T2, T3, P10 |
| L3 | `onboarding/application/onboarding_goals_controller.dart:72-94, 127-` | El onboarding guarda la sugerencia de L2 como meta activa para todos | **Entra**: guarda la regla nueva y la marca de regla (CA-16) |
| L4 | `hydration/application/last_week_hydration_provider.dart:19-24` | Tarjeta semanal: peso × 0,035 en bruto, 2,5 L sin peso. **Ignora "Mis objetivos"** | **Entra**: R1 |
| L5 | `goals/application/goal_progress_computer.dart:24-33, 47, 71` | Reconstruye los litros de la semana con peso × 0,035 en bruto. **Ignora "Mis objetivos"** | **Entra**: R1 |
| L6 | `hydration/application/hydration_notifier.dart:42, 52-53, 96-106, 145-153` | Estado inicial 2,5 L; `goalFormatted` y `currentFormatted` con `toStringAsFixed(1)` (punto) | **Entra**: R1, R2, sin 2,5 L de arranque (casos borde) |
| L7 | `dashboard/presentation/widgets/hydration_pillar_card.dart:31, 42` | Hoy: "1.2 L" y "/ 2.0 L" (punto) | **Entra**: R2, R4 |
| L8 | `auth/presentation/widgets/todays_progress_section.dart:113-114` | "1.2L de 2.0L sugeridos" | **Entra**: R2, R4 |
| L9 | `goals/presentation/goal_setup_screen.dart:346-347, 369-378, 392-393`; `goals/domain/user_goal.dart:106-107, 126-127, 145-146` | "2.00 L/día"; deslizador ±25 % de la sugerencia dentro de 1–4 L, pasos de 0,25 L. **1,6 no está en la rejilla**: al mover el deslizador cae en 1,5 o 1,75 | **Entra**: R2, P1 |
| L10 | `goals/domain/user_goal.dart:177-188` (`progress`) | Progreso = (actual − `startValue`) / (meta − `startValue`). Con `startValue` 1,5 (L2) y meta 1,5, el progreso es **siempre 100 %** | **Entra**: P10, CA-9 |
| L11 | `progress/presentation/widgets/goal_progress_section.dart:76-77`; `goals/presentation/goals_progress_dashboard.dart:222`; `goal_progress_computer.dart:152-153` | Progreso y "Casi llegas. Suma N ml más por día." | **Entra**: misma meta (R1) y P10 |
| L12 | `dashboard/presentation/widgets/hydration_weekly_card.dart:121, 146, 182` | "1.4L", "85% del target (2.1L)" | **Entra**: R2, T9 |
| L13 | `analysis/application/goal_for_chart_provider.dart:5, 81`; `analysis_series_providers.dart:459-479` | Línea de meta del gráfico = meta activa; comentario viejo "% vs 2.5 L meta" | **Entra**: R1; comentario corregido |
| L14 | `core/services/watch_state_sync.dart:58-73` | Reloj: meta = `round(meta / 0,25)` vasos; vasos bebidos = **número de registros** (`history.length`), no litros | **Entra**: R3, P6 |
| L15 | Widget SPEC-326 V4 (carga `progress.water`, ml de la meta = `dailyGoalLiters` × 1000) y `hydration/domain/liters_format.dart:1-27` (`formatLiters`) | El widget ya usa el formateador único | **Entra**: misma meta (R1); sin meta si aplica la condición (P5) |
| L16 | `core/engine/metabolic_state_builder.dart:173-179`; `score_engine.dart:251-258, 384-411`; `coherence_engine.dart:35-62` | IMR de la app: hidratación = litros / meta personal (10 % del bloque Conducta). Coherencia: −0,15 si < 50 % de la meta | **Entra**: P4, P13 |
| L17 | `streak/application/streak_notifier.dart:418, 503, 526-527, 602-649`; `streak/domain/rest_day_policy.dart:266, 274`; `analysis/application/daily_summary_provider.dart:135` | Racha, día de descanso y puntaje usan el progreso de agua | **Entra**: misma meta (R1); con la condición, P4 |
| L18 | `core/services/notification_scheduler.dart:666-711`; `hydration_notifier.dart:201-215, 279-288`; `core/providers/notification_provider.dart:180` | Un recordatorio diario de agua (si la persona activó el tipo "agua") | **Entra**: sin recordatorios con la condición (R5) |
| L19 | `coaching/application/orchestrator_generator.dart:50-68`; `coaching/application/interactive_prompt_orchestrator.dart:36, 84`; `metabolic_cycle/domain/cycle_feedback.dart:105-107, 151-157, 257-261`; `analysis/domain/weekly_coaching_insight.dart:42-43, 59-60, 76-77` | Tarjetas y mensajes que invitan a beber; "mañana 2L" fijo | **Entra**: textos (T7–T12) y P12 |
| L20 | `hydration/domain/hydration_weekly_insight.dart:42, 98-125` | "Compromete cetonas y cortisol", "Baja el café y el mate", "Riesgo de retención", "El ayuno saca más agua que la comida", "regula el sistema linfático" | **Entra**: T8 |
| L21 | `auth/domain/health_disclaimer.dart:17-27, 33-46, 71-107` | Cribado de 5 condiciones, versión 2. "Insuficiencia renal" existe con texto de restricción hídrica, pero **la meta de agua no lo lee** | **Entra**: R5, P2, P11 |
| L22 | `science/domain/scientific_source.dart:568-594` | Fuentes de hidratación: EFSA 2010 y Popkin 2010 | **Entra**: IOM 2004, ESPEN 2019 y 2022 (R6) |
| L23 | `shared/domain/models/user_model.dart:26` (`gender`, texto libre); `account_screen.dart:227-229` ('M'/'F'); `canonical_to_legacy_adapter.dart:56-61`; `goal_suggestion_engine.dart:94-96` (no reconoce "hombre"); `protein_target_service.dart:68-76` (lectura tolerante) | El sexo llega con varios formatos | **Entra**: lectura tolerante en R1 |
| L24 | `docs/AUDITORIA_RECOMENDACIONES_ONBOARDING.md:44` | Documenta 35 ml/kg | **Entra**: se actualiza |
| L25 | `firestore.rules:73-78` | `users/{uid}` admite cualquier campo del dueño | Sin cambio (la migración escribe en el documento propio) |
| L26 | Sitio: `src/lib/imr/quizImr.ts:52`, `src/lib/imr/engine.ts:244`, `src/utils/imr-engine.ts:78`, `src/pages/api/calculate-imr.ts:72` | IMR del sitio con meta fija de 3 L; la API acepta `hydrationGoal` del cliente. El sitio no muestra la meta (solo `api/admin/leads.ts:84` lee `profile.goals`, que es otra cosa) | **SPEC hermana** (sección "Cambio en Web_Site") |

## Definiciones
- **Meta de bebida.** Litros al día de bebidas (agua, café, té, leche, caldo y otras) que la app propone. No incluye el agua de los alimentos.
- **Regla vigente.** La de la decisión 1. Se identifica con el número **2** (la regla de 35 ml/kg es la 1).
- **Sexo registrado.** `UserModel.gender` leído sin distinguir mayúsculas ni espacios: hombre = `m`, `h`, `male`, `masculino`, `hombre`; mujer = `f`, `female`, `femenino`, `mujer`. Cualquier otro valor o vacío = **no registrado**.
- **Condición de líquidos.** "Insuficiencia renal" (`DisclaimerOnlyFlags.insuficienciaRenal`) o la nueva "Insuficiencia cardíaca o te indicaron limitar líquidos" presente en `pathologies`.
- **Meta ajustada.** Meta de agua guardada en "Mis objetivos" con la regla 2 (después de la migración o creada con la regla nueva).
- **Vasos.** 1 vaso = 0,25 L (`kHydrationGlassLiters`).

## Propósito
Que toda la app use una sola meta de agua con fuente citable (1,6 L para mujeres y 2,0 L para hombres, a cualquier edad y peso) y la escriba igual en todas partes. Que las personas que deben limitar líquidos no reciban una cifra ni recordatorios que contradigan a su médico. Y que quien ya tenía una meta sepa que cambió y por qué.

## Historias
- Como mujer de 68 años, quiero una meta de agua que venga de una guía para personas de mi edad, para confiar en ella.
- Como persona con insuficiencia cardíaca, quiero que la app no me empuje a beber una cantidad que mi médico me limitó.
- Como persona que usa Elena hace meses, quiero que me avisen si mi meta cambió y por qué, para no pensar que es un error.
- Como Carlos, quiero ver la misma cifra en Hoy, Mis objetivos, la tarjeta semanal, el widget y el reloj, y que el IMR coincida con el del sitio.

## Alcance
1. Una sola función pura de dominio para la meta (R1); todo la usa.
2. Un solo formateador de litros en todas las pantallas (R2).
3. Vasos del reloj con `ceil` (R3).
4. Migración de las metas guardadas, idempotente, con registro y aviso (R4).
5. Seguridad: condición de líquidos, nueva condición en el cribado, sin recordatorios (R5).
6. Fuentes nuevas y textos sin fuente corregidos (R6, textos T1–T12).
7. Documento `docs/AUDITORIA_RECOMENDACIONES_ONBOARDING.md:44`.

## Requisitos

**R1. Una función, una meta.** Una función pura de dominio recibe el sexo, las condiciones declaradas, la meta guardada (si hay) y la regla con la que se guardó, y devuelve:
- **"No aplica"**, con la condición que lo causa, si hay una condición de líquidos (gana sobre todo lo demás).
- Si no, **la meta ajustada**, si existe, está activa y se guardó con la regla 2.
- Si no, **la regla**: 2,0 L si el sexo es hombre; 1,6 L si es mujer o no está registrado.
- Una meta guardada con regla 1 (o sin regla) **se ignora** aunque la migración todavía no la haya reescrito. Así la cifra nueva aparece desde la primera pantalla, también sin red.
- Devuelve también los vasos (R3) y de dónde sale la cifra (regla o ajustada).
No usa peso ni edad. No importa Flutter, Firebase ni Riverpod. Todos los lugares L1–L19 la usan; ningún otro archivo de `lib/` calcula una meta de agua.

**R2. Un formateador.** Toda cifra de litros visible usa `formatLiters` / `formatLitersFromMl` de `hydration/domain/liters_format.dart` (SPEC-326 V4): coma decimal, 1 decimal si es exacta ("1,6", "2,0"), 2 si no ("1,75"). La unidad va separada por un espacio: "1,6 L". No se duplica la lógica.

**R3. Vasos del reloj.** Meta en vasos = `ceil(ml de la meta / 250)`, calculada en mililitros enteros para evitar errores de coma flotante: 1,6 L → 7; 2,0 L → 8; 1,75 L → 7; 2,25 L → 9. Los vasos bebidos, según P6.

**R4. Migración (definida aquí, según la decisión 2).**
- **Dónde:** en la app, al abrir sesión (al iniciar y al volver a primer plano), cuando ya cargaron el perfil y las metas. **No** con una función en la nube. Motivos: (a) la meta solo se ve en la app (el sitio no la lee, L26); (b) no requiere tocar en bloque documentos de producción ni credenciales de administrador; (c) funciona sin red con la caché de Firestore, como el resto de la app (SPEC-206); (d) el aviso se muestra justo cuando la persona ve la cifra nueva. Alternativa descartada: función programada en `elena-functions` que reescribe todos los usuarios. Cubriría a quien no abre la app, pero esas personas no ven la meta, y una escritura en bloque sobre datos reales sale cara si falla.
- **Cuándo aplica:** si `users/{uid}` no tiene la marca de regla o es menor que 2.
- **Qué escribe**, en una sola actualización del documento del usuario:
  - si hay meta de agua guardada: `targetValue` = la regla según el sexo (1,6 o 2,0; con condición de líquidos también se escribe la regla, para que esté lista si la persona quita la condición). `isActive` y `createdAt` no cambian. `startValue`, según P10;
  - la marca de regla = 2;
  - el registro (P8): valor anterior (si había meta guardada), valor nuevo, hora del servidor, plataforma `ios`, y si se mostró el aviso.
  Si no hay meta guardada, no se crea ninguna: solo se escriben la marca y el registro.
- **Idempotente:** con la marca en 2 no se escribe nada. Abrir la app 10 veces escribe una sola vez. Dos teléfonos que migran a la vez escriben los mismos valores.
- **Si falla la escritura** (por ejemplo, un permiso), la pantalla ya muestra la regla nueva (R1) y se reintenta en la próxima apertura. El error se registra sin cifras.
- **Qué ve la persona:** el aviso T5 (o T6 si tiene una condición de líquidos), una vez por cuenta, sobre Hoy, después del paso 0 si la app lo vuelve a pedir (P2). Al tocar "Entendido" se guarda que lo vio y no vuelve a aparecer en ningún dispositivo con red. Si la cifra visible no cambia, según P7.
- **Personas nuevas:** el onboarding guarda la meta con la regla 2 y la marca; no ven aviso.
- **Sin datos reales:** las pruebas usan Firestore falso y, para la prueba manual, el emulador y la cuenta de prueba de SPEC-330. Nunca credenciales de producción (regla 5).

**R5. Seguridad.**
- Se agrega al cribado del paso 0 una sexta condición con el título literal **"Insuficiencia cardíaca o te indicaron limitar líquidos"** y el cuerpo T13 (P11). Se guarda en `pathologies` como las otras del aviso (sin flag de ayuno). **No cambia** `FastingEligibility.assess` ni el tope del ayuno.
- Con una condición de líquidos, R1 devuelve "No aplica" y en **todas** las pantallas de L7–L15 se muestra T1 (frase de seguridad) en lugar de la cifra de meta. No hay deslizador ni interruptor de la meta de agua en "Mis objetivos" ni en el paso de metas del onboarding.
- **Sin recordatorios de agua:** el recordatorio diario no se programa y los pendientes (incluido el de "más tarde", id 450) se cancelan en cuanto se declara la condición. Qué más cuenta como recordatorio, según P12.
- Si la persona quita la condición, la meta vuelve (ajustada o regla) y el recordatorio vuelve a programarse solo si la persona tiene activado el tipo "agua", como hoy.
- Registrar agua, racha, puntaje, IMR y widget con la condición: P3, P4, P5.

**R6. Fuentes.** `scientific_source.dart` agrega IOM 2004, ESPEN 2019 y ESPEN 2022 (categoría hidratación), con autores, año, título, revista y enlace (DOI). EFSA 2010 cambia su `supports` a "Cuánta agua total necesita un adulto al día, también después de los 65 años." Popkin 2010 se conserva como fuente, pero ninguna cifra de meta la cita.

## Textos (exactos; revisión de ciencia-coherencia)

Todos en español neutro, segunda persona, sin voseo, a 14 pt o más, en color opaco (no gris ni blanco con opacidad menor a 0,7), y legibles completos con el texto más grande del sistema (pueden ocupar varias líneas). `{meta}` = la meta formateada con R2, sin unidad ("1,6", "2,0").

- **T1. Frase de seguridad (literal de Carlos).** "Si tu médico te indicó limitar los líquidos (por ejemplo, por el corazón o los riñones), sigue su indicación: esa cantidad manda sobre esta meta. Con calor o ejercicio, bebe según tu sed."
- **T2. Referencia** (reemplaza "Tu cuerpo necesita…"). Mujer o no registrado: "Referencia para adultos: 1,6 L al día en bebidas (EFSA)". Hombre: "Referencia para adultos: 2,0 L al día en bebidas (EFSA)".
- **T3. Explicación en "Mis objetivos"** (debajo de T2, reemplaza el resto de `:671-674`): "Es la misma cifra a cualquier edad y peso. Cuentan todas las bebidas: agua, café, té, leche o caldo." y debajo T1.
- **T4. Pilar de Hoy y "Resumen de hoy"**: "{bebido} L de {meta} L" (por ejemplo, "1,25 L de 1,6 L"). En el pilar, el formato de dos líneas actual con coma: "{bebido} L" y "de {meta} L".
- **T5. Aviso de cambio** (una vez, R4).
  - Título: "Tu meta de agua cambió"
  - Cuerpo: "Ahora es de {meta} L al día en bebidas. Es la referencia para adultos de la Autoridad Europea de Seguridad Alimentaria (EFSA) y de la guía de nutrición para personas mayores (ESPEN). Antes la calculábamos con tu peso; esa fórmula no tenía una fuente sólida."
  - Después: T1.
  - Después: "Puedes ajustarla en Mis objetivos."
  - Botón: "Entendido".
- **T6. Aviso con condición de líquidos** (una vez, R4).
  - Título: "Tu meta de agua"
  - Cuerpo: "Como indicaste que debes cuidar los líquidos, la app ya no te propone una cantidad de agua ni te envía recordatorios para beber."
  - Después: T1.
  - Botón: "Entendido".
- **T7. Insight semanal de coaching** (`weekly_coaching_insight.dart:43`): "Tu hidratación está por debajo de tu meta de agua." Cita (`:77`): "EFSA 2010 + ESPEN 2022".
- **T8. Tarjeta semanal de hidratación** (`hydration_weekly_insight.dart`):
  - Muy baja: título "Esta semana bebiste mucho menos que tu meta." · acción "Empieza con un vaso (250 ml) a media mañana y otro a media tarde. El café, el té y la leche también cuentan." · cita "EFSA 2010 + IOM 2004".
  - Baja: título "Estás por debajo de tu meta de agua." · acción "Suma 2 vasos al día, uno en la mañana y otro en la tarde." · cita "EFSA 2010".
  - En rango: sin cambio.
  - Óptima: título "Excelente. Cumpliste tu meta de agua con constancia." · acción sin cambio · cita "EFSA 2010".
- **T9. Tarjeta semanal, línea de meta** (`hydration_weekly_card.dart:146`): "{pct} % de tu meta ({meta} L)". Promedio y días: "{litros} L".
- **T10. Logros del ciclo** (`cycle_feedback.dart:107`): "Meta de agua cumplida (EFSA 2010)".
- **T11. Pendientes del ciclo** (`cycle_feedback.dart:156`): "Agua: {pct} % de tu meta. Mañana intenta llegar a {meta} L." (hoy dice "mañana 2L" fijo, que contradice la meta de 1,6 L).
- **T12. Coaching durante el ayuno** (`orchestrator_generator.dart:54-56`): razón "Mientras ayunas no recibes el agua de los alimentos; beber ayuda a cubrirla." · cita "· IOM 2004".
- **T13. Cuerpo de la nueva condición del cribado** (propuesta, P11): "Si debes limitar los líquidos, la meta de agua de la app no aplica para ti. Sigue la cantidad que te indicó tu médico."
- **Mensaje de progreso** ("Casi llegas. Suma N ml más por día.", `goal_progress_computer.dart:153`): sin cambio de texto; usa la meta de R1.

## Criterios de aceptación

**Regla (dominio)**
- **CA-1.** La función de R1 devuelve 2,0 L para `M`, `m`, ` male `, `Masculino`, `hombre` y `H`; 1,6 L para `F`, `female`, `Femenino`, `mujer`; 1,6 L para `""`, `otro`, `X` y cualquier otro valor. Una prueba con pesos de 40, 60, 80 y 150 kg (y peso 0) y edades de 18, 58, 75 y 95 años da la misma cifra para el mismo sexo.
- **CA-2.** Con "Insuficiencia renal" o con la nueva condición en las condiciones, devuelve "No aplica" con esa condición, para los tres sexos, con o sin meta guardada, con regla 1 o 2.
- **CA-3.** Con meta guardada activa de 1,8 L y regla 2, devuelve 1,8 L ("ajustada"). Con la misma meta y regla 1 o sin regla, devuelve la regla (1,6 o 2,0). Con meta guardada inactiva, devuelve la regla.
- **CA-4.** Una búsqueda en `lib/` de `0.035` solo encuentra `fasting_ring_painter.dart` (grosor del trazo); de "35 ml", "35ml" y "35 ml/kg", ninguna. Una prueba en `test/` lo fija.

**Vasos y formato**
- **CA-5.** Vasos de la meta: 1,6 → 7; 2,0 → 8; 1,75 → 7; 2,25 → 9; 1,0 → 4; 1,7 → 7; 4,0 → 16 (calculado en ml enteros).
- **CA-6.** Ninguna pantalla de L7–L13 usa `toStringAsFixed` para litros de agua: una prueba de búsqueda sobre esos archivos lo fija. Las cifras usan R2 ("1,6 L", "2,0 L", "1,75 L"); nunca "1.6", "1,60", "2.00" ni "2L".
- **CA-7. La misma cifra en todas las pantallas.** Una prueba recorre, para cada caso de la tabla "Casos" con meta, estas superficies y comprueba que todas muestran la misma meta, carácter por carácter: pilar de Hoy, "Resumen de hoy", "Mis objetivos" (tarjeta de agua), paso de metas del onboarding, Progreso, tablero de objetivos, tarjeta semanal, línea de meta del gráfico de Análisis, datos del widget (ml de la meta) y datos del reloj (vasos de la meta). Para los casos con condición, comprueba que **ninguna** muestra una cifra de meta y que las que muestran texto muestran T1.

**Mis objetivos**
- **CA-8.** La sugerencia de agua es 1,6 o 2,0 según el sexo, con T2 y T3. No aparece "1,5 L" ni "Nivel estimado (sin registro)" (P10). Guardar sin mover el deslizador guarda exactamente 1,6 (no 1,5 ni 1,75). El deslizador, según P1.
- **CA-9.** El progreso de la meta de agua en Progreso y en el tablero de objetivos es litros bebidos ÷ meta, igual que el pilar de Hoy (P10). Mujer de 45 kg con meta 1,6 y 0,8 L bebidos: 50 % en las tres pantallas (hoy, con meta 1,5 y `startValue` 1,5, Progreso muestra 100 % sin beber nada).

**Migración**
- **CA-10.** Usuario con meta guardada 2,75 L, regla ausente, sexo `M`: al abrir la app, `goals.hydrationLitersPerDay.targetValue` pasa a 2,0, la marca de regla a 2 y se escribe el registro con anterior 2,75 y nuevo 2,0. Abrir la app 10 veces más no escribe nada (prueba con contador de escrituras del Firestore falso).
- **CA-11.** Usuario sin meta guardada: no se crea meta; se escriben la marca y el registro sin valor anterior. Hoy muestra la regla.
- **CA-12.** Antes de que termine la escritura (Firestore lento o sin red), Hoy ya muestra la cifra nueva (R1, regla 1 ignorada).
- **CA-13.** El aviso T5 aparece una vez sobre Hoy con la cifra nueva y desaparece con "Entendido". Al cerrar y abrir la app no vuelve. En un segundo teléfono con la misma cuenta y con red, no aparece. Si la persona tiene que pasar de nuevo por el paso 0 (P2), el aviso aparece después y refleja lo que declaró.
- **CA-14.** Si la cifra visible antes y después es la misma (por ejemplo, hombre con meta guardada 2,0), según P7.
- **CA-15. Sin red:** la cifra nueva y el aviso aparecen; la escritura queda en la caché y sube al volver la conexión. **Cambio de cuenta:** al cerrar sesión con la cuenta A (migrada) y entrar con B (sin migrar), B migra y ve su aviso; A no se vuelve a migrar; B nunca ve la cifra ni el aviso de A.
- **CA-16.** Persona nueva: al terminar el onboarding queda la meta de la regla y la marca 2; no ve el aviso.
- **CA-17.** Ningún log, evento de Analytics ni reporte de Crashlytics de la migración o del aviso lleva litros, sexo ni condiciones. El evento de Analytics (si se agrega) solo dice que se aplicó la regla.

**Seguridad**
- **CA-18.** El paso 0 muestra 6 condiciones; la nueva se llama "Insuficiencia cardíaca o te indicaron limitar líquidos", con T13. Para todas las combinaciones de condiciones y biometría de las pruebas actuales de `FastingEligibility.assess`, el resultado con y sin la nueva condición es idéntico.
- **CA-19.** Con una condición de líquidos: el pilar de Hoy muestra lo bebido según P3 y T1 en lugar de "de {meta} L"; "Resumen de hoy", la tarjeta semanal y la línea de meta del gráfico no muestran meta ni porcentaje de meta; "Mis objetivos" y el paso de metas del onboarding muestran T1 sin deslizador ni interruptor; widget y reloj según P5.
- **CA-20.** Con una condición de líquidos, `scheduleHydrationReminders` no programa nada, y al marcar la condición se cancelan los recordatorios de agua pendientes (ids 400–449 y 450). Una prueba con el servicio de notificaciones falso lo comprueba. Lo demás, según P12.
- **CA-21.** Al quitar la condición, la meta vuelve (ajustada si la había, si no la regla) en todas las pantallas sin reiniciar la app, y el recordatorio vuelve solo si el tipo "agua" está activado.
- **CA-22.** Usuario existente con "Insuficiencia renal" ya declarada: al abrir, ve T6 una vez; deja de tener meta y recordatorio de agua.

**Textos y fuentes**
- **CA-23.** Ninguno de estos textos aparece en `lib/`: "35ml/kg", "35 ml ×", "Tu cuerpo necesita", "transporte de cetonas", "reduce el cortisol", "Compromete cetonas", "Baja el café", "Riesgo de retención", "El ayuno saca más agua", "sistema linfático", "termorregulación óptima", "limpieza celular", "mañana 2L", "del target". Una prueba de búsqueda lo fija.
- **CA-24.** T1–T13 aparecen carácter por carácter donde dice la sección de textos, a 14 pt o más, opacos, sin cortarse con el texto más grande del sistema (prueba de widget con `textScaler` máximo). `no_voseo_test.dart` sigue en verde.
- **CA-25.** La pantalla de fuentes muestra IOM 2004, ESPEN 2019 y ESPEN 2022 con su enlace, y las citas de T7, T8, T10 y T12 se resuelven a una fuente de la lista.

**IMR**
- **CA-26.** El IMR de la app usa la meta de P13 (por defecto, la regla) como denominador de la hidratación. Mujer, 1,5 L bebidos: el componente pasa de 1,5/2,0 = 0,75 (meta vieja de 60 kg) a 1,5/1,6 = 0,9375. Con los demás datos fijos, el IMR sube 0,25 × 0,10 × 0,1875 × 100 ≈ 0,47 puntos. Prueba de dominio con esos valores.

## Casos (los que pidió Carlos)

"Hoy" = lo que muestra la app antes de esta SPEC. Sin condición, salvo los dos últimos.

| Caso | Hoy: meta guardada (onboarding) | Hoy: respaldo / tarjeta semanal / reloj | Después | Vasos | Aviso |
|---|---|---|---|---|---|
| Mujer, 60 kg, 58 años | 2,0 L (`round(2,1 × 4)/4`); "2.00 L/día" en Mis objetivos, "2.0 L" en Hoy | 2,1 L / "2.1L" / 8 vasos | **1,6 L** | 7 | T5 |
| Hombre, 80 kg, 62 años | 2,75 L ("2.75 L/día") | 2,8 L / "2.8L" / 11 vasos | **2,0 L** | 8 | T5 |
| Mujer, 45 kg, 75 años | 1,5 L; Progreso siempre en 100 % (L10) | 1,58 L / "1.6L" / 6 vasos | **1,6 L** (sube) | 7 | T5 |
| Sexo no registrado, 70 kg | 2,5 L (`round(2,45 × 4)/4`) | 2,45 L / "2.5L" / 10 vasos | **1,6 L** | 7 | T5 |
| Insuficiencia renal (mujer, 60 kg) | 2,0 L, con recordatorio si activó "agua" | igual que el primer caso | **Sin meta**: T1 en lugar de la cifra, sin recordatorios | — (P5) | T6 |
| Insuficiencia cardíaca (hombre, 80 kg) | 2,75 L (la condición no existe hoy) | igual que el segundo caso | Si marca la nueva condición en el paso 0: **sin meta**, T1, sin recordatorios. El ayuno no cambia | — (P5) | T6 |

## Casos borde
- **Antes de que cargue el perfil:** hoy el estado arranca en 2,5 L (`hydration_notifier.dart:42`) y puede verse un instante. Mientras no haya perfil, ninguna pantalla muestra una cifra de meta.
- **Meta ajustada a mano antes de la migración:** se reemplaza (decisión 2). El valor anterior queda en el registro (P8). El aviso dice dónde ajustarla.
- **La persona ajusta la meta en otro teléfono justo después de migrar:** gana su ajuste, porque ya tiene regla 2. La migración no vuelve a correr.
- **Cambia el sexo en Perfil:** P9.
- **Varios ciclos el mismo día:** la meta no depende del ciclo; el conteo de lo bebido sigue anclado al ciclo (SPEC-149.2) y no cambia.
- **Zona horaria y medianoche:** la meta no depende de la hora. El aviso usa la hora del servidor en el registro; nada se calcula con la hora local.
- **Semana de transición:** `daily_summary` guarda el progreso de agua (0–1), no los litros. `goal_progress_computer.dart:71` reconstruye los litros multiplicando por la meta: los días anteriores a la migración se reconstruyen con la meta nueva, así que el promedio de la semana en "Mis objetivos" puede salir distinto de lo que se bebió durante hasta 7 días. No se recalcula el pasado (Riesgo R3).
- **Puntajes, rachas e IMR guardados:** no se recalculan. Desde la migración, con el mismo consumo, la mayoría de personas cumple antes la meta (baja de 2,0–2,8 L a 1,6–2,0 L); quien pesaba menos de 46 kg ve su meta subir.
- **Registro en el sitio sin pasar por el onboarding de la app:** no tiene meta guardada; usa la regla (CA-11).
- **Condición declarada en el sitio:** el sitio guarda `profile.pathologies`, no `pathologies` (ver SPEC-328); esta SPEC solo lee `pathologies`. Queda fuera de alcance.
- **Persona con "Sarcopenia severa o fragilidad (>75 años)":** no es condición de líquidos; usa la regla (ESPEN recomienda justo esa cantidad para mayores).
- **El reloj ya alcanzó la meta en vasos pero la app no** (o al revés): P6.
- **Dos cuentas en el mismo iPhone:** la marca es por cuenta (CA-15).
- **Desinstalar y volver a instalar:** la marca está en Firestore, no en el teléfono; no se repite el aviso.

## Cambio en Web_Site (SPEC hermana)

La regla 3 de `CLAUDE.md` exige que el IMR coincida. Hoy **ya no coincide**: el sitio usa 3 L fijos y la app usa la meta personal (35 ml/kg o la de "Mis objetivos"). Con esta SPEC y su hermana, los dos usan la regla por sexo.

La SPEC hermana en `~/Proyectos/Web_Site/metamorfosis-web` debe:
1. Crear una sola función pura en `src/lib/imr/` que devuelva la meta de bebida por sexo del quiz: `female` → 1,6; `male` → 2,0; ausente u otro → 1,6.
2. Usarla en `src/lib/imr/quizImr.ts:52` (hoy `hydrationGoal: 3`) y como valor por defecto en `src/lib/imr/engine.ts:244` (hoy `?? 3`). `src/utils/imr-engine.ts:78` (`hid = min(1, litros / meta)`, 10 % del bloque C) no cambia de fórmula.
3. Decidir qué hace `src/pages/api/calculate-imr.ts:72` con un `hydrationGoal` que mande el cliente. Propuesta para esa SPEC: ignorarlo y usar la regla, para que nadie pueda volver a 3 L.
4. Actualizar fixtures y pruebas del IMR, y agregar un archivo de casos compartido con la app (sexo, litros bebidos, componente de hidratación esperado), como `liters_format_cases.json` de SPEC-326.
5. Revisar si algún texto del quiz o del blog dice 3 L o 35 ml/kg como meta (fuera del IMR).

**Qué pasa con el IMR de quien ya tiene uno.** El componente de hidratación es `min(1, litros / meta)` con peso 0,10 en Conducta, que pesa 0,25 en el total: **cada punto de ese componente vale 2,5 puntos de IMR**. Al bajar la meta, el componente sube o se queda igual (nunca baja para quien pasa de 3 L a 1,6/2,0):
- Sitio, mujer que bebe 1,5 L: de 1,5/3 = 0,50 a 1,5/1,6 = 0,94 → **+1,1 puntos**. El máximo para una mujer es +1,2 (bebiendo 1,6 L o más); para un hombre, +0,8 (bebiendo 2,0 L o más).
- App: depende de la meta vieja; por ejemplo, hombre de 80 kg que bebe 2,0 L: de 2,0/2,75 = 0,73 a 1,0 → +0,7 puntos. Mujer de 45 kg que bebe 1,5 L: de 1,0 a 0,94 → −0,2 puntos.
- Un IMR cerca del límite de zona puede cambiar de zona (por ejemplo, de 74 "Funcional" a 75 "Eficiente"). Los IMR guardados (`imr_history`, resultados del quiz) no se recalculan; el cambio aparece en el próximo cálculo.
- Las dos SPEC deben publicarse la misma semana. Mientras tanto, la diferencia entre app y sitio es la de hoy.

## Lo que revisa ciencia-coherencia
1. Las cifras y su derivación: 2,0/2,5 L de agua total (EFSA 2010) × 0,8 (IOM 2004) = 1,6/2,0 L de bebidas, y su coincidencia con ESPEN 2019/2022 para mayores. Que "Referencia para adultos: … (EFSA)" sea una cita justa para una cifra que es EFSA × 0,8 (alternativa: "(EFSA y ESPEN)").
2. Que la regla para sexo no registrado (1,6 L) esté justificada como el valor más bajo de la referencia.
3. T1–T13, en especial: que café, té y leche cuentan como bebida (T3, T8; contradice el "Baja el café y el mate" que se quita), T12 ("no recibes el agua de los alimentos"), y T5 ("esa fórmula no tenía una fuente sólida").
4. La nueva condición y T13; que no bloquee el ayuno (decisión 3) y si el texto actual de "Insuficiencia renal" (`health_disclaimer.dart:89-90`) sigue bien.
5. El efecto en el IMR (P4, P13 y la sección de Web_Site) y en la coherencia metabólica (penalización por < 50 % de la meta, `coherence_engine.dart:53`).
6. Las referencias completas de IOM 2004, ESPEN 2019 y ESPEN 2022 (autores, revista, DOI) en `scientific_source.dart`.
7. Que ningún texto que queda (pool de recordatorios, coaching) prometa efectos sin fuente (hallazgo H2).

## Fuera de alcance
- Ajustar la meta por calor, ejercicio, peso o edad (decisión 1).
- El sitio `Web_Site` (va en la SPEC hermana).
- Cambiar el horario, la cantidad o los textos del recordatorio diario de agua (salvo no programarlo con la condición).
- Guardar litros en `daily_summary` o recalcular días, rachas, puntajes o IMR pasados.
- El error del reloj que suma 250 L en lugar de 0,25 L (H1).
- Leer condiciones declaradas en el sitio (`profile.pathologies`).
- Cambiar `FastingEligibility.assess` o los topes del ayuno.
- Borrar campos o documentos de Firestore.
- Android.

## Restricciones
- **Legibilidad 55+:** textos nuevos y cambiados a 14 pt o más, opacos, sin gris; el aviso con botón de 44 × 44 pt o más; legible con el texto más grande del sistema y con VoiceOver (que lea título, cuerpo, T1 y botón en ese orden).
- **Coherencia con el sitio:** la meta es la misma función en los dos repos (SPEC hermana); los casos compartidos se prueban en los dos.
- **Datos de salud:** el sexo, las condiciones y los litros no salen del documento del usuario: ni logs, ni Analytics, ni Crashlytics (CA-17). El registro de la migración vive solo en `users/{uid}` (Ley 1581: dato de salud del titular, finalidad la misma de la app).
- **Dominio puro:** la función de R1 y el cálculo de vasos no importan Flutter, Firebase ni Riverpod, y no leen la hora.
- **Esquema:** campos nuevos en `users/{uid}` (marca de regla y registro). Las reglas de Firestore no cambian. No es un contrato con el sitio (el sitio no los lee).
- **Puerta de publicación:** `docs/RELEASE_CHECKLIST.md` completa, con el veredicto de ciencia-coherencia.

## Riesgos
- **R1. Dos pantallas nuevas el mismo día** para usuarios existentes: el paso 0 otra vez (si P2 = sí) y el aviso T5. Mitigación: el aviso va después del paso 0 y es corto.
- **R2. Quien ajustó la meta a mano la pierde** (decisión 2). Mitigación: el valor anterior queda en el registro (P8) y el aviso dice dónde ajustarla.
- **R3. Promedios de la semana de transición** reconstruidos con la meta nueva (casos borde). Se acepta; dura hasta 7 días.
- **R4. IMR que salta de zona** al publicar (sección Web_Site). Se acepta; es la corrección de una meta sin fuente.
- **R5. Choque con SPEC-326 V4** en el mismo árbol (carga del widget, `watch_state_sync.dart`, `liters_format.dart`). Mitigación: SPEC-332 se implementa después de que flutter-dev cierre los commits de V4, sobre su HEAD.
- **R6. Personas que no saben que deben limitar líquidos** no marcan la condición. T1 aparece en "Mis objetivos" y en el aviso para todos, no solo para quien la marca.

## Pruebas

**Existentes que cambian (en el mismo commit que la regla):** las de `pillar_goal_resolver`, `goal_suggestion_engine` (agua), `goal_progress_computer` (litros reconstruidos), `last_week_hydration_provider` / `hydration_weekly_computer` (meta), `watch_state_sync` (vasos), `health_disclaimer` (5 → 6 condiciones y versión si P2), `hydration_weekly_insight` y `weekly_coaching_insight` (textos), `cycle_feedback` (textos), y las que fijan "2.0 L" o "2.00 L/día" en pantallas.

**Nuevas** (deben fallar sin el cambio; anotarlo en el registro de verificación):
1. Dominio R1: CA-1, CA-2, CA-3 (tabla de sexo × peso × edad × condición × meta guardada × regla).
2. Vasos: CA-5.
3. Búsquedas: CA-4, CA-6, CA-23.
4. **Todas las pantallas, misma cifra (CA-7):** una prueba que monta cada superficie con los 6 casos de la tabla "Casos" (usuarios de prueba inventados, sin datos reales) y compara la cifra de meta contra la de la función de R1, carácter por carácter. Con condición, comprueba T1 y la ausencia de cifra. Se suma a `test/router/todas_las_pantallas_test.dart` o va al lado, sin romperlo.
5. Mis objetivos y progreso: CA-8, CA-9.
6. Migración con Firestore falso y reloj inyectado: CA-10 a CA-16, contando escrituras.
7. Privacidad: CA-17 (los logs y eventos capturados no contienen litros, sexo ni condiciones).
8. Seguridad: CA-18 (todas las combinaciones de `assess` iguales), CA-19 a CA-22 (servicio de notificaciones falso).
9. Textos y legibilidad: CA-24 (texto grande); fuentes: CA-25.
10. IMR: CA-26.

## Protocolo de no regresión
1. Antes de tocar `lib/`: `flutter test` completo en verde, número de pruebas anotado.
2. Caracterización primero, en verde con el código de hoy: la meta que hoy sale en Hoy, la tarjeta semanal y el reloj para los cuatro casos sin condición (documenta las tres cifras distintas); `assess` con las 5 condiciones actuales. La primera se cambia en el mismo commit que la regla; la de `assess` debe seguir en verde.
3. Pruebas nuevas vistas en rojo antes del cambio.
4. `git diff --stat` contra la base: solo los archivos del plan.
5. ciencia-coherencia sobre la sección de textos y el IMR; qa-auditor sobre todos los commits.
6. Prueba manual de Carlos en TestFlight, con la cuenta de prueba de SPEC-330: cuenta con meta vieja (aviso y cifra nueva en todas las pantallas), sin red, cambio de cuenta, con "Insuficiencia renal" y con la nueva condición (sin cifra ni recordatorio), texto grande y VoiceOver.
7. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.

## Publicación
- 1.0.2, rama `spec-326-widget`, junto con SPEC-326 y SPEC-331 (decisión 4). Commits con prefijo `SPEC-332:`.
- Puerta completa de `docs/RELEASE_CHECKLIST.md`.
- La SPEC hermana de `Web_Site` se publica la misma semana.

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. Deslizador de "Mis objetivos".** Hoy va de 1 a 4 L en pasos de 0,25 L y ±25 % de la sugerencia; 1,6 no está en la rejilla, así que al tocarlo cae en 1,5 o 1,75. → Por defecto: **pasos de 0,1 L**, mismo rango (1–4 L y ±25 %: 1,2–2,0 L para mujeres, 1,5–2,5 L para hombres). Alternativa: dejar 0,25 L y agregar 1,6 como parada; es más rara de usar.
- **P2. ¿Se sube la versión del aviso de salud a 3?** El archivo exige subirla al agregar una condición (`health_disclaimer.dart:8-11`), y eso hace que **todos** los usuarios existentes vean el paso 0 otra vez. → Por defecto: **sí**. Es la única forma de que quien tiene insuficiencia cardíaca la declare. El aviso de agua va después (CA-13).
- **P3. Con la condición, ¿se puede registrar agua?** → Por defecto: **sí**. El pilar muestra lo bebido ("1,25 L") con T1 debajo, sin meta, sin anillo de avance y sin check.
- **P4. Con la condición, ¿qué pasa con la racha, el puntaje del día, el día de descanso, el IMR y la coherencia?** → Por defecto: **el agua queda fuera** (no suma ni resta). La racha y el día de descanso no la exigen; el puntaje del día se calcula con los demás pilares; en el IMR, el bloque Conducta se calcula sin hidratación y con los otros pesos reescalados (divididos por 0,90); la coherencia no aplica la penalización por agua. Alternativa: contar el agua como cumplida; es más simple, pero sube el IMR sin dato.
- **P5. Con la condición, widget (SPEC-326) y reloj.** → Por defecto: el widget cuenta **"X de 3"** metas, sin Agua, y el reloj no recibe meta (meta en vasos 0 = sin meta; muestra solo lo bebido). Toca la carga del widget que flutter-dev está cerrando en V4.
- **P6. Vasos bebidos en el reloj.** Hoy cuenta registros, no litros: un registro de 500 ml cuenta como 1 vaso. → Por defecto: **vasos bebidos = floor(ml bebidos / 250)**, y el reloj marca la meta cumplida cuando la app la marca (no por vasos). Así nunca dice "cumplida" antes que Hoy.
- **P7. Si la cifra visible no cambia** (por ejemplo, hombre con 2,0 L guardados), ¿se muestra el aviso? → Por defecto: **no**. Solo se escriben la marca y el registro.
- **P8. ¿El registro guarda el valor anterior?** → Por defecto: **sí**, solo en `users/{uid}` (nunca en logs ni Analytics), para poder explicar o revertir un caso.
- **P9. Si la persona cambia el sexo en Perfil después de migrar.** → Por defecto: si la meta guardada es igual a la regla del sexo anterior (nunca la ajustó), se cambia a la del sexo nuevo; si la ajustó, se respeta. Sin aviso.
- **P10. Consumo inventado y punto de partida.** La sugerencia guarda 1,5 L "sedentario" como valor de partida (`goal_suggestion_engine.dart:664-665`), sin fuente, y eso deforma el progreso (L10). → Por defecto: se quita la cifra y la etiqueta "Nivel estimado (sin registro)"; el punto de partida de la meta de agua es 0 (también en la migración) y el progreso es litros ÷ meta en todas las pantallas (CA-9).
- **P11. Cuerpo de la nueva condición en el paso 0.** Carlos dio el título. → Por defecto: T13, sujeto a ciencia-coherencia. Ícono: un corazón con contorno.
- **P12. ¿Qué cuenta como "recordatorio de agua"?** → Por defecto: además de la notificación diaria y la de "más tarde", con la condición tampoco aparecen las tarjetas y mensajes que invitan a beber más (coaching "Te falta agua hoy" e "Hidrátate mientras ayunas", preguntas interactivas de agua, insight semanal de agua como pilar débil, pendientes del ciclo de agua). Los logros de agua tampoco aparecen.
- **P13. ¿El IMR usa la meta ajustada o la regla?** Hoy el IMR de la app usa la meta personal; el sitio no conoce los ajustes. → Por defecto: **la regla por sexo**, para que app y sitio den el mismo IMR con los mismos datos (regla 3). Hoy, la racha y los pilares usan la meta ajustada.

## Hallazgos (fuera de alcance, para que Carlos decida)
- **H1.** El reloj encola agua con 250,0 por defecto (`watch_action_handler.dart:33`) y `addWater` lo trata como litros: un toque podría sumar 250 L. Ya anotado en SPEC-326 V4.
- **H2.** El pool de recordatorios dice "Mucho cansancio de la tarde es solo falta de agua" (`hydration_message_pool.dart:74-76`), sin fuente.
- **H3.** Perfil muestra "Femenino" para cualquier sexo que no sea `M` (`biometricos_detail_screen.dart:189`), y el gráfico de composición corporal da `M` por defecto (`body_composition_trend_chart.dart:92`). Con esta SPEC, un sexo no registrado recibe 1,6 L, coherente con lo que muestra Perfil, pero no con el gráfico.
- **H4.** `goal_progress_computer.dart:66-69` reconstruye horas de sueño con 8 h fijas, igual que hacía con el agua.
- **H5.** El texto actual de "Insuficiencia renal" en el paso 0 dice "restricción hídrica clínica", lenguaje clínico para la audiencia.

---

## Plan técnico (orientativo, no es requisito)

**Dominio** (`lib/src/features/hydration/domain/meta_de_bebida.dart`, puro):
```dart
const int kReglaMetaBebida = 2;

sealed class MetaDeBebida {}
class MetaEnLitros extends MetaDeBebida {
  final int ml;            // 1600, 2000 o el ajuste
  final bool ajustada;
  int get vasos => (ml + 249) ~/ 250;
}
class MetaNoAplica extends MetaDeBebida {
  final String condicion;  // literal guardado en pathologies
}

MetaDeBebida metaDeBebida({
  required String sexo,
  required List<String> condiciones,
  double? metaGuardadaLitros,
  bool metaGuardadaActiva = false,
  int? reglaGuardada,
});
```
Trabajar en ml enteros evita los errores de coma flotante en vasos y en el formato. La lectura tolerante del sexo puede compartirse con `protein_target_service.dart:68-76`.

**Bordes.** `PillarGoalResolver.hydrationLiters` pasa a envolver `metaDeBebida` (o se reemplaza por un provider `metaDeBebidaProvider` que lean todos). `last_week_hydration_provider`, `goal_progress_computer`, `goal_for_chart_provider`, `watch_state_sync`, la carga del widget y `metabolic_state_builder` leen ese provider. `HydrationState` agrega "sin meta" y deja de arrancar en 2,5.

**Cribado.** `DisclaimerOnlyFlags.restriccionLiquidos` (literal propuesto: "Insuficiencia cardíaca o restricción de líquidos"), nueva entrada en `kHealthDisclaimerConditions`, `kHealthDisclaimerVersion = 3` si P2.

**Migración** (`hydration/application/migracion_meta_bebida.dart`): recibe el repositorio de metas, el documento del usuario y un reloj inyectado. Una sola escritura `update` con `goals.hydrationLitersPerDay.targetValue`, `.startValue`, `hydrationGoalRule` y `hydrationGoalMigration {from, to, at: serverTimestamp, platform, noticeSeenAt}`. La dispara el mismo punto que hoy recalcula la meta en `HydrationNotifier._init`, una vez por cuenta y por sesión. El aviso lee `noticeSeenAt`.

**Recordatorios.** `NotificationScheduler.scheduleHydrationReminders` recibe la meta resuelta y sale sin programar si es `MetaNoAplica`. Al guardar `pathologies` con la condición, se cancela el rango 400–450.

**Orden de commits** (cada uno con `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde):
1. `SPEC-332: SPEC aprobada`.
2. `SPEC-332: caracterización de la meta de agua`.
3. `SPEC-332: meta de bebida por sexo (dominio)`.
4. `SPEC-332: todas las pantallas usan la misma meta y el mismo formato`.
5. `SPEC-332: vasos del reloj`.
6. `SPEC-332: condición de líquidos en el cribado y sin recordatorios`.
7. `SPEC-332: migración de metas guardadas y aviso`.
8. `SPEC-332: textos con fuente e IOM/ESPEN`.
9. `SPEC-332: IMR con la meta de la regla`.
10. `SPEC-332: registro de verificación`.

**Comandos para Carlos al terminar** (regla 6), propuesta:
```bash
cd ~/Proyectos/ElenaApp/elena_app-spec326
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test test/features/hydration/ test/features/goals/ test/features/auth/ test/core/ test/features/streak/ test/features/analysis/ test/features/metabolic_cycle/ test/features/coaching/
flutter test test/router/todas_las_pantallas_test.dart
flutter test
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```
El último paso compila el .ipa y solo se corre con `docs/RELEASE_CHECKLIST.md` completo.
