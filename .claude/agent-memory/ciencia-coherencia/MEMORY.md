# Lecciones — ciencia-coherencia

- 2026-11-28 (537674a, motor spec-118-v1): Navy métrica y cortes ACE (H 6/14/18/25, M 14/21/25/32, con >=) coinciden app/sitio. El sitio redondea en computeBodyComposition (bodyComposition.ts:84), no dentro de fatCategory.
- Riesgos a revisar siempre: toStringAsFixed(1) frente a (x*10).round()/10 en bordes .x5; (NaN).round() lanza en Dart; topes (clamp) que existen solo en un repo. Ver SPEC-310.
- El quiz del sitio guarda % de grasa con 2 decimales (IMRQuiz.tsx:110-118); la app lo lee tal cual.
- 2026-11-30 (e355c2e, aviso 203): un texto de salud corregido en un lugar (check-in de 16 h) suele repetirse en otro (hito 203 "limpieza profunda"); al corregir uno, buscar la misma frase en todo lib/.
- 2026-11-30 (SPEC-313, árbol de trabajo): una promesa como "tu primer ayuno será de 16 h" se revisa también en los caminos sin tope (empezar ahora, sueño), no solo donde hay tope.
- La postura vigente del sitio sobre autofagia está en metamorfosis-web/src/data/plan14d.ts:147 ("no se sabe cuántas horas en personas"); ManualFase0.tsx y MetabolicPillars.astro no se usan en ninguna página.
- 2026-11-30 (títulos YouTube): un título "X horas + estado" reintroduce umbrales fijos que la app ya quitó; contrastar con la etapa de la app y con la secuencia entre Shorts. "Usa"/"sigue baja" describen lo que ya pasa; "gasta"/"baja" sugieren que empieza a esa hora.
- La app no es fuente limpia sobre autofagia: FastingPhase.displayName/description (fasting_status.dart:22,32,114) dicen "Autofagia… Tu cuerpo se repara" a las 24 h. Referencia válida: fasting_benefits.dart + plan14d.ts.
- (2-dic-2026, SPEC-323) Una prueba de "no adelantar fases" basada solo en nombres de FastingPhase no detecta sinónimos ("limpieza profunda", "reparación"); el barrido literal es lo que protege.
- (2-dic-2026) Los textos de check-in existen dos veces (scheduleCheckInMilestones y PredictiveTriggerEngine); las pruebas de coherencia deben cubrir ambas copias.
- (2-dic-2026) Al cambiar el motivo de un hito, buscar sus comentarios también en notification_service_mobile.dart y notification_service_web.dart.
- (2-dic-2026) Pendiente para la SPEC de 24 h: check-ins de 12 h y 16 h hablan de cetosis antes de fatBurning (18 h); aviso 202 presupone "limpieza"; señal de alarma del aviso 203 ("mareo o temblor") vs resto de la app ("mareo, temblor o palpitaciones").
- (3-dic-2026, SPEC-325) Un motivo de bloqueo se lee en la tarjeta del protocolo bloqueado: no puede insinuar que algo lo desbloquea si la regla no lo permite.
- (3-dic-2026) La casilla diabetesMedicada agrupa tipo 1 e insulina/sulfonilureas ("Tipo 1 / insulinodependiente" en el aviso): la evidencia de DM2 no se aplica tal cual a ese grupo.
- (3-dic-2026) Al cambiar un tope de assess(), revisar también efectoSobreElAyuno y los comentarios de las reglas vecinas.
- (3-dic-2026, SPEC-317) Antes de citar una fuente, revisar qué estudió: Corley 2018 es 5:2 (no ayuno por horas); Lowe 2020 muestra pérdida de masa magra con 16:8; Anton 2019 son 10 mayores con sobrepeso, 4 semanas; Pavlou 2023 es PMID 37889487 (solo DM2, supervisión real con CGM). Renal: no hay RCT; Grajower 2019 (opinión) basta como precaución; Lao 2023 es piloto 16:8 con supervisión estricta.
- (3-dic-2026) Motivos en tarjetas bloqueadas: nunca "antes de ayunar más horas, habla con tu médico" si nada lo desbloquea (M1, M2, E2 y motivo de medicada).
- (3-dic-2026) Una SPEC en una rama debe revisar hotfix paralelos que tocan los mismos archivos (SPEC-325 vs SPEC-317: "14/10" vs "14:10").
