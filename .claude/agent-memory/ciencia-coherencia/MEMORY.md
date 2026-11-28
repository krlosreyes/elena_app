# Lecciones — ciencia-coherencia

- 2026-11-28 (537674a, motor spec-118-v1): Navy métrica y cortes ACE (H 6/14/18/25, M 14/21/25/32, con >=) coinciden app/sitio. El sitio redondea en computeBodyComposition (bodyComposition.ts:84), no dentro de fatCategory.
- Riesgos a revisar siempre: toStringAsFixed(1) frente a (x*10).round()/10 en bordes .x5; (NaN).round() lanza en Dart; topes (clamp) que existen solo en un repo. Ver SPEC-310.
- El quiz del sitio guarda % de grasa con 2 decimales (IMRQuiz.tsx:110-118); la app lo lee tal cual.
- 2026-11-28 (f2fc93e/7ba67a3, SPEC-310): app y sitio coinciden en Navy, ACE, roundBodyFat, regla repetir (> 60,0 redondeado o no finito) y los 22 casos compartidos; barrido de 601 valores .x5 idéntico. ICE 0,500 exacto → "aumentado" en ambos.
- Para el % de grasa el formateador debe redondear por dentro (idempotente); si no, gráficas y tarjetas reciben el valor guardado.
- El ICE tiene el mismo patrón pendiente: se muestra con 2 decimales y se clasifica con el valor exacto (0,4972 → "0,50" + Saludable), en los dos repos.
