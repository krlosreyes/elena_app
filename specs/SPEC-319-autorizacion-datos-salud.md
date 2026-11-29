# SPEC-319 — Autorización expresa de datos de salud (Ley 1581)

Estado: BORRADOR (28-nov-2026), pendiente de aprobación de Carlos · Prioridad: ALTA (legal) · Versión: 1.0.2 · **Condición de publicación: la redacción final la revisa un abogado antes de publicar.**

Rama: `spec-310-coherencia-grasa` (worktree `elena_app-spec310`, HEAD bfd115c), la de la 1.0.2. Numeración: 310–312 y 318–320 en este worktree; 313, 315 y 317 (reservado) en `elena_app-spec313`; 314 y 316 en `elena_app`. Relacionadas: **SPEC-318** (rutas legales siempre accesibles: requisito para enlazar la Política desde el onboarding), SPEC-76 (declaración médica versionada), SPEC-77 (pantallas legales y `LegalFooter`), SPEC-309 (legibilidad 55+), SPEC-316 (prueba de todas las pantallas), SPEC-307 (onboarding con datos reales), SPEC-84 (cuentas del sitio con formato canónico), SPEC-207/250 (eliminar cuenta), SPEC-132 (paso de Apple Salud), módulo Glucosa (consentimiento propio).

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
| 5 | **Protocolo (3)** (`:1249-1286`) | Siempre | 5 preguntas de ritmo (sistema nervioso), protocolo y **"Patologías"** (diálogo "Diagnósticos", `:2660-2702`, opciones en `:368-382`: prediabetes, diabetes tipo 2, hipertensión, hígado graso, hipotiroidismo, SOP, anemia, resistencia a la insulina, embarazo, trastorno alimentario, **diabetes con insulina o sulfonilureas**, supervisión médica) | Ritmo: opcional ("responder después", `:318-324`). Patologías: viene marcada "Ninguna" (`:316`); dejarla así **declara** "sin condiciones" (`health_disclaimer.dart:147-151`) |
| 6 | Notificaciones (104) | Instalación nueva | — | — |
| 7 | **Apple Salud (200)** | Instalación nueva en iOS (`:588-590`) | Permiso de HealthKit: sueño, pasos, ejercicio, entrenamientos, peso (`legal_text.dart:113-131`) | No (permiso del sistema) |
| 8 | **Ejercicio (5, 6, 7)** | Siempre | Nivel, equipo, objetivo, **lesiones** y notas de lesiones (`:341-347`) | Lesiones: no |
| 9 | Objetivos (4) | Siempre, al final | Metas de peso y de pilares | — |

La **primera pregunta de salud es el paso 0**. Si el paso 0 no aparece, es el paso 1; si tampoco, el paso 3. Hoy no hay ninguna autorización antes de ellos.

### 2. Consentimientos que ya existen (y por qué ninguno es esta autorización)
- **Declaración médica (SPEC-76).** Campos `healthDisclaimerAccepted`, `healthDisclaimerAcceptedAt` y `healthDisclaimerVersion` en `users/{uid}` (`lib/src/shared/domain/models/user_model.dart:73-81`), versión 2 (`health_disclaimer.dart:27`). Se guardan al final del onboarding con la hora de ese momento (`onboarding_screen.dart:2043-2046`). Perfil › Condiciones médicas (`/profile/disclaimer`, `app_router.dart:292-295`) muestra "Aceptado / Pendiente de aceptación" con fecha y versión (`lib/src/features/auth/presentation/disclaimer_screen.dart:215-228`). **Es un aviso médico** ("el IMR no es un diagnóstico", `health_disclaimer.dart:124-127`) más el cribado. No autoriza el tratamiento de datos.
- **Glucosa.** Consentimiento propio del módulo: `kGlucoseConsentVersion = 1`, título, cuerpo, texto de aceptación y `needsGlucoseConsentReprompt` (`lib/src/features/glucose/domain/glucose_consent.dart:19-51`); hoja con casilla y botón (`glucose_consent_sheet.dart`); se guarda en `users/{uid}/glucose_meta/protocol` (`consentAccepted`, `consentVersion`, `consentAcceptedAt`: `glucose_protocol_controller.dart:34-49`, `glucose_repository_impl.dart:29-32`). Solo cubre las lecturas de glucosa.
- **Pie legal.** "Al iniciar sesión aceptas nuestros Términos de uso y la Política de privacidad" (`legal_footer.dart:29-51`). Aceptación implícita, sin registro.
- **Política de privacidad v3** (`legal_text.dart:13`). Describe los datos de salud y cita la Ley 1581 solo para glucosa (`:141-150`). Dice "Tu uso continuado constituye aceptación de la versión actual" (`:169-171`), lo que no es una autorización expresa.
- **Apple Salud.** Permiso del sistema operativo. No es una autorización de la Ley 1581.

### 3. El sitio (comparte Firestore)
- El quiz del IMR (`Web_Site/metamorfosis-web/src/components/IMRQuiz.tsx`) pide fecha de nacimiento, peso, estatura, medidas y patologías. Solo muestra, en `text-[11px] text-text-muted`, "Al continuar declaras que tienes 18 años o más y aceptas el aviso médico" (`:466-469`). No hay casilla ni registro.
- `POST /api/users/onboard` escribe `profile.pathologies` y `bio.*` (peso, estatura, cintura, cuello, cadera, % de grasa) en `users/{uid}` (`src/pages/api/users/onboard.ts:97-122`, `:175`). No escribe ningún campo de consentimiento.
- El sitio no escribe `healthDisclaimerAccepted` (solo aparece en `src/lib/legacy/elenaAppAdapter.test.ts:26`), aunque la app lo lee para saltarse el paso 0 (`onboarding_screen.dart:547-566`).
- `Web_Site/docs/LEGAL-CHECKLIST.md:214` deja abierta la pregunta "¿Cómo se documenta el consentimiento del usuario…".
- Hay **dos archivos de reglas** distintos para el mismo Firestore: `elena_app-spec310/firestore.rules` (subcolecciones con comodín, `:236-245`) y `Web_Site/firebase/firestore.rules` (bloquea `app`, `crm` y `founder`, `:25-49`). No está escrito cuál está desplegado (P5).

### 4. El pie legal no cumple SPEC-309
- `LegalFooter` usa `fontSize: 11` y `AppColors.textMuted` (`legal_footer.dart:23-27`).
- Lo dibuja con `RichText` (`:20`). `RichText` no toma la escala de texto del `MediaQuery` (su `textScaler` es `TextScaler.noScaling` si no se pasa), así que **ni el mínimo de 12,5 pt de SPEC-309** (`lib/src/core/accessibility/min_size_text_scaler.dart:45`) **ni el tamaño de texto del sistema** se aplican: se ve a 11 pt siempre. Se confirma con la prueba de CA-14.
- Contraste: `textMuted` es #94A3B8, 7,9:1 sobre el fondo (`app_theme.dart:46`, SPEC-309). Pasa el mínimo de 4,5:1. Lo que falla es el tamaño y que no crece.
- Los enlaces son trozos de texto de una línea de 11 pt; el área para tocar queda muy por debajo de los 44 pt que pide Apple.
- Los `TapGestureRecognizer` se crean en cada `build` y nunca se liberan (`:37-38`, `:48-49`).

### 5. Un texto del onboarding contradice la Política
El paso de Biometría dice "Quedan en tu cuenta privada — no se comparten" (`onboarding_screen.dart:1034-1036`). La Política dice que el sitio "comparte el mismo backend Firebase" (`legal_text.dart:80-82`) y el sitio muestra esas medidas. Una autorización informada no puede convivir con un texto que dice lo contrario (P12).

## Propósito
Que nadie entregue datos de salud a Elena sin haber autorizado antes, de forma expresa e informada, para qué se usan; que Elena guarde la prueba de esa autorización (qué texto, cuándo, desde dónde) sin copiar los datos; y que la persona pueda retirarla. Incluye a quienes ya usan la app.

## Historias
- Como persona de 60 años que instala Elena, quiero saber qué datos de salud me van a pedir y para qué, y poder leer la Política antes de decidir, para autorizar sabiendo lo que hago.
- Como persona que ya usa Elena, quiero que me pidan la autorización una sola vez y que mis datos sigan como estaban.
- Como persona que cambió de opinión, quiero retirar mi autorización desde Perfil y saber qué pasa con mis datos.
- Como Carlos, quiero poder mostrar qué versión del texto aceptó cada persona y cuándo, sin guardar dos veces sus datos de salud.

## Requisitos

**R1. Dónde va el paso.** El paso de autorización aparece en el onboarding **después de las pantallas de introducción y antes de la primera pregunta de salud**: antes del paso 0; si el paso 0 no aparece, antes del paso 1; si tampoco, antes del paso 3. En todos los casos, antes de los pasos 0, 1, 3, 200, 5, 6 y 7 (P1).

**R2. Qué dice.** Textos T1 a T9: qué datos se van a pedir, que la ley los considera sensibles, para qué se usan, que la cuenta es la misma del sitio, que no se venden ni se usan para publicidad, que autorizar es voluntario y qué pasa si no se autoriza, quién es el responsable, cómo retirar la autorización y el enlace a la Política.

**R3. Acción expresa.** Casilla sin marcar al entrar. "Autorizo y sigo" solo se activa con la casilla marcada. "No autorizo" está siempre activo. El paso no se puede saltar con "SIGUIENTE" ni deslizando la página.

**R4. Si no autoriza.** Pantalla T10. No se guarda ningún dato de salud. Opciones: "Volver y autorizar", "Leer la Política de privacidad" y "Cerrar sesión". La cuenta sigue con el onboarding pendiente (el router la mantiene en `/onboarding`, `router_redirect.dart:73-76`) y la próxima vez que abra la app vuelve a ver el paso. Ver "Qué queda limitado".

**R5. Si no responde** (cierra la app en el paso, o vuelve atrás a la introducción): no se registra nada y no se guarda nada, igual que hoy con un onboarding a medias. Al volver a abrir, el paso aparece de nuevo.

**R6. Qué es opcional dentro de la autorización.** Esta SPEC **no cambia** qué preguntas son obligatorias (tabla del problema 1). Los textos dicen la verdad sobre eso: para armar el plan hacen falta fecha de nacimiento, sexo, peso, estatura y la respuesta al cribado; las lesiones, las preguntas de ritmo y la conexión con Apple Salud se pueden dejar sin responder. Agregar "Prefiero no responder" a más preguntas es P11.

**R7. Registro.** Al tocar "Autorizo y sigo" (o "No autorizo", P3) se escribe **un registro** con: tipo (`health_data`), decisión, versión del texto de la autorización, versión de la Política vigente (`kPrivacyPolicyVersion`), fecha del servidor, fecha y zona horaria del teléfono, origen (app iOS y versión de la app) y contexto (onboarding, usuario existente o Perfil). **Nunca** incluye respuestas, medidas ni ningún dato de salud. El registro se escribe antes que cualquier dato de salud. Dónde se guarda: P4 (por defecto, una subcolección de solo agregar más un resumen en el documento del usuario).

**R8. Versión.** El texto de la autorización tiene su propia versión, que empieza en 1. Si cambia, se sube la versión y todas las personas vuelven a ver el paso (mismo mecanismo que `needsDisclaimerReprompt`, `health_disclaimer.dart:172-179`).

**R9. Usuarios existentes.** Quien ya terminó el onboarding y no tiene un registro con la versión vigente ve la autorización (variante T11) **antes de Hoy**, la próxima vez que abra la app. Si autoriza, sigue a Hoy y sus datos quedan como estaban. Si no autoriza, ve T10 (variante de usuario existente) con "Volver y autorizar", "Eliminar mi cuenta y mis datos" (flujo actual de SPEC-207/250) y "Cerrar sesión", y no puede entrar a las pantallas privadas mientras no autorice. Las legales siguen abriendo (SPEC-318). Ver P8 y P9.

**R10. Estado y retiro desde Perfil.** Perfil › Ayuda y legal (`/profile/ayuda`, `profile_sections_screens.dart:71-102`) agrega la fila "Tus datos de salud". La pantalla muestra "Autorizaste el {fecha} · texto versión {n}" (mismo formato que `disclaimer_screen.dart:189-191, 226-228`), el enlace a la Política y el botón "Retirar mi autorización". Retirar pide confirmación (T13). Por defecto, retirar elimina la cuenta con el flujo actual (P7).

**R11. Lo que no se duplica.**
- La **declaración médica** sigue igual, como paso aparte y después de la autorización: es un aviso médico y un cribado, no una autorización de datos. No cambian sus textos, su versión, sus campos ni `DisclaimerScreen`.
- El **consentimiento de glucosa** sigue igual y se sigue pidiendo para activar el módulo (otra finalidad, otro texto, ya versionado). Sin la autorización general no se llega a él, porque no se llega a ninguna pantalla privada.
- El **permiso de Apple Salud** sigue siendo el del sistema y se pide después de la autorización.
- El **pie legal** se mantiene en login y registro para los Términos y la Política; no reemplaza esta autorización.

**R12. Coherencia con el sitio.** El registro vive en el mismo `users/{uid}`, así que el sitio puede leerlo. Esta SPEC no cambia el sitio. Una persona que se registró en el sitio y abre la app ve el paso antes de que la app muestre o guarde sus datos (R1). El cambio del sitio (pedir la autorización en el quiz y respetar el estado) va en una SPEC del repo `Web_Site` (P10).

**R13. Pie legal legible.** `LegalFooter` con el texto a 14 pt como mínimo con el tamaño normal del sistema, que crece con el tamaño de texto del sistema y respeta el mínimo de SPEC-309, en `textSecondary`, y con cada enlace como un área para tocar de al menos 44 pt de alto (P13).

**R14. Legibilidad del paso.** Cuerpo de 16 pt o más, títulos de 20 pt o más, colores `textPrimary` y `textSecondary` sin opacidad menor a 0,7, botones de 48 pt de alto o más, la fila de la casilla de 44 pt o más y toda la fila tocable. Con el texto más grande del sistema, el contenido se desplaza sin cortarse.

**R15. Texto de Biometría coherente** con la Política (T15, P12).

**R16. Revisión legal.** La versión de los textos que llegue a App Store es la revisada por el abogado. Hasta entonces, el paso queda apagado con una bandera (P20). El nombre del abogado, la fecha y los cambios se anotan en "Registro de revisión legal" de esta SPEC.

## Qué queda limitado sin autorización

| Situación | Qué ve | Qué se guarda | Qué se calcula |
|---|---|---|---|
| Cuenta nueva o del sitio que no autoriza (R4) | Introducción, el paso de autorización, T10, las legales | Solo el registro "No autorizo" (P3). Ningún dato de salud | Nada: ni IMR, ni % de grasa, ni edad metabólica, ni elegibilidad del ayuno, ni metas, ni glucosa, ni Apple Salud |
| Cuenta que no responde (R5) | Lo mismo, al volver a abrir | Nada | Nada |
| Usuario existente que no autoriza (R9) | T10 de usuario existente, las legales | El registro "No autorizo". Sus datos quedan como estaban hasta que elimine la cuenta o autorice (P9) | Nada: no se abre ninguna pantalla privada, no se sincroniza Apple Salud ni se programan avisos nuevos |
| Persona que retira la autorización (R10) | El flujo de eliminar cuenta | Por defecto se borra todo con la cuenta (P6, P7) | — |

Valor por defecto (P2): **todo o nada**. Sin autorización no hay plan. El motivo: casi todo lo que hace Elena (IMR, ayuno seguro, metas) se calcula con datos de salud, y el cribado del ayuno es una protección que no puede quedar vacía. La alternativa de un modo limitado sin datos de salud queda como pregunta para el abogado.

## Textos propuestos (*pendiente de revisión legal*)
Español neutro, sin voseo. Entre llaves, lo que cambia según el caso.

- **T1. Título:** "Antes de seguir: tus datos de salud"
- **T2. Qué te vamos a preguntar:** "Para armar tu plan, Elena te va a preguntar por tu salud: tu fecha de nacimiento, tu peso, tu estatura y algunas medidas del cuerpo; si tienes alguna condición médica o diagnóstico; si usas insulina u otro medicamento para la diabetes; si tienes lesiones; y, si quieres conectarla, datos de la app Salud.\n\nLa ley colombiana (Ley 1581 de 2012) considera estos datos sensibles. Por eso te pedimos tu autorización antes de preguntarte."
- **T3. Qué hacemos con ellos:**
  - "Los usamos solo para calcular tu IMR, darte recomendaciones y cuidar que tu ayuno sea seguro para ti."
  - "Quedan guardados en tu cuenta. Es la misma cuenta del sitio web de Metamorfosis, así que también los ves allí."
  - "No los vendemos ni los usamos para publicidad."
  - "Puedes retirar tu autorización cuando quieras en Perfil › Ayuda y legal › Tus datos de salud."
- **T4. Es tu decisión:** "Autorizar es voluntario: no tienes la obligación de darnos datos de salud. Si no autorizas, no guardamos ninguno, pero Elena no puede armar tu plan sin ellos. Algunas preguntas, como tus lesiones, las preguntas sobre tu ritmo o la conexión con la app Salud, puedes dejarlas sin responder."
- **T5. Responsable:** "Responsable de tus datos: {nombre del responsable}. Si tienes preguntas o quieres ejercer tus derechos, escribe a {correo de contacto}." (P15)
- **T6. Enlace:** "Leer la Política de privacidad"
- **T7. Casilla:** "Autorizo a Elena a guardar y usar mis datos de salud como se explica aquí."
- **T8. Botón principal:** "Autorizo y sigo"
- **T9. Botón secundario:** "No autorizo"
- **T10. Si no autoriza.** Título: "Está bien, es tu decisión". Cuenta nueva: "No guardamos ningún dato de salud. Sin ellos, Elena no puede calcular tu IMR ni acompañar tu ayuno. Si cambias de opinión, puedes autorizar cuando quieras." Usuario existente: "No vamos a usar tus datos de salud. Sin ellos, Elena no puede mostrarte tu plan. Si quieres que los borremos, puedes eliminar tu cuenta." Botones: "Volver y autorizar", {"Eliminar mi cuenta y mis datos",} "Cerrar sesión".
- **T11. Usuario existente, entrada:** "Desde esta versión te pedimos tu autorización expresa para usar tus datos de salud. Tus datos siguen como estaban." En T2, "te va a preguntar por" pasa a "usa los datos que ya nos diste sobre".
- **T12. Perfil:** fila "Tus datos de salud". Estado: "Autorizaste el {2 dic 2026} · texto versión {1}" o "Sin autorizar".
- **T13. Retirar:** botón "Retirar mi autorización". Confirmación: "¿Retirar tu autorización?" / "Si la retiras, dejamos de usar tus datos de salud y los borramos. Como Elena funciona con esos datos, también se elimina tu cuenta de Elena y del sitio web. No se puede deshacer." Botones: "Retirar y eliminar mi cuenta" y "Cancelar".
- **T14. Pie legal:** "Al {iniciar sesión|registrarte} aceptas los Términos de uso y la Política de privacidad." con los dos enlaces como botones debajo (P13, P14).
- **T15. Biometría** (reemplaza `onboarding_screen.dart:1034-1036`): "Estas medidas nos sirven para estimar tu composición corporal sin pedirte que adivines tu % de grasa. Quedan en tu cuenta, que es la misma de la app y del sitio web. No las compartimos con terceros ni las usamos para publicidad."

## Qué se reutiliza del patrón de glucosa
| Pieza | Se reutiliza | Cómo |
|---|---|---|
| Archivo de dominio versionado: `const` de versión, título, cuerpo, texto de aceptación y función pura `needs…Reprompt` (`glucose_consent.dart:19-51`) | Sí, el patrón | Archivo nuevo propio, como explica la cabecera de `glucose_consent.dart:1-11` ("el riesgo y el copy son distintos"). No se generaliza la función de glucosa |
| Casilla en una fila tocable completa + botón principal activo solo con la casilla + botón secundario (`glucose_consent_sheet.dart:133-220`) | Sí | Con los tamaños de R14 |
| Escribir versión y fecha juntas en una sola operación (`glucose_protocol_controller.dart:34-49`) | Sí | Con fecha del servidor además de la del teléfono (R7) |
| Hoja inferior descartable deslizando (`glucose_consent_sheet.dart:25-30`) | **No** | Página completa del onboarding (y pantalla propia para usuarios existentes): no se puede cerrar deslizando sin decidir |
| Tamaños 13–13,5 pt con opacidad 0,75 (`:124-131`, `:159-167`) | **No** | R14 |
| Ignorar el error al guardar y cerrar igual (`:56-61`) | **No** | Si el registro no se puede escribir por un error que no es falta de red, se muestra "No pudimos guardar tu autorización. Inténtalo de nuevo." y no se sigue. Sin red, la escritura queda en la cola local de Firestore y se sigue (CA-11) |
| Tarjeta de estado con fecha y versión de `DisclaimerScreen` (`disclaimer_screen.dart:179-239`) | Sí, el diseño | En la pantalla de Perfil (R10) |

## Criterios de aceptación

**CA-1. Orden.** En cada combinación de pasos posible (instalación nueva; cuenta del sitio sin declaración médica vigente; cuenta del sitio con biometría completa; cuenta del sitio con declaración médica vigente y biometría completa), el paso de autorización está después de 100, 105, 101 y 103 (si aparecen) y antes del primero de 0, 1, 3, 200, 5, 6 y 7.

**CA-2. Acción expresa.** Al entrar al paso, la casilla está sin marcar y "Autorizo y sigo" está desactivado. Al marcarla, se activa. "SIGUIENTE" no existe en este paso y deslizar la página no avanza.

**CA-3. Enlace a la Política.** "Leer la Política de privacidad" abre `/legal/privacy` con cuenta nueva y con perfil parcial; al volver, el onboarding sigue en el mismo paso y la casilla conserva su estado. Requiere SPEC-318 en la rama.

**CA-4. Registro al autorizar.** Al tocar "Autorizo y sigo" se crea exactamente un registro con los campos de R7 y ningún otro. La prueba compara las claves con la lista permitida y falla si aparece cualquier otra (por ejemplo `weight`, `pathologies`). El registro se escribe antes que `saveProfile`. Al terminar el onboarding, el resumen del documento del usuario (P4) dice "autorizado", con la versión y la fecha.

**CA-5. No autorizo.** Al tocar "No autorizo" se ve T10. No se llama a `saveProfile` ni a ninguna otra escritura de datos de salud. Solo existe el registro "No autorizo" (si se aprueba P3). "Volver y autorizar" vuelve al paso con la casilla sin marcar. "Cerrar sesión" cierra la sesión y lleva a `/login`.

**CA-6. No responde.** Si se desmonta el onboarding en el paso de autorización sin decidir, no hay registro ni escritura. Al montarlo de nuevo con la misma cuenta, el paso aparece.

**CA-7. Versión.** Con un registro "autorizado" de la versión vigente (por ejemplo, hecho en otro teléfono), el paso no aparece. Con uno de una versión anterior, aparece. Prueba pura de `needsHealthDataConsentReprompt` con: sin registro, "No autorizo", autorizado de versión anterior, autorizado de la vigente, retirado.

**CA-8. Usuarios existentes.** Con perfil completo y sin registro vigente, abrir la app termina en la pantalla de autorización y no en `/dashboard`; cualquier ruta privada también termina allí; `/legal/privacy` y `/legal/terms` abren. Al autorizar, termina en `/dashboard` y el documento del usuario no cambia salvo el resumen de la autorización. Al no autorizar, ve T10 de usuario existente y sus tres opciones.

**CA-9. Perfil y retiro.** "Tus datos de salud" muestra la fecha en hora local y la versión aceptada. "Retirar mi autorización" muestra T13. "Cancelar" no escribe nada. "Retirar y eliminar mi cuenta" escribe el registro "retirado" y llama al flujo actual de eliminar cuenta.

**CA-10. Cambio de cuenta.** La persona A autoriza y cierra sesión; entra B, sin registro: B ve el paso. El estado de la autorización sale solo de Firestore de cada cuenta; no se guarda en `SharedPreferences`.

**CA-11. Sin red.** En un iPhone en modo avión: autorizar deja seguir el onboarding; al recuperar la red, el registro existe en Firestore con su fecha del servidor, y el perfil también. Verificación manual anotada en "Registro de verificación".

**CA-12. Zona horaria.** El registro guarda el instante y `tzOffsetMinutes`. La fecha de Perfil se muestra en hora local. Las pruebas pasan con `TZ=America/Bogota` y `TZ=UTC`.

**CA-13. Legibilidad del paso.** Prueba de widgets: ningún texto del paso, de T10 ni de la pantalla de Perfil se dibuja con menos de 16 pt de cuerpo o 20 pt de título con el tamaño normal del sistema; ninguno usa `RichText` sin escala; los botones miden 48 pt de alto o más. Con escala de texto 2,0 en 390 × 844 no hay desborde.

**CA-14. Pie legal.** Prueba de widgets de `LegalFooter`: con escala 1,0 el texto se dibuja a 14 pt o más; con escala 1,5 crece en la misma proporción; el color es `textSecondary`; cada enlace tiene 44 pt de alto o más; tocar cada uno abre `/legal/terms` y `/legal/privacy`. Antes del cambio, la misma prueba falla en el tamaño (confirma el problema 4).

**CA-15. Sin cambios en lo que ya existe.** La declaración médica (textos, versión 2, campos, `DisclaimerScreen`) y el consentimiento de glucosa (textos, versión 1, `glucose_meta/protocol`) no cambian. Las pruebas actuales de los dos pasan sin modificarse.

**CA-16. Textos marcados.** Cada texto de T1 a T15 vive en el archivo de dominio de la autorización (o en el del pie legal) con el comentario "Pendiente de revisión legal (SPEC-319)" hasta que se llene "Registro de revisión legal".

**CA-17. Sin datos de salud en registros técnicos.** Ningún `AppLogger`, Crashlytics ni Analytics nuevo incluye la decisión junto con datos de salud. Por defecto no hay evento de Analytics nuevo (P17).

**CA-18. Reglas de Firestore.** Con el emulador: la dueña de la cuenta puede crear un registro con las claves permitidas; no puede crear uno con otras claves ni con una decisión desconocida; no puede modificar uno existente; otra cuenta no puede leerlo ni crearlo (P4, P5).

**CA-19. SPEC-316.** La pantalla nueva de autorización para usuarios existentes (si es una ruta) queda clasificada en la prueba de SPEC-316 y en la sección 5 de `docs/RELEASE_CHECKLIST.md` en el mismo commit.

## Casos borde
- **Cuenta del sitio con datos de salud ya guardados** (perfil parcial con `bio.*`): ve el paso antes de que la app le muestre sus datos pre-llenados. Si no autoriza, la app no los usa ni los borra (P10).
- **Cuenta del sitio con perfil completo:** es un usuario existente (R9).
- **Varios teléfonos:** autoriza en uno; en el otro no se le vuelve a preguntar (CA-7). Si en uno retira, en el otro la próxima apertura ve el estado nuevo.
- **Autoriza y abandona el onboarding:** queda el registro y ningún dato de salud. Al volver, el paso no aparece (ya autorizó) y sigue el onboarding desde el principio de los pasos de datos.
- **Autoriza en el onboarding y después borra la app sin terminar:** igual que el caso anterior.
- **Sube la versión del texto con un onboarding a medias:** al volver a abrir, el paso aparece de nuevo.
- **Sin red al autorizar:** CA-11. Firestore aplica en orden las escrituras de un mismo teléfono, así que el registro llega antes que el perfil.
- **Error de permisos al guardar** (reglas desplegadas sin la subcolección, P5): mensaje y no sigue; no se guardan datos de salud sin registro.
- **Cambio de cuenta:** CA-10.
- **Zona horaria y viajes:** la fecha del registro es un instante; se muestra en la hora local del teléfono que la mira (CA-12).
- **Varios ciclos el mismo día, día metabólico:** no aplican.
- **Menores de edad:** la app no bloquea a menores de 18 hoy (el sitio sí, `IMRQuiz.tsx:235-263`). Fuera de alcance (P18).
- **Persona que eliminó su cuenta y vuelve a registrarse con el mismo correo:** cuenta nueva; ve el paso.
- **Texto grande del sistema:** R14 y CA-13.

## Fuera de alcance
- Cambios en el sitio (`Web_Site`): quiz, API, panel de la persona y su pie legal de 11 px (P10).
- Agregar "Prefiero no responder" al cribado, a las medidas o a los diagnósticos, y cambiar que "Patologías" venga marcada "Ninguna" (P11).
- Un modo de uso sin datos de salud (P2).
- Borrar solo los datos de salud sin eliminar la cuenta (P7).
- Exportar los datos (derecho de portabilidad) y cambios en la Política de privacidad, salvo lo que pida el abogado (P15).
- Verificar la edad mínima (P18).
- El voseo del consentimiento de glucosa ("tratá cada valor", `glucose_consent.dart:31`) (P19).
- Cambiar la declaración médica, el consentimiento de glucosa o el permiso de Apple Salud (R11).
- Los tamaños de letra de las pantallas legales (`legal_screen_body.dart:49-53`, `:87-93`).
- Abrir las legales con sesión cargando (SPEC-318, P3).

## Restricciones
- **Legal:** Ley 1581 de 2012 y su reglamentación (Decreto 1377 de 2013, hoy en el Decreto 1074 de 2015). Lo que esta SPEC dice sobre la ley es una lectura de producto para el abogado, no una opinión legal. **La redacción final la revisa un abogado antes de publicar.**
- **Legibilidad 55+:** R13 y R14. Sin texto gris pequeño. Español neutro, sin voseo, cercano y no clínico (regla 4 de `CLAUDE.md`).
- **Coherencia con el sitio:** mismo `users/{uid}`; el registro se diseña para que el sitio lo lea sin conversión. Cambio de esquema compartido: requiere ADR en `docs/adr/` (regla 12 de la base senior) antes del código.
- **Datos de salud:** el registro no copia ningún dato de salud (CA-4). Nada de datos de salud en registros técnicos (CA-17). Pruebas solo con datos ficticios y sin Firebase real (regla 5).
- **Congelamiento:** excepción pedida por Carlos. No cambia ningún cálculo de salud.
- **Dispositivo:** iPhone de referencia de 390 × 844 puntos.

## Pruebas requeridas
1. Dominio (puras): `needsHealthDataConsentReprompt` (CA-7); el mapa del registro solo tiene las claves permitidas (CA-4); la lista de pasos activos (CA-1).
2. Datos: repositorio con `FakeFirebaseFirestore`: crea el registro, escribe el resumen, lee el estado (CA-4, CA-9, CA-10).
3. Widgets del paso: casilla, botones, enlace, T10, sin responder (CA-2, CA-3, CA-5, CA-6) y legibilidad (CA-13).
4. Router o puerta de usuarios existentes (CA-8), con los cinco estados de SPEC-318.
5. Perfil: estado y retiro (CA-9).
6. `LegalFooter` (CA-14), primero en rojo con el código actual y luego en verde.
7. Reglas de Firestore con el emulador (CA-18): casos nuevos en `firestore-tests/rules.test.mjs`, que ya corre `scripts/validar.sh` (`:109-132`, `npm run test:emulator`).
8. Manuales, anotadas en "Registro de verificación": CA-11 (modo avión en iPhone), CA-12 (dos zonas horarias), recorrido completo en el iPhone con texto grande.

## Protocolo de no regresión
1. `flutter test` en verde antes del primer commit de código y número de pruebas anotado.
2. Commit de caracterización del onboarding **antes** de tocarlo: lista de pasos activos actual en las cuatro combinaciones de CA-1, contenido del paso 0, campos que guarda `_buildUserModelFromState` (`onboarding_screen.dart:2019-2060`) y que la declaración médica se sigue pidiendo y guardando igual.
3. Las pruebas actuales de la declaración médica, de glucosa, del onboarding y de `router_redirect_test.dart` pasan sin modificarse, salvo las que dependan del orden de pasos, que se anotan y se muestran a Carlos antes de cambiarlas.
4. Ningún cambio en `BodyFatCalculator`, `FastingEligibility`, `score_engine.dart` ni en los mapeos de perfil.
5. Prueba de SPEC-316 en verde (si ya está en la rama) después de cada commit.
6. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.
7. Revisión de qa-auditor; revisión del agente de ciencia/coherencia solo si se aprueba algo de P11.

## Archivos afectados (propuesta)
- Nuevo dominio: `lib/src/features/auth/domain/health_data_consent.dart` (versión, textos T1–T13, función pura, modelo del registro).
- Nuevo dato: repositorio del registro en `lib/src/features/auth/data/`.
- Nuevo: controlador en `application/` y pantallas en `presentation/` (paso del onboarding, puerta de usuarios existentes, pantalla de Perfil).
- `lib/src/features/onboarding/presentation/onboarding_screen.dart`: paso nuevo en `activeSteps` (`:592-613`), botones de navegación (`:2496-2581`) y T15 (`:1034-1036`).
- `lib/src/features/auth/presentation/widgets/legal_footer.dart`: R13.
- `lib/src/features/auth/presentation/profile_sections_screens.dart`: fila nueva (`:79-98`).
- `lib/src/features/auth/domain/app_account.dart` y `lib/src/router/router_redirect.dart` (si la puerta de usuarios existentes va en el router; plan técnico).
- `lib/src/core/config/feature_flags.dart`: bandera (P20).
- `firestore.rules` y `firestore-tests/rules.test.mjs` (y la copia de `Web_Site/firebase/firestore.rules` en un commit aparte de ese repo, P5).
- `~/Proyectos/elena-functions`: agregar la subcolección a la lista de `onUserDeleted` (P6), commit aparte de ese repo.
- `docs/adr/`: ADR del registro de autorizaciones.
- `docs/RELEASE_CHECKLIST.md`: ruta nueva (CA-19) y la condición de revisión legal (P20).
- Pruebas nuevas en `test/` (ver "Pruebas requeridas").
- **No cambian:** `health_disclaimer.dart`, `disclaimer_screen.dart`, `glucose_consent.dart`, `glucose_consent_sheet.dart`, `legal_text.dart` (salvo lo que pida el abogado), los cálculos de salud.

## Publicación y camino a la 1.0.2
- **Depende de SPEC-318:** su merge en `spec-310` va antes del primer commit de código de esta SPEC.
- **ADR aprobado por Carlos** antes del commit de datos.
- **Revisión legal:** el código puede entrar a la rama con la bandera apagada (P20). El commit que la enciende trae los textos revisados y llena "Registro de revisión legal". Sin ese commit, la 1.0.2 sale sin el paso (y con el pie legal ya corregido, que no depende del abogado).
- **Reglas y función de borrado** desplegadas antes de compilar el build que encienda la bandera.

## Orden de commits (en `spec-310-coherencia-grasa`; cada uno con `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde)
1. `SPEC-319: SPEC aprobada` — este documento y el ADR.
2. `SPEC-319: pruebas de caracterización del onboarding y del pie legal`.
3. `SPEC-319: pie legal legible` — R13, CA-14.
4. `SPEC-319: texto y versión de la autorización de datos de salud` — dominio y pruebas puras.
5. `SPEC-319: registro de la autorización en Firestore` — repositorio, reglas y pruebas (CA-4, CA-18).
6. `SPEC-319: paso de autorización en el onboarding` — R1–R6, R15, con la bandera apagada.
7. `SPEC-319: autorización para usuarios existentes` — R9, CA-8, CA-19 (SPEC-316 y checklist en el mismo commit).
8. `SPEC-319: estado y retiro de la autorización en Perfil` — R10, CA-9.
9. Commit en `elena-functions` (borrado de la subcolección) y, si aplica, en `Web_Site` (copia de reglas).
10. Auditoría de qa-auditor; correcciones en commits `SPEC-319: …`.
11. `SPEC-319: textos revisados por el abogado` — textos finales, bandera encendida, "Registro de revisión legal" lleno.

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. ¿El paso va después de la introducción o al principio de todo?** → Por defecto: después. La introducción no pide datos de salud (en 105 solo se elige un protocolo) y explica qué es Elena antes de pedir una autorización.
- **P2. Si no autoriza, ¿todo o nada, o un modo limitado?** → Por defecto: todo o nada (tabla "Qué queda limitado"). **Pregunta para el abogado:** la reglamentación dice que ninguna actividad puede condicionarse a que la persona entregue datos sensibles (Decreto 1377 de 2013, art. 6, a confirmar). Si el abogado concluye que Elena debe poder usarse sin datos de salud, el modo limitado va en una SPEC nueva.
- **P3. ¿Se registra también "No autorizo"?** → Por defecto: sí. Prueba que se informó y que la persona eligió no autorizar, y evita tratar sus datos por error. No incluye datos de salud.
- **P4. ¿Dónde se guarda el registro?** → Por defecto: `users/{uid}/consents/{id}`, de solo agregar (crear sí, modificar no, como `badges`), más un resumen en `users/{uid}.consents.healthData` (`status`, `textVersion`, `at`) para que la app y el sitio lo lean en una sola lectura. Alternativa: tres campos en el documento raíz, como la declaración médica (`healthDisclaimer*`); es más simple pero cada decisión borra la anterior y se pierde la prueba de lo que pasó. Va en el ADR.
- **P5. ¿Cuál de los dos archivos de reglas está desplegado?** → Por defecto: se comprueba en la consola de Firebase antes del commit 5; se cambia el desplegado y se copia al otro en el mismo día. Si las reglas desplegadas no permiten la subcolección, el registro falla y el paso no deja seguir (caso borde).
- **P6. ¿El registro se borra al eliminar la cuenta?** → Por defecto: sí, con todo lo demás; se agrega la subcolección a la lista de 16 de `onUserDeleted` (`firebase_auth_repository.dart:195-200`). **Pregunta para el abogado:** si hay que conservar la prueba de la autorización después de borrar la cuenta (Decreto 1377, art. 8, a confirmar). Si sí, se guarda aparte y sin datos de salud.
- **P7. Retirar la autorización, ¿elimina la cuenta?** → Por defecto: sí, con el flujo actual de eliminar cuenta (T13). Casi todo en Elena es dato de salud, y una cuenta sin ellos no tiene uso. Alternativa: borrar solo los datos de salud y conservar nombre y correo; necesita una cascada de borrado nueva.
- **P8. Usuarios existentes: ¿bloquear hasta que respondan?** → Por defecto: sí, una pantalla antes de Hoy en la primera apertura de la 1.0.2 (R9). Alternativa: un aviso que se puede posponer unos días; más amable, pero mientras tanto Elena sigue usando datos sin autorización expresa.
- **P9. Usuarios existentes que no autorizan: ¿se borran sus datos solos después de un tiempo?** → Por defecto: no; se les ofrece eliminar la cuenta y no se usa nada mientras tanto. **Pregunta para el abogado.**
- **P10. El sitio.** → Por defecto: una SPEC nueva en `Web_Site`, después de esta: pedir la autorización en el quiz antes de enviar datos, guardar el mismo registro y respetar el estado en el panel. Hasta entonces, la app pide la autorización a todos, vengan o no del sitio.
- **P11. "Prefiero no responder" en el cribado, las medidas y los diagnósticos.** → Por defecto: no en esta SPEC. Cambia la elegibilidad del ayuno (`FastingEligibility`) y el IMR, y necesita revisión clínica y legal. Va en una SPEC propia si el abogado lo pide.
- **P12. ¿Se corrige "no se comparten" en Biometría (T15)?** → Por defecto: sí, en esta SPEC (commit 6). Es una línea y contradice la Política justo después de autorizar.
- **P13. Pie legal: ¿14 pt y enlaces como botones?** → Por defecto: sí, 14 pt en `textSecondary`, que crece con el tamaño del sistema, y los dos enlaces como botones de 44 pt de alto debajo de la frase.
- **P14. ¿Se mantiene "Al iniciar sesión aceptas…" para los Términos?** → Por defecto: sí, sin cambiar el sentido. Pregunta para el abogado.
- **P15. Responsable del tratamiento y correo (T5).** → Por defecto: los define Carlos con el abogado. Ojo: la Política usa `metamorfosisreal.com` y `contacto@metamorfosisreal.com` (`legal_text.dart:60, 111`) y `CLAUDE.md` nombra `metamorfosisvital.com.co`. El dominio correcto lo confirma Carlos.
- **P16. ¿Un cambio en la Política vuelve a pedir la autorización?** → Por defecto: no; solo un cambio en el texto de la autorización. El registro guarda qué versión de la Política estaba vigente.
- **P17. ¿Evento de Analytics para autorizar o no autorizar?** → Por defecto: no en esta SPEC.
- **P18. Menores de edad.** → Por defecto: fuera de alcance; se lo muestra a Carlos para una SPEC propia (la Ley 1581 pide autorización del representante para menores).
- **P19. Voseo en el consentimiento de glucosa ("tratá cada valor").** → Por defecto: fuera de alcance. Corregirlo cambia un texto aceptado; la regla del archivo pide subir la versión y volver a pedirlo a todas las personas con glucosa activa. Se decide en una SPEC aparte.
- **P20. ¿Cómo se asegura la revisión legal antes de publicar?** → Por defecto: bandera `kHealthDataConsentEnabled = false` en `feature_flags.dart` hasta el commit 11, más un punto en `docs/RELEASE_CHECKLIST.md`: "Si la bandera está encendida, 'Registro de revisión legal' de SPEC-319 tiene fecha y nombre". El pie legal (commit 3) no depende de la bandera.
- **P21. ¿Qué fecha vale como fecha de la autorización?** → Por defecto: la del servidor (`serverTimestamp`); se guarda también la del teléfono con su zona horaria, por si la del servidor llega tarde por falta de red.
- **P22. ¿La puerta de usuarios existentes va en el router o en Hoy?** → Por defecto: en el router (una regla más en `computeRedirect`, después de la de SPEC-318), para que ninguna ruta privada quede abierta por un enlace o un aviso. Agrega una ruta, que SPEC-316 debe clasificar (CA-19).

## Registro de revisión legal
(Se llena antes de encender la bandera: nombre del abogado, fecha, versión revisada, cambios pedidos.)

## Registro de verificación
(Se llena al implementar: CA-11, CA-12 y el recorrido en iPhone con texto grande, con fecha y resultado.)

---

## Plan técnico (orientativo, no es requisito)
- **Dominio** (`health_data_consent.dart`): `kHealthDataConsentVersion = 1`; textos T1–T13 como `const`; `enum HealthDataConsentDecision { granted, denied, revoked }`; `HealthDataConsentRecord` con `toMap()` que solo escribe `type`, `decision`, `textVersion`, `privacyPolicyVersion`, `recordedAt`, `clientAt`, `tzOffsetMinutes`, `source`, `appVersion`, `context`; `bool needsHealthDataConsentReprompt({required HealthDataConsentDecision? lastDecision, required int? textVersion})`. Sin Flutter ni Firebase.
- **Datos:** repositorio con `FirebaseFirestore` inyectable (mismo patrón que los repositorios que SPEC-316 sustituye). `record()` hace `add` en `consents` con `FieldValue.serverTimestamp()`; el resumen se escribe con `set(merge: true)` en `_finalSubmit` (cuenta nueva: así no se crea el documento raíz antes de tiempo, lo que cambiaría `newProfile` a `partialProfile`, `app_account.dart:27-37`) y en el momento para usuarios existentes y para el retiro.
- **Onboarding:** id de paso nuevo (p. ej. 50) en `activeSteps` antes del 0. Conviene extraer el armado de `activeSteps` (`onboarding_screen.dart:592-613`) a una función pura para CA-1. En `_buildBottomNavigation` (`:2496-2581`), ocultar "SIGUIENTE" en este paso; `PageView` sin desplazamiento manual en este paso.
- **Usuarios existentes:** `AppAccount` lee `consents.healthData` de `rawProfile`; regla nueva en `computeRedirect`: perfil completo + autorización pendiente + ruta que no es la de autorización ni una legal → ruta de autorización (p. ej. `/autorizacion-datos`). Se prueba con los cinco estados de SPEC-318.
- **Reglas** (`firestore.rules`): `match /consents/{id}` con `allow read: if isOwner(userId)`, `allow create: if isOwner(userId) && request.resource.data.keys().hasOnly([...]) && request.resource.data.decision in ['granted','denied','revoked']`, `allow update: if false`, `allow delete: if isOwner(userId)`; y excluir `consents` de create/update del comodín (`:236-245`), por la misma razón que `badges` (las reglas se suman con "o").
- **Pie legal:** `Text.rich` (que sí toma la escala del `MediaQuery`) o `Text` más dos `TextButton`; sin `TapGestureRecognizer` creados en `build`.
- **ADR:** "Registro de autorizaciones de datos en Firestore", con la alternativa de campos en el documento raíz descartada y la consecuencia negativa de una subcolección más que borrar y que el sitio debe aprender a leer.

**Comandos para Carlos al terminar** (regla 6 de `CLAUDE.md`), propuesta:
```bash
cd ~/Proyectos/ElenaApp/elena_app-spec310
git checkout spec-310-coherencia-grasa
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test
TZ=UTC flutter test
(cd firestore-tests && npm run test:emulator)   # CA-18, reglas con el emulador
# Antes del build con la bandera encendida: reglas y onUserDeleted desplegadas (P5, P6)
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```
