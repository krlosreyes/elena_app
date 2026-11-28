# SPEC-311 — % de grasa con 1 decimal en todas partes y cambios entre valores redondeados

Estado: BORRADOR (28-nov-2026) · pendiente de aprobación de Carlos · Versión: por definir (después de SPEC-310, que va en la 1.0.2)

Relacionadas: SPEC-310 (redondeo único, R1 y R2; de ahí salen esta SPEC: antes P3 y la segunda parte de P8), SPEC-309 (legibilidad 55+), SPEC-312.

## Problema
Con SPEC-310 la pantalla de composición corporal, la tarjeta de Perfil y la silueta muestran "25,0 %", pero otros lugares siguen mostrando el % sin decimales, sacado del mismo valor redondeado:
1. Perfil, fila "Grasa": `auth/presentation/profile_screen.dart:460` (`toStringAsFixed(0)`). Con 24,95 guardado se ve "25 %" en Perfil y "25,0 %" en la tarjeta; con 24,45 se ve "24 %" o "25 %" según cómo redondee Dart, frente a "24,5 %".
2. Progreso: `progress/presentation/widgets/biometric_evolution_section.dart:104` ("25%") y `:208` ("25% grasa").
3. Objetivo de grasa: el texto `goal_suggestion_engine.dart:186` ("Estás en zona Obesidad (25%)") y el valor actual de la tarjeta `goals/presentation/goal_setup_screen.dart:333` (`_fmt` con `toStringAsFixed(0)`, que se usa tanto para el valor actual como para la meta).
4. Relleno del campo manual de % en el check-in: `progress/presentation/biometric_checkin_sheet.dart:74` (`toStringAsFixed(0)`). Si la persona guarda sin tocarlo, el valor cambia de 24,95 a 25.
5. **Los cambios no cuadran con los números que se ven.** `analysis/presentation/widgets/body_composition_trend_chart.dart:228` resta los valores crudos (`last.value - first.value`). Ejemplo: primero 26,24 ("26,2 %"), último 24,96 ("25,0 %"): la resta cruda da −1,28 y se muestra "−1,3", pero la persona ve que bajó 1,2. Lo mismo puede pasar en `transformation_card.dart:190, 216` y en los textos de `analysis/application/transformation_narrator.dart:94`.

## Decisiones de Carlos (28-nov)
1. Los lugares que hoy muestran el % de grasa sin decimales pasan a 1 decimal, con el mismo número de la pantalla de composición corporal (antes P3 de SPEC-310; se aceptó el valor por defecto y se movió aquí).
2. Los cambios ("−1,2 %") se calculan entre los dos valores redondeados que se ven (antes P8 de SPEC-310, segunda parte).

## Propósito
Que la persona vea el mismo número de grasa, con el mismo formato, en todos los lugares de la app, y que el cambio que se le muestra sea la resta de los dos números que tiene delante.

## Reglas
- **R1 y R2 de SPEC-310 se aplican a todos los lugares de esta SPEC.** El número sale del valor redondeado a 1 decimal y se escribe "25,0 %" (coma, 1 decimal, espacio de no separación antes del "%").
- **Metas de grasa:** siguen en enteros, como pide el selector de paso 1, con el formato "20 %" (decisión 1, valor por defecto aceptado de la antigua P3).
- **Cambio:** cambio = redondeado(último) − redondeado(primero), que da un número exacto de décimas. Se escribe con coma y 1 decimal.
- **Guardado:** no cambia nada de lo que se guarda (R3 de SPEC-310).

## Alcance (solo app, commits con prefijo `SPEC-311:`)
- Perfil "Grasa", Progreso (resumen y lista), texto y tarjeta del objetivo de grasa (valor actual), relleno del campo manual del check-in: 1 decimal con R2.
- Cambios de % de grasa en la gráfica de composición corporal, la tarjeta de transformación y los textos del narrador: calculados entre valores redondeados.

## Criterios de aceptación
**CA-1. Mismo número en todas partes.** Con 24,95 guardado (hombre), Perfil "Grasa", Progreso (resumen y lista), el texto del objetivo y el valor actual de la tarjeta de objetivo muestran "25,0 %" ("25,0 % grasa" en la lista de Progreso), igual que la pantalla de composición corporal. Con 24,45 guardado, todos muestran "24,5 %". Con 19,21, todos "19,2 %".

**CA-2. Metas en entero.** La meta sugerida y el selector de meta de grasa muestran "20 %", "17 %", "28 %", "24 %" (sin decimal, con espacio).

**CA-3. Relleno del check-in.** Con 24,95 guardado, el campo manual aparece con "25,0". Si la persona guarda sin tocar el campo, ver P1.

**CA-4. Cambios entre valores redondeados.** Primero 26,24 y último 24,96 → la gráfica muestra un cambio de "−1,2" (en la unidad de hoy, ver P2). Primero 24,96 y último 25,04 → los dos se ven "25,0 %" y el cambio se muestra como "sin cambio" (el mismo estado de hoy para cambio cero). Primero 18,04 y último 17,96 → "18,0 %" y "18,0 %", sin cambio.

**CA-5. Puntos fuera de rango.** Los puntos que SPEC-310 excluye (no finitos o > 60,0) tampoco cuentan como primero ni último para el cambio.

**CA-6. Formato fijo.** Con el iPhone en inglés se ve igual. Con el texto del sistema al máximo, el número y el "%" no se separan.

## Casos borde
- **Un solo punto válido en la serie:** no hay cambio que mostrar; se comporta como hoy con un solo punto.
- **Primero y último iguales al redondear:** "sin cambio", aunque los crudos difieran (CA-4).
- **Valor guardado por el sitio con 2 decimales** (24,95): se muestra "25,0 %" en todas partes.
- **Usuarios existentes:** solo cambia cómo se ve; no se reescribe ningún documento.
- **Cambio de cuenta / sin red:** sin efecto nuevo; los números salen del usuario actual y de la caché de Firestore, como en SPEC-310.
- **Zona horaria / varios ciclos el mismo día:** no aplica al número. El orden de los puntos para elegir primero y último no cambia.
- **Texto grande:** las filas de Perfil y Progreso con "25,0 %" no se cortan.

## Fuera de alcance
- Las reglas R1/R2, el estado "repetir medidas" y el tope de 60: SPEC-310.
- Cambios de peso, cintura y otras métricas (solo % de grasa).
- El sitio: la calculadora no muestra cambios.
- Las zonas propias de `body_composition_trend_chart.dart:482-497` (otra SPEC).
- El IMR y la edad metabólica: SPEC-312.

## Restricciones
- **Legibilidad 55+ (SPEC-309):** ningún texto nuevo gris pequeño; se conservan los tamaños actuales de cada lugar.
- **Coherencia con el sitio:** mismo formato de número que la calculadora ("25,0 %").
- **Datos de salud (Ley 1581):** ni el % ni los cambios van a registros, Crashlytics ni Analytics.
- **Texto:** español neutro, sin voseo, cercano y no clínico.

## Pruebas requeridas
- Pruebas de widget de Perfil, Progreso y tarjeta de objetivo con 24,95, 24,45 y 19,21 (CA-1); metas en entero (CA-2).
- Prueba del motor de objetivos: el texto dice "(25,0 %)" con 24,95 H.
- Prueba del relleno del check-in (CA-3).
- Prueba de la función de cambio (dominio puro) con los tres pares de CA-4 y con puntos excluidos (CA-5).
- Caracterización antes del cambio de los cambios actuales con series lejos de los cortes: deben quedar iguales en valor.

## Protocolo de no regresión
1. Todas las pruebas de SPEC-310 siguen en verde.
2. Las metas de los 8 casos compartidos no cambian (solo el formato del número actual en el texto).
3. Los cambios de series cuyos crudos y redondeados dan la misma resta quedan iguales.
4. Los 5 goldens quedan idénticos, salvo que alguno pinte uno de estos lugares (la implementación lo confirma; si cambia, se revisa la imagen en el mismo commit).
5. `dart format`, `flutter analyze` y `flutter test` en verde.

## Archivos afectados (inventario; la implementación confirma con búsqueda)
- `lib/src/features/auth/presentation/profile_screen.dart:460`
- `lib/src/features/progress/presentation/widgets/biometric_evolution_section.dart:104, 208`
- `lib/src/features/goals/application/goal_suggestion_engine.dart:186`
- `lib/src/features/goals/presentation/goal_setup_screen.dart:328-344` (separar formato del valor actual y de la meta)
- `lib/src/features/progress/presentation/biometric_checkin_sheet.dart:74`
- `lib/src/features/analysis/presentation/widgets/body_composition_trend_chart.dart:228-330`
- `lib/src/features/analysis/presentation/widgets/transformation_card.dart:190, 216`
- `lib/src/features/analysis/application/transformation_narrator.dart:94`

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. Relleno del check-in:** si la persona guarda sin tocar el campo relleno con "25,0", ¿se guarda 25,0 o se conserva el 24,95 original? → Por defecto: si el texto no cambió, se conserva el valor original (no se escribe redondeado, R3 de SPEC-310).
- **P2. Unidad del cambio:** hoy se escribe con "%". Estrictamente son puntos porcentuales. → Por defecto: se mantiene el texto de hoy, con coma ("−1,2 %"); cambiar a "puntos" sería otra SPEC.
- **P3. Textos del narrador** que comparan cambios con umbrales (p. ej. "bajaste más de 1 %"): → Por defecto: comparan el cambio entre redondeados, igual que lo que se ve.
- **P4. ¿Va en la 1.0.2 junto con SPEC-310 o en la siguiente?** → Por defecto: en la siguiente versión, después de que SPEC-310 esté publicada.
