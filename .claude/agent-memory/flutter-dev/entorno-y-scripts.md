---
name: entorno-y-scripts
description: Trampas del entorno local de Elena (Java 21 para validar.sh, sed BSD, build del simulador) y cómo se resolvieron
metadata:
  type: feedback
---

- `./scripts/validar.sh --reglas` dice "SALTADO: falta java21 (tienes-17)" aunque exportes `JAVA_HOME`, porque sdkman pone Java 17 primero en el PATH. Exporta también `PATH="$JAVA_HOME/bin:$PATH"` además de `JAVA_HOME=$(/usr/libexec/java_home -v 21)`.
- `sed -i` de macOS exige un argumento (`sed -i ''`); sin él interpreta la ruta como etiqueta y no cambia nada. Para editar usa Edit o un script de Python.
- Si cambias un layout para `textScale` alto, el desborde de 0,188 px sale de la `Column` del reloj (`_Layout` en `fasting_hero_display.dart`); para ver el detalle usa un test temporal con `FlutterError.onError` que imprima el error, porque `takeException` solo trae el resumen.
- `ios/` tiene archivos sueltos versionados por error (`-iE`, `grep`, `App Check Debug Token|debug token|appcheck`): no son parte del proyecto; deuda ajena a cualquier SPEC.

**Why:** costaron iteraciones en SPEC-329 y SPEC-330. **How to apply:** antes de correr `validar.sh --reglas` o de editar con sed, aplica estos atajos.
