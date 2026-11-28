# Lecciones — ciencia-coherencia

- 2026-11-28 (537674a, motor spec-118-v1): Navy métrica y cortes ACE (H 6/14/18/25, M 14/21/25/32, con >=) coinciden app/sitio. El sitio redondea en computeBodyComposition (bodyComposition.ts:84), no dentro de fatCategory.
- Riesgos a revisar siempre: toStringAsFixed(1) frente a (x*10).round()/10 en bordes .x5; (NaN).round() lanza en Dart; topes (clamp) que existen solo en un repo. Ver SPEC-310.
- El quiz del sitio guarda % de grasa con 2 decimales (IMRQuiz.tsx:110-118); la app lo lee tal cual.
