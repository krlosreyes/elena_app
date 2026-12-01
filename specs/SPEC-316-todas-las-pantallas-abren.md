# SPEC-316 — Todas las pantallas abren sin error

Estado: APROBADA (28-nov-2026) por Carlos · Prioridad: ALTA (puerta de calidad) · Versión: entra en `fix/apple-1-4-1-fuentes` y llega a la 1.0.2 por merge

Rama: `fix/apple-1-4-1-fuentes` (HEAD 4d51dff). Relacionadas: SPEC-314 (Perfil › Avisos roto desde el build 76, el motivo de esta SPEC), SPEC-313 (primer ayuno, rama `spec-313-primer-ayuno`), SPEC-310 (coherencia de grasa, rama `spec-310-coherencia-grasa`), SPEC-146 (redirecciones por estado de sesión), SPEC-79 (pruebas de humo), `docs/RELEASE_CHECKLIST.md` (secciones 2 y 5).

## Decisiones de Carlos (28-nov)
1. **Requisito:** una prueba de widget que recorre todas las rutas del router con perfil vacío y con perfil completo, y falla si alguna lanza excepción.
2. **Excepción al congelamiento:** hasta la 1.0.2 solo se trabaja en SPEC-314, 313 y 310. SPEC-316 se trabaja igual porque es parte de la puerta de calidad.
3. **La puerta de calidad ya exige esta prueba** (`docs/RELEASE_CHECKLIST.md:24-31`, commit 4d51dff). Mientras no exista, el punto 2 de la checklist requiere una excepción escrita de Carlos.

Todo lo demás de esta SPEC es propuesta y queda sujeto a su aprobación. Lo que Carlos no ha dicho va en "Preguntas abiertas", cada pregunta con su valor por defecto.

## Problema
- Perfil › Avisos mostró una pantalla gris para todas las personas desde el build 76 hasta el 91 y nadie lo notó (SPEC-314). Esa pantalla no tenía ninguna prueba.
- Hoy ninguna prueba monta el router real. Las de widgets montan una pantalla suelta con un `GoRouter` de juguete (`test/smoke/login_screen_smoke_test.dart:82-110`) o un `MaterialApp` sin tema (`test/features/auth/presentation/splash_screen_test.dart:8-12`). Ninguna usa el tema real (`AppTheme.dark`): una búsqueda de `AppTheme.dark` y `GoogleFonts` en `test/` no da resultados.
- El router tiene 44 rutas (`lib/src/router/app_router.dart:114-413`). Una pantalla nueva o un cambio en una pantalla que nadie abre puede romperse sin que `flutter test` lo note.

## Propósito
Que `flutter test` falle antes de compilar si alguna pantalla de la app no abre, tanto con una cuenta recién terminada como con una cuenta llena de datos. Así una pantalla gris como la de Avisos no vuelve a llegar a TestFlight ni a Apple. Esta prueba es el punto 2 de la puerta de calidad.

## Historia
- Como Carlos, quiero que una prueba automática abra cada pantalla de Elena con una cuenta nueva y con una cuenta con historial y me avise si alguna se rompe, para no depender de que yo la abra a mano antes de cada build.

## Alcance
1. Un montaje de prueba con el router real (`goRouterProvider`) y la configuración visual real de la app, sin Firebase real, sin red y sin datos reales.
2. Dos perfiles de prueba ficticios ("vacío" y "completo") y los estados de sesión que exige el router (sin sesión, cuenta nueva, perfil parcial).
3. Una prueba que obtiene la lista de rutas del propio router, abre cada una en cada estado y falla con el nombre de la ruta y del perfil si algo se rompe.
4. Una lista explícita de excepciones conocidas, vacía por defecto, que solo Carlos aprueba.
5. La comprobación de que la prueba detecta de verdad el fallo de Avisos (prueba de la prueba).

## Fuera de alcance
- **Arreglar pantallas que fallen.** Cada fallo que encuentre la prueba se lista y va a su propia SPEC (o a SPEC-314 si es Avisos). Ver "Pantallas que fallen al implementar".
- Cambios en `lib/`. La SPEC solo agrega archivos en `test/` (P14). Si para montar alguna pantalla hiciera falta tocar `lib/`, se detiene y se consulta a Carlos.
- Un reloj fijo real para toda la app. Hay 283 llamadas a `DateTime.now()` en 152 archivos de `lib/` (búsqueda en `lib/`), y el único ticker usa `DateTime.now()` (`lib/src/core/providers/ticker_providers.dart:23-25`). Migrar eso es pagar deuda en bloque y necesita su propia SPEC (ver "Reloj", P6).
- Interactuar con las pantallas: tocar botones, llenar formularios, recorrer el onboarding hasta el final, compras. La prueba solo abre, espera a que carguen y recorre el contenido. El recorrido completo sigue en la sección 5 de la checklist, a mano.
- Texto grande del sistema como criterio de fallo (P8). El tamaño mínimo de SPEC-309 sí se aplica, porque es parte de la app.
- Pruebas en otros tamaños de iPhone (P9), en Android o en web.
- Comportamiento sin red real (Firestore sin conexión, imágenes que no cargan, fuentes que no descargan). La prueba quita la red para no depender de ella, no para probar el modo sin red.
- Cambio de cuenta en caliente (A cierra sesión y entra B). Lo cubre SPEC-308 para el ayuno; aquí cada caso empieza de cero.
- Toques en avisos que abren pantallas (`NotificationRouter`, SPEC-222). Sigue en la sección 5 de la checklist ("Tocar un aviso de cada tipo activo").
- Cuentas del sitio con el formato canónico (`bio.*`, SPEC-84) como tercer perfil (P13).
- Golden tests o comparación visual.

## Estados que recorre la prueba

El router decide adónde va cada ruta según la sesión (`lib/src/router/router_redirect.dart:34-84`). Una cuenta sin perfil completo nunca llega a las pantallas privadas: el router la manda a `/onboarding` (`router_redirect.dart:73-76`). Por eso "perfil vacío" no puede ser una cuenta sin datos: es la cuenta que acaba de terminar el onboarding.

| Estado | Qué es | `AppProfileStatus` | Qué se comprueba |
|---|---|---|---|
| **S0. Sin sesión** | Nadie ha iniciado sesión | sin cuenta (`null`) | Las rutas públicas abren. Toda ruta privada termina en `/login`. |
| **S1. Cuenta nueva** | Cuenta creada, sin documento `users/{uid}` | `newProfile` | Toda ruta privada termina en `/onboarding`, y `/onboarding` abre. |
| **S2. Perfil parcial** | Documento sin los mínimos (p. ej. solo nombre y correo, como algunas cuentas del sitio) | `partialProfile` | Igual que S1. |
| **V. Perfil vacío** | Acaba de terminar el onboarding. Sin historial | `completeProfile` | Las 38 pantallas privadas abren. |
| **C. Perfil completo** | Todos los campos y 30 días de historial | `completeProfile` | Las 38 pantallas privadas abren. |

`completeProfile` exige edad, peso y estatura mayores que 0 y el mapa `profile` (horarios) (`lib/src/shared/domain/validators/user_profile_validator.dart:44-56`; los estados en `lib/src/features/auth/domain/app_account.dart:27-38, 76-81`). Por eso el perfil vacío lleva esos cuatro datos y nada más.

### Perfil vacío (V): definición
Datos ficticios. Lo mínimo que deja el onboarding:
- Cuenta: uid `spec316-vacio`, correo `vacio@spec316.test`, nombre "Prueba Vacío", sin foto.
- Perfil: edad, sexo, peso y estatura; horarios de despertar, dormir y comidas; protocolo 16:8; aviso de salud aceptado.
- **Sin** % de grasa, cintura, cadera, cuello ni ninguna otra medida.
- **Sin** historial: ningún ayuno (es el estado "primer ayuno" de SPEC-313), comida, agua, sueño, ejercicio, check-in de medidas, check-in de coaching, resumen diario, racha, insignia, ciclo metabólico, lectura de glucosa ni meta.
- Sin evaluación de alimentación (`/nutrition/intake`) ni minuta, sin perfil de ejercicio, sin protocolo de glucosa.
- Plan gratuito (P5).
- SharedPreferences vacío (instalación nueva).

### Perfil completo (C): definición
Datos ficticios. Todos los campos que la app sabe leer:
- Cuenta: uid `spec316-completo`, correo `completo@spec316.test`, nombre "Prueba Completo", sin foto (P12).
- Perfil: todos los datos personales, biométricos (grasa, cintura, cadera, cuello) y horarios; protocolo 16:8; metas activas de peso y de cada pilar; perfil de ejercicio; evaluación de alimentación y minuta; protocolo de glucosa activo; IMR guardado (`imr.current`).
- Historial de 30 días relativo al momento de la prueba: ayunos cerrados todos los días, **un día con dos ciclos cerrados el mismo día**, y **un ayuno en curso** que empezó hace 5 h; comidas registradas (incluidos ultraprocesados), agua, sueño, ejercicio, 4 check-ins de medidas, check-ins de coaching, resúmenes diarios y scores, racha activa, insignias ganadas, ciclos metabólicos, lecturas de glucosa, una rutina nocturna.
- Premium (P5).
- SharedPreferences con avisos v2 por defecto y el tour ya visto.

Cada dato se escribe con la forma real que tiene en Firestore, a través de los mismos repositorios que usa la app (ver "Plan técnico"), para que la prueba también ejercite los mapeos. Los valores son plausibles (adulto de 58 años, 82 kg, 170 cm, 31 % de grasa), pero **la prueba no comprueba ningún número**: solo que la pantalla abre.

## Rutas: de dónde salen y cómo se tratan

**De dónde salen.** La prueba no tiene una lista escrita a mano. Recorre el árbol de rutas del router real, incluidas las anidadas (`/retos/:code`, `app_router.dart:256-264`), y clasifica cada una. Una ruta nueva que nadie clasifique hace fallar la prueba con el mensaje "Ruta nueva sin clasificar: <ruta>. Clasifícala en la prueba de SPEC-316 y agrégala a la sección 5 de docs/RELEASE_CHECKLIST.md".

**Lista única con la checklist.** La prueba lee `docs/RELEASE_CHECKLIST.md` y comprueba que cada pantalla del router aparece en la sección 5 entre comillas invertidas, y que la sección 5 no nombra rutas que el router ya no tiene (P3). Así se cumple "la prueba y la lista de la sección 5 se actualizan en el mismo cambio" (`RELEASE_CHECKLIST.md:28-29`).

**Clasificación (hoy, 44 rutas):**

| Clase | Rutas | Cómo se trata |
|---|---|---|
| Pública de acceso | `/login`, `/register`, `/forgot-password`, `/set-password` (`app_router.dart:123-150`) | En S0 abren. En V y C redirigen a `/dashboard` (`router_redirect.dart:69-71`); se comprueba que llegan y que `/dashboard` abre. |
| Inicio | `/splash` (`:118-122`) | Con la sesión todavía cargando, abre y se queda ahí con su indicador (`router_redirect.dart:41-43`). Es la única pantalla donde el indicador de carga no cuenta como fallo. Con la sesión resuelta, se comprueba el destino: S0 → `/login`, S1 y S2 → `/onboarding`, V y C → `/dashboard` (`router_redirect.dart:55-59`). |
| Onboarding | `/onboarding` (`:151-155`) | En S1 y S2 abre en su primer paso. En V y C redirige a `/dashboard` (`router_redirect.dart:79-81`). |
| Legal | `/legal/privacy`, `/legal/terms` (`:358-367`) | Abren en S0, S1, S2, V y C; con la sesión cargando van a `/splash` (SPEC-318, commit 87c1474). La prueba nace con este comportamiento (P20 resuelta). |
| Privada | las 30 pantallas privadas sin parámetro, de `/dashboard` (`:156`) a `/sleep-routine` (`:408`), incluida `/profile/fuentes` (`ScientificSourcesScreen.routePath`, `lib/src/features/science/presentation/scientific_sources_screen.dart:17`) | Abren en V y en C. En S0 terminan en `/login`; en S1 y S2, en `/onboarding`. |
| Con parámetro | `/analysis/pillar/:metric` (`:172-183`) | Una vez por cada valor de `ChartMetric` (`lib/src/features/analysis/domain/chart_metric.dart:9-28`): `imr`, `weight`, `bodyFatPct`, `fastingHours`, `nutritionAPct`, `hydrationLiters`, `exerciseMin`, `sleepHours`. Los valores salen del enum, no de una lista escrita, así que un `ChartMetric` nuevo entra solo. Además, un valor desconocido (`/analysis/pillar/xyz`) abre como `imr` sin error (`:177-180`). |
| Solo redirige | `/analysis/reloj` → `/reloj` (`:217-220`), `/estadisticas` → `/analysis/racha` (`:242-246`), `/open` (`:371-378`), `/open/imr` (`:379-387`), `/open/welcome` (`:388-396`) | No son pantallas. Se comprueba el destino en cada estado (`/open*`: S0 → `/login`; S1 y S2 → `/onboarding` para `/open/imr` y `/open/welcome`; V y C → `/dashboard`) y que el destino abre. |
| Oculta | `/retos`, `/retos/:code` (`:248-265`), con `kRetosEnabled = false` (`lib/src/core/config/feature_flags.dart:53`) | En V y C terminan en `/analysis` y `/analysis` abre. `:code` se prueba con `SPEC316`. Si alguien activa `kRetosEnabled`, la prueba falla con "Retos está activo: clasifica /retos y /retos/:code como pantallas" (P4). |

Total por perfil completo (V o C): 30 privadas + 8 pilares = **38 pantallas**, las mismas 38 de la sección 5 de la checklist (`RELEASE_CHECKLIST.md:70-112`), más las redirecciones.

**Variantes de Hoy.** La checklist pide abrir Hoy "sin ayuno, con ayuno en curso y con ventana de comida" (`RELEASE_CHECKLIST.md:71`). V cubre "sin ayuno" (y la tarjeta "Tu primer ayuno" cuando llegue SPEC-313). C cubre "con ayuno en curso". Se propone una variante C2 de C, solo para `/dashboard` y `/reloj`, con el último ayuno cerrado hace 2 h, para cubrir "con ventana de comida" (P7).

**`/analysis/glucosa`.** Solo se llega desde una tarjeta que se oculta sin protocolo de glucosa (`app_router.dart:221-229`), pero la ruta existe y un enlace puede abrirla. Se prueba en V (sin protocolo) y en C (con protocolo). Las dos deben abrir.

## Qué cuenta como fallo
En cada caso (estado × ruta), la prueba falla si pasa cualquiera de estas cosas:

1. **Excepción en build, layout o paint**: `tester.takeException()` no es nulo. Incluye las que Flutter reporta por `FlutterError.onError`, que en producción terminan como fatales en Crashlytics (`lib/src/core/services/crashlytics_service.dart:39-49`).
2. **`ErrorWidget` en el árbol** (la pantalla gris en release).
3. **Desborde (overflow)** con el texto a tamaño normal y la pantalla del iPhone de referencia (390 × 844 puntos). **Valor por defecto: cuenta como fallo** (P8). Motivo: en release se ve como contenido cortado, y para una persona de 55+ un botón o un texto cortado es una pantalla rota. Además, flutter_test ya lo reporta como excepción, así que excluirlo exigiría filtrar a propósito.
4. **No terminó de cargar**: después de la espera, sigue en pantalla un indicador de carga (`CircularProgressIndicator`, `CupertinoActivityIndicator`, `LinearProgressIndicator` sin valor). El fallo de Avisos ocurría justo **después** de cargar (SPEC-314, "Causa"). Una prueba que mira la pantalla mientras carga no lo habría visto. Una carga infinita también es una pantalla rota. Única excepción: `/splash` con la sesión cargando (P10).
5. **Un provider falló** (Riverpod reporta el error) mientras la pantalla estaba abierta (P11). Esto atrapa dos cosas: un doble que falta en el montaje (por ejemplo, un repositorio que intentó usar Firebase real y lanzó "No Firebase App") y una pantalla que muestra un estado de error con datos válidos.
6. **La ruta no terminó donde debía**: la ubicación final no es la esperada para ese estado (tablas de arriba).
7. **Quedó un temporizador vivo** al desmontar (flutter_test lo reporta). Si lo deja el montaje, se arregla el montaje. Si lo deja una pantalla que no cancela su temporizador, es una fuga real y va a la lista de excepciones con su SPEC.

Cada fallo dice el estado, la ruta y el primer error, por ejemplo: `[C] /profile/notificaciones — Null check operator used on a null value (notification_settings_screen.dart:163)`.

**Recorrer el contenido.** Después de cargar, la prueba desplaza hasta el final la lista principal de la pantalla, para que se construyan también los elementos que están fuera de la vista (las listas solo construyen lo visible) (P2).

## Montaje sin Firebase real (qué se sustituye)

**Regla 5 de `CLAUDE.md`.** La prueba no importa `firebase_options.dart`, no llama a `Firebase.initializeApp` y no usa ningún proyecto de Firebase. Si algún código intenta usar `FirebaseFirestore.instance` o `FirebaseAuth.instance` sin sustituir, lanza "No Firebase App" y la prueba falla (punto 5 de "Qué cuenta como fallo"), en vez de conectarse a algo real.

**Qué se monta.** El `goRouterProvider` real (`app_router.dart:90-419`), con su redirección real (`computeRedirect`, `app_router.dart:110-113`) y las redirecciones propias de cada ruta. Encima, la misma configuración visual que `ElenaApp` (`lib/src/app.dart:246-299`): `ScreenUtilInit` con 390 × 844, `MaterialApp.router` con `AppTheme.dark`, idioma español con sus delegados, y el `builder` con `MinSizeTextScaler` (SPEC-309) y `AppTourOverlay`. **No** se monta `ElenaApp` completo: sus efectos de arranque (avisos al abrir la app, reloj del Watch, reinicio diario a medianoche, sincronización con Salud) no son pantallas y necesitarían canales nativos (P1).

**Qué se sustituye** (todo por overrides de Riverpod, sin cambiar `lib/`):

| Pieza | Dónde está en `lib/` | Sustituto | Doble existente que se reutiliza |
|---|---|---|---|
| Sesión | `authRepositoryProvider` y `authStateProvider` (`lib/src/features/auth/providers/auth_providers.dart:20-26`) | `FirebaseAuthRepository` real (`lib/src/features/auth/data/firebase_auth_repository.dart:33-37`) con `MockFirebaseAuth` y `FakeFirebaseFirestore`. Así el estado (nueva, parcial, completa) lo calcula el código real a partir del documento sembrado. Para S0, sin usuario. Para `/splash` cargando, un stream que no emite. | `test/features/auth/firebase_auth_repository_test.dart:31-37` (`FakeFirebaseFirestore` + `MockFirebaseAuth` + `MockUser`). Paquetes ya en `pubspec.yaml:83-84`. |
| Perfil y usuario | `userProfileRepositoryProvider` (`lib/src/shared/data/user_profile_repository_impl.dart:144-148`); `currentUserStreamProvider` lo lee (`lib/src/shared/providers/user_provider.dart:15-22`) | El repositorio real con la fuente real apuntando al `FakeFirebaseFirestore`. | Patrón de `test/shared/data/sources/firestore_user_profile_v1_source_test.dart`. |
| Repositorios de Firestore | 30 providers que hoy crean su fuente con `FirebaseFirestore.instance` por defecto. Lista completa en "Plan técnico" | La misma clase real, con el `FakeFirebaseFirestore` de la prueba. Un solo `FakeFirebaseFirestore` por caso, compartido por todos. | `seedFastingInterval` (`test/features/fasting/_fixtures/fasting_fixtures.dart:12-35`), con la ruta real `users/{uid}/fasting_history`. |
| Providers que leen Firestore directo | `calcUpdateNoticeProvider` (`lib/src/features/dashboard/presentation/widgets/calc_update_notice.dart:23-41`), `receiveNudgesProvider` (`lib/src/features/challenges/application/challenge_providers.dart:50-58`) | Se sustituyen por la versión con el `FakeFirebaseFirestore`, o por un valor fijo (sin aviso; recibir zumbidos = sí). | — |
| Apple Salud (HealthKit) | `healthSyncServiceProvider` (`lib/src/features/health_sync/application/health_sync_providers.dart:22`), `healthObserverServiceProvider` (`health_observer_provider.dart:18`), `healthImportServiceProvider` (`health_auto_sync_controller.dart:328`) | Dobles que no tocan el plugin ni canales nativos. Permiso: concedido en C, no pedido en V. | `_FakeHealthSyncService` y `_FakeHealthImportService` (`test/features/health_sync/application/health_auto_sync_controller_test.dart:33, 74`), hoy privados: se copian al soporte compartido. |
| Avisos | `notificationSchedulerProvider` (`lib/src/core/providers/notification_provider.dart:229`) | Doble que no programa avisos reales. | `_FakeScheduler` de SPEC-314 (`test/features/auth/presentation/notification_settings_screen_test.dart:17-34`), privado: se copia al soporte compartido sin tocar el archivo de SPEC-314 (P15). |
| Cobro | `billingServiceProvider` y `billingEnabledProvider` (`lib/src/features/billing/application/billing_providers.dart:24-34`) | `FakeBillingService`, con cobro habilitado: Free en V, Premium en C (P5). | `FakeBillingService` (`test/features/billing/fake_billing_service.dart:12-91`), público, se importa tal cual. |
| SharedPreferences | `sharedPreferencesProvider`, que lanza si no se sustituye (`lib/src/core/providers/shared_preferences_provider.dart:5-8`) | `SharedPreferences.setMockInitialValues` + override con la instancia. | Patrón de `test/features/auth/profile_controller_update_biometry_test.dart:45`. |
| Crashlytics | `CrashlyticsService` (`crashlytics_service.dart:60-88`) | Nada: fuera de release solo escribe en el registro local (`:73-80`) y en pruebas nunca se llama a `init()`. Los errores los recoge flutter_test. | — |
| Analytics | `AnalyticsService` (`lib/src/core/services/analytics_service.dart:24-27, 50-64`) | Nada: sin Firebase, `FirebaseAnalytics.instance` lanza dentro de su `try` y el servicio lo absorbe. Se comprueba en la implementación. | — |
| Reloj | `metabolicPulseProvider` (`ticker_providers.dart:23-25`), un `Stream.periodic` de 10 s | Un stream de un solo valor, para que no deje un temporizador vivo. | `test/features/fasting/application/fasting_account_switch_test.dart:67`. |
| Formato de fechas en español | `initializeDateFormatting('es')` en el arranque (`lib/main.dart:89`) | Se llama en el `setUpAll` de la prueba. Sin esto, las pantallas con fechas lanzarían `LocaleDataException` y darían un falso fallo. | — |
| Red | Fuentes de `google_fonts` (`lib/src/core/theme/app_typography.dart`, sin fuentes incluidas en `pubspec.yaml:92-94`), imágenes de red | Sin descargas: `google_fonts` sin descarga en tiempo de ejecución, y las imágenes de red reciben una imagen vacía local. | — |
| Estado estático | `NotificationPolicy` (estático, SPEC-314 "Diseño sugerido"), `NotificationRouter` (pendientes), `rootNavigatorKey` global (`app_router.dart:70`) | Se reinician antes de cada caso. Cada caso monta su propio `ProviderScope` y lo desmonta al terminar, para que nunca haya dos routers con la misma llave. | — |

Si al implementar aparece otra pieza que toca Firebase, un canal nativo o la red, se agrega a esta tabla en el mismo commit, con su archivo y línea.

## Reloj
Carlos pidió que la prueba no dependa de la hora real. Hoy eso solo se puede cumplir en parte:
- **Se cumple:** el resultado no depende de **cuándo** se corre en cuanto a los datos. Todo el historial se arma relativo al momento de la prueba ("ayuno que empezó hace 5 h", "check-in de hace 7 días"), así que el estado de cada perfil es siempre el mismo. El ticker se sustituye.
- **No se cumple:** las ramas que dependen de la **hora del día** (fondo de día o de noche, posición del reloj circadiano, saludo, límite del día metabólico) cambian según la hora en que se corre, porque `lib/` lee `DateTime.now()` directo en 283 lugares. Correr con `withClock` no sirve: `lib/` no usa el paquete `clock`.
- **Riesgo que queda:** que una pantalla falle solo a ciertas horas y la prueba no lo vea, o lo vea solo a veces. Con 30 días de historial, cruzar medianoche durante la prueba también puede cambiar el día.
- **Propuesta (P6):** se acepta este riesgo en SPEC-316. Si un fallo aparece solo a ciertas horas, va a la lista de excepciones con su SPEC. Un reloj inyectable para toda la app queda como SPEC aparte, después de la 1.0.2.

## Criterios de aceptación

**CA-1. Lista de rutas desde el router.** La prueba obtiene las rutas recorriendo las del `goRouterProvider` real, incluidas las anidadas. Con el router de 4d51dff encuentra exactamente las 44 rutas de "Rutas: de dónde salen", con su clase.

**CA-2. Ruta nueva sin clasificar.** Si se agrega al router una ruta que la prueba no tiene clasificada, la prueba falla con el mensaje "Ruta nueva sin clasificar: <ruta>…" (comprobación: agregar en local una `GoRoute('/spec316-prueba')` y ver que falla; no se hace commit de eso).

**CA-3. Coincide con la checklist.** Cada una de las 38 pantallas (con los 8 pilares escritos como `/analysis/pillar/<métrica>`), las 6 rutas de antes de iniciar sesión y las legales aparecen en la sección 5 de `docs/RELEASE_CHECKLIST.md` entre comillas invertidas. Si falta alguna en la checklist, o si la checklist nombra una ruta que el router no tiene, la prueba falla y dice cuál.

**CA-4. Sin sesión (S0).** Las rutas públicas y las legales abren sin fallo. Cada ruta privada, `/open`, `/open/imr` y `/open/welcome` terminan en `/login` y `/login` abre.

**CA-5. Cuenta nueva y perfil parcial (S1, S2).** Cada ruta privada, las públicas de acceso y `/open*` terminan en `/onboarding`, y el primer paso del onboarding abre sin fallo. Las legales abren sin fallo en S1 y S2 (SPEC-318).

**CA-6. Splash.** Con la sesión cargando, `/splash` abre y se queda en `/splash`. Con la sesión resuelta, termina en `/login` (S0), `/onboarding` (S1, S2) o `/dashboard` (V, C).

**CA-7. Perfil vacío (V).** Las 38 pantallas abren sin ningún fallo de la lista "Qué cuenta como fallo", salvo las que estén en la lista de excepciones aprobada.

**CA-8. Perfil completo (C).** Lo mismo que CA-7 con el perfil completo. Si se aprueba P7, además `/dashboard` y `/reloj` con la variante C2.

**CA-9. Pilares.** `/analysis/pillar/<m>` abre en V y en C para cada valor de `ChartMetric`. Un valor desconocido abre como `imr` sin fallo.

**CA-10. Redirecciones.** En V y en C: `/analysis/reloj` termina en `/reloj`, `/estadisticas` en `/analysis/racha`, `/open*` en `/dashboard`, `/retos` y `/retos/SPEC316` en `/analysis`, `/onboarding` y las públicas de acceso en `/dashboard`. Cada destino abre sin fallo.

**CA-11. Los fallos se detectan.** La prueba falla, con el estado y la ruta en el mensaje, en cada uno de estos casos (comprobados en local con una pantalla de prueba o con un cambio temporal, sin commit):
1. una excepción en `build`;
2. un `ErrorWidget` en el árbol;
3. un desborde de una fila;
4. un indicador de carga que no termina;
5. un provider que lanza;
6. una redirección que lleva a otro lugar.

**CA-12. Prueba de la prueba con Avisos.** Al revertir en local los dos commits de código de SPEC-314 (c187d96 y 07623e7), la prueba falla en `[V] /profile/notificaciones` y en `[C] /profile/notificaciones` con "Null check operator used on a null value". Con el código actual, esas dos pasan. El resultado se anota en el "Registro de verificación" de esta SPEC. No se hace commit de la reversión.

**CA-13. Sin Firebase real ni datos reales.** Ningún archivo de la prueba ni de su soporte importa `firebase_options.dart` ni llama a `Firebase.initializeApp`. Se comprueba con una búsqueda en `test/` (sin resultados en los archivos nuevos). Las cuentas usan el dominio `spec316.test` y nombres "Prueba …".

**CA-14. Sin red.** La prueba pasa en modo avión (sin conexión en la Mac).

**CA-15. Zona horaria.** La prueba pasa con `TZ=America/Bogota` y con `TZ=UTC`, que es la del CI en Ubuntu (`.github/workflows/ci.yml:27`).

**CA-16. Repetible.** Tres corridas seguidas del archivo dan el mismo resultado, y correrlo solo o dentro de `flutter test` completo también.

**CA-17. Corre en `flutter test` normal.** Está en `test/`, no necesita etiquetas, banderas ni dispositivo, y entra en `flutter test` y en el paso "Tests" del CI (`ci.yml:70-71`) sin cambiar nada.

**CA-18. Tiempo.** El archivo completo tarda **120 s o menos** en la Mac de Carlos (`time flutter test <archivo>`). Si pasa de ese tiempo, se agrupan los casos (P16) antes de aprobar la implementación. El CI tiene 15 minutos para todo (`ci.yml:28`).

**CA-19. Excepciones.** Ver la sección siguiente. Con la lista vacía, todos los casos deben pasar.

**CA-20. Sin cambios en `lib/` ni en pruebas existentes.** El diff de SPEC-316 solo agrega archivos nuevos en `test/` y actualiza esta SPEC (registro). No cambian `lib/`, las pruebas existentes ni `docs/RELEASE_CHECKLIST.md`.

## Pantallas que fallen al implementar
- **No se arreglan en SPEC-316.** Cada fallo se le muestra a Carlos con estado, ruta, error y archivo:línea. Carlos decide su SPEC: SPEC-314 si es Avisos, o una SPEC nueva por pantalla (o por causa, si varias fallan por lo mismo).
- **Lista de excepciones explícita** en la prueba. Una entrada por caso, con clave `"<estado> <ruta>"` (p. ej. `"C /analysis/pillar/sleepHours"`), sin comodines. Cada entrada lleva el número de SPEC que lo arreglará, el motivo en una línea y la fecha de aprobación de Carlos.
- **Un caso en la lista se sigue corriendo y debe seguir fallando.** Si un día pasa, la prueba falla con "La excepción <clave> ya no falla: quítala de la lista". Así la lista no queda vieja y nada pasa a verde por accidente.
- Una entrada sin número de SPEC, o con una clave que no es un caso real, hace fallar la prueba.
- La prueba siempre imprime cuántas excepciones activas hay y cuáles.
- **Relación con la checklist:** con la lista no vacía, el punto 2 de `RELEASE_CHECKLIST.md` **no se da por cumplido**. Requiere la excepción escrita de Carlos en el registro del build, con las claves de la lista.
- **Antes del commit que agrega la prueba**, Carlos revisa la lista (si tiene algo) y la aprueba. La copia aprobada se anota aquí, en "Registro de excepciones". Ese commit va en verde: los casos listados fallan como se espera.

## Casos borde
- **Cuenta del sitio con documento parcial** (solo nombre, correo y suscripción, `app_account.dart:31-34`): es S2. Toda ruta privada lleva al onboarding.
- **Cuenta nueva sin documento** (S1): `currentUserStreamProvider` devuelve `null` (`user_provider.dart:19-20`). El onboarding debe abrir igual.
- **Usuario existente que actualiza** (SharedPreferences con avisos v1 o datos de versiones viejas): no se cubre como estado aparte. C usa preferencias v2 y V vacías. La migración la prueba `notification_policy_test.dart`.
- **Varios ciclos el mismo día:** C tiene un día con dos ayunos cerrados. Las pantallas de análisis, racha y reloj deben abrir con eso.
- **Ayuno en curso que empezó ayer** (cruza medianoche): el ayuno de C empieza hace 5 h. Si la prueba se corre antes de las 5 a. m., ese ayuno cruza medianoche. Es un caso real y debe abrir igual (ver "Reloj").
- **Zona horaria:** CA-15. El historial se arma en hora local.
- **Sin red:** CA-14. La prueba no prueba el modo sin red de la app (fuera de alcance).
- **Cambio de cuenta:** cada caso empieza con un `ProviderScope`, un `FakeFirebaseFirestore` y un estado estático nuevos. Ningún caso hereda nada de otro. El cambio de cuenta en caliente queda fuera (SPEC-308).
- **Glucosa sin protocolo:** `/analysis/glucosa` debe abrir en V aunque la tarjeta que lleva ahí esté oculta.
- **Pilar con nombre inválido:** abre como IMR (CA-9).
- **Retos activado por error:** la prueba lo avisa (P4).
- **Pantalla con temporizador propio** (cuentas regresivas del ayuno): no debe quedar vivo al desmontar. Si queda, es una fuga real (punto 7 de "Qué cuenta como fallo").
- **Plan gratuito con contenido bloqueado:** V es Free, así que las pantallas con candado o con aviso de Premium también se abren.

## Restricciones
- **Legibilidad 55+:** esta SPEC no cambia ningún texto visible. La prueba monta el `MinSizeTextScaler` real (SPEC-309), así que las pantallas se prueban con el tamaño mínimo que ve la gente. Los desbordes cuentan como fallo (P8).
- **Coherencia con el sitio:** no cambia ningún cálculo de salud (IMR, % de grasa, día metabólico) ni ningún campo de Firestore. Los perfiles de prueba usan la forma de documento que ya lee la app.
- **Datos de salud:** solo datos ficticios, creados en la prueba. Ningún dato real, ninguna credencial, ningún proyecto de Firebase (regla 5). Los mensajes de fallo dicen estado, ruta y error; no imprimen el contenido de los perfiles.
- **Congelamiento:** solo archivos nuevos en `test/`, para no chocar con SPEC-310 ni SPEC-313 al fusionar.
- **Dispositivo:** iPhone de referencia de 390 × 844 puntos a 3×, el `designSize` de la app (`app.dart:247`).

## Pruebas requeridas
Todas nuevas (nombres en "Plan técnico"):
1. Descubrimiento y clasificación de rutas (CA-1, CA-2).
2. Coincidencia con la sección 5 de la checklist (CA-3).
3. Recorrido S0 (CA-4), S1 y S2 (CA-5), splash (CA-6).
4. Recorrido V (CA-7, CA-9, CA-10).
5. Recorrido C, y C2 si se aprueba P7 (CA-8, CA-9, CA-10).
6. Detector de fallos: una pantalla de prueba por cada tipo de fallo, montada con el mismo detector, que debe dar fallo (CA-11). Estas sí quedan en el repo, como pruebas del detector, para que nadie lo debilite sin darse cuenta.
7. Reglas de la lista de excepciones: entrada sin SPEC, clave inexistente y excepción que ya no falla (CA-19), con el detector sobre pantallas de prueba.
8. Verificaciones manuales, una vez, anotadas en el registro: CA-12 (Avisos), CA-14 (sin red), CA-15 (dos zonas horarias), CA-16 (tres corridas), CA-18 (tiempo).

## Protocolo de no regresión
1. `flutter test` completo en verde antes del primer commit de código, y el número de pruebas anotado. Después de cada commit: el mismo número más las nuevas, todas en verde.
2. Ninguna prueba existente cambia (CA-20). En particular, `test/router/router_redirect_test.dart` (redirecciones puras, SPEC-146) y `test/features/auth/presentation/notification_settings_screen_test.dart` (SPEC-314) quedan sin tocar.
3. `lib/` sin cambios: `git diff --stat 4d51dff -- lib` vacío al terminar.
4. `docs/RELEASE_CHECKLIST.md` sin cambios. Si CA-3 encuentra una diferencia con la sección 5, se le muestra a Carlos antes de tocar la checklist (P3).
5. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.
6. Revisión de qa-auditor sobre los commits de la SPEC.

## Archivos afectados
- `specs/SPEC-316-todas-las-pantallas-abren.md` (este documento; luego, los registros).
- Nuevos en `test/` (nombres propuestos en el plan): la prueba del recorrido, el montaje, los dos perfiles y los dobles compartidos.
- **No cambian:** nada en `lib/`, `pubspec.yaml` (los paquetes de prueba ya están: `pubspec.yaml:83-84`), las pruebas existentes, `docs/RELEASE_CHECKLIST.md`, `.github/workflows/ci.yml`.

## Publicación y camino a la 1.0.2
- **Dónde se implementa:** en `fix/apple-1-4-1-fuentes`, después del commit `chore(release): bump build number a 92` si ese build sale antes (P17).
- **Cómo llega a la 1.0.2:** con **merge, no rebase**, de `fix/apple-1-4-1-fuentes` en `spec-310-coherencia-grasa` y en `spec-313-primer-ayuno`, el mismo camino de SPEC-314 ("Publicación", paso 1). Si SPEC-314 ya se fusionó, el merge trae solo lo nuevo.
- **Conflictos esperados:** ninguno en código, porque SPEC-316 solo agrega archivos nuevos en `test/`. En las dos ramas, `app_router.dart` tiene las mismas 44 rutas que aquí (conteo de `path:` en `elena_app-spec310` y `elena_app-spec313`, solo lectura).
- **Después de cada merge:** correr la prueba en esa rama. Si falla una pantalla que esa rama cambió, el arreglo es de esa SPEC (310 o 313) y se hace en esa rama. No va a la lista de excepciones de SPEC-316 salvo que Carlos lo decida.
- **Lo que SPEC-313 agrega y la prueba debe cubrir** (`elena_app-spec313/specs/SPEC-313-primer-ayuno.md`):
  - No agrega rutas.
  - Tarjeta "Tu primer ayuno" en Hoy cuando no hay historial (R3, CA-2): **V ya la cubre**, porque no tiene ayunos.
  - Protocolo "Ninguno" (CA-9) y protocolo recortado por el cribado: son estados nuevos de Hoy. Se propone que SPEC-313, en su rama, agregue una variante de V con protocolo "Ninguno" (P18).
  - Aviso `primerAyuno` (ID 320), fuera de `priority` y sin fila en Avisos (SPEC-313, CA-18): `/profile/notificaciones` en V y C lo cubre. La prueba no toca la política.
- **Lo que SPEC-310 agrega y la prueba debe cubrir** (`elena_app-spec310/specs/SPEC-310-coherencia-grasa-corporal.md:347-379`):
  - No agrega rutas.
  - Estado "repetir medidas" (medidas que dan un % de grasa no creíble), con `metabolicAge` y `ffmi` que pasan a poder ser nulos (`:373`). Lo leen Perfil, Composición corporal, Biométricos, Resultados, Objetivos y las gráficas de % de grasa.
  - Se propone que SPEC-310, en su rama, agregue una variante de C con medidas para repetir (P18).
- **Antes del build 1.0.1+92:** ver P17.

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. ¿Montar `ElenaApp` completo o solo el router con la configuración visual de la app?** → Por defecto: solo el router real, con la misma configuración visual que `ElenaApp` (`app.dart:246-299`). Los efectos de arranque de `ElenaApp` (`app.dart:48-59, 125-244`) necesitan canales nativos y no son pantallas. Riesgo: si alguien cambia `app.dart:246-299`, la copia de la prueba queda distinta. Se mitiga con un comentario en la prueba que apunta a esas líneas. Sacar esa configuración a una función compartida en `lib/` sería otra SPEC (toca `lib/`).
- **P2. ¿Desplazar cada pantalla hasta el final?** → Por defecto: sí, la lista principal hasta el final. Cuesta tiempo, pero sin eso las filas fuera de la vista no se construyen y un fallo en ellas no se ve.
- **P3. ¿La prueba compara con la sección 5 de la checklist?** → Por defecto: sí (CA-3). Así hay una sola lista, la del router, y la checklist no puede quedar atrasada. Si hoy no coinciden, se le muestra a Carlos la diferencia antes de cambiar la checklist.
- **P4. ¿Qué hacer si se activa `kRetosEnabled`?** → Por defecto: la prueba falla y pide clasificar `/retos` y `/retos/:code` como pantallas, con un código de reto sembrado en C.
- **P5. ¿Plan gratuito o Premium?** → Por defecto: V en Free y C en Premium, los dos con cobro habilitado (`billingEnabledProvider = true`). Así se abren los dos caminos del gating (SPEC-197) sin duplicar todo. Alternativa: correr los dos perfiles en los dos planes (el doble de tiempo).
- **P6. Reloj.** ¿Se acepta que la prueba dependa de la hora del día en las ramas que usan `DateTime.now()`? → Por defecto: sí, en esta SPEC. Historial relativo al momento de la prueba y ticker sustituido. Un reloj inyectable para toda la app queda como SPEC aparte después de la 1.0.2.
- **P7. ¿Variante C2 (ventana de comida abierta) para Hoy y Reloj?** → Por defecto: sí, solo para `/dashboard` y `/reloj`, porque la checklist pide los tres estados de Hoy.
- **P8. ¿Los desbordes cuentan como fallo? ¿Y con texto grande?** → Por defecto: con el texto a tamaño normal, sí cuentan. Con el texto más grande del sistema, no se prueba aquí: sigue en el recorrido manual de la checklist. Probar texto grande en automático daría muchos fallos existentes (SPEC-314, P4) y sería otra SPEC.
- **P9. ¿Otros tamaños de iPhone (SE de 375 × 667)?** → Por defecto: no. Solo 390 × 844, el `designSize` de la app.
- **P10. ¿Un indicador de carga que no termina cuenta como fallo?** → Por defecto: sí, salvo en `/splash` con la sesión cargando. Si alguna pantalla tiene un indicador permanente a propósito, se anota como excepción de la regla, con su motivo, en la prueba y en esta SPEC.
- **P11. ¿Un provider que falla cuenta como fallo aunque la pantalla muestre un mensaje de error bien hecho?** → Por defecto: sí. Con datos válidos, un error es una pantalla que no carga. Si un caso es un error esperado (p. ej. algo que la pantalla debe mostrar sin datos), se anota como excepción de la regla con su motivo.
- **P12. ¿Foto de perfil en C?** → Por defecto: no. Las imágenes de red se sustituyen por una imagen local vacía, y con foto la prueba solo comprobaría ese sustituto. La foto queda en el recorrido manual.
- **P13. ¿Tercer perfil: cuenta del sitio con formato canónico (`bio.*`, SPEC-84)?** → Por defecto: no en esta SPEC. Carlos pidió dos perfiles. Se propone como continuación, porque es un caso real de usuarios existentes del sitio.
- **P14. Si alguna pantalla no se puede montar sin tocar `lib/`, ¿qué se hace?** → Por defecto: se detiene la implementación y se le muestra a Carlos el caso con archivo:línea. Hoy no se ve ninguno: los accesos directos a Firebase fuera de providers están en acciones de botones (`calc_update_notice.dart:50`), en Retos oculto (`challenge_controller.dart:320`) o en el push de Retos, que no arranca con `kRetosEnabled = false` (`main.dart:139`).
- **P15. ¿Mover los dobles privados existentes (`_FakeScheduler`, `_FakeHealthSyncService`) a un soporte compartido y usarlos desde sus pruebas originales?** → Por defecto: no. Se copian al soporte nuevo y las pruebas originales no se tocan (CA-20). Unificarlos es un refactor aparte.
- **P16. Si el archivo pasa de 120 s, ¿cómo se agrupa?** → Por defecto: un montaje por estado y se navega de ruta en ruta con `router.go`, reiniciando la pila entre rutas. Es más rápido, pero un fallo puede venir de la ruta anterior, así que se conserva un montaje por caso en las rutas que fallen.
- **P17. ¿SPEC-316 debe estar en verde antes de compilar el build 1.0.1+92?** → Por defecto: **no**. El 92 es un hotfix para la revisión de Apple y ya tiene SPEC-314 probada. El montaje es grande (unos 40 sustitutos) y puede encontrar otras pantallas rotas que necesitarían su propia SPEC, lo que retrasaría el 92. El 92 sale con la excepción escrita de Carlos en el punto 2 del registro ("SPEC-316 no implementada; compensado con el recorrido manual de la sección 5 en sus dos pasadas"). SPEC-316 debe estar en verde **antes del primer build de la 1.0.2**, sin excepción. Si la prueba queda lista antes de compilar el 92, se corre igual, y cualquier fallo se le muestra a Carlos antes de enviar.
- **P18. ¿Las variantes de SPEC-313 ("Ninguno") y SPEC-310 ("repetir medidas") las agrega esta SPEC o cada una en su rama?** → Por defecto: cada una en su rama, como parte de su SPEC, después del merge de `fix/apple-1-4-1-fuentes`. Esta SPEC no escribe en esos worktrees y esos estados no existen en esta rama.
- **P19. ¿La SPEC se versiona antes del código?** → Por defecto: sí. `SPEC-316: SPEC aprobada` como primer commit, solo con este documento.
- **P20. Con cuenta nueva o perfil parcial, Política de privacidad y Términos llevan al onboarding** (`router_redirect.dart:73-76`). Si el onboarding enlaza a esas pantallas, la persona no podría leerlas antes de terminar. → Por defecto: la prueba fija el comportamiento actual y no lo cambia. Se le muestra a Carlos para que decida si abre una SPEC (requiere revisar desde dónde las enlaza el onboarding).

## Registro de verificación
Verificado el 29-nov-2026 en `fix/apple-1-4-1-fuentes`, con el arreglo de Objetivos de SPEC-322 ya en la rama (commit `da9dc4d`) y el recorrido completo en `d8fbc5c`. Archivo: `test/router/todas_las_pantallas_test.dart`: **267 pruebas**, todas en verde, `kExcepciones` vacía.

- **CA-12 (prueba de la prueba con Avisos): cumplido.** `git revert --no-commit 07623e7 c187d96` (sin commit). Con la reversión, `flutter test test/router/todas_las_pantallas_test.dart --plain-name "[V] /profile/notificaciones"` y lo mismo con `"[C] ..."` fallan, cada una con "excepción (al abrir): Null check operator used on a null value". Se restauró con `git revert --abort`. Con el código actual, las dos pasan (1 de 1 cada una) y `test/features/auth/presentation/notification_settings_screen_test.dart` pasa (9 de 9). Comprobado después: `git status --short` sin líneas y `git diff HEAD` vacío; HEAD sigue en `d8fbc5c`.
- **CA-14 (sin red): PENDIENTE DE CARLOS.** No se puede apagar la conexión de la Mac desde este entorno. Comando: con el Wi-Fi apagado, `flutter test test/router/todas_las_pantallas_test.dart`.
- **CA-15 (zona horaria): cumplido.** `TZ=UTC flutter test test/router/todas_las_pantallas_test.dart`: 267 de 267 en verde. `TZ=America/Bogota flutter test test/router/todas_las_pantallas_test.dart`: 267 de 267 en verde.
- **CA-16 (repetible): cumplido.** Tres corridas seguidas del archivo (zona de la Mac, UTC-5): 267 de 267 en verde las tres. Dentro de `flutter test` completo: 3007 pruebas en verde, 2 omitidas (las mismas 2 que ya había antes), con el archivo incluido.
- **CA-18 (tiempo): cumplido.** `time flutter test test/router/todas_las_pantallas_test.dart`: 20,9 a 21,9 s las tres corridas (23,0 s con `TZ=UTC`, 20,5 s con `TZ=America/Bogota`), contra el tope de 120 s. `flutter test` completo: 72,9 s.
- **Con el archivo de recorrido, `dart format` sin cambios y `flutter analyze --no-fatal-infos` con 26 avisos**, los mismos de antes (0 nuevos).

**Hallazgo (no cambia ningún resultado de arriba).** Corrido con `--plain-name` y con un caso `[S0]` como primer caso del proceso (por ejemplo `--plain-name "[S0] /login"`, o `"/goals/setup"` que incluye `[S0]`), el caso falla con "A RenderFlex overflowed by 156 pixels on the right" en la pantalla de inicio de sesión. En la corrida completa del archivo y con el filtro de un solo caso `[V]` o `[C]` (como en CA-12) no pasa. Parece una carrera de las fuentes locales en el primer caso del proceso. Hoy se evita corriendo el archivo entero; conviene revisarlo antes de que alguien use filtros por nombre con `[S0]`. Se le muestra a Carlos para decidir si abre un ajuste del montaje.

**Corrección (30-nov-2026, aprobada por Carlos).** Causa confirmada: `google_fonts` carga la fuente de forma asíncrona la primera vez que un texto la pide, y el primer caso del proceso se medía con la fuente de respaldo de flutter_test, más ancha. `prepararEntornoDePrueba` ahora llama a `FuentesLocales.precargar()`, que pide todas las variantes de Inter y Space Grotesk y espera `GoogleFonts.pendingFonts()` en `setUpAll`. Verificado: `--plain-name "[S0] /login"` (1/1), `"/goals/setup"` (5/5) y `"[V] /profile/notificaciones"` (1/1) pasan corridos solos; con la llamada quitada vuelve el desborde de 156 px (mutación). Con esto CA-16 se cumple también con filtros por nombre.

## Registro de excepciones
(Se llena al implementar, con la lista que apruebe Carlos. Vacío por defecto.)

---

## Plan técnico (orientativo, no es requisito)

**Archivos nuevos propuestos:**
- `test/router/todas_las_pantallas_test.dart`: la prueba del recorrido, la clasificación de rutas, la lista de excepciones y la comparación con la checklist.
- `test/router/todas_las_pantallas_detector_test.dart`: pruebas del detector con pantallas de prueba (pruebas 6 y 7).
- `test/router/_support/app_harness.dart`: montaje (overrides, configuración visual, superficie de 390 × 844 a 3×, reinicio de estado estático, detector de fallos).
- `test/router/_support/perfil_vacio.dart` y `perfil_completo.dart`: siembra de los perfiles en el `FakeFirebaseFirestore` y en SharedPreferences.
- `test/router/_support/fakes.dart`: doble del programador de avisos, dobles de Salud y del observador de Salud. Importa `test/features/billing/fake_billing_service.dart` y `test/features/fasting/_fixtures/fasting_fixtures.dart` sin cambiarlos.

**Providers de Firestore que se sustituyen** (cada uno con su clase real y el `FakeFirebaseFirestore`):
`appStateRepositoryProvider` (`lib/src/core/data/app_state_repository.dart:147`), `dailySummaryRepositoryProvider` (`analysis/data/daily_summary_repository_impl.dart:77`), `badgeRepositoryProvider` (`badges/data/badge_repository_impl.dart:56`), `challengeRepositoryProvider` (`challenges/data/challenge_repository.dart:72`), `nudgeRepositoryProvider` (`challenges/data/nudge_repository.dart:35`), `checkInRepositoryProvider` (`coaching/data/check_in_repository.dart:75`), `sleepRoutineRepositoryProvider` (`coaching/data/sleep_routine_repository.dart:71`), `postDataSourceProvider` (`content/application/post_providers.dart:13`), `exerciseProfileRepositoryProvider` (`exercise/data/exercise_profile_repository_impl.dart:51`), `exerciseRepositoryProvider` (`exercise/data/exercise_repository_impl.dart:98`), `fastingIntervalRepositoryProvider` (`fasting/data/fasting_interval_repository_impl.dart:106-111`), `gamificationRepositoryProvider` (`gamification/data/gamification_repository.dart:38`), `glucoseRepositoryProvider` (`glucose/data/glucose_repository_impl.dart:96`), `goalRepositoryProvider` (`goals/data/goal_repository.dart:99-100`), `hydrationRepositoryProvider` (`hydration/data/hydration_repository_impl.dart:72`), `metabolicCycleRepositoryProvider` (`metabolic_cycle/data/metabolic_cycle_repository_impl.dart:132-134`), `mealPlanRepositoryProvider` (`nutrition/data/meal_plan_repository_impl.dart:65`), `mealPresetRepositoryProvider` (`nutrition/data/meal_preset_repository_impl.dart:81`), `nutritionIntakeRepositoryProvider` (`nutrition/data/nutrition_intake_repository_impl.dart:73`), `nutritionDataSourceProvider` (`nutrition/data/nutrition_repository_impl.dart:111-112`), `biometricRepositoryProvider` (`progress/data/biometric_repository.dart:185-186`), `sleepRepositoryProvider` (`sleep/data/sleep_repository_impl.dart:190`), `restDayPolicyRepositoryProvider` (`streak/data/rest_day_policy_repository.dart:72`), `streakRepositoryProvider` (`streak/data/streak_repository_impl.dart:63`), `userProfileRepositoryProvider` (`shared/data/user_profile_repository_impl.dart:144-148`), `authRepositoryProvider` (`auth/providers/auth_providers.dart:20-22`), más `accountEmailServiceProvider` (`auth/data/account_email_service.dart:73`) y `appleAuthServiceProvider` (`auth/data/apple_auth_service.dart:174`) con `MockFirebaseAuth`. Rutas relativas a `lib/src/features/` salvo las que dicen otra cosa. La lista sale de buscar `FirebaseFirestore.instance` y `FirebaseAuth.instance` en `lib/` en 4d51dff. Al implementar se repite la búsqueda, por si algo cambió.

**Detector de fallos:**
- `ProviderObserver` con `providerDidFail` que guarda cada error en una lista del caso.
- Después de montar: `pump()` varias veces con duraciones fijas (no `pumpAndSettle`, que no termina con animaciones infinitas), hasta que no quede indicador de carga o hasta un máximo (p. ej. 10 × 200 ms).
- Luego, `scrollUntilVisible`/`drag` sobre el `Scrollable` principal hasta el final, con `pump()` entre pasos.
- Al final: `takeException()`, `find.byType(ErrorWidget)`, indicadores de carga, la lista del observador y la ubicación del router (`router.routerDelegate.currentConfiguration.uri`).
- Desmontar con `pumpWidget(const SizedBox())` y `pump()` para que flutter_test revise los temporizadores.

**Descubrimiento de rutas:** recorrer `router.configuration.routes` de forma recursiva, juntando el `path` de padres e hijos. Una ruta con `redirect` y sin `builder` ni `pageBuilder` es "solo redirige". Confirmar la API exacta en go_router 17 (`pubspec.yaml:22`).

**Casos:** un `testWidgets` por caso (estado × ruta), generado en un bucle, con nombre `"[C] /profile/notificaciones"`, para que el reporte del CI diga cuál falló. Aproximadamente 44 (S0) + 2 × 44 (S1, S2) + 2 × 47 (V, C, con pilares y redirecciones) + 2 (C2) + 3 (splash). Unos 230 casos. La mayoría son redirecciones baratas.

**Orden de commits** (en `fix/apple-1-4-1-fuentes`; cada uno con `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde; mensajes en español):
1. `SPEC-316: SPEC aprobada`. Solo este documento (P19).
2. `SPEC-316: montaje de la app para pruebas sin Firebase ni red`. El montaje, los dobles, los dos perfiles, el detector y sus pruebas (pruebas 6 y 7), más un solo caso de humo: `[V] /dashboard` abre.
3. `SPEC-316: todas las pantallas abren con perfil vacío y completo`. Descubrimiento y clasificación de rutas, comparación con la checklist y el recorrido completo (pruebas 1 a 5). Antes de este commit, Carlos revisa y aprueba la lista de excepciones si tiene algo. Se anota en "Registro de excepciones".
4. `SPEC-316: registro de verificación`. Solo esta SPEC, con los resultados de CA-12, 14, 15, 16 y 18.
5. Auditoría de qa-auditor sobre los commits 2 a 4. Si hay correcciones, van en commits `SPEC-316: …`.
6. Merges (no rebase) de `fix/apple-1-4-1-fuentes` en `spec-310-coherencia-grasa` y `spec-313-primer-ayuno`, y prueba en verde en cada una.

**Comandos para Carlos al terminar** (regla 6 de `CLAUDE.md`), propuesta:
```bash
cd ~/Proyectos/ElenaApp/elena_app
git checkout fix/apple-1-4-1-fuentes
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
time flutter test test/router/todas_las_pantallas_test.dart test/router/todas_las_pantallas_detector_test.dart
TZ=UTC flutter test test/router/todas_las_pantallas_test.dart
flutter test
# Build (solo si Carlos decide compilar; ver P17 y RELEASE_CHECKLIST.md):
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```


## Decisiones de aprobación (28-nov)
- Aprobada con los valores por defecto de P1–P20.
- P6 aceptado por ahora; el reloj inyectable queda como SPEC-320 (borrador aprobado para después de la 1.0.2, en `spec-310-coherencia-grasa`).
- `google_fonts` en las pruebas: descarga desactivada (`GoogleFonts.config.allowRuntimeFetching = false`) y fuentes locales incluidas como recurso de prueba, para que la prueba no dependa de la red.
- P20: **resuelta** por SPEC-318 (87c1474): las rutas legales se abren en todos los estados resueltos. La prueba de SPEC-316 nace con ese comportamiento.
- Se implementa en `fix/apple-1-4-1-fuentes` después del build 92; debe estar en verde antes del build 93 (RELEASE_CHECKLIST, punto 2).
