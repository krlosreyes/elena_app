---
name: formato-specs-elena
description: Convenciones de SPEC que Carlos pidió en dic-2026 (estado de borrador, decisiones fechadas, hallazgos de búsqueda, máximo de preguntas)
metadata:
  type: feedback
---

Formato que Carlos pidió explícitamente al encargar SPEC-323/324 (1-dic-2026), siguiendo el modelo de SPEC-321/322:
- Línea de estado: "BORRADOR — decisiones de Carlos tomadas el <fecha>, pendiente de visto bueno final" cuando él ya decidió lo esencial.
- Sección "Decisiones de Carlos (<fecha>)" numerada; todo lo demás es propuesta.
- Cuando la SPEC sustituye un texto o dominio, incluir tabla de cada aparición encontrada con archivo:línea y decisión (entra / fuera de alcance / no aplica).
- Preguntas abiertas: máximo 3, cada una con valor por defecto recomendado.
- Respuesta final: ruta de cada SPEC, resumen de 5 líneas, apariciones encontradas y preguntas abiertas.

- Si el encargo fija otros límites (p. ej. SPEC-326, 3-dic: hasta 6 preguntas y resumen de 8 líneas), manda el encargo; 3 y 5 son el valor por defecto.
- Cuando la propuesta comentada con Carlos choca con una regla escrita del repo (p. ej. "reiniciar a medianoche" vs METABOLIC_DAY_CONSTITUTION §1), no se decide: va como pregunta abierta con default = la regla escrita.

**Why:** Carlos revisa varias SPECs a la vez y quiere decidir rápido; listas largas de preguntas lo frenan (SPEC-321 tuvo 13).
**How to apply:** en toda SPEC nueva de Elena; si hay más dudas, resolverlas con un default en el texto y dejar solo las 3 que de verdad necesitan a Carlos. Ver también [[excepciones-congelamiento]].
