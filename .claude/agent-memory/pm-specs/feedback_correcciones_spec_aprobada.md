---
name: feedback-correcciones-spec-aprobada
description: Cómo incorporar a una SPEC ya aprobada una corrección tras auditoría (sección propia, marcas, numeración de CA, decisiones validadas)
metadata:
  type: feedback
---

Cuando Carlos aprueba una corrección a una SPEC ya APROBADA (p. ej. tras auditoría, SPEC-310, 28-nov-2026):
- Se agrega al final una sección "Corrección tras auditoría (fecha)" y además se actualizan las secciones afectadas (reglas, alcance, CA, casos borde, fuera de alcance, pruebas, no regresión, archivos afectados, orden de commits), marcando cada añadido con *(corrección tras auditoría)*.
- La corrección se aplica tal cual; no se reabre ni se convierte en pregunta.
- Si Carlos nombra un CA con un número que ya existe, se usa el siguiente libre y se anota en la sección de corrección cómo lo llamó él.
- Las decisiones del implementador que los auditores validaron se anotan en la SPEC (con su letra de auditoría) para no rediscutirlas.
- Una extensión al otro repo (regla 3 de CLAUDE.md) que Carlos no confirmó va marcada "pendiente de confirmar por Carlos" en "Decisiones de aprobación", y su commit queda condicionado.
- El orden de commits se extiende con los pendientes (numeración continua) y se anotan los hashes de los ya hechos.
- Si una corrección ya implementada se rechaza en auditoría (SPEC-310, 6b1407d), Carlos pide una sección nueva "Segunda corrección tras auditoría (fecha)": la regla/CA anterior se **reemplaza** (texto viejo tachado con ~~ ~~ y marca *(segunda corrección)*), no se suma. Se corrige hacia adelante con un commit nuevo, sin revertir el anterior.
- Las preguntas de cada corrección van con su letra propia (C1…, D1…), y las ya resueltas se tachan con la respuesta.
- Cuando Carlos da dos salidas con "o", se toma una como valor por defecto y la otra va como pregunta abierta.
- Carlos pide que los criterios de salud se prueben con personas concretas (p. ej. P72 = 45 a, 95 kg, 150 cm, cintura 190) y con la propiedad "no hay salto a mejor con peores medidas"; elegir fórmulas que la garanticen para cualquier persona.
- Decisiones de versión/publicación (qué build se sube, merge vs rebase, cuándo correr release_ios.sh) van en "Decisiones de aprobación" y como pasos del orden de commits.

**Why:** la SPEC es el registro de lo aprobado; los auditores y el implementador la leen como fuente única.
**How to apply:** cualquier cambio a una SPEC en estado APROBADA. Ver [[convenciones-spec-elena]].
