# SPEC-320 — Reloj inyectable para pruebas

Estado: APROBADA (28-nov-2026) por Carlos para después de la 1.0.2 · Prioridad: MEDIA (deuda técnica) · Versión: sin asignar (fuera del congelamiento; se prioriza después de la 1.0.2, P8)

Documento redactado en `elena_app-spec310` (rama `spec-310-coherencia-grasa`, HEAD bfd115c). Numeración: 310–312 y 318–320 en este worktree; 313, 315 y 317 (reservado) en `elena_app-spec313`; 314 y 316 en `elena_app`. Relacionadas: SPEC-316 (sección "Reloj" y P6: la prueba de todas las pantallas depende hoy de la hora real), SPEC-60 (factories puras, `scripts/check_pure_factories.sh`), SPEC-138 (fuente única del límite del día), SPEC-149 (día metabólico), SPEC-72.9 (reloj inyectado en el constructor del estado metabólico), auditoría B-21 (retiro de tickers sin uso). Base senior, regla 3 ("Nada oculto").

## Decisiones de Carlos (28-nov)
1. SPEC-316 aceptó **por ahora** que su prueba dependa de la hora real (`elena_app/specs/SPEC-316-todas-las-pantallas-abren.md:146-151` y P6 en `:278`), porque hay unas 283 llamadas a `DateTime.now()` en `lib/`.
2. Proponer cómo introducir un reloj inyectable (provider de reloj o paquete `clock`) **de forma incremental**.
3. **Módulos primero:** ayuno, día metabólico y ventana de comida.
4. Decir **cómo medir el avance** y **cómo evitar regresiones**.
5. Verificar el conteo actual en este worktree.
6. BORRADOR sin versión: fuera del congelamiento, se prioriza después de la 1.0.2.

Todo lo demás es propuesta. Lo que Carlos no ha dicho va en "Preguntas abiertas", cada una con su valor por defecto.

## Problema (verificado en `elena_app-spec310`, bfd115c)

### Conteo
- **283 líneas con `DateTime.now()` en 152 archivos de `lib/`.** Es el mismo número que SPEC-316 midió en `elena_app` (4d51dff).
  - **37 líneas en 30 archivos son comentarios** (empiezan con `//`), por ejemplo `day_boundary_resolver.dart:7` y `:19`, o `metabolic_cycle_resolver.dart:4`, que dicen justamente que ese código *no* llama a `DateTime.now()`.
  - 1 está en un `.md` (`lib/src/core/orchestrator/IMPLEMENTATION_NOTES.md`).
  - Quedan **unas 245 líneas de código**. El número exacto lo fija la prueba de la fase 0 (CA-1).
- Además leen la hora real sin pasar por `DateTime.now()`:
  - `tz.TZDateTime.now(tz.local)` en `lib/src/core/services/notification_scheduler.dart:522` y `notification_service_mobile.dart:779`;
  - `DateTime.now` como valor por defecto de una función en `coaching_fatigue_notifier.dart:74`, `health_auto_sync_controller.dart:118` y `health_import_service.dart:132`.
- **14 archivos de `domain/`** tienen coincidencias (el número que anota `docs/base-senior/SKILL.md`, "Deuda existente"), pero en 4 solo son comentarios (`exercise/domain/exercise_load_calculator.dart`, `exercise/domain/weekly_exercise_plan.dart`, `metabolic_cycle/domain/metabolic_cycle_resolver.dart`, `sleep/domain/sleep_quality_calculator.dart`). **10 leen la hora de verdad**; el que más, `streak/domain/streak_engine.dart`, con 8 líneas de código (`:130`, `:209`, `:456`, `:476`, `:510`, `:544`, `:572`, `:654`) y un comentario (`:117`).

### Por qué `withClock` no sirve hoy
El paquete `clock` está en el proyecto solo como dependencia transitiva (`pubspec.lock:172-178`); no está en `pubspec.yaml` y `lib/` no lo importa. `withClock` y el tiempo falso de `testWidgets` cambian lo que devuelve `clock.now()`, no `DateTime.now()`. Por eso SPEC-316 no puede fijar la hora (`SPEC-316:149`).

### Ya hay seis formas distintas de inyectar la hora, y ninguna común
1. Parámetro `now` en funciones puras: `DayBoundaryResolver` (`lib/src/core/services/day_boundary_resolver.dart:19`), `metabolic_day_reminders.dart:17`, `metabolic_cycle_resolver.dart:4`, el constructor del estado metabólico (`metabolic_state_provider.dart:109`, SPEC-72.9).
2. Parámetro opcional con respaldo real: `asOf ?? DateTime.now()` (`streak_engine.dart:130`, `:209`, `:654`) y `now ?? DateTime.now()` (`pending_action_queue.dart:183`).
3. Constructor con fecha fija: `CheatDayNotifier.withClock` (`nutrition/application/cheat_day_notifier.dart:93`), usado en `test/features/nutrition/application/cheat_day_notifier_test.dart:66-96`.
4. Función `DateTime Function()` inyectable (los tres archivos de arriba).
5. El valor del pulso de 10 s: `metabolic_state_provider.dart:41` y `next_meal_provider.dart:59`, con `DateTime.now()` de respaldo.
6. Nada: el resto.

### El "único ticker" no es único
- `metabolicPulseProvider` se presenta como "el ÚNICO ticker de la aplicación" (`lib/src/core/providers/ticker_providers.dart:11-25`) y emite `DateTime.now()` cada 10 s.
- Pero cuatro widgets de Hoy tienen su propio `Timer.periodic` de 1 s que lee `DateTime.now()`: `fasting_countdown_panel.dart:90-96` y `:428-434`, `fasting_hero_display.dart:46` y `:96-98`, `live_fasting_clock.dart:94` y `:111-113`.
- `eating_window_provider.dart:49-51` escucha el pulso pero no usa su valor: vuelve a llamar a `DateTime.now()`.

### Módulos prioritarios (líneas de código, sin comentarios)
| Módulo | Archivos y líneas | Líneas |
|---|---|---|
| **Ayuno** | `fasting/application/fasting_notifier.dart:105, 170, 214, 287, 307, 354, 394, 509, 598, 657`; `fasting_history_provider.dart:52`; `fasting/data/fasting_interval_repository_impl.dart:85`; `fasting/data/mappers/fasting_interval_mapper.dart:38` | 13 |
| **Ventana de comida y relojes de Hoy** | `core/providers/ticker_providers.dart:24`; `fasting/application/eating_window_provider.dart:51`; `nutrition/application/next_meal_provider.dart:59`; `dashboard/presentation/widgets/fasting_countdown_panel.dart:90, 96, 428, 434`; `fasting_hero_display.dart:46, 98`; `live_fasting_clock.dart:94, 113` | 11 |
| **Día metabólico** | `metabolic_cycle/application/metabolic_cycle_bootstrap_provider.dart:81, 82`; `metabolic_cycle_evaluator_provider.dart:47, 99, 371`; `metabolic_cycle_providers.dart:145`; `core/services/daily_reset_service.dart:35, 94`; `core/engine/metabolic_state_provider.dart:41`; `dashboard/presentation/widgets/metabolic_day_widgets.dart:55, 132, 265, 454, 490, 533`; `circadian_clock.dart:151` | 16 |
| **Total prioritario** | | **40** (≈16 % de las líneas de código) |

### Consecuencia
Ninguna prueba puede decir "son las 23:50 y el ayuno empezó hace 15 h" y después "pasaron 20 minutos". Las ramas que dependen de la hora del día (fondo de día o noche, reloj circadiano, límite del día metabólico, ventana de comida) cambian según cuándo se corra la prueba. Es el riesgo que SPEC-316 aceptó (`SPEC-316:150`).

## Propósito
Que el código de Elena lea la hora de un solo lugar que las pruebas pueden fijar y adelantar, empezando por ayuno, día metabólico y ventana de comida, sin cambiar nada de lo que ve la persona. Así las pruebas de esos módulos y la de SPEC-316 dejan de depender de la hora en que se corren.

## Historia
- Como Carlos, quiero que una prueba pueda poner la app a las 23:50 con un ayuno en curso y avanzar 20 minutos, para saber que Hoy, el reloj y el día metabólico funcionan al cruzar la medianoche sin esperar a que sea medianoche.

## Alcance
1. **Una sola fuente de hora** para la app (P1; por defecto, el paquete `clock` en el borde y `now` como parámetro en el dominio).
2. **Fase 0, red y medida:** la dependencia, una prueba de trinquete que cuenta las lecturas de hora real por archivo y no deja que suban, y un soporte de pruebas para fijar y adelantar la hora.
3. **Fases 1 a 3:** cambiar la fuente de hora en los 40 lugares de los módulos prioritarios, con pruebas de caracterización antes de cada fase.
4. **Fase 4:** los 10 archivos de `domain/` que leen la hora pasan a recibir `now` como parámetro.
5. **Fases siguientes:** el resto, por módulo, cuando Carlos las priorice.

## Fuera de alcance
- **Cambiar cualquier comportamiento.** Es una reestructuración: la app hace lo mismo con la misma hora. Si una prueba de caracterización encuentra un error, se anota y va a su propia SPEC; no se arregla aquí.
- Cambiar la política de zona horaria, el límite del día o cómo se guardan las fechas en Firestore (`serverTimestamp` sigue igual).
- Unificar los `Timer.periodic` de los widgets con el pulso (P5).
- `Random`, `Uuid` y otros efectos ocultos de la regla 3 (P11).
- El sitio `Web_Site`.
- Hacer independiente de la hora la prueba de SPEC-316 de una vez; se hace por partes (P7).
- `Stopwatch`, duraciones y animaciones.

## Opciones para la fuente de hora (P1)
| | A. Provider de Riverpod (`relojProvider`) | B. Paquete `clock` (`clock.now()`) | **C. Mixta (por defecto)** |
|---|---|---|---|
| Cómo | Un provider que devuelve el reloj; se sustituye en pruebas con `overrides` | `clock.now()` en vez de `DateTime.now()`; en pruebas, `withClock` o el tiempo falso de `testWidgets` | Dominio: recibe `now` como parámetro (regla 3). Borde (providers, notifiers, widgets, servicios): `clock.now()`. El pulso emite `clock.now()` |
| Llega a widgets con `Timer` propio y a código estático | Solo si tienen `ref` | Sí | Sí |
| El tiempo avanza con `tester.pump` | No, hay que avanzarlo a mano | Sí, a confirmar en la fase 0 (CA-2) | Sí |
| Explícito | Sí | No (usa la zona actual) | En el dominio sí; en el borde no, pero el borde es donde la regla 3 manda leer la hora |
| Cambio por línea | Hay que conseguir `ref` | Una línea | Una línea en el borde; firma nueva en el dominio |
| Dependencia nueva | Ninguna | `clock` (Dart puro, del equipo de Dart, ya en `pubspec.lock` como transitiva) | Igual que B |

Motivo del valor por defecto: con C, el cambio en los 40 lugares prioritarios es mecánico y revisable, funciona también en los cuatro widgets con su propio `Timer`, y las pruebas pueden adelantar la hora con `pump`. El dominio queda explícito, que es lo que pide la regla 3. Costo de la dependencia (regla 11): un paquete pequeño, mantenido por el equipo de Dart y que ya se descarga hoy.

## Fases
Cada fase es una serie de commits `SPEC-320: …`. Ninguna cambia lo que ve la persona.

**Fase 0. Red y medida** (sin cambiar el comportamiento de `lib/`).
- `clock` como dependencia directa en `pubspec.yaml`.
- **Prueba de trinquete** en `test/`: recorre `lib/**/*.dart` (sin `.g.dart` ni `.freezed.dart`), cuenta por archivo las líneas de código (no comentarios) con `DateTime.now(`, `DateTime.now` como valor, `TZDateTime.now(` y `DateTime.timestamp(`, y compara con una línea base escrita en el repo.
  - Si un archivo sube o aparece uno nuevo: falla con "lib/…/x.dart:NN lee la hora real. Usa clock.now() en el borde o recibe `now` como parámetro (SPEC-320)".
  - Si un archivo baja y la línea base no se actualizó: falla con "x.dart bajó de N a M: actualiza la línea base" (P4). Así el avance queda escrito.
  - Falla si algún archivo de `domain/` importa `package:clock`.
  - Imprime el total y el total por módulo.
- **Soporte de pruebas:** una función para correr una prueba a una hora fija que avanza con `pump`, y una prueba que demuestra que funciona (CA-2).

**Fase 1. Pulso y relojes de Hoy (ventana de comida).** `ticker_providers.dart:24`, los cuatro widgets con `Timer` propio, `eating_window_provider.dart:51` (que pasa a usar el valor del pulso) y el respaldo de `next_meal_provider.dart:59`.

**Fase 2. Ayuno.** `fasting_notifier.dart` (10 líneas), `fasting_history_provider.dart`, `fasting_interval_repository_impl.dart` y `fasting_interval_mapper.dart`.

**Fase 3. Día metabólico.** `metabolic_cycle/application/*` (6), `daily_reset_service.dart` (2), el respaldo de `metabolic_state_provider.dart:41`, `metabolic_day_widgets.dart` (6) y `circadian_clock.dart`.

**Fase 4. Dominio.** Los 10 archivos de `domain/` que leen la hora reciben `now` como parámetro; sus llamadores (ya en el borde) pasan `clock.now()`. Las firmas con `asOf ?? DateTime.now()` pasan a `now` obligatorio cuando todos los llamadores lo pasen.

**Fases siguientes (una por módulo, cuando Carlos las priorice):** análisis, nutrición, sueño, hidratación, ejercicio, coaching, avisos (`notification_scheduler.dart`, `TZDateTime.now`), Apple Salud, Watch, cobro, retos, el resto. Orden por defecto: de más a menos líneas según la prueba de trinquete.

Las costuras que ya existen (`CheatDayNotifier.withClock`, las funciones `DateTime Function()`, `asOf`) se conservan en su fase con el valor por defecto cambiado a `clock.now()`, para que sus pruebas actuales no cambien (P6).

## Cómo se mide el avance
- **La prueba de trinquete es la medida.** Su línea base dice cuántas lecturas de hora real quedan por archivo. Cada commit que migra algo baja la línea base en el mismo commit.
- **Tabla "Registro de avance"** al final de esta SPEC: fecha, commit, total, total de los módulos prioritarios y de `domain/`.
- **Metas:** después de la fase 3, 0 en los módulos prioritarios (40 → 0); después de la fase 4, 0 en `domain/`; al final, 0 en todo `lib/`.

## Cómo se evitan regresiones
1. **La prueba de trinquete** impide que vuelvan a aparecer lecturas de hora real, en `flutter test` y en el CI, sin depender de la memoria de nadie.
2. **Pruebas de caracterización antes de cada fase**, a horas fijas y con el soporte de la fase 0: deben pasar antes y después del cambio sin modificarse. Casos mínimos para ayuno, ventana y día metabólico:
   - ayuno en curso a las 23:50 que cruza la medianoche al avanzar 20 minutos;
   - ayuno que empezó ayer;
   - dos ciclos cerrados el mismo día;
   - ventana de comida que abre y que cierra justo en el minuto previsto;
   - límite del día metabólico a la hora de despertar;
   - las mismas pruebas con `TZ=UTC` y `TZ=America/Bogota`.
3. **Un commit, una intención:** los commits de migración solo cambian la fuente de la hora; nunca un comportamiento.
4. **Mientras la migración está a medias,** una prueba con hora fija solo puede comprobar módulos ya migrados. Si una pantalla mezcla un módulo migrado con uno sin migrar, la prueba de esa pantalla espera a que los dos estén migrados.
5. El build que incluya una fase de ayuno o de día metabólico pasa por el recorrido manual de la sección 5 de `docs/RELEASE_CHECKLIST.md` (Hoy sin ayuno, con ayuno en curso y con ventana de comida).

## Criterios de aceptación

**CA-1. Trinquete.** Con la línea base de la fase 0, la prueba pasa. Agregar en local `final x = DateTime.now();` en cualquier archivo de `lib/` la hace fallar con el archivo y la línea. Agregar la misma frase en un comentario no la hace fallar. Quitar una lectura sin actualizar la línea base la hace fallar con la instrucción. El total que imprime se anota en "Registro de avance" como punto de partida.

**CA-2. Hora fija que avanza.** En una prueba de widgets que empieza el 10-mar-2026 a las 23:50 hora local, `clock.now()` devuelve esa hora; después de `tester.pump(const Duration(minutes: 20))`, devuelve el 11-mar-2026 a las 00:10. Pasa con `TZ=UTC` y con `TZ=America/Bogota`.

**CA-3. Módulos prioritarios en cero.** Al terminar la fase 3, la línea base vale 0 en todos los archivos de la tabla "Módulos prioritarios".

**CA-4. Sin cambio de comportamiento.** Las pruebas de caracterización de cada fase se escriben y pasan **antes** del cambio, y pasan sin modificarse **después**. `flutter test` completo tiene las mismas pruebas de antes más las nuevas, todas en verde.

**CA-5. Hoy determinista.** Después de la fase 1, una prueba de widgets de los relojes de Hoy (`fasting_countdown_panel`, `fasting_hero_display`, `live_fasting_clock`) con un ayuno que empezó 15 h antes de la hora fija muestra el mismo tiempo transcurrido en tres corridas seguidas, y avanza un minuto con `pump` de un minuto.

**CA-6. Dominio explícito.** Después de la fase 4, ningún archivo de `domain/` lee la hora real ni importa `package:clock` (lo comprueba la prueba de trinquete).

**CA-7. La app real no cambia.** En la app, `clock.now()` sin sustituir devuelve la hora del sistema. Verificación manual en el iPhone, una vez por fase de ayuno o de día metabólico: el temporizador del ayuno, la ventana de comida y el día metabólico se ven igual que en el build anterior (anotado en "Registro de verificación").

**CA-8. SPEC-316.** Después de la fase 3, la prueba de SPEC-316 abre `/dashboard` y `/reloj` además a tres horas fijas (P7).

## Casos borde
- **Medianoche y ayuno que cruza el día:** casos de caracterización obligatorios (sección "Cómo se evitan regresiones").
- **Varios ciclos el mismo día:** caso de caracterización.
- **Zona horaria:** `tzOffsetMinutes` se calcula del mismo instante que devuelve el reloj (hoy `fasting_notifier.dart:354` y `metabolic_cycle_bootstrap_provider.dart:82` llaman dos veces a la hora real en la misma operación; al migrarlos, una sola lectura). Las pruebas corren en las dos zonas.
- **Cambio de horario de verano** (personas fuera de Colombia): sin cambio de comportamiento; si una prueba de caracterización lo muestra mal, va a su SPEC.
- **La app vuelve del segundo plano:** los `Timer` se reanudan y leen la hora del reloj; mismo comportamiento.
- **Avisos programados con `timezone`:** `TZDateTime.now(tz.local)` no usa `clock`; al migrar se construye desde `clock.now()` en la zona local (fase de avisos).
- **Fechas del servidor:** `serverTimestamp` no cambia.
- **Cambio de cuenta y sin red:** no aplican; la fuente de hora no depende de la cuenta ni de la red.
- **Usuarios existentes:** ningún dato cambia.

## Restricciones
- **Legibilidad 55+:** no cambia ningún texto visible.
- **Coherencia con el sitio:** no cambia ningún cálculo de salud (IMR, % de grasa, día metabólico, regla 3 de `CLAUDE.md`).
- **Datos de salud:** las pruebas usan datos ficticios y sin Firebase real.
- **Deuda en bloque:** esta SPEC es la autorización que pide la base senior ("Pagar deuda en bloque requiere una SPEC propia aprobada por Carlos, con red de seguridad"). Cada fase empieza por su red de seguridad.
- **Congelamiento:** no se trabaja antes de que Carlos la priorice después de la 1.0.2.

## Pruebas requeridas
1. Prueba de trinquete (CA-1, CA-6).
2. Soporte de hora fija y su prueba (CA-2).
3. Caracterización por fase (CA-4), en los archivos de prueba de cada módulo.
4. Relojes de Hoy deterministas (CA-5).
5. Variantes horarias de SPEC-316 (CA-8).
6. Manuales: CA-7.

## Protocolo de no regresión
1. Antes de cada fase: `flutter test` completo en verde y número de pruebas anotado.
2. Commit de caracterización en verde **sin** tocar `lib/`; después, el commit de migración, en verde sin modificar esas pruebas.
3. Las pruebas existentes que ya inyectan la hora (`cheat_day_notifier_test.dart`, `coaching_fatigue_notifier_test.dart`, `health_auto_sync_controller_test.dart`, entre otras) no cambian.
4. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit; además `scripts/check_pure_factories.sh` (SPEC-60) en verde.
5. Revisión de qa-auditor al final de cada fase.

## Archivos afectados
- Fase 0: `pubspec.yaml`, `pubspec.lock`, la prueba de trinquete y su línea base, el soporte de hora fija (todos nuevos en `test/`).
- Fases 1 a 3: los archivos de la tabla "Módulos prioritarios" y sus pruebas.
- Fase 4: los 10 archivos de `domain/` que leen la hora y sus llamadores.
- Esta SPEC (registros).
- **No cambian:** Firestore, el sitio, los textos visibles, los cálculos de salud.

## Orden de commits (cuando Carlos la priorice; rama por definir, P8)
1. `SPEC-320: SPEC aprobada`.
2. `SPEC-320: reloj de la app y prueba de trinquete` — fase 0 (CA-1, CA-2).
3. `SPEC-320: caracterización de los relojes de Hoy y la ventana de comida`.
4. `SPEC-320: relojes de Hoy y ventana de comida usan el reloj de la app` — fase 1.
5. `SPEC-320: caracterización del ayuno`.
6. `SPEC-320: el ayuno usa el reloj de la app` — fase 2.
7. `SPEC-320: caracterización del día metabólico`.
8. `SPEC-320: el día metabólico usa el reloj de la app` — fase 3; SPEC-316 con horas fijas (CA-8).
9. `SPEC-320: el dominio recibe la hora como parámetro` — fase 4 (puede partirse por módulo).
10. Fases siguientes, un par de commits (caracterización y migración) por módulo.
Cada commit actualiza la línea base y "Registro de avance".

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. ¿Provider de Riverpod, paquete `clock` o mixta?** → Por defecto: mixta (C). Si en la fase 0 el tiempo de `testWidgets` no adelanta `clock.now()` (CA-2), se cambia a un provider (A) para los widgets y se vuelve a mostrar a Carlos antes de seguir.
- **P2. ¿Orden de las fases?** → Por defecto: 0, 1 (relojes de Hoy y ventana), 2 (ayuno), 3 (día metabólico), 4 (dominio), y el resto de más a menos líneas. Ventana va primero porque el pulso alimenta a ayuno y día metabólico (`ticker_providers.dart:13-15`).
- **P3. ¿La prueba de trinquete entra en la puerta de calidad?** → Por defecto: sí, sin cambiar nada, porque corre dentro de `flutter test`.
- **P4. ¿Falla cuando un archivo baja y no se actualizó la línea base?** → Por defecto: sí. Obliga a dejar escrito el avance en el mismo commit.
- **P5. ¿Se aprovecha para que los cuatro widgets usen el pulso en vez de su propio `Timer`?** → Por defecto: no. Cambiaría cuándo se redibujan (1 s contra 10 s), que es comportamiento. Va en otra SPEC si Carlos lo quiere.
- **P6. ¿Se conservan las costuras actuales (`CheatDayNotifier.withClock`, `DateTime Function()`, `asOf`)?** → Por defecto: sí, con el valor por defecto en `clock.now()`, para no cambiar sus pruebas. Se retiran en una limpieza posterior.
- **P7. ¿Cuándo se levanta la P6 de SPEC-316?** → Por defecto: en parte después de la fase 3 (`/dashboard` y `/reloj` a las 03:00, 12:00 y 21:30), y del todo cuando la prueba de trinquete llegue a 0.
- **P8. ¿Versión y rama?** → Por defecto: ninguna hasta que Carlos la priorice después de la 1.0.2. No cambia nada visible, así que cada fase puede ir en cualquier build, pero la que toque ayuno o día metabólico exige el recorrido manual de la sección 5 de la checklist en ese build.
- **P9. Si se elige el provider (A), ¿qué nombre?** → Por defecto: `relojProvider`, no `clockProvider`: ese nombre ya se usó para un ticker que se retiró (`ticker_providers.dart:4-9`) y confundiría.
- **P10. ¿Se cuentan `TZDateTime.now` y `DateTime.now` como valor por defecto?** → Por defecto: sí. También leen la hora real.
- **P11. ¿Se incluyen `Random` y `Uuid`?** → Por defecto: no. Son la misma regla 3 pero otra intención; van en otra SPEC si hace falta.
- **P12. ¿Prueba de trinquete o regla del analizador?** → Por defecto: prueba de `flutter test`. Una regla propia del analizador necesitaría un paquete de lints personalizado (otra dependencia), y la prueba ya da archivo y línea.

## Registro de avance
| Fecha | Commit | Total en `lib/` | Prioritarios | `domain/` |
|---|---|---|---|---|
| 28-nov-2026 (búsqueda, bfd115c) | — | 283 líneas (≈245 de código) | 40 | 10 archivos con código (14 con coincidencias) |

## Registro de verificación
(Se llena al implementar: CA-7 por fase, con fecha y build.)

---

## Plan técnico (orientativo, no es requisito)
- Fuente de hora en el borde: `import 'package:clock/clock.dart';` y `clock.now()`. En el pulso: `Stream.periodic(const Duration(seconds: 10), (_) => clock.now())`.
- Soporte de pruebas: confirmar si el `FakeAsync` de `testWidgets` ya envuelve el cuerpo con su propio `clock` (paquete `fake_async`). Si sí, la hora fija se logra con `withClock(Clock(() => inicio.add(transcurrido)))`, donde `transcurrido` sale del reloj falso de la prueba. Si no, `fakeAsync(initialTime: inicio)` en pruebas que no sean de widgets, y el provider (P1) en las de widgets.
- Prueba de trinquete: leer los archivos con `dart:io` desde la raíz del paquete (como hace SPEC-316 con `docs/RELEASE_CHECKLIST.md`), quitar las líneas que empiezan con `//` y contar con una expresión regular. Línea base como `const Map<String, int>` en `test/architecture/reloj_linea_base.dart`, ordenada por ruta para que los diffs sean legibles.
- Dominio: en cada función con `DateTime.now()`, agregar `required DateTime now` y pasarlo desde el llamador. Donde hoy hay `asOf ?? DateTime.now()`, dejar `asOf` hasta que todos los llamadores lo pasen.

**Comandos para Carlos al terminar cada fase** (regla 6 de `CLAUDE.md`), propuesta:
```bash
cd ~/Proyectos/ElenaApp/<worktree de la rama elegida>
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
bash scripts/check_pure_factories.sh
flutter test
TZ=UTC flutter test
TZ=America/Bogota flutter test
# Build (solo si Carlos decide compilar; ver docs/RELEASE_CHECKLIST.md):
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```
