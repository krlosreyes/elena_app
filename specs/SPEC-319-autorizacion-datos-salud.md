# SPEC-319 — Autorización expresa de datos de salud (Ley 1581)

Estado: BORRADOR (28-nov-2026, segunda ronda), pendiente de aprobación de Carlos · Prioridad: ALTA (legal) · Versión: 1.0.2 (P33) · **Condición de publicación: la redacción final la revisa un abogado antes de publicar.**

Rama: `spec-310-coherencia-grasa` (worktree `elena_app-spec310`, HEAD bfd115c), la de la 1.0.2. Numeración: 310–312 y 318–320 en este worktree; 313, 315 y 317 (reservado) en `elena_app-spec313`; 314 y 316 en `elena_app`. Relacionadas: **SPEC-318** (rutas legales siempre accesibles: requisito para enlazar la Política desde el onboarding), **`Web_Site` SPEC-122** (autorización de datos de salud en el quiz; comparte el contrato de esta SPEC), SPEC-76 (declaración médica versionada), SPEC-77 (pantallas legales y `LegalFooter`), SPEC-309 (legibilidad 55+), SPEC-316 (prueba de todas las pantallas), SPEC-307 (onboarding con datos reales), SPEC-308 (reinicio del ayuno al cambiar de cuenta), SPEC-84 (cuentas del sitio con formato canónico), SPEC-207/250 (eliminar cuenta), SPEC-132 (paso de Apple Salud), SPEC-257 (cribado del ayuno, `FastingEligibility`), módulo Glucosa (consentimiento propio). En `Web_Site`: SPEC-080 y SPEC-089 (mayoría de edad con fecha de nacimiento en el quiz).

## Decisiones de Carlos (28-nov)
1. Un **paso de autorización explícita en el onboarding, antes de pedir patologías, medicación y medidas**, siguiendo el patrón de `glucose_consent_sheet.dart` y `glucose_consent.dart`.
2. El paso incluye un **enlace a la Política de privacidad**, que con SPEC-318 se abre durante el onboarding (dependencia).
3. Incluye el **aviso de que responder es opcional**. Esta SPEC define qué pasa si la persona no autoriza o no responde, con valor por defecto.
4. **Registro de la autorización con fecha:** dónde se guarda en Firestore, qué versión del texto se aceptó, sin duplicar datos de salud, cómo se revoca y coherencia con el sitio, que comparte Firestore.
5. Incluye el **`LegalFooter`** (11 pt en `textMuted`), que incumple SPEC-309.
6. Revisar qué consentimientos existen ya (declaración médica, `DisclaimerScreen` "Aceptado / Pendiente de aceptación") para **no duplicarlos**.
7. **Usuarios existentes** que ya dieron sus datos sin esta autorización: valor por defecto y pregunta.
8. **"La redacción final la revisa un abogado antes de publicar."** Los textos de esta SPEC son propuestas en español neutro, sin voseo, cercanas y legibles para 55+, y van marcados *pendiente de revisión legal*.
9. **Excepción al congelamiento:** hasta la 1.0.2 solo se trabaja en SPEC-314, 313 y 310. Esta SPEC es una excepción pedida por Carlos.

## Decisiones de Carlos (28-nov, segunda ronda)
10. **Modo básico (cambia P2).** Sin autorización, Elena se puede usar en un **modo básico sin datos de salud**: temporizador de ayuno y contenido general, **sin métricas personales** (sin IMR, % de grasa, edad metabólica, biometría, cribado personalizado ni plan). Fundamento: Decreto 1377 de 2013, art. 6 (ninguna actividad puede condicionarse a que la persona entregue datos sensibles); lo confirma el abogado. Esta SPEC define qué pantallas y providers quedan en modo básico, qué se muestra en su lugar y cómo se pasa a modo completo autorizando después. La advertencia de seguridad del ayuno en modo básico es valor por defecto, marcada para **ciencia-coherencia** (P23).
11. **Menores de 18 años:** bloqueo en el onboarding con la fecha de nacimiento, como en el sitio (Decreto 1377, art. 12). Entra en esta SPEC.
12. **Usuarios existentes (cambia P8):** autorizan antes de entrar; si no, pasan a modo básico y tienen la opción de **borrar sus datos de salud sin borrar la cuenta**. Esta SPEC define qué se borra, dónde y cómo, en coherencia con `onUserDeleted` y con el sitio.
13. **El texto "no se comparten" de Biometría** (`onboarding_screen.dart:1034-1036`) se corrige para decir con exactitud qué se comparte (con el sitio, que usa la misma cuenta y el mismo Firestore) y con quién no. Texto propuesto en T15, *pendiente de revisión legal* (cierra P12).
14. **Responsable y dominio (P15):** la Política nombra al responsable del tratamiento; el nombre lo completa Carlos. El dominio lo confirma Carlos: queda como dato a confirmar la discrepancia entre dominios (R23).
15. **El voseo del consentimiento de glucosa** (`glucose_consent.dart:31`, "tratá") se corrige en esta SPEC, con subida de versión del consentimiento de glucosa y valor por defecto para quien ya lo aceptó (R22, cierra P19).
16. **Dependencia con la SPEC del sitio** `Web_Site` SPEC-122 (autorización en el quiz), que usa el mismo contrato de datos (cierra P10).

Todo lo demás es propuesta. Lo que Carlos no ha dicho va en "Preguntas abiertas", cada una con su valor por defecto.

## Problema (verificado en este worktree y en `Web_Site`, solo lectura)

### 1. Qué pide hoy el onboarding y en qué orden
Los pasos activos se arman en `lib/src/features/onboarding/presentation/onboarding_screen.dart:592-613`. **Nada se guarda hasta el final**: `_finalSubmit` (`:2076-2089`) llama a `completeOnboarding`, que hace `saveProfile` con `merge` (`lib/src/features/onboarding/application/onboarding_controller.dart:40-60`) y después guarda línea base biométrica, IMR, ejercicio y metas.

| Orden | Paso (id) | Cuándo aparece | Datos de salud que pide | ¿Obligatorio hoy? |
|---|---|---|---|---|
| 1 | Intro: Bienvenida (100), Protocolo (105), Qué pasa en tu cuerpo (101), Día metabólico (103) (`widgets/intro_screens.dart`) | Solo instalación nueva (`:578-581`, `:593`) | Ninguno. En 105 se elige el protocolo de ayuno (preferencia, no dato de salud) | — |
| 2 | **Declaración médica (0)** (`:843-1016`) | Si no aceptó la versión vigente (`:563-566`, `:594`) | **Cribado de 5 condiciones** que se escriben en `pathologies`: diabetes tipo 1 o insulinodependiente (se guarda como "Diabetes con insulina o sulfonilureas": **medicación**), trastorno alimentario, insuficiencia renal, embarazo o lactancia, sarcopenia (`lib/src/features/auth/domain/health_disclaimer.dart:71-107`, pregunta `kHealthDisclaimerPrompt` "¿Alguna de estas aplica a ti?" en `:117`) | Sí: hay que responder y aceptar (`:2504-2510`) |
| 3 | **Biometría (1)** (`:1023`) | Si el sitio no trajo peso, estatura, cintura y % de grasa medido (`:567-572`, `:595`) | Fecha de nacimiento, sexo, peso, estatura, **cintura, cuello, cadera**, tallas | Fecha, peso, estatura y (mujeres) cadera sí (`:2511-2515`). Sexo viene marcado "M" (`:289`). Cintura y cuello se estiman de las tallas (`:425-465`) y se guardan siempre (`:2026-2027`) |
| 4 | Ritmos (2) | Siempre | Horarios de despertar, dormir y comidas | Sí |
| 5 | **Protocolo (3)** (`:1249-1286`) | Siempre | 5 preguntas de ritmo (sistema nervioso), protocolo y **"Patologías"** (diálogo "Diagnósticos", `:2660-2702`, opciones en `:368-382`) | Ritmo: opcional (`:318-324`). Patologías: viene marcada "Ninguna" (`:316`); dejarla así **declara** "sin condiciones" (`health_disclaimer.dart:147-151`) |
| 6 | Notificaciones (104) | Instalación nueva | — | — |
| 7 | **Apple Salud (200)** | Instalación nueva en iOS (`:588-590`) | Permiso de HealthKit: sueño, pasos, ejercicio, entrenamientos, peso (`legal_text.dart:113-131`) | No (permiso del sistema) |
| 8 | **Ejercicio (5, 6, 7)** | Siempre | Nivel, equipo, objetivo, **lesiones** y notas de lesiones (`:341-347`) | Lesiones: no |
| 9 | Objetivos (4) | Siempre, al final | Metas de peso y de pilares | — |

La **primera pregunta de salud es el paso 0**. Si el paso 0 no aparece, es el paso 1; si tampoco, el paso 3. Hoy no hay ninguna autorización antes de ellos.

### 2. Consentimientos que ya existen (y por qué ninguno es esta autorización)
- **Declaración médica (SPEC-76).** Campos `healthDisclaimerAccepted`, `healthDisclaimerAcceptedAt` y `healthDisclaimerVersion` en `users/{uid}` (`lib/src/shared/domain/models/user_model.dart:73-81`), versión 2 (`health_disclaimer.dart:27`). Perfil › Condiciones médicas (`/profile/disclaimer`, `app_router.dart:292-295`) muestra "Aceptado / Pendiente de aceptación" (`disclaimer_screen.dart:215-228`). **Es un aviso médico** más el cribado. No autoriza el tratamiento de datos.
- **Glucosa.** `kGlucoseConsentVersion = 1`, textos y `needsGlucoseConsentReprompt` (`lib/src/features/glucose/domain/glucose_consent.dart:19-51`); hoja con casilla (`glucose_consent_sheet.dart`); se guarda en `users/{uid}/glucose_meta/protocol` (`glucose_protocol_controller.dart:34-49`). Solo cubre las lecturas de glucosa. **Tiene voseo** en `:31` ("tratá cada valor").
- **Pie legal.** "Al iniciar sesión aceptas…" (`legal_footer.dart:29-51`). Aceptación implícita, sin registro.
- **Política de privacidad v3** (`legal_text.dart:13`). Dice "Tu uso continuado constituye aceptación de la versión actual" (`:169-171`), lo que no es una autorización expresa.
- **Apple Salud.** Permiso del sistema operativo. No es una autorización de la Ley 1581.

### 3. El sitio (comparte Firestore)
- El quiz del IMR (`Web_Site/metamorfosis-web/src/components/IMRQuiz.tsx`) pide fecha de nacimiento, sexo, peso, estatura, medidas y hábitos. Solo muestra, en `text-[11px] text-text-muted`, "Al continuar declaras que tienes 18 años o más y aceptas el aviso médico" (`:466-469`). No hay casilla ni registro. Lo resuelve `Web_Site` SPEC-122.
- `POST /api/users/onboard` escribe `profile.*`, `bio.*`, `habits.*` e `imr.*` en `users/{uid}` (`src/pages/api/users/onboard.ts:97-147`, `:175`). No escribe ningún campo de consentimiento.
- **Menores en el sitio:** el quiz pide la fecha de nacimiento completa en el primer paso (`IMRQuiz.tsx:434-447`), limita el selector con `max={maxBirthDateFor18Plus()}` (`:443`), muestra "Necesitas tener 18 años o más" (`:458-465`) y no deja avanzar con menos de 18 (`:259-266`). La edad sale de `calculateAge` (`src/lib/utils/age.ts:24-63`), pensada para replicarse "bit a bit" en la app (`:4-6`).
- El sitio ya tiene un patrón de autorización con versión para el boletín (`src/lib/newsletter/validate.ts:6-10`, SPEC-119).
- Hay **dos archivos de reglas** distintos para el mismo Firestore: `elena_app-spec310/firestore.rules` y `Web_Site/firebase/firestore.rules`. No está escrito cuál está desplegado (P5).

### 4. El pie legal no cumple SPEC-309
- `LegalFooter` usa `fontSize: 11` y `AppColors.textMuted` (`legal_footer.dart:23-27`) y lo dibuja con `RichText` (`:20`), que no toma la escala de texto del sistema: se ve a 11 pt siempre, por debajo del mínimo de 12,5 pt de SPEC-309 (`min_size_text_scaler.dart:45`).
- Los enlaces son trozos de texto de 11 pt; el área para tocar queda muy por debajo de 44 pt.
- Los `TapGestureRecognizer` se crean en cada `build` y nunca se liberan (`:37-38`, `:48-49`).

### 5. Un texto del onboarding contradice la Política
Biometría dice "Quedan en tu cuenta privada — no se comparten" (`onboarding_screen.dart:1034-1036`). La Política dice que el sitio "comparte el mismo backend Firebase" (`legal_text.dart:80-82`), y el sitio muestra esas medidas en su panel (`Web_Site/.../BioDashboard.tsx:70-107`).

### 6. Menores de edad en la app *(segunda ronda)*
- La app pide la fecha de nacimiento **completa** en Biometría (`onboarding_screen.dart:1047-1065`), con el calendario abierto hasta hoy (`lastDate: DateTime.now()`, `:1058`): acepta a un niño de 5 años.
- No la guarda: solo guarda `age` (`_ageFromBirthDate`, `:1973-1980`; `UserModel.age`, `user_model.dart:25`).
- La fecha de nacimiento llega **después** del cribado del paso 0. Si el sitio trajo la biometría completa, el paso 1 no aparece y la app no pregunta la fecha.
- Del sitio solo toma el **año**: `_readBirthYear` (`onboarding_prefill.dart:194-211`) y luego `DateTime(prefill.birthYear!, _birthDate.month, _birthDate.day)` con el 1 de enero por defecto (`onboarding_screen.dart:278`, `:649-651`). Con eso una persona nacida en diciembre aparece casi un año mayor.
- Lo único que frena a un menor hoy es el ayuno (`FastingEligibility.assess`, `fasting_eligibility.dart:136-144`) y la edición en Perfil (`profile_controller.dart:109-113`). El registro ya escribió nombre y correo en `users/{uid}` antes del onboarding (`firebase_auth_repository.dart:62-65`).

### 7. Qué depende de los datos de salud *(segunda ronda)*
- **Hoy** (`dashboard_screen.dart:305-314`) no se dibuja sin `UserModel`: con `user == null` muestra un indicador de carga para siempre.
- `currentUserStreamProvider` (`lib/src/shared/providers/user_provider.dart:15-22`) solo emite el `UserModel` con perfil completo. De él cuelgan `metabolicStateProvider` y `imrProvider` (`core/engine/metabolic_state_provider.dart:37-131`), `displayedImrProvider` y `persistedImrProvider`, que lee `imr.current` que escribe el sitio (`core/engine/imr_persistence_provider.dart:66-105`), `eatingWindowProvider` (`fasting/application/eating_window_provider.dart:26`) y las series de Análisis (`analysis/application/analysis_series_providers.dart`).
- Corren a nivel de la app, en cualquier pantalla (`lib/src/app.dart:112-201`): programación de avisos, reinicio diario, `dailySummaryPersistenceServiceProvider`, `metabolicCycleEvaluatorProvider`, `cycleScoreMigrationProvider`, `weeklyImrStalenessTriggerProvider`, `healthObserverSideEffectProvider` y la sincronización automática de Apple Salud.
- **El temporizador de ayuno no depende del perfil**, salvo el protocolo: `FastingNotifier` toma `fastingProtocol` del `UserModel` (`fasting_notifier.dart:82-87`) y, sin él, queda en "16:8" (`fasting/domain/fasting_status.dart:219`). Guarda cada ayuno en `users/{uid}/fasting_history` (`fasting_notifier.dart:235`) y programa hitos locales a 12, 18 y 24 h (`:240`).
- **Sin perfil, el ayuno arranca sin cribado:** el bloqueo médico y el tope de protocolo solo se aplican si hay `UserModel` (`dashboard/presentation/widgets/fasting_consciousness_card.dart:538-593` y `:681-683`). Con `user == null` cualquier protocolo, hasta OMAD, se puede iniciar.
- **Aprende** (`content/presentation/aprende_detail_screen.dart`) no lee el perfil.
- **Cuenta** (`auth/presentation/account_screen.dart:49-136`) necesita el `UserModel` (edita la edad).
- Si a una cuenta completa se le borran edad, peso y estatura, `AppAccount` pasa a `partialProfile` (`auth/domain/app_account.dart:27-37`) y el router la manda a `/onboarding` (`router/router_redirect.dart:73-76`).

### 8. Dónde viven los datos de salud y cómo se borran hoy *(segunda ronda)*
- Hoy solo se borran **con la cuenta**: `onUserDeleted` (`functions/src/index.ts:297-368`) borra **25** subcolecciones (`USER_SUBCOLLECTIONS`, `:61-110`; el comentario de `firebase_auth_repository.dart:195-200` dice 16 y está desactualizado), el documento raíz y la colección plana `fasting_history`. La propia lista advierte que es manual y que cada subcolección nueva puede quedar huérfana en silencio (`:93-97`).
- El código de `onUserDeleted` está en `functions/` de **este repo** (`firebase.json:6-8`). `~/Proyectos/elena-functions`, que nombra `CLAUDE.md`, no tiene código fuente propio en este momento (solo configuración y `node_modules`). Cuál se despliega lo confirma Carlos (P31).
- En el documento raíz conviven dos formatos: el de la app (`age`, `gender`, `weight`, `height`, `waistCircumference`, `pathologies`…, `user_model.dart:22-119`) y el canónico del sitio (`profile.*`, `bio.*`, `habits.*`, `imr.*`, `onboard.ts:97-147`). Las condiciones médicas están en **dos** lugares: `pathologies` (app) y `profile.pathologies` (sitio).
- El sitio no tiene opción de borrar la cuenta ni los datos.

## Propósito
Que nadie entregue datos de salud a Elena sin haber autorizado antes, de forma expresa e informada, para qué se usan; que quien no autoriza pueda usar Elena igual, en un modo básico sin datos de salud; que los menores de 18 años no entren; que Elena guarde la prueba de cada decisión (qué texto, cuándo, desde dónde) sin copiar los datos; y que la persona pueda retirar la autorización y borrar sus datos de salud sin perder su cuenta. Incluye a quienes ya usan la app y es coherente con el sitio.

## Historias
- Como persona de 60 años que instala Elena, quiero saber qué datos de salud me van a pedir y para qué, y poder leer la Política antes de decidir, para autorizar sabiendo lo que hago.
- Como persona que no quiere dar datos de salud, quiero poder usar el temporizador de ayuno y leer los contenidos, sabiendo qué cuidados tener al ayunar.
- Como persona que ya usa Elena, quiero que me pidan la autorización una sola vez y que mis datos sigan como estaban; y si no autorizo, poder borrar mis datos de salud sin perder mi cuenta.
- Como persona que cambió de opinión, quiero retirar mi autorización desde Perfil, o darla más tarde, y saber qué pasa con mis datos.
- Como Carlos, quiero poder mostrar qué versión del texto aceptó cada persona y cuándo, sin guardar dos veces sus datos de salud, y que la app y el sitio lo lean igual.

## Requisitos

**R1. Dónde va el paso.** *(segunda ronda: se agrega R17 antes)* El onboarding queda así: introducción (100, 105, 101, 103, si aparecen) → **fecha de nacimiento (R17)** → **autorización** → primer paso de datos de salud (0; si no aparece, 1; si tampoco, 3) → el resto como hoy. En todos los casos, la autorización va antes de los pasos 0, 1, 3, 200, 5, 6 y 7 (P1).

**R2. Qué dice.** Textos T1 a T9: qué datos se van a pedir, que la ley los considera sensibles, para qué se usan, que la cuenta es la misma del sitio, que no se venden ni se usan para publicidad, que autorizar es voluntario y que **sin autorizar se puede usar el modo básico**, quién es el responsable, cómo retirar la autorización y el enlace a la Política.

**R3. Acción expresa.** Casilla sin marcar al entrar. "Autorizo y sigo" solo se activa con la casilla marcada. "No autorizo" está siempre activo. El paso no se puede saltar con "SIGUIENTE" ni deslizando la página.

**R4. Si no autoriza (cuenta nueva o del sitio).** *(segunda ronda, reemplaza la versión anterior)* ~~Pantalla T10 con "Volver y autorizar", "Leer la Política" y "Cerrar sesión"; la cuenta sigue en `/onboarding`.~~ Pantalla T10. No se guarda ningún dato de salud ni la fecha de nacimiento. Opciones: "Seguir en modo básico" y "Volver y autorizar". "Seguir en modo básico" registra la decisión (R7, P3), guarda el protocolo elegido en el paso 105 con el tope de R19 y lleva a Hoy en modo básico (R18). Los pasos que quedan del onboarding (0 a 7, 104, 200) no se muestran.

**R5. Si no responde** (cierra la app en el paso de fecha de nacimiento o en el de autorización, o vuelve atrás a la introducción): no se registra nada y no se guarda nada. Al volver a abrir, el onboarding retoma desde la fecha de nacimiento.

**R6. Qué es opcional dentro de la autorización.** Esta SPEC **no cambia** qué preguntas son obligatorias en modo completo (tabla del problema 1). Los textos dicen la verdad sobre eso. Agregar "Prefiero no responder" a más preguntas es P11.

**R7. Registro.** Cada decisión ("Autorizo y sigo", "Seguir en modo básico" tras "No autorizo", "Retirar autorización") escribe **un registro** con los campos del contrato compartido (sección "Contrato compartido con el sitio"). **Nunca** incluye respuestas, medidas, fecha de nacimiento ni ningún dato de salud. El registro se escribe antes que cualquier dato de salud.

**R8. Versión.** El texto de la autorización tiene su propia versión, que empieza en 1 y es **la misma en la app y en el sitio** (contrato compartido, P24). Si cambia el texto en cualquiera de los dos, se sube la versión en los dos. Quien autorizó una versión anterior vuelve a ver el paso. Quien no autorizó sigue en modo básico y no se le pregunta de nuevo por el cambio de versión (P25).

**R9. Usuarios existentes.** *(segunda ronda, reemplaza la versión anterior)* Quien ya terminó el onboarding y no tiene una decisión registrada para la versión vigente ve, la próxima vez que abra la app y **antes de Hoy**, primero la comprobación de edad (R17, variante de usuario existente) y después la autorización (variante T11). Si autoriza, sigue a Hoy y sus datos quedan como estaban. Si no autoriza, ve T10 de usuario existente con "Seguir en modo básico", "Borrar mis datos de salud" (R21) y "Volver y autorizar". Desde ese momento usa el modo básico (R18): sus datos de salud siguen guardados, pero la app no los lee, no los muestra, no calcula con ellos y no escribe datos de salud nuevos, hasta que autorice o los borre. Las legales siguen abriendo (SPEC-318). Ver P9.

**R10. Estado, retiro y autorización posterior desde Perfil.** *(segunda ronda, reemplaza la versión anterior)* Perfil › Ayuda y legal (`/profile/ayuda`, `profile_sections_screens.dart:71-102`) agrega la fila "Tus datos de salud", visible en modo completo y en modo básico. La pantalla muestra el estado (T12), el enlace a la Política y:
- con autorización: "Retirar mi autorización" (T13). Retirar registra la decisión y pasa a modo básico. Después ofrece borrar los datos (T21) con "Borrar mis datos de salud" y "Ahora no". Retirar **ya no elimina la cuenta** (cambia P7);
- en modo básico: "Autorizar ahora" (R20) y "Borrar mis datos de salud" (R21), esta última solo si quedan datos de salud guardados.
- Eliminar la cuenta sigue en Perfil › Cuenta, como hoy.

**R11. Lo que no se duplica.**
- La **declaración médica** sigue igual, como paso aparte y después de la autorización. No cambian sus textos, su versión, sus campos ni `DisclaimerScreen`.
- El **consentimiento de glucosa** sigue siendo propio del módulo; en esta SPEC solo cambia su texto por el voseo (R22). En modo básico no se llega a él.
- El **permiso de Apple Salud** sigue siendo el del sistema y se pide después de la autorización. En modo básico no se pide ni se sincroniza.
- El **pie legal** se mantiene en login y registro para los Términos y la Política; no reemplaza esta autorización.

**R12. Coherencia con el sitio.** *(segunda ronda)* El registro y el resumen viven en `users/{uid}` con el contrato de la sección "Contrato compartido con el sitio", que `Web_Site` SPEC-122 usa sin conversión. Una autorización dada en el sitio vale en la app y al revés (misma versión de texto, R8). Una persona en modo básico en la app ve el sitio sin métricas personales (lo define SPEC-122). Borrar los datos de salud (R21) los borra también del sitio, porque son los mismos documentos.

**R13. Pie legal legible.** `LegalFooter` con el texto a 14 pt como mínimo con el tamaño normal del sistema, que crece con el tamaño de texto del sistema y respeta el mínimo de SPEC-309, en `textSecondary`, y con cada enlace como un área para tocar de al menos 44 pt de alto (P13).

**R14. Legibilidad.** En el paso de autorización, la fecha de nacimiento, T10, T17, Hoy en modo básico, la advertencia del ayuno, "Tus datos de salud" y la confirmación de borrado: cuerpo de 16 pt o más, títulos de 20 pt o más, colores `textPrimary` y `textSecondary` sin opacidad menor a 0,7, botones de 48 pt de alto o más, filas tocables de 44 pt o más (la casilla, toda la fila). Con el texto más grande del sistema, el contenido se desplaza sin cortarse.

**R15. Texto de Biometría coherente** con la Política (T15). *(segunda ronda: decisión de Carlos 13)*

**R16. Revisión legal.** La versión de los textos que llegue a App Store es la revisada por el abogado. Hasta entonces, la autorización, el modo básico, el bloqueo de menores y el borrado de datos quedan apagados con una bandera (P20). El nombre del abogado, la fecha y los cambios se anotan en "Registro de revisión legal".

**R17. Fecha de nacimiento y menores de 18.** *(segunda ronda, decisión de Carlos 11)*
- Paso nuevo **"¿Cuándo naciste?"** (T16) después de la introducción y antes de la autorización, en todo onboarding (cuenta nueva o del sitio). Pide la fecha completa (día, mes y año) con el calendario en español. Si el sitio trajo `profile.birthDate` completa, aparece ya puesta y la persona la confirma (SPEC-307). Ya no se toma solo el año del sitio.
- La edad se calcula con la misma regla del sitio (`Web_Site/.../age.ts:24-63`): se resta un año si el cumpleaños de este año todavía no llegó, con la fecha local del teléfono. Cumple 18 **el mismo día** de su cumpleaños. Quien nació un 29 de febrero cumple el 1 de marzo en los años que no son bisiestos (mismo resultado que el sitio). La prueba usa los mismos casos que el sitio (CA-21).
- **Con menos de 18 años:** pantalla T17. No se guarda la fecha ni ningún dato. Opciones: "Revisar la fecha", "Eliminar mi cuenta" (flujo actual de SPEC-207/250) y "Cerrar sesión". No hay modo básico para menores (el ayuno no está pensado para menores, `fasting_eligibility.dart:136-144`).
- Con 18 o más: sigue a la autorización. La fecha queda en memoria; en modo completo se guarda la edad como hoy (P26); en modo básico no se guarda.
- Biometría (paso 1) deja de pedir la fecha (ya se pidió).
- **Usuarios existentes:** si su `age` guardada (o la edad de `profile.birthDate`) es menor de 18, ven T17 (variante de usuario existente, con "Borrar mis datos de salud" además de "Eliminar mi cuenta") antes de la autorización. No se les vuelve a pedir la fecha si ya son mayores (P27).

**R18. Modo básico.** *(segunda ronda, decisión de Carlos 10)* Lo usa quien no autoriza (R4), el usuario existente que no autoriza (R9) y quien retira la autorización (R10).
- **Pantallas disponibles** (lista cerrada; cualquier otra ruta privada lleva a Hoy en modo básico):

| Pantalla | Ruta | En modo básico |
|---|---|---|
| Hoy (modo básico) | `/dashboard` | Saludo con el nombre; tarjeta de ayuno (temporizador) con el protocolo y su tope (R19); la línea de seguridad y el enlace a la advertencia (T19); "Aprende con Elena"; tarjeta "Activa tu plan personal" (T18). Sin pilares, puntaje del día, IMR, foco de hoy, comidas, ventana de alimentación, reloj circadiano ni semana cerrada |
| Aprende | `/aprende` | Igual que hoy (no lee el perfil) |
| Perfil (modo básico) | `/profile` | Nombre y correo; filas: Cuenta, Notificaciones, Ayuda y legal. Sin biometría, insignias, objetivos, protocolo, ritmos, ejercicio, salud ni composición corporal |
| Cuenta (modo básico) | `/profile/cuenta` | Nombre, correo, cerrar sesión, eliminar cuenta. Sin edad ni estatura |
| Ayuda y legal | `/profile/ayuda` | Igual que hoy más "Tus datos de salud" (R10) |
| Tus datos de salud | ruta nueva (P22) | R10 |
| Notificaciones | `/profile/notificaciones` | Solo los avisos del ayuno |
| Fuentes científicas, Política, Términos | `/profile/fuentes`, `/legal/*` | Igual que hoy |
| Autorización | ruta nueva (P22) | Para pasar a modo completo (R20) |

- **No disponibles** (llevan a Hoy en modo básico): `/analysis` y todas sus subrutas (incluida `/analysis/glucosa`), `/progress`, `/reloj`, `/profile/body-composition`, `/profile/biometricos`, `/profile/salud`, `/profile/disclaimer`, `/profile/badges`, `/profile/ritmos`, `/profile/protocolo`, `/profile/objetivos`, `/profile/ejercicio`, `/nutrition/*`, `/goals/setup`, `/sleep-routine`, `/retos`. `/open/imr` y `/open/welcome` llevan a Hoy en modo básico.
- **Providers y procesos que no leen ni escriben datos de salud en modo básico:** `currentUserStreamProvider` emite `null`; `metabolicStateProvider`, `imrProvider`, `longitudinalImrProvider`, `displayedImrProvider` y `persistedImrProvider` (no se lee `imr.current` del sitio), `imrPersistenceProvider`, `weeklyImrSnapshotServiceProvider`, `weeklyImrStalenessTriggerProvider`, `eatingWindowProvider`, las series de `analysis_series_providers.dart`, `dailySummaryPersistenceServiceProvider`, `metabolicCycleEvaluatorProvider`, `cycleScoreMigrationProvider`, `healthObserverSideEffectProvider`, la sincronización de Apple Salud (`app.dart:112-201`), el motor adaptativo (`adaptive_engine.dart`), glucosa, sueño, hidratación, ejercicio y nutrición. La programación de avisos solo programa los del ayuno.
- **Lo que sí escribe el modo básico:** los ayunos en `fasting_history` (inicio, fin, protocolo; P28), el protocolo elegido (`fastingProtocol` en el documento raíz, que es una preferencia), la decisión (R7) y que vio la advertencia del ayuno (R19). Nada más.
- Al cambiar de cuenta, el modo se recalcula con la cuenta nueva (como SPEC-308 hace con el ayuno).

**R19. Seguridad del ayuno en modo básico.** *(segunda ronda, valor por defecto, para ciencia-coherencia, P23)*
- Sin cribado no se sabe si el ayuno es seguro para la persona. Por eso, en modo básico:
  - **Antes del primer ayuno** se muestra la advertencia T19 completa, con el botón "Entendido". Se registra que la vio (versión de la advertencia y fecha), sin preguntar nada sobre su salud. Si la advertencia cambia de versión, se muestra de nuevo.
  - La tarjeta de ayuno muestra siempre la línea corta de T19 con el enlace a la advertencia completa.
  - **Tope de protocolo: 14:10** (el mismo que la app aplica hoy a quien declara diabetes con insulina o sulfonilureas, `fasting_eligibility.dart:196-204`). Los protocolos más largos se ven con candado y el texto T20. Si el protocolo guardado o el que trae `FastingState` por defecto ("16:8") pasa el tope, se usa 14:10.
  - Los avisos de hitos solo se programan hasta la meta del protocolo (con 14:10, no hay avisos de 18 ni de 24 h). El temporizador no corta el ayuno: si la persona sigue después de la meta, se ve como hoy.
- Un ayuno en curso al pasar de modo completo a básico (usuario existente que no autoriza o retira) **no se corta**: sigue con su hora de inicio y la meta mostrada pasa a la del tope.

**R20. Pasar a modo completo autorizando después.** *(segunda ronda)* Desde "Activa tu plan personal" en Hoy (T18) o desde Perfil › Ayuda y legal › Tus datos de salud › "Autorizar ahora", se abre la autorización (T1-T9). Al autorizar:
- **cuenta que nunca dio datos** (o los borró): sigue al onboarding desde la fecha de nacimiento (R17) y luego los pasos de datos (0, 1, 2, 3, 200, 5, 6, 7, 4). El ayuno en curso no se corta. Al terminar, si el cribado bloquea el ayuno (`FastingEligibility`) y hay uno en curso, se muestra el mensaje "Ayuno no recomendado" que ya existe (`fasting_consciousness_card.dart:543-590`) con la opción de terminarlo (P29);
- **cuenta con datos guardados** (usuario existente que no había autorizado o que retiró): vuelve a Hoy completo con sus datos, sin onboarding;
- si en ese momento hay que volver a aceptar la declaración médica (versión nueva), se muestra el paso 0 como hoy.

**R21. Borrar mis datos de salud sin borrar la cuenta.** *(segunda ronda, decisión de Carlos 12)*
- **Dónde está la opción:** T10 de usuario existente, después de retirar la autorización (R10), en "Tus datos de salud" en modo básico, y en T17 de usuario existente.
- **Confirmación:** T21, con lo que se borra y lo que no, y "Borrar mis datos de salud" / "Cancelar".
- **Qué se borra** (lista propuesta, la confirma el ADR y se verifica en el commit de caracterización; P30):
  - En el documento raíz `users/{uid}`, formato de la app: `age`, `gender`, `weight`, `height`, `waistCircumference`, `neckCircumference`, `hipCircumference`, `bodyFatPercentage`, `pantSize`, `shirtSize`, `isMeasurementEstimated`, `imrStdDev`, `confidenceLevel`, `pathologies`, `activityLevel`, `weeklyAdherence`, `exerciseGoalMinutes`, `nervousSystem`, `nervousSystemDeclared`, `nervousSystemScore`, `protocolWarningAccepted`, `healthDisclaimerAccepted`, `healthDisclaimerAcceptedAt`, `healthDisclaimerVersion` (para que el cribado se vuelva a pedir si autoriza otra vez) y las metas de peso y de pilares.
  - En el documento raíz, formato del sitio: `profile.birthDate`, `profile.age`, `profile.gender`, `profile.pathologies`, `profile.goals`, todo `bio`, todo `habits` y todo `imr` (`current` e `history`).
  - Subcolecciones: `sleep_history`, `nutrition_history`, `hydration_history`, `exercise_history`, `biometric_history`, `metabolic_cycles`, `daily_summary`, `streak_history`, `imr_history`, `protocol_adjustments`, `fasting_checkins`, `sleep_routines`, `exercise_meta`, `glucose_meta`, `glucose_readings`, `meal_presets`, `alcohol_session`, `alcohol_history`.
- **Qué no se borra:** la cuenta de Firebase Auth; en el documento raíz, `id`, `name`, `email`, foto, `fastingProtocol`, horarios (`profile` circadiano de la app), preferencias de avisos, `meta`, `waitlist`, `founder`, `crm`, `app`, `consents`; las subcolecciones `consents`, `fasting_history` (la usa el modo básico, P28), `app_state`, `post_reads`, `badges`, `gamification`, `streak_meta`, `fcm_tokens`. Tampoco los datos de la app Salud del iPhone, que maneja la persona en esa app.
- **Cómo:** una función en la nube invocable, `deleteHealthData`, en el mismo archivo que `onUserDeleted`, con el Admin SDK. Solo actúa sobre el `uid` de quien la llama (del token, nunca del cuerpo). Borra la lista en un orden que, si falla a mitad, se puede repetir sin efectos raros (cada paso es idempotente), y al final escribe un registro `health_data_deletion` (contrato) y deja el resumen en "no autorizado". La app la llama; el sitio también (SPEC-122). Las listas `HEALTH_DATA_SUBCOLLECTIONS`, `HEALTH_DATA_ROOT_FIELDS` y la de lo que se conserva viven junto a `USER_SUBCOLLECTIONS`, y una prueba falla si una subcolección de `USER_SUBCOLLECTIONS` no está clasificada en una de las dos (así una subcolección nueva no queda fuera en silencio).
- **Sin red:** el botón pide conexión. Sin conexión se muestra "Necesitas conexión a internet para borrar tus datos. Inténtalo cuando tengas señal." y no se borra nada.
- **Si falla en el servidor:** "No pudimos borrar todos tus datos. Inténtalo de nuevo." La persona sigue en modo básico; repetir completa el borrado.
- **Después:** la persona sigue en modo básico con su cuenta. En el teléfono se limpian los datos de salud guardados localmente (caché de Firestore de esos documentos y lo que haya en `SharedPreferences`, lista en el plan). Mensaje "Listo. Borramos tus datos de salud."
- **Coherencia con `onUserDeleted`:** `deleteHealthData` borra un subconjunto de lo que borra `onUserDeleted`. `onUserDeleted` agrega `consents` a su lista (P6).

**R22. Consentimiento de glucosa sin voseo.** *(segunda ronda, decisión de Carlos 15)* En `kGlucoseConsentBody` (`glucose_consent.dart:31`), "tratá cada valor como una referencia" pasa a "toma cada valor como una referencia" (T22). `kGlucoseConsentVersion` sube de 1 a 2. **Quien ya aceptó la versión 1 no vuelve a ver el consentimiento** (valor por defecto, P32): el cambio corrige la forma, no lo que se autoriza. Para eso se agrega la versión mínima válida (`kGlucoseConsentMinValidVersion = 1`) y `needsGlucoseConsentReprompt` compara con ella; las aceptaciones nuevas guardan la versión 2. El resto del texto no cambia. Se revisa el resto de textos visibles del módulo de glucosa y de esta SPEC con la misma búsqueda de voseo que usa el sitio (`Web_Site/CLAUDE.md`, sección 4).

**R23. Responsable del tratamiento y dominio en la Política.** *(segunda ronda, decisión de Carlos 14)* La Política de la app (`legal_text.dart`) nombra al responsable del tratamiento con su nombre, su identificación y el correo de contacto, en una sección propia al principio. Los valores quedan como campos **a completar por Carlos**: `{RESPONSABLE_NOMBRE}`, `{RESPONSABLE_ID}`, `{CORREO_CONTACTO}`, `{DOMINIO}`. Esos mismos valores se usan en T5. Sube `kPrivacyPolicyVersion` (de 3 a 4). **Dato a confirmar por Carlos**, sin cambiar nada hasta su respuesta:

| Dónde | Dominio | Correo |
|---|---|---|
| Política de la app (`legal_text.dart:60`, `:111`, `:210`) | `metamorfosisreal.com` | `contacto@metamorfosisreal.com` |
| `CLAUDE.md` de la app y `astro.config.mjs:18` del sitio | `metamorfosisvital.com.co` | — |
| `Web_Site` SPEC-111 (en progreso) | `metamorfosisreal.org` | `hola@metamorfosisreal.org` (envío) |
| Política del sitio (`privacidad.astro:31-36`) | — | `metamorfosisvitaloficial@gmail.com`; responsable "Carlos Reyes (en representación de Metamorfosis Real)" |

**R24. Contrato compartido y dependencia con el sitio.** *(segunda ronda, decisión de Carlos 16)* El contrato de la sección siguiente es el mismo que usa `Web_Site` SPEC-122. Cualquier cambio al contrato se hace en las dos SPEC y en el ADR a la vez. Las dos repos tienen el mismo archivo de casos (`health_data_consent_contract.json`) y una prueba que lo lee, como `metabolic_cases.json` de SPEC-121 del sitio.

## Contrato compartido con el sitio (app y `Web_Site` SPEC-122) *(segunda ronda)*
Va en el ADR. La app y el sitio lo escriben y lo leen igual.

**Registro**, `users/{uid}/consents/{id automático}`, solo agregar (se crea, no se modifica ni se borra desde el cliente):

| Campo | Tipo | Valores |
|---|---|---|
| `type` | texto | `health_data` (decisión) o `health_data_deletion` (borrado, solo lo escribe `deleteHealthData`) |
| `decision` | texto | `granted`, `denied`, `revoked` (en `health_data_deletion` no va) |
| `textVersion` | entero | versión compartida del texto de la autorización (empieza en 1) |
| `privacyPolicyVersion` | texto | versión de la Política que se enlazó, con prefijo de origen: `app-4`, `web-2026-11-26` |
| `recordedAt` | Timestamp | hora del servidor (`serverTimestamp`) |
| `clientAt` | Timestamp | hora del teléfono o del navegador |
| `tzOffsetMinutes` | entero | diferencia con UTC del teléfono o del navegador |
| `source` | texto | `ios` o `web` |
| `appVersion` | texto o nulo | versión de la app (`1.0.2+93`); en el sitio, nulo |
| `context` | texto | `onboarding`, `existing_user`, `profile`, `basic_home` (app); `quiz`, `dashboard` (sitio); `deletion` |

**Resumen** en el documento raíz, `users/{uid}.consents.healthData`: `{ status: 'granted' | 'denied' | 'revoked', textVersion: entero, at: Timestamp, source: 'ios' | 'web' }`. Lo escribe quien registra la decisión, en la misma operación cuando se puede (en el sitio, en el mismo lote del Admin SDK; en la app, ver plan).

**Cómo se lee** (función pura igual en los dos lados): sin resumen, o `granted` con `textVersion` menor que la vigente → **pendiente** (se pregunta); `granted` con la vigente o mayor → **modo completo**; `denied` o `revoked` → **modo básico** (no se pregunta de nuevo; la persona autoriza cuando quiera).

**Nunca** van en el registro ni en el resumen: respuestas, medidas, fecha de nacimiento, edad, condiciones, resultados, nombre ni correo.

## Textos propuestos (*pendiente de revisión legal*)
Español neutro, sin voseo. Entre llaves, lo que cambia según el caso.

- **T1. Título:** "Antes de seguir: tus datos de salud"
- **T2. Qué te vamos a preguntar:** "Para armar tu plan, Elena te va a preguntar por tu salud: tu peso, tu estatura y algunas medidas del cuerpo; si tienes alguna condición médica o diagnóstico; si usas insulina u otro medicamento para la diabetes; si tienes lesiones; y, si quieres conectarla, datos de la app Salud.\n\nLa ley colombiana (Ley 1581 de 2012) considera estos datos sensibles. Por eso te pedimos tu autorización antes de preguntarte."
- **T3. Qué hacemos con ellos:**
  - "Los usamos solo para calcular tu IMR, darte recomendaciones y cuidar que tu ayuno sea seguro para ti."
  - "Quedan guardados en tu cuenta. Es la misma cuenta del sitio web de Metamorfosis, así que también los ves allí."
  - "No los vendemos ni los usamos para publicidad."
  - "Puedes retirar tu autorización o borrar tus datos de salud cuando quieras en Perfil › Ayuda y legal › Tus datos de salud."
- **T4. Es tu decisión:** *(segunda ronda)* "Autorizar es voluntario: no tienes la obligación de darnos datos de salud. Si no autorizas, no guardamos ninguno y puedes usar Elena en modo básico: el temporizador de ayuno y los contenidos de Aprende. Sin tus datos no podemos calcular tu IMR, tu % de grasa ni tu edad metabólica, ni armar tu plan. Algunas preguntas, como tus lesiones, las preguntas sobre tu ritmo o la conexión con la app Salud, puedes dejarlas sin responder."
- **T5. Responsable:** "Responsable de tus datos: {RESPONSABLE_NOMBRE}. Si tienes preguntas o quieres ejercer tus derechos, escribe a {CORREO_CONTACTO}." (R23)
- **T6. Enlace:** "Leer la Política de privacidad"
- **T7. Casilla:** "Autorizo a Elena a guardar y usar mis datos de salud como se explica aquí."
- **T8. Botón principal:** "Autorizo y sigo"
- **T9. Botón secundario:** "No autorizo"
- **T10. Si no autoriza.** *(segunda ronda)* Título: "Está bien, es tu decisión".
  - Cuenta nueva: "No guardamos ningún dato de salud. Puedes usar Elena en modo básico: el temporizador de ayuno y los contenidos de Aprende. Si cambias de opinión, puedes autorizar cuando quieras desde Hoy o desde Perfil." Botones: "Seguir en modo básico", "Volver y autorizar".
  - Usuario existente: "No vamos a usar tus datos de salud. Siguen guardados en tu cuenta hasta que decidas qué hacer con ellos: puedes borrarlos ahora o más adelante desde Perfil › Ayuda y legal › Tus datos de salud. Mientras tanto, puedes usar Elena en modo básico." Botones: "Seguir en modo básico", "Borrar mis datos de salud", "Volver y autorizar".
- **T11. Usuario existente, entrada:** "Desde esta versión te pedimos tu autorización expresa para usar tus datos de salud. Tus datos siguen como estaban." En T2, "te va a preguntar por" pasa a "usa los datos que ya nos diste sobre".
- **T12. Perfil:** fila "Tus datos de salud". Estado: "Autorizaste el {2 dic 2026} · texto versión {1}", "No autorizaste. Estás usando el modo básico." o "Retiraste tu autorización el {fecha}. Estás usando el modo básico." *(segunda ronda)*
- **T13. Retirar:** *(segunda ronda)* Botón "Retirar mi autorización". Confirmación: "¿Retirar tu autorización?" / "Si la retiras, dejamos de usar tus datos de salud y Elena pasa a modo básico: el temporizador de ayuno y los contenidos de Aprende. Tus datos siguen guardados hasta que decidas borrarlos." Botones: "Retirar mi autorización" y "Cancelar".
- **T14. Pie legal:** "Al {iniciar sesión|registrarte} aceptas los Términos de uso y la Política de privacidad." con los dos enlaces como botones debajo (P13, P14).
- **T15. Biometría** *(segunda ronda, reemplaza `onboarding_screen.dart:1034-1036`)*: "Estas medidas nos sirven para estimar tu composición corporal sin pedirte que adivines tu % de grasa. Se guardan en tu cuenta de Metamorfosis, que es la misma en esta app y en el sitio web {DOMINIO}: allí también las ves. Las guardamos en los servidores de Google (Firebase), que trabaja para nosotros. No las vendemos ni las compartimos con anunciantes ni con otras personas que usan Elena."
- **T16. Fecha de nacimiento** *(segunda ronda)*: título "¿Cuándo naciste?"; texto "Elena es para personas de 18 años o más. Con tu fecha de nacimiento también calculamos tu edad real. Todavía no guardamos nada."; campo "Fecha de nacimiento" con "Toca para elegir la fecha"; botón "Seguir".
- **T17. Menor de 18** *(segunda ronda)*: título "Elena es para personas adultas"; texto "Para usar Elena necesitas tener 18 años o más. La ley colombiana protege de forma especial los datos de niñas, niños y adolescentes, y no podemos verificar la autorización de tus padres o de quien te cuida. No guardamos tu fecha de nacimiento ni ningún otro dato." Botones: "Revisar la fecha", "Eliminar mi cuenta", "Cerrar sesión". Usuario existente: "Según los datos de tu cuenta, tienes menos de 18 años. Para usar Elena necesitas tener 18 años o más." Botones: "Borrar mis datos de salud", "Eliminar mi cuenta", "Cerrar sesión", y "Mi edad está mal" que abre el correo de contacto (P27).
- **T18. Hoy, modo básico** *(segunda ronda)*: tarjeta "Activa tu plan personal" / "Con tu autorización, Elena calcula tu IMR, tu % de grasa y tu edad metabólica, y arma un plan para ti." Botón "Ver cómo funciona".
- **T19. Advertencia del ayuno, modo básico** *(segunda ronda, para ciencia-coherencia)*. Línea corta en la tarjeta: "El ayuno no es para todas las personas. Lee esto antes de empezar." Completa: título "Antes de ayunar"; texto "Como no tenemos tus datos de salud, no podemos saber si el ayuno es seguro para ti. No ayunes sin hablar antes con tu médico si: estás embarazada o dando pecho; tienes o tuviste un trastorno de la alimentación; tienes bajo peso; usas insulina u otro medicamento que baja el azúcar; tienes una enfermedad de los riñones, del corazón o del hígado; o tomas medicamentos todos los días. Si mientras ayunas sientes mareo, temblor, confusión, mucho cansancio o malestar, rompe el ayuno, come algo y, si no mejora, busca atención médica." Botón "Entendido". Enlace "Fuentes científicas".
- **T20. Tope del protocolo, modo básico** *(segunda ronda)*: "En modo básico puedes elegir ayunos de hasta 14 horas. Para ayunos más largos necesitamos saber si son seguros para ti, y eso requiere tus datos de salud."
- **T21. Borrar mis datos de salud** *(segunda ronda)*: título "¿Borrar tus datos de salud?"; texto "Vamos a borrar de tu cuenta tu edad, tu peso, tu estatura, tus medidas, tus condiciones médicas, tus resultados (IMR, % de grasa, edad metabólica), tus registros de sueño, comidas, agua, ejercicio y glucosa, y los datos que llegaron de la app Salud. También se borran del sitio web, porque es la misma cuenta.\n\nConservamos tu cuenta (nombre y correo), tus ayunos registrados y la constancia de tus autorizaciones. Los datos que estén en la app Salud de tu iPhone no se tocan: esos los manejas tú desde esa app.\n\nEsto no se puede deshacer." Botones: "Borrar mis datos de salud", "Cancelar". Al terminar: "Listo. Borramos tus datos de salud." Sin red y con error: R21.
- **T22. Glucosa** *(segunda ronda)*: en `kGlucoseConsentBody`, "tratá cada valor como una referencia, no como un dato de laboratorio exacto" pasa a "toma cada valor como una referencia, no como un dato de laboratorio exacto".

## Qué se reutiliza del patrón de glucosa
| Pieza | Se reutiliza | Cómo |
|---|---|---|
| Archivo de dominio versionado: `const` de versión, título, cuerpo, texto de aceptación y función pura `needs…Reprompt` (`glucose_consent.dart:19-51`) | Sí, el patrón | Archivo nuevo propio. No se generaliza la función de glucosa |
| Casilla en una fila tocable completa + botón principal activo solo con la casilla + botón secundario (`glucose_consent_sheet.dart:133-220`) | Sí | Con los tamaños de R14 |
| Escribir versión y fecha juntas en una sola operación (`glucose_protocol_controller.dart:34-49`) | Sí | Con fecha del servidor además de la del teléfono (contrato) |
| Hoja inferior descartable deslizando (`glucose_consent_sheet.dart:25-30`) | **No** | Página completa: no se puede cerrar deslizando sin decidir |
| Tamaños 13–13,5 pt con opacidad 0,75 (`:124-131`, `:159-167`) | **No** | R14 |
| Ignorar el error al guardar y cerrar igual (`:56-61`) | **No** | Si el registro no se puede escribir por un error que no es falta de red, se muestra "No pudimos guardar tu decisión. Inténtalo de nuevo." y no se sigue. Sin red, la escritura queda en la cola local de Firestore y se sigue (CA-11) |
| Tarjeta de estado con fecha y versión de `DisclaimerScreen` (`disclaimer_screen.dart:179-239`) | Sí, el diseño | En "Tus datos de salud" (R10) |

## Criterios de aceptación

**CA-1. Orden.** *(segunda ronda)* En cada combinación de pasos posible (instalación nueva; cuenta del sitio sin declaración médica vigente; cuenta del sitio con biometría completa; cuenta del sitio con declaración médica vigente y biometría completa), la fecha de nacimiento está después de 100, 105, 101 y 103 (si aparecen), la autorización justo después de la fecha, y las dos antes del primero de 0, 1, 3, 200, 5, 6 y 7. Biometría ya no tiene el campo de fecha.

**CA-2. Acción expresa.** Al entrar al paso, la casilla está sin marcar y "Autorizo y sigo" está desactivado. Al marcarla, se activa. "SIGUIENTE" no existe en este paso y deslizar la página no avanza.

**CA-3. Enlace a la Política.** "Leer la Política de privacidad" abre `/legal/privacy` con cuenta nueva y con perfil parcial; al volver, el onboarding sigue en el mismo paso y la casilla conserva su estado. Requiere SPEC-318 en la rama.

**CA-4. Registro al autorizar.** Al tocar "Autorizo y sigo" se crea exactamente un registro con los campos del contrato y ningún otro. La prueba compara las claves con la lista permitida y falla si aparece cualquier otra (por ejemplo `weight`, `pathologies`, `birthDate`, `age`). El registro se escribe antes que `saveProfile`. Al terminar el onboarding, el resumen dice `granted`, con la versión y la fecha.

**CA-5. No autorizo, cuenta nueva.** *(segunda ronda)* Al tocar "No autorizo" se ve T10 de cuenta nueva. "Volver y autorizar" vuelve al paso con la casilla sin marcar. "Seguir en modo básico" escribe el registro `denied` y el resumen `denied`, guarda `fastingProtocol` (con el tope de R19) y lleva a Hoy en modo básico. No se llama a `saveProfile` con datos de salud: después de "Seguir en modo básico", el documento raíz solo tiene las claves que ya tenía más `consents` y `fastingProtocol` (prueba con `FakeFirebaseFirestore` que compara la lista de claves).

**CA-6. No responde.** Si se desmonta el onboarding en la fecha de nacimiento o en la autorización sin decidir, no hay registro ni escritura. Al montarlo de nuevo con la misma cuenta, aparece la fecha de nacimiento.

**CA-7. Versión y lectura del estado.** Prueba pura de la función de lectura del contrato con: sin resumen → pendiente; `granted` versión anterior → pendiente; `granted` vigente → completo; `granted` mayor que la vigente → completo; `denied` de cualquier versión → básico; `revoked` → básico. Con un registro `granted` vigente hecho en otro teléfono o en el sitio, el paso no aparece. La prueba lee los casos de `health_data_consent_contract.json` (R24).

**CA-8. Usuarios existentes.** *(segunda ronda)* Con perfil completo, 18 años o más y sin decisión para la versión vigente, abrir la app termina en la autorización y no en `/dashboard`; cualquier ruta privada también termina allí; `/legal/privacy` y `/legal/terms` abren. Al autorizar, termina en `/dashboard` completo y el documento del usuario no cambia salvo el resumen. Al no autorizar, ve T10 de usuario existente con sus tres opciones; "Seguir en modo básico" lleva a Hoy en modo básico y el documento conserva todos sus datos de salud (no se borra nada sin pedirlo).

**CA-9. Perfil, retiro y autorización posterior.** *(segunda ronda)* "Tus datos de salud" muestra la fecha en hora local y la versión aceptada. "Retirar mi autorización" muestra T13; "Cancelar" no escribe nada; confirmar escribe el registro y el resumen `revoked`, lleva a modo básico, ofrece T21 y **no** llama a eliminar la cuenta. En modo básico, "Autorizar ahora" abre T1-T9; al autorizar, una cuenta con datos vuelve a Hoy completo y una sin datos entra al onboarding desde la fecha de nacimiento (R20).

**CA-10. Cambio de cuenta.** *(segunda ronda)* La persona A está en modo completo y cierra sesión; entra B, con `denied`: B ve Hoy en modo básico, sin ningún dato de A (ni IMR, ni ayuno de A, SPEC-308). Entra C sin decisión: C ve la autorización. El estado sale solo de Firestore de cada cuenta; no se guarda en `SharedPreferences`.

**CA-11. Sin red.** En un iPhone en modo avión: autorizar o elegir modo básico deja seguir; al recuperar la red, el registro existe en Firestore con su fecha del servidor, y el perfil también. "Borrar mis datos de salud" sin red muestra el mensaje de R21 y no borra nada. Verificación manual anotada en "Registro de verificación".

**CA-12. Zona horaria.** El registro guarda el instante y `tzOffsetMinutes`. La fecha de Perfil se muestra en hora local. Las pruebas pasan con `TZ=America/Bogota` y `TZ=UTC`, incluidas las de edad de CA-21.

**CA-13. Legibilidad.** Prueba de widgets: ningún texto de las pantallas de R14 se dibuja con menos de 16 pt de cuerpo o 20 pt de título con el tamaño normal del sistema; ninguno usa `RichText` sin escala; los botones miden 48 pt de alto o más. Con escala de texto 2,0 en 390 × 844 no hay desborde.

**CA-14. Pie legal.** Prueba de widgets de `LegalFooter`: con escala 1,0 el texto se dibuja a 14 pt o más; con escala 1,5 crece en la misma proporción; el color es `textSecondary`; cada enlace tiene 44 pt de alto o más; tocar cada uno abre `/legal/terms` y `/legal/privacy`. Antes del cambio, la misma prueba falla en el tamaño.

**CA-15. Sin cambios en lo que ya existe.** *(segunda ronda)* La declaración médica (textos, versión 2, campos, `DisclaimerScreen`) no cambia y sus pruebas pasan sin modificarse. El consentimiento de glucosa solo cambia en T22 y en la versión (CA-28); el resto de sus textos y `glucose_meta/protocol` no cambian.

**CA-16. Textos marcados.** Cada texto de T1 a T22 vive en el archivo de dominio que le corresponde con el comentario "Pendiente de revisión legal (SPEC-319)" hasta que se llene "Registro de revisión legal". Ningún texto nuevo tiene voseo (búsqueda de la lista de `Web_Site/CLAUDE.md`, sección 4).

**CA-17. Sin datos de salud en registros técnicos.** Ningún `AppLogger`, Crashlytics ni Analytics nuevo incluye la decisión junto con datos de salud, ni la fecha de nacimiento, ni la edad. Por defecto no hay evento de Analytics nuevo (P17).

**CA-18. Reglas de Firestore.** *(segunda ronda)* Con el emulador: la dueña de la cuenta puede crear un registro `health_data` con las claves permitidas y `recordedAt == request.time`; no puede crear uno con otras claves, con una decisión desconocida ni de tipo `health_data_deletion`; no puede modificar ni borrar uno existente; otra cuenta no puede leerlo ni crearlo; la dueña puede escribir `consents.healthData` en su documento raíz (P4, P5).

**CA-19. SPEC-316.** Las rutas nuevas (autorización, menor de edad, "Tus datos de salud") quedan clasificadas en la prueba de SPEC-316 y en la sección 5 de `docs/RELEASE_CHECKLIST.md` en el mismo commit, cada una en modo completo y en modo básico.

**CA-20. Rutas en modo básico.** *(segunda ronda)* Prueba pura de `computeRedirect` con estado básico: cada ruta de la lista "disponibles" de R18 devuelve `null` y cada ruta de la lista "no disponibles" devuelve `/dashboard`. Una cuenta en modo básico **sin** edad, peso ni estatura (por ejemplo, después de borrar sus datos) no va a `/onboarding`.

**CA-21. Edad y menores.** *(segunda ronda)* Prueba pura de la edad con los mismos casos que `Web_Site/.../age.test.ts` más estos, con `now` inyectado: cumple 18 hoy → 18, entra; cumple 18 mañana → 17, T17; nacido el 29 de febrero, el 28 de febrero de un año no bisiesto → todavía no cumple, y el 1 de marzo → cumple; fecha futura → 0, T17. Prueba de widgets: con 17 años no se escribe nada en Firestore y se ve T17; "Revisar la fecha" vuelve al paso. Con una cuenta del sitio con `profile.birthDate = "2008-12-15"` el paso aparece con esa fecha completa (no 1 de enero).

**CA-22. Hoy en modo básico.** *(segunda ronda)* Prueba de widgets: se dibuja sin `UserModel` (no queda en carga); muestra la tarjeta de ayuno, la línea de T19, "Aprende con Elena" y T18; no muestra pilares, puntaje, IMR, comidas, ventana, reloj circadiano ni semana cerrada.

**CA-23. Nada de datos de salud en modo básico.** *(segunda ronda)* Prueba con `FakeFirebaseFirestore` y reloj inyectado: una cuenta en modo básico abre la app, inicia y termina un ayuno, pasa un cambio de día y vuelve a abrir. Al final, las únicas escrituras son en `fasting_history`, `fastingProtocol`, `consents` y el registro de la advertencia; ningún provider de la lista de R18 leyó `users/{uid}` para calcular ni escribió `daily_summary`, `metabolic_cycles`, `imr_history`, `imr.*` ni ninguna otra subcolección de salud. Para un usuario existente en modo básico con datos guardados, sus documentos de salud quedan idénticos.

**CA-24. Seguridad del ayuno en modo básico.** *(segunda ronda)* Antes del primer ayuno se ve T19 completa; "Entendido" registra la versión vista; el segundo ayuno no la vuelve a mostrar. El selector muestra con candado los protocolos más largos que 14:10 con T20; un protocolo guardado de 18:6 se usa como 14:10; no se programan avisos de 18 ni de 24 h. Un ayuno en curso al pasar a modo básico sigue con su hora de inicio.

**CA-25. Pasar a modo completo.** *(segunda ronda)* Desde T18 y desde Perfil se llega a T1-T9. Prueba de los dos caminos de R20 (con y sin datos guardados) y del caso de ayuno en curso con cribado que lo bloquea.

**CA-26. Borrar mis datos de salud.** *(segunda ronda)* Prueba de la función con el emulador y datos ficticios de los dos formatos (app y sitio): después de `deleteHealthData`, no queda ningún campo de `HEALTH_DATA_ROOT_FIELDS` ni documentos en `HEALTH_DATA_SUBCOLLECTIONS`; siguen la cuenta de Auth, `name`, `email`, `fastingProtocol`, `consents`, `fasting_history` y lo demás de la lista "no se borra"; hay un registro `health_data_deletion`; el resumen es `denied` o `revoked`. Llamarla dos veces da el mismo resultado. Con el token de otra cuenta no toca los datos ajenos. Una prueba falla si una subcolección de `USER_SUBCOLLECTIONS` no está en `HEALTH_DATA_SUBCOLLECTIONS` ni en la lista de las que se conservan.

**CA-27. Biometría.** *(segunda ronda)* El texto de ayuda de Biometría es T15 y ya no contiene "no se comparten".

**CA-28. Glucosa.** *(segunda ronda)* `kGlucoseConsentBody` contiene "toma cada valor" y no "tratá". `kGlucoseConsentVersion == 2`. Prueba pura: aceptado con versión 1 → no vuelve a pedir; con versión 0 o sin aceptar → pide; una aceptación nueva guarda 2.

**CA-29. Política.** *(segunda ronda)* La Política de la app tiene la sección del responsable con los cuatro campos de R23 y `kPrivacyPolicyVersion == 4`. Mientras Carlos no los complete, una prueba falla si algún texto visible contiene `{RESPONSABLE_` o `{CORREO_` o `{DOMINIO}` con la bandera encendida (no se puede publicar con campos vacíos).

**CA-30. Contrato compartido.** *(segunda ronda)* La prueba de CA-7 y la de las claves de CA-4 leen `test/fixtures/health_data_consent_contract.json`, idéntico byte a byte al de `Web_Site` SPEC-122. La versión vigente del texto es la misma constante en los dos repos.

## Casos borde
- **Cuenta del sitio con datos de salud ya guardados** (perfil parcial con `bio.*`): ve la fecha de nacimiento y la autorización antes de que la app le muestre sus datos pre-llenados. Si no autoriza, pasa a modo básico; sus datos del sitio quedan como estaban y puede borrarlos (R21).
- **Cuenta del sitio que ya autorizó en el quiz** (SPEC-122, misma versión): no ve la autorización en la app (CA-7). Sí ve la fecha de nacimiento (confirmación) si su perfil está incompleto.
- **Cuenta del sitio con perfil completo:** es un usuario existente (R9).
- **Varios teléfonos:** autoriza en uno; en el otro no se le vuelve a preguntar. Si en uno retira, en el otro la próxima apertura (o el siguiente cambio del documento) pasa a modo básico.
- **Autoriza y abandona el onboarding:** queda el registro y ningún dato de salud. Al volver, la autorización no aparece y sigue el onboarding desde la fecha de nacimiento.
- **Elige modo básico y después autoriza:** R20, camino "sin datos".
- **Usuario existente en modo básico con un ayuno de 18:6 en curso:** el ayuno sigue; la meta mostrada pasa a 14 h (R19).
- **Varios ciclos el mismo día en modo básico:** cada ayuno se guarda en `fasting_history` como hoy; no hay día metabólico, puntaje ni cierre de ciclo, así que no hay nada que recalcular.
- **Sube la versión del texto con un onboarding a medias:** al volver a abrir, la autorización aparece de nuevo.
- **Sube la versión del texto y la persona está en modo básico:** sigue en modo básico, no se le pregunta (P25).
- **Sin red al autorizar o al elegir modo básico:** CA-11. Firestore aplica en orden las escrituras de un mismo teléfono.
- **Sin red al borrar:** R21, no se borra nada.
- **El borrado falla a mitad:** la persona sigue en modo básico; repetirlo completa lo que faltó (CA-26).
- **Error de permisos al guardar** (reglas desplegadas sin la subcolección, P5): mensaje y no sigue.
- **Cambio de cuenta:** CA-10.
- **Zona horaria y cumpleaños:** la edad se calcula con la fecha local del teléfono, como el sitio con la del navegador. Una persona que cumple 18 mañana en Bogotá y abre la app a las 23:30 hora de Bogotá ve T17; si viaja y su teléfono ya está en el día siguiente, entra. Se acepta: es el mismo criterio del sitio.
- **Menor que cambia la fecha:** "Revisar la fecha" permite poner otra; la app no puede verificarla (igual que el sitio). Queda para el abogado (P27).
- **Menor que viene del sitio:** el sitio ya lo bloquea; si llegara un `profile.birthDate` de menor, T17.
- **Usuario existente con `age` de menor guardada:** T17 de usuario existente (R17).
- **Cuenta que borró sus datos y vuelve a autorizar:** hace el onboarding completo, incluida la declaración médica (sus campos se borraron).
- **Retos ocultos** (`kRetosEnabled`, `app_router.dart:254`): sus puntajes viven fuera de `users/{uid}` (`challenges/{code}/scores/{uid}`); ni `onUserDeleted` ni `deleteHealthData` los tocan. Fuera de alcance mientras estén ocultos (P34).
- **Persona que eliminó su cuenta y vuelve a registrarse con el mismo correo:** cuenta nueva; ve la fecha y la autorización.
- **Texto grande del sistema:** R14 y CA-13.

## Fuera de alcance
- Cambios en el sitio (`Web_Site`): van en `Web_Site` SPEC-122 (quiz, registro, panel para usuarios existentes, reglas del sitio).
- Agregar "Prefiero no responder" al cribado, a las medidas o a los diagnósticos, y cambiar que "Patologías" venga marcada "Ninguna" (P11).
- Guardar `birthDate` en la app (hoy solo se guarda `age`) (P26).
- Verificar la identidad o la edad con documentos.
- Exportar los datos (portabilidad).
- Los tamaños de letra de las pantallas legales (`legal_screen_body.dart:49-53`, `:87-93`).
- Abrir las legales con sesión cargando (SPEC-318).
- Puntajes de retos fuera de `users/{uid}` (P34).
- Unificar las dos Políticas (app y sitio) en una sola.

## Restricciones
- **Legal:** Ley 1581 de 2012 y Decreto 1377 de 2013 (hoy en el Decreto 1074 de 2015), en particular art. 6 (datos sensibles, modo básico) y art. 12 (menores). Lo que esta SPEC dice sobre la ley es una lectura de producto para el abogado, no una opinión legal. **La redacción final la revisa un abogado antes de publicar.**
- **Salud:** el modo básico, la advertencia T19 y el tope de 14:10 pasan por el agente de ciencia-coherencia antes de la aprobación (P23). No cambia ningún cálculo de salud (IMR, % de grasa, día metabólico) ni `FastingEligibility`; la edad usa la misma regla que el sitio (regla 3 de `CLAUDE.md`).
- **Legibilidad 55+:** R13 y R14. Sin texto gris pequeño. Español neutro, sin voseo, cercano y no clínico (regla 4 de `CLAUDE.md`).
- **Coherencia con el sitio:** contrato compartido (R24) y ADR en `docs/adr/` antes del código (regla 12 de la base senior).
- **Datos de salud:** el registro no copia ningún dato de salud (CA-4). Nada de datos de salud en registros técnicos (CA-17). Pruebas solo con datos ficticios y sin Firebase real (regla 5).
- **Congelamiento:** excepción pedida por Carlos.
- **Dispositivo:** iPhone de referencia de 390 × 844 puntos.

## Pruebas requeridas
1. Dominio (puras): lectura del contrato (CA-7, CA-30); claves del registro (CA-4); lista de pasos activos (CA-1); edad con `now` inyectado (CA-21); tope de protocolo en modo básico (CA-24); glucosa (CA-28); rutas en modo básico (CA-20).
2. Datos: repositorio con `FakeFirebaseFirestore`: registro, resumen, lectura del estado (CA-4, CA-5, CA-9, CA-10); modo básico sin escrituras de salud (CA-23).
3. Widgets: fecha de nacimiento y T17 (CA-21); autorización, T10, sin responder (CA-2, CA-3, CA-5, CA-6); Hoy en modo básico (CA-22); advertencia y selector (CA-24); "Tus datos de salud" (CA-9); legibilidad (CA-13); Biometría (CA-27).
4. Router: puerta de usuarios existentes y modo básico, con los cinco estados de SPEC-318 (CA-8, CA-20).
5. `LegalFooter` (CA-14), primero en rojo con el código actual.
6. Reglas de Firestore con el emulador (CA-18) en `firestore-tests/rules.test.mjs`.
7. Funciones: `deleteHealthData` y la clasificación de subcolecciones con el emulador (CA-26), en `functions/src/index.test.ts`.
8. Política (CA-29).
9. Manuales, anotadas en "Registro de verificación": CA-11 (modo avión), CA-12 (dos zonas horarias), recorrido completo en el iPhone con texto grande en modo completo y en modo básico, y borrado real en el Simulador con una cuenta de prueba.

## Protocolo de no regresión
1. `flutter test` en verde antes del primer commit de código y número de pruebas anotado.
2. Commit de caracterización **antes** de tocar nada: lista de pasos activos en las cuatro combinaciones de CA-1, contenido del paso 0, campos que guarda `_buildUserModelFromState` (`onboarding_screen.dart:2019-2060`), lista real de claves del documento raíz que escriben la app y el sitio (base de `HEALTH_DATA_ROOT_FIELDS`), y que Hoy, el ayuno y la declaración médica funcionan igual con perfil completo.
3. Las pruebas actuales de la declaración médica, de glucosa, del onboarding, de `router_redirect_test.dart`, de `fasting_notifier` y de `onUserDeleted` pasan sin modificarse, salvo las que dependan del orden de pasos o de la versión de glucosa, que se anotan y se muestran a Carlos antes de cambiarlas.
4. Con autorización, todo se comporta igual que antes (modo completo = comportamiento actual). Ningún cambio en `BodyFatCalculator`, `FastingEligibility`, `score_engine.dart` ni en los mapeos de perfil.
5. Prueba de SPEC-316 en verde después de cada commit.
6. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.
7. Revisión de qa-auditor; revisión de ciencia-coherencia del modo básico (R19, T19) antes de aprobar la SPEC.

## Archivos afectados (propuesta)
- Nuevo dominio: `lib/src/features/auth/domain/health_data_consent.dart` (versión, textos, lectura del contrato, modelo del registro); `lib/src/features/auth/domain/age.dart` (edad con `now`, mismos casos que el sitio); `lib/src/features/auth/domain/basic_mode.dart` (rutas disponibles, tope de protocolo, versión de la advertencia).
- Nuevo dato: repositorio del registro y del resumen en `lib/src/features/auth/data/`; cliente de `deleteHealthData`.
- Nuevo: controlador en `application/` y pantallas en `presentation/` (fecha de nacimiento, menor de edad, autorización, T10, "Tus datos de salud", confirmación de borrado, Hoy en modo básico, Perfil y Cuenta en modo básico, advertencia del ayuno).
- `lib/src/features/onboarding/presentation/onboarding_screen.dart`: pasos nuevos en `activeSteps` (`:592-613`), botones (`:2496-2581`), Biometría sin fecha (`:1047-1065`), T15 (`:1034-1036`), lectura de la fecha completa del sitio (`:649-651`).
- `lib/src/features/onboarding/domain/onboarding_prefill.dart`: leer `birthDate` completa (`:194-211`).
- `lib/src/features/auth/domain/app_account.dart`, `lib/src/router/router_redirect.dart`, `lib/src/router/app_router.dart`: estado de la autorización y modo básico.
- `lib/src/shared/providers/user_provider.dart` y los providers de R18: no leen ni escriben con modo básico.
- `lib/src/app.dart` (`:112-201`): procesos de fondo apagados en modo básico.
- `lib/src/features/dashboard/presentation/dashboard_screen.dart`, `widgets/fasting_consciousness_card.dart`, `widgets/protocol_selector_sheet.dart`: Hoy en modo básico, advertencia y tope.
- `lib/src/features/fasting/application/fasting_notifier.dart`: protocolo con tope en modo básico, hitos hasta la meta.
- `lib/src/features/auth/presentation/profile_sections_screens.dart` (`:79-98`), `profile_screen.dart`, `account_screen.dart`: filas y variantes de modo básico.
- `lib/src/features/auth/presentation/widgets/legal_footer.dart`: R13.
- `lib/src/features/glucose/domain/glucose_consent.dart`: R22.
- `lib/src/features/auth/domain/legal_text.dart`: R23.
- `lib/src/core/config/feature_flags.dart`: bandera (P20).
- `firestore.rules` y `firestore-tests/rules.test.mjs`. La copia de `Web_Site/firebase/firestore.rules` la hace `Web_Site` SPEC-122.
- `functions/src/index.ts` y `functions/src/index.test.ts`: `deleteHealthData`, listas de clasificación, `consents` en `USER_SUBCOLLECTIONS` (P6, P31).
- `test/fixtures/health_data_consent_contract.json` (copia idéntica en el sitio).
- `docs/adr/`: ADR del registro de autorizaciones, del contrato y del borrado de datos de salud.
- `docs/RELEASE_CHECKLIST.md`: rutas nuevas (CA-19), revisión legal (P20), funciones desplegadas.
- **No cambian:** `health_disclaimer.dart`, `disclaimer_screen.dart`, `glucose_consent_sheet.dart`, los cálculos de salud, `FastingEligibility`.

## Publicación y camino a la 1.0.2
- **Depende de SPEC-318:** su merge en `spec-310` va antes del primer commit de código.
- **Depende de `Web_Site` SPEC-122 para la coherencia, no para compilar:** la app puede publicarse antes que el sitio. Mientras el sitio no tenga SPEC-122, el quiz sigue guardando datos sin autorización; la app los trata como "pendiente" y pregunta antes de usarlos. El contrato (ADR y archivo de casos) se aprueba una sola vez para las dos.
- **ADR aprobado por Carlos** antes del commit de datos.
- **Revisión legal:** el código entra con la bandera apagada. El commit que la enciende trae los textos revisados, los campos de R23 completos y "Registro de revisión legal" lleno. Sin ese commit, la 1.0.2 sale sin la autorización (y con el pie legal ya corregido y el texto de glucosa sin voseo, que no dependen del abogado; P35).
- **Reglas y funciones** (`deleteHealthData`, `onUserDeleted` con `consents`) desplegadas antes de compilar el build que encienda la bandera.

## Orden de commits (en `spec-310-coherencia-grasa`; cada uno con `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde)
1. `SPEC-319: SPEC aprobada` — este documento, el ADR y el archivo de casos del contrato.
2. `SPEC-319: pruebas de caracterización del onboarding, de Hoy, del pie legal y de las claves del perfil`.
3. `SPEC-319: pie legal legible` — R13, CA-14.
4. `SPEC-319: consentimiento de glucosa sin voseo` — R22, CA-28.
5. `SPEC-319: texto y versión de la autorización y lectura del contrato` — dominio y pruebas puras (CA-7, CA-30).
6. `SPEC-319: registro de la autorización en Firestore` — repositorio, reglas y pruebas (CA-4, CA-18).
7. `SPEC-319: fecha de nacimiento y bloqueo de menores` — R17, CA-21, con la bandera apagada.
8. `SPEC-319: paso de autorización en el onboarding` — R1-R6, R15, CA-27.
9. `SPEC-319: modo básico` — R18, R19, CA-20, CA-22, CA-23, CA-24 (SPEC-316 y checklist en el mismo commit).
10. `SPEC-319: autorización para usuarios existentes` — R9, CA-8, CA-19.
11. `SPEC-319: estado, retiro y autorización posterior en Perfil` — R10, R20, CA-9, CA-25.
12. `SPEC-319: borrar datos de salud sin borrar la cuenta` — R21, `deleteHealthData`, CA-26 (función y cliente; si la función se despliega desde otro repo, commit aparte allí, P31).
13. `SPEC-319: responsable y versión de la Política` — R23, CA-29 (con los campos a completar).
14. Auditoría de qa-auditor y de ciencia-coherencia; correcciones en commits `SPEC-319: …`.
15. `SPEC-319: textos revisados por el abogado` — textos finales, campos de R23 completos, bandera encendida, "Registro de revisión legal" lleno.

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. ¿El paso va después de la introducción o al principio de todo?** → Por defecto: después, precedido por la fecha de nacimiento (R17).
- ~~**P2. Si no autoriza, ¿todo o nada, o un modo limitado?**~~ → Resuelta por Carlos (decisión 10): modo básico (R18).
- **P3. ¿Se registra también "No autorizo"?** → Por defecto: sí, al tocar "Seguir en modo básico" (R4). Sin esa decisión registrada la app no sabría que debe quedarse en modo básico en otro teléfono.
- **P4. ¿Dónde se guarda el registro?** → Por defecto: `users/{uid}/consents/{id}`, de solo agregar, más el resumen `users/{uid}.consents.healthData` (contrato). *(segunda ronda)* `privacyPolicyVersion` pasa a texto con prefijo de origen (`app-4`, `web-…`) porque el sitio versiona su Política por fecha. Va en el ADR.
- **P5. ¿Cuál de los dos archivos de reglas está desplegado?** → Carlos lo está comprobando. Por defecto: el cambio de reglas se escribe en los dos archivos (este repo en esta SPEC; el del sitio en `Web_Site` SPEC-122) y se despliega el que esté en uso.
- **P6. ¿El registro se borra al eliminar la cuenta?** → Por defecto: sí, `consents` se agrega a `USER_SUBCOLLECTIONS` (`functions/src/index.ts:61-110`, hoy 25 subcolecciones). Se mantiene al borrar solo los datos de salud (R21). **Pregunta para el abogado:** si hay que conservar la prueba de la autorización después de borrar la cuenta.
- **P7. Retirar la autorización, ¿elimina la cuenta?** → *(segunda ronda, cambia)* Por defecto: **no**. Pasa a modo básico y ofrece borrar los datos de salud (R10, R21), en coherencia con la decisión 12. Eliminar la cuenta sigue en Perfil › Cuenta.
- ~~**P8. Usuarios existentes: ¿bloquear hasta que respondan?**~~ → Resuelta por Carlos (decisión 12): autorizan antes de entrar; si no, modo básico con opción de borrar (R9).
- **P9. Usuarios existentes que no autorizan: ¿se borran sus datos solos después de un tiempo?** → Por defecto: no; no se usan, y la persona puede borrarlos cuando quiera (R21). **Pregunta para el abogado.**
- ~~**P10. El sitio.**~~ → Resuelta por Carlos (decisión 16): `Web_Site` SPEC-122.
- **P11. "Prefiero no responder" en el cribado, las medidas y los diagnósticos.** → Por defecto: no en esta SPEC. Cambia la elegibilidad del ayuno y el IMR.
- ~~**P12. ¿Se corrige "no se comparten" en Biometría?**~~ → Resuelta por Carlos (decisión 13): T15.
- **P13. Pie legal: ¿14 pt y enlaces como botones?** → Por defecto: sí.
- **P14. ¿Se mantiene "Al iniciar sesión aceptas…" para los Términos?** → Por defecto: sí, sin cambiar el sentido. Pregunta para el abogado.
- ~~**P15. Responsable del tratamiento y correo.**~~ → Resuelta por Carlos (decisión 14): R23. Quedan los campos y el dominio a completar por Carlos.
- **P16. ¿Un cambio en la Política vuelve a pedir la autorización?** → Por defecto: no; solo un cambio en el texto de la autorización. La subida a la versión 4 por R23 no vuelve a preguntar.
- **P17. ¿Evento de Analytics para autorizar o no autorizar?** → Por defecto: no en esta SPEC.
- ~~**P18. Menores de edad.**~~ → Resuelta por Carlos (decisión 11): R17.
- ~~**P19. Voseo en el consentimiento de glucosa.**~~ → Resuelta por Carlos (decisión 15): R22.
- **P20. ¿Cómo se asegura la revisión legal antes de publicar?** → Por defecto: bandera `kHealthDataConsentEnabled = false` en `feature_flags.dart` hasta el commit 15 (apaga autorización, modo básico, bloqueo de menores y borrado), más un punto en `docs/RELEASE_CHECKLIST.md`. El pie legal y el texto de glucosa no dependen de la bandera.
- **P21. ¿Qué fecha vale como fecha de la autorización?** → Por defecto: la del servidor; se guarda también la del teléfono con su zona horaria.
- **P22. ¿La puerta de usuarios existentes y el modo básico van en el router?** → Por defecto: sí, en `computeRedirect`, después de la regla de SPEC-318, para que ninguna ruta privada quede abierta por un enlace o un aviso. Rutas nuevas propuestas: `/autorizacion-datos`, `/menor-de-edad`, `/profile/datos-salud` (SPEC-316 las clasifica).
- **P23. Seguridad del ayuno en modo básico (para ciencia-coherencia).** → Por defecto: advertencia T19 antes del primer ayuno y línea corta siempre visible, tope 14:10 y avisos solo hasta la meta (R19). Alternativas: tope 16:8 (el protocolo más común) o sin tope y solo la advertencia. Lo revisa el agente de ciencia-coherencia antes de aprobar.
- **P24. ¿Una sola versión del texto para la app y el sitio?** → Por defecto: sí. Una autorización dada en un lado vale en el otro, y los dos textos dicen lo mismo sobre datos, finalidades y canales. Alternativa: versión propia por origen (`app-1`, `web-1`), con la consecuencia de que quien autorizó en el sitio tiene que volver a autorizar en la app.
- **P25. ¿A quien está en modo básico se le vuelve a preguntar si cambia la versión del texto?** → Por defecto: no. Ya dijo que no; se le recuerda solo con T18 en Hoy.
- **P26. ¿La app empieza a guardar la fecha de nacimiento?** → Por defecto: no en esta SPEC; sigue guardando `age`. La fecha completa del sitio se lee para el bloqueo de menores.
- **P27. Menores: ¿qué hacer con la cuenta y con quien cambia la fecha?** → Por defecto: no se borra la cuenta sola; T17 ofrece eliminarla; "Revisar la fecha" deja corregirla (como el sitio). Usuario existente con edad de menor: T17 con "Mi edad está mal", que abre el correo de contacto. **Pregunta para el abogado.**
- **P28. ¿Los ayunos registrados son datos de salud?** → Por defecto: se tratan como registro de uso del temporizador (horas de inicio y fin, protocolo): se guardan en modo básico y no se borran con R21. **Pregunta para el abogado:** si los considera datos de salud, el modo básico tendría que guardarlos solo en el teléfono y R21 los borraría.
- **P29. Ayuno en curso cuando, al autorizar, el cribado lo bloquea.** → Por defecto: se muestra "Ayuno no recomendado" con la opción de terminarlo; no se corta solo. Para ciencia-coherencia.
- **P30. ¿La lista de qué se borra (R21) es correcta?** → Por defecto: la de R21. Dudas a confirmar con el abogado: `badges` y `gamification` (logros, se conservan), `streak_history` (incluye calidad diaria de pilares, se borra), `gender` y `age` (no son datos sensibles, pero Elena solo los usa para los cálculos, se borran), horarios de sueño y comidas (se conservan como preferencia).
- **P31. ¿Desde dónde se despliegan las funciones?** → Por defecto: desde `functions/` de este repo, donde está hoy `onUserDeleted` (`firebase.json:6-8`). `CLAUDE.md` nombra `~/Proyectos/elena-functions`, que hoy no tiene código fuente. Carlos confirma.
- **P32. Glucosa: ¿quien aceptó la versión 1 vuelve a aceptar?** → Por defecto: no (R22), porque solo cambia la forma. **Pregunta para el abogado.** Alternativa: subir la versión sin mínimo válido y pedirlo de nuevo a todas las personas con glucosa activa.
- **P33. ¿Sigue en la 1.0.2?** → Por defecto: sí, el código entra con la bandera apagada; se enciende en el build que tenga la revisión legal, sea la 1.0.2 u otra.
- **P34. Puntajes de retos fuera de `users/{uid}`.** → Por defecto: fuera de alcance mientras los retos estén ocultos; antes de mostrarlos, una SPEC los agrega al borrado de cuenta y de datos de salud.
- **P35. ¿El pie legal y el texto de glucosa salen antes que el resto?** → Por defecto: sí, no dependen del abogado (commits 3 y 4).
- **P36. ¿El resumen lo escribe una función en el servidor en vez del cliente?** → Por defecto: no; lo escribe el cliente de la app (las reglas del documento raíz ya lo permiten a la dueña) y el servidor del sitio. Alternativa: una función que copie el último registro al resumen, que impide que el cliente lo falsifique pero agrega una función más y un retraso sin red.

## Registro de revisión legal
(Se llena antes de encender la bandera: nombre del abogado, fecha, versión revisada, cambios pedidos.)

## Registro de verificación
(Se llena al implementar: CA-11, CA-12, los recorridos en iPhone con texto grande en los dos modos y el borrado en el Simulador, con fecha y resultado.)

---

## Plan técnico (orientativo, no es requisito)
- **Dominio** (`health_data_consent.dart`): `kHealthDataConsentVersion = 1` (misma constante que el sitio); textos como `const`; `enum HealthDataConsentDecision { granted, denied, revoked }`; `enum HealthDataAccess { pending, full, basic }`; `HealthDataAccess readHealthDataAccess(Map<String, dynamic>? summary, {required int currentVersion})`; `HealthDataConsentRecord.toMap()` con solo las claves del contrato. Sin Flutter ni Firebase.
- **Edad** (`age.dart`): `int ageOn(DateTime birth, DateTime today)` con la regla del sitio; reemplaza `_ageFromBirthDate` (`onboarding_screen.dart:1973-1980`).
- **Datos:** el registro con `add` en `consents` y `FieldValue.serverTimestamp()`. El resumen con `set(merge: true)`: en cuenta nueva que autoriza, en `_finalSubmit` (así no se crea el documento raíz antes de tiempo, `app_account.dart:27-37`); en "Seguir en modo básico", usuario existente, retiro y autorización posterior, en el momento.
- **Estado de la cuenta:** `AppAccount` agrega `healthDataAccess` leído de `rawProfile['consents']['healthData']` y `isMinor` (de `age` o `profile.birthDate`). `computeRedirect`: menor → `/menor-de-edad`; `pending` y perfil completo → `/autorizacion-datos`; `pending` y perfil nuevo o parcial → `/onboarding`; `basic` → lista de rutas de R18, y nunca `/onboarding` por perfil incompleto; `full` → reglas actuales.
- **Modo básico:** un `healthDataAccessProvider` que leen `currentUserStreamProvider` (emite `null` en `basic`) y los procesos de `app.dart`. Hoy en modo básico como un widget aparte que `DashboardScreen` dibuja cuando el acceso es `basic`, en vez del indicador de carga. El tope de protocolo y la versión de la advertencia en `basic_mode.dart`; la advertencia vista en `users/{uid}/app_state/basic_mode` (`fastingNoticeVersion`, `seenAt`).
- **Borrado:** `deleteHealthData` como `onCall` (v2) que toma el `uid` de `request.auth`; borra subcolecciones con el `deleteCollection` existente (`functions/src/index.ts:118`), luego los campos con `FieldValue.delete()`, y escribe el registro de borrado y el resumen en un lote al final. El cliente limpia `SharedPreferences` con claves de salud (lista en el commit de caracterización) y llama a `clearPersistence` solo si no hay escrituras pendientes; si no, deja que el listener refleje el borrado.
- **Reglas** (`firestore.rules`): `match /consents/{id}` con `allow read: if isOwner(userId)`, `allow create: if isOwner(userId) && request.resource.data.keys().hasOnly([...]) && request.resource.data.type == 'health_data' && request.resource.data.decision in ['granted','denied','revoked'] && request.resource.data.recordedAt == request.time`, `allow update, delete: if false`; y excluir `consents` del comodín (`:236-245`) también en `delete`, por la misma razón que `badges`.
- **Onboarding:** ids nuevos (p. ej. 49 fecha, 50 autorización) en `activeSteps` antes del 0; conviene extraer el armado de `activeSteps` (`onboarding_screen.dart:592-613`) a una función pura para CA-1. En esos pasos, sin "SIGUIENTE" y sin desplazamiento manual del `PageView`.
- **Pie legal:** `Text.rich` o `Text` más dos `TextButton`; sin `TapGestureRecognizer` creados en `build`.
- **ADR:** "Autorizaciones de datos de salud: registro, contrato app–sitio y borrado sin cerrar la cuenta", con alternativas descartadas (campos en el documento raíz; versión por origen; borrar la cuenta al retirar; borrado desde el cliente) y consecuencias negativas (una subcolección más; una función más que mantener; dos listas de clasificación que hay que actualizar con cada subcolección nueva).

**Comandos para Carlos al terminar** (regla 6 de `CLAUDE.md`), propuesta:
```bash
cd ~/Proyectos/ElenaApp/elena_app-spec310
git checkout spec-310-coherencia-grasa
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test
TZ=UTC flutter test
(cd firestore-tests && npm run test:emulator)   # CA-18, reglas con el emulador
(cd functions && npm test)                      # CA-26, deleteHealthData y clasificación
# Antes del build con la bandera encendida: reglas y funciones desplegadas (P5, P31)
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```
