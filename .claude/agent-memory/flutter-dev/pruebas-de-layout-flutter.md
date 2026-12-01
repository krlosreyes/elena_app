---
name: pruebas-de-layout-flutter
description: Trampas al probar layout/texto en Flutter 3.41 en este repo (RenderParagraph, AnimatedCrossFade, filtros --plain-name, texto de iconos)
metadata:
  type: feedback
---

- `RenderParagraph` no expone `getLineBoundary` ni `computeLineMetrics` en 3.41. Para saber si un tramo de texto cayó en una línea, usa `getBoxesForSelection(sel, boxHeightStyle: BoxHeightStyle.max)` y compara `box.top`.
- `AnimatedCrossFade` mide el hijo oculto con ancho 0 (Positioned dentro de un Stack del tamaño del hijo visible). Al revisar cifras o líneas, salta los párrafos con `constraints.maxWidth <= 0`.
- Los iconos salen en `RichText` como glifos de uso privado (U+E000-F8FF y U+F0000+): quítalos al normalizar texto, o la comparación de texto falla.
- Un `Text.rich` con espacios de no separación NO deja atómica la cifra con su unidad si la unidad lleva "/" (por ejemplo "h/noche"): hay salto después de la barra. Un `Wrap` con la cifra en su propio `Text` sí.
- `flutter test ... --plain-name "[S0] ..."` falla corrido solo (desborde de 156 px en login) por una carrera de fuentes locales del primer caso de SPEC-316; con `[V]`/`[C]` o el archivo entero pasa.
- `ListView` solo construye lo visible: en pruebas de pantalla completa sube el alto de la vista (p. ej. 4000) si necesitas ver todas las tarjetas.

**Why:** costaron varias iteraciones en SPEC-322/316. **How to apply:** antes de escribir pruebas de texto o layout, aplica estos atajos.
