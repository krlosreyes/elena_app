# Lecciones — ciencia-coherencia

- 2026-11-28 (537674a, motor spec-118-v1): Navy métrica y cortes ACE (H 6/14/18/25, M 14/21/25/32, con >=) coinciden app/sitio. El sitio redondea en computeBodyComposition (bodyComposition.ts:84), no dentro de fatCategory.
- Riesgos a revisar siempre: toStringAsFixed(1) frente a (x*10).round()/10 en bordes .x5; (NaN).round() lanza en Dart; topes (clamp) que existen solo en un repo. Ver SPEC-310.
- El quiz del sitio guarda % de grasa con 2 decimales (IMRQuiz.tsx:110-118); la app lo lee tal cual.
- 2026-11-28 (f2fc93e/7ba67a3, SPEC-310): app y sitio coinciden en Navy, ACE, roundBodyFat, regla repetir (> 60,0 redondeado o no finito) y los 22 casos compartidos; barrido de 601 valores .x5 idéntico. ICE 0,500 exacto → "aumentado" en ambos.
- Para el % de grasa el formateador debe redondear por dentro (idempotente); si no, gráficas y tarjetas reciben el valor guardado.
- El ICE tiene el mismo patrón pendiente: se muestra con 2 decimales y se clasifica con el valor exacto (0,4972 → "0,50" + Saludable), en los dos repos.
- 2026-11-28 (6b1407d): un relleno pensado para "sin dato" (15 % H / 25 % M, score_engine.dart:295-300, sin fuente real: NHANES da ~28/40) no sirve para "dato no confiable": con medidas extremas el IMR sube y la edad metabólica baja. Mirar siempre el valor a los dos lados del umbral (60,04 frente a 60,05).
- isPartialBiometrics no se muestra ni se guarda: una regla de "IMR parcial" no tiene efecto visible.
- La edad metabólica y el FFMI de la app se ven en el panel del sitio (BioDashboard.tsx lee imr.current): cambiar el motor de la app cambia lo que muestra el sitio aunque el sitio no se toque.
- 2026-11-28 (4a56e2e/0e725ee): COHERENTE. Con repetir medidas E = 0,65 × s1 (sin FFMI, sin repartir pesos) garantiza no mejorar; comprobarlo en casos donde el término que falta pesa (FFMI alto, ICE bajo), no solo P72/P50.
- Cortes ICE 0,50/0,60 (>=) copiados a mano en tres sitios (metabolic_formulas.dart, goal_suggestion_engine.dart, bodyComposition.ts); NICE NG246 (corte 0,60) no está en ScientificSources. Revisar en cada "Riesgo alto" nuevo. El sitio no cita Browning 2010/SPEC-70 en imr-engine.ts:38,:59.
- 2026-11-30 (e355c2e, aviso 203): un texto de salud corregido en un lugar (check-in de 16 h) suele repetirse en otro (hito 203 "limpieza profunda"); al corregir uno, buscar la misma frase en todo lib/.
- 2026-11-30 (SPEC-313, árbol de trabajo): una promesa como "tu primer ayuno será de 16 h" se revisa también en los caminos sin tope (empezar ahora, sueño), no solo donde hay tope.
- La postura vigente del sitio sobre autofagia está en metamorfosis-web/src/data/plan14d.ts:147 ("no se sabe cuántas horas en personas"); ManualFase0.tsx y MetabolicPillars.astro no se usan en ninguna página.
- 2026-11-30 (títulos YouTube): un título "X horas + estado" reintroduce umbrales fijos que la app ya quitó; contrastar con la etapa de la app y con la secuencia entre Shorts. "Usa"/"sigue baja" describen lo que ya pasa; "gasta"/"baja" sugieren que empieza a esa hora.
- La app no es fuente limpia sobre autofagia: FastingPhase.displayName/description (fasting_status.dart:22,32,114) dicen "Autofagia… Tu cuerpo se repara" a las 24 h. Referencia válida: fasting_benefits.dart + plan14d.ts.
