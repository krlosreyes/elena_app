---
name: widget-limites-de-espacio
description: Límites medidos del widget iOS de Elena (SPEC-326) para 55+: qué cabe en pequeño, rectangular y circular, colores para modo claro y método de maquetas
metadata:
  type: project
---

Límites medidos al diseñar el widget v2 (5-dic-2026, docs/diseno/widget-v2):
- Pequeño 158 pt con márgenes de 16 deja 126 pt: "Metas de hoy" (13) + "2 de 4" (17 negrita) no caben en una línea; "Ayuno: meta cumplida" no cabe junto al logo. Por eso se propuso "Metas" y "Meta cumplida" (textos pendientes de aprobación de Carlos).
- Rectangular 172×76: caben 3 líneas (título 15 + tiempo 22 + barra 8) o 4 círculos de 21 pt + "2 de 4". Las 4 barras por pilar (≈38×4 pt) no son legibles para 55+.
- La app es solo oscura: en modo claro, accent #00C49A da 2,2:1 sobre blanco; usar #00866A y los tonos 600 de las familias de pilar (justificado en el README).
- Pilar Ejercicio #2DD4BF y accent #00C49A se parecen mucho.

**Why:** Carlos pide "más marca y barras"; el contrato v1 solo trae booleanos de metas, así que las barras de avance por pilar requieren campo nuevo y revisión de privacidad.
**How to apply:** Antes de proponer algo nuevo para el widget, partir de estas medidas. Las maquetas se generan con el script Swift/AppKit de docs/diseno/widget-v2/fuente/maquetas.swift (sirve de base para otras).
