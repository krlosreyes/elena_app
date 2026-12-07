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
  - el teléfono no tiene ningún widget de Elena puesto (de cualquiera de los tres tamaños).
- **Cómo se detecta el widget:** la app pregunta a iOS qué widgets de Elena están puestos (`WidgetCenter.shared.getCurrentConfigurations`). Pregunta al abrir la app, al volver a primer plano, al abrir Perfil y al tocar "Ya lo puse". La respuesta se guarda en memoria; no se guarda en Firestore.
- **Si la persona quita el widget:** la fila vuelve a aparecer la siguiente vez que la app pregunta (al volver a primer plano o al abrir Perfil).
- **Si iOS no responde o da error:** la fila se muestra. Es mejor mostrar una fila de más que esconder la guía a quien la necesita.

### 6. Privacidad (decisión 7)
- Ajuste en Perfil › Ajustes: "Ocultar mis datos en la pantalla de bloqueo". **Por defecto, desactivado.** Se muestra en iOS 16 o posterior, haya o no un widget puesto, para que la persona pueda decidir antes de ponerlo.
- **Desactivado (por defecto):** los tres widgets muestran sus datos siempre, también con el teléfono bloqueado y en StandBy.
- **Activado:** con el teléfono bloqueado, los tres widgets muestran "Elena" · "Desbloquea para ver tu día", sin números, horas, estado ni metas, en la pantalla de bloqueo y en StandBy. Con Face ID, basta con que el teléfono reconozca a la persona para que se vean los datos.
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
| Guía, inicio (4 pasos) | 1. "Mantén presionado un espacio vacío de tu pantalla de inicio." 2. "Toca Editar y luego Agregar widget." 3. "Busca Elena y elige el tamaño pequeño." 4. "Toca Agregar widget." |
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
- **CA-1.** En iOS 16 o posterior, el iPhone ofrece los tres tamaños de la sección 1 en su galería de widgets, con el nombre y la descripción aprobados.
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
- **CA-14.** En una instalación nueva, "Ocultar mis datos en la pantalla de bloqueo" está desactivado y, con el teléfono bloqueado, los tres widgets muestran su estado, tiempo y metas en la pantalla de bloqueo y en StandBy. Al activarlo, con el teléfono bloqueado ninguno de los tres muestra números, horas, estado ni metas (muestran "Desbloquea para ver tu día"); al desbloquear, vuelven los datos. Al desactivarlo de nuevo, los datos vuelven a verse bloqueado.
- **CA-15.** Al cerrar sesión o eliminar la cuenta, el widget pasa a E0 antes de que termine el flujo, y no queda ningún dato de la cuenta en el almacenamiento compartido. El ajuste de ocultar se conserva, porque es del teléfono.
- **CA-16.** Al entrar con otra cuenta en el mismo teléfono, el widget nunca muestra datos de la cuenta anterior: muestra E0 hasta que se escriben los datos de la nueva.
- **CA-17.** El almacenamiento compartido contiene solo los campos permitidos en la sección 6 (prueba sobre el contenido escrito). No se envía nada de esto a Firestore, Analytics ni Crashlytics.
- **CA-26.** La parte "Tu privacidad" de la guía y la descripción del ajuste muestran los textos aprobados de la sección 7. La parte "Tu privacidad" se ve completa sin que la persona tenga que tocar nada más que desplazarse en la guía.

**Guía y fila de Perfil**
- **CA-18.** La guía se abre desde Perfil › Ajustes › "Pon a Elena en tu pantalla". Con el texto del sistema al doble (escalador 2,0), se ve completa sin desbordes, incluida "Tu privacidad". Ningún texto es menor de 16 pt ni tiene opacidad menor al 85 %. Los botones miden al menos 44 pt de alto.
- **CA-19.** Los 8 pasos e imágenes coinciden con lo que se ve en un iPhone en español con la versión de iOS vigente y con la anterior. Lo comprueba Carlos en un iPhone real.
- **CA-20.** Visibilidad de la fila, con una función pura probada:
  - iOS 16 o posterior y ningún widget de Elena puesto → la fila se ve.
  - Al menos un widget de Elena puesto (rectangular, circular o pequeño) → la fila no se ve.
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
- Widgets mediano y grande, y elegir qué metas muestra el widget.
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
| `widget_installed` | Al consultar a iOS, si aparece un widget de Elena que antes no estaba | `widget_kind`: `lock_rect`, `lock_circular` o `home_small` |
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
5. Función pura de visibilidad de la fila (CA-20): iOS 15, iOS 16 sin widgets, con cada uno de los tres tipos, con varios, consulta fallida.
6. Ajuste de privacidad: valor inicial desactivado en instalación nueva (CA-14) y se conserva tras cerrar sesión (CA-15).
7. Guía a escala 2,0, incluida "Tu privacidad" (CA-18, CA-26). Fila de Perfil visible y oculta. Prueba de todas las pantallas de SPEC-316 con la ruta nueva, si la hay.
8. CA-27: la ruta de la guía solo se navega desde la fila de Perfil (prueba de widget de la fila más revisión de qa-auditor de que no hay otra llamada).
9. Catálogo de Analytics (CA-22): la prueba de unicidad existente incluye los eventos nuevos.

**Lado Swift (target de pruebas de la extensión):**
10. Decodificar el archivo de ejemplo de la prueba 3, incluida una versión desconocida, que debe mostrar E0 sin caerse.
11. Las entradas de la línea de tiempo caen en las horas de E2, E4, E7 y vencimiento de metas.

**Recorrido manual en iPhone real (Carlos, TestFlight):**
- poner los tres widgets; comprobar que la fila de Perfil desaparece; quitar todos y comprobar que vuelve (CA-20);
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
- `getCurrentConfigurations` devuelve la familia de cada widget puesto (`accessoryRectangular`, `accessoryCircular`, `systemSmall`); se traduce a `lock_rect`, `lock_circular` y `home_small`. Verificar en iPhone real que informa los de la pantalla de bloqueo (CA-20).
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

Criterios de aceptación nuevos: CA-V2-1 a CA-V2-8 = los puntos anteriores, verificados con las maquetas `vistas-previas/propuesta-a-*` como referencia y con capturas del simulador en claro, oscuro, tintado y bloqueo, y con texto al máximo sin desbordes ni textos montados. Fuera de alcance: B (barras por pilar, tamaño mediano) y la familia "en línea".

### Notas de implementación v2 (5-dic-2026)

- Código: `ios/ElenaWidget/WidgetViews.swift` (vistas), `WidgetPresentation.swift` (tramos de metas, rango de la barra, hora de cierre partida, paleta y contraste; solo Foundation, con pruebas en `ElenaWidgetTests`). Sin cambios en `WidgetSnapshot`, `WidgetDisplayLogic` ni en lo que escribe Dart.
- Desvío con el mínimo de 15 pt: en E3 del pequeño, "Ventana abierta" a 15 pt no cabe junto al logo en 126 pt (la maqueta lo logró con 13,5 pt), así que ahí el logo se omite. Decisión pendiente de Carlos si prefiere logo y texto más pequeño.
- Mínimo 55+ (H3, 5-dic-2026): ningún texto informativo se achica por debajo de 15 pt. `GoalsCount` y la línea de metas del rectangular E3 ya no usan `minimumScaleFactor`: `ViewThatFits` cambia a la variante en dos líneas. Se mantienen factores menores que 1 solo donde el tamaño resultante sigue en 15 pt o más (cronómetros, 22 pt × 0,7 y 26 pt × 0,6; anillo del circular) y en las variantes de último recurso con texto máximo (`compact`, texto limitado a xxxLarge y factor 0,75-0,85, donde el tamaño efectivo supera 15 pt). El "3 de 4" del rectangular E3 lleva 6 pt de margen derecho. Ese piso de 15 pt vale con el tamaño de texto del sistema en Large o mayor: con `ScaledMetric`, en tamaños menores que Large el cronómetro y las variantes `compact` pueden quedar por debajo de 15 pt (qa-auditor, 7-dic-2026). Se acepta porque quien elige texto pequeño lo pide así; se revisa en TestFlight.
- A texto máximo (accesibilidad 5) hay una variante de último recurso: sin logo, círculos ni barra, y en el circular el texto se limita a "xLarge".
- Capturas: `docs/diseno/widget-v2/capturas-simulador/`.
