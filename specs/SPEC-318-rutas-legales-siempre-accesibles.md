# SPEC-318 — Rutas legales siempre accesibles

Estado: APROBADA (28-nov-2026) por Carlos, valores por defecto · Prioridad: ALTA (requisito de SPEC-319) · Versión: 1.0.2 (se implementa en `fix/apple-1-4-1-fuentes` después del build 92 y llega a la 1.0.2 por merge; P1)

Documento redactado en `elena_app-spec310` (rama `spec-310-coherencia-grasa`, HEAD bfd115c). Numeración: 310–312 y 318–320 en este worktree; 313, 315 y 317 (reservado) en `elena_app-spec313`; 314 y 316 en `elena_app` (rama `fix/apple-1-4-1-fuentes`). Relacionadas: SPEC-316 (prueba de todas las pantallas, P20), SPEC-319 (autorización de datos de salud, que enlaza la Política de privacidad desde el onboarding y depende de esta), SPEC-146 (`computeRedirect`), SPEC-77 (pantallas legales), SPEC-117 (comentario de `router_redirect.dart:66-68`).

## Decisiones de Carlos (28-nov)
1. **Verificado por Carlos:** el onboarding no muestra enlaces a Privacidad ni a Términos. Solo están en login y registro (`LegalFooter`, `lib/src/features/auth/presentation/widgets/legal_footer.dart`, usado en `login_screen.dart:204` y `register_screen.dart:187`), donde abren porque son rutas públicas y no hay sesión.
2. **Falla con sesión iniciada y perfil incompleto**, porque la regla que fuerza `/onboarding` se evalúa sin excluir las rutas legales.
3. **Alcance mínimo:** `/legal/privacy` y `/legal/terms` abren siempre (sin sesión, cuenta nueva, perfil parcial y perfil completo) y se puede volver al punto de origen, onboarding incluido.
4. **Pruebas** en `test/router/router_redirect_test.dart` con los cinco estados.
5. **Coordinar con SPEC-316**, que hoy fija el comportamiento actual (P20).
6. **Cómo llega:** el arreglo va en `fix/apple-1-4-1-fuentes` después del 92 y se fusiona (merge, no rebase) en `spec-310` y `spec-313`, o directamente en la rama de la 1.0.2. Se pidió proponer el valor por defecto (P1).
7. **Excepción al congelamiento:** hasta la 1.0.2 solo se trabaja en SPEC-314, 313 y 310. Esta SPEC es una excepción pedida por Carlos.

Todo lo demás es propuesta. Lo que Carlos no ha dicho va en "Preguntas abiertas", cada pregunta con su valor por defecto.

## Problema (verificado en `elena_app-spec310` y en `elena_app`, solo lectura)
- `computeRedirect` (`lib/src/router/router_redirect.dart:34-84`) evalúa las reglas en este orden:
  - `:46` marca `isLegalDoc` para `/legal/privacy` y `/legal/terms`, y `:47-52` las incluye en `isPublic`.
  - `:62-64`: sin cuenta, una ruta pública no redirige. **Sin sesión, las legales abren.**
  - `:69-71`: con cuenta, una ruta pública lleva a `/dashboard` o `/onboarding`, **salvo las legales** (`!isLegalDoc`). El comentario de `:66-68` explica que el usuario autenticado debe poder leerlas desde Perfil.
  - `:73-76`: si `account.needsOnboarding` (cuenta nueva o perfil parcial, `lib/src/features/auth/domain/app_account.dart:79-81`) y la ruta no es `/onboarding`, redirige a `/onboarding`. **Esta regla no excluye las legales.** Con cuenta nueva o perfil parcial, `/legal/privacy` y `/legal/terms` terminan en `/onboarding`.
- Las líneas 60-84 son idénticas en `elena_app` (rama `fix/apple-1-4-1-fuentes`) y en este worktree.
- Hoy no se nota porque nadie enlaza las legales desde el onboarding (decisión 1). SPEC-319 sí las va a enlazar desde el paso de autorización: sin esta SPEC, la persona tocaría "Leer la Política de privacidad" y volvería al onboarding sin poder leerla, justo antes de autorizar el uso de sus datos de salud.
- Todos los puntos que abren las legales usan `push`: `legal_footer.dart:38` y `:49`, `lib/src/features/auth/presentation/profile_sections_screens.dart:90` y `:95`. Las dos pantallas son de solo lectura, con textos locales (`lib/src/features/auth/domain/legal_text.dart`), y tienen `AppBar` con el botón atrás automático (`privacy_policy_screen.dart:19-31`).
- Las pruebas actuales cubren las legales solo en tres estados: cargando (`test/router/router_redirect_test.dart:51-57`), sin cuenta (`:77-83`) y perfil completo (`:136-142`), y solo `/legal/privacy`. Ningún caso prueba cuenta nueva o perfil parcial con una ruta legal, ni `/legal/terms`.
- SPEC-316 (`elena_app/specs/SPEC-316-todas-las-pantallas-abren.md:92`, fila "Legal", y P20 en `:292`) fija hoy que en S1 y S2 las legales terminan en `/onboarding`.

## Propósito
Que cualquier persona pueda leer la Política de privacidad y los Términos de uso en cualquier momento, también mientras hace el onboarding, y volver a donde estaba sin perder lo que ya respondió. Es la condición para que la autorización de SPEC-319 sea informada.

## Historias
- Como persona que se acaba de registrar, quiero leer la Política de privacidad desde el onboarding y volver al mismo paso, para decidir si autorizo el uso de mis datos con la información completa.
- Como Carlos, quiero una prueba que me avise si un cambio en el router vuelve a bloquear las páginas legales en algún estado de sesión.

## Alcance
1. `computeRedirect`: con la sesión resuelta, `/legal/privacy` y `/legal/terms` no redirigen en ningún estado de cuenta.
2. Pruebas puras en `router_redirect_test.dart` para las dos rutas en los cinco estados (P2).
3. Una prueba de navegación que comprueba que, desde el onboarding, se abre una legal y se vuelve al mismo paso con lo respondido intacto.
4. Actualizar SPEC-316 (tabla "Legal", CA-5 y P20) para que fije el comportamiento nuevo.

## Fuera de alcance
- **Agregar enlaces a las legales en el onboarding.** Lo hace SPEC-319, en el paso de autorización.
- **Legibilidad del `LegalFooter`** (11 pt en `textMuted`). Va en SPEC-319.
- El contenido de la Política y de los Términos, su tamaño de letra (`legal_screen_body.dart:49-53`, `:87-93`) y el título de 13 pt (`privacy_policy_screen.dart:20-26`).
- El estado "sesión cargando": las legales siguen yendo a `/splash` mientras Firebase hidrata la sesión (`router_redirect.dart:41-43`). Es la protección de SPEC-146 contra el "flash" de pantallas y no se toca.
- Enlaces profundos o universales a las legales, y un botón "Cerrar" cuando la legal es la única pantalla de la pila (P4).
- Cualquier otra ruta pública o privada, y las redirecciones de `/open*` (`app_router.dart:371-396`).
- Abrir las legales con `Navigator.push` en vez del router (alternativa descartada, ver "Plan técnico").

## Comportamiento esperado

Estados con los nombres de SPEC-316:

| Estado | `AppProfileStatus` | `/legal/privacy` y `/legal/terms` hoy | Después de SPEC-318 |
|---|---|---|---|
| Cargando | (sesión sin resolver) | `/splash` | `/splash` (sin cambio) |
| S0. Sin sesión | sin cuenta | abren | abren (sin cambio) |
| S1. Cuenta nueva | `newProfile` | `/onboarding` | **abren** |
| S2. Perfil parcial | `partialProfile` | `/onboarding` | **abren** |
| V y C. Perfil completo | `completeProfile` | abren | abren (sin cambio) |

Ninguna otra combinación de estado y ruta cambia.

## Criterios de aceptación

**CA-1. Cuenta nueva.** Con `AsyncData` de una cuenta `newProfile`, `computeRedirect` devuelve `null` para `/legal/privacy` y para `/legal/terms`.

**CA-2. Perfil parcial.** Lo mismo con una cuenta `partialProfile`.

**CA-3. Sin sesión y perfil completo, sin cambio.** Con `AsyncData(null)` y con una cuenta `completeProfile`, devuelve `null` para las dos rutas (hoy solo se prueba `/legal/privacy`).

**CA-4. Cargando, sin cambio.** Con `AsyncLoading`, devuelve `/splash` para las dos rutas.

**CA-5. Solo las dos rutas exactas.** Con cuenta nueva y con perfil parcial, `/legal`, `/legal/otra` y `/dashboard` siguen terminando en `/onboarding`; `/login` y `/register` también; `/onboarding` sigue devolviendo `null`.

**CA-6. Volver al onboarding sin perder lo respondido.** En una prueba de widgets con un `GoRouter` cuyo `redirect` llama al `computeRedirect` real y con una cuenta `partialProfile`:
1. la app está en `/onboarding`, en una pantalla de prueba que guarda un valor en su `State` (p. ej. "paso 3");
2. se hace `push('/legal/privacy')`: la ubicación pasa a ser `/legal/privacy` y se ve la `PrivacyPolicyScreen` real;
3. se toca el botón atrás del `AppBar`: la ubicación vuelve a `/onboarding` y la pantalla de prueba conserva "paso 3" (es el mismo `State`, no uno nuevo).
Lo mismo con `/legal/terms` y `TermsOfServiceScreen`, y lo mismo con una cuenta `newProfile`.

**CA-7. Volver desde login y desde Perfil, sin cambio.** En la misma prueba: sin sesión, `push('/legal/terms')` desde `/login` y atrás vuelve a `/login`; con perfil completo, `push('/legal/privacy')` desde `/profile/ayuda` y atrás vuelve a `/profile/ayuda`.

**CA-8. El router reevalúa mientras se lee.** Con la Política abierta sobre el onboarding (CA-6, paso 2), si la sesión emite una cuenta parcial distinta (el `refreshListenable` dispara el `redirect`, `app_router.dart:91-101`), el redirect se invoca de nuevo y la ubicación y la pila no cambian: la persona sigue en `/legal/privacy`. *(Ajuste tras auditoría, 49274b9)* Con go_router 17.2.0 la reevaluación evalúa el redirect sobre la ubicación base (`/onboarding`), no sobre la ruta apilada con push; por eso la garantía de que `computeRedirect` devuelve `null` para las legales vive en CA-1, CA-2 y CA-5 (pruebas puras) y en CA-6 (navegación). Una emisión de la misma cuenta no notifica, porque `AppAccount` es Equatable.

**CA-9. SPEC-316 fija el comportamiento nuevo.** Ver "Coordinación con SPEC-316".

**CA-10. Pruebas existentes intactas.** Los 18 casos actuales de `router_redirect_test.dart` pasan sin modificar ninguno.

## Coordinación con SPEC-316
Cambios en `elena_app/specs/SPEC-316-todas-las-pantallas-abren.md` (los hace el commit 1 de esta SPEC, en su rama):
- **Fila "Legal" de la tabla de clasificación (`:92`):** pasa a "Abren en S0, S1, S2, V y C (SPEC-318). Con la sesión cargando van a `/splash`."
- **CA-5 (`:163`):** se quitan "las legales" de la lista de rutas que terminan en `/onboarding` y se agrega "Las legales abren sin fallo en S1 y S2".
- **CA-4 (`:161`):** sin cambio (ya dice que las legales abren en S0).
- **P20 (`:292`):** se marca resuelta: "~~…~~ Resuelta por SPEC-318".
- **Si la prueba de SPEC-316 ya está en el repo** cuando se implemente esta SPEC, su expectativa para `[S1]` y `[S2]` en `/legal/privacy` y `/legal/terms` cambia de "termina en `/onboarding`" a "abre sin fallo" **en el mismo commit** que cambia `computeRedirect` (commit 3). Es el único cambio en pruebas existentes que permite esta SPEC, porque el comportamiento cambia a propósito. Si todavía no está, la prueba de SPEC-316 se escribe ya con el comportamiento nuevo.
- `docs/RELEASE_CHECKLIST.md` sin cambio: la sección 5 ya lista las dos rutas (`:111-112`) sin decir en qué estados.

## Casos borde
- **El perfil se completa mientras se lee** (por ejemplo, desde otro dispositivo): la legal sigue abierta; al volver, `/onboarding` redirige a `/dashboard` por la regla de `router_redirect.dart:79-81`. Es el comportamiento correcto.
- **Se cierra la sesión mientras se lee** (token revocado, otra sesión borró la cuenta): la legal sigue abierta porque es pública sin sesión; al volver, `/onboarding` redirige a `/login`.
- **Cambio de cuenta:** no aplica. `computeRedirect` es pura y solo mira el estado de la cuenta actual.
- **Sin red:** los textos legales son constantes locales (`legal_text.dart:27`, `:183`), así que abren sin conexión en todos los estados.
- **La app se cierra con la legal abierta:** al volver a abrirla arranca en `/splash` y va al destino de su estado, no a la legal. Sin cambio.
- **Doble toque en un enlace:** se apilan dos legales iguales y hay que tocar atrás dos veces. Es el comportamiento actual de `push` y no se cambia aquí.
- **Zona horaria y varios ciclos el mismo día:** no aplican; no hay lógica de tiempo.
- **Usuarios existentes:** no cambia ningún dato ni ningún campo de Firestore.

## Restricciones
- **Legibilidad 55+:** no cambia ningún texto visible.
- **Coherencia con el sitio:** el sitio tiene sus propias páginas legales; no se tocan. No cambia ningún cálculo de salud.
- **Datos de salud:** no se leen ni se guardan datos.
- **Congelamiento:** excepción pedida por Carlos. El cambio en `lib/` es una sola función pura.

## Pruebas requeridas
1. `test/router/router_redirect_test.dart`: grupo nuevo "SPEC-318 — rutas legales en los cinco estados" con CA-1 a CA-5 (las dos rutas en cada estado y los casos negativos).
2. `test/router/legal_routes_navigation_test.dart` (nuevo): CA-6, CA-7 y CA-8.
3. Si ya existe, la prueba de SPEC-316 con la expectativa nueva para S1 y S2 (CA-9).

## Protocolo de no regresión
1. Antes de tocar `lib/`: `flutter test` completo en verde y número de pruebas anotado.
2. Commit 2 (caracterización) en verde **sin** tocar `lib/`: fija todo lo que no debe cambiar (CA-3, CA-4, CA-5).
3. Commit 3: solo cambia el orden de las reglas en `computeRedirect`. Las pruebas del commit 2 y los 18 casos existentes siguen en verde sin modificarse.
4. `git diff --stat` del commit 3 en `lib/`: solo `lib/src/router/router_redirect.dart`.
5. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.
6. Revisión de qa-auditor sobre los commits 2 y 3.
7. Después de cada merge (P1), `flutter test` en verde en `spec-310` y en `spec-313`.

## Archivos afectados
- `lib/src/router/router_redirect.dart`: orden de reglas y comentario de cabecera (`:25-33`).
- `test/router/router_redirect_test.dart`: grupo nuevo; los casos actuales no cambian.
- `test/router/legal_routes_navigation_test.dart`: nuevo.
- `specs/SPEC-316-todas-las-pantallas-abren.md`: secciones de "Coordinación con SPEC-316".
- La prueba de SPEC-316, solo si ya existe (expectativa de S1 y S2 en las dos legales).
- `specs/SPEC-318-rutas-legales-siempre-accesibles.md` (este documento).
- **No cambian:** `app_router.dart`, las pantallas legales, `LegalFooter`, `docs/RELEASE_CHECKLIST.md`, Firestore, el sitio.

## Orden de commits (en `fix/apple-1-4-1-fuentes`, después de `chore(release): bump build number a 92`)
1. `SPEC-318: SPEC aprobada` — este documento (copiado a esa rama, P5) y los cambios de SPEC-316 de "Coordinación".
2. `SPEC-318: pruebas de caracterización de las rutas legales` — CA-3, CA-4 y CA-5. En verde sin tocar `lib/`.
3. `SPEC-318: las rutas legales abren con cuenta nueva o perfil parcial` — cambio en `computeRedirect`, pruebas CA-1, CA-2, CA-6, CA-7, CA-8 y, si existe, la expectativa nueva en la prueba de SPEC-316.
4. Auditoría de qa-auditor. Correcciones, si hay, en commits `SPEC-318: …`.
5. Merge (no rebase) de `fix/apple-1-4-1-fuentes` en `spec-310-coherencia-grasa` y en `spec-313-primer-ayuno`; `flutter test` en verde en cada una. En `spec-310`, este merge va **antes** del primer commit de código de SPEC-319.

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. ¿Dónde se implementa?** → Por defecto: en `fix/apple-1-4-1-fuentes`, después del commit del build 92, y llega a la 1.0.2 con merge (no rebase) en `spec-310` y `spec-313`. Motivos: (a) es el mismo camino de SPEC-314 y SPEC-316; (b) SPEC-316 vive en esa rama y su P20 se resuelve allí mismo, sin que la prueba de SPEC-316 y el router lleguen a la 1.0.2 con expectativas distintas; (c) `router_redirect.dart` es igual en las tres ramas, así que el merge no tiene conflictos; (d) si Apple pide un build 93, el arreglo ya está en la rama del hotfix. Alternativa: hacerlo directo en `spec-310`; entonces SPEC-316 tendría que cambiar su expectativa al fusionarse, y `spec-313` lo recibiría solo cuando se fusionen las ramas de la 1.0.2.
- **P2. ¿Cuáles son "los cinco estados"?** → Por defecto: los de SPEC-316, S0, S1, S2, V y C. En la prueba pura, V y C son la misma entrada (`completeProfile`), así que `router_redirect_test.dart` prueba sin sesión, cuenta nueva, perfil parcial y perfil completo, y además "cargando" como quinto caso para fijar que no cambia. V y C por separado los cubre la prueba de SPEC-316.
- **P3. ¿Las legales deben poder abrirse también con la sesión cargando?** → Por defecto: no. Ese estado dura de 200 a 500 ms en el arranque (comentario de `router_redirect.dart:7-11`) y no hay ningún enlace visible en ese momento.
- **P4. Si la legal es la única pantalla de la pila (sin pantalla a la que volver), ¿se agrega un botón "Cerrar"?** → Por defecto: no en esta SPEC. Hoy todas las entradas usan `push`, así que siempre hay una pantalla debajo. Si se agregan enlaces profundos a las legales, ese caso va en su SPEC.
- **P5. El documento está en `elena_app-spec310`. ¿Dónde se versiona?** → Por defecto: en la rama donde se implementa (`fix/apple-1-4-1-fuentes`, commit 1) y llega a `spec-310` con el merge. La copia de borrador de este worktree no se commitea en `spec-310`, para que no haya dos versiones del mismo archivo al fusionar.
- **P6. ¿Hace falta implementarla aunque SPEC-319 no salga en la 1.0.2?** → Por defecto: sí. El cambio es pequeño y deja el comentario de `router_redirect.dart:66-68` ("debe poder leerlas el usuario autenticado") cumplido para todos los estados.

---

## Plan técnico (orientativo, no es requisito)
- En `computeRedirect`, justo después de la regla "sin cuenta" (`:62-64`), agregar `if (isLegalDoc) return null;`. Así la excepción queda antes de la regla de rutas públicas (`:69-71`) y de la del onboarding (`:73-76`), y la condición `!isLegalDoc` de `:69` se puede dejar o simplificar. Actualizar la lista de reglas del comentario de cabecera (`:25-33`) con la nueva regla y su motivo (SPEC-318).
- **Alternativa descartada:** abrir las legales con `Navigator.of(context).push(MaterialPageRoute(...))`, como hace `openAllScientificSources` (`lib/src/features/science/presentation/widgets/sources_footer.dart:36-43`), que no pasa por el `redirect`. Funcionaría, pero deja el router con una regla equivocada y cada pantalla nueva tendría que recordarlo.
- Prueba de navegación: `GoRouter` mínimo con `/onboarding` (pantalla de prueba con estado), `/login`, `/profile/ayuda`, `/legal/privacy` y `/legal/terms` (pantallas reales), `redirect` con `computeRedirect` y un `ValueNotifier<AsyncValue<AppAccount?>>` como `refreshListenable` para CA-8. Sin Firebase, sin red y sin el montaje de SPEC-316.

**Comandos para Carlos al terminar** (regla 6 de `CLAUDE.md`), propuesta:
```bash
cd ~/Proyectos/ElenaApp/elena_app
git checkout fix/apple-1-4-1-fuentes
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test test/router/router_redirect_test.dart test/router/legal_routes_navigation_test.dart
flutter test
# Merge a la 1.0.2 (P1):
cd ~/Proyectos/ElenaApp/elena_app-spec310 && git merge --no-ff fix/apple-1-4-1-fuentes && flutter test
cd ~/Proyectos/ElenaApp/elena_app-spec313 && git merge --no-ff fix/apple-1-4-1-fuentes && flutter test
# Build (solo si Carlos decide compilar; ver docs/RELEASE_CHECKLIST.md):
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```
