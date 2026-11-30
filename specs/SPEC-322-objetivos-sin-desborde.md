# SPEC-322 — Objetivos de Elena sin texto cortado

Estado: APROBADA (29-nov-2026) por Carlos · Prioridad: ALTA (bloquea la puerta de calidad) · Versión: Elena 1.0.1, build 93

Rama: `fix/apple-1-4-1-fuentes` (HEAD 7da6e0a). Relacionadas: SPEC-316 (la prueba que encontró el fallo, punto 2 de `docs/RELEASE_CHECKLIST.md`), SPEC-309 (tamaño mínimo de texto de 12,5 pt y contraste), SPEC-314 (mismo formato de hotfix; criterio de texto grande CA-11), SPEC-168.0.A (paso "Tus objetivos" del onboarding, que usa la misma tarjeta), SPEC-14 (pantalla de objetivos).

## Decisiones de Carlos (29-nov)
1. **Se arregla, no se exceptúa.** El desborde de `/goals/setup` se corrige en esta rama, en vez de aprobar una excepción en la lista de SPEC-316.
2. **Sale en el build 1.0.1+93.** Es una excepción explícita al congelamiento (hasta la 1.0.2 solo SPEC-314, 313 y 310), igual que SPEC-316.

Todo lo demás de esta SPEC es propuesta y queda sujeto a su aprobación. Lo que Carlos no ha dicho va en "Preguntas abiertas", cada una con su valor por defecto.

## Problema (verificado en el código de 7da6e0a)

**Qué encontró la prueba.** La prueba de SPEC-316 (`test/router/todas_las_pantallas_test.dart`, todavía sin commit) falla en `[V] /goals/setup` y `[C] /goals/setup` con "A RenderFlex overflowed by 6.5 pixels on the right". Condiciones: 390 × 844 pt, texto del sistema a tamaño normal, con el `MinSizeTextScaler` real (SPEC-309).

**Dónde.** La fila "Actual: … → Elena: …" de cada tarjeta de meta, `GoalSuggestionCard` (`lib/src/features/goals/presentation/goal_setup_screen.dart:469-513`). Es una `Row` sin `Expanded`, `Flexible` ni `Wrap`, con cinco piezas: "Actual: <valor>", una flecha, "Elena: ", el valor sugerido y, si coincide con la sugerencia, "✓".

**Por qué.**
- La fila se diseñó para textos de 10, 10, 11 y 9 pt.
- Desde SPEC-309, `MinSizeTextScaler` dibuja todo texto a 12,5 pt como mínimo (`lib/src/core/accessibility/min_size_text_scaler.dart:24-28, 45`). La fila ocupa ahora más ancho del que tiene la columna central de la tarjeta y no tiene forma de partirse.
- Con valores largos ("Actual: 82.0 kg → Elena: 75.5 kg ✓", "2.50 L/día", "120 min/día") se pasa del borde.

**Reserva sobre la cifra.** Las pruebas dibujan con Roboto y la app con Inter / Space Grotesk (`lib/src/core/theme/app_typography.dart`). Los 6,5 px exactos pueden cambiar en el iPhone, pero el desborde existe: la fila no tiene ningún mecanismo para ceder ancho.

**Qué ve la persona.** En release no aparecen las franjas amarillas de depuración. El final de la fila queda cortado en el borde de la columna: se pierde parte del valor que Elena sugiere o el "✓". Para una persona de 55+, una cifra cortada es una meta que no se entiende.

**Dónde más aparece.** La misma tarjeta se reutiliza en el último paso del onboarding, "Tus objetivos" (`lib/src/features/onboarding/presentation/onboarding_screen.dart:38-39, 1934-1943`). Todas las cuentas nuevas pasan por ese paso. SPEC-316 no lo ve porque solo abre el primer paso del onboarding. La pantalla también se abre desde el panel de progreso de metas (`lib/src/features/goals/presentation/goals_progress_dashboard.dart:327`) y desde Perfil (`lib/src/features/auth/presentation/widgets/profile_goals_section.dart:71, 123`).

### Textos de la pantalla por debajo del mínimo (12,5 pt, SPEC-309)
Hoy todos se **dibujan** a 12,5 pt con texto normal gracias a `MinSizeTextScaler`, pero están **declarados** más chicos. Con texto grande del sistema crecen desde el tamaño declarado, así que quedan más chicos que el resto de la app. Los que tienen color de pilar o gris tenue tienen además contraste bajo (cálculo aproximado con la fórmula de WCAG 2.2, sobre el fondo real de la tarjeta compuesto sobre `#0F172A`; se confirma al implementar).

| # | Texto | Línea | Tamaño | Color | Contraste aprox. |
|---|---|---|---|---|---|
| T1 | Encabezado: "Calculé estos objetivos…" | `:201-210` | 11,5 | blanco 70 % | ~8:1 |
| T2 | Etiqueta de estado de la tarjeta (`statusLabel`, p. ej. "Riesgo aumentado", "Sin actividad · Fuerza progresiva + Cardio zona 2") | `:453-460` | **7,5** | color del pilar; **blanco 24 % si la meta está apagada** | pilar Sueño ~3,6:1; apagada ~2,2:1 |
| T3 | "Actual: <valor>" | `:471-477` | 10 | blanco 70 % | ~8:1 |
| T4 | "Elena: " | `:486-493` | 10 | `#1ABC9C` | ~7:1 |
| T5 | Valor sugerido | `:494-501` | 11 | color del pilar (activa) o blanco 70 % | pilar Sueño (`#9B59B6`) ~3,6:1 |
| T6 | "✓" | `:504-510` | 9 | `#1ABC9C` | ~7:1 |
| T7 | Mínimo del deslizador | `:592-598` | 8,5 | blanco 70 % | ~8:1 |
| T8 | "↺ Sugerencia de Elena" | `:608-615` | 9 | `#1ABC9C` | ~7:1 |
| T9 | Máximo del deslizador | `:617-623` | 8,5 | blanco 70 % | ~8:1 |
| T10 | "¿Por qué este objetivo?" / "Ocultar explicación" | `:644-653` | 10 | color del pilar al 80 % | pilar Sueño < 3,5:1 |
| T11 | Explicación (`rationale`) | `:673-680` | 11,5 | blanco 70 % | ~8:1 |

Cumplen el mínimo y no cambian: el título de la barra "OBJETIVOS DE ELENA" (13), "Elena analizó tu perfil" (13), el nombre de la meta (13) y el botón "Confirmar N objetivos" (14). Los demás colores de pilar (`lib/src/features/goals/domain/user_goal.dart:152-168`) dan entre ~5,4:1 (azul) y ~7,7:1 (naranja) sobre la tarjeta; solo el morado de Sueño queda por debajo de 4,5:1.

**Riesgo con texto grande (estimado, se confirma al implementar).**
- La fila del deslizador (T7, T8, T9) es otra `Row` con `spaceBetween` y sin partición (`:589-625`). Con texto grande puede desbordar igual que T3–T6.
- El encabezado (T1) está fuera de la lista desplazable, en una `Column` fija (`:164-217`). Con el texto más grande del sistema, encabezado + botón pueden pasar de los 844 pt de alto y desbordar hacia abajo.
- El botón "Confirmar" tiene alto fijo de 52 pt (`:240-242`). Con texto grande, su texto puede quedar cortado sin que Flutter lo reporte como error (el mismo caso que SPEC-309 resolvió en "Registrar mis medidas").

## Propósito
Que la pantalla Objetivos de Elena y el paso "Tus objetivos" del onboarding muestren cada meta completa, con su valor actual y el sugerido legibles y sin cortes, en cualquier iPhone y con cualquier tamaño de texto del sistema. Así la pantalla pasa la prueba de SPEC-316 sin excepción y el build 93 cumple la puerta de calidad. Es un arreglo de presentación: no cambia ningún cálculo, valor ni texto de salud.

## Historia
- Como persona de 55+ que configura sus metas, quiero leer completos lo que tengo hoy y lo que Elena me sugiere, aunque tenga la letra grande en el iPhone, para decidir qué metas activar.

## Alcance
1. **La fila "Actual → Elena" se parte cuando no cabe.** Si cabe en una línea, se ve como hoy. Si no cabe, pasa a dos líneas. Una cifra nunca se parte ni se corta.
2. **La fila del deslizador** (mínimo, "↺ Sugerencia de Elena", máximo) tampoco desborda: si no cabe, se reacomoda en varias líneas sin cortar cifras.
3. **La etiqueta de estado (T2) se lee completa**, en varias líneas si hace falta, sin puntos suspensivos (P5).
4. **T1–T11 declarados a 12,5 pt o más** (P2), conservando su jerarquía relativa (el valor sugerido sigue siendo el más destacado de la fila).
5. **Contraste de 4,5:1 o más** en todo texto de la tarjeta y del encabezado, con la meta activa y apagada, para los 7 tipos de meta (P6, P7).
6. **La pantalla completa no desborda con el texto más grande del sistema** (encabezado y botón incluidos) (P8).
7. Las pruebas de "Pruebas requeridas".

## Fuera de alcance
- **Cálculos y valores.** `GoalSuggestionEngine`, los valores sugeridos, los rangos del deslizador (`_sliderMin`, `_sliderMax`, `:348-356`), los pasos (`_snap`, `:358-376`), el formato de las cifras (`_fmt`, `:328-345`) y lo que se guarda en Firestore (`_save`, `:111-137`) quedan idénticos.
- **Textos.** Ninguna palabra cambia: ni `statusLabel`, ni `rationale`, ni los nombres de las metas, ni el encabezado.
- **Separador decimal.** Las cifras usan punto ("82.0 kg") por `toStringAsFixed`. En español sería coma. Cambiarlo es otra intención y afecta otras pantallas.
- **"Nutrición A-dominante"** (`user_goal.dart:69-70`). Parece un resto de la nomenclatura Tipo A/E que SPEC-309 retiró de la UI. `detalle:` para una continuación de SPEC-309; aquí no se toca.
- **El interruptor de la tarjeta** (`:519-547`). Mide 44 × 24 pt (menos de los 44 × 44 de Apple) y no anuncia su estado a VoiceOver. `sugerencia:` para una SPEC de accesibilidad aparte.
- **La flecha** entre "Actual" y "Elena" (ícono decorativo de 10 pt al 20 %). Los íconos no escalan con el texto (SPEC-309). Puede cambiar de lugar al partirse la fila, pero no de tamaño ni color.
- **La píldora de estado vacía.** Cuando `statusLabel` es `''` (fallback de `:49-61` y `:86-95`) se dibuja una píldora sin texto. Comportamiento actual; no se cambia.
- **El título de la barra** "OBJETIVOS DE ELENA" con texto grande. Es comportamiento de `AppBar` en toda la app.
- **El resto del onboarding** (encabezado "Tus objetivos personalizados", contador de objetivos, otros pasos) y cualquier otra pantalla con textos menores al mínimo. Siguen como deuda de SPEC-309.
- **Otras pantallas que la prueba de SPEC-316 encuentre.** Cada una va a su SPEC o a la lista de excepciones de SPEC-316.
- Golden tests o comparación visual.

## Criterios de aceptación

**CA-1. SPEC-316 pasa en Objetivos sin excepción.** `[V] /goals/setup` y `[C] /goals/setup` de `test/router/todas_las_pantallas_test.dart` pasan, y `kExcepciones` no tiene ninguna entrada con `/goals/setup`.

**CA-2. La tarjeta no desborda, texto normal.** Una prueba de widget de `GoalSuggestionCard`, montada con `MinSizeTextScaler` sobre escalador 1,0 y el tema real (`AppTheme.dark`), no produce ninguna excepción (`tester.takeException()` nulo) en ningún caso de la matriz de "Datos de la prueba".

**CA-3. La tarjeta no desborda, texto grande.** Lo mismo que CA-2 con `MinSizeTextScaler` sobre escalador 2,0 y sobre el escalador del tamaño más grande del sistema (P3).

**CA-4. Cifras completas.** En cada caso de CA-2 y CA-3, el valor actual, el valor sugerido y los dos extremos del deslizador se ven completos:
- ningún texto de cifra tiene puntos suspensivos ni `maxLines` que lo recorte (`didExceedMaxLines` falso);
- el número y su unidad ("75.5 kg", "2.50 L/día") quedan en la misma línea, salvo que la cifra con su unidad no quepa sola en el ancho disponible; en ese caso solo puede saltar la unidad, nunca partirse el número.

**CA-5. Una línea cuando cabe.** A 390 pt de ancho, escalador 1,0 y la meta de peso con "Actual: 82.0 kg" y "Elena: 75.5 kg ✓", la fila "Actual → Elena" ocupa una sola línea (se ve como hoy, sin el corte).

**CA-6. Etiqueta de estado completa.** Con `statusLabel` = "Sin actividad · Fuerza progresiva + Cardio zona 2" (la más larga que hoy genera el motor, `goal_suggestion_engine.dart:368, 472`), la etiqueta se ve completa, sin puntos suspensivos, en los anchos y escaladores de CA-2 y CA-3 (P5).

**CA-7. Tamaño declarado.** Todo `Text` dentro de `GoalSuggestionCard` y el texto del encabezado (T1) tienen `fontSize` de 12,5 o más (P2). Se comprueba en la prueba recorriendo los `RichText` del árbol con escalador 1,0 sin `MinSizeTextScaler`: ningún tamaño menor a 12,5.

**CA-8. Contraste.** Para los 7 tipos de meta, activa y apagada, cada texto de la tarjeta tiene un contraste de 4,5:1 o más contra el fondo de la tarjeta compuesto sobre `#0F172A` (fórmula de luminancia relativa de WCAG 2.2). Se comprueba con una prueba que calcula el contraste de cada color de texto usado por la tarjeta. Incluye el morado de Sueño (P6) y la etiqueta de estado apagada (P7).

**CA-9. Pantalla completa con texto grande.** `GoalSetupScreen` a 390 × 844 con el escalador más grande del sistema (P3), perfil con las 7 metas activas: sin excepción de layout, y el botón "Confirmar 7 objetivos" se ve completo (su texto cabe dentro del botón) (P8).

**CA-10. Mismos valores y mismo guardado.** Con el mismo perfil, los valores que muestra cada tarjeta (actual, sugerido, mínimo y máximo del deslizador) son, carácter por carácter, los mismos que en 7da6e0a. Al confirmar sin tocar nada, `saveAll` recibe las mismas metas, con los mismos `targetValue`, `startValue` e `isActive`.

**CA-11. Interacción intacta.** En la prueba de widget: tocar el interruptor llama a `onChanged` con `isActive` invertido; mover el deslizador llama a `onChanged` con el valor redondeado por `_snap`; tocar "↺ Sugerencia de Elena" vuelve a la sugerencia; "¿Por qué este objetivo?" muestra y oculta la explicación.

**CA-12. Onboarding.** El paso "Tus objetivos" del onboarding usa la misma tarjeta, así que hereda CA-2 a CA-8 sin cambios en `onboarding_screen.dart`. Verificación manual en el simulador (Protocolo, punto 6).

**CA-13. Sin cambios fuera de la pantalla.** El diff de la SPEC en `lib/` solo toca `goal_setup_screen.dart`. `user_goal.dart`, `goal_suggestion_engine.dart`, `goal_notifier.dart`, `onboarding_screen.dart`, `onboarding_goals_controller.dart` y `min_size_text_scaler.dart` quedan idénticos a 7da6e0a.

### Datos de la prueba (CA-2 a CA-6)
Datos ficticios, sin Firebase. Matriz:
- **Tipo de meta:** los 7 valores de `GoalType` (salen del enum, no de una lista escrita).
- **Estado:** activa y apagada.
- **Valores:** el caso más largo de cada tipo dentro de los rangos de `UserGoal.sliderMin/sliderMax` (p. ej. "Actual: 150.0 kg" → "Elena: 112.5 kg", "Actual: 0.00 L/día" → "Elena: 4.00 L/día", "120 min/día", "10.0 h/noche"), con el valor sugerido **distinto** del actual para que aparezca "↺ Sugerencia de Elena", y otro caso **igual** a la sugerencia para que aparezca "✓".
- **Etiqueta de estado:** la más larga (CA-6) y una vacía.
- **Explicación:** desplegada, con una explicación real del motor.
- **Ancho de la pantalla:** 320, 375, 390 y 430 pt (P4). La tarjeta se monta con el mismo margen lateral que en la pantalla (24 pt por lado).

## Casos borde
- **Meta apagada:** se ve la fila "Actual → Elena" con el valor en blanco 70 % y la etiqueta de estado. Debe cumplir lo mismo que la activa (CA-8, P7).
- **Valor sugerido igual al actual o a la sugerencia:** aparece "✓" y desaparece "↺ Sugerencia de Elena". Los dos casos entran en la matriz.
- **Valores en cero** (fallback cuando no hay usuario o el motor no cubre un tipo, `:49-61, 86-95`): "Actual: 0.0 kg → Elena: 0.0 kg". No debe desbordar.
- **iPhone SE con Zoom de pantalla** (320 pt de ancho): el caso más estrecho de la matriz (P4).
- **Texto del sistema más pequeño que el normal:** `MinSizeTextScaler` mantiene el piso de 12,5 pt. Con los tamaños declarados a 12,5 o más, nada baja de ahí.
- **Usuarios existentes:** no cambia ningún dato. Las metas guardadas se leen igual (`existingGoals`, `:46, 89-104`) y se muestran con el mismo valor.
- **Cambio de cuenta:** los borradores se arman una vez por apertura de la pantalla (`didChangeDependencies`, `:36-42`). La SPEC no cambia eso.
- **Sin red:** la pantalla no descarga nada nuevo. Si las fuentes de `google_fonts` no han descargado, el sistema usa una fuente de respaldo de ancho distinto; la fila debe partirse igual (las pruebas usan Roboto, que es justo ese caso).
- **Zona horaria, varios ciclos el mismo día:** no aplican. La pantalla no depende de la hora ni del historial de ayunos, salvo por los valores que calcula el motor, que no cambian.
- **Merge con SPEC-310 y SPEC-313:** `goal_setup_screen.dart` en `elena_app-spec310` y `elena_app-spec313` tiene los mismos 11 tamaños menores al mínimo que aquí (búsqueda de solo lectura). Se espera que sea idéntico; se confirma con `git diff` antes del merge. SPEC-310 cambia datos que lee Objetivos (`metabolicAge`, `ffmi` pueden ser nulos), pero en el motor, no en esta pantalla.

## Restricciones
- **Legibilidad 55+:** tamaño declarado de 12,5 pt o más (SPEC-309), contraste de 4,5:1 o más (WCAG 2.2, 1.4.3), sin texto gris tenue. Respeta el tamaño de texto del sistema (Dynamic Type) sin cortes. La jerarquía visual se conserva: el valor sugerido sigue siendo el texto más destacado de la fila.
- **Coherencia con el sitio:** no cambia ningún cálculo de salud (IMR, % de grasa, día metabólico) ni ningún campo de Firestore. El sitio no tiene esta pantalla.
- **Datos de salud:** las pruebas usan datos ficticios y no imprimen valores de personas. No se registra nada nuevo en Crashlytics ni en Analytics.
- **Guía 1.4.1:** ningún texto de salud nuevo ni cambiado, así que no hace falta fuente nueva en `ScientificSources`.
- **Congelamiento:** solo cambia `goal_setup_screen.dart` en `lib/`, para minimizar el riesgo del build 93 y los conflictos al fusionar.
- **Dispositivo:** iPhone. Verificación manual en el simulador con texto normal y con el tamaño más grande de accesibilidad.

## Pruebas requeridas
1. **Nueva:** `test/features/goals/presentation/goal_suggestion_card_test.dart` (nombre propuesto). Matriz de "Datos de la prueba" con escaladores 1,0, 2,0 y el más grande (CA-2 a CA-6), tamaños declarados (CA-7), interacción (CA-11).
2. **Nueva:** prueba de contraste de los colores de texto de la tarjeta, en el mismo archivo o en uno propio (CA-8). Escribe primero la caracterización: debe fallar hoy con el morado de Sueño y con la etiqueta apagada.
3. **Nueva:** `GoalSetupScreen` completa con texto grande y caracterización de valores y guardado (CA-9, CA-10). Con un doble de `goalsProvider` que registra lo que recibe `saveAll` y un perfil ficticio en `currentUserStreamProvider`.
4. **Existente, sin cambios:** la prueba de SPEC-316 (CA-1).

## Protocolo de no regresión
1. **Antes de tocar `lib/`:** escribir la caracterización de CA-10 (valores que muestra cada tarjeta y metas que recibe `saveAll` con un perfil fijo) y dejarla en verde contra 7da6e0a. Anotar el número total de pruebas de `flutter test`.
2. **Comprobar que las pruebas nuevas fallan hoy** por la razón correcta: CA-2 con "RenderFlex overflowed", CA-7 con los tamaños de T1–T11, CA-8 con el morado y la etiqueta apagada. Anotarlo en el "Registro de verificación".
3. Después del cambio: CA-10 sigue en verde sin modificarla, y el total de pruebas es el anterior más las nuevas.
4. `test/features/goals/application/goal_suggestion_engine_test.dart`, `goal_progress_computer_test.dart`, `test/features/goals/pillar_goal_resolver_test.dart` y `test/features/onboarding/application/onboarding_goals_controller_test.dart` en verde sin tocarlos.
5. `git diff --stat 7da6e0a -- lib` muestra solo `goal_setup_screen.dart` (CA-13).
6. **Manual, en el simulador** (build de profile o release, iPhone de 390 pt y SE con Zoom de pantalla), con texto normal y con el tamaño más grande de accesibilidad:
   - Perfil › Objetivos: cada tarjeta se lee completa, activar y apagar, mover el deslizador, "↺ Sugerencia de Elena", "¿Por qué este objetivo?", "Confirmar".
   - Onboarding con una cuenta de prueba nueva hasta "Tus objetivos": mismas comprobaciones, y "FINALIZAR" guarda las metas.
   - Las metas guardadas aparecen igual en Perfil y en el panel de progreso de metas.
7. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.
8. Revisión de qa-auditor sobre los commits de la SPEC.

## Archivos afectados
- `specs/SPEC-322-objetivos-sin-desborde.md` (este documento; luego, el registro de verificación).
- `lib/src/features/goals/presentation/goal_setup_screen.dart`: solo el layout y los estilos de texto de `GoalSuggestionCard` (`:378-692`), el estilo del encabezado (`:201-210`) y, si se aprueba P8, la disposición del encabezado y el alto del botón (`:164-273`).
- Nuevos en `test/features/goals/presentation/` (nombres en el plan).
- **No cambian:** `user_goal.dart`, `goal_suggestion_engine.dart`, `goal_notifier.dart`, `goal_icons.dart`, `onboarding_screen.dart`, `onboarding_goals_controller.dart`, `min_size_text_scaler.dart`, `app_router.dart`, `test/router/**` (salvo que la prueba de SPEC-316 se versione por su cuenta), `docs/RELEASE_CHECKLIST.md`.

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. ¿Hace falta revisión de ciencia-coherencia?** → Por defecto: **no**. No cambian cálculos, valores, rangos ni textos de salud; solo tamaño, color y disposición.
- **P2. ¿Qué tamaño mínimo se declara?** → Por defecto: **12,5 pt** (`kMinReadableFontSize`, SPEC-309) para los textos secundarios. El valor sugerido queda por encima (p. ej. 13 o más) para conservar la jerarquía. Alternativa: 13 pt, como la tipografía base de SPEC-309 ("12 → 13").
- **P3. ¿Qué es "el tamaño más grande del sistema" en las pruebas?** → Por defecto: escalador lineal **3,12**, equivalente al mayor tamaño de accesibilidad de iOS (texto de cuerpo de 17 pt → 53 pt), siempre envuelto en `MinSizeTextScaler`. Además 2,0, el valor de SPEC-314 (CA-11).
- **P4. ¿Qué anchos cubre "cualquier iPhone"?** → Por defecto: **320, 375, 390 y 430 pt** (SE con Zoom de pantalla, SE y mini, el de referencia, Pro Max). Esto no cambia P9 de SPEC-316, que sigue probando solo 390.
- **P5. ¿La etiqueta de estado se muestra completa o sigue con puntos suspensivos?** Hoy se corta con "…" y con 12,5 pt se cortaría más ("Sin actividad · Fuerza progre…"). → Por defecto: **completa**, en varias líneas si hace falta, y debajo del nombre de la meta cuando no quepa al lado. Es información de la persona ("Riesgo aumentado") y no debería quedar a medias.
- **P6. ¿Cómo se sube el contraste del morado de Sueño (~3,6:1)?** → Por defecto: un tono más claro del mismo morado **solo para los textos** de la tarjeta (valor sugerido, "¿Por qué este objetivo?", etiqueta de estado), hasta llegar a 4,5:1. `pillarColor` no cambia, así que el borde, el deslizador y el interruptor siguen igual, y las demás pantallas que usan ese color tampoco cambian.
- **P7. ¿Qué color lleva la etiqueta de estado de una meta apagada (hoy blanco 24 %, ~2,2:1)?** → Por defecto: **blanco 70 %**, el mismo que el resto de textos de una meta apagada (`:438, 499`). La píldora sigue tenue para que se note que la meta está apagada.
- **P8. ¿Entra en esta SPEC que la pantalla completa aguante el texto más grande** (encabezado que se desplaza con la lista y botón con alto mínimo en vez de fijo)? → Por defecto: **sí** (CA-9). Es la misma pantalla y la misma intención (que nada se corte), y el botón es el mismo arreglo que SPEC-309 hizo en "Registrar mis medidas". Si al implementar resulta que con 3,12 la pantalla ya no desborda en alto, el encabezado no se mueve.
- **P9. El cambio también se ve en el paso "Tus objetivos" del onboarding. ¿Se acepta?** → Por defecto: **sí**. Es el mismo widget y tiene el mismo corte; separarlos duplicaría la tarjeta. Se verifica a mano (Protocolo, punto 6).
- **P10. ¿Orden respecto a la prueba de SPEC-316, hoy sin commit?** → Por defecto: los commits de SPEC-322 van **antes** del commit de SPEC-316 que agrega el recorrido completo ("todas las pantallas abren…"). Así ese commit entra en verde con la lista de excepciones vacía para `/goals/setup`. Si SPEC-316 encuentra otras pantallas, su lista se decide aparte.
- **P11. ¿La SPEC se versiona antes del código?** → Por defecto: sí, `SPEC-322: SPEC aprobada` como primer commit, solo con este documento.

## Registro de verificación
Implementado el 29-nov-2026 en `fix/apple-1-4-1-fuentes`. Commits: `f5e638f` (caracterización, CA-10) y `da9dc4d` (arreglo y pruebas).

**Antes del cambio (Protocolo, punto 2), contra el código de 7da6e0a.** Comando: `flutter test test/features/goals/presentation/`.
- Caracterización CA-10 (`goal_setup_screen_valores_test.dart`): en verde contra 7da6e0a antes de tocar `lib/` (2 pruebas; esa prueba ignora el aviso de desborde porque mira valores, no layout). Total de `flutter test` en ese punto: 2523 pasan, 2 omitidas.
- Matriz de la tarjeta (CA-2, 3, 4, 6): 180 de 180 casos fallan. Motivos: `RenderFlex overflowed` de la fila "Actual → Elena" (268 avisos en la corrida) y etiqueta de estado con puntos suspensivos (`TextOverflow.ellipsis`).
- Tamaño declarado (CA-7): 14 de 14 fallan; la lista de textos menores a 12,5 coincide con T1 a T11 de esta SPEC (7,5; 8,5; 9; 10; 11; 11,5).
- Contraste (CA-8): 11 de 14 fallan (pasan solo Peso, Grasa y Ayuno con la meta activa). Ejemplos medidos: etiqueta de estado de Sueño activa 3,18:1; "¿Por qué este objetivo?" de Sueño 2,77:1; etiqueta de estado apagada 2,00:1.
- CA-5 (una línea): falla. Interacción: falla la de ejercicio por el mismo desborde (120 min/día); las otras 4 pasan.
- Pantalla completa (CA-9 y CA-7 del encabezado): 4 de 4 fallan (×1,0: desborde de 9,1 px a la derecha; ×2,0: dos desbordes a la derecha, de 56 y 7,5 px; ×3,12: desborde de 12 px hacia abajo; encabezado y fuentes de 10 a 11,5 pt).

**Después del cambio.** `flutter test test/features/goals/presentation/`: 220 de 220 en verde (214 de la tarjeta, 4 de la pantalla, 2 de caracterización). La caracterización CA-10 sigue en verde sin modificarla. `flutter test` completo en verde (con el recorrido de SPEC-316 todavía sin commit en el árbol de trabajo). `dart format` sin cambios, `flutter analyze --no-fatal-infos`: 26 avisos, los mismos de antes (0 nuevos). `git diff --stat 7da6e0a -- lib` (CA-13): solo `goal_setup_screen.dart`.

**CA-1.** `flutter test test/router/todas_las_pantallas_test.dart` completo: pasan `[V] /goals/setup` y `[C] /goals/setup`; la lista `kExcepciones` está vacía. (La prueba de SPEC-316 va en su propio commit, después de este, como dice P10.)

**Contraste medido (calculado a mano con la fórmula de WCAG 2.2, sobre el fondo de la tarjeta compuesto sobre `#0F172A`; la prueba de CA-8 lo comprueba con los colores reales de cada texto).**

| Texto | Contra la tarjeta | Contra la píldora de estado |
|---|---|---|
| Peso y Grasa (`#1ABC9C`) | 6,69:1 | 5,44:1 |
| Ayuno (`#F39C12`) | 7,37:1 | 5,96:1 |
| Ejercicio (texto `#48A2DF`, antes `#3498DB`) | 5,84:1 | 4,91:1 (antes 4,35:1) |
| Sueño (texto `#B482C8`, antes `#9B59B6`) | 5,56:1 | 4,93:1 (antes 3,18:1) |
| Hidratación (`#27AE60`) | 5,68:1 | 4,74:1 |
| Nutrición (`#E67E22`) | 5,78:1 | 4,86:1 |
| Blanco 70 % (meta activa, sobre tarjeta o explicación) | 8,0:1 a 8,8:1 | |
| Meta apagada: etiqueta en blanco 70 % (antes blanco 24 %) | 7,91:1 (tarjeta) | 5,89:1 (antes 2,01:1) |

**Diferencias con lo propuesto (para que Carlos las vea).**
1. **El azul de Ejercicio también se aclaró.** La SPEC solo preveía el morado de Sueño, medido sobre la tarjeta. Sobre la píldora de estado (que suma 12 % del color del pilar) el azul quedaba en 4,35:1, por debajo de 4,5:1. Se aclaró con el mismo criterio (solo textos; `pillarColor` no cambia).
2. **Fila "Actual → Elena".** Es un `Wrap` de piezas (Actual:, cifra, flecha, Elena:, cifra, ✓), no un `Text.rich`. Se descartó el `Text.rich` con espacios de no separación porque el salto después de la barra ("h/" y "noche") partía la unidad aunque la cifra cupiera entera en la línea siguiente. Efecto: con letra muy grande o pantalla angosta, "Actual:" puede quedar solo al final de una línea con su cifra en la siguiente. Nada se corta.
3. **Fila del deslizador.** Es un `Wrap` con `spaceBetween`. Si el mínimo, "↺ Sugerencia de Elena" y el máximo no caben juntos, el máximo queda alineado a la izquierda de su línea, no pegado al extremo derecho.
4. **Con la meta apagada** `AnimatedCrossFade` mide el deslizador oculto con ancho 0; las pruebas de cifras (CA-4) solo revisan lo que se ve.
5. **Encabezado fuera de la barra fija (P8).** Se aplicó: el encabezado ya no queda fijo; se desplaza con la lista. A ×3,12 la pantalla desbordaba 12 px hacia abajo, así que el cambio era necesario.

**Reservas.**
- Las pruebas usan Roboto (la misma fuente local de SPEC-316); la app usa Inter y Space Grotesk. El ancho exacto en el iPhone puede cambiar unos píxeles; la fila se parte igual porque no depende del ancho de una fuente.
- Hallazgo de SPEC-316 fuera de esta SPEC: `flutter test test/router/todas_las_pantallas_test.dart --plain-name "[S0] /login"` (o `"/goals/setup"`, que incluye `[S0]`) falla corrido solo, con "RenderFlex overflowed by 156 pixels" al abrir la pantalla de inicio de sesión. Pasa en la corrida completa del archivo. Parece que el primer caso de un proceso corre antes de que las fuentes locales estén listas. No es de Objetivos; queda anotado para SPEC-316. Corregido el 30-nov en el montaje de SPEC-316 (precarga de fuentes): el comando con `--plain-name "/goals/setup"` ya pasa corrido solo.

**Pendiente de Carlos (verificación manual, Protocolo punto 6).** No se pudo hacer desde este entorno. En el simulador (build de profile o release, iPhone de 390 pt y SE con Zoom de pantalla, con texto normal y con el tamaño más grande de accesibilidad): Perfil › Objetivos (leer cada tarjeta completa, activar y apagar, deslizador, "↺ Sugerencia de Elena", "¿Por qué este objetivo?", "Confirmar"); onboarding con una cuenta de prueba nueva hasta "Tus objetivos" y "FINALIZAR"; metas guardadas iguales en Perfil y en el panel de progreso. Falta también la revisión de qa-auditor (punto 8).

---

## Plan técnico (orientativo, no es requisito)

**Fila "Actual → Elena":**
- Dos piezas que no se parten: "Actual: <valor> →" y "Elena: <valor> ✓", dentro de un `Wrap` (con `spacing` y `runSpacing`), o un `Text.rich` con espacios de no separación (` `) entre cifra y unidad y entre "Elena:" y su valor.
- El `Text.rich` tiene la ventaja de que el salto lo decide el motor de texto y nunca hay desborde; el `Wrap` mantiene la flecha como `Icon`. Lo decide quien implemente; CA-4 y CA-5 valen para los dos.

**Etiqueta de estado:** el nombre y la píldora en un `Wrap`; la píldora sin `overflow: ellipsis` y sin `maxLines`.

**Fila del deslizador:** `Wrap` con `alignment: spaceBetween` o una `Row` con los extremos en `Flexible` y "↺ Sugerencia de Elena" en su propia línea cuando no quepa.

**Encabezado (P8):** moverlo como primer elemento del `ListView` (`:220-235`), y el botón con `ConstrainedBox(minHeight: 52)` en vez de `SizedBox(height: 52)`.

**Colores (P6, P7):** constantes locales de la tarjeta (p. ej. un mapa de color de texto por `GoalType`), sin tocar `UserGoal.pillarColor`. La prueba de contraste lee esas mismas constantes.

**Prueba de la tarjeta:** `MediaQuery` con `textScaler: MinSizeTextScaler(TextScaler.linear(f))` y `tester.view.physicalSize` según el ancho; `GoogleFonts.config.allowRuntimeFetching = false` como en SPEC-316. Un `testWidgets` por combinación, con nombre `"<tipo> <activa|apagada> <ancho> ×<escala>"`, para que el reporte diga cuál falló.

**Orden de commits** (en `fix/apple-1-4-1-fuentes`; cada uno con `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde; mensajes en español):
1. `SPEC-322: SPEC aprobada`. Solo este documento (P11).
2. `SPEC-322: caracterización de valores y guardado de Objetivos`. Prueba de CA-10, en verde contra el código actual.
3. `SPEC-322: las tarjetas de Objetivos no cortan texto`. Pruebas de CA-2 a CA-9 y CA-11 (comprobado antes que fallan, Protocolo punto 2) y el cambio en `goal_setup_screen.dart`.
4. `SPEC-322: registro de verificación`. Solo esta SPEC.
5. Auditoría de qa-auditor. Correcciones en commits `SPEC-322: …`.
6. Después: el commit de SPEC-316 con el recorrido completo (P10), luego `./scripts/release_ios.sh` para el 93 tras pasar `docs/RELEASE_CHECKLIST.md`, y merges (no rebase) en `spec-310-coherencia-grasa` y `spec-313-primer-ayuno`.

**Comandos para Carlos al terminar** (regla 6 de `CLAUDE.md`), propuesta:
```bash
cd ~/Proyectos/ElenaApp/elena_app
git checkout fix/apple-1-4-1-fuentes
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test test/features/goals/presentation/
flutter test test/router/todas_las_pantallas_test.dart --plain-name "/goals/setup"
flutter test
# Build 93 (solo después de pasar docs/RELEASE_CHECKLIST.md):
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```


## Decisiones de aprobación (29-nov)
- Aprobada por Carlos con los valores por defecto de todas las preguntas abiertas.
- Excepción explícita al congelamiento hasta la 1.0.2: entra en 1.0.1+93, rama `fix/apple-1-4-1-fuentes`.
