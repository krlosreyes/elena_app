# SPEC-326 — Widget del iPhone: ayuno y metas básicas sin abrir la app

Estado: APROBADA por Carlos el 3-dic-2026 · Versión: la primera después de la 1.0.2 (no entra en el congelamiento) · Prioridad: MEDIA (retención)

Rama: por crear desde `main` cuando la 1.0.2 esté publicada. Base revisada: `fix/apple-1-4-1-fuentes` en 27ce22a (`pubspec.yaml` en 1.0.1+94). SPEC-317 está en la rama `elena_app-spec313`; este número (326) se verificó libre en `specs/`. Relacionadas: SPEC-199 (RF-199-07, widget interactivo de hidratación, Fase B, sin construir), SPEC-235 (Live Activity, solo lado Flutter), SPEC-308 (estado del ayuno al cambiar de cuenta), SPEC-309 (legibilidad 55+), SPEC-171 (puntaje anclado al ciclo), SPEC-193 (catálogo de Analytics), SPEC-323 (texto de 16 h sin "limpieza profunda"), SPEC-236 (Apple Watch, fuera).

## Decisiones de Carlos (3-dic-2026)
1. El problema que se ataca es el que reportan usuarios: "se me olvida usar la app".
2. La solución es un widget del iPhone con el ayuno y las metas básicas del día, para que la persona las vea sin abrir Elena.
3. Sale en la primera versión después de la 1.0.2. No es una excepción al congelamiento.
4. La Live Activity del ayuno (SPEC-235) no entra. Queda para una fase futura, con sus etiquetas corregidas.
5. **Las metas siguen el día metabólico** (P1), igual que Hoy. No se reinician a medianoche mientras haya un ciclo abierto.
6. **Metas por defecto** (P2): Sueño, Agua, Ejercicio y Comidas.
7. **El widget muestra los datos por defecto** (P3). El ajuste "Ocultar mis datos en la pantalla de bloqueo" viene **desactivado** y, si la persona lo activa, funciona de verdad.
8. **La guía "Pon a Elena en tu pantalla" solo se abre desde Perfil** (P4). Nunca se ofrece sola. La fila de Perfil se muestra mientras no haya un widget de Elena puesto; al detectarse uno, desaparece, y vuelve si la persona quita el widget.
9. **Para todos** (P5), con y sin Premium.
10. **Requiere iOS 16** (P6). En iOS 15 no hay widget ni fila en Perfil.

Lo demás (estados, textos, umbrales, plan técnico) es propuesta de Claude aprobada junto con la SPEC. Los textos marcados **[REVISAR]** necesitan una última lectura de Carlos antes de construir la pantalla donde aparecen.

## Propósito
Quien olvida abrir Elena debe ver su ayuno y sus metas del día en la pantalla de bloqueo o en la de inicio. El tiempo de ayuno debe ser exacto aunque no abra la app, y el widget nunca debe presentar datos de un día anterior como si fueran del día actual. Es para todas las personas con iPhone en iOS 16 o posterior, la mayoría de 55 años o más.

## Historias
- Como persona que hace ayuno con Elena, quiero ver en la pantalla de bloqueo cuánto llevo de ayuno sin abrir la app.
- Como persona que olvida registrar, quiero que la pantalla de inicio me recuerde cuántas metas de hoy me faltan.
- Como persona de 60 años que nunca puso un widget, quiero encontrar en Perfil una guía paso a paso, con letra grande, para ponerlo.
- Como persona que deja el teléfono sobre la mesa, quiero saber que mis datos se ven en la pantalla de bloqueo y poder ocultarlos.

## Hechos verificados en el código (3-dic-2026)

| Dónde | Qué hay | Qué significa para esta SPEC |
|---|---|---|
| `ios/` | No existe extensión WidgetKit, App Group ni esquema de URL propio. `Runner.entitlements` solo tiene Apple Sign In, HealthKit y avisos urgentes. `Info.plist:28-38` solo registra el esquema de Google. | Hay que crear el target, el App Group y un esquema para abrir la app desde el widget. |
| `pubspec.yaml` | No hay `home_widget`. Flutter `>=3.38.4` según `pubspec.lock:1558`. | Ver "Plan técnico": paquete o canal propio. |
| `ios/Podfile:1`, `project.pbxproj:514` | La app se instala desde iOS 15.0. | El widget, la fila de Perfil y el ajuste solo existen en iOS 16 o posterior (decisión 10, CA-21). |
| `lib/src/core/services/live_activity_service.dart` | Lado Flutter de la Live Activity. `AppDelegate.swift` no registra el canal `elena/live_activity`, así que hoy cada llamada termina en `MissingPluginException` y no hace nada. Etiquetas incorrectas: "Cetosis activa" desde 12 h y "Limpieza profunda" desde 16 h (`:29-41`). | Fuera de alcance. Esta SPEC no debe registrar ese canal (CA-24). |
| `docs/METABOLIC_DAY_CONSTITUTION.md` §1, §2.1 y §4 | El día de Elena es el día metabólico: empieza con "Iniciar ayuno" y lo cierra solo la persona. Pasar la medianoche no abre un día nuevo. Agua, ejercicio, comidas y sueño se cuentan desde el inicio del ciclo. Sin ciclo abierto, se cuentan desde la medianoche. | Base de la decisión 5 (CA-9, CA-10). |
| `lib/src/core/services/metabolic_day_reminders.dart:57-95` | `estimatedWindowEnd` (fin estimado de la ventana) y aviso "Cierra tu día" (ID 311) 30 min después. | El widget deja de mostrar metas en ese mismo momento (CA-9). |
| `dashboard_pillars_row.dart:118-337` | Hoy muestra 5 pilares con check verde: Ayuno, Sueño (meta de "Mis objetivos"), Agua (meta de agua), Ejercicio (`effectiveExerciseGoalProvider`, 20 min por defecto) y Comida (comidas registradas ≥ comidas planeadas). | Las metas del widget usan exactamente esos checks (decisión 6, CA-8). |
| `fasting_notifier.dart:243, 418, 531` | Inicio y fin del ayuno. Al llegar a la meta, el ayuno no termina solo: la app espera a que la persona lo termine (`isWaitingForFastingEnd`, `:679-683`). | El widget debe mostrar "meta cumplida" mientras el ayuno sigue abierto (estado E2). |
| `fasting_notifier.dart:64` (SPEC-308) | Al cambiar de usuario se reinicia el estado del ayuno. | El widget se vacía al cerrar sesión y al cambiar de cuenta (CA-15, CA-16). |
| `lib/src/app.dart:92-119` | Solo se atiende la vuelta a primer plano (`resumed`). No hay nada al pasar a segundo plano. | Se agrega la escritura al pasar a segundo plano (CA-13). En la vuelta a primer plano se consulta qué widgets hay puestos (CA-20). |
| `notification_router.dart:53-72` | Ya existe el patrón "ruta pendiente" que lleva a `/dashboard` al tocar un aviso, incluso si la app arranca en frío. | Tocar el widget usa el mismo destino (CA-11). |
| `core/analytics/analytics_events.dart` | Firebase Analytics con catálogo único (SPEC-193), sin datos personales ni de salud en crudo. | Eventos nuevos en el catálogo (sección "Medición"). |

## Alcance

### 1. Widgets
- **Pantalla de bloqueo, rectangular** (`accessoryRectangular`): estado del ayuno o de la ventana, en dos líneas.
- **Pantalla de bloqueo, circular** (`accessoryCircular`): anillo de progreso del ayuno hacia la meta, con las horas en el centro.
- **Pantalla de inicio, pequeño** (`systemSmall`): estado del ayuno arriba y "Metas de hoy: X de N" abajo, con un ícono por meta. iOS también lo muestra en StandBy (iPhone cargando de lado), incluso con el teléfono bloqueado.
- **Pantalla de inicio, mediano** (`systemMedium`): lo mismo que el pequeño, con el nombre de cada pilar y letras más grandes (ampliación V3). iOS no lo muestra en StandBy.

El tiempo de ayuno lo cuenta el propio widget a partir de la hora de inicio. Así siempre está al día aunque la app no se abra.

### 2. Estados del widget

| Estado | Cuándo | Rectangular / pequeño (línea de ayuno) | Circular |
|---|---|---|---|
| E0 Sin sesión | No hay sesión o nunca se escribió nada | "Elena" · "Abre Elena para empezar" | Logo |
| E1 Ayunando | Ayuno activo, antes de la meta | "Ayunando" · tiempo transcurrido en vivo | Anillo hacia la meta + horas |
| E2 Meta cumplida | Ayuno activo, tiempo ≥ meta | "Ayuno: meta cumplida" · tiempo en vivo | Anillo lleno + horas |
| E3 Ventana abierta | Ayuno terminado, antes del fin estimado de la ventana | "Ventana abierta" · "Hasta las 8:30 p. m." | Ícono de plato |
| E4 Día por cerrar | Desde el aviso "Cierra tu día" (fin estimado + 30 min), sin ayuno nuevo | "Tu día sigue abierto" · "Toca para cerrarlo" | Ícono de luna |
| E5 Sin día iniciado | Protocolo con ayuno y ningún ciclo abierto | "Toca para iniciar tu día" | Logo |
| E6 Sin ayuno | Protocolo "Ninguno", o ayuno bloqueado por el cribado aunque haya un protocolo guardado o un ayuno en curso | Sin línea de ayuno; solo metas | Logo |
| E7 Datos vencidos | Pasaron más de 50 h desde el inicio del ciclo (`kAbsoluteCycleLimit`) sin que la app escriba | "Toca para registrar tu día" | Logo |
| Oculto | Solo si la persona **activó** "Ocultar mis datos" y el teléfono está bloqueado | "Elena" · "Desbloquea para ver tu día" | Logo |

Línea de metas del pequeño: "Metas de hoy" · "X de N" con N íconos (check en las cumplidas). Cuando las metas ya no son válidas (CA-9, CA-10), esa línea dice "Toca para registrar tu día" y no muestra números.

### 3. Qué metas (decisión 6)
4 metas: Sueño, Agua, Ejercicio y Comidas, en el orden de Hoy. Cada una cuenta como cumplida exactamente cuando Hoy muestra su check verde. El ayuno no entra en "X de N" porque ya tiene su propia línea. El puntaje del día no se muestra. En día de descanso programado no se marca nada especial.

### 4. Tocar el widget
Abre Elena en Hoy (`/dashboard`). Si no hay sesión, abre el ingreso, como cualquier otra entrada a la app.

### 5. Guía "Pon a Elena en tu pantalla" (decisión 8)
- Pantalla con tres partes: "En tu pantalla de inicio", "En tu pantalla de bloqueo" y "Tu privacidad". Cada paso tiene una imagen del iPhone en español y una frase corta.
- Botones "Ya lo puse" y "Ahora no". Los dos cierran la guía y vuelven a Perfil. "Ya lo puse" además consulta de inmediato si hay un widget puesto; si lo hay, la fila desaparece.
- **Única entrada:** la fila "Pon a Elena en tu pantalla" en Perfil › Ajustes. Ningún otro punto de la app abre la guía: ni el onboarding, ni Hoy, ni el cierre del día, ni un aviso.
- **Cuándo se ve la fila:**
  - iOS 16 o posterior, y
  - el teléfono no tiene ningún widget de Elena puesto (de cualquiera de los cuatro tamaños).
- **Cómo se detecta el widget:** la app pregunta a iOS qué widgets de Elena están puestos (`WidgetCenter.shared.getCurrentConfigurations`). Pregunta al abrir la app, al volver a primer plano, al abrir Perfil y al tocar "Ya lo puse". La respuesta se guarda en memoria; no se guarda en Firestore.
- **Si la persona quita el widget:** la fila vuelve a aparecer la siguiente vez que la app pregunta (al volver a primer plano o al abrir Perfil).
- **Si iOS no responde o da error:** la fila se muestra. Es mejor mostrar una fila de más que esconder la guía a quien la necesita.

### 6. Privacidad (decisión 7)
- Ajuste en Perfil › Ajustes: "Ocultar mis datos en la pantalla de bloqueo". **Por defecto, desactivado.** Se muestra en iOS 16 o posterior, haya o no un widget puesto, para que la persona pueda decidir antes de ponerlo.
- **Desactivado (por defecto):** los cuatro widgets muestran sus datos siempre, también con el teléfono bloqueado y en StandBy.
- **Activado:** con el teléfono bloqueado, los cuatro widgets muestran "Elena" · "Desbloquea para ver tu día", sin números, horas, estado ni metas, en la pantalla de bloqueo y en StandBy. Con Face ID, basta con que el teléfono reconozca a la persona para que se vean los datos.
- **La persona se entera de que sus datos se ven** en dos lugares, con lenguaje simple: la parte "Tu privacidad" de la guía y la descripción del ajuste (textos en la sección 7, marcados [REVISAR]).
- El ajuste es una preferencia del teléfono, no de la cuenta: se guarda en el iPhone, sigue igual al cerrar sesión o cambiar de cuenta y se borra al desinstalar la app. No va a Firestore.
- El widget solo guarda en el teléfono el estado, las horas de inicio y de fin, los conteos de metas y el ajuste de ocultar. Nunca guarda nombre, correo, peso, IMR, % de grasa, glucosa, diagnósticos ni respuestas del cribado.

### 7. Textos
Español neutro, sin voseo, cercano y no clínico. Ninguno afirma nada de salud.

| Dónde | Texto |
|---|---|
| E0 | "Abre Elena para empezar" |
| E1 | "Ayunando" |
| E2 | "Ayuno: meta cumplida" |
| E3 | "Ventana abierta" · "Hasta las {hora}" |
| E4 | "Tu día sigue abierto" · "Toca para cerrarlo" |
| E5 | "Toca para iniciar tu día" |
| E7 y metas vencidas | "Toca para registrar tu día" |
| Oculto | "Desbloquea para ver tu día" |
| Metas | "Metas de hoy" · "{X} de {N}" |
| Galería de widgets de iOS | Nombre: "Elena". Descripción: "Tu ayuno y tus metas de hoy, sin abrir la app." |
| Fila de Perfil | "Pon a Elena en tu pantalla" |
| Ajuste, título | "Ocultar mis datos en la pantalla de bloqueo" |
| Ajuste, descripción **[REVISAR]** | "Si está apagado, quien mire tu iPhone bloqueado puede ver tu ayuno y tus metas. Si lo enciendes, solo se verán cuando desbloquees tu iPhone." |
| Guía, título | "Pon a Elena en tu pantalla" |
| Guía, introducción | "Así ves tu ayuno y tus metas sin abrir la app." |
| Guía, inicio (4 pasos) | 1. "Mantén presionado un espacio vacío de tu pantalla de inicio." 2. "Toca Editar y luego Agregar widget." 3. "Busca Elena y elige el tamaño pequeño o el mediano." 4. "Toca Agregar widget." |
| Guía, bloqueo (4 pasos) | 1. "Con el iPhone desbloqueado, mantén presionada la pantalla de bloqueo." 2. "Toca Personalizar y luego Pantalla de bloqueo." 3. "Toca el espacio debajo de la hora." 4. "Elige Elena." |
| Guía, "Tu privacidad" **[REVISAR]** | "Lo que muestra Elena en la pantalla de bloqueo se ve aunque tu iPhone esté bloqueado. También cuando lo cargas de lado (StandBy)." · "Si prefieres que no se vea, enciende Ocultar mis datos en la pantalla de bloqueo, en Perfil › Ajustes." · "Tus datos se quedan en tu iPhone. Elena no los envía a ningún lado para mostrarlos." |
| Guía, botones | "Ya lo puse" · "Ahora no" |

Los textos [REVISAR] tocan la Ley 1581 (dato sensible visible a terceros). **Aprobados tal cual por Carlos el 3-dic-2026**: la descripción del ajuste y los tres párrafos de "Tu privacidad". Si cambian, se actualiza esta tabla.

Los pasos de la guía dependen de la versión de iOS. Se verifican en la versión vigente y en la anterior antes de publicar (CA-19).

## Decisiones posteriores a la aprobación (3-dic-2026)
- **Textos de privacidad aprobados.** Carlos aprobó tal cual la descripción del ajuste y los tres párrafos de "Tu privacidad" (sección 7). Se quitaron los comentarios `[REVISAR]` del código.
- **Logo del widget: propuesta A (hélice-E).** Fuente en `docs/diseno/logo-widget/propuesta-a-helice-e.svg`. Va en `ios/ElenaWidget/Assets.xcassets` (imageset `ElenaMark`, vectorial, plantilla). Sigue apareciendo solo donde la sección 2 lo pone (widget circular en E0, E5, E6, E7 y Oculto); no se agrega al pequeño.
- **Desvío aprobado: tramo entre el fin de la ventana y `closeDayAt`.** El estado E3 dura hasta `closeDayAt`. Si la hora estimada del fin de la ventana (`estimatedWindowEnd`) ya pasó pero aún no llega `closeDayAt`, el widget sigue en E3 y muestra solo "Ventana abierta", **sin** la línea "Hasta las {hora}", para no mostrar una hora ya vencida. Carlos aprobó este comportamiento el 3-dic-2026 (la tabla de la sección 7 queda como está para el caso con hora vigente).

## Integración con SPEC-329 B11, 5-dic-2026
Al integrar `fix/apple-1-4-1-fuentes` (SPEC-329, ampliaciones B1–B11), la meta del ayuno del widget (paso de E1 a E2, "Ayuno: meta cumplida", CA-3) deja de ser el protocolo guardado a secas y pasa a ser la **meta efectiva con tope del cribado**, la misma de Hoy y el Reloj: `clockGoalHoursFor(protocolHours, user)` de `fasting/domain/clock_goal.dart`. `widgetSnapshotInputsProvider` la calcula; el dominio del widget no cambia (sigue recibiendo `protocolHours`). Sin protocolo ("Ninguno") sigue en 0 (E6).

- Ejemplo: 22:2 guardado con tope de 16 h (diabetes medicada y supervisión médica) -> meta cumplida a las 16 h, no a las 22 h.
- Prueba: `test/features/home_widget/application/widget_goal_hours_test.dart`.
- Revisado: ningún texto del widget (Swift ni Dart) usa nombres de fase ni horas fijas; solo muestra el tiempo en vivo y "Ayuno: meta cumplida".

## Criterios de aceptación

**Widget**
- **CA-1.** En iOS 16 o posterior, el iPhone ofrece los cuatro tamaños de la sección 1 en su galería de widgets, con el nombre y la descripción aprobados.
- **CA-2.** E1: con un ayuno iniciado a una hora T, el widget muestra un tiempo transcurrido que difiere menos de 1 min de `ahora − T`. Se comprueba con la app cerrada a la fuerza durante al menos 2 h.
- **CA-3.** E2: al llegar a la meta, el widget pasa de E1 a E2 sin abrir la app, en menos de 1 min (con margen de iOS hasta 5 min, ver "Casos borde"). El tiempo sigue contando.
- **CA-4.** E3: al terminar el ayuno en la app, el widget muestra "Ventana abierta" y la hora de `estimatedWindowEnd` en formato local del teléfono, en menos de 5 s después de volver a la pantalla de inicio.
- **CA-5.** E4: sin abrir la app, el widget pasa a E4 a la misma hora en que se programa el aviso "Cierra tu día" (`closeDayAt` de `MetabolicDayReminders.plan`). Esto pasa aunque el aviso esté apagado.
- **CA-6.** E5, E6 y E0 se muestran en las condiciones de la tabla. Con protocolo "Ninguno", nunca aparece una línea de ayuno.
- **CA-7.** E7: si pasan más de 50 h desde el inicio del ciclo y la app no escribió nada nuevo, el widget muestra "Toca para registrar tu día", sin tiempo ni metas.
- **CA-8.** Metas: para cada combinación de las 4 metas (16 casos), "X de N" coincide con la cantidad de checks verdes que muestra Hoy en esos pilares en el mismo momento.
- **CA-9.** Con un ciclo abierto, las metas dejan de mostrarse a la hora del aviso "Cierra tu día" (`closeDayAt`). Desde ese momento, la línea dice "Toca para registrar tu día". Pasar la medianoche con el ciclo abierto no reinicia las metas.
- **CA-10.** Sin ciclo abierto (protocolo "Ninguno" o sin día iniciado), las metas dejan de mostrarse a las 00:00 locales siguientes a la última escritura.
- **CA-11.** Tocar cualquier widget abre Elena en `/dashboard`, con la app cerrada, en segundo plano o abierta en otra pantalla. Sin sesión, la app muestra el ingreso y no se cae.
- **CA-12.** Cuando cambia el estado o las metas en la app (iniciar o terminar ayuno, cerrar el día, registrar agua, ejercicio, comida o sueño, cambiar el protocolo o las metas en "Mis objetivos", cambiar el ajuste de privacidad), el widget se actualiza en menos de 5 s después de volver a la pantalla de inicio.
- **CA-13.** Al pasar la app a segundo plano, se escribe el estado actual y se pide a iOS que redibuje los widgets. Si el estado no cambió, no se escribe.

**Privacidad**
- **CA-14.** En una instalación nueva, "Ocultar mis datos en la pantalla de bloqueo" está desactivado y, con el teléfono bloqueado, los cuatro widgets muestran su estado, tiempo y metas en la pantalla de bloqueo y en StandBy. Al activarlo, con el teléfono bloqueado ninguno de los cuatro muestra números, horas, estado ni metas (muestran "Desbloquea para ver tu día"); al desbloquear, vuelven los datos. Al desactivarlo de nuevo, los datos vuelven a verse bloqueado.
- **CA-15.** Al cerrar sesión o eliminar la cuenta, el widget pasa a E0 antes de que termine el flujo, y no queda ningún dato de la cuenta en el almacenamiento compartido. El ajuste de ocultar se conserva, porque es del teléfono.
- **CA-16.** Al entrar con otra cuenta en el mismo teléfono, el widget nunca muestra datos de la cuenta anterior: muestra E0 hasta que se escriben los datos de la nueva.
- **CA-17.** El almacenamiento compartido contiene solo los campos permitidos en la sección 6 (prueba sobre el contenido escrito). No se envía nada de esto a Firestore, Analytics ni Crashlytics.
- **CA-26.** La parte "Tu privacidad" de la guía y la descripción del ajuste muestran los textos aprobados de la sección 7. La parte "Tu privacidad" se ve completa sin que la persona tenga que tocar nada más que desplazarse en la guía.

**Guía y fila de Perfil**
- **CA-18.** La guía se abre desde Perfil › Ajustes › "Pon a Elena en tu pantalla". Con el texto del sistema al doble (escalador 2,0), se ve completa sin desbordes, incluida "Tu privacidad". Ningún texto es menor de 16 pt ni tiene opacidad menor al 85 %. Los botones miden al menos 44 pt de alto.
- **CA-19.** Los 8 pasos e imágenes coinciden con lo que se ve en un iPhone en español con la versión de iOS vigente y con la anterior. Lo comprueba Carlos en un iPhone real.
- **CA-20.** Visibilidad de la fila, con una función pura probada:
  - iOS 16 o posterior y ningún widget de Elena puesto → la fila se ve.
  - Al menos un widget de Elena puesto (rectangular, circular, pequeño o mediano) → la fila no se ve.
  - La consulta a iOS falla o no responde → la fila se ve.
  - En un iPhone real: al poner un widget y volver a la app, la fila desaparece; al quitar todos los widgets de Elena y volver a la app, la fila vuelve. En los dos casos, a más tardar al abrir Perfil.
- **CA-21.** En iPhones con iOS 15: la galería no ofrece el widget, la fila de Perfil no aparece y el ajuste de ocultar no aparece. La app no se cae ni muestra errores.
- **CA-27.** La guía nunca se abre sola. Solo la abre la fila de Perfil: recorrer el onboarding, cerrar el primer día metabólico, ver el paywall y tocar un aviso no la abren. En el código, la ruta de la guía solo se usa desde la fila.

**Medición, textos y no regresión**
- **CA-22.** Los eventos de "Medición" están en `AnalyticsEvents` y en `AnalyticsEvents.all`. Sus parámetros solo toman valores de las listas cerradas definidas.
- **CA-23.** Cada texto visible nuevo coincide carácter por carácter con la tabla aprobada de la sección 7.
- **CA-24.** Ningún archivo nativo registra el canal `elena/live_activity`. `LiveActivityService` sigue terminando en `MissingPluginException`, como hoy.
- **CA-25.** El ingreso con Google sigue funcionando después de agregar el esquema de URL nuevo.

## Casos borde
- **Ayuno que cruza la medianoche:** el tiempo sigue contando y las metas no se reinician a las 00:00, porque el ciclo sigue abierto (Constitución §2.1). Así se comporta Hoy.
- **Varios ciclos el mismo día:** al cerrar el día e iniciar otro ayuno, el widget pasa a E1 con la nueva hora y las metas vuelven a 0 de N, igual que Hoy.
- **Meta cumplida y ayuno sin terminar durante horas:** se mantiene E2 con el tiempo contando. A partir de `closeDayAt` las metas se ocultan (CA-9). Desde las 50 h, E7.
- **Sin red:** el widget lee solo lo que la app dejó en el teléfono. La app escribe desde su estado local. Funciona igual en modo avión. La consulta de widgets puestos tampoco usa la red.
- **Datos registrados fuera de este iPhone** (otro teléfono o el sitio, si permite registrar): el widget no los ve hasta que la app se abre en este iPhone. Las reglas CA-9, CA-10 y E7 limitan cuánto tiempo puede verse un dato viejo.
- **Sueño o ejercicio importados de Salud en segundo plano** (`HealthKitObserver`): si la app no llega a correr, la meta se actualiza al abrirla. Se acepta.
- **Zona horaria:** el inicio del ayuno se guarda como instante absoluto, así que el tiempo es correcto al viajar. Las horas se muestran en la zona actual del teléfono. La medianoche de CA-10 se calcula al escribir: si la persona cambia de zona sin abrir la app, puede correrse unas horas. Se acepta.
- **Cambio de hora del teléfono a mano:** el tiempo se recalcula con el reloj del sistema, igual que la app.
- **Cambio de protocolo con el ciclo abierto:** se aplica al próximo ciclo (Constitución §2.1). El widget conserva la meta del ayuno en curso.
- **Cambio de cuenta (SPEC-308):** E0 al cerrar sesión. Si la app se cierra a la fuerza durante el cambio, al abrir con la cuenta nueva se reescribe antes de mostrar Hoy (CA-16). La fila de Perfil depende del teléfono, no de la cuenta: si ya hay un widget puesto, la cuenta nueva no ve la fila. El ajuste de ocultar se conserva.
- **Teléfono compartido o sobre la mesa:** con el ajuste desactivado (por defecto), cualquiera que mire la pantalla de bloqueo o el StandBy ve el ayuno y las metas. Se mitiga con el aviso de "Tu privacidad" en la guía y la descripción del ajuste (CA-26). Nunca se muestra peso, IMR, % de grasa, glucosa ni diagnósticos (CA-17).
- **Widget puesto sin pasar por la guía:** la fila desaparece igual, porque depende de lo que informa iOS, no de la guía.
- **"Ya lo puse" sin widget puesto:** la guía se cierra y la fila sigue visible. No se muestra ningún mensaje de error.
- **La persona quita el widget:** la fila vuelve a aparecer al volver a la app o al abrir Perfil (CA-20).
- **Solo un tipo de widget puesto** (por ejemplo, el de inicio): la fila desaparece igual (ver PN-1 (respondida por Carlos el 3-dic-2026: por defecto)).
- **iOS no responde a la consulta de widgets:** la fila se muestra (CA-20).
- **Actualización de iOS 15 a 16:** la fila, el ajuste y el widget aparecen la siguiente vez que se abre la app, sin reinstalar.
- **App desinstalada:** iOS quita los widgets y borra el almacenamiento compartido y el ajuste. Al reinstalar, el ajuste vuelve a desactivado, la fila vuelve a aparecer y hay que poner el widget otra vez.
- **Modo oscuro, claro y tintado (iOS 18 o posterior):** el pequeño se lee en los tres. En la pantalla de bloqueo, iOS pinta el widget en un solo color, así que nada puede depender del color para entenderse (por ejemplo, los checks llevan ícono, no solo color).
- **Texto grande del sistema:** el widget respeta el tamaño de texto de iOS. En los tamaños más grandes, el estado y "X de N" siempre se ven completos. Los textos secundarios pueden ocultarse, pero nunca se cortan a mitad de palabra.
- **iOS retrasa el redibujado:** iOS limita cuántas veces se redibuja un widget al día. El tiempo en vivo no depende de eso. Los cambios de estado programados (E2, E4, E7, metas vencidas) pueden llegar con hasta 5 min de retraso.
- **Día de descanso programado (SPEC-257):** Hoy muestra el anillo de ayuno cubierto. El widget muestra E5 o E6 según haya ciclo, sin marca especial.
- **Sin permiso de avisos:** el widget funciona igual, porque no depende de los avisos. Para estas personas puede ser el único recordatorio.
- **iPad, Mac o Android:** no aplica. La app es solo para iPhone.

## Fuera de alcance
- Ofrecer la guía sola en cualquier momento (onboarding, Hoy, cierre del día, avisos). Decisión 8.
- Botones dentro del widget (iOS 17): "+1 vaso de agua" y "Terminar ayuno". Es la fase 2 y coincide con RF-199-07 de SPEC-199.
- La Live Activity del ayuno (SPEC-235): ni el lado nativo ni la corrección de sus etiquetas. Antes de activarla, una SPEC propia debe cambiar "Cetosis activa" (12 h) y "Limpieza profunda" (16 h) (`live_activity_service.dart:29-41`) y pasarlas por ciencia-coherencia, como hizo SPEC-323 con el aviso de 16 h.
- Widget grande, y elegir qué metas muestra el widget.
- Mostrar el puntaje del día, la racha, el IMR, el peso, el % de grasa o la glucosa.
- Widget o guía en iOS 15.
- Recordatorios nuevos o cambios en los avisos existentes.
- Actualizar el widget desde el servidor (push).
- Apple Watch (SPEC-236) y Android.
- Cambiar cómo Hoy calcula los checks. Solo se reutiliza esa regla.

## Restricciones
- **Legibilidad 55+:**
  - La guía, la fila de Perfil y el ajuste cumplen SPEC-309 (piso de 12,5 pt con `MinSizeTextScaler`) y además CA-18.
  - En el widget, que es SwiftUI y no pasa por `MinSizeTextScaler`, se usan estilos de texto del sistema que respetan el tamaño elegido en iOS. Ningún texto fijo mide menos de 13 pt y ningún texto usa gris de baja opacidad.
  - VoiceOver lee el estado completo, por ejemplo "Ayunando, 13 horas 20 minutos" o "Metas de hoy, 2 de 4".
- **Coherencia con Hoy y con el sitio:** el widget no calcula nada de salud. Muestra lo mismo que Hoy, con las mismas reglas (CA-8, CA-5). Respeta el día metabólico de la Constitución. No cambia el IMR, el % de grasa ni el día metabólico, así que no hay nada que comparar con `Web_Site`. No hay campos nuevos en Firestore.
- **Datos de salud y Ley 1581:**
  - El estado del ayuno y las metas son datos relacionados con la salud: datos sensibles (art. 5).
  - Con el ajuste desactivado por defecto (decisión 7), la protección se apoya en tres cosas: (1) el widget solo existe si la persona lo pone ella misma; (2) antes o al ponerlo, la guía le dice en lenguaje simple que esos datos se ven con el teléfono bloqueado y cómo ocultarlos; (3) el ajuste para ocultarlos funciona de verdad (CA-14) y está siempre a la mano en Perfil.
  - Se muestra el mínimo necesario (sección 6): nunca peso, IMR, % de grasa, glucosa ni diagnósticos.
  - Los datos se quedan en el teléfono y se borran al cerrar sesión y al eliminar la cuenta (CA-15).
  - No van a registros, Analytics ni Crashlytics (regla 10 de la base senior).
  - La política de privacidad no cambia, porque no se recopila ni se envía nada nuevo. **[REVISAR]** Carlos confirma si quiere mencionar el widget en la política del sitio; si sí, se ajusta en `Web_Site` con su propia SPEC.
- **App Store:**
  - El target nuevo necesita su propio `PrivacyInfo.xcprivacy`, con el motivo de uso de `UserDefaults` del grupo compartido.
  - No se piden permisos nuevos.
  - Es necesario crear en el portal de Apple el App Group y el identificador del target, con sus perfiles de firma.
- **Textos:** los de la sección 7 no hacen afirmaciones de salud. Revisión de ciencia-coherencia: no aplica, salvo que se agregue un texto de salud. Los textos [REVISAR] los confirma Carlos (privacidad, no salud).
- **Arquitectura:** se siguen `CONSTITUTION.md` (las reglas en `domain/`, sin Flutter ni plataforma) y la base senior (reglas 2, 3, 11 y 12). Ver "Plan técnico".
- **Dispositivo:** iPhone con iOS 16 o posterior. CA-2, CA-3, CA-5, CA-14, CA-19 y la parte en iPhone real de CA-20 solo se pueden aceptar en un iPhone real.

## Medición
Firebase Analytics ya está en la app (SPEC-193). Eventos nuevos, sin datos personales ni de salud:

| Evento | Cuándo | Parámetros |
|---|---|---|
| `widget_installed` | Al consultar a iOS, si aparece un widget de Elena que antes no estaba | `widget_kind`: `lock_rect`, `lock_circular`, `home_small` o `home_medium` |
| `widget_removed` | Al consultar a iOS, si desapareció uno que estaba | `widget_kind` |
| `widget_opened` | Al abrir la app tocando el widget | `widget_kind` |
| `widget_guide_shown` | Al abrir la guía desde la fila de Perfil | ninguno |
| `widget_guide_closed` | Al cerrarla | `outcome`: `done` ("Ya lo puse") o `later` ("Ahora no" o gesto de volver) |

Además, la propiedad de usuario `has_widget` (`yes` o `no`).

**Cómo se sabrá si funciona:** a las 4 semanas de publicar, Carlos revisa:
- qué parte de las personas activas en iPhone con iOS 16 o posterior tiene un widget;
- cuántas personas abren la guía desde Perfil y, de ellas, cuántas tienen un widget en los 7 días siguientes;
- cuántas veces por semana se abre la app desde el widget;
- en las mismas personas, cuántos días por semana registraban antes y después de poner el widget.

Es una correlación, no prueba causa. No hay una meta numérica fijada. Como la guía no se ofrece sola, si pocas personas la abren, ese dato sirve para que Carlos decida en una SPEC futura si cambia cómo se descubre; esta SPEC no lo cambia.

## Antes de construir: 3 preguntas para quienes reportaron el olvido
Recomendado, no bloquea la construcción. Carlos las hace por su canal habitual. Las respuestas no se guardan con nombres en el repo (regla 8 de `CLAUDE.md`).

1. **"¿Te llegan los avisos de Elena en el teléfono?"** Si a la mayoría no le llegan (permiso apagado o avisos desactivados), el olvido es en parte un problema de avisos. Arreglarlo es más barato que un widget: por ejemplo, pedir de nuevo el permiso o revisar los avisos activos de fábrica (SPEC-321). El widget seguiría siendo útil, pero no sería lo primero.
2. **"¿A qué hora del día te serviría que Elena te recuerde?"** Si casi todos nombran una hora fija ("en la mañana", "después de almorzar"), un aviso diario a la hora elegida puede resolver más que un widget, que solo se ve si la persona mira el teléfono.
3. **"¿Sabes poner un widget en tu iPhone? ¿Ya tienes alguno?"** Si la mayoría no sabe, la guía es la parte crítica: más imágenes, quizá un video corto o ayuda en persona. Si nadie lo pondría, el widget no resuelve el olvido para este grupo y conviene reconsiderar antes de invertir en código nativo.

## Pruebas requeridas
**Lado Flutter (`flutter test`):**
1. Función pura que construye el estado del widget, con `now` inyectado: E0 a E7 y Oculto, CA-5, CA-7, CA-9 y CA-10. Casos: cruce de medianoche, dos ciclos el mismo día, protocolo "Ninguno", meta cumplida sin terminar, cambio de zona horaria, ajuste de ocultar activado y desactivado.
2. CA-8: los 16 casos de metas contra la misma regla que usa Hoy.
3. Contrato de datos: el JSON escrito contiene solo los campos permitidos y su versión (CA-17). Un archivo de ejemplo compartido con la prueba Swift.
4. Escritor con canal falso: escribe en cada evento de CA-12, no escribe si nada cambió (CA-13), vacía en cierre de sesión y eliminación de cuenta conservando el ajuste (CA-15), no mezcla cuentas (CA-16).
5. Función pura de visibilidad de la fila (CA-20): iOS 15, iOS 16 sin widgets, con cada uno de los cuatro tipos, con varios, consulta fallida.
6. Ajuste de privacidad: valor inicial desactivado en instalación nueva (CA-14) y se conserva tras cerrar sesión (CA-15).
7. Guía a escala 2,0, incluida "Tu privacidad" (CA-18, CA-26). Fila de Perfil visible y oculta. Prueba de todas las pantallas de SPEC-316 con la ruta nueva, si la hay.
8. CA-27: la ruta de la guía solo se navega desde la fila de Perfil (prueba de widget de la fila más revisión de qa-auditor de que no hay otra llamada).
9. Catálogo de Analytics (CA-22): la prueba de unicidad existente incluye los eventos nuevos.

**Lado Swift (target de pruebas de la extensión):**
10. Decodificar el archivo de ejemplo de la prueba 3, incluida una versión desconocida, que debe mostrar E0 sin caerse.
11. Las entradas de la línea de tiempo caen en las horas de E2, E4, E7 y vencimiento de metas.

**Recorrido manual en iPhone real (Carlos, TestFlight):**
- poner los cuatro widgets; comprobar que la fila de Perfil desaparece; quitar todos y comprobar que vuelve (CA-20);
- iniciar ayuno y cerrar la app a la fuerza 2 h (CA-2); esperar la meta (CA-3); terminar ayuno (CA-4); llegar a "Cierra tu día" (CA-5, CA-9);
- con el ajuste en su valor inicial, bloquear el teléfono y ver los datos en la pantalla de bloqueo y en StandBy; activarlo y comprobar que se ocultan; desactivarlo (CA-14);
- cerrar sesión y entrar con una cuenta de prueba (CA-15, CA-16);
- modo oscuro, tintado y texto más grande; recorrer la guía, incluida "Tu privacidad" (CA-19, CA-26);
- en un iPhone o simulador con iOS 15: sin widget, sin fila y sin ajuste (CA-21);
- ingresar con Google (CA-25).

## Protocolo de no regresión
1. Antes del primer commit de código: `flutter test` completo en verde y número de pruebas anotado.
2. Deben seguir iguales, sin tocar sus pruebas:
   - inicio y fin del ayuno (`fasting_notifier`);
   - avisos del día metabólico (`metabolic_day_reminders_test.dart`);
   - ruta de avisos (`NotificationRouter`);
   - observadores de HealthKit (canal en `AppDelegate.swift:73-102`);
   - `LiveActivityService` (CA-24);
   - ingreso con Google (CA-25);
   - cuándo se ofrece el paywall (`paywall_trigger.dart`), que no cambia.
3. Si para CA-8 se extrae la regla de los checks de `dashboard_pillars_row.dart`, primero se escriben pruebas de caracterización de esa fila. La extracción va en un commit propio, sin cambio de comportamiento.
4. Prueba de SPEC-316 en verde.
5. Revisión de qa-auditor sobre los commits de la SPEC.
6. `dart format`, `flutter analyze --no-fatal-infos` (sin avisos nuevos) y `flutter test` en verde antes de cada commit. Compilación de Xcode con el target nuevo sin errores.

## Publicación
- **Versión:** la primera después de la 1.0.2. El número lo fija Carlos.
- **Antes de compilar:** App Group e identificador del target creados en el portal de Apple. `scripts/release_ios.sh` firma también la extensión. Textos [REVISAR] confirmados por Carlos.
- **`docs/RELEASE_CHECKLIST.md`:** se agrega una sección "Widget" con el recorrido manual de arriba. Ningún build con esta SPEC se compila sin ella.
- **Ciencia-coherencia:** no aplica (registro del build: "no aplica, sin textos de salud").

## Preguntas
### Respondidas por Carlos (3-dic-2026)
- **P1. ¿Metas a medianoche o con el día metabólico?** → Día metabólico, coherente con la app (decisión 5).
- **P2. ¿Qué metas y cuántas?** → Las de por defecto: Sueño, Agua, Ejercicio y Comidas (decisión 6).
- **P3. ¿"Ocultar mis datos" activado o desactivado por defecto?** → Desactivado: el widget muestra los datos y el ajuste funciona de verdad (decisión 7). Se compensa con el aviso de privacidad de la guía y del ajuste.
- **P4. ¿Cuándo se ofrece la guía?** → Solo desde Perfil, nunca sola. La fila se ve mientras no haya un widget puesto y vuelve si se quita (decisión 8).
- **P5. ¿Para todos o solo Premium?** → Para todos (decisión 9).
- **P6. ¿iOS 15?** → El widget requiere iOS 16; en iOS 15 no hay widget ni fila (decisión 10).

### Abierta (1)
- **PN-1. Si la persona pone solo uno de los dos lugares (por ejemplo, el de inicio), ¿la fila desaparece aunque le falte el de bloqueo?** Con la regla aprobada, sí: cualquier widget de Elena la oculta, y la persona ya no tendría cómo volver a la guía para poner el de bloqueo. Alternativa: la fila solo desaparece cuando hay al menos un widget de bloqueo y uno de inicio. → **Por defecto: desaparece con cualquier widget de Elena** (lo que dijo Carlos). Se puede cambiar sin tocar el resto, porque es una línea de la función de visibilidad.

---

## Plan técnico (orientativo, no es requisito)

**Lado Flutter (feature nueva `lib/src/features/home_widget/`):**
- `domain/`: `WidgetSnapshot` (valor puro) y `buildWidgetSnapshot({now, fasting, cycle, protocolHours, metas, signedIn, hideOnLock})`, sin Flutter ni plataforma. `hideOnLock` es `false` por defecto. Calcula los instantes de cambio (`fastTargetAt`, `windowEndAt`, `closeDayAt`, `metasValidUntil`, `staleAt`), reutilizando `MetabolicDayReminders.estimatedWindowEnd` y `plan`. Swift solo compara fechas: la lógica vive en Dart y se prueba ahí.
- `domain/`: `shouldShowWidgetRow({supportsWidgets, installedKinds, queryFailed})` puro (CA-20). Con PN-1 por defecto: `supportsWidgets && (queryFailed || installedKinds.isEmpty)`.
- `application/`: un provider que deriva el snapshot de `fastingProvider`, el ciclo y los pilares (con `.select`), y un escritor que escribe solo si cambió. Se engancha al cierre de sesión, a la eliminación de cuenta, al cambio de uid (SPEC-308) y a `AppLifecycleState.paused` en `app.dart`. Otro provider con los widgets puestos, que se refresca en `resumed`, al abrir Perfil y al tocar "Ya lo puse"; de él salen la fila y los eventos `widget_installed`/`widget_removed`.
- `data/`: `WidgetBridge` con `write(json)`, `reload()`, `installedKinds()` (envuelve `getCurrentConfigurations`, con tiempo límite; si falla, `queryFailed`) y `supportsWidgets()` (iOS 16 o posterior). El ajuste de ocultar se guarda en el `UserDefaults` del App Group, fuera del bloque de datos de la cuenta, para que el vaciado de CA-15 no lo borre.
- Regla de los checks: si `dashboard_pillars_row.dart` la calcula en línea, se extrae a una función pura compartida, con caracterización previa (no regresión, punto 3).

**Paquete `home_widget` o canal propio:** sin verificar en esta sesión (no hubo acceso a pub.dev). Antes de decidir, revisar la versión estable vigente, la compatibilidad con Flutter 3.41, la licencia, el mantenimiento y qué arrastra en Android.
- **Por defecto: canal propio** (`com.metamorfosis.elena/home_widget`), registrado en `didInitializeImplicitFlutterEngine` como el de HealthKit.
  - Son unas 50 líneas de Swift: `UserDefaults(suiteName:)`, `WidgetCenter.shared.reloadAllTimelines()`, `getCurrentConfigurations` y la versión de iOS.
  - Evita una dependencia (regla 11 de la base senior).
- **Alternativa:** `home_widget`, si la verificación muestra que ahorra el manejo del toque y la URL sin costo relevante.

**Lado iOS:**
- Target `ElenaWidget` (SwiftUI, iOS 16), identificador `com.metamorfosis.elena.elenaApp.ElenaWidget`, App Group `group.com.metamorfosis.elena` en los dos targets.
- `TimelineProvider` con entradas en las horas que calcula Dart, y `Text(startDate, style: .timer)` para el tiempo en vivo.
- `.privacySensitive()` en los datos solo cuando el ajuste está activado; desactivado, no se marca nada como sensible para que iOS no los oculte por su cuenta.
- `getCurrentConfigurations` devuelve la familia de cada widget puesto (`accessoryRectangular`, `accessoryCircular`, `systemSmall`, `systemMedium`); se traduce a `lock_rect`, `lock_circular`, `home_small` y `home_medium`. Verificar en iPhone real que informa los de la pantalla de bloqueo (CA-20).
- `widgetURL` con el esquema `elena://hoy?src=widget&kind=…`, atendido en `AppDelegate` y llevado a `/dashboard` con el mismo patrón de ruta pendiente de `NotificationRouter`.
- Esquema nuevo en `Info.plist` sin tocar el de Google (CA-25).
- Formato del tiempo: el estilo `.timer` muestra "13:20:05". Si Carlos prefiere "13 h 20 min", se usa una línea de tiempo por minuto (sujeto al límite de redibujado de iOS). Por defecto, `.timer`.

**ADR:** el App Group y el contrato de datos entre Dart y Swift son difíciles de cambiar después de publicar. Se registra `docs/adr/0001-app-group-y-contrato-widget.md` (regla 12).

**Orden de commits** (cada uno con format, analyze y test en verde):
1. `SPEC-326: SPEC aprobada`.
2. `SPEC-326: caracterización de los checks de Hoy` (y extracción, si aplica).
3. `SPEC-326: estado del widget en el dominio`.
4. `SPEC-326: escritor y puente con iOS`.
5. `SPEC-326: extensión WidgetKit`.
6. `SPEC-326: guía, ajuste de privacidad y fila de Perfil`.
7. `SPEC-326: eventos de Analytics`.
8. `SPEC-326: sección Widget en RELEASE_CHECKLIST`.

**Ayuno bloqueado por el cribado (corrección, 5-dic-2026).** `ciencia-coherencia` encontró que quien quedó bloqueada después del onboarding (por ejemplo, al registrar un peso con IMC menor de 18,5) conservaba su protocolo guardado: `FastingEligibility.maxHours` da `null` y la meta caía al protocolo completo, así que el widget mostraba E5 "Toca para iniciar tu día", que invita a ayunar, o E2 "meta cumplida" con un ayuno en curso. Ahora `widgetSnapshotInputsProvider` trata `FastingEligibility.assess(user).blocked` (consultado con `clockScreeningBlocksFasting`, en `fasting/domain/clock_goal.dart`) como "sin protocolo" (E6), también con un ayuno en curso. Decisión de Carlos (5-dic-2026): el widget no muestra ni celebra un ayuno que la app ya no recomienda. Es la misma regla de SPEC-329 B4. Deuda anotada, sin corregir aquí: OMAD con supervisión, y Hoy 16 h frente a widget 23 h (`fasting_status.dart:246-249`).

## Ampliación v2: diseño A (aprobada por Carlos el 5-dic-2026)

Origen: Carlos vio el widget en su iPhone (build 97, TestFlight) y pidió "logo de Elena" y "una barra de estado o una barra por pilar". El diseñador entregó A, B y C en `docs/diseno/widget-v2/` (3d7cd66). **Carlos eligió A.** Las decisiones 2 y 3 del README se toman con su valor por defecto (Carlos no las cambió).

Alcance (solo vistas en Swift; sin datos nuevos, sin cambiar el contrato `WidgetSnapshot` ni el ADR 0001; sin revisión de privacidad nueva):
- **V2-1. Logo** `ElenaMark` en los tres tamaños y en todos los estados, junto al título (18 pt en el pequeño, ~15 pt en el rectangular; en el circular, en el hueco inferior del anillo). En el pequeño se tiñe con `accent`; en el bloqueo lo tiñe iOS.
  - *Pequeño E3 (H1):* el logo lo quita `ViewThatFits` por falta de espacio, no es una omisión fija; puede cambiar con el ancho del widget (por ejemplo, iPhone SE). Decisión de Carlos pendiente; valor por defecto: sin logo en ese caso.
  - *Circular E3 (H2):* no lleva logo, fiel a la maqueta aprobada `propuesta-a-bloqueo-claro.png`.
- **V2-2. Barra del ayuno** de 0 a la meta efectiva con tope (`fastTarget`, la misma de Hoy), sin marcas de fase ni horas fijas (SPEC-329), con `ProgressView(timerInterval:)` que avanza sola. En E2 queda llena y el tiempo sigue contando. Pequeño y rectangular; en el circular, como anillo.
- **V2-3. Metas por forma:** cumplida = círculo relleno con el ícono calado; pendiente = aro con el ícono. Pequeño: "Metas · X de 4" + 4 círculos. Rectangular en E3: "Hasta las" / hora en grande y "Metas de hoy X de 4"; en E6, barra de 4 tramos.
- **V2-4. Circular:** en E3, la hora de cierre de la ventana; en E6, anillo de 4 tramos con "X de 4".
- **V2-5. Fondo y color de marca** en el pequeño: `bgSurface`/`accent` en oscuro; en claro, la paleta oscurecida del README (teal #00866A, índigo #4F46E5, azul #0284C7, menta #0D9488, naranja #EA580C; texto #020617 y #334155), todos ≥ 3,5:1 y texto ≥ 4,5:1.
- **V2-6. Textos nuevos (decisión 2, por defecto aprobada):** "Meta cumplida" en E2 visible (VoiceOver sigue leyendo "Ayuno: meta cumplida") y "Metas" en lugar de "Metas de hoy" en el pequeño. Corrige el defecto visto en el build 97: "Metas de hoy" se monta sobre "2 de 4".
  - *Pequeño E6 (H2):* mantiene "Metas de hoy" arriba con "X de 4" debajo, sin solapamiento.
- **V2-7. Texto grande:** `ViewThatFits`; con texto grande primero se quita el logo, después los círculos; el estado y "X de 4" se ven siempre. Nada de texto gris pequeño: mínimo 15 pt (13 pt solo en etiquetas del circular).
- **V2-8. Privacidad sin cambios:** con "Ocultar" activo y el iPhone bloqueado, solo logo, "Elena" y "Desbloquea para ver tu día"; sin barras, anillos ni círculos (CA-14).

Criterios de aceptación nuevos: CA-V2-1 a CA-V2-8 = los puntos anteriores, verificados con las maquetas `vistas-previas/propuesta-a-*` como referencia y con capturas del simulador en claro, oscuro, tintado y bloqueo, y con texto al máximo sin desbordes ni textos montados. Fuera de alcance: B (barras por pilar; el mediano sin barras lo agrega V3) y la familia "en línea".

### Notas de implementación v2 (5-dic-2026)

- Código: `ios/ElenaWidget/WidgetViews.swift` (vistas), `WidgetPresentation.swift` (tramos de metas, rango de la barra, hora de cierre partida, paleta y contraste; solo Foundation, con pruebas en `ElenaWidgetTests`). Sin cambios en `WidgetSnapshot`, `WidgetDisplayLogic` ni en lo que escribe Dart.
- Desvío con el mínimo de 15 pt: en E3 del pequeño, "Ventana abierta" a 15 pt no cabe junto al logo en 126 pt (la maqueta lo logró con 13,5 pt), así que ahí el logo se omite. Decisión pendiente de Carlos si prefiere logo y texto más pequeño.
- Mínimo 55+ (H3, 5-dic-2026): ningún texto informativo se achica por debajo de 15 pt. `GoalsCount` y la línea de metas del rectangular E3 ya no usan `minimumScaleFactor`: `ViewThatFits` cambia a la variante en dos líneas. Se mantienen factores menores que 1 solo donde el tamaño resultante sigue en 15 pt o más (cronómetros, 22 pt × 0,7 y 26 pt × 0,6; anillo del circular) y en las variantes de último recurso con texto máximo (`compact`, texto limitado a xxxLarge y factor 0,75-0,85, donde el tamaño efectivo supera 15 pt). El "3 de 4" del rectangular E3 lleva 6 pt de margen derecho. Ese piso de 15 pt vale con el tamaño de texto del sistema en Large o mayor: con `ScaledMetric`, en tamaños menores que Large el cronómetro y las variantes `compact` pueden quedar por debajo de 15 pt (qa-auditor, 7-dic-2026). Se acepta porque quien elige texto pequeño lo pide así; se revisa en TestFlight.
- A texto máximo (accesibilidad 5) hay una variante de último recurso: sin logo, círculos ni barra, y en el circular el texto se limita a "xLarge".
- Capturas: `docs/diseno/widget-v2/capturas-simulador/`.

## Ampliación V3: tamaño mediano en la pantalla de inicio

Estado: APROBADA por Carlos el 7-dic-2026 ("Provede con todo"), con las tres preguntas abiertas resueltas por defecto (P-V3-1, P-V3-2 y P-V3-3). Sale como build 99, solo TestFlight interno.

### Decisiones de Carlos (7-dic-2026)
1. Tras probar el build 98 en TestFlight, pide el widget rectangular de la pantalla de inicio "como el de Apple Fitness": la familia `systemMedium` (338 × 158 pt en un iPhone de 6,1").
2. Elige la opción **"Lo mismo, en grande"**: el mediano muestra exactamente los mismos datos que el pequeño de la v2 (diseño A): logo y título, estado del ayuno con su barra o cronómetro, y los 4 pilares (Sueño, Agua, Ejercicio, Comida) cumplidos o pendientes, ahora **con el nombre de cada pilar y letras más grandes**.
3. **Sin datos nuevos.** Sin barras de avance por pilar (eso es la propuesta B y queda fuera). No cambia el contrato `WidgetSnapshot`, ni el ADR 0001, ni la revisión de privacidad.

Lo demás de esta sección (disposición, tamaños, textos de la guía, valor de Analytics, pruebas) es propuesta de Claude.

### Propósito
Quien quiere ver su día de un vistazo en la pantalla de inicio tiene hoy un solo tamaño, el pequeño, donde los pilares son 4 círculos sin nombre y el texto va al mínimo. El mediano muestra lo mismo con más espacio: el nombre de cada pilar se lee sin adivinar el ícono y las letras son más grandes, pensando en la persona de 55+.

### Hechos verificados en el código (7-dic-2026, rama `spec-326-widget`)

| Dónde | Qué hay hoy | Qué significa para V3 |
|---|---|---|
| `ios/ElenaWidget/ElenaWidget.swift:81` | `.supportedFamilies([.accessoryRectangular, .accessoryCircular, .systemSmall])` | Se agrega `.systemMedium`. El comentario de `:2-3` ("Tres tamaños") pasa a cuatro. |
| `ios/ElenaWidget/WidgetViews.swift:859-869` | `default:` dibuja `SmallView` para cualquier familia que no sea de bloqueo. | Sin cambio, el mediano saldría como el pequeño estirado. Hace falta un `case .systemMedium` con su vista propia. |
| `ios/ElenaWidget/WidgetViews.swift:854` | `.elenaWidgetBackground(isAccessory: family != .systemSmall)` | **Defecto latente:** el mediano se trataría como de bloqueo: fondo transparente y, en iOS 16, sin margen. Debe usar el fondo del pequeño (CA-V3-6). |
| `ios/ElenaWidget/WidgetViews.swift:873-881` | `deepLink`: `default: kind = "home_small"`. | **Defecto latente:** tocar el mediano se contaría como `home_small` en `widget_opened`. Necesita su valor propio (CA-V3-9). |
| `ios/Runner/HomeWidgetChannel.swift:83-88` | La traducción de `getCurrentConfigurations` devuelve `nil` para cualquier familia que no sea de las tres. | **Defecto latente:** con solo un mediano puesto, la app cree que no hay widget: la fila "Pon a Elena en tu pantalla" sigue visible y no se registra `widget_installed`. Se agrega `systemMedium` (CA-V3-8). |
| `lib/src/features/home_widget/domain/widget_kind.dart:6-30` | `WidgetKind` con `lockRect`, `lockCircular`, `homeSmall`. `fromFamily('systemMedium')` da `null`. | Valor nuevo `homeMedium('home_medium')`. `shouldShowWidgetRow` (`:71-76`) no cambia: ya oculta la fila con cualquier tipo. |
| `test/features/home_widget/domain/widget_kind_test.dart:47-48, 57` | Fija la lista de tres valores y que `systemMedium` da `null`. | Esa prueba **debe cambiar** a propósito (es el comportamiento que esta ampliación cambia). |
| `lib/src/features/home_widget/presentation/widget_guide_screen.dart:31` | Paso 3: "Busca Elena y elige el tamaño pequeño." | Texto nuevo (sección "Textos" de V3 y P-V3-1). |
| `lib/src/features/dashboard/presentation/widgets/dashboard_pillars_row.dart:270-327` | Nombres en Hoy: "Sueño", "Agua", "Ejercicio", "Comida". | Son los nombres que muestra el mediano. No son textos nuevos. |
| `ios/ElenaWidget/WidgetViews.swift:308-311` | VoiceOver del pequeño dice "Comidas" (con s). Hoy dice "Comida". | Diferencia ya existente. Ver P-V3-2. |
| `docs/diseno/widget-v2/herramienta-capturas/Harness.swift:67-70, 103-116, 151` | Solo genera pequeño, rectangular y circular, en una vista de 200 × 200 pt. | Hay que agregar el mediano y agrandar la vista para que quepan 338 pt (plan). |

### Qué muestra el mediano en cada estado

Disposición general: **dos columnas**. A la izquierda, el estado del ayuno (igual que la parte de arriba del pequeño) y la línea "Metas de hoy · X de 4". A la derecha, los 4 pilares en una lista vertical, cada uno con su círculo (relleno = cumplido, aro = pendiente) y su nombre. Entre las dos columnas, una línea fina vertical de separación, solo decorativa. En los estados sin datos de metas, una sola columna a lo ancho.

| Estado | Columna izquierda | Columna derecha |
|---|---|---|
| E0 Sin sesión | — (una sola columna): logo + "Elena" · "Abre Elena para empezar" | — |
| E1 Ayunando | Logo + "Ayunando" · cronómetro grande en vivo · barra del ayuno hacia la meta efectiva con tope · "Metas de hoy · X de 4" | Los 4 pilares con nombre |
| E2 Meta cumplida | Logo + "Meta cumplida" (VoiceOver: "Ayuno: meta cumplida") · cronómetro en vivo · barra llena con el check · "Metas de hoy · X de 4" | Los 4 pilares con nombre |
| E3 Ventana abierta | Logo + "Ventana abierta" · "Hasta las" y la hora en grande · "Metas de hoy · X de 4". Si la hora ya pasó y aún no llega `closeDayAt`: solo "Ventana abierta" (desvío aprobado el 3-dic) | Los 4 pilares con nombre |
| E4 Día por cerrar | Logo + "Tu día sigue abierto" · "Toca para cerrarlo" | Las metas ya vencieron (CA-9): "Toca para registrar tu día", sin números ni pilares |
| E5 Sin día iniciado | Logo + "Toca para iniciar tu día" · "Metas de hoy · X de 4" | Los 4 pilares con nombre |
| E6 Sin ayuno | Logo + "Metas de hoy" · "X de 4" en grande · barra de 4 tramos | Los 4 pilares con nombre |
| E7 Datos vencidos | — (una sola columna): logo + "Toca para registrar tu día" | — |
| Metas vencidas (CA-9, CA-10) en E1, E2, E3 o E5 | Igual que el estado, **sin** "Metas de hoy · X de 4" | "Toca para registrar tu día", sin números ni pilares |
| E6 con metas vencidas | — (una sola columna): logo + "Toca para registrar tu día" | — |
| Oculto | — (una sola columna): logo + "Elena" · "Desbloquea para ver tu día". Sin barra, cronómetro, conteo, círculos **ni nombres de pilar** | — |

Notas:
- Mismos datos que el pequeño en cada estado: el mediano no muestra nada que el pequeño no muestre, solo agrega los nombres de los pilares, que son texto fijo.
- Orden de los pilares: el de Hoy (Sueño, Agua, Ejercicio, Comida), el mismo de `goals.segments`.
- Sin "Meta 16 h" ni ninguna hora de meta (la maqueta B la tenía; es texto nuevo y en gris, queda fuera).
- En E6 la cuenta "X de 4" va solo a la izquierda; la lista de la derecha no repite el conteo.

### Disposición, tamaños y colores

- **Columnas:** la izquierda ocupa la mitad del ancho útil; la derecha, la otra mitad. Ancho útil en un 6,1": unos 306 pt, unos 150 pt por columna. En el iPhone más angosto con iOS 16 (SE de 4,7", mediano de 321 × 148 pt) son unos 140 pt.
- **Fila de pilar:** círculo de 24 pt (el `GoalBadge` del pequeño, con el ícono del pilar) + nombre en estilo `.body` seminegrita (17 pt en Large). Los nombres van siempre en el color principal del texto, cumplido o no: el estado lo dice la forma del círculo, no el color del nombre.
- **Columna izquierda:** título en `.headline` (17 pt en Large) junto al logo de 20 pt; cronómetro de 34 pt con `ScaledMetric` (en el pequeño son 26 pt); barra del ayuno de 10 pt de alto; "Metas de hoy" en `.subheadline` (15 pt) y "X de 4" en `.headline` en negrita. Si "Metas de hoy" y "X de 4" no caben en una línea, se usa "Metas" (texto ya aprobado en V2-6) y, si tampoco, las dos palabras una bajo la otra. Nunca se montan (el defecto "Metas de hoy2 de 4" de la maqueta B no puede repetirse).
- **Claro:** fondo blanco, texto #020617 y #334155, logo y barra en teal #00866A, círculos con la paleta oscurecida de V2-5 (índigo #4F46E5, azul #0284C7, menta #0D9488, naranja #EA580C). Es la misma `WidgetPaletteSpec.light` del pequeño; no hay colores nuevos.
- **Oscuro:** `bgSurface` #0C1422, `textPrimary`, `accent` #00C49A y colores de pilar de `AppColors` (`WidgetPaletteSpec.dark`). El verde de Ejercicio (#2DD4BF) y el de marca se parecen, pero van en columnas distintas.
- **Tintado (iOS 18):** todo en el color que pone iOS. Los círculos cumplidos llevan `widgetAccentable` como en el pequeño; el relleno frente al aro sigue diciendo qué está cumplido.
- **Textos con texto grande del sistema (`ViewThatFits`, de más a menos):**
  1. Diseño completo.
  2. Sin logo.
  3. Sin barra del ayuno (ni barra de 4 tramos en E6).
  4. Pilares en dos columnas de dos (círculo + nombre), si caben sin bajar de 15 pt.
  5. Último recurso: los 4 círculos en fila, sin nombres, como en el pequeño, con "X de 4" siempre visible y texto limitado a xxxLarge.
  En todas las variantes, el estado y "X de 4" se ven completos; ningún texto se corta a mitad de palabra.
- **Mínimo 15 pt desde Large:** ningún texto informativo del mediano mide menos de 15 pt con el tamaño de texto del sistema en Large o mayor, y ninguno usa `minimumScaleFactor` que lo deje por debajo de ese piso. Nada de gris de baja opacidad: el texto secundario usa #334155 en claro y `textPrimary` en oscuro, nunca opacidad menor al 85 %. Como en la v2, por debajo de Large el texto puede quedar menor de 15 pt porque la persona lo eligió así.

### Textos

Español neutro, sin voseo. **No hay textos nuevos**, salvo el paso de la guía:
- Nombres de los pilares: "Sueño", "Agua", "Ejercicio", "Comida", tal cual en Hoy (`dashboard_pillars_row.dart`).
- Todo lo demás sale de las tablas ya aprobadas (sección 7 y V2-6).
- **Guía, inicio, paso 3** (propuesta, ver P-V3-1): "Busca Elena y elige el tamaño pequeño o el mediano."
- VoiceOver de cada fila: "{pilar}, cumplida" o "{pilar}, pendiente", como en el pequeño.

### Cambios a la SPEC aprobada (se aplican al aprobar V3)

| Dónde | Hoy dice | Pasa a decir |
|---|---|---|
| Sección 1, Widgets | Tres tamaños | Se agrega: "**Pantalla de inicio, mediano** (`systemMedium`): lo mismo que el pequeño, con el nombre de cada pilar y letras más grandes (ampliación V3). iOS no lo muestra en StandBy." |
| Sección 5, "Cuándo se ve la fila" | "de cualquiera de los tres tamaños" | "de cualquiera de los cuatro tamaños" |
| Sección 6, Privacidad | "los tres widgets" (dos veces) | "los cuatro widgets" |
| Sección 7, Guía, inicio, paso 3 | "Busca Elena y elige el tamaño pequeño." | "Busca Elena y elige el tamaño pequeño o el mediano." (P-V3-1) |
| CA-1 | "ofrece los tres tamaños de la sección 1" | "ofrece los cuatro tamaños de la sección 1" |
| CA-14 | "los tres widgets" / "ninguno de los tres" | "los cuatro widgets" / "ninguno de los cuatro" |
| CA-20 | "(rectangular, circular o pequeño)" | "(rectangular, circular, pequeño o mediano)" |
| Medición, `widget_kind` | `lock_rect`, `lock_circular` o `home_small` | `lock_rect`, `lock_circular`, `home_small` o `home_medium` |
| Fuera de alcance | "Widgets mediano y grande" | "Widget grande" |
| V2, Fuera de alcance | "B (barras por pilar, tamaño mediano)" | "B (barras por pilar); el mediano sin barras lo agrega V3" |
| Plan técnico, lado iOS | Tres familias y tres valores | Cuatro: se agrega `systemMedium` → `home_medium` |
| `docs/RELEASE_CHECKLIST.md:147, 159` | "cualquiera de los tres", "los tres widgets" | "cualquiera de los cuatro", "los cuatro widgets", más el bloque del mediano (ver Pruebas) |

### Criterios de aceptación V3

- **CA-V3-1.** En iOS 16 o posterior, la galería de widgets ofrece el mediano junto al pequeño, con el nombre "Elena" y la descripción aprobada. Los otros tres tamaños siguen igual.
- **CA-V3-2.** Para cada estado (E0 a E7, metas vencidas y Oculto), el mediano muestra exactamente lo de la tabla "Qué muestra el mediano en cada estado". Se verifica con una función pura en Swift (qué columnas y qué bloques se ven) y con las capturas.
- **CA-V3-3.** Datos iguales al pequeño: con el mismo `ElenaEntry`, el mediano y el pequeño muestran el mismo estado, el mismo tiempo, la misma hora de cierre y el mismo "X de 4"; y cada pilar del mediano está cumplido si y solo si su círculo del pequeño está relleno (16 combinaciones).
- **CA-V3-4.** Los 4 pilares aparecen en el orden de Hoy con los nombres "Sueño", "Agua", "Ejercicio" y "Comida", carácter por carácter. Cumplido = círculo relleno, pendiente = aro, también en tintado.
- **CA-V3-5.** Legibilidad: con texto del sistema en Large, ningún texto del mediano mide menos de 15 pt, ningún texto se monta sobre otro y ninguno usa opacidad menor al 85 %. Con texto en xxxLarge y en accesibilidad 5, el estado y "X de 4" se ven completos y nada se corta a mitad de palabra (capturas).
- **CA-V3-6.** Fondo: en claro, blanco; en oscuro, `bgSurface`; en tintado, el que pone iOS. En iOS 16 el contenido lleva el mismo margen que el pequeño (no se trata como widget de bloqueo).
- **CA-V3-7.** Privacidad (CA-14): con "Ocultar mis datos" activado y el teléfono bloqueado, donde iOS muestre el mediano (por ejemplo, la vista Hoy al deslizar a la derecha desde la pantalla de bloqueo), solo se ve logo, "Elena" y "Desbloquea para ver tu día": sin cronómetro, barra, conteo, círculos ni nombres de pilar. Con el ajuste desactivado (por defecto), se ven los datos. Se acepta en iPhone real.
- **CA-V3-8.** Detección: con solo un mediano de Elena puesto, la consulta a iOS lo informa como `home_medium` y la fila "Pon a Elena en tu pantalla" desaparece (CA-20). Al quitarlo, vuelve. Se registran `widget_installed` y `widget_removed` con `widget_kind = home_medium`.
- **CA-V3-9.** Tocar el mediano abre Elena en `/dashboard` (CA-11) con la URL `elena://hoy?src=widget&kind=home_medium`, y `widget_opened` lleva `widget_kind = home_medium`. Ningún otro tamaño cambia su valor.
- **CA-V3-10.** VoiceOver lee el mediano en orden: estado completo (por ejemplo, "Ayunando, 13 horas 20 minutos" o "Ayuno: meta cumplida"), "Metas de hoy, 2 de 4" y cada pilar ("Sueño, cumplida", "Agua, pendiente"…). En Oculto lee solo "Elena, Desbloquea para ver tu día". El logo junto al título no se lee.
- **CA-V3-11.** El paso 3 de la guía muestra el texto aprobado en P-V3-1, carácter por carácter, y la guía sigue cumpliendo CA-18 (texto doble, sin desbordes).
- **CA-V3-12.** No regresión: el contrato `WidgetSnapshot`, lo que escribe Dart, `WidgetDisplayLogic` y las vistas del pequeño, el rectangular y el circular no cambian. Las capturas de la v2 de esos tres tamaños salen iguales (salvo P-V3-2, si Carlos elige unificar el nombre de VoiceOver).

### Casos borde

- **iPhone SE (4,7"):** el mediano mide 321 × 148 pt. Debe cumplir CA-V3-5 en ese tamaño; si "Metas de hoy · X de 4" no cabe, se usa "Metas" o dos líneas.
- **iPhone Pro Max:** 364 × 170 pt. El contenido no se estira de forma rara: las columnas mantienen la mitad y el sobrante queda como aire.
- **StandBy:** iOS solo usa widgets pequeños en StandBy, así que el mediano no aparece ahí. No hace falta nada.
- **Vista Hoy con el teléfono bloqueado:** es el único lugar donde el mediano se ve bloqueado. Aplica CA-V3-7. El texto aprobado de "Tu privacidad" ("Lo que muestra Elena en la pantalla de bloqueo se ve aunque tu iPhone esté bloqueado") ya lo cubre; no se cambia.
- **Pila inteligente (Smart Stack):** si la persona mete el mediano en una pila, iOS lo informa igual en `getCurrentConfigurations`; la fila desaparece.
- **Pequeño y mediano puestos a la vez:** muestran los mismos datos y se redibujan juntos (`reloadAllTimelines`). `widget_installed` se registra una vez por tipo.
- **Cambio de cuenta, sin red, varios ciclos el mismo día, zona horaria:** el mediano lee el mismo snapshot que el pequeño, así que hereda los casos de la sección "Casos borde" sin cambios (E0 al cerrar sesión, nada de red, metas a 0 de 4 al iniciar otro ciclo, horas en la zona actual del teléfono).
- **Personas que ya tienen el build 98 con el pequeño:** el pequeño no cambia y sigue puesto. El mediano aparece en la galería al actualizar; no se avisa ni se reemplaza nada. La fila de Perfil no vuelve a aparecer, porque ya hay un widget.
- **App vieja con iOS que informa un mediano:** no aplica; el mediano solo existe desde el build que incluye V3, y la misma build ya lo traduce.
- **Día de descanso, protocolo "Ninguno", ayuno bloqueado por el cribado:** igual que el pequeño (E5 o E6), con los nombres de los pilares a la derecha.

### Fuera de alcance V3
- Barras de avance por pilar y cualquier dato nuevo del contrato (propuesta B).
- Tamaño grande (`systemLarge`) y el extragrande.
- Familia "en línea" (`accessoryInline`) de la pantalla de bloqueo.
- Cambiar el pequeño, el rectangular o el circular, salvo lo que decida P-V3-2.
- Configurar qué pilares muestra el mediano.
- Textos de salud, horas de meta ("Meta 16 h"), puntaje, racha, peso, IMR, % de grasa o glucosa.
- Imágenes nuevas en la guía.

### Restricciones
- **Legibilidad 55+:** CA-V3-5. Mínimo 15 pt desde Large, `ViewThatFits` para texto grande, nada de gris pequeño.
- **Coherencia con Hoy y con el sitio:** los nombres y el orden de los pilares son los de Hoy; los checks son la misma regla (CA-8). No cambia ningún cálculo de salud: nada que comparar con `Web_Site`.
- **Datos de salud y Ley 1581:** no se guarda ni se muestra nada que el pequeño no muestre ya. Los nombres de los pilares son texto fijo. CA-14 y CA-17 no cambian. Revisión de privacidad nueva: no aplica (decisión 3).
- **Ciencia-coherencia:** no aplica, sin textos de salud.

### Pruebas V3

**Swift (esquema `ElenaWidgetTests`):**
1. Función pura de disposición del mediano (por ejemplo, `mediumSections(state:goalsVisible:)` en `WidgetPresentation.swift`, solo Foundation): para E0–E7, metas vencidas y Oculto, devuelve qué se ve a la izquierda y a la derecha según la tabla (CA-V3-2). En Oculto, ningún bloque de datos.
2. Nombres y orden de los pilares: "Sueño", "Agua", "Ejercicio", "Comida", alineados con `goals.segments` (CA-V3-4).
3. Valor de Analytics por familia: los cuatro valores, y el mediano da `home_medium`, no `home_small` (CA-V3-9). Si la traducción vive en una función pura, se prueba ahí.
4. Las 12 pruebas existentes siguen en verde sin tocarlas.

**Dart (`flutter test`):**
5. `widget_kind_test.dart`: la lista pasa a `lock_rect`, `lock_circular`, `home_small`, `home_medium`; `fromFamily('systemMedium')` da `homeMedium` (cambia a propósito la línea 57); `shouldShowWidgetRow` con solo `homeMedium` da `false`.
6. `method_channel_home_widget_bridge_test.dart`: una respuesta con `systemMedium` se traduce a `homeMedium`.
7. `home_widget_analytics_test.dart`: lista cerrada con `home_medium`; `installed`, `removed` y `opened` con `homeMedium`.
8. `widget_deep_link_test.dart`: `elena://hoy?src=widget&kind=home_medium` da `WidgetKind.homeMedium` (la prueba ya recorre `WidgetKind.values`).
9. `widget_install_providers_test.dart`: pasar de ningún widget a solo `homeMedium` registra `widget_installed` y oculta la fila.
10. `widget_guide_screen_test.dart:109`: el paso 3 con el texto aprobado; la guía a escala 2,0 sin desbordes (CA-V3-11).

**Capturas de simulador** (en `docs/diseno/widget-v2/capturas-simulador/`, prefijo `mediano-`, con la herramienta `Harness.swift`):
- E1, E2, E3, E4, E5, E6, E7, E0 y Oculto, en oscuro y en claro, con texto Large, xxxLarge y accesibilidad 5 (54 capturas).
- E3 con la hora de la ventana ya vencida, y E1 con metas vencidas, en oscuro y claro (4).
- Tintado: E1, E2, E3 y E6 (4).
- E1 y E6 en 321 × 148 pt (iPhone SE) y 364 × 170 pt (Pro Max), en claro (4).
- Carlos las revisa antes del recorrido en iPhone real.

**Recorrido manual en iPhone real (Carlos, TestFlight), se agrega a la sección Widget de `docs/RELEASE_CHECKLIST.md`:**
- Poner solo un mediano: la fila de Perfil desaparece; quitarlo: vuelve (CA-V3-8).
- Tocar el mediano con la app cerrada y abierta en otra pantalla: abre Hoy (CA-V3-9).
- Comparar el mediano y el pequeño puestos a la vez: mismos datos (CA-V3-3).
- Con "Ocultar mis datos" activado, bloquear y deslizar a la vista Hoy: no se ven datos (CA-V3-7).
- Modo claro, oscuro, tintado y texto grande; VoiceOver (CA-V3-5, CA-V3-10).

### Preguntas abiertas V3 (3)
- **P-V3-1. ¿Qué dice el paso 3 de la guía?** Hoy dice "elige el tamaño pequeño", y eso ya no es la única opción. → **Por defecto: "Busca Elena y elige el tamaño pequeño o el mediano."** Alternativa: recomendar el mediano por la letra más grande ("Busca Elena y elige el tamaño mediano."), a costa de ocupar el doble de espacio en la pantalla.
- **P-V3-2. ¿"Comida" o "Comidas"?** El mediano muestra "Comida", como Hoy. El VoiceOver del pequeño ya publicado en el build 98 dice "Comidas". → **Por defecto: unificar a "Comida" en los dos tamaños** (un cambio de una palabra en `GoalsRow`, solo lo que lee VoiceOver). Alternativa: dejar el pequeño como está y aceptar la diferencia.
- **P-V3-3. ¿Cómo sale?** Los builds 97 y 98 fueron solo TestFlight interno y SPEC-326 sale después de la 1.0.2. → **Por defecto: build 99 solo para TestFlight interno, no se envía a revisión**, con su bloque en `docs/RELEASE_CHECKLIST.md`.

---

### Plan técnico V3 (orientativo, no es requisito)
- **Swift, extensión:** `.systemMedium` en `supportedFamilies`. `case .systemMedium: MediumView(...)` en `ElenaWidgetContent.content`. `MediumView` con `ViewThatFits(in: .vertical)` y las 5 variantes de la sección "Disposición". Reutiliza `BrandHeader`, `FastBar`, `GoalBadge`, `GoalsCount`, `GoalSegments`, `DetailText` y `SmallStyle` (renombrarlo a `HomeStyle` es opcional y va en un commit aparte, sin cambio de comportamiento).
- **Fondo:** `elenaWidgetBackground(isAccessory:)` pasa a recibir `family.isAccessory` (rectangular y circular) en vez de `family != .systemSmall`.
- **Enlace:** `deepLink` con `case .systemMedium: kind = "home_medium"`; el `default` deja de ser `home_small` y se listan las cuatro familias.
- **Runner:** en `HomeWidgetChannel.installedFamilies`, `case .systemMedium: return "systemMedium"`, y comentario de `:66-68` actualizado.
- **Dart:** `WidgetKind.homeMedium('home_medium')` y `'systemMedium' => WidgetKind.homeMedium` en `fromFamily`. Comentarios de `widget_kind.dart:1`, `analytics_events.dart:160-161` y `widget_deep_link.dart:4`. Texto del paso 3 en `WidgetGuideCopy.homeSteps`.
- **Capturas:** en `Harness.swift`, familia `("mediano", .systemMedium)` con marco de 338 × 158 (y 321 × 148, 364 × 170), vista anfitriona de al menos 400 pt de ancho y tintado también para el mediano.
- **Sin ADR nuevo:** el contrato y el App Group no cambian; `home_medium` amplía una lista cerrada de Analytics (decisión reversible).
- **Commits:** `SPEC-326: ampliación V3 aprobada` · `SPEC-326: mediano reconocido por la app (WidgetKind, canal, Analytics)` · `SPEC-326: vista del widget mediano` · `SPEC-326: paso 3 de la guía` · `SPEC-326: capturas del mediano y bloque del build en RELEASE_CHECKLIST`. Cada uno con `dart format`, `flutter analyze`, `flutter test` y `ElenaWidgetTests` en verde.

### Notas de implementación V3 (7-dic-2026)

- Código: `MediumView`, `MediumLayout`, `MediumPillars`, `MediumGoalsCount` y `RequiresWidth` en `ios/ElenaWidget/WidgetViews.swift`; `mediumSections`, `WidgetPillar` y `WidgetSize` (valor de Analytics de cada familia) en `WidgetPresentation.swift`. Sin cambios en `WidgetSnapshot`, `WidgetDisplayLogic` ni en lo que escribe Dart. `GoalsRow` del pequeño lee ahora los nombres de `WidgetPillar` (P-V3-2: VoiceOver dice "Comida"); las capturas del pequeño, el rectangular y el circular son idénticas byte a byte, salvo E1 y E2, que llevan un cronómetro vivo (solo cambian los segundos).
- Variante 4 de `ViewThatFits` (pilares en dos columnas de dos): se implementó con `RequiresWidth` (si el ancho natural no cabe, ocupa un alto imposible y `ViewThatFits` pasa a la siguiente variante), pero en la práctica no llega a elegirse: con "Ejercicio" a 15 pt cada celda mide más de 95 pt y la columna 150 pt. Con texto xxxLarge se pasa directo a los 4 círculos sin nombre (variante 5).
- "Metas de hoy · X de 4" casi nunca cabe en una línea en una columna de 150 pt a texto Large: el mediano usa "Metas" y "X de 4" en una línea (texto ya aprobado en V2-6).
- En el último recurso los círculos van en fila, centrados en vertical en la columna derecha.
- Los títulos y textos largos del mediano no llevan límite de líneas fuera del último recurso (con el límite, a texto máximo el título "Toca para registrar tu día" salía cortado con "…").
- El texto secundario ("Hasta las", etiqueta de metas) usa #334155 en claro y el color principal en oscuro (`SmallStyle.textSecondary`). La línea vertical entre columnas y los rieles de las barras usan `track`, que no es texto.
- Capturas: `docs/diseno/widget-v2/capturas-simulador/vistas-reales/mediano-*` (66). Arnés con `("mediano", .systemMedium)`, marco de 338 × 158 pt y también 321 × 148 y 364 × 170, y vista anfitriona de 400 pt.
- Pruebas: 5 nuevas en `ElenaWidgetTests` (17 en total) y, en Dart, `widget_kind_test`, `method_channel_home_widget_bridge_test`, `home_widget_analytics_test`, `widget_deep_link_test`, `widget_install_providers_test` y `widget_guide_screen_test`. Las pruebas de toque de la guía ahora hacen visible el botón antes de tocarlo: la frase más larga del paso 3 lo empuja unos píxeles fuera de la pantalla de prueba de 844 pt (no afecta a la persona: la guía se desplaza).

## Ampliación V4: avance por pilar

Estado: **APROBADA por Carlos el 10-dic-2026** (P-V4-1 a P-V4-3 respondidas, regla del sueño estimado y prerrequisito de rama; ver decisiones 4 a 9). Quedan 4 puntos de detalle con valor por defecto (P-V4-4 a P-V4-7), que no bloquean la implementación. Correcciones de ciencia-coherencia del 10-dic-2026 aplicadas en esta sección (✓ de la variante sin cifras, prueba de propiedad sobre la fracción dibujada, lectura de VoiceOver, trazo discontinuo del estimado, fakes de CA-8, regla del ✓ de Sueño en `PillarChecks.sleep`, bordes del agua y del ✓, validación de tipos en Swift y deuda anotada). **Privacidad, confirmada por defecto** (Carlos no dijo otra cosa; lo omitido toma el valor por defecto): los textos de "Tu privacidad" y del ajuste ("puede ver tu ayuno y tus metas") **no cambian**. Queda dicho que, con "Ocultar mis datos" apagado, la vista Hoy con el teléfono bloqueado mostrará en el mediano las horas de sueño y la marca "est." del estimado sin confirmar, además de las demás cifras. Base revisada: rama `spec-326-widget` en d3cdf90 (`pubspec.yaml` en 1.0.1+100). SPEC-331 leída en el worktree `elena_app-spec331` (rama `spec-331-sueno`); los nombres de código de SPEC-331 citados abajo son los de esa rama.

### Decisiones de Carlos (10-dic-2026)
Origen: Carlos probó el build 1.0.1+100 en su iPhone. El mediano se ve bien, pero los círculos vacíos de los pilares "como recordatorio estaría bien"; deben mostrar algún tipo de avance que motive a cumplir.
1. **Mediano:** cada pilar lleva un **anillo de color que se va llenando**, con los colores de pilar de Hoy y la paleta claro/oscuro ya aprobada (V2-5; en tintado y en bloqueo, un solo color), **y la cifra al lado**, por ejemplo "Agua 3 de 8" o "Ejercicio 20 de 30 min". Al cumplir, el anillo queda **lleno con ✓**.
2. **Pequeño:** también con avance, **solo anillos**, sin cifras.
3. **Comida:** el avance es **comidas registradas / comidas planeadas**, la misma regla que hoy decide el ✓ del widget. No es la calidad del plato que mide el anillo de Comida de Hoy.

**Al aprobar (10-dic-2026):**

4. **Agua en litros, como Hoy** (P-V4-1): "1,25 de 2,5 L", con coma decimal.
5. **Sin nombres de pilar en el mediano** (P-V4-2), en todos los tamaños de texto. El ícono dentro del anillo identifica el pilar y VoiceOver lee el nombre.
6. **El ✓ de Sueño sigue la regla de Hoy** (P-V4-3). La corrección de las metas de media hora va en una SPEC aparte.
7. **Fuente del sueño:** Apple Health, luego registro manual, luego el estimado del horario del onboarding (SPEC-331). Con el **estimado sin confirmar**: cifra con "est." (por ejemplo, "8 h est. de 8 h"), **anillo parcial en un tono más suave, nunca lleno**, y **sin ✓** hasta que la persona lo confirme en la app. Es coherente con SPEC-331: el estimado sin confirmar no cuenta para metas. **Sin ningún dato** (ni estimado): anillo vacío, sin cifra. Reemplaza la regla anterior de esta SPEC ("anillo vacío sin cifra con el estimado").
8. **Rama:** antes de implementar V4 se une `spec-331-sueno` en `spec-326-widget`, para que el widget lea la misma fuente de sueño de SPEC-331 (ver "Prerrequisito").
9. **Salida:** build solo para TestFlight interno.

Es la propuesta B del README de diseño (`docs/diseno/widget-v2/README.md`, puntos 6, 8 y 9), con anillos en lugar de barras. Lo demás de esta sección (contrato, formatos, disposición, estados, textos de VoiceOver, pruebas, plan) es propuesta de Claude.

**Lectura del orden de la decisión 7 (anotada, no preguntada).** SPEC-331, aprobada con P1 = sí, pone "En cama" de Apple Health entre Apple Health y el manual. Carlos no lo nombró aquí; el widget no decide el orden, lee el sueño que SPEC-331 ya resolvió. "En cama" se trata como dato de Apple Health: cifra sin "est." y con ✓ según la regla de Hoy.

### Prerrequisito: SPEC-331 unida en esta rama (decisión 8)
- Se hace un **merge** (no rebase, como pide la sección "Publicación" de SPEC-331) de `spec-331-sueno` en `spec-326-widget`, **antes del primer commit de código de V4**.
- Después del merge, `flutter test` y `ElenaWidgetTests` deben quedar en verde, con las pruebas de SPEC-331 incluidas, antes de seguir.
- **Riesgo que aparece con el merge, aunque V4 no se haya empezado:** con SPEC-331, `SleepState.lastLog` también trae el estimado sin confirmar, y `currentCycleSleepProvider` lo entrega. El widget de V3 (`widgetGoalChecksProvider`, `home_widget_providers.dart:38, 49-52`) aplica `PillarChecks.sleep` a esa duración, así que **marcaría Sueño cumplido con un estimado sin confirmar**, mientras Hoy no lo marca (`sleep_pillar_ring.dart:44-51` en `spec-331-sueno`). Eso rompe CA-8. Se corrige en los primeros commits después del merge, antes de cualquier otro código de V4 (CA-V4-18), y ningún build sale de la rama entre el merge y esa corrección.
- Lo pendiente de SPEC-331 (su prueba manual en TestFlight y la decisión (b) del tope de calidad 0,7 para el IMR) se cierra en SPEC-331. Unirla aquí no la da por aprobada para la App Store.

### Propósito
Quien mira el widget hoy ve qué pilares cumplió, pero no cuánto le falta en los demás. Ver "1,5 de 2,5 L" o "20 de 30 min" junto a un anillo a medio llenar le dice a la persona de 55+ que está cerca y la invita a terminar, sin abrir la app. El widget sigue sin calcular nada de salud: muestra las mismas cifras y metas que Hoy.

### Hechos verificados en el código (10-dic-2026)

| Dónde | Qué hay hoy | Qué significa para V4 |
|---|---|---|
| `lib/src/features/home_widget/application/home_widget_providers.dart:37-60` | `widgetGoalChecksProvider` lee `currentCycleSleepProvider`, `effectiveSleepGoalProvider`, `hydrationProvider.isGoalReached`, `exerciseProvider.todayMinutes`, `effectiveExerciseGoalProvider` (recortada a 1..240) y `nutritionProvider` (`mealsLoggedToday`, `targetMeals`), y aplica `PillarChecks`. | **Única fuente** del avance: las cifras salen de los mismos valores que ya deciden el ✓ (CA-V4-3). |
| `home_widget_providers.dart:176-213` y `home_widget_writer.dart:18-30` | `HomeWidgetSync` escucha `widgetSnapshotInputsProvider`, espera 400 ms y escribe solo si el JSON cambió; cada escritura pide `reloadAllTimelines`. | Si el avance entra en esos datos, registrar un vaso o un minuto de ejercicio ya dispara la escritura. No hace falta un disparador nuevo. |
| `ios/ElenaWidget/ElenaWidget.swift:61-68` | Línea de tiempo con `policy: .never`. | El widget **no** se actualiza solo: el avance cambia solo cuando la app escribe (CA-V4-6). |
| `lib/src/features/home_widget/domain/widget_snapshot.dart:22, 153-163, 191` | Contrato v1. `allowedKeys` sin campo de avance. Dart rechaza cualquier `v` distinto de 1. | Campo nuevo opcional `progress` (ver "Contrato"). |
| `ios/ElenaWidget/WidgetSnapshot.swift:68, 78-87` | Swift rechaza cualquier `v` distinto de 1 (muestra E0) e ignora las llaves que no conoce. | Un campo **opcional** dentro de v1 es compatible en los dos sentidos. Subir a v2 haría que un widget con datos v1 sin releer muestre E0. |
| `lib/src/features/dashboard/domain/pillar_checks.dart:13-17` | ✓ de Sueño: `duration.inHours >= goalHours` (horas **enteras**). | Con meta de 7,5 h hace falta dormir 8 h para el ✓. Con 7 h 45 min, Hoy muestra el anillo al 100 % y **sin** ✓. Se mantiene (decisión 6). |
| `dashboard_pillars_row.dart:124-126` | Anillo de Sueño de Hoy: minutos / (meta × 60), con tope en 1. | Avance de Sueño = minutos del ciclo / meta en minutos. |
| `sleep_pillar_card.dart:43-44` | La tarjeta de Sueño calcula su barra con 8 h fijas, no con la meta. | Diferencia ya existente en Hoy. El widget sigue al anillo de la fila (meta de "Mis objetivos"). Fuera de alcance. |
| `goals/domain/user_goal.dart:143-146`, `goal_setup_screen.dart:390-393` | Meta de sueño de 5 a 10 h en pasos de 0,5 h. Meta de agua de 1 a 4 L en pasos de 0,25 L. | Las metas pueden tener decimales: "7,5 h", "2,25 L". |
| `goals/application/pillar_goal_resolver.dart:34-41` | Agua sin meta en "Mis objetivos": 35 ml por kg, con 2 decimales (p. ej. 2,45 L). | Mismo valor que Hoy. |
| `hydration_notifier.dart:29-54`, `hydration_pillar_card.dart:31, 42` | El agua se guarda en **litros**. Hoy muestra "1.2 L / 2.5 L" (un decimal, con punto). Los botones suman 250 ml y 500 ml. Hoy no cuenta vasos. | El widget habla en litros, con coma (decisión 4). |
| `dashboard_pillars_row.dart:98-109, 326` | El anillo de Comida de Hoy mide la calidad del plato o la adherencia a la Minuta. El ✓ es `registradas >= planeadas`. | Por la decisión 3, el anillo de Comida del widget **puede no coincidir** con el % del anillo de Comida de Hoy. Sí coincide el ✓. |
| `nutrition/application/meal_target_service.dart:61-68` | Comidas planeadas: de 1 a 3 según el protocolo. Nunca 0. | Nunca se divide por 0 en Comida. |
| `sleep/domain/sleep_source.dart`, `grep SleepSource.estimated` | En `spec-326-widget` no se crea ningún registro estimado: `estimated` solo se usa como etiqueta. | Con el merge de SPEC-331 (decisión 8) aparece el estimado. |
| `spec-331-sueno`: `sleep_notifier.dart:26-51` | `SleepState.lastLog` = el sueño que vale ahora (Apple Health > "En cama" > manual > estimado). `isEstimateUnconfirmed` marca el estimado sin confirmar. `countedLog` = `lastLog` salvo ese caso. | El widget lee `lastLog` (vía `currentCycleSleepProvider`) para la cifra, y la marca para "est." y el ✓. |
| `spec-331-sueno`: `sleep_notifier.dart:727-738` | `cycleSleepIsUnconfirmedEstimateProvider`: `true` si el sueño del ciclo es el estimado sin confirmar. Lo usan el anillo de Hoy y "Tu avance de hoy". | **Única fuente** de la marca "est." del widget (CA-V4-3, CA-V4-10). |
| `spec-331-sueno`: `sleep_pillar_ring.dart:44-61` | Hoy, con el estimado sin confirmar: anillo de Sueño **vacío**, sin porcentaje y sin ✓. "Tu avance de hoy" dice "8.0h estimadas con tu horario". | El ✓ coincide. **El anillo no:** por la decisión 7 el widget muestra el anillo parcial en tono suave. Diferencia esperada (ver "Coherencia"). |
| `spec-331-sueno`: SPEC-331, "Definiciones" y CA-5, CA-15 | El estimado solo existe después de la hora de despertar del perfil. Se confirma con "Sí, desperté" (queda estimado confirmado) o con "Corregir mis horas" (queda manual). Apple Health lo reemplaza al llegar. | Las tres salidas del estado "est." del widget (casos borde). |
| `home_widget_providers.dart:38, 49-52` | El ✓ de Sueño del widget aplica `PillarChecks.sleep` a `currentCycleSleepProvider`, sin mirar la marca del estimado. | Tras el merge daría ✓ con el estimado sin confirmar. Se corrige primero (CA-V4-18). |
| `ios/ElenaWidget/WidgetViews.swift:278-337, 851-897, 940-961` | `GoalBadge` (relleno o aro), `GoalsRow` (pequeño), `MediumPillars` y las 5 variantes de `MediumView`. | Se reemplazan los círculos por anillos con avance en el pequeño y el mediano. |
| `WidgetViews.swift:1135`, `WidgetPresentation.swift:81-86` | `.privacySensitive` solo con "Ocultar" activo. `MediumSections.showsData` ya cuenta los pilares como datos. | Oculto sigue sin anillos ni cifras (CA-V4-9). |
| `Web_Site/metamorfosis-web/src/lib/legacy/elenaAppAdapter.ts:182-187` | El sitio solo lee `exerciseGoalMinutes` del perfil; no muestra avance diario por pilar. | Nada que cambiar en el sitio. Ver "Coherencia". |

### Contrato de datos (lo que la app deja en el teléfono)

**Campo nuevo, opcional, dentro del contrato v1:** `progress`, con un objeto por pilar. `cur` y `goal` son enteros, en unidades fijas. Sueño puede llevar además `est`:

| Pilar | Llave | `cur` (actual) | `goal` (meta) |
|---|---|---|---|
| Sueño | `progress.sleep` | minutos del sueño del ciclo (`currentCycleSleepProvider`, que con SPEC-331 entrega `lastLog`: Apple Health, "En cama", manual o estimado) | meta de "Mis objetivos" (`effectiveSleepGoalProvider`) × 60, redondeada al minuto con `.round()` explícito (nunca truncada) |
| Agua | `progress.water` | ml del ciclo (`currentAmountLiters` × 1000, redondeado) | ml de la meta (`dailyGoalLiters` × 1000, redondeado) |
| Ejercicio | `progress.exercise` | minutos del ciclo (`todayMinutes`) | `effectiveExerciseGoalProvider` recortada a 1..240, la misma que usa el ✓ |
| Comida | `progress.meals` | comidas registradas (`mealsLoggedToday`) | comidas planeadas (`targetMeals`) |

- **`progress.sleep.est`** (booleano): se escribe **solo** con valor `true`, cuando `cycleSleepIsUnconfirmedEstimateProvider` es `true`. Con Apple Health, "En cama", manual o estimado confirmado no se escribe.

Ejemplo: `"progress": {"sleep": {"cur": 400, "goal": 480}, "water": {"cur": 1250, "goal": 2500}, "exercise": {"cur": 20, "goal": 30}, "meals": {"cur": 1, "goal": 2}}`. Con el estimado sin confirmar: `"sleep": {"cur": 480, "goal": 480, "est": true}`.

- **El ✓ sigue saliendo de `goals`**, que no cambia. `progress` solo sirve para dibujar el anillo y escribir la cifra. Así el ✓ y el anillo lleno no pueden contradecirse (ver "Regla del anillo").
- **Quién escribe:** la app, con el mismo escritor de hoy (`HomeWidgetSync` → `HomeWidgetWriter`). El widget no escribe nada.
- **Cuándo se refresca:** cada vez que cambia algún valor de la tabla dentro de la app: registrar o descontar agua, registrar o borrar ejercicio o comida, registrar o editar sueño, importar de Apple Health mientras la app corre, cambiar una meta en "Mis objetivos" o cambiar de protocolo. También al pasar a segundo plano (CA-13). **El widget no se actualiza solo:** lo que se registre en otro teléfono o en el sitio se ve al abrir la app en este iPhone (mismo caso borde de la SPEC base).
- **Sueño sin cifra:** si no hay ningún sueño del ciclo (ni registro ni estimado), `progress.sleep` no se escribe. El estimado sin confirmar **sí** se escribe, con `est: true` (decisión 7).
- **`goals.sleep` con el estimado sin confirmar es siempre `false`**, aunque las horas alcancen la meta, igual que el ✓ de Hoy con SPEC-331.
- **Compatibilidad:**
  - Datos escritos por el build 100 o anterior (sin `progress`), que el widget nuevo lee antes de que la app vuelva a abrirse: se dibuja como hoy (círculo relleno o aro, sin cifra).
  - Un pilar que falte, o que traiga valores no válidos (negativo, no entero, meta 0, o `est` presente y distinto de `true`): ese pilar se dibuja como hoy y los demás con avance.
  - Un widget del build 100 que lea datos con `progress` (por ejemplo, al instalar un build anterior desde TestFlight) ignora la llave y se ve como hoy. Ninguno de los dos cae a E0.
  - **`v` sigue en 1**: el cambio es compatible (punto 4 del ADR 0001). Se registra como enmienda del ADR 0001, que lista los campos permitidos.

### Avance y meta de cada pilar
- **Fuente:** los mismos valores que Hoy en el mismo momento (tabla del contrato). El día es el día metabólico (CA-9, CA-10): con ciclo abierto, desde el inicio del ciclo; sin ciclo, desde la medianoche, igual que Hoy.
- **Sueño (decisión 7):** el widget no elige la fuente; toma el sueño del ciclo que ya resolvió SPEC-331 (Apple Health > "En cama" > manual > estimado). El estimado sin confirmar **se muestra como avance**, marcado "est." y en tono suave, pero **nunca cuenta como cumplido** (CA-V4-10). El ✓ de Sueño de Hoy y el del widget salen de la misma función: `PillarChecks.sleep` por horas enteras (decisión 6), con un parámetro de estimado sin confirmar que da `false` (CA-V4-18). Hoy y el widget llaman a esa misma función; ninguno repite la condición por su cuenta.
- **Topes:** con más del 100 %, el anillo se ve lleno con ✓ y la cifra muestra el valor real ("45 de 30 min", "3 de 2").

### Regla del anillo (✓ y lleno coinciden siempre)
- **Cumplido** (`goals.<pilar> = true`): anillo lleno, es decir, círculo relleno con el color del pilar y ✓. Dónde va el ✓ depende de si hay cifra a su lado (P-V4-4):
  - **Pequeño y variante 4 del mediano (sin cifras):** ✓ calado en el centro del anillo, como hoy.
  - **Variantes 1 a 3 del mediano (con cifra):** ícono del pilar calado en el centro y ✓ a la derecha de la cifra, al mismo tamaño que ella ("2,5 de 2,5 L ✓"). Si la cifra se parte antes de "de", el ✓ va pegado al final de la segunda línea ("de 2,5 L ✓"); **nunca queda solo en una línea**.
- **Pendiente:** riel completo en el color de riel (`track`) y arco en el color del pilar, desde las 12 y en el sentido del reloj, con el ícono del pilar en el centro. Fracción = `cur / goal`, **con tope de 0,9**: un pilar pendiente nunca se ve lleno, aunque `cur >= goal` (caso del sueño con meta de media hora, decisión 6) o aunque le falte muy poco. Con extremos redondeados, cualquier avance mayor que 0 se ve al menos como un punto.
- **Sueño estimado sin confirmar** (`est: true`): como "Pendiente", pero el arco va con **trazo discontinuo en todos los modos (claro, oscuro y tintado)** y, además, en un **tono más suave** del color de Sueño, con la misma fracción y el mismo tope de 0,9. Así se entiende por la forma y no solo por el color (P-V4-5). Nunca lleno y nunca ✓, aunque las horas estimadas alcancen la meta. Propuesta del tono: el color de Sueño de `WidgetPaletteSpec` al 50 % de opacidad sobre el fondo (el arco no es texto, así que no le aplica el mínimo del 85 %). El tono y el largo de los trazos se ajustan con las capturas para que se distinga del arco normal. En tintado, iOS pone un solo color: el trazo discontinuo es lo que lo distingue.
- **Sin dato de sueño** (sin registro ni estimado): solo el riel con el ícono de Sueño en el centro. Sin arco, sin cifra, sin ✓.
- **Sin avance utilizable** (sin `progress`, pilar faltante o valores no válidos): como hoy. Relleno con el ícono si está cumplido; aro con el ícono si está pendiente.
- Se entiende por forma y no por color (relleno con ✓ frente a arco abierto continuo frente a arco abierto discontinuo del estimado), también en tintado.

### Qué se ve en cada estado

| Estado | Pequeño | Mediano |
|---|---|---|
| E1, E2, E3, E5 con metas vigentes | 4 anillos con avance | 4 pilares con anillo (ícono dentro) y cifra, sin nombre |
| E6 con metas vigentes | Igual (el "X de 4" y la barra de 4 tramos de la izquierda no cambian) | Igual |
| E4 y metas vencidas (CA-9, CA-10) en cualquier estado | Sin anillos ni cifras ("Toca para registrar tu día"), como hoy | Igual |
| E0, E7 | Sin metas, como hoy | Igual |
| Oculto | Sin anillos ni cifras | Sin anillos ni cifras |
| Rectangular y circular (bloqueo), cualquier estado | **Sin cambios**: sin avance por pilar | — |

"Metas de hoy · X de 4" no cambia y sigue contando los ✓.

### Textos de las cifras (solo mediano)

Español neutro. Coma decimal y sin ceros sobrantes ("2,5", "2,25", "7,5"; nunca "2,50" ni "2.5").

| Pilar | Formato | Ejemplos |
|---|---|---|
| Sueño | `{h} h {m} min de {meta} h`; sin minutos: `{h} h de {meta} h`; menos de 1 h: `{m} min de {meta} h` | "6 h 40 min de 8 h", "8 h de 7,5 h" |
| Sueño, estimado sin confirmar (decisión 7) | Lo mismo, con " est." antes de " de": `{h} h {m} min est. de {meta} h`, `{h} h est. de {meta} h` | "8 h est. de 8 h", "7 h 30 min est. de 7,5 h" |
| Agua | `{actual} de {meta} L` con el formateador único `formatLiters`: 1 decimal si es exacto, 2 si no (decisión 4 y decisión de agua "2,0 L" de SPEC-332; Hoy usa 1 decimal con punto, ver P-V4-7) | "1,25 de 2,5 L", "0,0 de 2,45 L", "0,5 de 2,0 L" |
| Ejercicio | `{actual} de {meta} min` | "20 de 30 min", "0 de 20 min" |
| Comida | `{registradas} de {planeadas}` | "1 de 2" |

- **Agua, coherencia con el ✓:** la cifra actual sale de `cur` (ml) cortado (no redondeado) a 2 decimales de litro. Si el pilar no está cumplido, la cifra actual nunca se muestra igual ni mayor que la meta. Si está cumplido, nunca se muestra menor. Reglas concretas:
  - **Sin ✓ y `cur` ≥ `goal`** (puede pasar porque el ✓ de agua compara litros sumados en coma flotante, y al pasar a ml redondeados `cur` puede igualar la meta sin que `isGoalReached` sea `true`): la cifra actual baja a **meta − 0,01 L** (por ejemplo, "2,44 de 2,45 L"). El anillo sigue con el tope de 0,9.
  - **Con ✓ y cifra cortada menor que la meta:** la cifra actual se muestra igual a la meta.
- **Sueño sin ningún dato** (ni registro ni estimado): solo el anillo vacío con el ícono, sin cifra. No se muestra "0 h": la noche puede no haber llegado todavía de Apple Health, o aún no es la hora de despertar del perfil.
- **VoiceOver** (pequeño y mediano, en el orden de Hoy). Es el único lugar del mediano donde se dice el nombre del pilar (decisión 5), así que **siempre** empieza por él: "{pilar}, {cifra hablada}, cumplida|pendiente". Por ejemplo: "Agua, 1,25 de 2,5 litros, pendiente", "Ejercicio, 20 de 30 minutos, pendiente", "Sueño, 6 horas 40 minutos de 8 horas, pendiente", "Sueño, 8 horas de 7,5 horas, cumplida", "Comida, 1 de 2 comidas, pendiente". Con 1, la unidad va en singular: "1 hora", "1 minuto" (por ejemplo, "Sueño, 7 horas 1 minuto de 7,5 horas, pendiente"). Estimado sin confirmar (P-V4-6): "Sueño, estimado, 7 horas 30 minutos de 7,5 horas, sin confirmar". Sin cifra: "{pilar}, cumplida|pendiente", como hoy.
- Ningún texto afirma nada de salud. "h", "min", "L", "de" y "est." son unidades o marcas, no textos nuevos de contenido. "est." es el texto literal de Carlos.

### Disposición y texto grande (55+)
- **Sin nombres de pilar en el mediano (decisión 5):** ninguna variante, en ningún tamaño de texto (de xSmall a accesibilidad 5), muestra "Sueño", "Agua", "Ejercicio" ni "Comida" como texto visible. El ícono del pilar (el mismo de Hoy y del pequeño) va dentro de su anillo; el orden de arriba abajo es el de Hoy. VoiceOver lee el nombre.
- **Mínimo 15 pt desde Large**, como CA-V3-5: la cifra mide al menos 15 pt con el texto del sistema en Large o mayor. No usa `minimumScaleFactor` que la deje por debajo, ni opacidad menor al 85 %, tampoco en el estimado (el tono suave es solo del arco, no de la cifra). Por debajo de Large rige la nota de la v2.
- **Anillo:** en el mediano, de al menos 24 pt de diámetro y trazo de al menos 3 pt, con el ícono legible en el centro. En el pequeño, del mismo tamaño que los círculos de hoy.
- **Fila de pilar del mediano:** anillo y, a su derecha, la cifra. Si no cabe en una línea, la cifra puede partirse en dos **solo antes de "de"** ("7 h 30 min est." / "de 7,5 h"). Nunca se corta con "…" ni a mitad de un número o unidad. En el cumplido, el ✓ va al final de la cifra y, si se parte, al final de la segunda línea; nunca queda solo en una línea.
- **Mediano, `ViewThatFits` de más a menos** (reemplaza las 5 variantes de V3; queda en 4 porque ya no hay variantes con nombre):
  1. Completo: logo, barra del ayuno y, por pilar, anillo con ícono y cifra.
  2. Sin logo.
  3. Sin barra del ayuno (ni barra de 4 tramos en E6).
  4. Último recurso: los 4 anillos en fila, sin cifras, con "X de 4" visible y el texto limitado a xxxLarge. Como no hay cifra, el anillo cumplido lleva el ✓ calado en el centro, como en el pequeño (P-V4-4).

  Los 4 pilares usan siempre la misma variante: no se mezclan filas con cifra y filas sin cifra. El estado y "X de 4" se ven completos en todas las variantes.
- **Proporción de columnas:** puede dejar de ser mitad y mitad si así cabe la cifra sin bajar de 15 pt, siempre que la columna izquierda siga cumpliendo CA-V3-5 (se decide con las capturas). Sin los nombres, la columna derecha necesita menos ancho que en V3.
- **Pequeño:** misma disposición y mismo `ViewThatFits` de V2-7. Solo cambian los círculos por anillos.
- **Colores:** los de `WidgetPaletteSpec.dark` y `.light` (V2-5), sin colores nuevos (el tono suave del estimado es el color de Sueño con opacidad, no un color nuevo). En tintado, el arco y el relleno cumplido van en el color que pone iOS, y el riel en el tono secundario. El arco del estimado lleva trazo discontinuo en los tres modos (P-V4-5).

### Privacidad
- **Lo que se agrega al teléfono:** minutos de sueño (y si son un estimado sin confirmar), ml de agua, minutos de ejercicio, comidas registradas y planeadas, y sus metas. Es un dato de salud más fino que el "sí/no" de hoy (Ley 1581, art. 5). Se descarta la idea del README de guardar el avance redondeado a cuartos, porque la decisión 1 pide la cifra. Se mitiga así:
  - se queda solo en el `UserDefaults` del App Group;
  - se borra al cerrar sesión, al eliminar la cuenta y al cambiar de cuenta (CA-15, CA-16);
  - no va a Firestore, Analytics, Crashlytics ni a los registros de la app (el escritor solo registra el texto del error, nunca el JSON);
  - nunca incluye peso, IMR, % de grasa, glucosa ni diagnósticos.
- **Con "Ocultar" activado y el teléfono bloqueado:** ni anillos ni cifras, en ningún tamaño ni lugar. Solo logo, "Elena" y "Desbloquea para ver tu día" (CA-14).
- **Sin "Ocultar" (por defecto):**
  - Pantalla de inicio desbloqueada: pequeño con anillos y mediano con cifras. Solo los ve quien ya tiene el teléfono desbloqueado.
  - StandBy (bloqueado, solo el pequeño): los anillos, sin cifras.
  - Vista Hoy desde la pantalla de bloqueo (bloqueado, mediano): **las cifras se ven**. Es la decisión 7 (datos visibles por defecto), con la misma exposición que ya aprobó V3.
  - Los textos aprobados de "Tu privacidad" y del ajuste ("puede ver tu ayuno y tus metas") ya cubren el avance de las metas. **No cambian** (confirmado por defecto el 10-dic-2026, ver "Estado"). Con "Ocultar" apagado, la vista Hoy con el teléfono bloqueado mostrará las horas de sueño y "est.".
- **Pantalla de bloqueo (rectangular y circular): sin cambios.** El README mostró que las barras o anillos por pilar no se leen a ese tamaño.

### Coherencia con Hoy y ciencia-coherencia
El widget no calcula nada de salud ni crea metas: copia los valores que Hoy ya usa. No cambia IMR, % de grasa ni día metabólico. El sitio no muestra avance diario por pilar; solo lee `exerciseGoalMinutes`. Nada que comparar en `Web_Site`.

**Diferencia esperada con Hoy en el sueño estimado (decisión 7).** Con el estimado sin confirmar, Hoy (con SPEC-331) deja el anillo de Sueño vacío y sin porcentaje; el widget muestra el anillo parcial en tono suave con "est.". Lo que sí coincide: ninguno de los dos da ✓, ninguno lo cuenta en "X de 4" ni en la racha, y las horas son las mismas (las de "8.0h estimadas con tu horario" de "Tu avance de hoy"). Alinear el anillo de Hoy con el del widget, si Carlos lo quiere, va en otra SPEC.

**ciencia-coherencia debe verificar** (registro en el bloque del build):
1. Que cada meta del widget es la de Hoy en el mismo momento: Sueño (`effectiveSleepGoalProvider`), Agua (`PillarGoalResolver.hydrationLiters`: "Mis objetivos" o 35 ml/kg), Ejercicio (`effectiveExerciseGoalProvider`, 1..240) y Comida (`targetMeals` del protocolo).
2. Que el ✓ de cada pilar sigue siendo el de Hoy (CA-8, con la condición de SPEC-331 para Sueño) y que el anillo lleno coincide con él.
3. La regla de Sueño por horas enteras (decisión 6) y su efecto visible ("7 h 45 min de 7,5 h" sin ✓).
4. Que el estimado sin confirmar se presenta como estimado ("est.", trazo discontinuo y tono suave, nunca lleno ni ✓) y que el widget usa la misma fuente y la misma marca que SPEC-331 (`currentCycleSleepProvider` y `cycleSleepIsUnconfirmedEstimateProvider`).
5. Que el anillo de Comida del widget (registradas/planeadas) no se presenta como "calidad" y que su diferencia con el % de Hoy es esperada (decisión 3).
6. Que ningún texto nuevo afirma nada de salud. Solo hay cifras, unidades y "est.".

### Cambios a la SPEC aprobada (se aplican al aprobar V4)

| Dónde | Hoy dice | Pasa a decir |
|---|---|---|
| Sección 6, último punto | "el estado, las horas de inicio y de fin, los conteos de metas y el ajuste de ocultar" | Se agrega: "y el avance de cada meta (minutos de sueño y si son un estimado sin confirmar, ml de agua, minutos de ejercicio, comidas registradas y planeadas, con sus metas)" |
| CA-17 | "solo los campos permitidos en la sección 6" | Igual, con `progress` y sus llaves internas (`cur`, `goal`, `est`) en la lista cerrada |
| Sección 1, pequeño | "con un ícono por meta" | "con un anillo de avance por meta" |
| Sección 1, mediano | "lo mismo que el pequeño, con el nombre de cada pilar y letras más grandes (ampliación V3)" | "lo mismo que el pequeño, con anillo de avance y cifra por pilar, sin nombre visible (VoiceOver lo lee), y letras más grandes (V3 y V4)" |
| V3, decisión 2 y "Propósito" | "con el nombre de cada pilar" / "el nombre de cada pilar se lee sin adivinar el ícono" | Queda sustituido por la decisión 5 de V4: el pilar se reconoce por el ícono dentro del anillo y por el orden de Hoy; el nombre solo en VoiceOver |
| V3, "Qué muestra el mediano en cada estado" | "Los 4 pilares con nombre"; "cada uno con su círculo […] y su nombre" | "Los 4 pilares con anillo y cifra, sin nombre" |
| V3, "Disposición", fila de pilar | "círculo de 24 pt […] + nombre en estilo `.body` seminegrita" | Anillo de 24 pt o más con el ícono + cifra de 15 pt o más desde Large (V4, "Disposición") |
| V3, "Textos con texto grande" | 5 variantes, con nombres y dos columnas de dos | Las 4 variantes de V4, ninguna con nombres |
| CA-V3-4 | "con los nombres 'Sueño', 'Agua', 'Ejercicio' y 'Comida', carácter por carácter" | Los 4 pilares en el orden de Hoy, cada uno con su ícono; los nombres, carácter por carácter, solo en VoiceOver (CA-V4-13, CA-V4-17) |
| V3, casos borde ("con los nombres de los pilares a la derecha") y restricciones ("los nombres y el orden de los pilares son los de Hoy") | Nombres visibles | Íconos y orden de Hoy a la derecha; los nombres solo en VoiceOver |
| V3, decisión 3 y "Fuera de alcance V3" | "Sin barras de avance por pilar" | Queda sustituido por V4 (anillos, no barras) |
| ADR 0001, punto 3 | `goals` con cuatro booleanos, "nada más" | Enmienda del 10-dic-2026: `progress` opcional con enteros, `v` sigue en 1 |
| Restricciones, "Coherencia" | "no calcula nada de salud" | Sin cambio; se agrega la verificación de ciencia-coherencia de V4 |

### Criterios de aceptación V4
- **CA-V4-1. Contrato.** El JSON escrito tiene `v = 1` y, si hay sesión y metas, `progress` con `water`, `exercise` y `meals` siempre, y `sleep` cuando hay sueño del ciclo (registro o estimado). Cada uno tiene `cur` y `goal`, enteros ≥ 0 en las unidades de la tabla. `sleep` puede llevar además `est: true`, y solo cuando el sueño es el estimado sin confirmar; nunca `est: false`. `allowedKeys` y la prueba de CA-17 cubren también las llaves internas. Nada más se agrega.
- **CA-V4-2. Compatibilidad.** Con los casos compartidos (`widget_cases.json`), un payload sin `progress`, con un pilar faltante o con valores no válidos (incluido `est` distinto de `true`) se dibuja como en el build 100 en ese pilar, y nunca da E0. La validación en Swift mira el **tipo real** del valor, no solo si se puede convertir: `cur` y `goal` valen solo si son números enteros (no booleanos: `as? NSNumber` acepta `true` como 1 y `1.5` como 1, y eso no basta), y `est` vale solo si es el booleano `true` (no el número 1). Casos de prueba: `cur: true`, `cur: 1.5`, `goal: "480"`, `est: 1` y `est: "true"` son no válidos. Un payload con `progress` leído por la lógica del build 100 da el mismo estado y las mismas metas que sin `progress`.
- **CA-V4-3. Misma fuente que Hoy.** Para valores dados de sueño del ciclo, marca de estimado sin confirmar, meta de sueño, litros y meta de agua, minutos y meta de ejercicio, comidas registradas y planeadas, `cur`, `goal` y `est` valen lo que dice la tabla del contrato. El sueño sale solo de `currentCycleSleepProvider` y la marca solo de `cycleSleepIsUnconfirmedEstimateProvider` (SPEC-331); el widget no tiene lógica propia de fuentes de sueño. Se prueba con los mismos providers falsos de `widget_goal_checks_test.dart`.
- **CA-V4-4. ✓ y anillo lleno coinciden siempre.** Para todos los casos de prueba (incluidas las 32 combinaciones de CA-8 ampliada, con y sin estimado sin confirmar; meta de sueño de 7,5 h con 7 h 45 min; agua de 2,45 L con 2,44 L y 2,45 L; ejercicio de 45 de 30 min; comidas de 3 de 2; y estimado sin confirmar de 8 h con meta de 8 h) y **en todas las variantes de `ViewThatFits`** del pequeño y del mediano: el anillo está lleno si y solo si `goals.<pilar>` es `true`, si y solo si se ve el ✓, y el ✓ de la cifra, el anillo y VoiceOver salen de la misma condición (`done` y no estimado) (en el centro del anillo en el pequeño y en la variante 4 del mediano; a la derecha de la cifra en las variantes 1 a 3). Si está pendiente o es estimado sin confirmar, la fracción dibujada es ≤ 0,9.
- **CA-V4-5. Cifras.** Cada cifra coincide carácter por carácter con los formatos de la tabla, incluido el estimado ("8 h est. de 8 h", "7 h 30 min est. de 7,5 h") y el agua en litros ("1,25 de 2,5 L"): coma decimal, formato de `formatLiters` (siempre al menos 1 decimal: "0,0", "2,0"; nunca más de 2) y la regla de agua (nunca igual o mayor que la meta sin ✓, nunca menor con ✓).
- **CA-V4-6. Refresco.** Al registrar o descontar agua, registrar o borrar ejercicio o comida, registrar o editar sueño, confirmar el estimado ("Sí, desperté" o "Corregir mis horas"), recibir el sueño de Apple Health con la app abierta, cambiar el horario de sueño en Perfil, o cambiar una meta en "Mis objetivos", el anillo y la cifra cambian en menos de 5 s después de volver a la pantalla de inicio (como CA-12). Si los valores no cambian, no se escribe (CA-13).
- **CA-V4-7. Estados.** El avance solo se dibuja en E1, E2, E3, E5 y E6 con metas vigentes. En E0, E4, E7, con metas vencidas y en Oculto no hay anillos ni cifras. Se prueba con una función pura de Swift para los nueve casos.
- **CA-V4-8. Pequeño.** Muestra 4 anillos con la misma fracción y el mismo ✓ que el mediano con el mismo `ElenaEntry`, y ninguna cifra.
- **CA-V4-9. Ocultar.** Con "Ocultar mis datos" activado y el teléfono bloqueado, ni el mediano (vista Hoy) ni el pequeño (StandBy) muestran anillos ni cifras. Se acepta en iPhone real.
- **CA-V4-10. Sueño según su fuente (decisión 7).** Con los providers de SPEC-331:
  - (a) Apple Health, "En cama", manual o estimado confirmado: cifra sin "est.", arco en el color normal de Sueño y ✓ según la regla de Hoy (decisión 6).
  - (b) Estimado sin confirmar: cifra con "est.", arco discontinuo en tono suave con fracción ≤ 0,9 y **sin ✓**; `goals.sleep = false` y "X de 4" no lo cuenta, aunque las horas estimadas alcancen la meta. Caso de prueba: perfil 22:00 a 6:00, meta de 8 h, sin Apple Health, a las 6:05 → "8 h est. de 8 h", anillo suave al 90 %, sin ✓.
  - (c) Sin ningún dato (por ejemplo, antes de la hora de despertar del perfil): anillo vacío con el ícono, sin cifra, sin ✓; no se escribe `progress.sleep`.
  - (d) Al confirmar en la app o al llegar Apple Health, el pilar pasa de (b) a (a) según CA-V4-6.
- **CA-V4-11. Legibilidad.** Con texto en Large, en iPhone de 6,1" y en SE (321 × 148 pt), ninguna cifra mide menos de 15 pt, ninguna se monta sobre otra ni se corta (solo se parte antes de "de"). En xxxLarge y en accesibilidad 5 se cumple el orden de `ViewThatFits` de V4, y el estado y "X de 4" se ven completos.
- **CA-V4-12. Forma y color.** En claro y oscuro, los anillos usan los colores de pilar de `WidgetPaletteSpec`, y el arco del estimado sin confirmar se distingue a simple vista del arco normal de Sueño (se acepta con las capturas). En claro, oscuro y tintado, cumplido (relleno con ✓), pendiente (arco continuo) y estimado sin confirmar (arco discontinuo) se distinguen por la forma, sin depender del color (P-V4-5).
- **CA-V4-13. VoiceOver.** Lee cada pilar empezando por su nombre ("Sueño", "Agua", "Ejercicio", "Comida", carácter por carácter), con el formato de la sección de textos, en el orden de Hoy, en el pequeño y en el mediano. El estimado sin confirmar se lee según P-V4-6 ("Sueño, estimado, 7 horas 30 minutos de 7,5 horas, sin confirmar"). Con 1, "hora" y "minuto" van en singular. En Oculto, solo "Elena, Desbloquea para ver tu día".
- **CA-V4-14. Bloqueo sin cambios.** Las capturas del rectangular y del circular salen iguales a las de V3 (salvo los segundos del cronómetro).
- **CA-V4-15. Cuentas.** Al cerrar sesión o cambiar de cuenta, el avance desaparece con el resto del snapshot (CA-15, CA-16). La cuenta nueva nunca ve cifras de la anterior.
- **CA-V4-16. No regresión.** Hoy no cambia (anillos, %, ✓ y `PillarChecks`, tal como quedan con SPEC-331). CA-8 sigue en verde. Las pruebas existentes de Swift y Dart, incluidas las de SPEC-331 que llegan con el merge, siguen en verde sin tocarlas, salvo las que fijan el conjunto de llaves, las que fijan los nombres visibles del mediano y los fakes de CA-8 (`test/features/home_widget/support/pillar_fakes.dart`, que pasan a sobreescribir `cycleSleepIsUnconfirmedEstimateProvider`); estos cambian a propósito. Que Hoy llame a `PillarChecks.sleep` con el parámetro del estimado (CA-V4-18) no cambia lo que Hoy muestra.
- **CA-V4-17. Sin nombres en el mediano.** En las capturas del mediano en todos los tamaños de texto (de xSmall a accesibilidad 5), en todos los estados y en claro, oscuro y tintado, no aparece como texto visible "Sueño", "Agua", "Ejercicio" ni "Comida". Cada anillo lleva el ícono de su pilar, salvo el cumplido de la variante 4, que lleva el ✓ en el centro (P-V4-4). Una prueba de Swift fija que ninguna variante de `MediumView` incluye los nombres como texto visible.
- **CA-V4-18. Prerrequisito de rama.** En el historial de `spec-326-widget`, el merge de `spec-331-sueno` va antes del primer commit de código de V4. Antes de cualquier otro código de V4, la condición "estimado sin confirmar = no cumplido" pasa a vivir **como parámetro de `PillarChecks.sleep`**, y tanto Hoy (`SleepPillarRing`) como el widget (`widgetGoalChecksProvider`) llaman a esa función con la marca de `cycleSleepIsUnconfirmedEstimateProvider`; ninguno de los dos repite la condición por su cuenta, para que no puedan separarse. Pruebas: `PillarChecks.sleep` con la marca da `false` aunque las horas alcancen la meta, y sin ella da lo mismo que hoy; en `widget_goal_checks_test.dart`, estimado sin confirmar de 8 h con meta de 8 h → `goals.sleep = false` (falla antes del cambio). Con eso CA-8 vuelve a coincidir con Hoy. `flutter test` y `ElenaWidgetTests` en verde después del merge y después de cada uno de esos commits.

### Casos borde
- **Varios ciclos el mismo día:** al iniciar otro ayuno, Hoy vuelve a 0 y el widget también ("0 de 30 min", anillos vacíos), en cuanto la app escribe.
- **Cruce de medianoche con ciclo abierto:** el avance no se reinicia, igual que Hoy.
- **Sin ciclo (E5, E6):** agua, ejercicio y comida se cuentan desde la medianoche, como Hoy. A las 00:00 las metas vencen (CA-10) y se ocultan los anillos.
- **Sin red:** los providers leen la caché local (SPEC-206). La cifra cambia al registrar, aun en modo avión.
- **Zona horaria:** no agrega nada nuevo; las cifras no dependen de la hora.
- **Cambio de meta con el pilar cumplido** (por ejemplo, subir la meta de agua): el ✓ y el anillo lleno pueden desaparecer, igual que en Hoy.
- **Descontar el último vaso o borrar una comida:** el anillo baja y el ✓ puede quitarse.
- **Comida durante el ayuno:** Hoy atenúa el pilar. El widget no lo atenúa: muestra "0 de 2" con el anillo vacío.
- **Comida, widget frente a Hoy:** con 1 de 2 comidas, el widget muestra media vuelta. Hoy puede mostrar otro % (calidad). Es esperado (decisión 3).
- **Sueño importado de Apple Health en segundo plano:** si la app no llega a correr, la cifra se actualiza al abrirla (caso borde de la SPEC base). Mientras tanto, el widget puede seguir mostrando "est." aunque el reloj ya tenga la noche.
- **Antes de la hora de despertar del perfil:** el estimado aún no existe (SPEC-331, "Definiciones"). Sueño queda sin cifra. Como el widget no se actualiza solo, el "est." aparece cuando la app escribe después de esa hora, no a la hora exacta.
- **La persona no confirma:** el aviso "¿Ya despertaste?" sale una vez por día y solo hasta 4 h después de la hora de despertar del perfil (SPEC-331, CA-7). Si no lo toca, el widget muestra "est." sin ✓ todo el ciclo, salvo que use "Corregir mis horas" o llegue Apple Health.
- **Estimado confirmado:** se comporta como un registro (cifra sin "est.", ✓ por la regla de Hoy). Con el perfil por defecto (22:00 a 6:00) y meta de 8 h, confirmar da el ✓.
- **Cambio del horario en Perfil:** el estimado sin confirmar usa el horario nuevo de inmediato (SPEC-331); el widget lo refleja cuando la app escribe.
- **Cambio de cuenta:** el estimado sale del perfil de la cuenta que entra (SPEC-331, CA-18). La cuenta nueva nunca ve el sueño ni el "est." de la anterior (CA-V4-15).
- **Sin red, sueño:** el estimado se calcula con el perfil en caché (SPEC-331, CA-17); el widget lo muestra igual.
- **Zona horaria y viajes, sueño:** el estimado usa las horas del perfil en la zona actual del teléfono (SPEC-331). Si la persona cambia de zona sin abrir la app, el widget conserva la última cifra escrita hasta que la app vuelva a escribir.
- **Usuarios existentes con toques viejos de "Sí, desperté":** SPEC-331 (P2) los lee como estimados (confirmados, porque hubo toque). En el widget se ven como registro, sin "est.", hasta que Apple Health los reemplace.
- **Ícono sin nombre:** quien no reconozca un ícono tiene el orden fijo de Hoy, la unidad de la cifra ("h", "L", "min"; Comida sin unidad) y VoiceOver. Ver P-V4-4 para el cumplido.
- **Personas con el build 100:** al actualizar, el widget se ve como hoy hasta que la app se abre y escribe. Después aparecen los anillos. No se avisa nada.
- **Galería de widgets:** los datos de ejemplo llevan un avance de ejemplo (por ejemplo, Sueño cumplido, Agua 1,25 de 2,5 L, Ejercicio 10 de 20 min, Comida 0 de 2). No son datos de nadie.

### Fuera de alcance V4
- Cambiar cómo Hoy calcula el ✓ o los anillos, incluida la regla de Sueño por horas enteras (decisión 6; va en una SPEC aparte), el anillo vacío de Hoy con el estimado sin confirmar, la barra de 8 h fijas de la tarjeta de Sueño y el punto decimal de la tarjeta de Agua (unificar el formato del agua en Hoy va en una SPEC aparte, P-V4-7). Mover la condición del estimado a `PillarChecks.sleep` (CA-V4-18) no cambia lo que Hoy muestra.
- **Deuda anotada (no se corrige en V4):**
  - La meta de agua por peso (35 ml/kg) no tiene redondeo ni tope definidos, y no tiene fuente en `scientific_source.dart` (`pillar_goal_resolver.dart:39-40`: `w * 0.035` con 2 decimales). El widget copia ese valor tal cual.
  - El Apple Watch encola agua con 250.0 por defecto (`watch_action_handler.dart:33`), y `addWater` lo trata como litros (`coaching_action_router.dart:47`): un toque del reloj podría sumar 250 L en lugar de 0,25 L. El widget mostraría esa cifra tal como la tenga Hoy.
- Cambiar la prioridad de fuentes de sueño, el estimado o cómo se confirma: es de SPEC-331.
- Confirmar el estimado desde el widget (no hay botones en el widget).
- Avance por pilar en la pantalla de bloqueo (rectangular, circular, en línea).
- Barra de la ventana abierta (`windowStartMs`, punto 7 del README).
- Contar el agua en vasos en Hoy.
- Botones dentro del widget, tamaño grande y elegir qué pilares se muestran.
- Puntaje, racha, peso, IMR, % de grasa y glucosa.

### Restricciones
- **Legibilidad 55+:** CA-V4-11 y CA-V4-17. Cifras a 15 pt desde Large, sin gris de baja opacidad (tampoco la cifra del estimado), `ViewThatFits` con el orden de V4, anillos de 24 pt o más con ícono legible.
- **Coherencia con el sitio:** no aplica (ver "Coherencia"). No hay campos nuevos en Firestore. Con Hoy: la diferencia del anillo del estimado es esperada (decisión 7).
- **Datos de salud:** sección "Privacidad" y CA-V4-1, CA-V4-9 y CA-V4-15. Enmienda del ADR 0001 (regla 12).
- **Dispositivo:** CA-V4-6 y CA-V4-9 solo se aceptan en iPhone real.
- **Rama:** CA-V4-18 (SPEC-331 unida antes de V4).

### Pruebas V4
**Swift (`ElenaWidgetTests`):**
1. Decodificar `progress`: completo, ausente, pilar faltante, negativo, no entero, meta 0, `est: true` y `est` no válido, con los casos de tipo de CA-V4-2 (`cur: true`, `cur: 1.5`, `goal: "480"`, `est: 1`, `est: "true"`).
2. Función pura de fracción y estilo del anillo: lleno si y solo si cumplido, tope de 0,9, estilo estimado (discontinuo y suave) solo con `est: true` y nunca lleno con él, y sin avance cuando no hay cifra (CA-V4-4, CA-V4-10). Posición del ✓ por variante: en el centro en el pequeño y en la variante 4; a la derecha de la cifra en las variantes 1 a 3, nunca solo en una línea (CA-V4-4).
3. Función pura de cifras: todos los ejemplos de la tabla, incluido el estimado, las reglas de agua (sin ✓ y `cur` ≥ `goal` → meta − 0,01 L; con ✓ → nunca menor que la meta) y la cifra hablada de VoiceOver, que siempre empieza por el nombre del pilar, con singular para 1 hora y 1 minuto (CA-V4-5, CA-V4-13).
4. Qué estados dibujan avance (CA-V4-7), extendiendo `mediumSections` o con una función nueva.
5. Ninguna variante de `MediumView` incluye los nombres de los pilares como texto visible (CA-V4-17).
6. Los casos nuevos de `widget_cases.json` (con y sin `progress`, con y sin `est`) dan el mismo estado y las mismas metas.
7. Las 17 pruebas existentes siguen en verde, salvo la que fije los nombres visibles del mediano, si existe (cambia a propósito, CA-V4-16).

**Dart (`flutter test`):**
8. `build_widget_snapshot_test.dart`: el snapshot lleva `progress` con las unidades de la tabla. Sin sesión, sin `progress`. Sin ningún sueño, sin `progress.sleep`. Estimado sin confirmar: `progress.sleep` con `est: true`. Estimado confirmado, manual o Apple Health: sin `est`.
9. `widget_goal_checks_test.dart`, ampliada: con providers falsos, `cur`, `goal` y `est` de cada pilar salen de los mismos valores que el ✓. Los fakes de `test/features/home_widget/support/pillar_fakes.dart` sobreescriben también `cycleSleepIsUnconfirmedEstimateProvider`, y CA-8 pasa de 16 a **32 combinaciones** (las 16 de las 4 metas, con y sin estimado sin confirmar). Para cada caso, `goals.<pilar>` es el de Hoy (CA-V4-3, CA-8). Caso de CA-V4-18: estimado sin confirmar de 8 h con meta de 8 h → `goals.sleep = false` (falla tras el merge y antes de la corrección). `PillarChecks.sleep` con y sin el parámetro del estimado (CA-V4-18).
10. Prueba de propiedad ✓ ⇔ lleno: para una grilla de valores (sueño de 0 a 11 h cada 15 min con metas de 5 a 10 h cada 0,5 h, con y sin marca de estimado sin confirmar; agua de 0 a 4 L cada 10 ml con metas de 1 a 4 L cada 0,25 L y 2,45 L; ejercicio de 0 a 240; comida de 0 a 4 con 1 a 3 planeadas), la **fracción dibujada**, `ringFraction(done, amount)`, es 1 si y solo si el ✓ es `true`; si el ✓ es `false`, es ≤ 0,9; y con la marca el ✓ nunca es `true`. No se prueba sobre `cur / goal` del contrato: 7 h 45 min con meta de 7,5 h da `cur / goal` > 1 sin ✓, por la regla de horas enteras de Hoy (decisión 6), y eso es correcto. Dart genera la grilla con `goals` y `progress` reales y la exporta como casos; la prueba Swift aplica `ringFraction` a cada caso y verifica la propiedad.
11. CA-17: las llaves escritas, incluidas las internas de `progress` (`cur`, `goal`, `est`), están en la lista cerrada (`home_widget_sync_test.dart:212`, `build_widget_snapshot_test.dart:297`).
12. `home_widget_sync_test.dart`: sumar agua, ejercicio o comida reescribe; pasar de estimado sin confirmar a confirmado reescribe; repetir el mismo valor no reescribe; cerrar sesión borra todo, incluido `progress`.
13. Las pruebas de SPEC-331 que llegan con el merge siguen en verde sin tocarlas.

**Capturas de simulador** (`docs/diseno/widget-v2/capturas-simulador/vistas-reales/`, prefijo `v4-`, con `Harness.swift`):
- Pequeño y mediano, en oscuro, claro y tintado, en E1 y E6 con seis juegos de avance: todo en 0, parcial (incluido uno al 90 % sin ✓), todo cumplido, más del 100 %, Sueño estimado sin confirmar ("8 h est. de 8 h", arco discontinuo y suave) y payload sin `progress`. En el mediano, además, la variante 4 con pilares cumplidos (✓ en el centro) y una cifra cumplida partida en dos líneas (✓ al final de la segunda).
- Mediano a xSmall, Large, xxxLarge y accesibilidad 5, en 338 × 158, 321 × 148 y 364 × 170 pt, con las cifras más largas ("6 h 40 min de 7,5 h", "7 h 30 min est. de 7,5 h", "1,25 de 2,45 L", "120 de 120 min"). En ninguna aparece el nombre de un pilar (CA-V4-17).
- Sueño sin ningún dato (anillo vacío sin cifra); metas vencidas; Oculto.
- Rectangular y circular, para confirmar CA-V4-14.
- Carlos las revisa antes del recorrido; con ellas se fija el tono suave del estimado (CA-V4-12).

**Recorrido manual en iPhone real (Carlos, TestFlight), se agrega al bloque del build en `docs/RELEASE_CHECKLIST.md`:**
- Con el pequeño y el mediano puestos: sumar 250 ml, volver al inicio y ver el anillo y la cifra en menos de 5 s. Lo mismo con ejercicio, una comida y sueño (CA-V4-6).
- Con una cuenta de prueba sin Apple Health (o con el permiso de Salud negado), después de la hora de despertar del perfil: el mediano muestra "… est. de … h" con el anillo suave y sin ✓, y el pequeño el anillo suave. Tocar "Sí, desperté" en la app: al volver al inicio, cifra sin "est.", arco normal y ✓ si cumple la meta (CA-V4-10).
- El mediano no muestra nombres de pilar con ningún tamaño de texto; VoiceOver sí los lee (CA-V4-13, CA-V4-17).
- Llegar a la meta de agua: anillo lleno con ✓ en los dos tamaños, y ✓ en Hoy (CA-V4-4).
- Descontar el vaso: se quita el ✓ en el widget y en Hoy.
- Cambiar la meta de ejercicio en "Mis objetivos": la cifra muestra la meta nueva.
- Activar "Ocultar", bloquear, deslizar a la vista Hoy y poner el teléfono en StandBy: sin anillos ni cifras (CA-V4-9).
- Claro, oscuro, tintado, texto grande y VoiceOver (CA-V4-11 a CA-V4-13).
- Cerrar sesión y entrar con la cuenta de prueba (CA-V4-15).

### Publicación (decisión 9)
Build **solo para TestFlight interno**, no se envía a revisión. Lleva su bloque en `docs/RELEASE_CHECKLIST.md`, con el registro de ciencia-coherencia de la sección "Coherencia". Como la rama ya incluye SPEC-331 (decisión 8), el bloque anota que el build también lleva SPEC-331 y que lo pendiente de esa SPEC se sigue cerrando en ella. SPEC-326 sigue saliendo a la App Store después de la 1.0.2.

### Preguntas V4 respondidas por Carlos (10-dic-2026)
- **P-V4-1. ¿Agua en litros o en vasos?** → Litros, como Hoy: "1,25 de 2,5 L", con coma decimal (decisión 4).
- **P-V4-2. Si en el mediano no caben el nombre y la cifra, ¿qué se queda?** → La cifra. Sin nombres de pilar en el mediano, en todos los tamaños de texto; el ícono dentro del anillo identifica el pilar y VoiceOver lee el nombre (decisión 5).
- **P-V4-3. Sueño con meta de media hora.** → El ✓ sigue la regla de Hoy; la corrección va en una SPEC aparte (decisión 6).

### Puntos de detalle V4 (4, rige el valor por defecto si Carlos no dice otra cosa)
- **P-V4-4. En el mediano, ¿dónde va el ✓ del anillo cumplido?** Hoy el cumplido lleva el ✓ calado en el centro, en lugar del ícono. Sin nombres (decisión 5), un mediano con varios pilares cumplidos mostraría varios ✓ iguales y el pilar solo se reconocería por el orden y la unidad de la cifra (Comida no tiene unidad). → **Por defecto: en las variantes con cifra (1 a 3), el anillo lleno conserva el ícono del pilar calado en el centro y el ✓ va a la derecha de la cifra, al mismo tamaño que ella** ("2,5 de 2,5 L ✓"; si la cifra se parte antes de "de", el ✓ va al final de la segunda línea y nunca queda solo). **En la variante sin cifra (4), el ✓ va en el centro del anillo**, como en el pequeño, porque no hay cifra a cuyo lado ponerlo. El pequeño queda como hoy (✓ en el centro). Alternativa: ✓ en el centro en todas las variantes del mediano, como dice la decisión 1 al pie de la letra.
- **P-V4-5. Arco del estimado.** En tintado iOS pone un solo color y el "tono más suave" puede no notarse; en claro y oscuro, distinguirlo solo por el color tampoco basta para todos. → **Por defecto (ajustado con ciencia-coherencia, 10-dic-2026): el arco del estimado va con trazo discontinuo en todos los modos (claro, oscuro y tintado)**, además del tono suave, para que se entienda por la forma y no solo por el color. En el mediano, además, la cifra dice "est.". Alternativa: trazo discontinuo solo en tintado y, en claro y oscuro, solo el tono suave.
- **P-V4-6. ¿Cómo lee VoiceOver el estimado sin confirmar?** "est." se leería letra por letra o como "est". → **Por defecto: "Sueño, estimado, 7 horas 30 minutos de 7,5 horas, sin confirmar"**, con singular para 1 hora y 1 minuto, igual que sin estimado (por ejemplo, "Sueño, estimado, 7 horas 1 minuto de 8 horas, sin confirmar"). Alternativa: "Sueño, 7 horas 30 minutos de 7,5 horas, estimado, pendiente".
- **P-V4-7. Agua: el widget con 2 decimales y coma, Hoy con 1 decimal y punto.** El widget muestra "de 2,45 L" (decisión 4 y meta por peso con 2 decimales); la tarjeta de Agua de Hoy muestra "1.2 L / 2.5 L" (`hydration_pillar_card.dart:31, 42`). La misma persona puede leer "2,45" en el widget y "2.5" en Hoy para la misma meta. → **Por defecto: se acepta la diferencia en V4; el widget sigue con 2 decimales y coma, Hoy no cambia, y unificar el formato de Hoy va en una SPEC aparte.** Alternativa: el widget usa 1 decimal como Hoy; una meta por peso de 2,45 L se leería "2,4" o "2,5", y la cifra actual podría verse igual a la meta sin ✓.

---

### Plan técnico V4 (orientativo, no es requisito)
- **Paso 0, rama (decisión 8):** `git merge spec-331-sueno` en `spec-326-widget` (merge, no rebase). Resolver conflictos, si los hay, sin cambiar comportamiento. `flutter test` y `ElenaWidgetTests` en verde.
- **Paso 1, ✓ de Sueño tras el merge (CA-V4-18), en dos commits:** (a) reestructuración sin cambio de conducta: `PillarChecks.sleep` recibe el parámetro de estimado sin confirmar (por ejemplo, `isUnconfirmedEstimate`, por defecto `false`) y `SleepPillarRing` lo usa en lugar de su condición propia, con pruebas de caracterización de Hoy antes; (b) `widgetGoalChecksProvider` lee `cycleSleepIsUnconfirmedEstimateProvider` y lo pasa a `PillarChecks.sleep`, y `pillar_fakes.dart` sobreescribe ese provider (32 combinaciones de CA-8).
- **Dart, dominio:** `WidgetPillarAmount {cur, goal, estimated}` (con `estimated` solo para sueño) y `WidgetProgress {sleep?, water?, exercise?, meals?}` en `widget_snapshot.dart`, con `toJson` (escribe `est` solo si es `true`) y `fromJson` tolerantes. `WidgetSnapshot.progress` opcional, `allowedKeys` con `progress` y una constante `progressKeys` con las llaves internas (`cur`, `goal`, `est`) para CA-17. `buildWidgetSnapshot` recibe `progress` y lo copia donde hoy copia `goals` (no se escribe sin sesión). `kWidgetSnapshotVersion` sigue en 1.
- **Dart, aplicación:** `widgetGoalChecksProvider` pasa a devolver `(WidgetGoals, WidgetProgress)` desde **los mismos** `ref.watch` (un solo provider, para que el ✓, la cifra y "est." no puedan leer fuentes distintas). Sueño: duración de `currentCycleSleepProvider` y marca de `cycleSleepIsUnconfirmedEstimateProvider`; meta en minutos con `(goalHours * 60).round()`. Agua en ml con `(liters * 1000).round()`. `WidgetSnapshotInputs` incluye el progreso en `==` y `hashCode`.
- **Swift:** `WidgetSnapshot.progress` opcional en `WidgetSnapshot.swift`, sin tocar la regla de `v`. Validación de tipo real (CA-V4-2): por ejemplo, descartar `NSNumber` cuyo `CFGetTypeID` sea `CFBooleanGetTypeID()` y exigir que el `Double` sea entero, o decodificar con `Codable` a `Int` y `Bool` estrictos. En `WidgetPresentation.swift` (solo Foundation): `ringFraction(done:amount:)`, `ringStyle(done:amount:)` (normal, suave o sin avance), `pillarFigure(_:amount:)` y `pillarSpoken(_:amount:done:)`, con coma fija. En `WidgetViews.swift`: vista `PillarRing` (riel, arco con `Circle().trim` y extremos redondeados, trazo discontinuo con `StrokeStyle(dash:)` y tono suave con `est`, ✓ según P-V4-4 y la variante) que reemplaza a `GoalBadge` en `GoalsRow` y `MediumPillars`. `MediumPillars` sin los nombres de `WidgetPillar` como texto visible (siguen en `accessibilityLabel`). `MediumView` con las 4 variantes de V4: se quitan la de dos columnas de dos (según las notas de V3 nunca se elige) y la de "sin nombre", que pasa a ser la normal; `RequiresWidth` puede quedar sin uso. `sampleEntry` con un avance de ejemplo, sin estimado.
- **Casos compartidos:** `widget_cases.json` con casos con y sin `progress`, y un archivo nuevo de casos de anillo y cifra generado desde la grilla de la prueba 10.
- **ADR:** enmienda en `docs/adr/0001-app-group-y-contrato-widget.md` ("Enmienda 10-dic-2026: `progress` opcional, enteros, compatible con v1"), con la alternativa descartada (subir a v2: los datos v1 sin releer darían E0) y la consecuencia negativa (dato de salud más fino en el teléfono).
- **Commits:** `SPEC-326: ampliación V4 aprobada` · merge de `spec-331-sueno` · `SPEC-326: la regla del estimado sin confirmar pasa a PillarChecks.sleep (sin cambio en Hoy)` · `SPEC-326: el ✓ de Sueño del widget no cuenta el estimado sin confirmar` · `SPEC-326: avance por pilar en el contrato (Dart) y enmienda del ADR 0001` · `SPEC-326: lectura del avance y reglas de anillo y cifra (Swift)` · `SPEC-326: anillos con avance en el pequeño y el mediano, sin nombres` · `SPEC-326: capturas V4 y bloque del build en RELEASE_CHECKLIST`. Cada uno con `dart format`, `flutter analyze`, `flutter test` y `ElenaWidgetTests` en verde. El build sale solo a TestFlight interno.

---

## V4.1: agua no aplica (SPEC-332)

Estado: **APROBADA por Carlos el 10-dic-2026** (con las correcciones de la segunda revisión de ciencia-coherencia a SPEC-332, puntos 10 a 12: tipo estricto de `waterNA`, `goalKeys`, total y recorridos por posición). Se aplica junto con SPEC-332 cuando Carlos la apruebe. Origen: SPEC-332 (R5, P5) y bloqueante B5 de ciencia-coherencia (10-dic-2026): con una condición de líquidos ("Insuficiencia renal" o "Insuficiencia cardíaca o te indicaron limitar líquidos"), la app no propone meta de agua, y el widget de V4 la exige (`WidgetGoals.total = 4` en `WidgetSnapshot.swift:16`, barra de 4 tramos en `GoalSegments` de `WidgetViews.swift`, `water` obligatorio en CA-V4-1). Se implementa en los commits de SPEC-332, después de cerrar V4.

**Contrato (sigue en `v = 1`, compatible).**
- Llave nueva opcional `goals.waterNA`, que se escribe **solo** con valor `true` cuando la meta de SPEC-332 es "No aplica" (mismo patrón que `progress.sleep.est`). En ese caso `goals.water` va en `false` y `progress.water` no se escribe.
- Datos sin `waterNA` (todos los de hoy): 4 pilares, como V4.
- `waterNA` con un valor distinto del booleano `true`: se ignora (4 pilares). **Swift la valida con el mismo chequeo estricto de tipo de CA-V4-2** (tipo real booleano, no "se puede convertir"): hoy `WidgetSnapshot.swift:164` lee las metas con `(g[k] as? NSNumber)?.boolValue`, que acepta el número 1 como `true`; para `waterNA` eso no basta. `waterNA: 1` y `waterNA: "true"` se ignoran.
- **Dato dañado:** si llega `waterNA: true` y además `goals.water: true` o `progress.water`, se ignoran ambos (`water` y `progress.water`) y se dibujan 3 pilares. Gana `waterNA`, igual en Dart y en Swift.
- Widget de un build anterior que lea `waterNA` (solo al bajar de versión desde TestFlight): ignora la llave y muestra Agua pendiente con "X de 4". Nunca cae a E0. Se acepta.
- **Llaves de `goals`:** se crea una constante `goalKeys = {sleep, water, exercise, meals, waterNA}`, en Dart y en Swift, y la prueba de CA-17 comprueba con ella las llaves dentro de `goals`. `allowedKeys` (`widget_snapshot.dart:263`) solo cubre el primer nivel y no basta. Enmienda del ADR 0001: la llave revela de forma indirecta una condición de salud en el App Group; Oculto la protege igual que hoy y nunca se muestra como texto.

**Vistas con 3 pilares** (Sueño, Ejercicio y Comida, en el orden de Hoy, sin hueco donde iba Agua):
- Pequeño: 3 anillos y "Metas · X de 3".
- Mediano: 3 pilares en las 4 variantes de V4; E6 con "X de 3" y barra de **3 tramos**.
- Rectangular: "Metas de hoy X de 3"; circular: anillo de 3 tramos con "X de 3".
- Cada tramo y cada anillo conservan el color **de su pilar**, no el de su posición (hoy `GoalSegments` y `GoalsRow` usan el índice 0..<4).
- `WidgetGoals.total` deja de ser constante, **en Swift y en Dart**: 3 con `waterNA`, 4 sin ella. `done` solo cuenta pilares que aplican. El 4 fijo está en `WidgetSnapshot.swift:16` y en `WidgetGoals.total` de `widget_snapshot.dart`.
- **Todo lo que recorre metas por posición cambia** para recorrer la lista de pilares que aplican, cada uno con su identidad:
  - `GoalsRow` y `GoalSegments`, con `0..<4` (en `WidgetViews.swift`);
  - `OpenRing.segments`, que divide entre 4 y deja `gap * 3` huecos: pasa a N tramos y N−1 huecos;
  - `Array(repeating: Color.primary, count: 4)` en `WidgetViews.swift`;
  - `amounts[rawValue]` busca por identidad del pilar: recorrer `WidgetPillar` saltando Agua, nunca pasarle el índice visible;
  - `amounts[rawValue]` (`WidgetPresentation.swift:118`), que indexa las cifras por la posición del pilar;
  - cualquier otro recorrido con 4 o `0..<4` que aparezca al implementar se anota en el registro de verificación y sigue la misma regla.

**VoiceOver:** "Metas de hoy, 2 de 3"; no se lee Agua en ningún tamaño.

**Capturas:** pequeño, mediano (4 variantes), rectangular y circular con `waterNA`, en Large y accesibilidad 5, claro, oscuro y tintado. Carlos las revisa junto con las de V4.

**Cambios a la SPEC aprobada (se aplican al aprobar SPEC-332):**

| Dónde | Dice | Pasa a decir |
|---|---|---|
| CA-8 | 16 combinaciones de las 4 metas | 16 combinaciones de 4 metas y 8 de 3 metas con `waterNA` (24) |
| CA-V3-3 | "X de 4" y 16 combinaciones | "X de N" (3 o 4) y las mismas 24 combinaciones |
| CA-V4-1 | `progress` con `water` siempre | `water` siempre, salvo con `goals.waterNA = true`, que no lo lleva |
| CA-V4-13 | Lee "Sueño", "Agua", "Ejercicio", "Comida" | Igual, sin "Agua" cuando hay `waterNA` |
| CA-17 | `allowedKeys` (primer nivel) | `allowedKeys` y, dentro de `goals`, `goalKeys` (`sleep`, `water`, `exercise`, `meals`, `waterNA`) |
| Coherencia con Hoy, punto 1 (`:757`) | "Agua (`PillarGoalResolver.hydrationLiters`: 'Mis objetivos' o 35 ml/kg)" | "Agua (función única de SPEC-332 R1: 1,6 L mujeres y sexo no registrado, 2,0 L hombres, o la meta ajustada con regla 2; 'No aplica' con condición de líquidos, que el widget dibuja con 3 pilares)" |
| Fuera de alcance V4 (`:832`) y P-V4-7 | Meta por peso de 35 ml/kg con 2 decimales; Hoy con punto | Sin efecto: SPEC-332 retira 35 ml/kg y unifica el formato de Hoy (R2) |

**Pruebas V4.1:** `toJson` y `fromJson` de Dart con y sin `waterNA` (incluido un valor no booleano); decodificación en Swift con datos viejos, con `waterNA: true`, con `waterNA: false`, y con `waterNA: 1` y `waterNA: "true"` (los dos se ignoran: 4 pilares); dato dañado `waterNA: true` con `water: true` y con `progress.water` (3 pilares, en Dart y en Swift); `total` y `done` con 3 y 4 pilares en Dart y en Swift; llaves de `goals` contra `goalKeys` (CA-17); colores por pilar con 3 tramos en `GoalsRow`, `GoalSegments` y `OpenRing`, y cifras por pilar en `amounts`; texto de VoiceOver "2 de 3"; casos con `waterNA` en `widget_cases.json`.

