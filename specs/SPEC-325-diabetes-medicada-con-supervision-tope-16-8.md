# SPEC-325 — Diabetes medicada con supervisión médica: tope 16:8

Estado: APROBADA por Carlos el 3-dic-2026 (hotfix, excepción al congelamiento) · Prioridad: ALTA (seguridad) · Versión: 1.0.1, build 95

Relacionadas: SPEC-257 (cribado de ayuno), SPEC-317 (revisión completa del cribado, 1.0.2; P5 aprobada con ajuste el 3-dic).

## Decisión de Carlos (3-dic-2026)
Adelantar a un build 1.0.1+95 **solo** el ajuste P5 de SPEC-317: con diabetes medicada y supervisión médica declarada, el tope es 16:8. Regla de Carlos: "lo que no se evidencia no se aprueba".

## Problema (verificado en el código de 524cac2)
`lib/src/features/streak/domain/fasting_eligibility.dart`:
- Regla 6 (`:196-204`): diabetes medicada **sin** supervisión → tope 14:10.
- Regla 7 (`:206-214`): con supervisión médica activa → tope OMAD, también si la persona declaró diabetes medicada con insulina o sulfonilureas.
- La supervisión es una casilla que marca la persona; nadie la verifica.

Hoy, en la app publicada, una persona que usa insulina y marca la casilla puede elegir 18:6, 20:4, 22:2 u OMAD, y el motor adaptativo puede proponérselos.

## Evidencia
- No se encontró ningún ensayo de OMAD (una comida al día) ni de ayunos de 20–22 h en diabetes tipo 2 con insulina.
- Corley et al. 2018, Diabet Med (RCT, PMID 29405359): con fármacos hipoglucemiantes, cualquier tipo de ayuno aumentó la hipoglucemia.
- Pavlou et al. 2023, JAMA Netw Open (RCT, 6 meses, PMC10611992): ventana de comida de 8 h (16:8) en DM2 con obesidad, sin eventos graves; los autores piden ajustar la medicación con sulfonilureas o insulina. Es la ventana diaria más larga con ensayo de 6 meses en DM2 (Corley 2018 y Carter 2018 estudiaron 5:2). Pavlou estudió solo DM2; la casilla también agrupa tipo 1 (pregunta para SPEC-317).
- Grajower y Horne 2019, Nutrients (PMID 31003482): opinión de expertos; el ayuno en diabetes solo con supervisión y control de glucosa.

## Alcance
1. Con `diabetesMedicada` **y** `supervisionMedicaActiva`: `maxProtocol = '16:8'`, `blocked = false`, `hasMedicalSupervision = true`, con un motivo visible.
2. Nada más cambia: las reglas 1–5, la 6 sin supervisión (14:10), la 7 para quien tiene supervisión sin diabetes medicada (OMAD) y la 8 (22:2) quedan igual.

3. El aviso del onboarding de la misma regla (`efectoSobreElAyuno`, `fasting_eligibility.dart:121-123`) dice hoy "tu protocolo se limita a 14/10 hasta que ajustes la medicación con tu médico", que insinúa que ajustar la medicación desbloquea más. Pasa a: "tu protocolo se limita a 14:10; con seguimiento médico, hasta 16:8" (integrado en la frase existente sin cambiar el resto).
4. Los comentarios de las reglas 6 y 7 y el doc de `hasMedicalSupervision` se actualizan en el mismo commit.

Texto del motivo (revisado por ciencia-coherencia el 3-dic, COHERENTE):
"Con insulina o sulfonilureas, aunque tengas seguimiento médico, no sugerimos ventanas más largas que 16:8. Si cambias tu horario de ayuno, revisa con tu médico si tu medicación necesita ajuste."
Este motivo aparece en las tarjetas bloqueadas del selector (`protocol_selector_sheet.dart:204, 351`); por eso no puede insinuar que algo desbloquea más de 16:8.

## Ampliación aprobada por Carlos (3-dic-2026): IMC 18,5–20 con diabetes medicada
Hoy la regla 5 (IMC 18,5–20, tope 20:4) va antes de la 6, así que una persona con IMC 19 que usa insulina recibe 20:4. En el 95:
5. Con `diabetesMedicada` e IMC entre 18,5 y 20 manda el tope de la diabetes, que es más restrictivo: 14:10 sin supervisión (motivo de la regla 6) y 16:8 con supervisión (motivo de esta SPEC). `hasMedicalSupervision` refleja lo declarado.
6. IMC entre 18,5 y 20 **sin** diabetes medicada no cambia (20:4); su ajuste a 16:8 va en SPEC-317 (P6).

## Fuera de alcance (van en SPEC-317, 1.0.2)
- Diabetes T2 sin la casilla de medicación, IMC 18,5–20 a 16:8, insuficiencia renal, sarcopenia o fragilidad.
- Usuarios que ya tienen guardado un protocolo por encima de 16:8: lo conservan, sin migración ni aviso (igual que P8 de SPEC-317). "Iniciar ayuno" no aplica el tope a lo ya guardado (P9). El motor adaptativo sí deja de proponer protocolos por encima de 16:8 (`adaptive_engine.dart:98`).
- Fuentes nuevas en el catálogo (P12 de SPEC-317).

## Criterios de aceptación
- CA-1: diabetes medicada + supervisión → `maxProtocol == '16:8'`, `hasMedicalSupervision == true`, `blocked == false`, `reason` igual al texto aprobado.
- CA-2: en ese caso, `allows('16:8')` verdadero; `allows('18:6')`, `allows('20:4')`, `allows('22:2')` y `allows('OMAD')` falsos.
- CA-3: diabetes medicada sin supervisión → sigue 14:10 con su motivo actual.
- CA-4: supervisión sin diabetes medicada → sigue OMAD.
- CA-5: reglas 1–5 y 8 con el mismo resultado que hoy (las pruebas existentes pasan sin cambios).
- CA-8: IMC 19 + diabetes medicada → 14:10 con el motivo de la regla 6. IMC 19 + diabetes medicada + supervisión → 16:8 con el motivo de esta SPEC. IMC 19 sin diabetes → 20:4 como hoy (con y sin supervisión).
- CA-7: el aviso del onboarding para diabetes medicada dice "14:10" (no "14/10") y menciona "con seguimiento médico, hasta 16:8"; no dice que ajustar la medicación desbloquee más.
- CA-6: el selector de protocolos (`protocol_selector_sheet.dart:198`) muestra 18:6, 20:4, 22:2 y OMAD como no disponibles para este caso (prueba de widget o de la lógica que usa).

## Pruebas
- Cambia una prueba existente, por decisión de Carlos: `test/features/streak/domain/fasting_eligibility_test.dart:79-90` ("diabetes medicada CON supervisión → desbloquea OMAD") pasa a esperar 16:8 (CA-1, CA-2).
- Nuevas: CA-2, CA-6. Deben fallar sin el cambio.
- `dart format`, `flutter analyze --no-fatal-infos` (26 previos, 0 nuevos) y `flutter test` completo en verde.

## Protocolo de no regresión
Antes del cambio, correr `fasting_eligibility_test.dart` y `adaptive_engine_test.dart` en verde. Después, solo cambia la prueba de `:79-90`.

## Publicación
Build 1.0.1+95 desde `fix/apple-1-4-1-fuentes`, con docs/RELEASE_CHECKLIST.md completo (qa-auditor y ciencia-coherencia). Si el 94 aún no se envió a revisión, se envía el 95 en su lugar. Antes de publicar, Carlos cuenta en Firestore cuántas personas tienen diabetes medicada + supervisión y un protocolo guardado por encima de 16:8; si hay al menos una, se decide un aviso en una SPEC propia.

## Registro de commits (nota de trazabilidad, 3-dic-2026)
Por un error de Claude (`git commit -a` al registrar la ampliación), los mensajes quedaron cruzados con su contenido: **4ea6f16** ("ampliación aprobada…") contiene la SPEC ampliada **y** el cambio principal (tope 16:8, aviso del onboarding, CA-1, CA-2 y CA-7); **0785e6b** ("diabetes medicada con supervisión médica, tope 16:8") contiene el reordenamiento de reglas, CA-8 y la prueba del selector. El código final es el auditado (qa-auditor APROBADO CON OBSERVACIONES sobre 524cac2..0785e6b). No se reescribió la historia.
