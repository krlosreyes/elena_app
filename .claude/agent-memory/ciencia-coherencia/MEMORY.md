# Lecciones — ciencia-coherencia

- 2026-11-28 (537674a, motor spec-118-v1): Navy métrica y cortes ACE (H 6/14/18/25, M 14/21/25/32, con >=) coinciden app/sitio. El sitio redondea en computeBodyComposition (bodyComposition.ts:84), no dentro de fatCategory.
- Riesgos a revisar siempre: toStringAsFixed(1) frente a (x*10).round()/10 en bordes .x5; (NaN).round() lanza en Dart; topes (clamp) que existen solo en un repo. Ver SPEC-310.
- El quiz del sitio guarda % de grasa con 2 decimales (IMRQuiz.tsx:110-118); la app lo lee tal cual.
- 2026-11-30 (e355c2e, aviso 203): un texto de salud corregido en un lugar (check-in de 16 h) suele repetirse en otro (hito 203 "limpieza profunda"); al corregir uno, buscar la misma frase en todo lib/.
- 2026-11-30 (SPEC-313, árbol de trabajo): una promesa como "tu primer ayuno será de 16 h" se revisa también en los caminos sin tope (empezar ahora, sueño), no solo donde hay tope.
- La postura vigente del sitio sobre autofagia está en metamorfosis-web/src/data/plan14d.ts:147 ("no se sabe cuántas horas en personas"); ManualFase0.tsx y MetabolicPillars.astro no se usan en ninguna página.
- 2026-11-30 (títulos YouTube): un título "X horas + estado" reintroduce umbrales fijos que la app ya quitó; contrastar con la etapa de la app y con la secuencia entre Shorts. "Usa"/"sigue baja" describen lo que ya pasa; "gasta"/"baja" sugieren que empieza a esa hora.
- La app no es fuente limpia sobre autofagia: FastingPhase.displayName/description (fasting_status.dart:22,32,114) dicen "Autofagia… Tu cuerpo se repara" a las 24 h. Referencia válida: fasting_benefits.dart + plan14d.ts.
