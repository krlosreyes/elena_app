# SPEC-329 — Fases del ayuno sin horas: el tiempo se nombra, el efecto no se promete

Estado: APROBADA por Carlos el 3-dic-2026 (P1–P3 por defecto: build 96, etiquetas de Live Activity/reloj en Dart, líneas a 14 pt o más sin gris; excepción al congelamiento) · Prioridad: ALTA (bloquea marketing: captura 2 de la App Store y enlaces a la ficha) · Versión: 1.0.1, build 96 (ver P1) · Revisión de ciencia-coherencia: obligatoria (textos de salud)

Rama: `fix/apple-1-4-1-fuentes` (HEAD 58b87d1, `pubspec.yaml` en 1.0.1+95). Relacionadas: SPEC-323 (aviso de 16 h; su P2 dejó la etiqueta de la Live Activity "para la SPEC de 24 h", que es esta), SPEC-309 (beneficios del ayuno y legibilidad 55+), SPEC-321 (política de avisos), SPEC-326 (widget; deja la Live Activity fuera), SPEC-315 (textos de salud sin fuente), revisión de ciencia-coherencia `../marketing/diagnosticos/marketing/revision_salud_2026-12-03.md` (§0 y captura 2).

Líneas citadas: `fix/apple-1-4-1-fuentes` en 58b87d1.

## Decisiones de Carlos (3-dic-2026)
1. Se adelanta la SPEC de las fases del ayuno, que estaba prevista para después de la 1.0.2, porque frena el marketing: no se puede tomar la captura 2 de la App Store ni enlazar a la app.
2. Regla: "lo que no se evidencia no se aprueba".

Todo lo demás de esta SPEC es propuesta. Lo que Carlos no ha dicho va en "Preguntas abiertas", con su valor por defecto.

## Problema (verificado en el código)

**Qué ve la persona hoy.** La app nombra las fases del ayuno con un efecto fisiológico y le pone hora fija: "Inicio de cetogénesis" a las 12 h, "Quema de grasa" a las 18 h, "Autofagia" a las 24 h. No hay evidencia en personas de que esos efectos empiecen a esas horas (ver Evidencia).

**Correcciones a la revisión de ciencia-coherencia** (verificadas en el código; cambian el alcance, no la conclusión):
- La cuenta atrás "Inicio de cetogénesis en…" (`fasting_hero_display.dart:199-201, 312-313`) **no está en Hoy**: está en el Reloj (`/reloj`, `circadian_clock.dart:223`), que se abre desde la tarjeta del reloj en Hoy (`dashboard_screen.dart:434`). El bloque principal del ayuno en Hoy es `FastingCountdownPanel` (`fasting_consciousness_card.dart:278`), que muestra "Bajando insulina", "Transición" y, con 20:4 o 22:2, "Quema de grasa" (`fasting_countdown_panel.dart:30-36`), más la línea "Siguiente: Transición en 2 h 10 min" (`:146-147`). Los dos bloques deben cambiar para la captura 2.
- `FastingPhase.displayName` **no va** a la Live Activity ni al reloj de Apple: esos usan otro enum, `LiveActivityPhase.displayName` (`live_activity_service.dart:29-42`; `watch_state_sync.dart:44, 50`; `fasting_notifier.dart:714`), con "Cetosis activa" desde 12 h y "Limpieza profunda" desde 16 h. **Nada de eso se ve hoy:** en `ios/` solo existen `AppDelegate.swift`, `BackgroundTaskHandler.swift` y `HealthKitObserver.swift`; no hay extensión de Live Activity ni app de reloj, y los canales `elena/live_activity` y del reloj no están registrados (terminan en `MissingPluginException`). `FastingPhase.displayName` no tiene ningún consumidor visible.
- `FastingPhase.description` solo se usa en la línea de tiempo del onboarding (`intro_screens.dart:468`) y solo para fases que empiezan **antes** de la meta. Con 14:10, 16:8 y 18:6 sale únicamente la de 12 h ("Tu hígado produce glucosa; la oxidación de grasa aumenta."). "Reciclaje celular profundo. Tu cuerpo se repara." (`fasting_status.dart:34`) **no es alcanzable** (haría falta una meta de más de 24 h). Sí se alcanza la de 18 h ("Cetosis nutricional…") cuando el sitio deja `habits.fastingHours = 20` y el onboarding prellena 20:4 (`onboarding_screen.dart:671-672`).
- El aviso de 24 h (ID 202, `notification_scheduler.dart:420-423`), el de 12 h (ID 200, `:386-389`), el de 18 h (ID 201, `:409-412`) y los check-ins de 12 h y 16 h (IDs 602 y 603, `:463-467, 476-481`) **están bloqueados** por la política: solo se pueden programar 8 IDs y ninguno de estos está entre ellos (`notification_policy.dart:19-21, 69-78`). Los check-ins en la app (`predictive_trigger_engine.dart:249-256`) tampoco se ven: `CheckInCard` e `InteractiveCoachingCard` no están montados en ninguna pantalla. Entran igual (son el mismo relato y basta activar un ID para que vuelvan), marcados como "no visibles hoy".

### Dónde aparece (búsqueda en `lib/` de cetosis, cetogénesis, autofagia, quema de grasa, limpieza, reparación, reciclaje, regeneración y de los nombres de `FastingPhase`)

**Visibles hoy (entran)**

| # | Lugar | Cuándo se ve | Texto actual | Texto propuesto |
|---|---|---|---|---|
| V1 | Reloj, subtítulo del ayuno (`fasting_hero_display.dart:199-201, 313`; nombre en `fasting_status.dart:112`) | 0–12 h | Inicio de cetogénesis en 3h 20m | Llegas a 12 horas en 3h 20m |
| V2 | Ídem (`fasting_status.dart:113`) | 12–18 h | Quema de grasa en 2h 5m | Llegas a 18 horas en 2h 5m |
| V3 | Ídem (`fasting_status.dart:114`) | 18–24 h | Autofagia en 1h 10m | Llegas a 24 horas en 1h 10m |
| V4 | Reloj, subtítulo (`fasting_hero_display.dart:200`; `fasting_status.dart:129`) | 24–48 h | Autofagia Activa | Ayuno prolongado |
| V5 | Ídem (`fasting_status.dart:130`) | 48 h o más | Regeneración Celular | Ayuno muy prolongado |
| V6 | Reloj, VoiceOver (`fasting_hero_display.dart:145-151`) | Ayuno en curso | Ayuno en curso: 2 horas 5 minutos. Próximo: Inicio de cetogénesis en 9 horas 55 minutos | Ayuno en curso: 2 horas 5 minutos. Llegas a 12 horas en 9 horas 55 minutos (con 24 h o más: "…. Ayuno prolongado") |
| V7 | Reloj, leyenda "Los íconos del aro" (`clock_explainer_sheet.dart:96-98`) | Al tocar el reloj | 12 h la insulina ya bajó, 18 h usas más grasa como energía, 24 h ayuno prolongado. Son referencias aproximadas: cada cuerpo va a su ritmo. | Marcan 12, 18 y 24 horas de ayuno. Con las horas, tu cuerpo va usando más grasa como energía, poco a poco y a su propio ritmo. |
| V8 | Hoy, etiqueta bajo la cuenta atrás (`fasting_countdown_panel.dart:31`) | 0–12 h | Bajando insulina | Primeras horas |
| V9 | Ídem (`:32`) | 12–18 h | Transición | Más de 12 horas |
| V10 | Ídem (`:33`) | 18 h hasta la meta (20:4, 22:2) | Quema de grasa | Más de 18 horas |
| V11 | Hoy, línea bajo la barra (`:146-147`) | Antes de cada corte dentro de la meta | Siguiente: Transición en 2 h 10 min · Siguiente: Quema de grasa en 1 h 5 min | Llegas a 12 horas en 2 h 10 min · Llegas a 18 horas en 1 h 5 min |
| V12 | Diálogo "¿Terminar el ayuno?", "Estado actual:" (`early_fasting_end_dialog.dart:107`; `fasting_benefits.dart:70`) | Terminar antes de la meta, 0–12 h | Post-absorción | Primeras horas |
| V13 | Ídem (`fasting_benefits.dart:72`) | 12–18 h | Transición a grasa | Más de 12 horas |
| V14 | Ídem (`fasting_benefits.dart:74`) | 18–24 h | Más grasa como energía | Más de 18 horas |
| V15 | Onboarding, paso 101, fila de 12 h (`intro_screens.dart:465-469`) | 14:10, 16:8, 18:6, 20:4 | **Hora 12** · Inicio de cetogénesis. Tu hígado produce glucosa; la oxidación de grasa aumenta. | **Con las horas** · Tu cuerpo va usando más grasa como energía, poco a poco. No pasa a la misma hora en todas las personas. · Anton, 2018 — Obesity |
| V16 | Ídem, fila de 18 h (misma línea) | Solo 20:4 prellenado desde el sitio | **Hora 18** · Quema de grasa. Cetosis nutricional: la grasa es tu fuente principal. | Se quita (la cubre V15) |
| V17 | Ídem, última fila (`:480-487`) | 18:6 | Meta alcanzada. Entras en quema de grasa. | Meta alcanzada. |
| V18 | Ídem, pie (`:381-385`) | Protocolos de menos de 24 h | En personas no hay una hora exacta para la autofagia; los estudios hablan de ayunos de 24 h o más. Tu protocolo no busca eso, y no hace falta para lo que quieres lograr. | En personas todavía no se sabe cuántas horas de ayuno hacen falta para la autofagia. Tu protocolo no la busca, y no hace falta para lo que quieres lograr. |
| V19 | Análisis › Ayuno, estado "oportunidad" (`ayuno_feedback_card.dart:246-249`) | Promedio lejos de la meta | Apunta a 16h como mínimo para activar la cetosis y la regulación de insulina. | Apunta a tus 16 h la mayoría de los días: con las horas de ayuno, tu cuerpo va usando más grasa como energía. |

El resto de cada texto no cambia (p. ej. en V18 se conservan "Estos eventos son automáticos." y la frase final de cada protocolo; en V19, "Tu promedio de…" y "Comienza cerrando…").

**No visibles hoy (entran por coherencia)**

| # | Lugar | Por qué no se ve | Texto actual | Texto propuesto |
|---|---|---|---|---|
| N1 | Aviso 200, 12 h (`notification_scheduler.dart:387-389`) | Bloqueado por la política | ⚡ 12 horas / Tu cuerpo ya cambió de marcha, y tú llegaste hasta aquí. ¿Cómo te sientes? | ⏳ 12 horas de ayuno / Llegaste a 12 horas. Con las horas, tu cuerpo va usando más grasa como energía. ¿Cómo te sientes? Si sientes mareo o temblor, termina el ayuno. |
| N2 | Aviso 201, 18 h (`:410-412`) | Bloqueado | 🔥 18 horas de ayuno / A esta altura tu cuerpo usa más grasa como energía. ¿Cómo te sientes? | ⏳ 18 horas de ayuno / Llegaste a 18 horas. A esta altura tu cuerpo usa más grasa como energía. ¿Cómo te sientes? Si sientes mareo o temblor, termina el ayuno. |
| N3 | Aviso 202, 24 h (`:421-423`) | Bloqueado | ✨ 24 horas — Reparación profunda / La limpieza llegó a su punto más alto. Trabajo profundo del que pocas veces te das cuenta. ¿Cómo te sientes? | ⏳ 24 horas de ayuno / Llegaste a 24 horas. Es un ayuno largo: escucha a tu cuerpo. ¿Cómo te sientes? Si sientes mareo, temblor o palpitaciones, termina el ayuno. |
| N4 | Check-in 602, 12 h (`:463-467`) | Bloqueado | Tu cuerpo cambió de marcha / La cetosis temprana está en marcha. ¿Cómo vas? | Llevas 12 horas / Con las horas, tu cuerpo va usando más grasa como energía. ¿Cómo vas? Si sientes mareo o temblor, termina el ayuno. |
| N5 | Check-in 603, 16 h (`:476-481`) | Bloqueado | Llevas 16 horas / La cetosis se afianza y tu energía viene de tus reservas. ¿Cómo estás? | Llevas 16 horas / A esta altura tu cuerpo usa más grasa como energía. ¿Cómo estás? Si sientes mareo o temblor, termina el ayuno. |
| N6 | Check-in en la app, 12 h (`predictive_trigger_engine.dart:249-252`) | Tarjeta no montada | Tu cuerpo cambió de marcha. ¿Cómo vas? / La cetosis temprana está en marcha. | Llevas 12 horas. ¿Cómo vas? / Con las horas, tu cuerpo va usando más grasa como energía. |
| N7 | Ídem, 16 h (`:253-256`) | Tarjeta no montada | …/ La cetosis se afianza y tu energía viene de tus reservas. | …/ A esta altura tu cuerpo usa más grasa como energía. |
| N8 | `FastingPhase.displayName` (`fasting_status.dart:17-24`) | Sin consumidor visible | Post-absorción · Transición · Quema de grasa · Autofagia · Conservación | Primeras horas · Más de 12 horas · Más de 18 horas · Ayuno prolongado · Ayuno muy prolongado ("Alimentación" igual) |
| N9 | `FastingPhase.description` (`:27-36`) | Solo la de 12 h se ve, y V15 deja de usarla | transition: Tu hígado produce glucosa; la oxidación de grasa aumenta. · fatBurning: Cetosis nutricional: la grasa es tu fuente principal. · autophagy: Reciclaje celular profundo. Tu cuerpo se repara. · survival: Conservación profunda. Solo con supervisión médica. | transition: Tu cuerpo va usando más grasa como energía, poco a poco. · fatBurning: Tu cuerpo sigue usando más grasa como energía. · autophagy: Ayuno prolongado. Escucha a tu cuerpo: si sientes mareo o temblor, termina el ayuno. · survival: Ayuno muy prolongado. Solo con supervisión médica. (none y postAbsorption iguales) |
| N10 | Hoy, etiquetas de 24 h y 48 h (`fasting_countdown_panel.dart:34-35`) | Ninguna meta del catálogo pasa de 22 h | Autofagia · Conservación | Ayuno prolongado · Ayuno muy prolongado |
| N11 | `nextMilestoneLabel` (`fasting_status.dart:314-324`) | Sin consumidor | SIGUIENTE ETAPA: INICIO DE CETOGÉNESIS (12H) | SIGUIENTE ETAPA: 12 HORAS |
| N12 | Live Activity y reloj de Apple (`live_activity_service.dart:29-42`) | No existe el lado nativo | Digestión (0–4 h) · Quemando reservas (4 h) · Cetosis activa (12 h) · Limpieza profunda (16 h) | **Si P2 = sí:** la misma etiqueta que Hoy para el mismo tiempo (V8–V10, N10) |

**Total: 31 textos** (19 visibles hoy y 12 no visibles; 30 si P2 = no).

**Encontrados y fuera de alcance**

| Lugar | Motivo |
|---|---|
| `fasting_benefits.dart:22-59`, lista de beneficios del diálogo de terminar antes | Ya revisada en SPEC-309 y con matices ("Es probable…", "En personas no hay una hora exacta…"). ciencia-coherencia la confirma en su revisión de esta SPEC; si la objeta, va en SPEC aparte |
| Onboarding, píldora "Ohsumi 2016 · Mecanismos de la autofagia (Nobel de Medicina)" (`intro_screens.dart:121`) | Dice qué es la autofagia, sin hora ni promesa. Se queda |
| Umbrales 12/18/24/48 h (`FastingPhase.startsAt`), `determinePhase`, cortes de la barra de Hoy e íconos del aro (`fasting_ring_painter.dart:143-147`) | Son tiempo, no efecto. No cambian |
| Bandas internas del orquestador (`biological_phases.dart:26-39`: "cetosis" 8–12 h, "autofagia" desde 12 h) y textos de `exercise_validator.dart`, `exercise_intensity_validator.dart`, `nutrition_validator.dart`, `orchestrator_engine.dart:304, 321` | No llegan a ninguna pantalla (búsqueda de sus consumidores: ninguno en `presentation/`). Hallazgo H4 |
| `orchestrator_generator.dart:55` ("…sostiene la limpieza celular. · Mattson 2017") | Solo lo muestra `NextBestActionCard`, que no está montada. Hallazgo H4 |
| Tour, paso 2 (`app_tour_notifier.dart:112-114`: "…baja la insulina, empieza la cetosis y aumenta el uso de grasa") | Sin hora. Hallazgo H2 |
| Alerta de Hoy "CIERRE DE VENTANA OBLIGATORIO: < 3H PARA REPARACIÓN" (`fasting_status.dart:299`, `dashboard_screen.dart:348-350`) | Es del horario de sueño, no de las fases del ayuno. Hallazgo H2 |
| Check-in de 8 h "El glucógeno se está agotando" (`notification_scheduler.dart:461`, `predictive_trigger_engine.dart:247`) | Bloqueado y fuera de las palabras de esta SPEC. Hallazgo H2 |
| Comentarios con "autofagia", "cetosis" o "limpieza profunda" en `lib/` | No se ven. Se actualizan solo los que esta SPEC deja falsos (p. ej. `fasting_hero_display.dart:303-311`, `intro_screens.dart:369-376, 408-436`) |
| Sitio `Web_Site` (`ManualFase0.tsx` y `data/metabolicProtocol.ts:30-31`: "Autofagia Inicial" con 18 h; `MetabolicPillars.astro:21`) | Otro repo. Hallazgo H6 |

## Evidencia
Postura aprobada por ciencia-coherencia (3-dic, `revision_salud_2026-12-03.md:37, 92-98`):
- Con las horas de ayuno el cuerpo va usando más grasa como energía, de forma gradual y **sin una hora exacta igual para todos**: Anton SD y cols., *Obesity* 2018;26(2):254-268, PMID 29086496 ("typically beyond 12 hours", sin hora fija); de Cabo R y Mattson MP, *N Engl J Med* 2019;381(26):2541-2551, PMID 31881139.
- A las 16 y 18 h "tu cuerpo usa más grasa como energía": ya aprobado en SPEC-323 con `mattson2017` y `cahill1966`.
- La autofagia es real, pero **no se sabe cuántas horas de ayuno hacen falta en personas**; la mayoría de los estudios son en animales o en células. No se promete hora ni "limpieza". El sitio ya lo dice así (`Web_Site/.../data/plan14d.ts:147`).
- "Si sientes mareo o temblor, termina el ayuno": indicación de prudencia ya aprobada (SPEC-323) y coherente con `hoy_cards.dart:41`.

Fuente de cada texto:

| Texto | Fuente en el catálogo |
|---|---|
| "va usando más grasa como energía, poco a poco / no pasa a la misma hora en todas las personas" (V7, V15, V19, N1, N4, N6, N9) | `anton2018` (**nuevo en el catálogo**, ver Alcance 5) y `deCabo2019` |
| "A esta altura tu cuerpo usa más grasa como energía" (N2, N5, N7) | `mattson2017`, `cahill1966` (SPEC-323) |
| "todavía no se sabe cuántas horas… para la autofagia" (V18) | `ohsumi2016` (qué es) y `deCabo2019`; es una afirmación de lo que no se sabe |
| Nombres de tiempo ("Primeras horas", "Más de 12 horas", "Llegas a 18 horas", "Ayuno prolongado") (V1–V6, V8–V14, V16–V17, N8, N10–N12) | No afirman nada de salud |
| "Es un ayuno largo: escucha a tu cuerpo" (N3, N9) | Prudencia, sin afirmación fisiológica |

`anton2018` no existe hoy en `ScientificSources` (`scientific_source.dart`; solo se nombra en comentarios: `fasting_status.dart:79`, `score_engine.dart:214, 333`). La fila V15 lo cita en pantalla, así que `citation_coverage_test.dart` exige que esté en el catálogo.

## Propósito
Que ninguna pantalla, aviso o etiqueta de la app ponga hora fija a un efecto del ayuno (cetosis, quema de grasa, autofagia, limpieza, reparación). Las fases se nombran por el tiempo que llevas y, donde se habla del cuerpo, se dice solo lo respaldado: que con las horas va usando más grasa como energía, poco a poco. Así se puede tomar la captura 2 y enlazar a la App Store.

## Historias
- Como persona de 60 años que ayuna 16:8, quiero ver cuánto llevo y cuánto me falta sin que la app me prometa cosas que no puede saber, para confiar en lo que leo.
- Como Carlos, quiero mostrar en la captura 2 el bloque del ayuno sin "Quema de grasa" ni "Inicio de cetogénesis", para que la ficha diga lo mismo que la app.

## Alcance
1. Los 19 textos visibles (V1–V19) con el texto propuesto, carácter por carácter, tras la revisión de ciencia-coherencia.
2. Los textos no visibles N1–N11 y, si P2 = sí, N12.
3. Una sola fuente de nombres: el Reloj, Hoy, el diálogo de terminar antes y (si P2) la Live Activity dicen lo mismo para el mismo tiempo de ayuno.
4. La línea de tiempo del onboarding deja de derivar filas de las fases: queda "Hora 0", "Primeras horas", "Con las horas" y la fila de la meta.
5. `anton2018` se agrega al catálogo de fuentes (pantalla "Fuentes científicas", categoría Ayuno). ciencia-coherencia verifica autores, título, revista y URL contra PubMed antes del commit.
6. Si P3 = sí: las dos líneas reescritas que hoy son pequeñas y grises pasan a la regla 4 de `CLAUDE.md`.

## Criterios de aceptación

Tiempos medidos desde el inicio del ayuno activo. "Etiqueta de Hoy" = texto bajo la cuenta atrás de `FastingCountdownPanel`.

**Reloj**
- **CA-1.** *(Modificado por A2 y B1; ver Ampliación y Ampliación 2: con la meta cumplida el subtítulo dice "Meta cumplida" y, si el hito siguiente queda en la meta o después, "Llegas a tu meta en…". Los ejemplos de 13 h, 19 h, 25 h y 50 h de abajo solo valen con una meta mayor que el hito; con 25 h y 50 h el subtítulo es "Meta cumplida".)* Con 2 h 5 min de ayuno (cualquier meta), el subtítulo dice exactamente "Llegas a 12 horas en 9h 55m". Con 13 h: "Llegas a 18 horas en 5h 0m". Con 19 h: "Llegas a 24 horas en 5h 0m". Con 25 h: "Ayuno prolongado". Con 50 h: "Ayuno muy prolongado".
- **CA-2.** *(Modificado por A2 y B1: igual que CA-1; con 25 h VoiceOver dice "…. Meta cumplida", y con el hito siguiente en la meta o después, "Llegas a tu meta en 1 hora 0 minutos".)* VoiceOver, con 2 h 5 min: "Ayuno en curso: 2 horas 5 minutos. Llegas a 12 horas en 9 horas 55 minutos". Con 25 h: "Ayuno en curso: 25 horas 0 minutos. Ayuno prolongado".
- **CA-3.** La leyenda "Los íconos del aro: hitos del ayuno" dice exactamente el texto de V7.

**Hoy**
- **CA-4.** Con meta 16 h: a 1 h, etiqueta "Primeras horas" y línea "Llegas a 12 horas en 11 h 0 min"; a 13 h, etiqueta "Más de 12 horas" y sin línea (no hay otro corte antes de la meta).
- **CA-5.** Con meta 20 h: a 13 h, línea "Llegas a 18 horas en 5 h 0 min"; a 19 h, etiqueta "Más de 18 horas". Con la meta cumplida, la etiqueta sigue diciendo "Meta cumplida", como hoy.
- **CA-6.** *(Modificado por A2: el subtítulo del Reloj ya no muestra "Ayuno prolongado" ni "Ayuno muy prolongado" durante un ayuno activo, porque a partir de la meta dice "Meta cumplida". Siguen coincidiendo la etiqueta de Hoy, el diálogo de terminar antes y el nombre en el dominio, `currentStateName`.)* Para cualquier tiempo, la etiqueta de Hoy y el nombre del estado del Reloj y del diálogo de terminar antes coinciden: "Primeras horas" (0–12 h), "Más de 12 horas" (12–18 h), "Más de 18 horas" (18–24 h), "Ayuno prolongado" (24–48 h), "Ayuno muy prolongado" (48 h o más).

**Diálogo de terminar antes**
- **CA-7.** Al terminar a las 5 h, 13 h y 19 h de una meta mayor, "Estado actual:" dice "Primeras horas", "Más de 12 horas" y "Más de 18 horas". La lista de beneficios no cambia.

**Onboarding (paso 101)**
- **CA-8.** Con 14:10, 16:8, 18:6 y 20:4, la línea de tiempo tiene exactamente 4 filas: "Hora 0" (igual que hoy), "Primeras horas" (igual que hoy, con Cahill), "Con las horas" (texto y cita de V15) y "Hora N · Meta alcanzada." (N = 14, 16, 18 o 20). Ninguna fila dice "Hora 12" ni "Hora 18" salvo la de la meta de 18:6.
- **CA-9.** El pie de los cuatro protocolos contiene la frase de V18 y no contiene "24 h".
- **CA-10.** El título de cada protocolo (`intro_screens.dart:357-367`) y la frase final de cada pie no cambian.

**Análisis**
- **CA-11.** Con meta 16 h y estado "oportunidad", el texto contiene la frase de V19 y no contiene "cetosis".

**Avisos y check-ins (no visibles hoy)**
- **CA-12.** Los títulos y cuerpos de los avisos 200, 201 y 202 y de los check-ins 602 y 603 son exactamente los de N1–N5; los check-ins en la app de 12 y 16 h, los de N6–N7. El aviso 203 no cambia (SPEC-323, CA-1). ID, hora, repetición, botones, `payload` y política de cada aviso no cambian; `NotificationPolicy.allows` da el mismo resultado que hoy para los 8 tipos.

**Barrido**
- **CA-13.** Una prueba lee los textos (sin comentarios) de los archivos de la tabla "Visibles hoy" y "No visibles", más `notification_scheduler.dart`, `predictive_trigger_engine.dart` y `live_activity_service.dart` (si P2), y comprueba que ninguno contiene, sin distinguir mayúsculas: "cetosis", "cetogénesis", "quema de grasa", "quemando", "autofagia", "limpieza", "reparación", "reciclaje", "regeneración", "cambió de marcha". Excepciones exactas: la píldora de Ohsumi (`intro_screens.dart:121`) y la frase de V18. La lista es fija (no se deriva de `FastingPhase`), para que no pierda fuerza al cambiar los nombres.
- **CA-14.** `FastingPhase.startsAt`, `determinePhase`, `next`, `timeRemainingForNextMilestone` y `stagesForTarget` devuelven lo mismo que hoy (las pruebas de `fasting_phase_coherence_test.dart` sobre umbrales y cuenta atrás siguen en verde sin cambios).

**Fuentes**
- **CA-15.** `ScientificSources.all` contiene `anton2018` en la categoría Ayuno, y "Anton, 2018" resuelve en `citation_coverage_test.dart` sin tocar esa prueba.

**Live Activity y reloj de Apple (si P2 = sí)**
- **CA-16.** Para 0 h, 5 h, 13 h, 17 h y 19 h, la etiqueta que se envía a la Live Activity y al reloj es igual a la de CA-6 para ese tiempo. No se registra ningún canal nativo nuevo (CA-24 de SPEC-326 sigue igual).

**Legibilidad (si P3 = sí)**
- **CA-17.** La línea "Llegas a…" de Hoy y el subtítulo del Reloj se ven a 14 pt o más, con color opaco o con opacidad de 0,7 o más sobre un tono que no sea gris. Con el texto más grande del sistema se leen completos, sin "…" (pueden ocupar dos líneas).

## Casos borde
- **Ayuno en curso al actualizar:** todas las etiquetas se calculan al dibujar; cambian al abrir la app. Los avisos con texto viejo ya programados son 200–202 y 602–603, que la política no deja programar; el 203 no cambia. No hay nada que reprogramar.
- **Ayuno olvidado (días abierto):** Hoy ya muestra "Meta cumplida" y "¿Ya comiste?…" (sin cambio). El Reloj pasa de "Regeneración Celular" a "Ayuno muy prolongado".
- **Primer segundo del ayuno:** antes del primer cálculo, el estado puede ser `none` y el Reloj mostraba "Estado Anabólico". Debe mostrar "Primeras horas".
- **Varios ayunos el mismo día:** cada uno cuenta desde su inicio; sin cambio.
- **Zona horaria o viaje:** las etiquetas dependen del tiempo transcurrido, no de la hora del reloj; sin cambio.
- **Cambio de cuenta, sin red:** no se guarda ni se lee nada nuevo; todo es local.
- **Protocolo prellenado desde el sitio (20:4):** CA-8 cubre su línea de tiempo.
- **Metas de 20:4 y 22:2** (con SPEC-313 el techo sin supervisión pasa a 20:4): son las únicas que ven "Más de 18 horas" en Hoy (CA-5).
- **OMAD:** `FastingState.targetHours` lo lee como 16 h (`fasting_status.dart:233-237`); esta SPEC no lo cambia (H5).
- **Texto grande:** "Llegas a 12 horas en 3h 20m" es más corto que "Inicio de cetogénesis en 11h 43m"; "Ayuno muy prolongado" es más corto que "Regeneración Celular". Ver P3 para el tamaño.
- **Usuarios existentes:** no hay datos guardados con estos nombres (búsqueda en `data/` y en Firestore: los nombres no se persisten). No hay migración.

## Fuera de alcance
- Cambiar umbrales, la lógica de fases o qué hito se anuncia (el Reloj sigue anunciando 18 y 24 h aunque la meta sea menor; H1).
- La lista de beneficios de `fasting_benefits.dart` (SPEC-309), salvo que ciencia-coherencia la objete.
- Íconos del aro y del Reloj (fuego a las 18 h, reciclaje a las 24 h; H3).
- Textos de la tabla "Encontrados y fuera de alcance" y los hallazgos H1–H8.
- El lado nativo de la Live Activity y del reloj de Apple (Swift): no existe y no se crea.
- El sitio `Web_Site`.
- Cambiar la política de avisos o activar los IDs bloqueados.

## Restricciones
- **Legibilidad 55+:** español neutro, sin voseo, frases cortas, segunda persona. Los textos nuevos no son más largos que los actuales en los espacios de una línea. El tamaño y el color, según P3.
- **Coherencia con el sitio:** no cambia ningún cálculo de salud (IMR, % de grasa, día metabólico) ni ningún campo de Firestore. La postura coincide con el artículo A aprobado para el sitio (`revision_salud_2026-12-03.md:92-98`) y con `plan14d.ts:147`.
- **Coherencia dentro de la app:** el mismo tiempo se nombra igual en Reloj, Hoy, diálogo y Live Activity (CA-6, CA-16). Las frases sobre la grasa repiten la del aviso de 16 h aprobado en SPEC-323.
- **Datos de salud:** no se registra nada nuevo en logs, Analytics ni Crashlytics.
- **Guía 1.4.1:** toda cita visible resuelve en el catálogo (CA-15); los textos sin cita no afirman nada fisiológico o repiten una frase ya respaldada.
- **Congelamiento:** excepción de Carlos (decisión 1). En `lib/` solo cambian los archivos de "Archivos afectados".
- **Revisión:** ciencia-coherencia revisa los textos implementados antes del build y su veredicto queda en `docs/RELEASE_CHECKLIST.md`.

## Pruebas

**Existentes que cambian (y por qué)**
1. `test/features/fasting/domain/fasting_phase_coherence_test.dart:158-176` (espera `'Inicio de cetogénesis'`) y `:179-196` (`nextMilestoneLabel` con "INICIO DE CETOGÉNESIS", "QUEMA DE GRASA", "AUTOFAGIA"). Pasan a los nombres de tiempo. Las de `:94-156` y `:198-223` no cambian.
2. `test/features/fasting/e2e/fasting_e2e_temporal_test.dart:61, 80` (`'Autofagia Activa'`, `'Regeneración Celular'`) → "Ayuno prolongado", "Ayuno muy prolongado".
3. `test/features/dashboard/presentation/widgets/fasting_countdown_panel_test.dart:38` (`'Bajando insulina'`) → "Primeras horas". El nombre de la prueba de `:16` ("aparece quema de grasa") se corrige; su aserción numérica no cambia.
4. `test/features/onboarding/intro_screens_test.dart:187-200` ("18:6 llega a quema de grasa"): pasa a comprobar "Hora 18", "Meta alcanzada." y que no aparece "quema de grasa".
5. `test/features/coaching/check_in_copy_coherence_test.dart`:
   - `:222-233` ("el pie dice dónde empieza la autofagia", exige "24 h"): se invierte (CA-9).
   - `:235-247` (exige "Hora 12" en los tres protocolos): pasa a exigir la fila "Con las horas" en los tres.
   - `:36-46` (vocabulario derivado de `milestoneName` y `displayName`): con nombres de tiempo pierde fuerza; se le suma la lista fija de CA-13.

**Sin cambios, en verde:** `notification_copy_spec323_test.dart` (CA-1 a CA-5 de SPEC-323; su CA-3 sigue pasando y la prueba nueva 6 cubre lo que deja de vigilar), `fasting_hero_display_test.dart` (incluido el golden de reposo), `fasting_benefits_test.dart`, `citation_coverage_test.dart`, `no_voseo_test.dart`, `notification_policy_test.dart`, `notification_settings_screen_test.dart` y la prueba de todas las pantallas (SPEC-316).

**Nuevas (deben fallar sin el cambio; anotarlo en el registro de verificación)**
1. Reloj: CA-1, CA-2 y el caso `none` (widget, con hora inyectada).
2. Hoy: CA-4, CA-5 y CA-6 (widget y función de etiquetas).
3. Diálogo: CA-7.
4. Onboarding: CA-8 y CA-9 para 14:10, 16:8, 18:6 y 20:4.
5. Leyenda (CA-3) y Análisis (CA-11).
6. Barrido de CA-13. Hoy falla por V1–V19 y N1–N12.
7. Textos exactos de avisos y check-ins (CA-12), leyendo el código como `notification_copy_spec323_test.dart`.
8. Catálogo (CA-15): pasa a rojo si se cita Anton sin agregarlo.
9. Si P2: CA-16.

## Protocolo de no regresión
1. Antes de tocar `lib/`: `flutter test` completo en verde y número de pruebas anotado (3081 en el 95).
2. Las pruebas existentes de la lista "cambian" ya fijan los nombres de hoy: sirven de caracterización. Se cambian en el mismo commit que el texto, nunca antes.
3. CA-14: umbrales, cuenta atrás y fase siguen iguales; `fasting_phase_coherence_test.dart:94-156, 198-223` en verde sin tocarlas.
4. Las pruebas nuevas 1–8 se ven en rojo antes del cambio.
5. `git diff --stat 58b87d1 -- lib` muestra solo los archivos de "Archivos afectados".
6. ciencia-coherencia sobre el commit de textos; qa-auditor sobre todos los commits de la SPEC.
7. TestFlight (Carlos), con texto normal y con el más grande, y con VoiceOver en el Reloj:
   - 16:8 con la hora de inicio corregida a 1 h y a 13 h atrás: Hoy y Reloj.
   - 20:4 a 19 h: etiqueta "Más de 18 horas".
   - Terminar antes a las 13 h: "Estado actual: Más de 12 horas".
   - Onboarding con cuenta nueva: 14:10, 16:8 y 18:6.
   - Análisis › Ayuno, si hay datos para el estado "oportunidad".
8. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.

## Archivos afectados
- `lib/src/features/fasting/domain/fasting_status.dart`: `displayName`, `description`, `milestoneName`, `currentStateName`, `nextMilestoneLabel`.
- `lib/src/features/dashboard/presentation/widgets/fasting_hero_display.dart`: subtítulo y VoiceOver (V1–V6); estilo si P3.
- `lib/src/features/dashboard/presentation/widgets/fasting_countdown_panel.dart`: etiquetas y línea (V8–V11, N10); estilo si P3.
- `lib/src/features/dashboard/presentation/widgets/clock_explainer_sheet.dart`: V7.
- `lib/src/features/fasting/domain/fasting_benefits.dart`: solo `milestoneLabel` (V12–V14).
- `lib/src/features/onboarding/presentation/widgets/intro_screens.dart`: línea de tiempo y pie (V15–V18).
- `lib/src/features/analysis/presentation/widgets/ayuno_feedback_card.dart`: V19.
- `lib/src/core/services/notification_scheduler.dart`: N1–N5.
- `lib/src/features/coaching/application/predictive_trigger_engine.dart`: N6–N7.
- `lib/src/features/science/domain/scientific_source.dart`: `anton2018`.
- Si P2: `lib/src/core/services/live_activity_service.dart` (y su uso en `watch_state_sync.dart` y `fasting_notifier.dart:714`).
- No cambian: `notification_policy.dart`, `fasting_eligibility.dart`, `orchestrator/`, `ios/`, el sitio.

## Publicación
- Según P1. Commits con prefijo `SPEC-329:`.
- Puerta completa de `docs/RELEASE_CHECKLIST.md`, con ciencia-coherencia COHERENTE sobre los textos implementados (literal) y sobre `anton2018`.
- Llega a la 1.0.2 por merge (no rebase) en `spec-310-coherencia-grasa` y `spec-313-primer-ayuno`. En los dos worktrees `fasting_status.dart` y `fasting_countdown_panel.dart` tienen hoy las mismas líneas que esta rama, y el aviso 202 está 2 líneas antes (`notification_scheduler.dart:419`, sin SPEC-323). Búsqueda de solo lectura; no se esperan conflictos de contenido.
- Después de la aprobación de Apple: avisar a marketing que la captura 2 se puede tomar (Hoy y Reloj ya sin nombres de efecto).

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. ¿Va en un build 1.0.1+96 o en la 1.0.2?** → Por defecto: **build 96**, porque desbloquea la captura 2 y los enlaces a la App Store. El 95 está compilado y sin enviar (TestFlight pendiente, `RELEASE_CHECKLIST.md:217-237`): el 96 lo reemplaza si el 95 no se envió, como hizo el 95 con el 94. Si el 95 ya se envió, el 96 va después de su aprobación.
- **P2. ¿Entran aquí las etiquetas de la Live Activity y del reloj de Apple (N12)?** → Por defecto: **sí, solo las etiquetas en Dart**, alineadas con Hoy (CA-16). Es lo que Carlos aprobó en SPEC-323 (P2: "se agrega a la SPEC de 24 h"), son cuatro textos en un archivo, y así la última "Limpieza profunda" de `lib/` desaparece y el barrido de CA-13 la vigila. No hay nada en Swift que cambiar: la Live Activity y la app del reloj no existen todavía.
- **P3. Las dos líneas que esta SPEC reescribe son pequeñas y grises:** "Llegas a…" en Hoy (12,5 pt, blanco al 70 %, `fasting_countdown_panel.dart:252-259`) y el subtítulo del Reloj (2,8 % del diámetro del reloj, unos 9-10 pt en un iPhone de 375 pt, `fasting_hero_display.dart:371, 419-428`). La regla 4 de `CLAUDE.md` pide nada de texto gris pequeño. ¿Se corrigen en esta SPEC? → Por defecto: **sí** (la regla escrita), con CA-17. Son las líneas de la captura 2. Riesgo: en el Reloj el subtítulo puede pasar a dos líneas dentro del aro; se revisa en TestFlight con texto grande.

## Hallazgos (fuera de alcance, para que Carlos decida)
- **H1.** El Reloj anuncia el hito siguiente aunque pase la meta: a una persona de 16:8 que lleva 19 h le dice "Llegas a 24 horas en 5h". Con nombres de tiempo ya no promete un efecto, pero puede leerse como invitación a seguir. Propuesta: SPEC aparte para anunciar solo hasta la meta.
- **H2.** Textos sin hora pero del mismo relato: tour paso 2 ("empieza la cetosis"), alerta "< 3H PARA REPARACIÓN", Análisis "Cada hora adicional de ayuno amplifica los beneficios hormonales — intenta extender 30 minutos más" (`ayuno_feedback_card.dart:242-244`, sin fuente y empuja a ayunar más), check-in de 8 h ("El glucógeno se está agotando"). Para SPEC-315.
- **H3.** Íconos: fuego a las 18 h en el aro y reciclaje en el Reloj desde 24 h (`fasting_hero_display.dart:320-324`) sugieren "quema" y "reciclaje". No son texto; a decidir con diseño.
- **H4.** Código no montado con afirmaciones de salud: bandas del orquestador ("autofagia" desde 12 h, contradice `FastingPhase`), validadores de ejercicio y nutrición, `NextBestActionCard` ("limpieza celular"), `CheckInCard`, `InteractiveCoachingCard`. Si se monta alguno, debe pasar antes por ciencia-coherencia.
- **H5.** `FastingState.targetHours` lee "OMAD" como 16 h (`fasting_status.dart:233-237`); la cuenta atrás de Hoy de quien tenga OMAD termina a las 16 h.
- **H6.** Sitio: `ManualFase0.tsx` / `data/metabolicProtocol.ts:30-31` ("Inhibición de mTOR y Autofagia Inicial", ayuno de 18 h) y `MetabolicPillars.astro:21` ("activar la autofagia") contradicen la postura. Van con W1 o una SPEC del sitio.
- **H7.** La leyenda del Reloj termina con "Tú solo segui tu día." (`clock_explainer_sheet.dart:125`): voseo o errata, y el texto es de 13 pt. La prueba `no_voseo_test.dart` no lo detecta.
- **H8.** El pie del onboarding promete "Elena te avisa en cada hito" (`intro_screens.dart:391, 400`), pero los hitos de 12, 18 y 24 h están bloqueados y el de 16 h viene apagado (SPEC-321).

---

## Plan técnico (orientativo, no es requisito)

**Una sola fuente de nombres.** En `FastingPhase` (dominio puro):
- `currentStateName`: none y postAbsorption "Primeras horas"; transition "Más de 12 horas"; fatBurning "Más de 18 horas"; autophagy "Ayuno prolongado"; survival "Ayuno muy prolongado".
- `milestoneName` (hito al que se llega): transition "12 horas", fatBurning "18 horas", autophagy "24 horas", survival "48 horas"; postAbsorption y none no se muestran nunca (la cuenta atrás es cero), pero deben ser distintos entre sí para `fasting_phase_coherence_test.dart:94-115` (p. ej. "Primeras horas" e "Inicio del ayuno").
- `displayName` = `currentStateName`, salvo none ("Alimentación").
- `fastingStageLabel` (Hoy) y `FastingBenefits.milestoneLabel` delegan en `currentStateName` (este último conserva "Ayuno iniciado" para none). Así CA-6 se cumple por construcción.
- El Reloj y Hoy arman "Llegas a {milestoneName} en {tiempo}". `nextMilestoneLabel`: "SIGUIENTE ETAPA: {MILESTONENAME}" sin repetir la hora.

**Onboarding.** `_timelineFor` deja de recorrer `FastingPhase.values`: cuatro filas fijas (Hora 0, Primeras horas, Con las horas, meta). Alternativa descartada: seguir derivando de las fases con nombres de tiempo; daría filas "Hora 12 · Más de 12 horas", que no dicen nada, y obligaría a poner un efecto con hora en `description`.

**Live Activity (si P2).** `LiveActivityPhase` se reemplaza por `FastingState.determinePhase(...)` + `currentStateName`, o conserva el enum y su `displayName` delega; los umbrales pasan a ser los de `FastingPhase` (4/12/16 → 12/18/24). Invisible hoy, sin riesgo para el usuario.

**`anton2018`.** Entrada nueva en `ScientificSources` (categoría `fasting`, `matchTerms: ['anton']`) y en `all`. Datos a verificar por ciencia-coherencia: Anton SD, Moehl K, Donahoo WT, Marosi K, Lee SA, Mainous AG 3rd, Leeuwenburgh C, Mattson MP. "Flipping the Metabolic Switch: Understanding and Applying the Health Benefits of Fasting". *Obesity (Silver Spring)* 2018;26(2):254-268. https://pubmed.ncbi.nlm.nih.gov/29086496/. `supports`: "El cuerpo va usando más grasa como energía con las horas de ayuno, sin una hora exacta igual para todos."

**Barrido (CA-13).** Reutiliza `_sinComentarios` y `_textoPlano` de `notification_copy_spec323_test.dart` (moverlos a `test/_support/` si se comparten), con lista fija de palabras y las dos excepciones literales.

**Orden de commits** (en `fix/apple-1-4-1-fuentes`; cada uno con `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde):
1. `SPEC-329: SPEC aprobada`. Solo este documento.
2. `SPEC-329: Anton 2018 en el catálogo de fuentes`. Entrada nueva y prueba CA-15.
3. `SPEC-329: las fases del ayuno se nombran por el tiempo`. Dominio, Reloj, Hoy, diálogo, leyenda, Análisis, onboarding y pruebas (nuevas en rojo antes; existentes de la lista "cambian").
4. `SPEC-329: avisos y check-ins sin cetosis ni limpieza`. N1–N7 y su prueba.
5. Si P2: `SPEC-329: etiquetas de la Live Activity iguales a las de Hoy`.
6. Si P3: `SPEC-329: líneas del ayuno legibles (14 pt, sin gris)`.
7. `SPEC-329: registro de verificación`. ciencia-coherencia y qa-auditor; correcciones en commits `SPEC-329: …`.

**Comandos para Carlos al terminar** (regla 6 de `CLAUDE.md`), propuesta:
```bash
cd ~/Proyectos/ElenaApp/elena_app
git checkout fix/apple-1-4-1-fuentes
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test test/features/fasting/ test/features/dashboard/ test/features/onboarding/ \
  test/features/coaching/ test/features/science/ test/core/services/
flutter test test/router/todas_las_pantallas_test.dart
flutter test
# Build 1.0.1+96 (con docs/RELEASE_CHECKLIST.md completo):
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```

## Ampliación aprobada por Carlos (3-dic-2026), tras ciencia-coherencia (COHERENTE CON OBSERVACIONES) y qa-auditor (APROBADO CON OBSERVACIONES)
Entra en el build 96. Textos revisados por ciencia-coherencia; se implementan letra por letra.
- **A1.** Tour, paso 2 (`app_tour_notifier.dart:112-114`): "Mientras ayunas, la insulina baja y tu cuerpo va usando más grasa como energía, poco a poco. Inicia tu ayuno con el botón verde de la tarjeta de abajo." (bloqueante para enlazar a la ficha).
- **A2.** Reloj (`fasting_hero_display.dart:200-204`): con la duración en la meta o por encima, el subtítulo dice "Meta cumplida" (igual que Hoy) y no anuncia el hito siguiente. Seguridad: quien tiene tope 14:10 no ve "Llegas a 18 horas en…".
- **A3.** Alerta de Hoy (`fasting_status.dart:297`): "Faltan menos de 3 horas para dormir: buen momento para cerrar tu ventana de comida. Cenar muy cerca de dormir empeora la glucosa de la noche. · Gu, 2020" (fuente `gu2020` ya en el catálogo; la cita debe resolverse en citation_coverage_test). Sale de las excepciones del barrido de CA-13.
- **A4.** Leyenda del Reloj (`clock_explainer_sheet.dart:125`): "Tú solo sigue con tu día."
- **A5.** Beneficios del diálogo (`fasting_benefits.dart:35`): "Tu cuerpo va usando más grasa como energía"; (`:43`): "Es probable que la grasa ya sea una de tus principales fuentes de energía".
- **A6.** Pie del onboarding (`intro_screens.dart:387, 396`): "Elena puede avisarte cuando llegues a tu meta."
- **A7.** `scientific_source.dart`, entrada `anton2018`: `matchTerms: ['anton 2018']` (la cita "Anton, 2018 — Obesity" debe seguir resolviéndose).

Ajustes de auditoría en el mismo trabajo:
- Prueba del subtítulo del Reloj a escala de texto 3,1 con un reloj de 327 pt (ancho 375 − 48) sin desborde; si desborda, ajustar el diseño sin bajar de 14 pt.
- Registrar aquí las excepciones exactas del barrido de CA-13 que queden tras A3 ("…se asocia a más autofagia" en fasting_benefits.dart:49 y "🌙 Modo reparación activado", aviso 105, bloqueado por la política).
- Comentarios desfasados: `fasting_status.dart:12-13`, `fasting_hero_display.dart:~303-311`, `fasting_ring_painter.dart:145-146`.
- Anotar el cambio de contrato de `LiveActivityPhase.name` (`live_activity_service.dart:101`) para cuando exista la extensión nativa.
Fuera de alcance (SPEC-315, 1.0.2): Análisis › Ejercicio, Metas (`goal_suggestion_engine.dart:402, 497`), `pillar_constants.dart:92-93, 111`, `fasting_prompt_sheet.dart:179`.

### Registro de la ampliación (implementada el 3-dic-2026)
**Excepciones exactas del barrido de CA-13** (`test/core/services/spec329_textos_sin_efectos_test.dart`; la prueba fija además que son cuatro). Tras A3 la alerta "< 3H PARA REPARACIÓN" salió de la lista:
1. `ohsumi 2016 · mecanismos de la autofagia (nobel de medicina)` (`intro_screens.dart:121`; dice qué es, sin hora).
2. `en personas todavía no se sabe cuántas horas de ayuno hacen falta para la autofagia.` (V18).
3. `ayuno prolongado: en estudios se asocia a más autofagia` (`fasting_benefits.dart:49`; SPEC-309, fuera de alcance).
4. `🌙 modo reparación activado` (aviso 105; bloqueado por la política; es del modo de sueño, no de las fases del ayuno).

**Consecuencias de A2 que conviene que Carlos conozca**
- Con A2, el subtítulo del Reloj ya no puede decir "Ayuno prolongado" ni "Ayuno muy prolongado" durante un ayuno activo: toda meta del catálogo es de 22 h o menos, y a partir de la meta el Reloj dice "Meta cumplida". Esos nombres siguen en el dominio (`currentStateName`), en el diálogo de terminar antes y en la Live Activity. El caso "25 h → Ayuno prolongado" de CA-1 y CA-2 pasa a "Meta cumplida" (las pruebas se ajustaron).
- El mismo corte aplica a VoiceOver ("Ayuno en curso: 14 horas 0 minutos. Meta cumplida").

**Ajuste de diseño por la prueba a escala 3,1** (reloj de 327 pt): con el texto más grande del sistema el bloque central desbordaba por 0,188 px. El subtítulo conserva su tamaño de letra (14 pt o más, sin recorte) y es el bloque completo (`_Layout`, solo con `legibleSub`) el que se reduce con `FittedBox(scaleDown)`. A escala normal no cambia nada (el golden de reposo no se toca).

**Contrato de `LiveActivityPhase.name` (`live_activity_service.dart:101`)**: el canal envía `currentPhase: phase.name` (`digestion`, `reserves`, `ketosis`, `deepCleaning`), nombres que hablan de efecto y que no cambian en Dart. Cuando exista la extensión nativa, esa extensión (Swift) no debe mostrar `currentPhase`: debe mostrar `phaseName` (ya en nombres de tiempo) o los nombres de la enumeración deben renombrarse antes de escribir el lado nativo. Hoy no hay consumidor.

**Pruebas nuevas de la ampliación** (`test/features/fasting/spec329_ampliacion_test.dart`): fallaban 12 de 21 antes del cambio (A1, A2 en 3 pruebas, A3, A4, A5, A6 en 3 protocolos, A7 y las dos de escala 3,1); pasan después.

## Ampliación 2 (aprobada por Carlos el 4-dic-2026): B1–B9
Sale de las auditorías de ciencia-coherencia y qa-auditor sobre la ampliación del 3-dic. Entra en el build 96. Los valores son los por defecto que Carlos aprobó. B6 y B7 están en SPEC-330; B9 es limpieza de archivos.
- **B1.** Reloj: si el siguiente hito de fase queda en la meta del usuario o después, en lugar de "Llegas a 18 horas en…" el Reloj dice "Llegas a tu meta en 1h 0m" (mismo formato de duración que hoy; en VoiceOver, el formato hablado). Caso real: tope 14:10 entre las 12 h y las 14 h mostraba "Llegas a 18 horas en 5h". El Reloj debe coincidir con Hoy.
- **B2.** La meta que usa el Reloj (incluidos "Meta cumplida" de A2 y B1) es el menor entre la meta del protocolo guardado y el tope del cribado (screening cap), para quien tenga guardado un protocolo más largo que su tope.
- **B3.** Alerta de antes de dormir (`metabolic_alert_banner.dart`, hoy ~9 pt, roja, con ícono de advertencia): texto de 14 pt como mínimo, sin rojo, ícono informativo (p. ej. `info_outline`), alto contraste, sin gris pequeño (regla 4, audiencia 55+). Debe aguantar la letra al máximo sin desbordar. El texto aprobado en A3 no cambia.
- **B4.** Esa alerta no se muestra a quien el cribado le bloquea el ayuno (p. ej. antecedente de trastorno alimentario). Usa la misma fuente de verdad del bloqueo que ya usa la app (`FastingEligibility.assess(user).blocked`).
- **B5.** Se corrige el truncado de `inHours` en `fasting_notifier.dart` (~línea 672): si faltan menos de 60 minutos para la hora de dormir, o ya pasó, la alerta no debe seguir diciendo mal "faltan menos de 3 horas". Ventana correcta, medida en minutos: 0 < faltan < 3 h (la aprobación decía "≤ 3 h"; desvío aceptado por los dos auditores, ver el registro de B5: a las 3 h exactas no hay alerta). Pruebas de bordes: 2h59, 3h00, 3h01, 59 min, 0 y negativo.
- **B6** (ver SPEC-330). Prueba de que `release_ios.sh` llama a `comprobar_ipa_sin_modo_prueba.sh` después de construir el .ipa y antes del commit del bump o la subida.
- **B7** (ver SPEC-330). Si el sembrado de cuentas de prueba del emulador falla a medias, el mensaje de error sugiere volver a correrlo con `--reiniciar`.
- **B8.** En esta SPEC, junto a CA-1, CA-2 y CA-6 originales, una nota de que A2 los modificó; y se corrige el comentario desactualizado que señaló qa-auditor.
- **B9.** Se borran con `git rm` los tres archivos basura de la raíz de `ios/` (`-iE`, `grep` y `App Check Debug Token|debug token|appcheck`), restos de un comando mal escrito, si se confirma que lo son.

### Registro de la ampliación 2 (implementada el 4-dic-2026)
- **B1/B2** (`fasting_hero_display.dart`, `clock_goal.dart`, `FastingEligibility.maxHours`): el subtítulo y VoiceOver del Reloj salen de una sola función (`_subtitleActive`). La meta es la menor entre el protocolo y el tope del cribado; con el ayuno bloqueado o con OMAD no hay tope en horas y vale el protocolo. Esta entrega solo cambió el subtítulo; Hoy y el destello de hitos del aro quedaron con el protocolo guardado y se cerraron en B10. Una prueba recorre metas de 12 a 22 h y confirma que el Reloj y Hoy anuncian el mismo hito, o ninguno.
- **Pruebas existentes que cambian por B1** (el caso que el cambio corrige): `spec329_fases_sin_horas_test.dart` (CA-1, 19 h con 20:4: "Llegas a tu meta en 1h 0m") y `spec329_ampliacion_test.dart` (14:10 a 13 h y 20:4 a 19 h).
- **B3** (`metabolic_alert_banner.dart`): 14 pt, texto `textPrimary` opaco sobre `bgElevated` (contraste mayor de 7:1), ícono `info_outline_rounded` azul, borde azul. Sin rojo. Con la letra a 3,1 el aviso crece en alto.
- **B4** (`fasting_notifier.dart`, `_tick`): no hay alerta si `FastingEligibility.assess(user).blocked`. Con un tope sin bloqueo (diabetes medicada, IMC bajo) la alerta sigue.
- **B5** (`pre_sleep_window.dart`): ventana 0 < faltan < 3 h medida con la duración completa. **Decisión de borde:** a exactamente 3 h 00 no hay alerta (el texto dice "menos de 3 horas"; es el comportamiento de antes). La aprobación de Carlos decía "≤ 3 h"; si prefiere incluir las 3 h exactas es cambiar `<` por `<=` en una línea.

### B10, cierre de B1/B2: Hoy y la celebración del Reloj usan la misma meta con tope (5-dic-2026)
ciencia-coherencia lo marcó bloqueante para el build 96 y qa-auditor lo confirmó: tras B1/B2 el Reloj respetaba el tope del cribado, pero Hoy seguía usando el protocolo guardado sin tope (quien tiene 22:2 guardado y tope 16 veía "Llegas a 18 horas" en Hoy y "Meta cumplida" en el Reloj) y el aro seguía celebrando hitos que el Reloj ya no anuncia.
- **Una sola fuente:** `clockGoalHoursFor({protocolHours, user})` en `clock_goal.dart` (dominio puro) = `clockGoalHours` con `clockScreeningCapHours(user)`; sin usuario cargado vale el protocolo. La consulta del cribado sigue en `domain/` (`citation_coverage_test` intacto).
- **Hoy:** `fasting_consciousness_card.dart` (cuenta regresiva `FastingCountdownPanel` y ventana abierta `EatingWindowPanel`) y `metabolicDayViewProvider` en `metabolic_day_widgets.dart` (inicio y fin de la ventana). La etiqueta "AYUNANDO · 22:2" sigue siendo el protocolo guardado y no dice nada más allá del tope.
- **Celebración:** `_maybeCelebrate` (`circadian_clock.dart`) solo celebra los hitos de 12, 18 y 24 h que sean menores o iguales que la meta con tope, y la meta misma. Efecto para todos, con o sin tope: con 16:8 ya no hay destello ni vibración a las 18 y 24 h (pasada la meta, el Reloj dice "Meta cumplida").
- **Pruebas** (`spec329_ampliacion2_reloj_test.dart`, grupo B10; la prueba pura de coherencia se rehízo con las pantallas reales): Hoy recibe `state.targetHours` sin tope más el usuario, y el Reloj el usuario; casos 22:2 con tope 16, 20:4 con tope 14:10, 22:2 y 16:8 sin recorte y 22:2 sin tope en horas (OMAD). Seis fallaban antes del cambio (coherencia, dos de Hoy, dos de celebración, ventana del día metabólico).
- **Fuera de alcance, pendiente:** `state.targetHours` sigue sin tope en `_buildEatingWindowAdvisory` (aviso de ventana), en el diálogo de terminar antes (`EarlyFastingEndDialog`) y en el botón principal con `progressPercentage >= 1.0` (a las 16 h con 22:2 y tope 16, Hoy dice "Meta cumplida" pero el botón todavía pide confirmar fin anticipado).

### B11 (aprobada por Carlos el 5-dic-2026, opción a): la meta con tope se aplica en la raíz
**Problema (bloqueante, ciencia-coherencia sobre B10).** B10 aplicó la meta con tope (`clockGoalHoursFor`, `clock_goal.dart`) pantalla por pantalla. Con 22:2 guardado y tope 16 (diabetes medicada), a las 16 h Hoy dice "Meta cumplida", pero el botón principal (`fasting_consciousness_card.dart`, `progressPercentage >= 1.0`) abre `EarlyFastingEndDialog` con "Llevas 16h de 22h… NO contará como completado" y el botón verde "Continuar ayuno": empuja a pasar el tope justo al grupo con riesgo de hipoglucemia. Y es verdad en los datos: `completedToday` y `closedProgressToday` (`fasting_notifier.dart`), la racha (`StreakEngine.evaluateFasting`, 80 % del protocolo) y el puntaje (magnitud de ayuno de `streak_notifier.dart`) miden contra 22 h.

**Decisión (opción a).** Cuando la app carga o usa el ayuno, la meta efectiva es `min(protocolo guardado, tope del cribado)`.
- El protocolo guardado en Firestore NO se reescribe, y la etiqueta "AYUNANDO · 22:2" sigue siendo el protocolo guardado.
- Una sola fuente de verdad: `FastingState` guarda `screeningCapHours` (el tope, que el `FastingNotifier` saca de `clockScreeningCapHours(user)` al cargar o cambiar el usuario) y `targetHours` pasa a ser la meta efectiva (`clockGoalHours(protocolHours, capHours)`). `protocolHours` es el protocolo guardado, sin tope. Sin usuario cargado no hay tope: la meta efectiva es el protocolo, como hoy.
- Todo lo que depende de la meta lee `targetHours` (o el tope en el estado): `progressPercentage`, `completedToday`, `closedProgressToday`, botón principal, `EarlyFastingEndDialog`, `goalReached` de Hoy, aviso de ventana, Live Activity, overlay "¡META ALCANZADA!", anillo del día, resumen diario, racha, puntaje y la notificación "Cumpliste tu ayuno de X h".
- La consulta del cribado sigue en `domain/` (`citation_coverage_test` intacto).
- Un consumidor que NO usa la meta efectiva debe justificarse en el registro de B11 (por ejemplo, lo que se persiste del ciclo metabólico).

**Meta 0 o protocolo desconocido en `_maybeCelebrate` (decisión).** Un protocolo que no se puede leer ("abc:6", vacío) ya cae a 16 h en `FastingState.targetHours`, así que celebra como un 16:8 (12 h y 16 h). Una meta de 0 horas ("0:24") no tiene hito que celebrar: **no se celebra nada**. Es el comportamiento de hoy y el más seguro: sin meta conocida, el destello y la vibración de 12/18/24 h podrían pasar un tope que la app no conoce. Se fija con una prueba de caracterización.

**Pruebas.** Con 22:2 guardado y tope 16, a las 16 h: el botón principal NO abre el diálogo de fin anticipado (va directo al selector de hora); si el diálogo se abre en otro caso, dice "de 16h"; el ayuno cuenta como completado; racha y puntaje lo cuentan; Hoy muestra "Cumpliste tu meta"; Live Activity, overlay y notificación usan 16. Los casos sin tope no cambian (regresión). Las pruebas nuevas deben fallar sin el cambio.

#### Registro de B11 (implementada el 5-dic-2026)
**Una sola fuente.** `FastingState.screeningCapHours` (`fasting_status.dart:219`) lo pone `FastingNotifier` desde `clockScreeningCapHours(user)` al cargar o cambiar el usuario (`fasting_notifier.dart:92`); `targetHours` (`fasting_status.dart:257`) es `clockGoalHours(protocolHours, screeningCapHours)` y `protocolHours` (`:246`) es el protocolo guardado. El protocolo en Firestore y la etiqueta "AYUNANDO · 22:2" no cambian. Como el usuario puede cargar después que el último ayuno cerrado, `_restoreClosedToday` (`fasting_notifier.dart:192`) se llama también al cambiar el tope. Las llamadas a `clockGoalHoursFor` que puso B10 en las pantallas quedan redundantes pero son idempotentes (`min` de un valor ya recortado); no se tocaron para no mover pruebas de B10.

**Consumidores de `targetHours` y `progressPercentage` (grep de `lib/`), decisión uno por uno**
| Consumidor | Decisión |
|---|---|
| `progressPercentage`, `timeUntilWindowOpens`, `eatingWindowOpensAt` (`fasting_status.dart`) | Meta efectiva, automático. |
| `fasting_notifier.dart` `_restoreClosedToday` (`completedToday`, `closedProgressToday`), `confirmManualFastingEnd` (`reachedTarget`, `achievedFraction`), `_tick` (overlay de meta), Live Activity `start` y `update` | Meta efectiva, automático (leen `state.targetHours`). |
| `fasting_consciousness_card.dart`: botón principal (`progressPercentage >= 1.0`), `EarlyFastingEndDialog`, aviso de ventana (`EatingWindowAdvisory`), selector de corregir hora (`maxBack`) | Meta efectiva, automático. El tope de `maxBack` sigue siendo "que el progreso no llegue al 100 %", ahora de la meta con tope. |
| `FastingCountdownPanel` / `EatingWindowPanel`, `metabolicDayViewProvider` (B10) | Sin cambio: ya usaban `clockGoalHoursFor`; coinciden con el estado. |
| `hoy_cards.dart` (`goalReached` de "Tu cuerpo ahora"), `dashboard_fasting_overlays.dart` ("¡META ALCANZADA!"), `todays_progress_section.dart` (anillo y "Xh de Yh · protocolo 22:2"), `dashboard_pillars_row.dart`, `daily_summary_provider.dart`, `fasting_history_provider.dart` (`hasCompletedFastingToday`), `goal_for_chart_provider.dart` (línea de meta de la gráfica), `interactive_prompt_provider.dart`, `watch_state_sync.dart` | Meta efectiva, automático. |
| `fasting_hero_display.dart` ("Ayuno completado: Xh"), `circadian_clock.dart` | Meta efectiva; ya aplicaban el tope (B1/B2/B10), ahora coinciden con el estado. |
| `StreakEngine.evaluateFasting` (racha, 80 % de la meta) y magnitud de ayuno de `streak_notifier.dart` (puntaje) | Meta efectiva: reciben `capHours` de `FastingState.screeningCapHours`; la meta sale de `StreakEngine.fastingTargetHours` (una sola función pura, antes la copia privada del notifier). |
| `notification_provider.dart` → `scheduleMetabolicDayReminders` ("Cumpliste tu ayuno de X h") | Meta efectiva: `NotificationSchedulerNotifier.metabolicDayGoalHours(user)`. Sin protocolo sigue en 0. |
| `pillar_analysis_feedback_sections.dart` (objetivo de la tarjeta de ayuno del análisis) | Meta efectiva (`clockGoalHours` con el tope del estado). Decía "Apunta a tus 22 h". |
| `metabolic_cycle_service.dart` `_computeFastingHours` (horas de ayuno que guarda el ciclo al cerrar = magnitud × horas) | Meta efectiva, vía `MetabolicCycleEvaluationInput.fastingGoalHours`. Sin esto, 16 h de un tope de 16 quedaban guardadas como 22 h porque la magnitud ya se mide contra 16. |
| `metabolic_cycle_service.dart` `_computeFeedingHours` (24 − protocolo) | **NO usa la meta efectiva:** describe el protocolo guardado del ciclo, que es dato persistido y compartido con el sitio; B11 no lo reescribe. |
| `metabolic_cycle_evaluator_provider.dart:268` (guarda SPEC-229-B), `notification_scheduler.dart:165` (aviso de cierre de ventana desde el ciclo), `cycle_score_migration_service.dart` (migración histórica), `metabolic_day_reminders.dart` (recibe la meta ya calculada) | **NO usan la meta efectiva:** miden el ciclo contra su protocolo guardado; recortarlos podría cerrar un ciclo antes de tiempo y cambiar datos persistidos. Se conservan como estaban. |
| `ayuno_feedback_card.dart` | Recibe la meta de la sección de análisis (arriba). |

**Meta 0 o protocolo desconocido (decisión cumplida):** "0:24" no celebra nada; "abc:6" cae a 16 h y celebra 12 y 16. Ambos fijados con pruebas de caracterización (`spec329_b11_meta_con_tope_test.dart`); el código de `_maybeCelebrate` no cambió.

**Pruebas:** `test/features/fasting/spec329_b11_meta_con_tope_test.dart`, 26 pruebas; 15 fallan sin el cambio (meta efectiva, ayuno cerrado, aviso de meta, Live Activity, botón principal, diálogo, "Cumpliste tu meta", overlay, racha, magnitud, notificación, horas del ciclo) y 11 fijan los casos sin tope y el borde de meta 0. Suite completa: 3448 en verde (3422 antes).

**Pendiente, fuera de alcance (para que Carlos decida):**
- El overlay "¡META ALCANZADA!" ofrece "CONTINUAR AYUNANDO" (`continueFastingPastTarget`), y las notificaciones de hito de 18 h y 24 h (`scheduleFastingMilestones`) se programan sin mirar el tope: a quien tiene tope 16 le dicen "Llegaste a 18 horas". Mismo riesgo que B11 cierra en el botón, pero no es un consumidor de `targetHours`.
- `_protocolHours` del análisis (`pillar_analysis_feedback_sections.dart`) solo conoce 16:8, 18:6, 20:4 y Ninguno; 12:12, 14:10, 22:2 y OMAD caen a 16 h.
- El recorte de la notificación del día metabólico solo se reprograma al cambiar el perfil circadiano o el ciclo; un cambio de condiciones de salud (tope) se aplica en la próxima reprogramación.

### Decisión de Carlos (5-dic-2026): alerta de antes de dormir y diabetes medicada
ciencia-coherencia sugirió ocultar la alerta A3 o añadir "si tu médico te indicó comer algo antes de dormir, sigue su indicación" para quien tiene diabetes medicada (Gu 2020 estudió voluntarios sanos). Carlos decidió **dejarla como está** (opción c). No bloquea el build 96.
