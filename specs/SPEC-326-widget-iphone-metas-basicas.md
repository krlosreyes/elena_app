# SPEC-326 — Widget del iPhone: ayuno y metas básicas sin abrir la app

Estado: BORRADOR — pendiente de aprobación de Carlos · Prioridad: MEDIA (retención) · Versión: la primera después de la 1.0.2 (no entra en el congelamiento)

Rama: por crear desde `main` cuando la 1.0.2 esté publicada. Base revisada: `fix/apple-1-4-1-fuentes` en 27ce22a (`pubspec.yaml` en 1.0.1+94). SPEC-317 está en la rama `elena_app-spec313`; este número (326) se verificó libre en `specs/`. Relacionadas: SPEC-199 (RF-199-07, widget interactivo de hidratación, Fase B, sin construir), SPEC-235 (Live Activity, solo lado Flutter), SPEC-308 (estado del ayuno al cambiar de cuenta), SPEC-309 (legibilidad 55+), SPEC-171 (puntaje anclado al ciclo), SPEC-193 (catálogo de Analytics), SPEC-198 (cuándo se ofrece el paywall), SPEC-323 (texto de 16 h sin "limpieza profunda"), SPEC-236 (Apple Watch, fuera).

## Decisiones de Carlos (3-dic-2026)
1. El problema que se ataca es el que reportan usuarios: "se me olvida usar la app".
2. La solución es un widget del iPhone con el ayuno y las metas básicas del día, para que la persona las vea sin abrir Elena.
3. Sale en la primera versión después de la 1.0.2. No es una excepción al congelamiento.
4. La Live Activity del ayuno (SPEC-235) no entra. Queda para una fase futura, con sus etiquetas corregidas.

El resto es propuesta de Claude, comentada con Carlos el 3-dic, y queda sujeto a su aprobación. Lo que Carlos no ha dicho va en "Preguntas abiertas", cada una con su valor por defecto.

## Propósito
Quien olvida abrir Elena debe ver su ayuno y sus metas del día en la pantalla de bloqueo o en la de inicio. El tiempo de ayuno debe ser exacto aunque no abra la app, y el widget nunca debe presentar datos de un día anterior como si fueran del día actual. Es para todas las personas con iPhone, la mayoría de 55 años o más.

## Historias
- Como persona que hace ayuno con Elena, quiero ver en la pantalla de bloqueo cuánto llevo de ayuno sin abrir la app.
- Como persona que olvida registrar, quiero que la pantalla de inicio me recuerde cuántas metas de hoy me faltan.
- Como persona de 60 años que nunca puso un widget, quiero que Elena me enseñe paso a paso, con letra grande, cómo ponerlo.
- Como persona que deja el teléfono sobre la mesa, quiero decidir si mis datos se ven en la pantalla de bloqueo.

## Hechos verificados en el código (3-dic-2026)

| Dónde | Qué hay | Qué significa para esta SPEC |
|---|---|---|
| `ios/` | No existe extensión WidgetKit, App Group ni esquema de URL propio. `Runner.entitlements` solo tiene Apple Sign In, HealthKit y avisos urgentes. `Info.plist:28-38` solo registra el esquema de Google. | Hay que crear el target, el App Group y un esquema para abrir la app desde el widget. |
| `pubspec.yaml` | No hay `home_widget`. Flutter `>=3.38.4` según `pubspec.lock:1558`. | Ver "Plan técnico": paquete o canal propio. |
| `ios/Podfile:1`, `project.pbxproj:514` | La app se instala desde iOS 15.0. | Los widgets de pantalla de bloqueo requieren iOS 16 (P6). |
| `lib/src/core/services/live_activity_service.dart` | Lado Flutter de la Live Activity. `AppDelegate.swift` no registra el canal `elena/live_activity`, así que hoy cada llamada termina en `MissingPluginException` y no hace nada. Etiquetas incorrectas: "Cetosis activa" desde 12 h y "Limpieza profunda" desde 16 h (`:29-41`). | Fuera de alcance. Esta SPEC no debe registrar ese canal (CA-24). |
| `docs/METABOLIC_DAY_CONSTITUTION.md` §1, §2.1 y §4 | El día de Elena es el día metabólico: empieza con "Iniciar ayuno" y lo cierra solo la persona. Pasar la medianoche no abre un día nuevo. Agua, ejercicio, comidas y sueño se cuentan desde el inicio del ciclo. Sin ciclo abierto, se cuentan desde la medianoche. | Choca con la idea de "las metas se reinician a medianoche" (P1). |
| `lib/src/core/services/metabolic_day_reminders.dart:57-95` | `estimatedWindowEnd` (fin estimado de la ventana) y aviso "Cierra tu día" (ID 311) 30 min después. | Se propone que el widget deje de mostrar metas en ese mismo momento (CA-9). |
| `dashboard_pillars_row.dart:118-337` | Hoy muestra 5 pilares con check verde: Ayuno, Sueño (meta de "Mis objetivos"), Agua (meta de agua), Ejercicio (`effectiveExerciseGoalProvider`, 20 min por defecto) y Comida (comidas registradas ≥ comidas planeadas). | Las metas del widget usan exactamente esos checks (P2). |
| `fasting_notifier.dart:243, 418, 531` | Inicio y fin del ayuno. Al llegar a la meta, el ayuno no termina solo: la app espera a que la persona lo termine (`isWaitingForFastingEnd`, `:679-683`). | El widget debe mostrar "meta cumplida" mientras el ayuno sigue abierto (estado E2). |
| `fasting_notifier.dart:64` (SPEC-308) | Al cambiar de usuario se reinicia el estado del ayuno. | El widget se vacía al cerrar sesión y al cambiar de cuenta (CA-15, CA-16). |
| `lib/src/app.dart:92-119` | Solo se atiende la vuelta a primer plano (`resumed`). No hay nada al pasar a segundo plano. | Se agrega la escritura al pasar a segundo plano (CA-13). |
| `notification_router.dart:53-72` | Ya existe el patrón "ruta pendiente" que lleva a `/dashboard` al tocar un aviso, incluso si la app arranca en frío. | Tocar el widget usa el mismo destino (CA-11). |
| `core/analytics/analytics_events.dart` | Firebase Analytics con catálogo único (SPEC-193), sin datos personales ni de salud en crudo. | Eventos nuevos en el catálogo (sección "Medición"). |
| `billing/application/paywall_trigger.dart:15-28` | El paywall se ofrece tras el primer ayuno completado. | La guía del widget no debe salir el mismo día que el paywall (CA-20). |

## Alcance (propuesta)

### 1. Widgets
- **Pantalla de bloqueo, rectangular** (`accessoryRectangular`): estado del ayuno o de la ventana, en dos líneas.
- **Pantalla de bloqueo, circular** (`accessoryCircular`): anillo de progreso del ayuno hacia la meta, con las horas en el centro.
- **Pantalla de inicio, pequeño** (`systemSmall`): estado del ayuno arriba y "Metas de hoy: X de N" abajo, con un ícono por meta.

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
| E6 Sin ayuno | Protocolo "Ninguno" (incluye a quien el cribado bloqueó) | Sin línea de ayuno; solo metas | Logo |
| E7 Datos vencidos | Pasaron más de 50 h desde el inicio del ciclo (`kAbsoluteCycleLimit`) sin que la app escriba | "Toca para registrar tu día" | Logo |
| Oculto | Ajuste de privacidad activo y teléfono bloqueado | "Elena" · "Desbloquea para ver tu día" | Logo |

Línea de metas del pequeño: "Metas de hoy" · "X de N" con N íconos (check en las cumplidas). Cuando las metas ya no son válidas (CA-9, CA-10), esa línea dice "Toca para registrar tu día" y no muestra números.

### 3. Qué metas (P2)
Por defecto, 4: Sueño, Agua, Ejercicio y Comidas, en el orden de Hoy. Cada una cuenta como cumplida exactamente cuando Hoy muestra su check verde. El ayuno no entra en "X de N" porque ya tiene su propia línea. El puntaje del día no se muestra.

### 4. Tocar el widget
Abre Elena en Hoy (`/dashboard`). Si no hay sesión, abre el ingreso, como cualquier otra entrada a la app.

### 5. Guía "Pon a Elena en tu pantalla"
- Pantalla con dos partes, "En tu pantalla de inicio" y "En tu pantalla de bloqueo". Cada paso tiene una imagen del iPhone en español y una frase corta.
- Botones "Ya lo puse" y "Ahora no".
- Siempre está disponible en Perfil › Ajustes, en la fila "Pon a Elena en tu pantalla".
- Se ofrece sola en un momento oportuno (P4). Por defecto: después de que la persona cierra su primer día metabólico, con un máximo de 2 veces.

### 6. Privacidad (P3)
- Ajuste en Perfil › Ajustes: "Ocultar mis datos en la pantalla de bloqueo". Por defecto, activado.
- Activado: con el teléfono bloqueado, los tres widgets muestran "Elena" sin números ni estado. Con Face ID, basta con que el teléfono reconozca a la persona para que se vean los datos.
- Desactivado: los datos se ven siempre.
- El widget solo guarda en el teléfono el estado, las horas de inicio y de fin y los conteos de metas. Nunca guarda nombre, correo, peso, IMR, % de grasa, glucosa, diagnósticos ni respuestas del cribado.

### 7. Textos propuestos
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
| Ajuste | "Ocultar mis datos en la pantalla de bloqueo" · "Solo se verán cuando desbloquees tu iPhone." |
| Guía, título | "Pon a Elena en tu pantalla" |
| Guía, introducción | "Así ves tu ayuno y tus metas sin abrir la app." |
| Guía, inicio (4 pasos) | 1. "Mantén presionado un espacio vacío de tu pantalla de inicio." 2. "Toca Editar y luego Agregar widget." 3. "Busca Elena y elige el tamaño pequeño." 4. "Toca Agregar widget." |
| Guía, bloqueo (4 pasos) | 1. "Con el iPhone desbloqueado, mantén presionada la pantalla de bloqueo." 2. "Toca Personalizar y luego Pantalla de bloqueo." 3. "Toca el espacio debajo de la hora." 4. "Elige Elena." |
| Guía, botones | "Ya lo puse" · "Ahora no" |

Los pasos dependen de la versión de iOS. Se verifican en la versión vigente y en la anterior antes de publicar (CA-19).

## Criterios de aceptación

**Widget**
- **CA-1.** El iPhone ofrece los tres tamaños de la sección 1 en su galería de widgets, con el nombre y la descripción aprobados.
- **CA-2.** E1: con un ayuno iniciado a una hora T, el widget muestra un tiempo transcurrido que difiere menos de 1 min de `ahora − T`. Se comprueba con la app cerrada a la fuerza durante al menos 2 h.
- **CA-3.** E2: al llegar a la meta, el widget pasa de E1 a E2 sin abrir la app, en menos de 1 min (con margen de iOS hasta 5 min, ver "Casos borde"). El tiempo sigue contando.
- **CA-4.** E3: al terminar el ayuno en la app, el widget muestra "Ventana abierta" y la hora de `estimatedWindowEnd` en formato local del teléfono, en menos de 5 s después de volver a la pantalla de inicio.
- **CA-5.** E4: sin abrir la app, el widget pasa a E4 a la misma hora en que se programa el aviso "Cierra tu día" (`closeDayAt` de `MetabolicDayReminders.plan`). Esto pasa aunque el aviso esté apagado.
- **CA-6.** E5, E6 y E0 se muestran en las condiciones de la tabla. Con protocolo "Ninguno", nunca aparece una línea de ayuno.
- **CA-7.** E7: si pasan más de 50 h desde el inicio del ciclo y la app no escribió nada nuevo, el widget muestra "Toca para registrar tu día", sin tiempo ni metas.
- **CA-8.** Metas: para cada combinación de las 4 metas (16 casos), "X de N" coincide con la cantidad de checks verdes que muestra Hoy en esos pilares en el mismo momento.
- **CA-9.** Con un ciclo abierto, las metas dejan de mostrarse a la hora del aviso "Cierra tu día" (`closeDayAt`). Desde ese momento, la línea dice "Toca para registrar tu día".
- **CA-10.** Sin ciclo abierto (protocolo "Ninguno" o sin día iniciado), las metas dejan de mostrarse a las 00:00 locales siguientes a la última escritura.
- **CA-11.** Tocar cualquier widget abre Elena en `/dashboard`, con la app cerrada, en segundo plano o abierta en otra pantalla. Sin sesión, la app muestra el ingreso y no se cae.
- **CA-12.** Cuando cambia el estado o las metas en la app (iniciar o terminar ayuno, cerrar el día, registrar agua, ejercicio, comida o sueño, cambiar el protocolo o las metas en "Mis objetivos", cambiar el ajuste de privacidad), el widget se actualiza en menos de 5 s después de volver a la pantalla de inicio.
- **CA-13.** Al pasar la app a segundo plano, se escribe el estado actual y se pide a iOS que redibuje los widgets. Si el estado no cambió, no se escribe.

**Privacidad**
- **CA-14.** Con "Ocultar mis datos" activado y el teléfono bloqueado, ninguno de los tres widgets muestra números, horas, estado ni metas, ni en la pantalla de bloqueo ni en StandBy. Con el ajuste desactivado, sí se muestran.
- **CA-15.** Al cerrar sesión o eliminar la cuenta, el widget pasa a E0 antes de que termine el flujo, y no queda ningún dato de la cuenta en el almacenamiento compartido.
- **CA-16.** Al entrar con otra cuenta en el mismo teléfono, el widget nunca muestra datos de la cuenta anterior: muestra E0 hasta que se escriben los datos de la nueva.
- **CA-17.** El almacenamiento compartido contiene solo los campos permitidos en la sección 6 (prueba sobre el contenido escrito). No se envía nada de esto a Firestore, Analytics ni Crashlytics.

**Guía**
- **CA-18.** La guía se abre desde Perfil › Ajustes › "Pon a Elena en tu pantalla". Con el texto del sistema al doble (escalador 2,0), se ve completa sin desbordes. Ningún texto es menor de 16 pt ni tiene opacidad menor al 85 %. Los botones miden al menos 44 pt de alto.
- **CA-19.** Los 8 pasos e imágenes coinciden con lo que se ve en un iPhone en español con la versión de iOS vigente y con la anterior. Lo comprueba Carlos en un iPhone real.
- **CA-20.** Ofrecimiento automático (P4), con una función pura probada con `now` inyectado:
  - Solo después del primer día metabólico cerrado por la persona.
  - Nunca durante el onboarding.
  - Nunca el mismo día en que se mostró el paywall.
  - Nunca si iOS informa que ya hay un widget de Elena puesto.
  - Como máximo 2 veces, con al menos 7 días entre una y otra.
  - Nunca más después de "Ya lo puse".
- **CA-21.** En iPhones con iOS 15, la guía no se ofrece sola y la fila de Perfil no aparece (P6).

**Medición, textos y no regresión**
- **CA-22.** Los eventos de "Medición" están en `AnalyticsEvents` y en `AnalyticsEvents.all`. Sus parámetros solo toman valores de las listas cerradas definidas.
- **CA-23.** Cada texto visible nuevo coincide carácter por carácter con la tabla aprobada de la sección 7.
- **CA-24.** Ningún archivo nativo registra el canal `elena/live_activity`. `LiveActivityService` sigue terminando en `MissingPluginException`, como hoy.
- **CA-25.** El ingreso con Google sigue funcionando después de agregar el esquema de URL nuevo.

## Casos borde
- **Ayuno que cruza la medianoche:** el tiempo sigue contando y las metas no se reinician a las 00:00, porque el ciclo sigue abierto (Constitución §2.1). Así se comporta Hoy (P1).
- **Varios ciclos el mismo día:** al cerrar el día e iniciar otro ayuno, el widget pasa a E1 con la nueva hora y las metas vuelven a 0 de N, igual que Hoy.
- **Meta cumplida y ayuno sin terminar durante horas:** se mantiene E2 con el tiempo contando. A partir de `closeDayAt` las metas se ocultan (CA-9). Desde las 50 h, E7.
- **Sin red:** el widget lee solo lo que la app dejó en el teléfono. La app escribe desde su estado local. Funciona igual en modo avión.
- **Datos registrados fuera de este iPhone** (otro teléfono o el sitio, si permite registrar): el widget no los ve hasta que la app se abre en este iPhone. Las reglas CA-9, CA-10 y E7 limitan cuánto tiempo puede verse un dato viejo.
- **Sueño o ejercicio importados de Salud en segundo plano** (`HealthKitObserver`): si la app no llega a correr, la meta se actualiza al abrirla. Se acepta.
- **Zona horaria:** el inicio del ayuno se guarda como instante absoluto, así que el tiempo es correcto al viajar. Las horas se muestran en la zona actual del teléfono. La medianoche de CA-10 se calcula al escribir: si la persona cambia de zona sin abrir la app, puede correrse unas horas. Se acepta.
- **Cambio de hora del teléfono a mano:** el tiempo se recalcula con el reloj del sistema, igual que la app.
- **Cambio de protocolo con el ciclo abierto:** se aplica al próximo ciclo (Constitución §2.1). El widget conserva la meta del ayuno en curso.
- **Cambio de cuenta (SPEC-308):** E0 al cerrar sesión. Si la app se cierra a la fuerza durante el cambio, al abrir con la cuenta nueva se reescribe antes de mostrar Hoy (CA-16).
- **App desinstalada:** iOS quita los widgets y borra el almacenamiento compartido. Al reinstalar, hay que volver a poner el widget, y la guía puede ofrecerse otra vez porque sus contadores se borraron.
- **Modo oscuro, claro y tintado (iOS 18 o posterior):** el pequeño se lee en los tres. En la pantalla de bloqueo, iOS pinta el widget en un solo color, así que nada puede depender del color para entenderse (por ejemplo, los checks llevan ícono, no solo color).
- **Texto grande del sistema:** el widget respeta el tamaño de texto de iOS. En los tamaños más grandes, el estado y "X de N" siempre se ven completos. Los textos secundarios pueden ocultarse, pero nunca se cortan a mitad de palabra.
- **iOS retrasa el redibujado:** iOS limita cuántas veces se redibuja un widget al día. El tiempo en vivo no depende de eso. Los cambios de estado programados (E2, E4, E7, metas vencidas) pueden llegar con hasta 5 min de retraso.
- **Día de descanso programado (SPEC-257):** Hoy muestra el anillo de ayuno cubierto. El widget muestra E5 o E6 según haya ciclo. P2 decide si se marca el descanso.
- **Sin permiso de avisos:** el widget funciona igual, porque no depende de los avisos. Para estas personas puede ser el único recordatorio.
- **iPad, Mac o Android:** no aplica. La app es solo para iPhone.

## Fuera de alcance
- Botones dentro del widget (iOS 17): "+1 vaso de agua" y "Terminar ayuno". Es la fase 2 y coincide con RF-199-07 de SPEC-199.
- La Live Activity del ayuno (SPEC-235): ni el lado nativo ni la corrección de sus etiquetas. Antes de activarla, una SPEC propia debe cambiar "Cetosis activa" (12 h) y "Limpieza profunda" (16 h) (`live_activity_service.dart:29-41`) y pasarlas por ciencia-coherencia, como hizo SPEC-323 con el aviso de 16 h.
- Widgets mediano y grande, y elegir qué metas muestra el widget.
- Mostrar el puntaje del día, la racha, el IMR, el peso, el % de grasa o la glucosa.
- Recordatorios nuevos o cambios en los avisos existentes.
- Actualizar el widget desde el servidor (push).
- Apple Watch (SPEC-236) y Android.
- Cambiar cómo Hoy calcula los checks. Solo se reutiliza esa regla.

## Restricciones
- **Legibilidad 55+:**
  - La guía y la fila de Perfil cumplen SPEC-309 (piso de 12,5 pt con `MinSizeTextScaler`) y además CA-18.
  - En el widget, que es SwiftUI y no pasa por `MinSizeTextScaler`, se usan estilos de texto del sistema que respetan el tamaño elegido en iOS. Ningún texto fijo mide menos de 13 pt y ningún texto usa gris de baja opacidad.
  - VoiceOver lee el estado completo, por ejemplo "Ayunando, 13 horas 20 minutos" o "Metas de hoy, 2 de 4".
- **Coherencia con Hoy y con el sitio:** el widget no calcula nada de salud. Muestra lo mismo que Hoy, con las mismas reglas (CA-8, CA-5). Respeta el día metabólico de la Constitución. No cambia el IMR, el % de grasa ni el día metabólico, así que no hay nada que comparar con `Web_Site`. No hay campos nuevos en Firestore.
- **Datos de salud y Ley 1581:**
  - El estado del ayuno y las metas son datos relacionados con la salud: datos sensibles (art. 5). Se aplica el mínimo necesario (sección 6) y la privacidad por defecto (P3).
  - Los datos se quedan en el teléfono.
  - Se borran al cerrar sesión y al eliminar la cuenta (CA-15).
  - No van a registros, Analytics ni Crashlytics (regla 10 de la base senior).
  - La política de privacidad no cambia, porque no se recopila ni se envía nada nuevo. Si Carlos opina distinto, se ajusta en el sitio.
- **App Store:**
  - El target nuevo necesita su propio `PrivacyInfo.xcprivacy`, con el motivo de uso de `UserDefaults` del grupo compartido.
  - No se piden permisos nuevos.
  - Es necesario crear en el portal de Apple el App Group y el identificador del target, con sus perfiles de firma.
- **Textos:** los de la sección 7 no hacen afirmaciones de salud. Revisión de ciencia-coherencia: no aplica, salvo que se agregue un texto de salud.
- **Arquitectura:** se siguen `CONSTITUTION.md` (las reglas en `domain/`, sin Flutter ni plataforma) y la base senior (reglas 2, 3, 11 y 12). Ver "Plan técnico".
- **Dispositivo:** iPhone. CA-2, CA-3, CA-5, CA-14 y CA-19 solo se pueden aceptar en un iPhone real.

## Medición
Firebase Analytics ya está en la app (SPEC-193). Se proponen estos eventos, sin datos personales ni de salud:

| Evento | Cuándo | Parámetros |
|---|---|---|
| `widget_installed` | Al abrir la app, si iOS informa un widget de Elena que antes no estaba | `widget_kind`: `lock_rect`, `lock_circular` o `home_small` |
| `widget_removed` | Al abrir la app, si desapareció uno que estaba | `widget_kind` |
| `widget_opened` | Al abrir la app tocando el widget | `widget_kind` |
| `widget_guide_shown` | Al mostrarse la guía | `trigger`: `auto` o `profile` |
| `widget_guide_closed` | Al cerrarla | `outcome`: `done` o `later` |

Además, la propiedad de usuario `has_widget` (`yes` o `no`).

**Cómo se sabrá si funciona:** a las 4 semanas de publicar, Carlos revisa:
- qué parte de las personas activas en iPhone tiene un widget;
- cuántas veces por semana se abre la app desde el widget;
- en las mismas personas, cuántos días por semana registraban antes y después de poner el widget.

Es una correlación, no prueba causa. No hay una meta numérica fijada; Carlos puede fijarla al aprobar.

## Antes de construir: 3 preguntas para quienes reportaron el olvido
Carlos las hace por su canal habitual. Las respuestas no se guardan con nombres en el repo (regla 8 de `CLAUDE.md`).

1. **"¿Te llegan los avisos de Elena en el teléfono?"** Si a la mayoría no le llegan (permiso apagado o avisos desactivados), el olvido es en parte un problema de avisos. Arreglarlo es más barato que un widget: por ejemplo, pedir de nuevo el permiso o revisar los avisos activos de fábrica (SPEC-321). El widget seguiría siendo útil, pero no sería lo primero.
2. **"¿A qué hora del día te serviría que Elena te recuerde?"** Si casi todos nombran una hora fija ("en la mañana", "después de almorzar"), un aviso diario a la hora elegida puede resolver más que un widget, que solo se ve si la persona mira el teléfono. También diría si "Toca para registrar tu día" debe ser más visible a esa hora.
3. **"¿Sabes poner un widget en tu iPhone? ¿Ya tienes alguno?"** Si la mayoría no sabe, la guía es la parte crítica: más imágenes, quizá un video corto o ayuda en persona. Si nadie lo pondría, el widget no resuelve el olvido para este grupo y conviene reconsiderar antes de invertir en código nativo.

## Pruebas requeridas
**Lado Flutter (`flutter test`):**
1. Función pura que construye el estado del widget, con `now` inyectado: E0 a E7, CA-5, CA-7, CA-9 y CA-10. Casos: cruce de medianoche, dos ciclos el mismo día, protocolo "Ninguno", meta cumplida sin terminar, cambio de zona horaria.
2. CA-8: los 16 casos de metas contra la misma regla que usa Hoy.
3. Contrato de datos: el JSON escrito contiene solo los campos permitidos y su versión (CA-17). Un archivo de ejemplo compartido con la prueba Swift.
4. Escritor con canal falso: escribe en cada evento de CA-12, no escribe si nada cambió (CA-13), vacía en cierre de sesión y eliminación de cuenta (CA-15), no mezcla cuentas (CA-16).
5. Función pura del ofrecimiento de la guía (CA-20), al estilo de `PaywallTrigger`.
6. Guía a escala 2,0 (CA-18). Fila de Perfil. Prueba de todas las pantallas de SPEC-316 con la ruta nueva, si la hay.
7. Catálogo de Analytics (CA-22): la prueba de unicidad existente incluye los eventos nuevos.

**Lado Swift (target de pruebas de la extensión):**
8. Decodificar el archivo de ejemplo de la prueba 3, incluida una versión desconocida, que debe mostrar E0 sin caerse.
9. Las entradas de la línea de tiempo caen en las horas de E2, E4, E7 y vencimiento de metas.

**Recorrido manual en iPhone real (Carlos, TestFlight):** poner los tres widgets; iniciar ayuno y cerrar la app a la fuerza 2 h (CA-2); esperar la meta (CA-3); terminar ayuno (CA-4); llegar a "Cierra tu día" (CA-5, CA-9); privacidad activada y desactivada, con el teléfono bloqueado y en StandBy (CA-14); cerrar sesión y entrar con una cuenta de prueba (CA-15, CA-16); modo oscuro, tintado y texto más grande; recorrer la guía (CA-19); ingresar con Google (CA-25).

## Protocolo de no regresión
1. Antes del primer commit de código: `flutter test` completo en verde y número de pruebas anotado.
2. Deben seguir iguales, sin tocar sus pruebas:
   - inicio y fin del ayuno (`fasting_notifier`);
   - avisos del día metabólico (`metabolic_day_reminders_test.dart`);
   - ruta de avisos (`NotificationRouter`);
   - observadores de HealthKit (canal en `AppDelegate.swift:73-102`);
   - `LiveActivityService` (CA-24);
   - ingreso con Google (CA-25).
3. Si para CA-8 se extrae la regla de los checks de `dashboard_pillars_row.dart`, primero se escriben pruebas de caracterización de esa fila. La extracción va en un commit propio, sin cambio de comportamiento.
4. Prueba de SPEC-316 en verde.
5. Revisión de qa-auditor sobre los commits de la SPEC.
6. `dart format`, `flutter analyze --no-fatal-infos` (sin avisos nuevos) y `flutter test` en verde antes de cada commit. Compilación de Xcode con el target nuevo sin errores.

## Publicación
- **Versión:** la primera después de la 1.0.2. El número lo fija Carlos.
- **Antes de compilar:** App Group e identificador del target creados en el portal de Apple. `scripts/release_ios.sh` firma también la extensión.
- **`docs/RELEASE_CHECKLIST.md`:** se agrega una sección "Widget" con el recorrido manual de arriba. Ningún build con esta SPEC se compila sin ella.
- **Ciencia-coherencia:** no aplica (registro del build: "no aplica, sin textos de salud").

## Respuestas de Carlos (3-dic-2026)
- P1: coherente con la app → día metabólico (valor por defecto).
- P2: por defecto (Sueño, Agua, Ejercicio y Comidas).
- P3: "debe ser funcional" → interpretación de Claude, pendiente de confirmar: el widget muestra los datos por defecto (ocultar viene **desactivado**) y el ajuste "Ocultar mis datos en la pantalla de bloqueo" funciona de verdad. Hay que reescribir CA y textos que asumían "activado".
- P4: la guía está siempre disponible en Perfil **mientras no haya un widget puesto**; al detectarse el widget, la fila desaparece. Pendiente de confirmar si además se ofrece sola (valor por defecto anterior) o solo desde Perfil.
- P5: para todos.
- P6: sin respuesta todavía (valor por defecto: requiere iOS 16).

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. ¿Las metas del widget se reinician a medianoche o con el día metabólico?** La propuesta del 3-dic decía medianoche. La Constitución del Día Metabólico (§1, §2.1) prohíbe usar la medianoche como frontera, y Hoy cuenta las metas desde el inicio del ciclo. Con medianoche, el widget y Hoy mostrarían números distintos a las 00:30. → **Por defecto: día metabólico.** El riesgo de "datos de ayer como si fueran de hoy" se cubre con CA-9 (las metas se ocultan cuando suena "Cierra tu día"), CA-10 (medianoche solo cuando no hay ciclo, igual que Hoy) y E7 (50 h).
- **P2. ¿Qué metas y cuántas?** → **Por defecto: Sueño, Agua, Ejercicio y Comidas (4)**, con los mismos checks de Hoy. El ayuno va en su propia línea. Alternativa: 3 metas (Agua, Comidas, Ejercicio), dejando fuera el sueño, que muchas personas importan de Salud y no registran a mano. En día de descanso programado no se marca nada especial.
- **P3. ¿"Ocultar mis datos en la pantalla de bloqueo" viene activado o desactivado?** → **Por defecto: activado.**
  - Son datos sensibles (Ley 1581) y la pantalla de bloqueo la ve cualquiera que tenga el teléfono enfrente.
  - Con Face ID, la persona ve sus datos con solo mirar el teléfono, así que el costo es bajo.
  - El widget oculto sigue sirviendo de recordatorio, porque muestra "Elena".
  - Costo: con Touch ID o en StandBy, la persona tiene que desbloquear para ver los datos.
- **P4. ¿Cuándo y cuántas veces se ofrece sola la guía?** → **Por defecto:**
  - la primera vez, al abrir Hoy después de cerrar el primer día metabólico;
  - no el mismo día del paywall;
  - máximo 2 veces, con 7 días o más entre ellas;
  - nunca si ya hay un widget puesto o si la persona tocó "Ya lo puse";
  - siempre disponible en Perfil.
- **P5. ¿El widget es para todos o solo para Premium?** → **Por defecto: para todos.** Su objetivo es que la gente vuelva a la app. No muestra nada que hoy sea Premium (SPEC-197).
- **P6. ¿Qué pasa con iPhones en iOS 15?** La app se instala desde iOS 15, pero los widgets de pantalla de bloqueo requieren iOS 16. → **Por defecto: el widget requiere iOS 16.** En iOS 15 no hay widget, no se ofrece la guía y no aparece la fila de Perfil (CA-21). Así se evita mantener dos versiones del widget para una minoría (Carlos puede ver en Analytics cuántas personas usan iOS 15).

---

## Plan técnico (orientativo, no es requisito)

**Lado Flutter (feature nueva `lib/src/features/home_widget/`):**
- `domain/`: `WidgetSnapshot` (valor puro) y `buildWidgetSnapshot({now, fasting, cycle, protocolHours, metas, signedIn, hideOnLock})`, sin Flutter ni plataforma. Calcula los instantes de cambio (`fastTargetAt`, `windowEndAt`, `closeDayAt`, `metasValidUntil`, `staleAt`), reutilizando `MetabolicDayReminders.estimatedWindowEnd` y `plan`. Swift solo compara fechas: la lógica vive en Dart y se prueba ahí.
- `domain/`: `WidgetGuideTrigger.shouldOffer(...)` puro, al estilo de `PaywallTrigger`.
- `application/`: un provider que deriva el snapshot de `fastingProvider`, el ciclo y los pilares (con `.select`), y un escritor que escribe solo si cambió. Se engancha al cierre de sesión, a la eliminación de cuenta, al cambio de uid (SPEC-308) y a `AppLifecycleState.paused` en `app.dart`.
- `data/`: `WidgetBridge` con dos métodos (`write(json)`, `reload()`), más `installedKinds()` para Analytics y para la guía.
- Regla de los checks: si `dashboard_pillars_row.dart` la calcula en línea, se extrae a una función pura compartida, con caracterización previa (no regresión, punto 3).

**Paquete `home_widget` o canal propio:** sin verificar en esta sesión (no hubo acceso a pub.dev). Antes de decidir, revisar la versión estable vigente, la compatibilidad con Flutter 3.41, la licencia, el mantenimiento y qué arrastra en Android.
- **Por defecto: canal propio** (`com.metamorfosis.elena/home_widget`), registrado en `didInitializeImplicitFlutterEngine` como el de HealthKit.
  - Son unas 40 líneas de Swift: `UserDefaults(suiteName:)`, `WidgetCenter.shared.reloadAllTimelines()` y `getCurrentConfigurations`.
  - Evita una dependencia (regla 11 de la base senior).
- **Alternativa:** `home_widget`, si la verificación muestra que ahorra el manejo del toque y la URL sin costo relevante.

**Lado iOS:**
- Target `ElenaWidget` (SwiftUI, iOS 16), identificador `com.metamorfosis.elena.elenaApp.ElenaWidget`, App Group `group.com.metamorfosis.elena` en los dos targets.
- `TimelineProvider` con entradas en las horas que calcula Dart, y `Text(startDate, style: .timer)` para el tiempo en vivo.
- `.privacySensitive()` en los datos cuando el ajuste está activo.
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
