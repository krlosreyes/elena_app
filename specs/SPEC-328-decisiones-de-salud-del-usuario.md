# SPEC-328 — Las decisiones de salud las toma la persona: confirmación informada y constancia

Estado: BORRADOR — enfoque aceptado por Carlos el 3-dic-2026, pendiente de visto bueno final · Prioridad: ALTA (seguridad y legal) · Versión: 1.0.2, junto con SPEC-317 · Revisión de ciencia-coherencia: obligatoria (textos de salud) · **Condición de publicación: visto bueno del abogado de SPEC-319.**

Relacionadas: SPEC-317 (topes del cribado, 1.0.2; misma `FastingEligibility.assess`), SPEC-327 ("Ninguna" en "Diagnósticos" conserva el paso 0; comentario de Carlos que origina esta SPEC, `SPEC-327-ninguna-no-borra-el-paso-0.md:99`), SPEC-325 (diabetes medicada con supervisión, 16:8), SPEC-319 (autorización de datos de salud, abogado, contrato de `consents`), SPEC-308 (cambio de cuenta), SPEC-207/250 (eliminar cuenta), SPEC-309 (legibilidad 55+), SPEC-315 (textos de salud sin fuente), SPEC-313 (primer ayuno; misma rama).

Líneas citadas: `fix/apple-1-4-1-fuentes` en c58662f (incluye SPEC-325 y SPEC-327), salvo que se diga otra cosa.

## Decisiones de Carlos (3-dic-2026)
1. "Debemos blindarnos; las decisiones las toma el usuario."
2. Enfoque aceptado para desarrollar:
   1. **Confirmación informada** cuando la persona quita una condición de salud declarada que hoy bloquea o limita el ayuno, o elige un protocolo por encima del tope. Se decide con `FastingEligibility` antes y después; nunca insinuar desbloqueos indebidos. Textos para ciencia-coherencia.
   2. **Registro de la decisión**: qué cambió, cuándo, versión del aviso de salud (`kHealthDisclaimerVersion`) y origen. Sin texto libre.
   3. **Unificar los nombres** de la misma condición entre el paso 0 y "Diagnósticos" (decidir si entra aquí), y revisar "Ninguna aplica a mí" y `_declaredNone`.
   4. **Revisión legal** con el abogado de SPEC-319. Condición de publicación: su visto bueno.
3. Versión 1.0.2, junto con SPEC-317. Español neutro sin voseo, 55+, texto de 14 pt o más y sin gris.

Todo lo demás es propuesta.

## Problema (verificado en el código)

### 1. Quitar una condición no avisa ni deja constancia
Las condiciones se declaran **solo en el onboarding**. Después son de solo lectura: Perfil › Datos biométricos las muestra con `ProfileDataRow.readonly` (`biometricos_detail_screen.dart:200-201`). Nada se guarda hasta `_finalSubmit` (`onboarding_screen.dart:2077-2090`), que escribe `pathologies` tal cual (`:2040`) con `set(merge)` (`firestore_user_profile_v1_source.dart:45`) y recorta el protocolo con `assess` (`:2070-2074`).

Caminos que **quitan** una condición del cribado, todos sin aviso:

| # | Camino | Dónde | Qué quita | ¿Puede subir el tope? | Decisión |
|---|---|---|---|---|---|
| Q1 | Desmarcar una condición en el paso 0 | `_toggleDeclaredCondition`, `onboarding_screen.dart:157-171` | Esa condición | Sí (embarazo, TCA: desbloquea; medicada: 14:10 → techo; renal y sarcopenia: 14:10 → techo, con SPEC-317) | Entra |
| Q2 | "Ninguna aplica a mí" en el paso 0 | `_toggleDeclaredNone`, `:177-187` | Las 5 del paso 0, **también las marcadas en "Diagnósticos"** (embarazo, trastorno alimentario y medicada usan el mismo texto) | Sí | Entra |
| Q3 | Desmarcar en "Diagnósticos" | `pathologiesTrasDiagnostico`, `health_disclaimer.dart:202-214`, llamado en `onboarding_screen.dart:2680-2687` | Esa opción. Incluye las 3 del paso 0 que también están ahí (P2 de SPEC-327 la dejó como acción explícita) y "Diabetes T2" (tope 14:10 con SPEC-317) | Sí | Entra |
| Q4 | "Ninguna" en "Diagnósticos" | `health_disclaimer.dart:207-210` | Las opciones propias de "Diagnósticos" (desde SPEC-327 conserva el paso 0) | Sí, si quita "Diabetes T2" | Entra |
| Q5 | Terminar el onboarding con un perfil parcial que ya tenía `pathologies` | `_pathologies` empieza en `["Ninguna"]` (`:317`) y nunca se carga del documento (búsqueda de `_pathologies =` en el archivo: solo `:166, 184, 317, 2682`), aunque el comentario de `:693-694` dice que "ya viene rehidratado" | Todo lo guardado | Sí | Pregunta P3 |
| — | Perfil, sitio, ajustes de glucosa | `biometricos_detail_screen.dart:200-201`; el sitio escribe `profile.pathologies`, no `pathologies` (`Web_Site/.../onboard.ts:108-109`); `glucose_protocol_settings_sheet.dart` no escribe `pathologies` | Nada | No | No aplica |

Hay un camino que **agrega** algo y sube el tope: marcar "Bajo supervisión médica para ayuno prolongado" en "Diagnósticos" (`onboarding_screen.dart:382`). Con diabetes medicada pasa de 14:10 a 16:8 (SPEC-325); sin condiciones, del techo por defecto a OMAD (`fasting_eligibility.dart`, regla 7). La casilla la marca la persona y nadie la verifica. Ver P1.

### 2. Elegir un protocolo por encima del tope: hoy no hay camino
| Camino | Dónde | ¿Deja guardar por encima del tope? |
|---|---|---|
| Selector "Cambiar protocolo" | `protocol_selector_sheet.dart:197-216` | No: los bloquea y explica el motivo |
| Selector con el perfil sin cargar | `fasting_consciousness_card.dart:681-683` abre el selector con `eligibility == null` (sin candados) | No: si el perfil no está, no guarda (`:692-693`) |
| Protocolo del onboarding (pasos 105 y 3) | `onboarding_screen.dart:741, 1269-1272` | No: se recorta en silencio al guardar (`:2070-2074`). SPEC-317 R6 agrega el aviso |
| Motor adaptativo | `adaptive_engine.dart:98` | No: nunca propone por encima del tope |
| "Iniciar ayuno" con un protocolo guardado por encima del tope | `fasting_consciousness_card.dart:538-593` solo frena si `blocked` | Usa lo ya guardado (usuarios existentes, P8/P9 de SPEC-317). No es una elección nueva de la persona |

Conclusión: en la 1.0.2 la persona no puede **elegir** un protocolo por encima de su tope. Esta parte de la decisión 2.1 queda sin disparador; si una SPEC futura abre ese camino (p. ej. P9 de SPEC-317), usa esta misma confirmación y este mismo registro (ver "Fuera de alcance").

### 3. La misma condición tiene dos nombres
| Texto guardado en `pathologies` | Paso 0 (`health_disclaimer.dart:72-107`) | "Diagnósticos" (muestra el texto guardado, `diagnosticos_checklist.dart:29`) |
|---|---|---|
| `Diabetes con insulina o sulfonilureas` | "Diabetes Tipo 1 / insulinodependiente" (`:74`) | "Diabetes con insulina o sulfonilureas" |
| `Trastorno alimentario` | "Historial de TCA (anorexia, bulimia, atracón)" (`:81`) | "Trastorno alimentario" |
| `Embarazo o lactancia` | "Embarazo o lactancia" | Igual |

Quien marcó "Diabetes Tipo 1 / insulinodependiente" en el paso 0 ve en "Diagnósticos" una casilla marcada con otro nombre y puede desmarcarla creyendo que no es la suya. Además, una persona con diabetes tipo 2 que toma sulfonilureas no se reconoce en el título del paso 0 (problema 2 de SPEC-317). La fila "Patologías" del onboarding (`onboarding_screen.dart:1284`) y la de Perfil (`biometricos_detail_screen.dart:201`) muestran el texto guardado.

### 4. `_declaredNone` no se apaga desde "Diagnósticos"
`_declaredNone` solo cambia en el paso 0 (`:169, 179`) y al cargar (`:704-706`). Si la persona marca "Ninguna aplica a mí" y después marca en "Diagnósticos" "Diabetes con insulina o sulfonilureas", al volver al paso 0 ve marcadas a la vez esa condición y "Ninguna aplica a mí".

### 5. Por qué la unificación de nombres entra en esta SPEC
La confirmación tiene que nombrar la condición que se quita. Si los nombres siguen distintos, el diálogo usaría un tercer texto o uno de los dos, y el error que esta SPEC quiere evitar (quitar algo sin saber qué) seguiría en la pantalla de al lado. Es la misma intención: que la persona sepa qué decide. Se limita a **cómo se muestra**: los textos guardados en Firestore no cambian, así que no hay migración, `assess` no cambia y el sitio no se entera. SPEC aparte solo tendría sentido si cambiaran los textos guardados (descartado: obliga a migrar y a un ADR del contrato).

## Propósito
Que ninguna condición de salud declarada se quite, ni ninguna declaración suba el tope del ayuno, sin que la persona vea en una frase qué cambia y lo confirme. Que cada decisión confirmada quede registrada con lo mínimo para probar qué se le mostró, qué decidió y cuándo. Y que la misma condición se llame igual en todas las pantallas para que nadie la quite por error.

## Historias
- Como persona de 60 años que marcó por error la diabetes, quiero quitarla sabiendo qué cambia en mi ayuno, sin que la app me lo impida.
- Como persona que usa insulina, quiero que si toco sin querer la casilla de mi diabetes la app me pregunte antes de quitarla.
- Como Carlos, quiero poder mostrar que una persona quitó una condición sabiendo lo que eso cambiaba, sin guardar más datos de salud de los necesarios.

## Requisitos

**R1. Cuándo se pide confirmación.** Antes de aplicar un cambio en las condiciones del cribado, la app calcula `FastingEligibility.assess` con la lista actual ("antes") y con la lista que resultaría ("después"). Pide confirmación si y solo si "después" es menos restrictivo:
- "antes" bloquea y "después" no (**desbloquea**), o
- el tope de "después" es mayor que el de "antes" en `FastingEligibility.ladder` (**sube el tope**).
Si el resultado es igual o más restrictivo, el cambio se aplica como hoy, sin diálogo y sin registro. "Condiciones del cribado" = las 5 del paso 0 (`kHealthDisclaimerConditions`), "Diabetes T2" y "Bajo supervisión médica para ayuno prolongado".

**R2. Con qué datos se compara.** En "Diagnósticos" se usa el modelo que se guardaría (el mismo que arma `_buildUserModelFromState`). En el paso 0, si la persona aún no confirmó peso, estatura y fecha de nacimiento (`_weightTouched`, `_heightTouched`, `_birthTouched` en falso), se comparan solo las condiciones, como si no hubiera tope por IMC ni por edad. Por eso los textos solo hablan de lo que hacía la condición, nunca del tope final.

**R3. Qué dice.** Textos D1–D6 (sección "Textos para revisión"). Solo nombran el tope de "antes" o que el ayuno estaba desactivado. **Nunca** dicen hasta dónde llega el ayuno después ni que algo "desbloquea" más horas. Nombran las condiciones con su nombre visible (R6).

**R4. Cómo responde la persona.**
- "Sí, quitarla" (o "Sí, quitarlas", "Sí, marcarla"): se aplica el cambio y queda una decisión pendiente de registrar.
- "Mantenerla" (o "Mantenerlas", "No marcarla"): no cambia nada. La casilla queda como estaba. No se registra nada.
- Cerrar el diálogo (tocar fuera, gesto de volver) equivale a "Mantenerla".
- La acción destacada es la que mantiene la condición.

**R5. Registro.** Al terminar el onboarding, en la **misma operación atómica** que guarda el perfil (o se guardan los dos o ninguno), se escribe un registro por cada decisión confirmada que siga vigente en lo que se guarda. Si la persona quitó una condición y la volvió a marcar antes de terminar, no se registra. Si la confirmó dos veces (quitar, marcar, quitar), se registra una sola vez, con la última confirmación. El registro contiene solo:
- tipo de cambio: quitar o marcar;
- las condiciones afectadas (textos guardados, de la lista cerrada de R1);
- origen: casilla del paso 0, "Ninguna aplica a mí", casilla de "Diagnósticos" o "Ninguna" de "Diagnósticos";
- variante y versión del texto mostrado (D1–D4) y el tope que nombró;
- tope antes y después, calculados con los datos que se guardan;
- versión del aviso de salud con la que se guarda (`kHealthDisclaimerVersion`);
- hora de la decisión en el teléfono con su diferencia horaria, y hora del servidor al guardar;
- plataforma (`ios`).
**Nunca** incluye nombre, correo, edad, peso, estatura, IMC, otras condiciones ni texto libre.

**R6. Un nombre por condición.** Las condiciones del paso 0 que también están en "Diagnósticos" se muestran con el mismo nombre en el paso 0, en "Diagnósticos", en la fila "Patologías" del onboarding, en Perfil › Datos biométricos y en el diálogo. Nombres propuestos (N1, N2) para ciencia-coherencia. Los textos guardados en `pathologies` no cambian. Las demás opciones de "Diagnósticos" (incluida "Diabetes T2") conservan su nombre.

**R7. "Ninguna aplica a mí" y `_declaredNone`.**
- "Ninguna aplica a mí" sigue quitando las 5 del paso 0, también si se marcaron en "Diagnósticos", pero pasa por R1: si sube el tope o desbloquea, pide confirmación (D3) nombrando lo que quita.
- Mientras `pathologies` tenga alguna de las 5 del paso 0, "Ninguna aplica a mí" aparece sin marcar, venga la marca del paso 0 o de "Diagnósticos".
- Quitar en "Diagnósticos" la última condición del paso 0 **no** marca sola "Ninguna aplica a mí" (no se infiere una declaración).

**R8. Lo que no cambia.** `FastingEligibility.assess`, el recorte al guardar (`onboarding_screen.dart:2070-2074`), la regla de SPEC-327 y su aviso, el aviso de SPEC-317 en "Diagnósticos" (R6/CA-7 de esa SPEC) y el resto del onboarding.

## Criterios de aceptación

Datos base: 58 años, 165 cm, 65 kg (IMC 23,9), biometría confirmada, salvo que se diga otra cosa. Los topes son los de `assess` con SPEC-317 aplicada. "Diálogo" = el de confirmación de esta SPEC. N1 = nombre visible de la diabetes medicada.

**Paso 0**
- **CA-1.** Con medicada marcada, al desmarcarla aparece el diálogo con D1 ("…tu ayuno deja de estar limitado a 14:10 por esa condición."), D5 y D6, y los botones "Sí, quitarla" y "Mantenerla". "Mantenerla" deja la casilla marcada y sin decisión pendiente. "Sí, quitarla" la desmarca y deja una decisión pendiente (quitar, [medicada], origen casilla del paso 0, tope nombrado 14:10).
- **CA-2.** Con "Embarazo o lactancia" marcada, al desmarcarla aparece D2 ("…esa condición deja de desactivar tu ayuno.").
- **CA-3.** Con renal y medicada marcadas, desmarcar medicada **no** muestra diálogo (14:10 sigue por renal) y no deja decisión pendiente. Después, desmarcar renal muestra D1 con 14:10.
- **CA-4.** Con medicada y trastorno alimentario marcadas, tocar "Ninguna aplica a mí" muestra D3 con las dos condiciones y "desactivar tu ayuno". "Mantenerlas": siguen marcadas y "Ninguna aplica a mí" sin marcar. "Sí, quitarlas": se quitan, "Ninguna aplica a mí" queda marcada y hay una decisión pendiente con las dos condiciones y origen "Ninguna aplica a mí".
- **CA-5.** Sin nada marcado, "Ninguna aplica a mí" funciona como hoy, sin diálogo.
- **CA-6.** Sin biometría confirmada y con 45 kg en el estado (IMC menor que 18,5), desmarcar medicada muestra D1 con 14:10: la comparación usa solo las condiciones (R2).

**"Diagnósticos"**
- **CA-7.** Con medicada marcada en el paso 0, desmarcar su casilla en "Diagnósticos" muestra el mismo diálogo de CA-1, con N1. La casilla no cambia hasta confirmar.
- **CA-8.** Con "Diabetes T2" marcada, desmarcarla muestra D1 con 14:10.
- **CA-9.** Con "Diabetes T2" e "Hipertensión", tocar "Ninguna" muestra D1 nombrando solo "Diabetes T2". "Mantenerla" deja la lista como estaba.
- **CA-10.** Con medicada (paso 0) y supervisión, "Ninguna" **no** muestra diálogo: el tope baja de 16:8 a 14:10 (CA-4 de SPEC-327 sin cambios).
- **CA-11.** Desmarcar "Hipertensión" o la supervisión no muestra diálogo.
- **CA-12.** Con 53 kg (IMC 19,5), desmarcar medicada muestra D1 con 14:10 (después queda 16:8 por IMC; el texto no lo dice). Con 48 kg (IMC 17,6), no hay diálogo: bloquea antes y después.
- **CA-13 (si P1 = sí).** Con medicada, marcar la supervisión muestra D4 con 14:10, D5b y "Sí, marcarla" / "No marcarla". Sin condiciones, D4 nombra el techo por defecto que devuelva `assess` (22:2; 20:4 con SPEC-313).

**Nombres y `_declaredNone`**
- **CA-14.** Con "Ninguna aplica a mí" marcada en el paso 0, marcar medicada en "Diagnósticos" y volver al paso 0: medicada aparece marcada y "Ninguna aplica a mí" sin marcar.
- **CA-15.** N1 y N2 aparecen iguales en el paso 0, en "Diagnósticos", en la fila "Patologías", en Perfil › Datos biométricos y en el diálogo. Lo guardado en `pathologies` sigue siendo `Diabetes con insulina o sulfonilureas` y `Trastorno alimentario`. `assess`, `GlucoseProtocolEligibility` y `pathologiesTrasDiagnostico` dan el mismo resultado que hoy con las mismas listas.

**Registro**
- **CA-16.** Tras CA-1 con "Sí, quitarla" y terminar el onboarding, hay exactamente un registro en la cuenta, con los campos de R5 y ningún otro. La prueba compara las claves con la lista permitida y falla si aparece cualquier otra (p. ej. `weight`, `age`, `name`, `pathologies`).
- **CA-17.** Quitar medicada, volver a marcarla y terminar: ningún registro. Quitar, marcar y quitar otra vez: un registro, con la hora de la última confirmación.
- **CA-18.** Si el guardado del perfil falla, no queda ningún registro; si el registro no se puede escribir, el perfil no cambia (operación atómica). Se muestra el error del onboarding de hoy.
- **CA-19.** Sin decisiones confirmadas, el onboarding guarda exactamente lo mismo que hoy y no escribe ningún registro.
- **CA-20.** Cerrar la app, cerrar sesión o cambiar de cuenta antes de terminar el onboarding: no se escribe ningún registro, y la cuenta siguiente empieza sin decisiones pendientes.
- **CA-21.** Los topes "antes" y "después" del registro se calculan al guardar con los datos que se guardan; el tope nombrado es el que vio la persona.

**Reglas de Firestore y borrado**
- **CA-22.** En el emulador: el dueño crea un registro válido; otra cuenta no puede crear ni leer; sin sesión, nada; un campo extra, un origen fuera de la lista, un tope fuera de `ladder` o una condición fuera de la lista cerrada se rechazan; la hora del servidor debe ser la de la petición; el cliente no puede modificar ni borrar un registro (ni por la regla general de subcolecciones). La creación no depende de que exista el documento `users/{uid}` (cuenta nueva). Los 69 casos actuales de `./scripts/validar.sh --reglas` siguen en verde.
- **CA-23.** `onUserDeleted` borra la subcolección del registro (`USER_SUBCOLLECTIONS`, `functions/src/index.ts:61-110`), salvo que el abogado diga otra cosa (P4).

**Legibilidad**
- **CA-24.** Diálogo: título de 18 pt o más; cuerpo de 16 pt o más; color de texto principal, nada gris ni con opacidad menor a 0,7; botones de 48 pt de alto o más. Con el texto más grande del sistema, nada se corta y el diálogo se desplaza. VoiceOver lee título, texto y botones en ese orden. N1 y N2 en el paso 0 y en "Diagnósticos" no bajan del tamaño que tienen hoy.

**Perfil parcial (si P3 = sí)**
- **CA-25.** Cuenta parcial con `pathologies: ['Diabetes con insulina o sulfonilureas']`: el onboarding muestra la diabetes marcada en el paso 0 y en "Diagnósticos"; terminar sin tocarla la conserva; desmarcarla muestra CA-1. Una cuenta del sitio sin `pathologies` de primer nivel empieza como hoy (`["Ninguna"]`).

## Casos borde
- **Sin red al confirmar:** la confirmación es local; no necesita red.
- **Sin red al terminar el onboarding:** igual que hoy, el guardado espera a la red. El registro va en la misma operación, así que nunca llega antes ni después que el perfil. Si la app se cierra con la operación en cola, Firestore la conserva en el teléfono y la envía junta.
- **Reintento tras un error de red:** si la primera operación sí llegó pero la app no lo supo, el reintento puede crear un segundo registro idéntico (misma hora de decisión). Se acepta: no cambia lo que prueba. Usar un id fijo haría fallar el reintento entero, porque el registro no se puede modificar.
- **Cuenta nueva sin documento:** el registro se crea en la misma operación que el documento; la regla no lee el documento padre.
- **Cambio de cuenta (SPEC-308):** las decisiones pendientes viven en el estado del onboarding, que se descarta al cerrar sesión. Se escriben con el uid de la cuenta que guarda, en el mismo camino que su perfil.
- **Zona horaria:** hora del teléfono en UTC más su diferencia horaria, y hora del servidor. Una persona que viaja ve su decisión en hora local.
- **Varios ciclos el mismo día:** no aplica; el registro no depende del día metabólico.
- **Paso 0 saltado** (el sitio ya registró la versión vigente, `onboarding_screen.dart:689-691`): las confirmaciones de "Diagnósticos" funcionan igual.
- **Varias condiciones a la vez** ("Ninguna aplica a mí" o "Ninguna"): un solo diálogo y un solo registro con todas las condiciones que se quitan.
- **Doble toque:** solo un diálogo a la vez; el segundo toque no abre otro.
- **Diálogo sobre "Diagnósticos":** la confirmación se abre encima; al responder, "Diagnósticos" sigue abierta con la lista actualizada (y con el aviso de SPEC-317 recalculado).
- **Texto antiguo o desconocido en `pathologies`:** no es condición del cribado; quitarlo no pide confirmación.
- **Reglas sin desplegar:** si la app publicada escribe el registro y la regla no está en producción, la operación entera se rechaza y la persona no puede terminar el onboarding si confirmó alguna decisión. Por eso las reglas y la función se despliegan antes de enviar el build (Publicación).
- **Usuarios existentes:** no hay registros de decisiones anteriores a la 1.0.2 ni forma de reconstruirlas (igual que en SPEC-327). Un perfil completo no puede editar sus condiciones, así que no genera registros nuevos.

## Fuera de alcance
- Elegir un protocolo por encima del tope: hoy no hay camino (Problema 2). Una SPEC que lo abra (p. ej. P9 de SPEC-317 o "Iniciar ayuno" con un protocolo guardado por encima del tope) usa este diálogo y este registro.
- Editar condiciones desde Perfil después del onboarding (H4). Si se hace, usa este diálogo y este registro.
- Los textos que dicen que las condiciones se cambian desde Perfil (`onboarding_screen.dart:139`; `fasting_consciousness_card.dart:568-569`): SPEC-315 (H6 de SPEC-317).
- Los textos guardados en `pathologies`, el cuerpo de las condiciones del paso 0 (`health_disclaimer.dart:75-76, 82-83`) y el nombre de "Diabetes T2".
- El aviso "Qué cambia en tu plan" del paso 0 (12 pt gris, H2 de SPEC-317).
- El guardarraíl del sistema nervioso ("Una sugerencia honesta", `onboarding_screen.dart:1590-1622`; `fasting_consciousness_card.dart:711-745`): no es un tope médico y ya guarda `protocolWarningAccepted`.
- Mostrar el registro a la persona en la app (ver pregunta al abogado A7).
- El sitio (`profile.pathologies`, H1 de SPEC-317) y cualquier lectura del registro desde el sitio.
- Eventos de Analytics de las decisiones.

## Restricciones
- **Datos de salud:** el registro es un dato sensible (contiene la condición). Nada de esto va a logs, Analytics ni Crashlytics (regla 10 de la base senior). Las pruebas usan datos inventados.
- **Legal:** publicación solo con el visto bueno del abogado ("Preguntas para el abogado"). Si el abogado pide cambiar la Política, sube `kPrivacyPolicyVersion` de 4 a 5 en esta SPEC.
- **Legibilidad 55+:** CA-24; español neutro, sin voseo, cercano y no clínico.
- **Coherencia con el sitio:** no cambia ningún cálculo ni ningún campo que lea el sitio. Agrega una subcolección al Firestore compartido: el archivo de reglas del sitio (`Web_Site/firebase/firestore.rules:175-177`) niega todo lo no enumerado; si alguien lo desplegara, rechazaría este registro y todas las subcolecciones de la app (P5 de SPEC-319).
- **Esquema de Firestore:** subcolección nueva → ADR en `docs/adr/` antes del código (regla 12). Hoy `docs/adr/` no existe; la numeración se coordina con el ADR de SPEC-319.
- **Ningún texto insinúa** que quitar o marcar algo desbloquea más horas que las que da `assess` (SPEC-317, Restricciones).
- **Arquitectura:** la regla de R1 es una función pura en `domain/` sin Flutter, Firebase ni Riverpod, que recibe "antes" y "después" y no lee la hora. La hora la pone el borde.

## Textos para revisión (ciencia-coherencia; D6 también para el abogado)

| # | Texto exacto | Cuándo |
|---|---|---|
| Título | ¿Confirmas este cambio? | Siempre |
| D1 | Al quitar «{condición}», tu ayuno deja de estar limitado a {antes} por esa condición. | Quitar una condición que sube el tope |
| D2 | Al quitar «{condición}», esa condición deja de desactivar tu ayuno. | Quitar una condición que desbloquea |
| D3 | Al quitar «{A}» y «{B}», esas condiciones dejan de {desactivar tu ayuno \| limitarlo a {antes}}. | "Ninguna aplica a mí" o "Ninguna" con varias |
| D4 | Al marcar «Bajo supervisión médica para ayuno prolongado», tu ayuno deja de estar limitado a {antes}. | Marcar la supervisión (P1) |
| D5 | Hazlo solo si ya no aplica a ti. Si tienes dudas, déjala marcada y háblalo con tu médico. (plural: "déjalas marcadas") | D1–D3 |
| D5b | Márcala solo si un médico te acompaña en tus ayunos. | D4 |
| D6 | Guardaremos constancia de tu decisión. | Siempre; el abogado decide si basta o sobra |
| Botones | "Sí, quitarla" / "Mantenerla" · "Sí, quitarlas" / "Mantenerlas" · "Sí, marcarla" / "No marcarla" | — |
| N1 | Diabetes con insulina o sulfonilureas (tipo 1 o tipo 2) | Nombre visible de `Diabetes con insulina o sulfonilureas` |
| N2 | Trastorno alimentario, actual o pasado (anorexia, bulimia, atracón) | Nombre visible de `Trastorno alimentario` |

Nota para ciencia-coherencia: N1 amplía a la vista el título del paso 0 ("Diabetes Tipo 1 / insulinodependiente") a quien toma sulfonilureas, que es lo que el texto guardado y `assess` ya significaban. El cuerpo de esa condición (`health_disclaimer.dart:75-76`) solo menciona la insulina; si conviene nombrar las sulfonilureas, se anota para SPEC-315.

## Preguntas para el abogado (SPEC-319)
- **A1. Base legal.** El registro guarda qué condición quitó la persona (dato sensible, Ley 1581, art. 5). ¿Lo cubre la autorización de SPEC-319 ("cuidar que tu ayuno sea seguro"), o necesita una autorización o un aviso propio (art. 6; Decreto 1377, art. 6)?
- **A2. Aviso en el momento.** ¿Basta D6 ("Guardaremos constancia de tu decisión.") para informar la finalidad? ¿Hay que decir para qué y por cuánto tiempo?
- **A3. Retención.** ¿Cuánto tiempo se conserva? ¿Se borra al eliminar la cuenta (propuesta: sí, en `onUserDeleted`) o hay que conservarlo como prueba después, y con qué base?
- **A4. Supresión.** El cliente no puede modificar ni borrar un registro (para que sirva como prueba). ¿Es compatible con el derecho de supresión si se borra al eliminar la cuenta y con "Borrar mis datos de salud" de SPEC-319 (R21)? ¿Debe estar en esa lista o en la de lo que se conserva?
- **A5. Política de privacidad.** ¿Debe mencionarlo la Política (`legal_text.dart`, versión 4)? Propuesta para "Datos que recolectamos": "Si quitas una condición médica que limitaba tu ayuno, guardamos cuál quitaste, qué te mostramos y cuándo lo confirmaste, para dejar constancia de tu decisión." Si sí, sube a la versión 5.
- **A6. Valor de prueba.** ¿Sirve como prueba (Ley 527 de 1999, mensajes de datos) con hora del servidor, versión del texto mostrado (los textos viven en el repo por versión) e imposibilidad de modificarlo desde el cliente? ¿Hay que guardar el texto completo mostrado en lugar de su versión?
- **A7. Acceso.** ¿Debe la persona poder ver su registro en la app (art. 8, derecho de conocer), o basta con pedirlo al correo de contacto?
- **A8. Alcance.** ¿La confirmación más el registro bastan para que la decisión sea de la persona, siendo una declaración que nadie verifica? ¿Hace falta algo más en los Términos?

## Preguntas abiertas (máximo 6, con respuesta por defecto)
- **P1. Marcar la supervisión médica sube el tope** (14:10 → 16:8 con medicada; techo → OMAD sin condiciones). ¿Pide confirmación y registro igual que quitar una condición? → Por defecto: **sí**, con D4 y D5b (CA-13). Es una declaración que nadie verifica y que cambia el tope, que es lo que R1 vigila.
- **P2. ¿Se sube `kHealthDisclaimerVersion` (de 2 a 3) por cambiar los títulos del paso 0 (N1, N2)?** La cabecera de `health_disclaimer.dart:8-11, 17-18` pide subirla al cambiar el texto. → Por defecto: **sí, a 3** (regla escrita). Consecuencias: las cuentas nuevas y parciales no notan nada (ven el paso 0 igual); las completas ven en Perfil › Condiciones médicas el aviso "Condiciones actualizadas · Volveremos a pedirte aceptación…" con un botón que no lleva a ningún lado (H2). Alternativa: no subirla porque lo guardado no cambia de significado; entonces se anota la excepción en la cabecera.
- **P3. Perfil parcial con `pathologies` guardado** (Q5): hoy el onboarding lo ignora y al terminar lo reemplaza sin aviso. ¿Se carga al abrir el onboarding para que quitarlo pase por la confirmación? → Por defecto: **sí, entra** (CA-25). Es el único camino que quita condiciones sin que la persona toque nada, y el comentario de `onboarding_screen.dart:693-694` ya da por hecho que se carga.
- **P4. ¿El registro se borra al eliminar la cuenta y con "Borrar mis datos de salud" de SPEC-319?** → Por defecto: **sí en los dos**, hasta que el abogado responda A3 y A4. Se agrega a `USER_SUBCOLLECTIONS`; si SPEC-319 llega, se clasifica en su lista de datos de salud.
- **P5. Si el visto bueno del abogado no llega a tiempo para la 1.0.2,** ¿sale la 1.0.2 sin esta SPEC, o sale con el diálogo y los nombres y sin el registro? → Por defecto: **la 1.0.2 sale sin esta SPEC** (decisión de Carlos: el visto bueno es condición de publicación). Las partes no se separan.

## Hallazgos (fuera de alcance, para que Carlos decida)
- **H1.** El onboarding no carga `pathologies` del documento (Q5); el comentario de `onboarding_screen.dart:693-694` dice lo contrario. Ver P3.
- **H2.** El aviso "Condiciones actualizadas" de Perfil › Condiciones médicas lleva a `/onboarding` (`disclaimer_screen.dart:168`), pero el router devuelve a `/dashboard` a todo perfil completo (`router_redirect.dart:84-86`). Promete "Volveremos a pedirte aceptación" y no ocurre. Pesa si P2 = sí.
- **H3.** Dos archivos de reglas para el mismo Firestore (P5 de SPEC-319). El del sitio niega todas las subcolecciones de la app.
- **H4.** Después del onboarding nadie puede actualizar sus condiciones: con "Embarazo o lactancia" el ayuno queda bloqueado para siempre. Una SPEC futura de edición desde Perfil debe usar esta confirmación y este registro.
- **H5.** La app no tiene en el código su número de versión (búsqueda de `appVersion` en `lib/`: nada; no hay `package_info_plus`). SPEC-319 lo pide en su contrato. Este registro no lo exige.
- **H6.** `SPEC-317-seguridad-cribado.md:5` dice que ninguna SPEC de `fix/apple-1-4-1-fuentes` toca `health_disclaimer.dart`; SPEC-327 sí lo tocó (`pathologiesTrasDiagnostico`, `marcasDelPaso0`). Lo anota quien fusione.

## Pruebas
- **Dominio** (puras): R1 con las combinaciones de CA-1 a CA-13 y CA-6 (solo condiciones); elección de D1–D4 y del tope nombrado; armado del registro (CA-16, CA-17, CA-21) con la lista de claves permitidas; nombres visibles (CA-15). Deben fallar sin el cambio las de R1, textos, registro y nombres.
- **Widget:** paso 0 (CA-1, CA-2, CA-4, CA-5, CA-14), "Diagnósticos" con `DiagnosticosChecklist` y la confirmación (CA-7 a CA-11), diálogo (CA-24, incluida la escala de texto más grande). Si montar `OnboardingScreen` no es viable, se prueba la lógica extraída y CA-14 se verifica a mano en el simulador (anotado en el informe).
- **Datos:** con `fake_cloud_firestore` (ya en `pubspec.yaml:84`): registro y perfil en la misma operación; sin decisiones no se escribe nada nuevo (CA-19); claves exactas (CA-16).
- **Reglas:** casos nuevos de CA-22 en `firestore-tests/rules.test.mjs`, con `./scripts/validar.sh --reglas`. El veredicto debe ser VERDE, no INCOMPLETO.
- **Funciones:** `functions/src/index.test.ts` comprueba que la subcolección está en `USER_SUBCOLLECTIONS` (CA-23).
- `dart format`, `flutter analyze --no-fatal-infos` (sin avisos nuevos) y `flutter test` completo en verde.

## Protocolo de no regresión
1. Antes de tocar nada, en verde: `health_disclaimer_test.dart`, `health_disclaimer_screening_test.dart`, `diagnosticos_ninguna_spec327_test.dart`, `diagnosticos_checklist_test.dart`, `fasting_eligibility_test.dart`, `protocol_selector_sheet_diabetes_test.dart`, `onboarding_prefill_test.dart`, `glucose_protocol_eligibility_test.dart`, las pruebas de SPEC-317 y la suite de reglas.
2. Caracterización (sin cambiar comportamiento): hoy desmarcar en el paso 0, "Ninguna aplica a mí", desmarcar y "Ninguna" en "Diagnósticos" cambian la lista sin diálogo; `_finalSubmit` escribe solo el documento del usuario.
3. Pruebas existentes que cambian, por R6 (nombres): `health_disclaimer_test.dart:21` (espera el título "Diabetes Tipo 1 / insulinodependiente") y `health_disclaimer_screening_test.dart:116` (busca la condición por ese título; pasa a buscarla por su texto guardado). Si P2 = sí, ninguna prueba fija el número 2 (`health_disclaimer_test.dart:60-80` y `test/router/_support/` usan la constante). Si A5 sube la Política, cambia `legal_text_spec324_test.dart:159`.
4. Ninguna otra prueba existente cambia. Las de SPEC-327 (CA-1 a CA-12) siguen iguales: su regla no cambia; la confirmación se pone antes de aplicarla.

## Archivos afectados
- `lib/src/features/auth/domain/health_disclaimer.dart`: títulos N1 y N2 del paso 0; nombre visible por texto guardado; `kHealthDisclaimerVersion` si P2.
- Archivo nuevo en `domain/` sin Flutter: regla de R1, variante de texto, contenido del registro.
- `lib/src/features/onboarding/presentation/onboarding_screen.dart`: `_toggleDeclaredCondition` y `_toggleDeclaredNone` (`:157-187`), `onChanged` de "Diagnósticos" (`:2680-2687`), `_declaredNone`, decisiones pendientes, fila "Patologías" (`:1284`), carga de `pathologies` (P3), `_finalSubmit` (`:2077-2090`).
- `lib/src/features/onboarding/presentation/widgets/diagnosticos_checklist.dart`: nombre visible (`:29`).
- Widget nuevo del diálogo, con los estilos de CA-24.
- `lib/src/features/onboarding/application/onboarding_controller.dart` y el repositorio del perfil: perfil y registro en una operación.
- `lib/src/features/auth/presentation/biometricos_detail_screen.dart`: nombre visible (`:201`).
- `firestore.rules`, `firestore-tests/rules.test.mjs`.
- `functions/src/index.ts` (`USER_SUBCOLLECTIONS`) y su prueba.
- `docs/adr/`: ADR del registro. `docs/RELEASE_CHECKLIST.md`: punto del visto bueno del abogado.
- `lib/src/features/auth/domain/legal_text.dart` solo si A5 lo pide.
- No cambian: `fasting_eligibility.dart`, `protocol_selector_sheet.dart`, `fasting_consciousness_card.dart`, `adaptive_engine.dart`, `glucose_protocol_eligibility.dart`, el sitio.

## Integración con SPEC-317, SPEC-313 y la 1.0.2
- Rama `spec-313-primer-ayuno` (worktree `elena_app-spec313`), la misma de SPEC-317. **Requisito previo:** SPEC-325 y SPEC-327 fusionadas en esa rama (traen `pathologiesTrasDiagnostico` y el estado de `health_disclaimer.dart` del que parte esta SPEC).
- Orden: después del último commit de SPEC-317 (incluida su auditoría), porque R1 usa el mismo `assess` con las reglas de T2, renal y sarcopenia, y el diálogo convive con el aviso de SPEC-317 en "Diagnósticos". El commit 3 de SPEC-313 (techo sin supervisión a 20:4) puede ir antes o después: los textos solo nombran el tope de "antes", que `assess` calcula.
- SPEC-317 dejó fuera los títulos del paso 0 (`SPEC-317-seguridad-cribado.md:135`); esta SPEC los cambia después de sus commits y actualiza la prueba que los busca (Protocolo, punto 3).
- Cierra lo que ciencia-coherencia anotó para SPEC-317 en SPEC-327 (`SPEC-327-ninguna-no-borra-el-paso-0.md:116`): "Ninguna aplica a mí" borra marcas de "Diagnósticos" (R7, con confirmación), nombres distintos (R6), `_declaredNone` (R7).
- Llega a `spec-310-coherencia-grasa` en el mismo merge que SPEC-317 y SPEC-313.

## Publicación
- 1.0.2, excepción al congelamiento pedida por Carlos. Commits con prefijo `SPEC-328:`.
- Antes de enviar el build: visto bueno del abogado anotado; ciencia-coherencia COHERENTE sobre D1–D6, N1 y N2; reglas desplegadas desde `elena_app/firestore.rules` y `onUserDeleted` desplegada con la lista nueva (si no, el onboarding de quien confirme una decisión falla, ver Casos borde); `./scripts/validar.sh --reglas` en VERDE; docs/RELEASE_CHECKLIST.md completo (qa-auditor y ciencia-coherencia).
- Validación médica de SPEC-317 (topes) sigue siendo condición aparte de la 1.0.2.

---

## Plan técnico (propuesta, no requisito)
1. `SPEC-328: SPEC, ADR del registro` — esta SPEC aprobada y el ADR "Registro de decisiones de salud: subcolección de solo agregar", con alternativas descartadas (campo en el documento raíz: crece sin límite y se pisa con `set(merge)`; reutilizar `consents` de SPEC-319: su contrato prohíbe guardar condiciones y lo comparte el sitio; escribir al confirmar: dejaría registros de perfiles que nunca se guardaron) y consecuencias negativas (una subcolección más en la lista manual de `onUserDeleted`; si la regla falla, el onboarding de quien confirmó no termina; reintentos pueden duplicar).
2. `SPEC-328: pruebas de caracterización de los cambios de condiciones` (Protocolo, punto 2).
3. `SPEC-328: regla de confirmación en el dominio` — función pura `cambioDeTope(antes, despues)` → `sinCambio | masRestrictivo | subeTope | desbloquea`, y `textoDeConfirmacion(...)`. Sin uso en la pantalla todavía.
4. `SPEC-328: nombre visible único de cada condición` — R6, P2, pruebas del punto 3 del Protocolo.
5. `SPEC-328: confirmación al quitar condiciones del cribado` — diálogo, R4, R7, P1, P3.
6. `SPEC-328: registro de las decisiones confirmadas` — repositorio en `data/`, `WriteBatch` con el perfil, reglas y sus pruebas, `USER_SUBCOLLECTIONS`.
7. Auditoría de qa-auditor y ciencia-coherencia; correcciones en commits `SPEC-328: …`.

**Diseño sugerido:**
- Subcolección `users/{uid}/health_decisions/{id automático}`. Campos: `type` (`removed` | `added`), `conditions` (lista), `origin` (`step0_checkbox` | `step0_none` | `diagnosticos_checkbox` | `diagnosticos_none`), `noticeVariant` (`D1`…`D4`), `noticeVersion` (entero, empieza en 1), `capShown`, `capBefore`, `capAfter`, `healthDisclaimerVersion`, `decidedAt` (Timestamp), `tzOffsetMinutes`, `recordedAt` (`serverTimestamp`), `source` (`ios`).
- Regla: bloque propio con `allow create` (dueño, `keys().hasOnly([...])`, `conditions.hasOnly([...7 textos])`, `capShown/capBefore/capAfter in [...ladder]`, `origin in [...]`, `recordedAt == request.time`), sin `update` ni `delete`; excluir `health_decisions` de create/update **y** delete en la regla general (`firestore.rules:236-245`), igual que `badges`.
- La operación: `saveProfile` pasa a aceptar las decisiones y hace `batch.set(perfil, merge)` + `batch.set(registro)` por cada una. Sin decisiones, el mismo `set` de hoy.
- Las decisiones pendientes son una lista en el estado de `_OnboardingScreenState`; al guardar se filtran las vigentes (la condición sigue quitada, o marcada en el caso de la supervisión) y se calculan `capBefore`/`capAfter` con el modelo final.
- Los textos D1–D6 en constantes con `noticeVersion`, como `kNingunaConservaPaso0` de SPEC-327.
