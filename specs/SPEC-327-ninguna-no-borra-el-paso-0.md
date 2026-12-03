# SPEC-327 — "Ninguna" en "Diagnósticos" no borra lo declarado en el paso 0

Estado: APROBADA por Carlos el 3-dic-2026 (hotfix, build 95) · Prioridad: ALTA (seguridad) · Versión: 1.0.1, build 95 (junto con SPEC-325)

Relacionadas: SPEC-257 (cribado de ayuno), SPEC-325 (diabetes medicada con supervisión, 16:8), SPEC-317 (revisión del cribado, 1.0.2; hallazgo H4 y pregunta P14, en `elena_app-spec313/specs/SPEC-317-seguridad-cribado.md:396, 417`).

## Decisión de Carlos (3-dic-2026)
1. Se corrige en un build 1.0.1+95, junto con SPEC-325, como excepción al congelamiento por seguridad.
2. Intención única: elegir "Ninguna" en "Diagnósticos", o quedarse sin opciones ahí, nunca borra lo declarado en el paso 0 ("Antes de comenzar").

Todo lo demás de esta SPEC es propuesta.

## Problema (verificado en el código de 618e370)
- El paso 0 y el selector "Diagnósticos" escriben en la **misma** lista, `_pathologies` (`onboarding_screen.dart:316`), que se guarda tal cual en `UserModel.pathologies` (`:2037-2039`) y que lee `FastingEligibility.assess` (`fasting_eligibility.dart:131-135`). No hay campo aparte para el paso 0: sus marcas se reconocen solo por su texto.
- Las 5 marcas del paso 0 son los `pathologyFlag` de `kHealthDisclaimerConditions` (`health_disclaimer.dart:71-107`): `FastingPathologyFlags.diabetesMedicada`, `.trastornoAlimentario`, `.embarazoLactancia` (`fasting_eligibility.dart:24-27`) y `DisclaimerOnlyFlags.insuficienciaRenal`, `.sarcopeniaSevera` (`health_disclaimer.dart:44-45`). Se marcan con `_toggleDeclaredCondition` (`onboarding_screen.dart:156-170`).
- La supervisión médica (`supervisionMedicaActiva`) **no** está en el paso 0: solo se declara en "Diagnósticos" (`:381`).
- **Causa:** en "Diagnósticos", tocar "Ninguna" reemplaza la lista entera: `_pathologies = ["Ninguna"]` (`onboarding_screen.dart:2688-2689`). Borra las 5 marcas del paso 0 y, con ellas, el bloqueo de embarazo (`fasting_eligibility.dart:148`) y de trastorno alimentario (`:159`) y el tope de diabetes medicada (`:184`, `:199`). Renal y sarcopenia hoy no tienen regla en `assess`, pero se pierde la declaración (y en la 1.0.2 tendrán tope, SPEC-317 P11).
- El comentario del "Ninguna" del paso 0 ya dice lo correcto, "son listas distintas y ninguna manda sobre la otra" (`onboarding_screen.dart:172-186`): ese botón solo limpia las marcas del paso 0. El de "Diagnósticos" no cumple la regla inversa.
- **Lo que ve la persona:** en "Diagnósticos" (`:2660-2711`) aparecen marcadas las 3 condiciones del paso 0 que también son opciones ahí (embarazo, trastorno alimentario, diabetes medicada, `:378-380`), con otro nombre ("Diabetes con insulina o sulfonilureas" en vez de "Diabetes Tipo 1 / insulinodependiente"). Renal y sarcopenia **no** son opciones de "Diagnósticos": no se ven en el diálogo, pero también se borran. Tras "Ninguna", la fila "Patologías" dice "Ninguna" (`:1283`) y el aviso de "Qué cambia en tu plan" del paso 0 ya no está a la vista.
- **Quedarse sin opciones** (`:2695-2696`): solo pone `["Ninguna"]` si la lista quedó vacía, es decir, si ya no queda ninguna marca del paso 0. Hoy no borra marcas ocultas (renal, sarcopenia); se protege con pruebas para que siga así.

### Otros caminos que escriben `pathologies` (búsqueda de `pathologies:` y `'pathologies'` en `lib/`)
| Camino | Dónde | ¿Puede borrar el paso 0? | Decisión |
|---|---|---|---|
| "Ninguna" en "Diagnósticos" | `onboarding_screen.dart:2688-2689` | Sí | Entra |
| Quedarse sin opciones en "Diagnósticos" | `:2695-2696` | No hoy | Entra solo como prueba de protección |
| Desmarcar a propósito una condición del paso 0 que también está en "Diagnósticos" | `:2690-2694` | Sí, esa condición | Fuera (pregunta P2) |
| "Ninguna aplica a mí" del paso 0 | `:176-186` | Solo limpia el paso 0 (correcto) | No aplica |
| Perfil > Datos biométricos | `biometricos_detail_screen.dart:200-201` | No: solo lectura | No aplica |
| Ajustes de glucosa | `glucose_protocol_settings_sheet.dart:4` | No: no escribe `pathologies` | No aplica |
| Sitio web | `onboard.ts:108-109` (`profile.pathologies`, H1 de SPEC-317) | No: la app no lee ese campo | No aplica |
Único escritor en la app: `_finalSubmit` del onboarding (`onboarding_screen.dart:2039`).

## Solución elegida
"Ninguna" en "Diagnósticos" quita solo las opciones propias de "Diagnósticos" (incluida la supervisión médica) y conserva las 5 marcas del paso 0. Si no queda ninguna marca del paso 0, el resultado es `["Ninguna"]`, igual que hoy. Nunca se guardan juntas "Ninguna" y una marca del paso 0.

Descartada: guardar el paso 0 en un campo aparte. Cambia el esquema de Firestore que comparte el sitio, obliga a migrar usuarios, a cambiar `assess` y su lectura en el sitio y a escribir un ADR (regla 12). Demasiado riesgo para un hotfix; la solución elegida toca un solo bloque de presentación y no cambia el modelo ni `assess`.

## Qué ve la persona
- Sin marcas del paso 0: exactamente lo de hoy.
- Con marcas del paso 0: "Ninguna" se puede tocar; quita las demás opciones de "Diagnósticos" y deja marcadas las del paso 0 que se ven ahí. Debajo de "Ninguna" aparece una línea: **"Lo que marcaste en «Antes de comenzar» se mantiene."** (P1). Sin ella, tocar "Ninguna" parecería no hacer nada.
- La casilla "Ninguna" queda sin marcar mientras haya marcas del paso 0 (lo guardado no contiene "Ninguna").
- La línea nueva: 14 pt o más, mismo color que los títulos del diálogo (nada gris), español neutro. **Pasa por ciencia-coherencia** antes del commit (menciona lo declarado sobre salud).

## Criterios de aceptación
Lista de partida = lo marcado en el paso 0; luego se toca "Ninguna" en "Diagnósticos". "Resultado" = `FastingEligibility.assess` sobre el modelo que se guardaría (edad 45, IMC 24).
- CA-1: diabetes medicada (paso 0) + "Ninguna" → `pathologies == [diabetesMedicada]`; `maxProtocol == '14:10'`, motivo de `fasting_eligibility.dart:190`.
- CA-2: embarazo o lactancia + "Ninguna" → se conserva; `blocked == true`, `maxProtocol == 'Ninguno'`.
- CA-3: trastorno alimentario + "Ninguna" → se conserva; `blocked == true`.
- CA-4: diabetes medicada (paso 0) + supervisión (Diagnósticos) → 16:8 (SPEC-325). Al tocar "Ninguna": queda `[diabetesMedicada]` y el resultado es 14:10 (la supervisión es de "Diagnósticos" y se quita; ver P3). Si después marca otra vez la supervisión → 16:8.
- CA-5: insuficiencia renal o sarcopenia (paso 0) + "Hipertensión" + "Ninguna" → queda solo la marca del paso 0, sin "Hipertensión" ni "Ninguna".
- CA-6: varias marcas del paso 0 + varias de "Diagnósticos" + "Ninguna" → quedan todas las del paso 0, en el mismo orden, y ninguna propia de "Diagnósticos".
- CA-7: nada en el paso 0 ("Ninguna aplica a mí") + "Hipertensión" + "Ninguna" → `["Ninguna"]`, igual que hoy; resultado 22:2.
- CA-8: diabetes medicada (paso 0) + "Hipertensión"; se desmarca "Hipertensión" (última propia) → queda `[diabetesMedicada]`, sin "Ninguna"; 14:10. Igual con renal o sarcopenia como única marca del paso 0.
- CA-9: con marcas del paso 0, al volver atrás al paso 0 después de "Ninguna", esas marcas siguen marcadas y "Siguiente" sigue habilitado.
- CA-10: con marcas del paso 0, el diálogo muestra la línea de P1 debajo de "Ninguna"; sin marcas, no la muestra.
- CA-11: marcar una opción de "Diagnósticos" sigue quitando "Ninguna" de la lista, como hoy (`:2691`).

## Casos borde
- **Paso 0 saltado** (el sitio ya registró la aceptación vigente, `onboarding_screen.dart:685-690`): `_pathologies` llega rehidratada; si trae marcas del paso 0, también se conservan. La regla mira el texto de la marca, no la sesión.
- **Cuenta con v1 del aviso:** vuelve a ver el paso 0 (`health_disclaimer.dart:17-27`); sin cambio.
- **Marca desconocida o antigua en la lista** (ni del paso 0 ni de "Diagnósticos"): "Ninguna" la quita, como hoy. Solo se protegen las 5 del paso 0.
- **Sin red, cambio de cuenta, zona horaria, varios ciclos el mismo día:** no aplican; todo pasa en memoria del onboarding antes de guardar. El guardado no cambia.
- **Recorte del protocolo al guardar** (`onboarding_screen.dart:2069-2073`): sin cambio; ahora recibe las marcas correctas.

## Usuarios existentes ya afectados
- Lo borrado **no se puede recuperar**: no hay copia del paso 0 en otro campo ni evento de Analytics de lo marcado (búsqueda de `logEvent`/telemetría en `onboarding_screen.dart`: solo inicio y fin del onboarding, `:495, 2119`).
- **Tampoco se puede saber quiénes son.** En Firestore, una persona afectada queda igual que quien declaró "Ninguna aplica a mí" de verdad: `pathologies == ["Ninguna"]` y `healthDisclaimerVersion == 2`. Carlos puede contar esas cuentas como **techo** (afectados + quienes no tienen nada), no como número de afectados.
- Volver a pedir la declaración a todos (subir `kHealthDisclaimerVersion`) queda fuera; SPEC-317 P15 lo descartó para la 1.0.2. Si Carlos lo quiere por este hallazgo, va en una SPEC propia.

## Fuera de alcance
- Todo lo de SPEC-317: topes de renal, sarcopenia, T2 e IMC 18,5–20; aviso del tope en "Diagnósticos" (R6/CA-7); "Iniciar ayuno" sin tope (H3); texto gris del paso 0 (H2) y "Puedes cambiarlo desde tu perfil…" (H6, `onboarding_screen.dart:138`).
- Unificar los nombres de las condiciones entre el paso 0 y "Diagnósticos", y mostrar renal y sarcopenia dentro de "Diagnósticos".
- Que desmarcar a propósito una condición del paso 0 en "Diagnósticos" la quite (P2).
- Editar condiciones después del onboarding; el sitio y su `profile.pathologies` (H1).
- Subir `kHealthDisclaimerVersion` o avisar a usuarios existentes.

## Restricciones
- Datos de salud: no se registra en logs ni en Analytics nada de lo marcado.
- Legibilidad 55+: la línea nueva cumple la regla 4 de `CLAUDE.md`.
- Coherencia con el sitio: no cambia ningún cálculo ni el contrato de Firestore; `pathologies` sigue con los mismos textos.
- `FastingEligibility.assess` no cambia.

## Pruebas
- Dominio (CA-1 a CA-8, CA-11): sobre la regla de "Diagnósticos" + `assess`. CA-1 a CA-6 **deben fallar sin el cambio** (hoy dan `["Ninguna"]`). CA-7, CA-8 y CA-11 pasan hoy: son de protección.
- Widget (CA-9, CA-10): abrir "Diagnósticos" con una marca del paso 0, tocar "Ninguna", comprobar casillas y la línea de P1. CA-10 debe fallar sin el cambio. Si montar `OnboardingScreen` en prueba no es viable, se prueba el contenido del diálogo extraído y CA-9 se verifica a mano en el simulador (anotado en el informe).
- `dart format`, `flutter analyze --no-fatal-infos` (sin avisos nuevos) y `flutter test` completo en verde.

## Protocolo de no regresión
1. Antes de tocar nada: correr `health_disclaimer_screening_test.dart`, `health_disclaimer_test.dart`, `fasting_eligibility_test.dart`, `protocol_selector_sheet_diabetes_test.dart` y `onboarding_prefill_test.dart` en verde.
2. Pruebas de caracterización de la regla actual de "Diagnósticos" (incluido "Ninguna" → `["Ninguna"]` con marcas del paso 0), sin cambiar comportamiento.
3. El cambio: solo cambian las pruebas de caracterización de "Ninguna" con marcas del paso 0, que pasan a esperar CA-1 a CA-6. Ninguna otra prueba existente cambia.

## Publicación
Build 1.0.1+95 desde `fix/apple-1-4-1-fuentes`, junto con SPEC-325, con docs/RELEASE_CHECKLIST.md completo (qa-auditor y ciencia-coherencia; esta última revisa la línea de P1). Commits con prefijo `SPEC-327:`. Al fusionar con la rama de SPEC-317, el caso borde de su `:260` y H4/P14 quedan resueltos por esta SPEC (lo anota quien fusione).

## Preguntas abiertas

**Respondidas por Carlos el 3-dic-2026: P1, P2 y P3 con la respuesta por defecto.** Comentario de Carlos: "debemos blindarnos; las decisiones las toma el usuario". Se atiende en una SPEC aparte (registro y confirmación de las decisiones de salud del usuario), fuera de este hotfix.
- **P1.** ¿Se muestra la línea "Lo que marcaste en «Antes de comenzar» se mantiene." debajo de "Ninguna" cuando hay marcas del paso 0? → Por defecto: **sí, con ese texto**, tras revisión de ciencia-coherencia.
- **P2.** Desmarcar a propósito en "Diagnósticos" una condición del paso 0 (p. ej. "Diabetes con insulina o sulfonilureas") hoy la borra y quita su tope. ¿Se bloquea en este hotfix? → Por defecto: **no, se deja como hoy** (es una acción explícita sobre esa condición, no un borrado oculto); se anota para SPEC-317.
- **P3.** Con diabetes medicada del paso 0 y supervisión marcada en "Diagnósticos", "Ninguna" quita la supervisión y el tope pasa de 16:8 a 14:10. ¿Correcto? → Por defecto: **sí**; la supervisión es una opción de "Diagnósticos" y el resultado es más restrictivo.

---

## Plan técnico (propuesta, no requisito)
1. Commit 1 `SPEC-327: pruebas de caracterización del selector de Diagnósticos`: extraer la lógica de `onChanged` (`onboarding_screen.dart:2687-2698`) a una función pura junto a `pathologiesFromDisclaimer` en `health_disclaimer.dart` (p. ej. `pathologiesTrasDiagnostico(actual, opcion, marcada)`), sin cambiar el resultado, con sus pruebas de caracterización. `health_disclaimer.dart` importa Flutter (H7 de SPEC-317); se acepta como deuda existente.
2. Commit 2 `SPEC-327: "Ninguna" en Diagnósticos conserva el paso 0`: la rama de "Ninguna" conserva los `pathologyFlag` de `kHealthDisclaimerConditions`; línea de P1 como `subtitle` de "Ninguna" solo si hay marcas; pruebas de CA-1 a CA-11.

## Ajustes tras ciencia-coherencia (3-dic-2026, COHERENTE)
- Texto de P1, dos variantes elegidas con `FastingEligibility.efectoSobreElAyuno` sobre las marcas que se conservan:
  - Si alguna marca conservada afecta al ayuno (embarazo, trastorno alimentario o diabetes medicada): "Esto no quita lo que marcaste en «Antes de comenzar». Eso sigue limitando tu ayuno."
  - Si solo quedan renal o sarcopenia: "Esto no quita lo que marcaste en «Antes de comenzar»."
- El texto va como `subtitle` del `CheckboxListTile`: poner a mano ≥ 14 pt y el color de los títulos (no `onSurfaceVariant`).
- CA-12: "Diabetes con insulina o sulfonilureas" marcada solo en "Diagnósticos" + "Ninguna" → se conserva `[diabetesMedicada]`, tope 14:10 (la regla reconoce las marcas por su texto, no por la pantalla).
- Para SPEC-317 (no bloquea): "Ninguna aplica a mí" del paso 0 borra esos tres textos aunque se hayan marcado en "Diagnósticos"; nombres distintos para la misma condición ("Diabetes Tipo 1 / insulinodependiente" vs "Diabetes con insulina o sulfonilureas") pueden llevar a desmarcar por error; `_declaredNone` no se apaga desde "Diagnósticos".
