# SPEC-314 — Perfil › Avisos no abre

Estado: APROBADA (28-nov-2026) por Carlos · Prioridad: ALTA (hotfix) · Versión: Elena 1.0.1, build 92

Rama: `fix/apple-1-4-1-fuentes` (HEAD 664200e, `pubspec.yaml` en 1.0.1+91). La rama estaba congelada; Carlos autorizó que este arreglo vaya aquí por ser grave. Relacionadas: SPEC-309 (legibilidad 55+), SPEC-310 (1.0.2, rama `spec-310-coherencia-grasa`), SPEC-313 (primer ayuno, rama `spec-313-primer-ayuno`, su pregunta P21 apunta a este fallo), SPEC-305 (guía 1.4.1, motivo de la revisión en curso).

## Decisiones de Carlos (28-nov)
1. El fallo es grave: el arreglo va en `fix/apple-1-4-1-fuentes` y sale como build **1.0.1+92**.
2. Carlos decide si retira el build 90 de la revisión de Apple (ver "Publicación").

Todo lo demás de esta SPEC es propuesta y queda sujeto a su aprobación. Lo que Carlos no ha dicho va en "Preguntas abiertas".

## Problema (verificado en el código de 664200e)

**Qué ve la persona.** Perfil › AJUSTES › "Avisos · Máx. 3 al día" (segunda fila del grupo, `lib/src/features/auth/presentation/profile_screen.dart:144-149`) abre `/profile/notificaciones` (`lib/src/router/app_router.dart:330-334`). La pantalla muestra un instante la barra "Notificaciones" con un indicador de carga. Cuando terminan de cargar las preferencias, toda la pantalla se vuelve gris, sin barra superior ni botón para volver.

**Causa.**
- `build()` (`notification_settings_screen.dart:107-151`), con `_loading == false`, arma la lista con `for (final kind in NotificationPolicy.priority) _switchRow(kind)` (`:143-144`).
- `_switchRow` hace `_copy[kind]!` (`:163`).
- `NotificationPolicy.priority` (`lib/src/core/services/notification_policy.dart:81-90`) empieza por `cicloCierre`, `cicloRescate` y `cicloVentana`. En cambio, `_copy` (`notification_settings_screen.dart:29-55`) solo tiene `manana`, `comidas`, `sueno`, `ayuno` y `agua`.
- El primer elemento ya lanza "Null check operator used on a null value".
- Lo reproduce la sesión principal: una prueba de widget que monta `NotificationSettingsScreen` con SharedPreferences vacío.
- **Le pasa a todas las personas, sin importar su configuración.** La lista recorre `priority`, no los tipos activos, así que cada apertura falla.
- Origen: commit b42a30f (2026-11-04), "feat(notificaciones): 3 avisos del día metabólico por defecto". Agregó los 3 tipos del ciclo a la política, pero no a la pantalla. Esta pantalla no tiene ninguna prueba.

**¿Se cierra la app? No.**
- La excepción ocurre en el `build()` del `State` que devuelve el `Scaffold`. Flutter cambia ese subárbol completo, barra superior incluida, por el `ErrorWidget`. El repo no define `ErrorWidget.builder` (búsqueda en `lib/`). En release ese widget se ve como una pantalla gris.
- El resto de la app sigue viva.
- `FlutterError.onError` lo registra en Crashlytics como **fatal** (`lib/src/core/services/crashlytics_service.dart:39-48`, `recordFlutterFatalError`). Cada apertura cuenta como un "crash" en la consola aunque la app no se cierre.

**¿Se puede salir? Sí, deslizando desde el borde izquierdo (iOS).** Evidencia en el código:
- La ruta es un `GoRoute` con `builder` (`app_router.dart:330-334`) dentro de `MaterialApp.router` (`lib/src/app.dart:264-279`). go_router la muestra como página Material.
- El tema no define `pageTransitionsTheme`: la búsqueda en `lib/` no da resultados y `AppTheme.dark` no lo fija. En iOS, el tema por defecto de Flutter usa `CupertinoPageTransitionsBuilder`, que incluye el gesto de volver deslizando desde el borde.
- No hay `ShellRoute` en `lib/`. La pantalla se abre con `context.push` sobre Perfil, así que no es la primera ruta. Tampoco tiene `PopScope` ni es `fullscreenDialog`, de modo que el gesto está habilitado.
- El detector del gesto vive en la transición de la ruta, por encima del contenido. Sigue activo aunque el contenido sea el `ErrorWidget`.
- Lo que se pierde es el botón atrás de la barra, porque la barra es parte del `Scaffold` que falló.
- Pendiente de confirmar en el simulador o en el iPhone (P1). Una persona de 55+ que no conoce el gesto se queda en la pantalla gris y probablemente cierre la app a la fuerza.

**¿Lo vería el revisor de Apple? Sí, con probabilidad alta.**
- La fila está segunda en AJUSTES, con un nombre que invita a tocarla ("Avisos").
- La revisión en curso del build 90 responde a un rechazo por la guía **1.4.1**. Para comprobarlo, el revisor tiene que ir a Perfil › "Fuentes científicas", que está **en el mismo grupo, dos filas más abajo** (`profile_screen.dart:157-162`). Pasa por encima de "Avisos" sí o sí.
- La app pide permiso de notificaciones, así que revisar sus ajustes es un recorrido habitual.
- Una pantalla gris sin salida visible es un motivo directo de rechazo por la guía **2.1 (App Completeness)**: errores evidentes, contenido que no carga.

**Impacto para las personas.**
- Desde que salió b42a30f, nadie puede ver ni cambiar sus avisos dentro de la app.
- Siguen recibiendo los 3 del día metabólico por defecto (`defaultEnabled`, `notification_policy.dart:92-96`).
- La única forma de dejar de recibirlos es apagar todas las notificaciones de Elena en Ajustes del iPhone.
- Qué builds publicados lo tienen: P2.

## Propósito
Que Perfil › Avisos vuelva a abrir para todas las personas, con un interruptor claro para cada uno de los 8 tipos de aviso, y que esta pantalla no pueda volver a quedar en gris porque falte el texto de un tipo. Es un hotfix: el cambio más pequeño que lo logra, para que el build 92 pase la revisión de Apple sin riesgos nuevos.

## Historia
- Como persona que usa Elena, quiero abrir Perfil › Avisos y elegir qué avisos recibo, para no depender de apagar todas las notificaciones en el iPhone.

## Alcance
1. **Textos para los 3 tipos del día metabólico** en la pantalla. Cada uno con ícono, título y subtítulo, en el mismo formato que los otros 5 (ver "Textos propuestos").
2. **Defensa mínima:** si algún tipo de `NotificationPolicy.priority` no tiene texto, su fila **se omite** y la pantalla abre igual, sin lanzar nada. Una prueba garantiza que hoy todos los tipos de `priority` tienen texto, para que la omisión nunca llegue a la tienda sin que nadie lo note.
3. Las pruebas de "Pruebas requeridas".

### Por qué esta defensa y no otra
- **Elegida: omitir la fila + prueba sobre `priority`.** Es el cambio más chico. El fallo en tiempo de ejecución deja de existir. La prueba en `flutter test`, obligatoria antes de cada build (regla 7 de `CLAUDE.md`), atrapa el olvido antes de compilar. Además no choca con SPEC-313, que agregará `NotificationKind.primerAyuno` al enum **fuera** de `priority` y **sin** interruptor en esta pantalla (SPEC-313, CA-18.5).
- **Descartada: un `switch` exhaustivo sobre `NotificationKind`.** El compilador obligaría a dar texto a todo tipo del enum. Pero `primerAyuno` (SPEC-313) no debe tener fila. El `switch` obligaría a inventarle un texto o un caso vacío, y la rama de SPEC-313 dejaría de compilar al fusionar este arreglo hasta tocar esta pantalla, que SPEC-313 declara sin cambios.
- **Descartada: un mapa con prueba sobre `NotificationKind.values`.** Mismo problema con `primerAyuno`.
- **Descartada: solo la prueba, sin omitir.** Si alguien compila sin correr las pruebas, vuelve la pantalla gris.

## Textos propuestos
Mismo estilo que las filas actuales: título corto que coincide con el aviso que llega, y subtítulo que dice cuándo llega. Español neutro, sin voseo, sin términos clínicos. Describen con exactitud lo que hacen los avisos según `lib/src/core/services/metabolic_day_reminders.dart:1-16, 37-116` y `lib/src/core/services/notification_scheduler.dart:306-356`.

| Tipo (ID) | Ícono (propuesta) | Título | Subtítulo | Qué hace el aviso (para comprobar) |
|---|---|---|---|---|
| `cicloVentana` (310) | `Icons.lock_open_rounded` | Tu ventana de comida abrió | Cuando cumples tus horas de ayuno | Suena al cumplirse la meta de horas del protocolo, si hay un ayuno en curso. Aviso: "🍽️ Tu ventana abrió · Cumpliste tu ayuno de N h…". |
| `cicloCierre` (311) | `Icons.check_circle_outline_rounded` | Cierra tu día metabólico | Si tu ventana de comida terminó y no has iniciado el ayuno | Suena 30 min después del fin estimado de la ventana de comida. Si la persona inicia el ayuno antes, se reprograma. Aviso: "🌙 Cierra tu día metabólico". |
| `cicloRescate` (312) | `Icons.history_rounded` | Tu día de ayer sigue abierto | A la mañana siguiente, si tu día quedó sin cerrar | Suena 30 min después de la hora de despertar, al menos 4 h después del aviso de cierre y nunca más de 36 h después. Aviso: "Tu día de ayer sigue abierto". |

Notas:
- El título de `cicloVentana` agrega "de comida" al del aviso ("Tu ventana abrió") para que se entienda en la lista sin contexto. Los otros dos son idénticos al aviso, sin emoji.
- Estos textos no afirman nada de salud: solo dicen cuándo llega un aviso. No requieren revisión de ciencia-coherencia.
- Los íconos no repiten los de las otras filas: `restaurant_outlined` ya es de "comidas" y `nightlight_outlined` de "sueño".

## Criterios de aceptación
**CA-1. Abre con preferencias vacías.** Con SharedPreferences vacío (instalación nueva):
- Abrir la pantalla no produce ninguna excepción.
- Se ven la barra "Notificaciones" con su botón atrás, el texto de introducción, **8 filas** con interruptor y la fila "Límite diario de avisos" con "3 por día".
- Orden de las filas: "Cierra tu día metabólico", "Tu día de ayer sigue abierto", "Tu ventana de comida abrió", "Resumen de la mañana", "Cierre de la ventana de comida", "Buenas noches", "Ayuno de 16 horas" y "Recordatorio de agua" (el de `priority`, P3).
- Activados: solo los 3 primeros.

**CA-2. Abre con los 8 tipos activos.** Con preferencias v2 guardadas que tienen los 8 tipos activos y límite 3 (estado que la pantalla no permite crear, pero que puede existir en el teléfono):
- Abre sin excepción.
- Muestra las 8 filas con el interruptor activado y "3 por día".

**CA-3. Textos exactos.** Las 3 filas del ciclo muestran el título y el subtítulo de "Textos propuestos", carácter por carácter. Las otras 5 filas no cambian.

**CA-4. Todo tipo de `priority` tiene texto.** Para cada `NotificationKind` de `NotificationPolicy.priority`, la pantalla tiene título y subtítulo no vacíos. Si mañana se agrega un tipo a `priority` sin texto, esta prueba falla.

**CA-5. Sin texto, la fila se omite y la pantalla abre.** Si un tipo de la lista no tiene texto, la pantalla abre sin excepción y muestra las demás filas en el mismo orden, sin esa. *(Ajuste de Carlos, 28-nov)* Cada omisión registra en Crashlytics un error no fatal cuyo único dato es el nombre del tipo de aviso; no se envía nada de la persona.

**CA-6. Apagar un aviso del ciclo.** Con los valores por defecto, al apagar "Tu día de ayer sigue abierto":
- Se llama una sola vez a `applyPolicy(enabled: {cicloVentana, cicloCierre}, maxPerDay: 3)`.
- El interruptor queda apagado.
- `NotificationPolicy.allows(312)` es falso.

**CA-7. Volver a encenderlo.** Después de CA-6, al encender "Tu día de ayer sigue abierto" se llama una vez a `applyPolicy(enabled: {cicloVentana, cicloCierre, cicloRescate}, maxPerDay: 3)` y `allows(312)` vuelve a ser verdadero.

**CA-8. Límite alcanzado.** Con los 3 del ciclo activos y límite 3, al encender "Resumen de la mañana":
- Aparece "Tu límite es de 3 avisos al día. Apaga otro primero." (texto actual, sin cambio).
- El interruptor sigue apagado.
- **No** se llama a `applyPolicy`.

**CA-9. Bajar el límite.** Con los valores por defecto, al elegir "1 por día" queda activo solo "Cierra tu día metabólico" (el de mayor prioridad) y se llama a `applyPolicy(enabled: {cicloCierre}, maxPerDay: 1)`. Es el comportamiento actual de `_setMax`, ahora visible.

**CA-10. Salir.** El botón atrás de la barra vuelve a Perfil.

**CA-11. Texto grande.** Con el tamaño de texto del sistema al doble (escalador 2,0), las 3 filas nuevas se leen completas, en varias líneas si hace falta, sin desbordes ni cortes (P4).

**CA-12. Sin cambios fuera de la pantalla.** `NotificationPolicy` (tipos, IDs, `priority`, `defaultEnabled`, tope, migración v1→v2), el programador de avisos y el texto de los avisos que llegan al teléfono quedan idénticos a 664200e.

## Casos borde
- **Preferencias v1** (alguien que actualiza desde un build anterior al 74): `load()` las descarta y aplica los valores por defecto (`notification_policy.dart:161-169`). La pantalla abre como en CA-1. No se cambia la migración.
- **Preferencias ilegibles:** `load()` atrapa el error y deja los valores por defecto (`:181-183`). La pantalla abre como en CA-1.
- **Nombres de tipo desconocidos en las preferencias** (p. ej. guardados por un build más nuevo que luego se reinstala más viejo): `load()` los ignora (`:172-176`). La pantalla abre.
- **Cambio de cuenta:** la configuración de avisos es del teléfono, no de la cuenta. Vive en SharedPreferences y en estado estático de `NotificationPolicy`. La cuenta B ve lo que dejó la cuenta A. Es el comportamiento actual y no cambia aquí (fuera de alcance).
- **Sin sesión:** `applyPolicy` guarda y solo purga (`notification_provider.dart:209-213`). La pantalla se abre desde Perfil, así que siempre hay sesión. Sin cambio.
- **Sin red:** la pantalla no usa red (SharedPreferences y avisos locales). Abre y guarda igual en modo avión.
- **Varios cambios seguidos o varios ciclos el mismo día:** cada cambio llama a `applyPolicy`, que reprograma forzado. `scheduleMetabolicDayReminders` cancela 310–312 antes de programar (`notification_scheduler.dart:314`), así que no hay avisos duplicados. Sin cambio.
- **Zona horaria:** los avisos se reprograman en hora local, como hoy. Esta SPEC no cambia horas.
- **Protocolo "Ninguno":** los 3 avisos del ciclo nunca suenan, porque el plan sale vacío (`metabolic_day_reminders.dart:81-83`), aunque su interruptor esté activo. Hoy pasa lo mismo. No se explica en la pantalla (fuera de alcance, P5).
- **16:8 con "Ayuno de 16 horas" y "Tu ventana de comida abrió" activos:** los dos suenan a las 16 h. Es así hoy. Con límite 3 y los 3 del ciclo activos, el de 16 h no se puede activar sin apagar otro.
- **Merge con SPEC-313:** `primerAyuno` estará en el enum pero no en `priority`. La pantalla no le muestra fila y las pruebas de CA-4 siguen en verde.

## Fuera de alcance
- Rediseño de la pantalla, cambio de orden de las filas (P3), agrupar los avisos por tema o explicar el día metabólico.
- **Texto de introducción gris de 13 pt (opacidad 0,65, `:132-140`) y subtítulos de 12 pt (opacidad 0,7, `:173-175, 184-186`).** Se anota como deuda de legibilidad para una continuación de SPEC-309. Motivos para no incluirlo:
  - Ya cumple el piso que fijó SPEC-309. `MinSizeTextScaler` lleva el render a 12,5 pt como mínimo (`lib/src/core/accessibility/min_size_text_scaler.dart:45`). SPEC-309 subió solo opacidades **menores** a 0,65.
  - El contraste calculado es de unos 8:1 (blanco al 65 % sobre #020617) y 9:1 (blanco al 70 % sobre #0C1422), por encima del 4,5:1 de WCAG AA.
  - Cambiarlo sería trivial, pero es otra intención. Agrega diferencias visuales a un build que debe pasar revisión con el mínimo de cambios.
  - Las 3 filas nuevas usan el mismo estilo que las existentes para no dejar la pantalla dispareja.
- Que el nombre de la fila en Perfil ("Avisos") y el título de la pantalla ("Notificaciones") coincidan.
- Configuración de avisos por cuenta.
- El comentario desactualizado "Cualquier ID que no sea uno de estos 5" (`notification_policy.dart:17`). No se toca `notification_policy.dart`, para no chocar con SPEC-313.
- `ErrorWidget.builder` propio para toda la app (una pantalla de error con botón para volver). Es una buena defensa general, pero toca toda la app (P6).
- Cambios en el texto de los avisos que llegan al teléfono, en sus horas o en la política.

## Restricciones
- **Legibilidad 55+:**
  - Las filas nuevas usan el estilo de las actuales: título de 14 pt, peso 600, blanco; subtítulo de 12 pt, que se ve a 12,5 pt con `MinSizeTextScaler`, con opacidad 0,7. Contraste de 4,5:1 o más.
  - Respetan el tamaño de texto del sistema (CA-11).
  - VoiceOver lee cada fila con su título, su subtítulo y el estado del interruptor (lo da `SwitchListTile`).
- **Coherencia con el sitio:** el sitio no tiene esta pantalla ni lee la configuración de avisos, que vive solo en el teléfono. No cambia ningún cálculo de salud. No hay campos nuevos en Firestore.
- **Datos de salud:** no se registra nada nuevo en logs ni analítica. *(Ajuste de Carlos, 28-nov)* La omisión de una fila (CA-5) se registra en Crashlytics como error **no fatal** con el nombre del tipo de aviso únicamente (p. ej. `NotificationKind.cicloCierre`), sin uid, correo, preferencias ni ningún dato de la persona.
- **Guía 1.4.1:** los textos nuevos no afirman nada de salud, así que no necesitan fuente en `ScientificSources`.
- **Dispositivo:** iPhone. Verificación manual en el simulador con el texto más grande y con VoiceOver.

## Pruebas requeridas
Todas nuevas, en `test/features/auth/presentation/notification_settings_screen_test.dart`. No van en `test/core/services/notification_policy_test.dart`, que SPEC-313 va a ampliar, para evitar conflictos al fusionar.
1. **Abre con preferencias vacías** (CA-1): `SharedPreferences.setMockInitialValues({})`, montar la pantalla con un `applyPolicy` falso, esperar la carga. Sin excepción (`tester.takeException()` nulo), 8 interruptores, 3 activos, textos y orden de CA-1.
2. **Abre con los 8 tipos activos** (CA-2): preferencias v2 con los 8 nombres y límite 3. Sin excepción y 8 interruptores activos.
3. **Todo tipo de `priority` tiene texto** (CA-4): recorre `NotificationPolicy.priority` y comprueba título y subtítulo no vacíos.
4. **Textos exactos** (CA-3): las 3 filas del ciclo con el texto de la tabla.
5. **Fila sin texto se omite** (CA-5): con una lista de tipos que incluye uno sin texto, la pantalla, o la función que decide las filas, devuelve las demás en orden y no lanza. *(Ajuste)* Con un registrador de errores falso inyectado, se comprueba que se llamó una sola vez por tipo omitido, como no fatal, y que el mensaje contiene solo el nombre del tipo (ni uid ni otros datos).
6. **Apagar y encender un tipo del ciclo llama a `applyPolicy`** (CA-6, CA-7): con un `NotificationSchedulerNotifier` falso en el override de `notificationSchedulerProvider`, comprobar los argumentos exactos y que se llama una sola vez por toque.
7. **Límite alcanzado** (CA-8): sale el mensaje y **no** se llama a `applyPolicy`.
8. **Bajar el límite** (CA-9): con "1 por día", argumentos exactos.
9. **Texto grande** (CA-11): la prueba 1 con escalador de texto 2,0, sin errores de desborde en las filas del ciclo.

## Protocolo de no regresión
No hay pruebas previas de esta pantalla y hoy no se puede caracterizar porque falla. Lo que ya funciona y se protege:
1. `test/core/services/notification_policy_test.dart` en verde **sin tocarlo**: defaults, tope de 3, límite elegido, agua, bloqueos, purga, migración v1 y guardado.
2. `test/core/services/metabolic_day_reminders_test.dart`, `notification_scheduler_smart_test.dart` y `notification_scheduler_hydration_test.dart` en verde sin tocarlos.
3. `notification_policy.dart`, `notification_scheduler.dart`, `notification_provider.dart` y `metabolic_day_reminders.dart` sin cambios. El diff de la SPEC solo toca `notification_settings_screen.dart` y la prueba nueva.
4. Las 5 filas existentes conservan ícono, título y subtítulo (prueba 1).
5. Ningún golden cambia.
6. Revisión manual en el simulador, con el build de release o profile: Perfil › Avisos abre, se apaga y enciende un aviso, se baja y sube el límite, se vuelve con el botón y con el gesto. Hoy, Perfil y Fuentes científicas siguen igual.
7. `dart format`, `flutter analyze` y `flutter test` en verde antes de cada commit.

## Archivos afectados
- `lib/src/features/auth/presentation/notification_settings_screen.dart`: 3 entradas nuevas en `_copy` (`:29-55`) y la omisión de la fila sin texto en lugar de `_copy[kind]!` (`:143-144, 163`).
- `test/features/auth/presentation/notification_settings_screen_test.dart` (nuevo).
- `pubspec.yaml`: solo el commit del script de publicación (1.0.1+92).
- No cambian: `notification_policy.dart`, `notification_scheduler.dart`, `notification_provider.dart`, `metabolic_day_reminders.dart`, `profile_screen.dart`, `app_router.dart`.

## Publicación
**Decidido por Carlos:** el arreglo va en `fix/apple-1-4-1-fuentes` como build **1.0.1+92**. Carlos decide si retira el 90 de la revisión.

**Numeración:**
- `pubspec.yaml` está en **1.0.1+91** (664200e).
- El 91 ya está compilado pero no se ha subido. **Tiene este fallo**, así que no debe subirse (P7).
- `scripts/release_ios.sh` suma 1 al build (`:145-151`) y luego hace commit del cambio (`:186-187`). Corrido desde esta rama, después de los commits de la SPEC, genera **1.0.1+92**.
- Esto reemplaza la regla de SPEC-310 de "el 91 solo se sube si Apple rechaza el 90": si hace falta un build de 1.0.1, es el 92.

**El build 90 en revisión:**
- Según la sesión principal, b42a30f es del 4-nov y el 90 es posterior, así que el 90 tiene el fallo. Confirmarlo antes de decidir (P2).
- Opciones para Carlos:
  - (a) Retirar el 90 y enviar el 92. La revisión empieza de nuevo.
  - (b) Dejar el 90. Si Apple lo aprueba, no publicarlo y enviar el 92. Si lo rechaza, responder con el 92.
- Valor por defecto en P8.

**Cómo llega el arreglo a la 1.0.2:**
1. Con el commit `chore(release): bump build number a 92` ya en `fix/apple-1-4-1-fuentes`, se fusiona esa rama con **merge, no rebase**, en:
   - `spec-310-coherencia-grasa`. Es el paso 8 del plan de SPEC-310, que ahora trae también SPEC-314 y el 92.
   - `spec-313-primer-ayuno`, para que SPEC-313 se audite con el arreglo dentro y el merge de 313 en 310 no traiga sorpresas.
2. Conflictos esperados:
   - En `pubspec.yaml`, en la rama de la 1.0.2: 1.0.2+91 contra 1.0.1+92.
   - En código, ninguno. Ni SPEC-310 ni SPEC-313 tocan `notification_settings_screen.dart`: en sus worktrees la pantalla es idéntica a la de 664200e (comprobado leyendo `_copy` en `elena_app-spec310` y `elena_app-spec313`). SPEC-313 la declara sin cambios.
   - La prueba nueva va en un archivo propio.
3. **La 1.0.2 queda en 1.0.2+93 o más** (P9).
   - El paso 9 de SPEC-310 ("`chore(release): versión 1.0.2+92`") y su nota de "el build 1.0.1+91 no se sube mientras el 90 esté en revisión" (`SPEC-310-coherencia-grasa-corporal.md:413-416, 504`) quedan desactualizados.
   - Hay que corregirlos en esa rama. Esta SPEC no escribe en ese worktree.
4. Después de cada merge: `dart format`, `flutter analyze` y `flutter test` en verde.

**Comprobación tras publicar:** en Crashlytics, el error "Null check operator used on a null value" en `notification_settings_screen.dart` no aparece en el build 92. Su conteo en builds anteriores sirve para medir cuántas personas lo vieron (P2).

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. ¿El gesto de volver funciona sobre la pantalla gris?** El código dice que sí (ver "Problema"), pero no se ha probado en el dispositivo. → Por defecto: se da por cierto. Se confirma en el simulador con el build 91 antes de corregir, y el resultado se anota en esta SPEC.
- **P2. ¿Qué builds publicados o en TestFlight tienen el fallo?** → Por defecto: todos los que contienen b42a30f. Se comprueba con `git merge-base --is-ancestor b42a30f <commit del build>` para el 90 y para el que está hoy en la App Store, y con Crashlytics.
- **P3. ¿Orden de las filas?** Hoy es el de `priority`: cierre, rescate, ventana. El orden del día sería ventana, cierre, rescate. → Por defecto: se deja el de `priority`. Así arriba queda lo que se conserva al bajar el límite (CA-9) y no se toca la política. Reordenar queda para otra SPEC.
- **P4. Texto grande en las filas existentes.** Si la prueba con escalador 2,0 muestra desbordes en filas que ya existían (por ejemplo, el desplegable del límite), ¿se arreglan aquí? → Por defecto: no. CA-11 se exige solo a las 3 filas nuevas y lo existente se anota como deuda de SPEC-309.
- **P5. ¿Explicar que los avisos del ciclo no suenan con protocolo "Ninguno"?** → Por defecto: no, queda fuera del hotfix.
- **P6. ¿`ErrorWidget.builder` propio en toda la app**, con un botón para volver, para que un fallo así nunca deje a la persona sin salida? → Por defecto: no en este hotfix. Se propone como SPEC aparte después de la 1.0.2.
- **P7. ¿El build 91 queda descartado?** → Por defecto: sí. Nunca se sube y su número queda sin usar en App Store Connect.
- **P8. ¿Retirar el 90 de revisión?** (decisión de Carlos) → Por defecto, si Carlos no dice otra cosa: retirarlo en cuanto el 92 esté procesado en App Store Connect y probado en TestFlight (Perfil › Avisos abre), y enviar el 92 en su lugar. Motivo: el revisor pasa junto a "Avisos" para revisar el arreglo de la guía 1.4.1.
- **P9. Número de la 1.0.2.** → Por defecto: al fusionar, el conflicto de `pubspec.yaml` se resuelve como **1.0.2+92**, y `release_ios.sh` genera **1.0.2+93**. App Store Connect permitiría repetir el 92 en otra versión, pero una sola secuencia creciente evita que "build 92" sea ambiguo en Crashlytics, en el pie de Perfil (`BuildInfo`) y en las conversaciones. El paso 9 de SPEC-310 se ajusta a esto.
- **P10. ¿La SPEC se versiona en la misma rama antes del código?** → Por defecto: sí, `SPEC-314: SPEC aprobada` como primer commit, solo con este documento.

---

## Plan técnico (orientativo, no es requisito)

**Orden de commits** (en `fix/apple-1-4-1-fuentes`; cada uno con `dart format`, `flutter analyze` y `flutter test` en verde; mensajes en español):
1. `SPEC-314: SPEC aprobada`. Solo este archivo, con estado APROBADA (P10).
2. `SPEC-314: textos de los avisos del día metabólico en Perfil › Avisos`. Las 3 entradas de `_copy` y las pruebas 1–4 y 6–9. Se escriben primero las pruebas y se comprueba que la 1 falla con "Null check operator" antes de agregar los textos. El commit va en verde.
3. `SPEC-314: la fila de un aviso sin texto se omite en vez de romper la pantalla`. La defensa y la prueba 5.
4. Auditoría de qa-auditor sobre los commits 2 y 3. Si hay correcciones, van en commits `SPEC-314: …`.
5. `./scripts/release_ios.sh`, que deja el commit `chore(release): bump build number a 92`.
6. Merges (no rebase) de `fix/apple-1-4-1-fuentes` en `spec-310-coherencia-grasa` y en `spec-313-primer-ayuno` (ver "Publicación").

**Diseño sugerido:**
- Defensa: una función estática y pura del estado, p. ej. `@visibleForTesting static List<NotificationKind> visibleKinds(List<NotificationKind> order, Map<NotificationKind, Object> copy) => order.where(copy.containsKey).toList();`. `build()` recorre `visibleKinds(NotificationPolicy.priority, _copy)` y `_switchRow` recibe la tupla ya resuelta, sin `!`. La prueba 5 llama a la función con un mapa al que le falta un tipo. Para la prueba 4 basta exponer `_copy` con `@visibleForTesting` (o un getter) y recorrer `priority`.
- Doble de `applyPolicy`: subclase de `NotificationSchedulerNotifier` que registra los argumentos y no llama al original, inyectada con `notificationSchedulerProvider.overrideWith(...)`. `NotificationPolicy` es estático: cada prueba fija `SharedPreferences.setMockInitialValues` y espera a `load()` (`pumpAndSettle`). Con preferencias vacías, `load()` aplica la versión 2 y los valores por defecto, así que las pruebas no dependen del orden. Para CA-6/CA-7, que comprueban `allows(312)`, el doble llama a `NotificationPolicy.save` o la prueba lo comprueba sobre los argumentos. Lo decide quien implemente.
- Tamaño de la superficie de prueba: alto suficiente para que el `ListView` construya las 10 filas (p. ej. 390 × 1400), o `scrollUntilVisible`.


## Decisiones de aprobación (28-nov)
- Aprobada con los valores por defecto de P1–P10.
- Ajuste: la fila omitida registra un error no fatal en Crashlytics con el nombre del tipo de aviso únicamente (Restricciones, CA-5, prueba 5).
- Orden: commit de la SPEC (P10) → implementación → qa-auditor. Antes del bloque para compilar se confirman P1 (gesto de volver) y P2 (builds afectados, incluido el de la App Store).
- Publicación: se compila 1.0.1+92; Carlos lo prueba en TestFlight abriendo Perfil › Avisos y, si funciona, retira el 90 y envía el 92. El 91 se descarta. Después, merge (no rebase) de `fix/apple-1-4-1-fuentes` en `spec-310-coherencia-grasa` y `spec-313-primer-ayuno`; la 1.0.2 sale como 93.
