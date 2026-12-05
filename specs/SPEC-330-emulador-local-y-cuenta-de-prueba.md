# SPEC-330 — Modo emulador local y cuenta de prueba: usar la app en el simulador sin tocar producción

Estado: APROBADA por Carlos el 3-dic-2026 (P1–P3 por defecto: excepción al congelamiento en fix/apple-1-4-1-fuentes, código inactivo en Release, perfil extra diabetes@elena.test) · Prioridad: MEDIA (herramienta de desarrollo; no cambia nada de lo que ve el usuario de la App Store) · Versión: ninguna propia (ver P2) · Congelamiento hasta la 1.0.2: **requiere excepción explícita de Carlos** (ver P1) · Revisión de ciencia-coherencia: no aplica (no hay textos ni cálculos de salud; los datos de la semilla son ficticios)

Rama: `fix/apple-1-4-1-fuentes` (HEAD c38ed82, `pubspec.yaml` en 1.0.1+95). Relacionadas: SPEC-308 (cambio de cuenta), SPEC-207/250 (eliminar cuenta), SPEC-325/327/328 (cribado de diabetes medicada; candidatas a perfil extra, P3), SPEC-196/197 (cobro en debug), regla 5 de `CLAUDE.md`.

Líneas citadas: `fix/apple-1-4-1-fuentes` en c38ed82.

## Decisiones de Carlos (3-dic-2026)
1. Quiere una cuenta de prueba para usar la app en el simulador **sin tocar producción**.
2. Se aplica la regla 5 de `CLAUDE.md`: "Nunca uses credenciales de producción de Firebase ni datos reales de usuarios en pruebas."
3. El modo local solo existe en Debug y solo con una bandera explícita; en Release y Profile es imposible activarlo y el build de App Store queda igual.
4. Los emuladores usan un projectId de demo (`demo-elena`) para que nunca toquen el proyecto real.
5. Un script arranca los emuladores con datos persistentes y siembra una cuenta de prueba con perfil completo y otra "nueva" sin onboarding, con datos ficticios. Las credenciales nunca van al chat ni a la memoria de agentes.
6. La app muestra de forma visible que está en modo emulador, con el tamaño y contraste de la regla 4.

Todo lo demás de esta SPEC es propuesta. Lo que Carlos no ha dicho va en "Preguntas abiertas", con su valor por defecto.

## Problema (verificado en el código)

**Hoy toda ejecución de la app, incluida la de debug en el simulador, usa producción.** `Firebase.initializeApp` recibe siempre `DefaultFirebaseOptions.currentPlatform` (`lib/main.dart:91-93`), que apunta a `elena-app-2026-v1` (`firebase.json:26, 34`). No hay ninguna llamada a `useAuthEmulator` ni a `useFirestoreEmulator` en `lib/` (búsqueda: 0 resultados). Probar en el simulador obliga a crear cuentas reales en Auth y documentos reales en `users/{uid}`, lo que incumple la regla 5.

**`firebase.json` solo declara el emulador de Firestore (puerto 8080) y la interfaz** (`firebase.json:48-55`). No hay emulador de Auth ni de Functions. `.firebaserc` no tiene proyectos (`.firebaserc:2`), así que hoy `firebase deploy` ya exige `--project`.

### Servicios revisados y cómo se comportan en modo local

| # | Servicio | Dónde | Qué pasa en modo local | Decisión |
|---|---|---|---|---|
| S1 | Firebase Auth | `main.dart:91`; repositorio en `firebase_auth_repository.dart` | Sin cambio iría a producción | **Entra**: emulador de Auth |
| S2 | Firestore (33 archivos usan `FirebaseFirestore.instance` directo) | `main.dart:101-110` fija `persistenceEnabled` y caché de 100 MB | Sin cambio iría a producción. El setter de `settings` de `cloud_firestore` 6.1.1 mezcla con `copyWith` (`firestore.dart:274-286`), así que el host del emulador no se pierde al fijar la persistencia | **Entra**: emulador de Firestore. Las reglas reales (`firestore.rules`) se cargan en el emulador |
| S3 | Caché local de Firestore | `main.dart:102-109` | La caché y las escrituras pendientes se guardan por proyecto. Si el modo local usara el mismo projectId que producción, una escritura hecha sin red en modo local podría subirse a producción al volver al modo normal | **Entra**: el cliente usa `demo-elena` en modo local (CA-5) |
| S4 | Cloud Functions | La app **no llama ninguna callable** (no está el paquete `cloud_functions`, `pubspec.yaml:24-30`; `billing_providers.dart:140`). Los disparadores viven en `functions/src/index.ts`: `onUserCreated` (claim `trialExpiresAt`, `:266`), `onUserDeleted` (borrado en cascada, `:297`), `onNudgeCreated` (Retos, oculto, `:408`) y `migrateFastingHistory` (HTTP de una sola vez, `:185`) | Sin emulador de Functions: no se fija el claim de prueba (la app ya cae al cálculo local, `billing_providers.dart:131-146`) y al eliminar la cuenta no corre la limpieza del servidor (la app borra en el cliente, `profile_controller.dart:278-309`) | **Propuesta: no se emula Functions.** La semilla fija el claim `trialExpiresAt` directamente. Ver "Fuera de alcance" |
| S5 | App Check | `main.dart:224` | Ya se omite en todo build que no es Release | No aplica (sin cambio) |
| S6 | Crashlytics | `crashlytics_service.dart:36, 73, 95` | Ya no envía nada fuera de Release | No aplica (sin cambio; se protege en CA-12) |
| S7 | Analytics | `analytics_service.dart:41` | Ya desactiva la recolección fuera de Release | No aplica (sin cambio; se protege en CA-12) |
| S8 | Push (FCM) | `main.dart:139` | Solo con `kRetosEnabled`, que es `false` (`feature_flags.dart:53`) | No aplica |
| S9 | Cobro (RevenueCat) | `main.dart:268-334` | En debug sin claves usa `FakeBillingService`. Si alguien pasa `RC_IOS_KEY` junto con la bandera, RevenueCat (sandbox real) recibiría el uid del emulador | **Entra**: en modo local se ignoran las claves y se usa siempre el cobro simulado (CA-11) |
| S10 | Ingreso con Google y Apple | `firebase_auth_repository.dart:238, 264, 321`; `apple_auth_service.dart:79` | Traerían la identidad real de Carlos (correo y nombre reales) al emulador | **Entra**: en modo local los botones no llaman al proveedor y explican que se use la cuenta de prueba (CA-10) |
| S11 | Enlace mágico, restablecer clave, cambio de correo | `firebase_auth_repository.dart:121-133` (la URL usa el dominio real `authDomain`); `account_email_service.dart:44` | El emulador no envía correos: los enlaces solo aparecen en su registro y su interfaz. El enlace mágico apunta al dominio real y no abre la app | Fuera de alcance: se entra con correo y clave |
| S12 | HealthKit | Solo lectura (`Info.plist:52-53`; no hay escrituras en `lib/`) | En el simulador la app Salud está vacía o con datos que Carlos cargue a mano. En un iPhone físico leería datos reales | **Entra**: el modo local solo arranca en el simulador (CA-3) |
| S13 | Avisos locales | `NotificationService` | Locales del simulador; no salen del equipo | No aplica |
| S14 | Transporte (ATS) | `Info.plist:45-49` (`NSAllowsArbitraryLoads` = false) | `localhost` es un dominio sin calificar y está exento de ATS; Firestore usa gRPC propio | No se espera cambio en `Info.plist`. Si hiciera falta, solo en la configuración Debug (R5) |
| S15 | Pruebas de reglas | `scripts/validar.sh:83-132` → `firestore-tests/package.json:8` (`emulators:exec --project elena-app-2026-v1 --only firestore`, puerto 8080) | Usan el mismo puerto 8080. Si los emuladores de esta SPEC están encendidos, `validar.sh --reglas` no arranca | **Entra** como caso borde y mensaje del script (CA-17). Cambiar su projectId queda fuera (H2) |
| S16 | Scripts de administración existentes | `functions/scripts/seed_demo_reviewer.js:40-43` usa `GOOGLE_APPLICATION_CREDENTIALS` con la clave de administración de **producción** | Un script nuevo que use `firebase-admin` con esa variable en el entorno podría escribir en producción si falta la variable del emulador | **Entra**: la siembra no usa credenciales ni `firebase-admin` (CA-15, R2) |

## Propósito
Que Carlos (y cualquier agente) pueda abrir la app en el simulador, entrar con una cuenta de prueba y recorrer todas las pantallas con datos ficticios, sin crear ni leer nada en el proyecto real, y sin ninguna posibilidad de que ese modo llegue a un build de App Store.

## Historias
- Como Carlos, quiero arrancar los emuladores con un comando y entrar a la app con una cuenta de prueba ya lista, para revisar Hoy, Análisis y Perfil sin usar mi cuenta real ni crear cuentas basura en producción.
- Como Carlos, quiero una cuenta "nueva" que entre directo al onboarding, para probar el onboarding completo cuantas veces quiera.
- Como Carlos, quiero ver en todo momento que estoy en modo de prueba, para no confundir lo que hago con datos reales.

## Alcance
1. **Decisión del modo** en un solo lugar: el modo local está activo solo si el build es Debug **y** se pasó `--dart-define=USE_EMULATORS=true` **y** la app corre en el simulador de iOS.
2. **Conexión** en modo local: Auth a `localhost:9099` y Firestore a `localhost:8080`, con projectId `demo-elena`, antes de cualquier uso de Auth o Firestore. Nunca se cae a producción si los emuladores no responden.
3. **Ajustes del modo local**: cobro siempre simulado (S9); Google y Apple deshabilitados con mensaje (S10); al cambiar de modo en el mismo simulador, la app arranca sin sesión (casos borde).
4. **Franja "Modo de prueba"** visible en todas las pantallas.
5. **`firebase.json`**: se agrega el emulador de Auth (9099) y se fija el puerto de la interfaz (4000). Sin emulador de Functions (S4). No se activa `singleProjectMode`: las pruebas de reglas arrancan con `--project elena-app-2026-v1` y conectan con `elena-app-2026-v1-test` (`firestore-tests/package.json:8`; `rules.test.mjs:32`), y ese modo podría hacerlas fallar. `.firebaserc` no cambia.
6. **Script `scripts/emuladores.sh`**: comprueba requisitos, arranca Auth y Firestore con `--project demo-elena`, importa y exporta los datos en `.emuladores/datos/` (ignorada por git) y siembra las cuentas si no existen. Opción `--reiniciar` para borrar los datos locales y sembrar de nuevo.
7. **Semilla** con dos cuentas (tres si P3 = sí), datos ficticios en archivos JSON versionados, validados por una prueba de Dart contra el modelo de la app.
8. **Credenciales**: el script genera la clave la primera vez y la guarda en `scripts/emuladores/cuenta_prueba.local` (ignorado por git). Se versiona `scripts/emuladores/cuenta_prueba.example` con el formato y los correos, sin clave.
9. **Comprobación del .ipa**: un paso de `docs/RELEASE_CHECKLIST.md` §4 (y, si se aprueba el plan, de `release_ios.sh`) que falla si el binario de Release contiene rastros del modo local.
10. **Guía corta** `docs/EMULADORES.md` con los comandos de "Comandos para Carlos".

## Criterios de aceptación

**Decisión del modo (imposible fuera de Debug)**
- **CA-1.** La función que decide el modo devuelve "activo" solo con Debug = sí, bandera = `true` y simulador = sí. Las otras 7 combinaciones devuelven "inactivo". Con la bandera ausente o con cualquier valor distinto de `true` (p. ej. `1`, `TRUE`, `si`), "inactivo".
- **CA-2.** En Release y en Profile el modo es una constante de compilación falsa: compilar `flutter build ipa --release --dart-define=USE_EMULATORS=true` produce un binario en el que el modo está inactivo (CA-14).
- **CA-3.** Si se pasa la bandera en Debug en un iPhone físico, la app no se conecta a nada: muestra la pantalla de error de arranque (`BootstrapErrorApp`) con el texto "El modo de prueba solo funciona en el simulador. Quita USE_EMULATORS para usar este iPhone." y no llama a `Firebase.initializeApp`.

**Conexión**
- **CA-4.** En modo local, la primera llamada a Auth y la primera a Firestore ya van a `localhost:9099` y `localhost:8080`. Una prueba de arranque comprueba que la configuración del emulador ocurre antes de `runApp` y antes de cualquier lectura.
- **CA-5.** En modo local, `Firebase.app().options.projectId` es `demo-elena`. Si la plataforma no permite cambiarlo, la implementación se detiene y se consulta a Carlos (R4); no se sigue con el projectId real.
- **CA-6.** Con la bandera y los emuladores apagados, la app arranca, muestra la franja y los errores de conexión que ya existen (sin red), y **no** hay ninguna petición a `*.googleapis.com` de Auth ni de Firestore. Se verifica con los emuladores apagados y la red del Mac desconectada: el comportamiento es el mismo.
- **CA-7.** Sin la bandera (o en Release), el arranque es idéntico al de hoy: mismas llamadas en el mismo orden (`main.dart:83-180`) y mismo projectId `elena-app-2026-v1`.

**Franja visible**
- **CA-8.** En modo local, todas las rutas del router (incluidos inicio de sesión, onboarding y paywall) muestran arriba, fija y sin opción de cerrarla, la franja "Modo de prueba · datos locales". Texto de 16 pt en negrita, negro sobre ámbar (contraste de 4,5:1 o más), sin opacidad ni gris. Con el texto más grande del sistema se lee completo (puede ocupar dos líneas) y no tapa el contenido: la pantalla se desplaza hacia abajo. VoiceOver la lee como "Modo de prueba. Los datos son locales, no de tu cuenta real."
- **CA-9.** Sin modo local, la franja no existe en el árbol de widgets (la prueba de todas las pantallas de SPEC-316 no la encuentra).

**Ajustes del modo local**
- **CA-10.** En modo local, tocar "Continuar con Google" o "Continuar con Apple" no abre el proveedor y muestra "En modo de prueba entra con la cuenta de prueba (correo y clave)." Sin modo local, los botones funcionan como hoy.
- **CA-11.** En modo local, aunque se pase `RC_IOS_KEY`, el servicio de cobro es `FakeBillingService` y no se inicializa RevenueCat.
- **CA-12.** En modo local, Crashlytics y Analytics siguen con la recolección desactivada (como en todo Debug hoy) y App Check no se activa.

**Release y .ipa**
- **CA-13.** `scripts/release_ios.sh` no pasa `USE_EMULATORS` (hoy solo pasa `APP_VERSION` y `BUILD_NUMBER`, `release_ios.sh:157-159`) y no cambia salvo por el paso de CA-14.
- **CA-14.** Sobre el `.ipa` de Release (con y sin `--dart-define=USE_EMULATORS=true`), buscar en `Payload/Runner.app/Frameworks/App.framework/App` las cadenas `demo-elena`, `Modo de prueba` y `9099` da 0 resultados. El paso falla el build si encuentra alguna.

**firebase.json y CLI**
- **CA-15.** `firebase.json` declara `auth` en 9099, mantiene `firestore` en 8080 y la interfaz (puerto 4000), y no activa `singleProjectMode`. `hosting`, `functions`, `flutter` y `firestore` (reglas e índices) no cambian. `./scripts/validar.sh --reglas` da el mismo número de casos y de fallos que antes del cambio. `.firebaserc` no cambia. `firebase deploy --only firestore:rules --project elena-app-2026-v1 --dry-run` da el mismo resultado que antes.

**Script y semilla**
- **CA-16.** `./scripts/emuladores.sh` en un equipo sin datos previos: comprueba Java 21 o más y `firebase` (mismo criterio que `validar.sh:100-111`), arranca solo Auth y Firestore con `--project demo-elena`, siembra las cuentas y muestra la URL de la interfaz y la ruta de `cuenta_prueba.local` (no la clave). Al cerrarlo con Ctrl+C exporta los datos a `.emuladores/datos/`. La segunda vez importa esos datos y no vuelve a sembrar ni cambia la clave.
- **CA-17.** Si el puerto 8080, 9099 o 4000 está ocupado, el script se detiene antes de arrancar con un mensaje que nombra el puerto y, para el 8080, dice que puede ser `validar.sh --reglas` o una sesión anterior.
- **CA-18.** La siembra solo habla con `http://localhost:9099` y `http://localhost:8080` y con el projectId `demo-elena`, escritos en el propio código. Si el emulador no responde, termina con código distinto de 0 sin escribir nada. No lee `GOOGLE_APPLICATION_CREDENTIALS` ni ninguna clave de servicio, y no usa `firebase-admin`.
- **CA-19.** Cuenta **completa**: correo `completa@elena.test`, onboarding terminado (al entrar va directo a Hoy, sin onboarding ni tour de bienvenida), perfil que pasa `UserProfileValidator.isCompleteFromRaw` (`user_profile_validator.dart:44-56`), aviso de salud aceptado con la versión vigente (`kHealthDisclaimerVersion`), sin condiciones de salud ("Ninguna"), protocolo 16:8 permitido por `FastingEligibility`, `app_state` con onboarding completado (como `onboarding_screen.dart:2129-2133`) y claim `trialExpiresAt` = fecha de siembra + 14 días. Nombre "Cuenta de prueba", sin datos reales.
- **CA-20.** Cuenta **nueva**: correo `nueva@elena.test`, sin documento `users/{uid}`. Al entrar va al onboarding desde el principio.
- **CA-21.** Los datos de la semilla están en JSON versionados en `scripts/emuladores/semilla/`. Una prueba de Dart los lee y comprueba CA-19 con `UserModel.fromJson`, `isCompleteFromRaw` y `FastingEligibility.assess`. Si el modelo cambia y la semilla queda vieja, la prueba falla.
- **CA-22.** `scripts/emuladores/cuenta_prueba.local` y `.emuladores/` están en `.gitignore`; `git status` queda limpio después de correr el script. `cuenta_prueba.example` se versiona con los correos y `CLAVE=<se genera al primer arranque>`.

## Casos borde
- **Cambio de modo en el mismo simulador** (ayer producción, hoy modo local, o al revés): la sesión de Auth se guarda en el llavero del simulador y no distingue el proyecto. Al arrancar en un modo distinto del de la última vez, la app arranca sin sesión y limpia lo local igual que al cerrar sesión hoy (SPEC-308), para que no se mezclen la cuenta real y la de prueba. La caché de Firestore ya queda separada por el projectId (S3).
- **Escrituras pendientes sin red:** con `demo-elena`, lo que quede pendiente en modo local nunca se sube a producción (S3).
- **Cambio de cuenta dentro del modo local** (completa → nueva): es el flujo normal de SPEC-308; sirve para probarlo.
- **Emuladores apagados o reiniciados con la app abierta:** la app se comporta como sin red; no hay caída a producción (CA-6).
- **Sin red en el Mac:** los emuladores funcionan sin internet; la app también.
- **Datos persistentes que envejecen:** las fechas sembradas no se mueven; con los días el ayuno o la semana pueden verse vacíos. `--reiniciar` siembra de nuevo con fechas de hoy.
- **Varios ciclos el mismo día y zona horaria:** el emulador y el simulador usan la hora y la zona del Mac; para probar otra zona se cambia la del simulador. La semilla guarda los horarios igual que el onboarding (`onboarding_screen.dart:2055-2060`).
- **Eliminar la cuenta de prueba:** la app borra en el cliente; la limpieza del servidor (`onUserDeleted`) no corre (S4). Lo que quede solo vive en `.emuladores/datos/`; `--reiniciar` lo limpia.
- **Prueba de 14 días:** el claim de la semilla vence a los 14 días de sembrar; después la app muestra la prueba vencida, como en producción. `--reiniciar` la renueva.
- **Índices compuestos:** el emulador no los exige. Una consulta que en producción pide un índice puede funcionar en local; no reemplaza TestFlight.
- **Correos de Auth:** restablecer clave o cambiar correo no envía nada; el enlace aparece en la interfaz del emulador (Auth).
- **Usuarios existentes:** ninguno se ve afectado; Release no cambia y no hay cambios de esquema en Firestore.
- **Dos ramas o worktrees a la vez** (spec-310, spec-313): comparten los puertos; solo un juego de emuladores puede estar encendido.

## Fuera de alcance
- Emulador de Functions y probar disparadores (`onUserCreated`, `onUserDeleted`, `onNudgeCreated`).
- Modo local en iPhone físico, Android o web.
- Ingreso con Google, Apple y enlace mágico en modo local.
- Historial sembrado (días de ayuno, sueño, peso, progreso). Solo perfil y estado de onboarding.
- Un botón "entrar con la cuenta de prueba" en la pantalla de inicio de sesión.
- Cambiar el comportamiento de Debug sin bandera (sigue yendo a producción; H1).
- Cambiar el projectId o el puerto de las pruebas de reglas (H2).
- Los scripts de administración de producción en `functions/scripts/`.
- El sitio `Web_Site`.

## Restricciones
- **Producción intocable:** ningún camino del modo local ni del script puede escribir o leer en `elena-app-2026-v1` (CA-5, CA-6, CA-18).
- **Datos de salud:** la semilla es ficticia (edad, peso, talla y horarios inventados; correos en el dominio reservado `.test`). Ni el script ni la app registran en logs la clave ni los datos de la semilla. Las credenciales no se escriben en el chat, en SPECs ni en `.claude/agent-memory/` (regla 8).
- **Legibilidad 55+:** la franja y los mensajes nuevos cumplen la regla 4 (CA-8, CA-10). Español neutro, sin voseo.
- **Coherencia con el sitio:** no cambia ningún cálculo de salud ni ningún campo de Firestore.
- **Dependencias:** ninguna nueva en `pubspec.yaml` ni en Node (la siembra usa `fetch` de Node 18+).
- **Congelamiento:** excepción de Carlos (P1). En `lib/` solo cambian los archivos de "Archivos afectados".

## Riesgos
- **R1. Que el modo se active en producción.** Mitigación: constante de compilación que depende de `kDebugMode` (falsa en Release y Profile) + simulador + bandera (CA-1, CA-2); comprobación del binario (CA-14); `release_ios.sh` sin la bandera (CA-13).
- **R2. Que la semilla escriba en el proyecto real.** Mitigación: URLs de `localhost` fijas en el código, projectId `demo-elena` fijo, sin credenciales ni `firebase-admin` (CA-18). Con un projectId `demo-*`, Firebase rechaza cualquier llamada a servicios reales.
- **R3. Que datos de prueba se suban a producción desde la caché del simulador.** Mitigación: projectId distinto en el cliente (CA-5) y arranque sin sesión al cambiar de modo.
- **R4. Que iOS ignore el projectId `demo-elena`** si la app por defecto ya se configuró desde `GoogleService-Info.plist`. Mitigación: CA-5 lo verifica al arrancar; si falla, se para y se consulta a Carlos, sin seguir con el projectId real.
- **R5. Que haga falta tocar `Info.plist`** para permitir `http://localhost`. No se espera (S14). Si hiciera falta, solo en la configuración Debug y con CA-14 ampliado al `Info.plist` del `.ipa`.
- **R6. Que Carlos confunda el modo local con producción.** Mitigación: franja fija (CA-8) y correos `@elena.test`.

## Pruebas

**Nuevas (deben fallar sin el cambio; anotarlo en el registro de verificación)**
1. Decisión del modo: las 8 combinaciones y los valores raros de la bandera (CA-1). Falla hoy: la función no existe.
2. Arranque en modo local con dobles de Firebase: orden configurar emulador → `runApp`, projectId `demo-elena`, cobro simulado aunque haya clave (CA-4, CA-5, CA-11). Y arranque sin modo: mismo orden que hoy (CA-7).
3. iPhone físico con bandera: pantalla de error y sin `initializeApp` (CA-3).
4. Franja: aparece en todas las rutas en modo local, 16 pt, contraste, VoiceOver; no existe sin modo (CA-8, CA-9). Se agrega a la prueba de todas las pantallas (SPEC-316) en sus dos perfiles.
5. Google y Apple en modo local (CA-10).
6. Semilla contra el modelo (CA-19, CA-21).
7. Barrido de código: `useAuthEmulator` y `useFirestoreEmulator` aparecen en un solo archivo de `lib/`, y la constante del modo depende de `kDebugMode` (lectura del código fuente, como `notification_copy_spec323_test.dart`).
8. Autoprueba de la siembra (estilo `seed_demo_reviewer.selftest.js`): sin emulador termina con error y sin escribir; rechaza cualquier URL que no sea `localhost` (CA-18).
9. Comprobación del `.ipa` (CA-14): se ejecuta una vez sobre un build de Release con la bandera y se anota el resultado.

**Existentes que deben seguir en verde sin cambios:** todas. En particular las de `main.dart`/bootstrap (`BootstrapErrorApp`), cobro (`billing_providers`), autenticación (Google, Apple, borrado de cuenta), `analytics_service` y `crashlytics_service`, y la prueba de todas las pantallas (solo se le suma el caso de la franja).

## Protocolo de no regresión
1. Antes de tocar `lib/`: `flutter test` completo en verde y número de pruebas anotado.
2. Caracterización del arranque **antes** de cambiar `main.dart`: una prueba que fije el orden actual de `_bootstrap` (inicializar → persistencia → Crashlytics/Analytics/App Check → preferencias/avisos → cobro → `runApp`). Se escribe y pasa en verde con el código de hoy; después del cambio debe seguir en verde sin la bandera (CA-7).
3. Pruebas nuevas 1–8 vistas en rojo antes del cambio.
4. `git diff --stat c38ed82 -- lib ios` muestra solo los archivos de "Archivos afectados"; `ios/` no cambia (salvo R5, con aviso a Carlos).
5. `./scripts/validar.sh --reglas` en verde con los emuladores de esta SPEC apagados (mismo resultado que antes de `firebase.json`).
6. Build de Release con la bandera y comprobación CA-14.
7. qa-auditor sobre todos los commits de la SPEC (foco: R1, R2, R3).
8. Prueba manual de Carlos (comandos abajo): entrar con la cuenta completa (va a Hoy), cerrar sesión, entrar con la nueva (va al onboarding), terminar el onboarding, ver en la interfaz del emulador (http://localhost:4000) que los documentos están ahí, y en la consola de Firebase de producción que no se creó ninguna cuenta nueva ese día.
9. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.

## Archivos afectados
- `lib/main.dart`: decisión del modo, conexión a emuladores, cobro simulado en modo local.
- Nuevo `lib/src/core/config/modo_emulador.dart` (o nombre equivalente): constante, función de decisión y configuración de los emuladores.
- Nuevo widget de la franja en `lib/src/core/widgets/` y su montaje en `lib/src/app.dart` (constructor de `MaterialApp`).
- `firebase_auth_repository.dart` y `apple_auth_service.dart` (o los botones): CA-10.
- `firebase.json`, `.gitignore`.
- Nuevos: `scripts/emuladores.sh`, `scripts/emuladores/sembrar.mjs`, `scripts/emuladores/sembrar.selftest.mjs`, `scripts/emuladores/semilla/*.json`, `scripts/emuladores/cuenta_prueba.example`, `docs/EMULADORES.md`.
- `docs/RELEASE_CHECKLIST.md` §4 y, si se aprueba, `scripts/release_ios.sh` (paso CA-14).
- No cambian: `firestore.rules`, `firestore-tests/`, `functions/`, `.firebaserc`, `ios/` (salvo R5), el sitio.

## Publicación
- Según P1 y P2. Commits con prefijo `SPEC-330:`.
- Si el código viaja en un build de App Store, ese build pasa la puerta completa de `docs/RELEASE_CHECKLIST.md`, con el paso CA-14 anotado en su registro.

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. ¿Se aprueba como excepción al congelamiento y en qué rama va?** → Por defecto: **sí, como herramienta de desarrollo**, en `fix/apple-1-4-1-fuentes`, y llega a `spec-310`, `spec-313` y `spec-326` por merge (no rebase). Motivo: las tres ramas necesitan probarse en el simulador sin producción (SPEC-313 crea cuentas nuevas en cada prueba del primer ayuno).
- **P2. ¿El código entra en un build de App Store?** → Por defecto: **sí, inactivo en Release**, y no fuerza un build propio: viaja con el siguiente que se compile (96 o 1.0.2). CA-2 y CA-14 prueban que el binario no lo incluye. Alternativa: mantenerlo fuera de los builds hasta la 1.0.2, lo que obliga a no mezclar esta rama con la del build.
- **P3. ¿Se siembran perfiles extra además de "completa" y "nueva"?** → Por defecto: **sí, uno**: `diabetes@elena.test` con "Diabetes con insulina o sulfonilureas" y sin supervisión (tope 14:10), para probar SPEC-325, 327 y 328 sin rehacer el onboarding. Mismo mecanismo y misma prueba de CA-21. Otros perfiles (embarazo, trastorno alimentario, 65+, supervisión médica) quedan para cuando una SPEC los pida.

## Hallazgos (fuera de alcance, para que Carlos decida)
- **H1.** Debug sin bandera sigue conectándose a producción, así que la regla 5 depende de que uno se acuerde de pasar la bandera. Propuesta para después: invertir el valor por defecto (en el simulador, modo local salvo bandera `USE_PRODUCTION=true`). Cambia el flujo diario; por eso no entra aquí.
- **H2.** Las pruebas de reglas arrancan el emulador con el projectId real `elena-app-2026-v1` y conectan con otro, `elena-app-2026-v1-test` (`firestore-tests/package.json:8`; `rules.test.mjs:32`), en el mismo puerto 8080. No tocan producción (solo Firestore emulado), pero pasarlas a un projectId `demo-*` único sería coherente con esta SPEC y permitiría activar `singleProjectMode`.
- **H3.** `CLAUDE.md` dice que las funciones viven en `~/Proyectos/elena-functions`, pero ahí solo está `calculateMTIv2` (`functions/index.js:9`) con `.firebaserc` por defecto en producción. Los disparadores que usa la app (`onUserCreated`, `onUserDeleted`, `onNudgeCreated`) están en `elena_app/functions/src/index.ts` y se despliegan desde `elena_app/firebase.json:6-21`. Conviene corregir `CLAUDE.md`.
- **H4.** `functions/scripts/` tiene scripts que escriben en producción con la clave de administración (`seed_demo_reviewer.js:40-43`). Conviene que cada uno se niegue a correr si detecta variables de emulador, y al revés, para que nunca se crucen.

---

## Plan técnico (orientativo, no es requisito)

**Decisión del modo (dominio puro, sin Flutter).**
```dart
bool decidirModoEmulador({required bool esDebug, required String bandera, required bool esSimulador})
  => esDebug && bandera == 'true' && esSimulador;
```
En el borde: `const kBanderaEmuladores = String.fromEnvironment('USE_EMULATORS');` y `const kModoEmuladorPosible = kDebugMode && kBanderaEmuladores == 'true';` (constante falsa en Release y Profile, para que el compilador elimine el código y las cadenas, CA-14). El simulador se detecta con `Platform.environment.containsKey('SIMULATOR_DEVICE_NAME')`, solo si `kModoEmuladorPosible`.

**Arranque.** En `_bootstrap`, si el modo está activo: `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform.copyWith(projectId: 'demo-elena'))` (comprobar R4 en el simulador antes de seguir), después de fijar `settings` llamar `FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080)` y `await FirebaseAuth.instance.useAuthEmulator('localhost', 9099)`. Guardar el último modo en `SharedPreferences` (`ultimo_modo_firebase`); si cambió, `signOut` y la limpieza de cierre de sesión existente antes de `runApp`. `_initBilling` recibe el modo y, si está activo, devuelve `FakeBillingService` sin mirar las claves.

**Franja.** `MaterialApp.builder` envuelve el `child` en una `Column` con la franja arriba (dentro de `SafeArea`), solo si el modo está activo. Alternativa descartada: el `Banner` de esquina de Flutter: texto pequeño y en diagonal, no cumple la regla 4.

**Google y Apple.** Una guarda en los dos métodos de entrada (o en los botones) que lanza un error tipado con el mensaje de CA-10, mostrado con el mecanismo de errores que ya usan esos botones.

**`firebase.json`.**
```json
"emulators": {
  "auth": { "port": 9099 },
  "firestore": { "port": 8080 },
  "ui": { "enabled": true, "port": 4000 }
}
```
`firebase deploy` ignora el bloque `emulators`. No se agrega alias `default` a `.firebaserc`: hoy ya se exige `--project` y conviene no cambiar ese hábito.

**Script.** `scripts/emuladores.sh`: comprueba Java 21+ y `firebase`, comprueba puertos libres (`lsof -i :8080` etc.), crea `.emuladores/datos/` si no existe y lanza `firebase emulators:start --project demo-elena --only auth,firestore --import .emuladores/datos --export-on-exit .emuladores/datos` en segundo plano; espera a que `http://localhost:4400/emulators` responda; corre `node scripts/emuladores/sembrar.mjs`; deja los emuladores en primer plano hasta Ctrl+C. `--reiniciar` borra `.emuladores/datos/` antes.

**Siembra sin credenciales.** `sembrar.mjs` usa solo `fetch` contra las API REST de los emuladores, con `Authorization: Bearer owner` (lo aceptan solo los emuladores):
- Auth: `POST http://localhost:9099/identitytoolkit.googleapis.com/v1/projects/demo-elena/accounts` para crear cada cuenta si no existe, y `.../accounts:update` con `customAttributes` para `trialExpiresAt`.
- Firestore: `PATCH http://localhost:8080/v1/projects/demo-elena/databases/(default)/documents/users/{uid}` con los JSON de `semilla/`, y `users/{uid}/app_state/...` como lo escribe `appStateRepository.setOnboardingCompleted`.
- La clave: 20 caracteres aleatorios con `crypto.randomBytes`, generada solo si `cuenta_prueba.local` no existe; las cuentas se crean con esa clave.
- Las URL base y `demo-elena` son constantes; no se leen del entorno.

**Semilla.** `semilla/completa.json` y (si P3) `semilla/diabetes.json` con la forma de `UserModel.toJson` que produce `_buildUserModelFromState` (`onboarding_screen.dart:2020-2061`). Las fechas van como marcadores (`"$HOY-30D"`) que `sembrar.mjs` resuelve al sembrar; la prueba de Dart los resuelve igual antes de validar.

**Comprobación del `.ipa`.** Al final de `release_ios.sh`: descomprimir el `.ipa` en un directorio temporal y `strings Payload/Runner.app/Frameworks/App.framework/App | grep -E 'demo-elena|Modo de prueba|9099'`; si encuentra algo, `exit 1` con el mensaje "El build de Release contiene el modo de prueba. No se sube."

**Orden de commits** (en la rama de P1; cada uno con `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde):
1. `SPEC-330: SPEC aprobada`.
2. `SPEC-330: prueba de caracterización del arranque` (en verde con el código de hoy).
3. `SPEC-330: emulador de Auth en firebase.json y carpetas ignoradas`.
4. `SPEC-330: decisión del modo emulador y conexión local` (pruebas 1–3, 7).
5. `SPEC-330: franja de modo de prueba y entrada con Google/Apple en modo local` (pruebas 4–5).
6. `SPEC-330: script de emuladores y semilla de cuentas de prueba` (pruebas 6, 8).
7. `SPEC-330: comprobación del .ipa sin modo de prueba` (prueba 9, checklist y `release_ios.sh`).
8. `SPEC-330: guía de emuladores y registro de verificación`.

**Comandos para Carlos** (regla 6), propuesta:
```bash
# Una sola vez
cd ~/Proyectos/ElenaApp/elena_app
git checkout fix/apple-1-4-1-fuentes
java -version            # 21 o más; si no: brew install --cask temurin@21
firebase --version       # si no: npm install -g firebase-tools

# Terminal 1: emuladores (Ctrl+C para cerrarlos y guardar los datos)
./scripts/emuladores.sh
#   ./scripts/emuladores.sh --reiniciar   # borra los datos locales y siembra de nuevo

# Terminal 2: app en el simulador en modo de prueba
open -a Simulator
flutter devices                          # copiar el id del simulador
flutter run -d <id-del-simulador> --dart-define=USE_EMULATORS=true

# Iniciar sesión: correo y clave en este archivo (no compartirlo)
open -e scripts/emuladores/cuenta_prueba.local
# Ver los datos: http://localhost:4000

# Verificación antes de commit
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test
node scripts/emuladores/sembrar.selftest.mjs
./scripts/validar.sh --reglas            # con los emuladores de la terminal 1 cerrados

# Build (solo si P2 lo incluye en uno; con docs/RELEASE_CHECKLIST.md completo)
./scripts/release_ios.sh                 # incluye la comprobación del .ipa (CA-14)
```

## Ampliación aprobada por Carlos (3-dic-2026): configuración de Firebase aparte para el modo de prueba (R4)
En el simulador, iOS ignoró el projectId `demo-elena` y mantuvo `elena-app-2026-v1` por `GoogleService-Info.plist`. Solución aprobada:
- Un `GoogleService-Info.plist` de demostración (projectId `demo-elena`, claves ficticias, sin ningún dato del proyecto real) guardado fuera del target (por ejemplo `ios/Emuladores/GoogleService-Info-demo.plist`).
- Una fase de compilación ("Run Script") en Runner que sustituye el plist dentro del `.app` construido **solo** si se cumplen las tres condiciones: configuración Debug, SDK de simulador y `USE_EMULATORS=true` en `DART_DEFINES` (decodificado de base64). En cualquier otro caso no hace nada.
- Se toca `ios/` solo para esto. La comprobación del `.ipa` (CA-14, `scripts/comprobar_ipa_sin_modo_prueba.sh`) se amplía para fallar si el plist del `.ipa` tiene `demo-elena`.
- Criterio nuevo: con la bandera, en el simulador, la app arranca, muestra la franja, inicia sesión con `completa@elena.test` contra el emulador y el emulador registra la sesión; sin la bandera, el plist del `.app` es el de producción sin cambios.

### Registro de la ampliación R4 (implementada y verificada el 3-dic-2026)
**Qué se hizo**
- `ios/Emuladores/GoogleService-Info-demo.plist`: plist ficticio. `PROJECT_ID` `demo-elena`; `API_KEY` de 39 caracteres que empieza por `A` (FirebaseInstallations lo exige y lanza una excepción nativa si no); `GCM_SENDER_ID` y `GOOGLE_APP_ID` de ceros. Ningún valor coincide con el plist real (lo vigila `test/scripts/plist_demo_ios_test.dart`). Solo conserva el `BUNDLE_ID` de la app, que no es secreto. Está fuera del target (no es recurso).
- Fase de compilación "Plist del modo de prueba (SPEC-330)" en el target `ElenaApp`, la última de la lista, que corre `ios/Emuladores/sustituir_plist_demo.sh`. El script copia el plist de demostración dentro del `.app` solo con Debug, SDK `iphonesimulator*` y `USE_EMULATORS=true` en `DART_DEFINES` (base64). Con cualquier otro valor (`TRUE`, `1`, vacío), con iPhone físico, Release o Profile, no hace nada.
- `scripts/comprobar_ipa_sin_modo_prueba.sh` falla (código 1) si el `GoogleService-Info.plist` del `.ipa` o `.app` tiene `demo-elena` (lee con `plutil`, XML o binario, y busca el texto como respaldo), y sale con 2 si no encuentra el plist.
- Documentación: `docs/EMULADORES.md` y el paso 4 de `docs/RELEASE_CHECKLIST.md`.

**Desvío respecto de la SPEC (a Carlos)**: hizo falta un cambio de una línea en `lib/main.dart`. En modo local, `Firebase.initializeApp` se llama **sin opciones**: si se le pasan las opciones reales de Dart, choca con la app por defecto que iOS ya configuró con el plist de demostración y falla con `core/duplicate-app`. Sin la bandera sigue igual (`DefaultFirebaseOptions.currentPlatform`). Una prueba de lectura de código lo fija (`arranque_caracterizacion_test.dart`).

**Verificación de punta a punta (simulador iPhone 17, iOS 26.1)**
1. `./scripts/emuladores.sh` en segundo plano (Auth 9099, Firestore 8080, interfaz 4000).
2. `flutter build ios --simulator --debug --dart-define=USE_EMULATORS=true` falla en `debug_unpack_ios` por `lipo` con Xcode 27.2 (`does not contain architectures "arm64 x86_64"`), como se esperaba. Se compiló con `xcodebuild … ARCHS=arm64 ONLY_ACTIVE_ARCH=YES` (comando en `docs/EMULADORES.md`).
3. Primer intento: el `.app` llevó el plist de demostración, pero la app se cerró con una excepción nativa de FirebaseInstallations (clave de API con formato inválido). Se corrigió la clave ficticia. Segundo intento: `core/duplicate-app` (ver el desvío). Tercer intento: arranca.
4. Con la bandera: el `.app` tiene `PROJECT_ID` `demo-elena`; la app arranca, muestra la franja "Modo de prueba · datos locales" en el inicio de sesión, entra con `completa@elena.test` y llega a Hoy (sin onboarding). El emulador de Auth registra la sesión (`lastLoginAt` de `completa@elena.test` actualizado a la hora del inicio de sesión). Captura de Hoy con la franja: `docs/capturas/spec330_hoy_modo_prueba.png`.
5. Sin la bandera (`flutter build ios --config-only` y de nuevo `xcodebuild`): el `.app` queda con el plist de producción (`PROJECT_ID` de producción, mismo contenido que `ios/Runner/GoogleService-Info.plist`, convertido a binario por Xcode) y el script no escribe nada. Xcode vuelve a copiar el plist solo, así que no hizo falta una rama de restauración.
6. `flutter build ios --release --no-codesign --dart-define=USE_EMULATORS=true` (CA-2, CA-14): `comprobar_ipa_sin_modo_prueba.sh` sobre `build/ios/iphoneos/ElenaApp.app` da OK; el plist del `.app` es el de producción.
7. `git diff` de `ios/`: solo `project.pbxproj` (+16 líneas: la fase nueva) y la carpeta `ios/Emuladores/`. Xcode no tocó `Runner.xcscheme`.

**Pruebas nuevas** (fallan sin el cambio: el script, el plist y la comprobación no existían): `test/scripts/plist_demo_ios_test.dart` (9), `test/scripts/comprobar_ipa_test.dart` (6) y una en `arranque_caracterizacion_test.dart`.

**Hallazgo (deuda fuera de alcance)**: `ios/` tiene tres archivos versionados por error en la raíz: `-iE`, `grep` y `App Check Debug Token|debug token|appcheck` (restos de un comando mal escrito). No son parte del proyecto.

## Ampliación 2 (aprobada por Carlos el 4-dic-2026): B6 y B7
Sale de la auditoría de qa-auditor. Entra en el build 96. Los otros puntos (B1–B5, B8, B9) están en SPEC-329.
- **B6.** Una prueba (en `test/scripts/`) asegura que `scripts/release_ios.sh` sigue llamando a `scripts/comprobar_ipa_sin_modo_prueba.sh` después de construir el .ipa y antes del commit del bump o la subida.
- **B7.** Si el sembrado de cuentas de prueba del emulador falla a medias, el mensaje de error sugiere volver a correrlo con `--reiniciar`.
