---
name: feedback-aprobacion-spec
description: Cómo dejar una SPEC cuando Carlos la aprueba (estado, versión, preguntas resueltas, plan como orden de commits, dividir alcance en SPECs nuevas)
metadata:
  type: feedback
---

Al aprobar una SPEC, Carlos pide (SPEC-310, 28-nov-2026):
- Cabecera: `Estado: APROBADA (dd-mmm-aaaa) por Carlos · Versión: X.Y.Z` (versión de app concreta, no "por definir").
- Las preguntas abiertas aceptadas se convierten en reglas/criterios con su prueba; se elimina la sección de preguntas resueltas y queda una sección "Decisiones de aprobación (fecha)" que las resume y dice dónde quedó cada una.
- Nada queda "solo si se aprueba": si se aprobó, el archivo pasa a afectado normal.
- Lo que sale de alcance se mueve a SPECs nuevas en BORRADOR (mismo estilo) y se enlaza en "Relacionadas" y "Fuera de alcance".
- El plan técnico pasa a ser orden obligatorio de commits: (1) `SPEC-NNN: pruebas de caracterización`, (2) cambio en app, (3) commit aparte en Web_Site. El diseño interno sigue siendo orientativo.

**Why:** Carlos quiere que la SPEC aprobada sea ejecutable sin interpretar y que las dudas no queden mezcladas con requisitos.
**How to apply:** Cada vez que Carlos apruebe una SPEC con ajustes; también al proponer preguntas, preparar defaults que se puedan convertir directo en criterio.
