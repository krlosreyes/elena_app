# SPEC-331 — Sueño con una sola fuente por noche: primero Apple Health, si no, el horario del onboarding

Estado: APROBADA por Carlos el 5-dic-2026, con P1–P4 en su valor por defecto (P1 sí "En cama"; P2 registros viejos del toque como estimados; P3 después del 96, en rama propia `spec-331-sueno`; P4 el estimado sin confirmar no cuenta para racha, puntaje ni cierre del día) · Prioridad: ALTA (el pilar Sueño muestra la hora del toque en vez del dato del reloj; afecta puntaje, racha e IMR) · Versión: **después del build 96** (ver P3) · Congelamiento hasta la 1.0.2: **no entra salvo excepción de Carlos** (P3) · Revisión de ciencia-coherencia: obligatoria (cambia qué dato de sueño entra al puntaje y al IMR, y cómo se nombra un estimado)

Rama de lectura: `fix/apple-1-4-1-fuentes` (HEAD 7302ae5). Relacionadas: SPEC-302 (procedencia `SleepSource`), SPEC-303 (estimado del perfil en el pilar), SPEC-301/304 (etapas), SPEC-173.bugfix1 (se excluye "En cama"), SPEC-191 (la hora de dormir del perfil solo para el aviso), SPEC-194/228 (aviso "¿Ya despertaste?" una vez por día), SPEC-234 (calidad subjetiva del aviso), SPEC-138 (día de atribución), SPEC-188 v2 / SPEC-245 / BUG-02 (sueño del ciclo), SPEC-206 (sin red), SPEC-197 (sync automática Premium).

Líneas citadas: `fix/apple-1-4-1-fuentes` en 7302ae5. `streak_notifier.dart` y `metabolic_cycle_evaluator_provider.dart` tienen cambios sin commit en el árbol de trabajo; sus líneas pueden moverse.

## Decisiones de Carlos (5-dic-2026)
1. Texto literal: "El sueño debe quedar priorizando 1. si el usuario tiene dato de apple health debe ser el que se toma 2. si el usuario no tiene apple health registrado obtenemos el dato de sus preferencias obtenidas en el onboarding; esto debe ser mandatorio: la aplicación verifica y coloca el dato adecuado."
2. Vigente (17-jul): "solo tenemos en cuenta el sueño nocturno y de calidad" (`sleep_quality_classifier.dart:3-21`). Esta SPEC no lo cambia.
3. Vigente: congelamiento hasta la 1.0.2 y puerta `docs/RELEASE_CHECKLIST.md` para todo build.

**Lectura literal del orden (anotada, no preguntada).** Carlos no mencionó el registro que la persona escribe a mano en "Registrar sueño". Se aplica su orden tal cual: Apple Health va primero. El registro manual queda **por debajo de Apple Health y por encima del estimado del onboarding**. Efecto: se revierte el "manual gana" del 17-jul (commits bc8338a y ec9e047) **solo frente a Apple Health**. Si una noche tiene dato de Apple Health, una corrección manual de esa noche se guarda pero no se muestra ni se usa en los cálculos. Por eso el pilar deja de ofrecer la corrección manual cuando la noche viene de Apple Health (CA-14). Frente al estimado, el manual sigue ganando.

Todo lo demás de esta SPEC es propuesta. Lo que Carlos no ha dicho va en "Preguntas abiertas", con su valor por defecto.

## Problema (verificado en el código)

**Qué ve la persona.** Con Apple Watch, al abrir la app por la mañana el pilar Sueño muestra "Registro manual", la hora de dormir de su perfil y, como hora de despertar, la hora en que tocó "Sí, desperté". Los datos del reloj de esa noche nunca aparecen.

**Causa.** Hay una carrera entre el aviso y la sincronización:
1. Al dibujar Hoy se evalúa el aviso (`dashboard_screen.dart:316-318`) y se muestra "¿Ya despertaste?" (`:356-358`). En paralelo arranca la sincronización (`app.dart:176-187`). El Watch suele pasar el sueño al iPhone más tarde.
2. Al confirmar, `confirmManualWakeUp` (`sleep_notifier.dart:235-331`) guarda `sleep_<día>` con hora de dormir = hora del perfil (`:256-261`) y despertar = hora del toque (`:302`), sin `source`. Queda `SleepSource.manual` por el valor por defecto (`sleep_log.dart:50`; `sleep_log_mapper.dart:59-63, 86`; `sleep_source.dart:25-29`).
3. Cuando llega Apple Health, la importación lo descarta porque ya existe `sleep_<día>` ("manual gana", `health_import_service.dart:293-318`; igual en Samsung, `:693-706`).
4. Al leer, el repositorio da por manual todo `id` que empieza con `sleep_` y lo hace ganar dentro de la noche (`sleep_repository_impl.dart:106-121`).

La suposición de SPEC-302 ("un registro manual solo existe si el usuario lo ingresó", `sleep_source.dart:6-7`) es falsa: el toque del aviso también crea uno.

**Lo que hoy existe como "estimado" no es el horario del onboarding.** SPEC-303 muestra, solo en el estado de espera del pilar, "~Xh según tu perfil" con la **meta de sueño** (`effectiveSleepGoalProvider`, `sleep_pillar_card.dart:75-77, 213-228`), no con la hora de dormir y de despertar que se piden en el onboarding (`onboarding_screen.dart:1210-1218, 2056-2057`; por defecto 22:00 y 6:00, `:305-306`). Nunca se crea un registro estimado.

**Otros hechos que acotan la regla:**
- **iPhone sin Watch.** Solo se leen ASLEEP, DEEP, LIGHT, REM y AWAKE (`health_sync_service.dart:57-67`). "En cama" (SLEEP_IN_BED) está excluido desde SPEC-173.bugfix1 (`:46-52`) porque el tiempo en cama infla la noche frente al tiempo dormido (ver SPEC-173.bugfix1). Quien solo tiene "En cama" hoy no tiene ningún dato de Apple Health.
- **Sync automática.** Solo con `autoSyncAllowed` (`app.dart:117, 183`; `health_observer_provider.dart:52-57`), que es `isPremium || isInTrial` (`feature_gate.dart:26, 51`). En Release el build sale sin `RC_IOS_KEY` (`release_ios.sh:158-159`), así que `billingEnabledProvider` es `false` y `isPremiumProvider` devuelve `true` (`billing_providers.dart:34, 46-47`; `main.dart:383-388`). **Hoy, en la App Store, la sync automática corre para todos.** En Debug corre `FakeBillingService` con el control activo (`main.dart:369-380`).
- **Permiso negado.** HealthKit devuelve vacío sin avisar. Los errores por tipo solo se registran en el log (`health_sync_service.dart:479-483`). `health.iosAuthGranted` (`:228-233`) solo dice que se mostró la hoja de permisos.
- **Filtro nocturno.** Se descarta el sueño que empieza entre 6:00 y 18:00 o que dura menos de 3 h (`sleep_quality_classifier.dart:31-62`).
- **Promedios con doble conteo.** El gráfico de Análisis (`analysis_series_providers.dart:538-559`) y la tarjeta semanal (`last_week_sleep_logs_provider.dart:28-33`) no agrupan por noche. Hoy casi no se nota porque el "manual gana" impide que entre el dato del reloj. Al quitarlo, una noche con manual y Apple Health contaría dos veces.
- **El aviso solo puede alargar la noche.** El aviso se muestra entre la hora de despertar del perfil y 4 h después (`sleep_notifier.dart:211-213`), así que la hora del toque siempre es igual o posterior a la del perfil.
- **Cierre del día metabólico.** El evaluador da por "sueño detectado" cualquier `lastLog` que empiece después de la última comida (`metabolic_cycle_evaluator_provider.dart:248-251`). Un estimado colocado de forma automática podría cerrar el día (ver CA-11).
- **Voseo.** `health_sync_card.dart:511`: "Ya sincronizaste hace un momento — esperá unos segundos." `no_voseo_test.dart:29-104` no incluye "esperá".

### Dónde se decide o se usa el sueño hoy

| # | Lugar | Qué hace hoy | Decisión |
|---|---|---|---|
| L1 | `sleep_notifier.dart:235-331` (`confirmManualWakeUp`) | Crea `sleep_<día>` manual con la hora del toque | **Entra**: el toque no crea manual (CA-5, CA-6) |
| L2 | `sleep_notifier.dart:333-415` (`saveManualSleep`) | Registro escrito por la persona | Sin cambio en lo que guarda. Queda por debajo de Apple Health (CA-1) |
| L3 | `health_import_service.dart:293-318, 693-706` | "Manual gana": descarta Apple Health si existe `sleep_<día>` | **Entra**: se quita; Apple Health siempre se importa (CA-3) |
| L4 | `sleep_repository_impl.dart:67-132` (`_resolveLatest`) | Gana el `id` `sleep_*`; si no hay, el automático con `wokeUp` más tardío | **Entra**: aplica la prioridad de CA-1 |
| L5 | `sleep_source.dart`, `sleep_log.dart:36-50`, `sleep_log_mapper.dart:59-63, 86` | Sin `source` = manual | **Entra**: el estimado se guarda con `source: estimated`; los históricos, según P2 |
| L6 | `health_sync_service.dart:46-67` | Excluye "En cama" | **Entra** según P1 (solo noches sin sueño dormido) |
| L7 | `sleep_quality_classifier.dart` | Filtro nocturno | Se aplica igual a Apple Health y al manual. El estimado queda fuera del filtro (CA-8) |
| L8 | `sleep_notifier.dart:523-622` (`SleepCycleMembership`, `currentCycleSleepProvider`) | A qué ciclo pertenece el sueño | Sin cambio (recibe el sueño ya resuelto) |
| L9 | `sleep_pillar_card.dart` | Pilar, chip de procedencia, estado de espera con la meta | **Entra**: CA-12 a CA-15 |
| L10 | `streak_notifier.dart:459-461, 489-497, 520`; `metabolic_state_builder.dart:103-110`; `shared/providers/sleep_provider.dart:22-26` | Racha, puntaje e IMR leen `sleepProvider.lastLog` | **Entra** según P4 (CA-10) |
| L11 | `metabolic_cycle_evaluator_provider.dart:248-251` | "Sueño detectado" para cerrar el día | **Entra**: CA-11 |
| L12 | `analysis_series_providers.dart:538-559`; `last_week_sleep_logs_provider.dart:28-33` | Promedios sin agrupar por noche | **Entra**: una cifra por noche (CA-9) |
| L13 | `wake_up_quality_overlay.dart` | Aviso de despertar y calidad 1-5 | Sin cambio de textos ni de cuándo aparece (CA-7). Su legibilidad, en H2 |
| L14 | `health_sync_card.dart:511` | Voseo | **Entra**: CA-16 |
| L15 | `glucose_providers.dart:109, 192` | Contexto de glucosa en ayunas (minutos desde despertar) | Recibe el sueño resuelto. Un estimado da la hora de despertar del perfil (caso borde) |
| L16 | Sitio: `Web_Site/.../pages/api/admin/kpis.ts:49-55` | Cuenta documentos de `sleep_history` como "pilar tocado" en el panel | Fuera de alcance (otro repo). Esta SPEC no guarda estimados que la persona no tocó (CA-4), así que el panel no cambia |

## Definiciones (para que cada criterio se pueda probar)
- **Noche N.** Día de atribución de SPEC-138: el día del punto medio de `[se durmió, despertó]` (`DayBoundaryResolver.attributionDayKey`).
- **Dato de Apple Health de la noche N.** Un registro con `source: device` de la noche N que pasa el filtro nocturno vigente (empieza entre 18:00 y 6:00 y dura 3 h o más). Si hay varios, se elige con la regla de hoy (el de `wokeUp` más tardío). Un fragmento que no pasa el filtro no cuenta como dato de la noche.
- **Dato de "En cama" de la noche N.** Según P1.
- **Registro manual.** Lo que la persona guarda en "Registrar sueño" o "Corregir mis horas" (`saveManualSleep`).
- **Estimado de la noche N.** Se arma con el perfil del onboarding: se durmió = la ocurrencia de `profile.sleepTime` anterior a la hora de despertar; despertó = la ocurrencia de `profile.wakeUpTime` de esa mañana, en la hora local del teléfono. Lleva `source: estimated`. **Solo existe cuando ya pasó la hora de despertar del perfil**: nunca se estima una noche en curso.
- **Estimado confirmado.** Un estimado de la noche N en el que la persona tocó "Sí, desperté" (con o sin calidad).

## Propósito
Que cada noche tenga un solo dato de sueño, elegido siempre con la misma regla: el de Apple Health si existe y, si no, el horario que la persona dio en el onboarding, marcado como estimado. La app lo verifica y lo coloca sola, y lo reemplaza cuando llega el dato real. El toque de "Ya desperté" deja de tapar los datos del reloj.

## Historias
- Como persona de 60 años con Apple Watch, quiero que el pilar Sueño muestre lo que midió mi reloj aunque haya tocado "Sí, desperté" antes de que se sincronizara, para confiar en el dato.
- Como persona sin reloj, quiero ver mi sueño estimado con el horario que di al empezar, claramente marcado como estimado, para no ver el pilar vacío y saber de dónde sale la cifra.
- Como Carlos, quiero una sola regla de sueño en Hoy, Análisis, puntaje e IMR, para que la app no diga dos cosas distintas de la misma noche.

## Alcance
1. **Prioridad única por noche** (dominio puro, una función) que usan el pilar, el puntaje, la racha, el IMR, el cierre del día, el gráfico de Análisis y la tarjeta semanal.
2. **Importación sin "manual gana"**: Apple Health (y Samsung) siempre se guarda.
3. **El toque de "Sí, desperté"** guarda el estimado confirmado de esa noche (con la calidad si se eligió), sin cambiar sus horas, y nunca crea un registro manual.
4. **Verificación automática** al abrir la app, al volver a primer plano, al terminar cada sincronización y al dibujar el pilar. Es idempotente.
5. **"En cama"** según P1.
6. **Registros viejos del toque** según P2.
7. **Pilar Sueño**: etiqueta de procedencia legible, explicación del estimado, "Corregir mis horas" con estimado, y sin corrección manual cuando la noche viene de Apple Health.
8. **Voseo** de `health_sync_card.dart:511` y "esperá" en `no_voseo_test.dart`.

## Criterios de aceptación

Las horas son locales del teléfono. "Perfil 22:00 a 6:00" = `profile.sleepTime` 22:00 y `profile.wakeUpTime` 6:00.

**Prioridad**
- **CA-1.** Para la noche N, el sueño que se muestra y se usa en los cálculos es, en este orden: (1) dato de Apple Health; (2) si P1 = sí, dato de "En cama"; (3) registro manual; (4) estimado. Una prueba de dominio cubre las 16 combinaciones de presencia o ausencia de las cuatro fuentes y comprueba que gana siempre la primera presente.
- **CA-2.** La calidad subjetiva (1-5) que la persona marcó en el aviso de la noche N se conserva en el sueño que gane, si ese sueño no trae una propia. Ejemplo: estimado confirmado con calidad 4 y después Apple Health sin calidad → se muestra Apple Health con calidad 4, y `SleepQualityCalculator` la recibe.

**Importación**
- **CA-3.** Con `sleep_<día>` presente (manual, estimado o viejo), una muestra de Apple Health de la misma noche se importa igual: `sleepSessionsImported` = 1 y el documento `hk_sleep_*` existe. El documento `sleep_<día>` no se borra ni se modifica.

**Estimado y toque**
- **CA-4.** Un estimado que la persona no confirmó no se escribe en Firestore: se calcula en el teléfono con el perfil. Después de abrir la app 5 veces el mismo día sin tocar el aviso y sin Apple Health, `sleep_history` no tiene documentos nuevos.
- **CA-5.** Perfil 22:00 a 6:00, sin Apple Health. La persona toca "Sí, desperté" a las 8:37:12 y elige "Bien" (4). Se guarda un solo documento de la noche con se durmió 22:00, despertó 6:00, `source: estimated`, calidad 4. Ningún documento de esa noche queda con `source` ausente o `manual`. El pilar muestra 8 h 0 min.
- **CA-6. Carrera de la mañana.** Mismo caso que CA-5. A las 8:40 llega Apple Health de la noche (23:10 a 6:25, sueño dormido). Sin reiniciar la app, el pilar pasa a mostrar 23:10, 6:25, la duración de Apple Health (descontando los minutos despierto, `sleep_log.dart:85-96`), etiqueta "Apple Health" y calidad 4. El aviso no vuelve a aparecer ese día. Prueba de widget con hora inyectada y prueba de integración del notifier con repositorio falso.
- **CA-7.** El aviso "¿Ya despertaste?" se muestra como hoy: una sola vez por día y por usuario en cualquier dispositivo (SPEC-194/228), entre la hora de despertar del perfil y 4 h después. Si la noche ya tiene Apple Health o manual cuando se dibuja Hoy, no se muestra (como hoy, `sleep_notifier.dart:274-296`). Abrir y cerrar la app 3 veces en esa ventana no lo duplica.
- **CA-8.** El estimado no pasa por el filtro nocturno (es el sueño principal que la persona declaró). Perfil 8:00 a 16:00 → a las 16:00 existe un estimado de 8 h. Apple Health y el manual siguen pasando por el filtro como hoy.

**Verificación**
- **CA-9. Una cifra por noche.** El gráfico de Sueño en Análisis y la tarjeta semanal usan, por noche, solo el sueño que gana según CA-1. Una noche con manual de 7 h y Apple Health de 6 h aporta 6 h (no 6,5 h, ni dos noches). Las noches sin ningún documento guardado no se rellenan con estimados en el historial (ver "Casos borde").
- **CA-10. Racha, puntaje e IMR** (según P4, valor por defecto). El estimado sin confirmar se muestra en el pilar y entra al IMR. Para el pilar cumplido de la racha y para el puntaje del día cuenta solo si está confirmado, igual que hoy cuenta el toque. Apple Health y el manual cuentan como hoy.
- **CA-11. Cierre del día metabólico.** Un estimado sin confirmar no cuenta como "sueño detectado" para cerrar el día (`sleepDetectedAfterLastMeal`). Con estimado confirmado, Apple Health o manual, el cierre funciona igual que hoy. Prueba: perfil 22:00 a 6:00, última comida 21:00, sin datos, a las 6:05 el evaluador recibe `sleepDetectedAfterLastMeal = false`.
- **CA-12. Idempotencia.** Ejecutar la verificación 10 veces seguidas con la misma entrada da el mismo sueño en el pilar y no escribe nada en Firestore. Correr la sincronización 3 veces con los mismos datos de Apple Health deja los mismos documentos (mismos `id`).

**Pilar Sueño (textos a revisar por ciencia-coherencia)**
- **CA-13.** Debajo de las horas, el pilar dice de dónde viene el dato, a 14 pt o más, en color opaco o con opacidad de 0,7 o más sobre un tono que no sea gris, y legible completo con el texto más grande del sistema (puede ocupar dos líneas):
  - Apple Health: "De Apple Health".
  - "En cama" (si P1 = sí): "De Apple Health (tiempo en cama)".
  - Manual: "Lo registraste tú".
  - Estimado: "Estimado con tu horario (22:00 a 6:00)" y, debajo: "Aún no hay datos de Apple Health de esta noche. Si llegan, reemplazan este estimado."
- **CA-14.** Con dato de Apple Health, el pilar no muestra "Actualizar Registro" ni "Eliminar registro y volver a registrar". Muestra: "Para corregir esta noche, edítala en la app Salud."
- **CA-15.** Con un estimado, el pilar muestra "Corregir mis horas" (abre "Registrar sueño" con las horas del estimado; al guardar queda como manual) y no muestra "Eliminar registro…": un estimado borrado volvería a aparecer. Antes de la hora de despertar del perfil (noche en curso) el estado de espera ya no muestra la meta como estimado ("~Xh según tu perfil"); muestra "Tu horario: 22:00 a 6:00".

**Voseo**
- **CA-16.** `health_sync_card.dart:511` dice "Ya sincronizaste hace un momento. Espera unos segundos." `no_voseo_test.dart` incluye "esperá" y "Esperá" y falla con el texto viejo.

**Sin red y cambio de cuenta**
- **CA-17.** Sin red, el estimado aparece igual (se calcula con el perfil en caché) y el toque guarda en la caché de Firestore (SPEC-206). La lectura de Apple Health no necesita red; los documentos importados se suben al volver la conexión.
- **CA-18.** Al cerrar sesión y entrar con otra cuenta, el pilar usa el perfil y los datos de la cuenta nueva. No aparece ningún estimado ni registro de la cuenta anterior (SPEC-11, `sleep_notifier.dart:95-105`).

## Casos borde
- **Varios ciclos el mismo día:** `SleepCycleMembership` no cambia y recibe el sueño ya resuelto. Las pruebas de BUG-02 y SPEC-245 siguen en verde sin cambios.
- **El Watch sincroniza horas o días después:** el dato de Apple Health reemplaza al estimado o al manual de esa noche en cuanto se importa (la sync relee 7 días, `health_auto_sync_controller.dart:100`). Si la noche ya no es la vigente, solo cambia el historial (CA-9). Los puntajes y rachas de días pasados ya guardados no se recalculan (`streak_notifier.dart` solo evalúa el día de hoy).
- **Sin sync automática** (Debug con cobro simulado, o el día que se active RevenueCat para usuarios Free): la verificación no dispara la sync; usa lo que haya. Esas personas verán el estimado hasta que sincronicen a mano.
- **Permiso de Salud negado o nunca dado:** HealthKit devuelve vacío y gana el estimado. No se muestra ningún error (es esperado, regla 10 de la base senior).
- **Apple Health solo con un fragmento** (por ejemplo, el reloj se apagó a las 2 h): no pasa el filtro y gana el manual o el estimado. Es la regla del 17-jul aplicada igual que hoy.
- **Trabajo nocturno:** el estimado diurno se muestra (CA-8), pero el sueño diurno de Apple Health se sigue descartando por el filtro vigente. Hallazgo H3.
- **Perfil con hora de dormir igual a la de despertar:** no se puede estimar (duración 0, `sleep_log_mapper.dart:102-107`). El pilar queda en espera con "Revisa tu horario de sueño en Perfil."
- **La persona cambia su horario en Perfil:** los estimados sin confirmar usan el horario nuevo de inmediato, incluida la última noche. Los confirmados guardan las horas del momento del toque.
- **Zona horaria y viajes:** el estimado usa la hora y los minutos del perfil en la zona actual del teléfono. Apple Health trae instantes absolutos. La noche se atribuye por el punto medio en hora local (SPEC-138).
- **Cambio de horario de verano:** la duración del estimado se calcula con instantes reales; esa noche puede dar 7 h u 9 h con un perfil de 8 h.
- **Noches sin abrir la app:** no se rellenan en el historial (CA-9). Inventar 8 h en noches que nadie vio cambiaría el promedio semanal sin evidencia.
- **Glucosa en ayunas:** con estimado, los "minutos desde que despertaste" se cuentan desde la hora de despertar del perfil.
- **Dos cuentas en el mismo iPhone:** Apple Health es del teléfono; hoy ya se importa en la cuenta que sincronice. No cambia.
- **Usuarios existentes:** sus `sleep_<día>` del toque, según P2. Sus registros manuales de verdad siguen siendo manuales.

## Fuera de alcance
- Cambiar el filtro nocturno (horas 18:00-6:00 y mínimo de 3 h).
- Cambiar textos, tamaño o momento del aviso "¿Ya despertaste?" (H2).
- Rellenar con estimados las noches pasadas sin datos.
- Avisar a la persona cuando el permiso de Salud está negado (H4).
- Cambiar el control Premium de la sync automática.
- El sitio `Web_Site` (el panel de administración no cambia gracias a CA-4).
- Android, Health Connect y Samsung, más allá de quitar el mismo "manual gana" (la app es solo para iPhone).
- Borrar documentos de Firestore.

## Restricciones
- **Legibilidad 55+:** textos nuevos y cambiados a 14 pt o más, sin gris (CA-13). Español neutro, sin voseo, frases cortas, segunda persona.
- **Datos de salud:** no se registra en logs, Analytics ni Crashlytics ninguna hora, duración ni calidad de sueño. Los logs de diagnóstico de `_resolveLatest` y `currentCycleSleepProvider` solo pueden llevar `id` y procedencia.
- **Coherencia con el sitio:** no cambia ninguna fórmula (IMR, % de grasa, día metabólico). El sitio no lee `sleep_history` salvo el conteo del panel (L16), que no cambia (CA-4). Cambia el dato de entrada del IMR en la app para quien no tenía sueño (P4).
- **Esquema:** sin campos nuevos. Se usa el `source: estimated` que ya existe (SPEC-302). Sin migración en Firestore.
- **Dominio puro:** la prioridad, el estimado y la huella de P2 reciben `now` y el perfil como parámetros. No importan Flutter, Firebase ni Riverpod.
- **Congelamiento:** según P3.

## Riesgos
- **R1. Que el pilar "salte"** de estimado a Apple Health delante de la persona. Es lo que pidió Carlos. El texto de CA-13 lo anticipa.
- **R2. Puntaje e IMR distintos de días anteriores** para quien tenía la hora del toque (noches más largas que lo dormido). Lo afecta P2.
- **R3. Que P2 confunda un manual real con un toque.** Mitigación: huella estricta (P2) y prueba con los dos casos.
- **R4. "En cama" sobreestima** (P1). Mitigación: solo en noches sin sueño dormido y con etiqueta propia.

## Pruebas

**Existentes que cambian (y por qué)**
1. `test/features/sleep/data/sleep_repository_impl_test.dart:105-126` y `:128-150` ("gana el manual"): Apple Health gana dentro de la noche. `:152-173` (una noche más reciente gana sin importar la fuente) no cambia.
2. `test/features/health_sync/application/health_import_service_test.dart:321-359` ("se descarta si ya existe registro manual"): se invierte; se importa y el `sleep_<día>` queda intacto (CA-3).
3. `test/features/sleep/data/mappers/sleep_log_mapper_test.dart:67`: solo si P2 cambia la lectura de documentos sin `source`.

**Sin cambios, en verde:** `sleep_cycle_membership_test.dart`, `sleep_quality_classifier_test.dart`, `sleep_quality_calculator_test.dart`, `sleep_notifier_offline_test.dart`, `sleep_notifier_spec216_test.dart`, `sleep_weekly_computer_test.dart`, `sleep_consolidation_test.dart`, las pruebas del evaluador del ciclo y la prueba de todas las pantallas (SPEC-316).

**Nuevas (deben fallar sin el cambio; anotarlo en el registro de verificación)**
1. Prioridad: las 16 combinaciones (CA-1) y la calidad conservada (CA-2).
2. Estimado: perfil 22:00 a 6:00 a las 5:59 (no existe) y a las 6:00 (existe); perfil diurno (CA-8); horas iguales; cambio de horario de verano.
3. Toque: CA-5 (sin `manual`, sin cambio de horas) y CA-4 (sin escrituras).
4. Carrera de la mañana: CA-6.
5. Una cifra por noche en Análisis y en la tarjeta semanal: CA-9.
6. Racha, puntaje e IMR con estimado sin confirmar y confirmado: CA-10. Cierre del día: CA-11.
7. Idempotencia: CA-12.
8. Pilar: CA-13 a CA-15 (widget, con texto grande).
9. Huella de P2 con un toque viejo y con un manual sin detalle.
10. Voseo: CA-16.

## Protocolo de no regresión
1. Antes de tocar `lib/`: `flutter test` completo en verde y número de pruebas anotado.
2. **Caracterización primero**, en verde con el código de hoy: (a) el toque guarda `sleep_<día>` sin `source` con la hora del toque; (b) `_resolveLatest` con manual y Apple Health de la misma noche; (c) `sleepDetectedAfterLastMeal` con y sin `lastLog`; (d) puntos del gráfico de Análisis con un solo documento por noche. Las de (a) y (b) se cambian en el mismo commit que el comportamiento, nunca antes. Las de (c) y (d) deben seguir en verde.
3. Pruebas nuevas vistas en rojo antes del cambio.
4. `git diff --stat` contra la base de la rama: solo los archivos de "Archivos afectados".
5. ciencia-coherencia sobre los textos de CA-13 a CA-15 y sobre el efecto en el IMR. qa-auditor sobre todos los commits.
6. Prueba manual de Carlos en TestFlight:
   - Con Watch: abrir al despertar, tocar "Sí, desperté" antes de que llegue el sueño y esperar la sync. El pilar pasa a "De Apple Health" con la calidad marcada.
   - Sin Watch (o sin permiso de Salud): el pilar muestra el estimado con su horario y "Corregir mis horas".
   - Sin red: aparece el estimado; el toque no falla.
   - Texto grande y VoiceOver en el pilar.
7. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.

## Archivos afectados
- Nuevo en `lib/src/features/sleep/domain/`: prioridad por noche y estimado del perfil (puros).
- `lib/src/features/sleep/application/sleep_notifier.dart`: toque, verificación, `lastLog` resuelto.
- `lib/src/features/sleep/data/sleep_repository_impl.dart`: `_resolveLatest` con la prioridad.
- `lib/src/features/sleep/domain/sleep_source.dart`: comentario de SPEC-302 corregido; lectura de P2 si aplica.
- `lib/src/features/health_sync/application/health_import_service.dart`: sin "manual gana".
- `lib/src/features/health_sync/application/health_sync_service.dart`: solo si P1 = sí.
- `lib/src/features/streak/application/streak_notifier.dart`, `lib/src/features/metabolic_cycle/application/metabolic_cycle_evaluator_provider.dart`: CA-10 y CA-11.
- `lib/src/features/analysis/application/analysis_series_providers.dart`, `lib/src/features/sleep/application/last_week_sleep_logs_provider.dart`: CA-9.
- `lib/src/features/dashboard/presentation/widgets/sleep_pillar_card.dart`: CA-13 a CA-15.
- `lib/src/features/health_sync/presentation/health_sync_card.dart`, `test/core/copy/no_voseo_test.dart`: CA-16.
- No cambian: `firestore.rules`, `wake_up_quality_overlay.dart`, `sleep_quality_classifier.dart`, el sitio.

**Excepciones de alcance registradas** (tocadas aunque la lista de arriba no las nombraba; cada una por una razón de esta SPEC):
1. `lib/src/features/analysis/application/daily_summary_provider.dart`: lee `countedLog` para que el puntaje del día no sume un estimado sin confirmar (CA-10).
2. `lib/src/features/coaching/application/interactive_prompt_provider.dart`: `sleepLogged` lee `countedLog`, porque el estimado sin confirmar no es un registro de la persona (CA-10).
3. `lib/src/features/dashboard/presentation/widgets/dashboard_pillars_row.dart`: el anillo de Sueño no se marca cumplido con el estimado sin confirmar (CA-10). En la ronda de correcciones el anillo salió a `sleep_pillar_ring.dart` (costura de prueba, sin cambio de comportamiento).
4. `lib/src/features/health_sync/domain/health_sample.dart`: constante `kSleepStageInBed` para distinguir la muestra de "En cama" de las de sueño dormido (P1).
5. `lib/src/features/metabolic_cycle/domain/sleep_detection.dart` (archivo nuevo): `sleepDetectedAfterLastMeal` extraída del evaluador sin cambiar su comportamiento, para probar CA-11 sin Riverpod.

**Archivos nuevos de la ronda de correcciones** (5-dic-2026):
- `lib/src/features/dashboard/presentation/widgets/sleep_pillar_ring.dart` (anillo de Sueño extraído).
- Cambios en `pillar_card_ui.dart` (`miniStat` con tamaño y color de rótulo opcionales), `sleep_pillar_card.dart`, `goal_progress_section.dart` (`goalSleepHoursProvider`), `last_week_sleep_logs_provider.dart`, `sleep_night_priority.dart` (`suenoVigente` por solapamiento) y `sleep_notifier.dart` (última comida real en el estimado).
- Pruebas nuevas: `sleep_notifier_spec331_ronda2_test.dart`, `last_week_sleep_logs_provider_spec331_test.dart`, `sleep_pillar_ring_spec331_test.dart`, `goal_sleep_hours_spec331_test.dart`; el arnés `sleep_harness.dart` gana `ultimaComida` y `overridesAyunoQuieto()`.
- También de la implementación y no listados arriba: `sleep_log.dart` (`copyWith`), `sleep_profile_estimate.dart`, `sleep_night_priority.dart` (dominio nuevo) y `.claude/agent-memory/flutter-dev/leccion-sueno-spec331.md`.

**Archivos de la ronda 3** (7-dic-2026):
- Nuevos: `lib/src/features/sleep/domain/ultima_comida_antes_de_dormir.dart` (la regla única de última comida), `lib/src/features/sleep/application/inicios_de_ayuno_provider.dart` (ciclo abierto y últimos 14 cerrados, la misma fuente de la importación de Apple Health).
- Tocados: `health_import_service.dart` (usa la regla compartida; `lastMealBefore` queda como alias), `sleep_profile_estimate.dart` (recibe `iniciosDeAyuno`), `sleep_notifier.dart` (estimado, toque y manual; `cycleSleepIsUnconfirmedEstimateProvider`), `sleep_pillar_card.dart`, `pillar_card_ui.dart` (`benefitChip` con tamaño opcional), `orchestrator_engine.dart` y `orchestrator_provider.dart` (marca del estimado), `sleep_pillar_ring.dart`, `todays_progress_section.dart` (en `auth/presentation/widgets/`), `sleep_night_priority.dart` (solo un comentario).
- Pruebas nuevas: `ultima_comida_antes_de_dormir_test.dart`, `sleep_notifier_spec331_ronda3_test.dart`, `orchestrator_sueno_spec331_test.dart`, `todays_progress_sleep_spec331_test.dart`; ampliadas `sleep_pillar_card_spec331_test.dart`, `sleep_pillar_ring_spec331_test.dart`, `sleep_night_priority_test.dart`, `sleep_profile_estimate_test.dart`, `sleep_notifier_spec331_ronda2_test.dart` y el arnés `sleep_harness.dart` (`iniciosDeAyuno`, `ruptura`).

## Publicación
- Según P3. Commits con prefijo `SPEC-331:`.
- Puerta completa de `docs/RELEASE_CHECKLIST.md`, con el veredicto de ciencia-coherencia.
- Si va después de la 1.0.2, llega a `spec-310`, `spec-313` y `spec-326` por merge (no rebase).

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. iPhone sin Watch: si una noche solo tiene "En cama" de Apple Health, ¿se usa antes que el horario del onboarding?** → Por defecto: **sí**, solo si esa noche no tiene ninguna muestra de sueño dormido (ASLEEP, DEEP, LIGHT o REM), con duración = tiempo en cama, el mismo filtro nocturno y la etiqueta "De Apple Health (tiempo en cama)". Motivo: Carlos dijo "si tiene dato de Apple Health debe ser el que se toma", y "En cama" lo es. Además refleja la noche real (a qué hora se acostó y se levantó), mientras que el onboarding puede tener meses. "En cama" es el mismo permiso de HealthKit (análisis del sueño) que ya se pide; se verifica en el plan que no aparezca una hoja de permisos nueva. En contra: sobreestima, porque el tiempo en cama es mayor que el dormido (SPEC-173.bugfix1), así que el puntaje y el IMR de esas noches salen más altos. **Alternativa:** no usar "En cama" y pasar directo al onboarding. Es más prudente, pero ignora un dato real del teléfono.
- **P2. Registros viejos del toque: ¿se tratan como estimados?** → Por defecto: **sí**. Se leen como estimado (y Apple Health los reemplaza) los `sleep_<día>` sin `source` que tienen la huella del toque: despertar con segundos o milésimas distintos de cero (el toque usa la hora exacta del reloj; el registro escrito usa horas y minutos enteros, `sleep_notifier.dart:356-359`) **y** sin latencia ni despertares. La huella sugerida "sin latencia ni despertares" sola no basta: el registro escrito permite dejarlos vacíos (`sleep_input_sheet.dart:56-60`). Al publicarse, la sync relee los últimos 7 días y reemplaza esas noches con Apple Health. **Esto cambia el gráfico de Sueño de Análisis y la tarjeta semanal de esos días** (normalmente a menos horas). El IMR de la semana cambia en su próximo cálculo. Los puntajes y rachas de días pasados ya guardados no se recalculan. Las noches de más de 7 días atrás quedan como "Estimado" con la hora del toque. **Alternativa:** dejarlos como manuales; el error de esas noches se queda para siempre.
- **P3. ¿Entra en el build 96 o después?** → Por defecto: **después del 96**. No entra en el 96 (en curso con SPEC-329) ni en la 1.0.2 salvo excepción de Carlos. Se implementa en una rama propia cuando Carlos levante el congelamiento. Toca la importación de Apple Health, la racha y el cierre del día, que son zonas con historial de regresiones; meterlo en un build en curso sube el riesgo.
- **P4. ¿El estimado sin confirmar cuenta para la racha, el puntaje del día y el IMR?** → Por defecto: **se muestra y entra al IMR, pero para la racha, el puntaje del día y el cierre del día solo cuenta confirmado** (CA-10, CA-11). Es lo mismo que pasa hoy: sin el toque no hay sueño. Así no se regala el pilar a quien no abrió la app ni confirmó nada, y no se adelanta el cierre del día. **Alternativa (lectura literal de "coloca el dato adecuado"):** el estimado cuenta para todo. Con el perfil por defecto (22:00 a 6:00 = 8 h), el pilar Sueño quedaría cumplido todos los días sin que la persona haga nada, y el día podría cerrarse por "sueño detectado" sin confirmación. Esta pregunta se suma a las tres del encargo porque cambia la racha de todos los usuarios sin reloj.

## Hallazgos (fuera de alcance, para que Carlos decida)
- **H1.** El gráfico de Análisis calcula la duración como `wokeUp - fellAsleep` (`analysis_series_providers.dart:555`), sin descontar los minutos despierto como hace el pilar (`sleep_log.dart:85-96`). La misma noche de Apple Health da cifras distintas en Hoy y en Análisis.
- **H2.** El aviso "¿Ya despertaste?" usa textos de 9 a 13 pt en blanco al 70 % (`wake_up_quality_overlay.dart:103-112, 175-184, 200-205, 229-234`) y dice "Elena detecta actividad matutina", que no es cierto (se basa en la hora del perfil). Incumple la regla 4.
- **H3.** El filtro nocturno descarta todo sueño de Apple Health que empieza entre 6:00 y 18:00. Quien trabaja de noche nunca ve su sueño real.
- **H4.** Con el permiso de Salud negado la app no avisa nada y la persona no sabe por qué ve un estimado.
- **H5.** El pilar dice "Meta: 7-9 horas" a 12 pt en blanco al 70 % (`sleep_pillar_card.dart:113-120`) y calcula el progreso sobre 8 h fijas (`:43-44`), mientras la fila de pilares usa la meta de sueño (`dashboard_pillars_row.dart:122-127`).

---

## Plan técnico (orientativo, no es requisito)

**Dominio (puro).**
```dart
enum FuenteSueno { appleHealth, enCama, manual, estimado }

SleepLog? suenoDeLaNoche({
  required List<SleepLog> registrosDeLaNoche, // ya filtrados por noche
  required SleepLog? estimado,                 // null si la noche no terminó
  int? calidadDelToque,
});

SleepLog? estimadoDelPerfil({
  required DateTime perfilDormir,
  required DateTime perfilDespertar,
  required DateTime now,
});

bool tieneHuellaDelToque(SleepLog log); // P2
```
`suenoDeLaNoche` aplica el filtro nocturno a todo menos al estimado y elige por fuente según CA-1. Si el ganador no trae calidad, copia `calidadDelToque`. La fuente se decide por `source` (y por la huella de P2), ya no por el prefijo del `id`. "En cama" se reconoce por un valor nuevo del enum o por una marca en el `id` (`hk_inbed_*`): se decide al implementar, sin campo nuevo en Firestore si se puede.

**Repositorio.** `_resolveLatest` agrupa por noche como hoy y llama a `suenoDeLaNoche` para la noche más reciente. Se agrega `watchPorNoche(uid, limit)`, que devuelve un sueño por noche. Lo usan Análisis y la tarjeta semanal (CA-9).

**Estimado sin escribir.** `SleepNotifier` combina el `lastLog` resuelto con `estimadoDelPerfil(perfil, now)` y expone el resultado con una marca de confirmado. `currentCycleSleepProvider` no cambia. La racha y el evaluador leen la marca (CA-10, CA-11).

**Toque.** `confirmManualWakeUp` pasa a `confirmarDespertar`. Si la noche tiene Apple Health o manual, solo marca el aviso (como hoy). Si no, guarda el estimado de la noche con `source: estimated`, las horas del perfil y la calidad, con id `sleep_<día>`. La importación ya no mira ese id.

**Importación.** Se quitan los dos bloques "manual gana" (`health_import_service.dart:293-318, 693-706`) y `_manualSleepIdFor`. Si P1 = sí: `SLEEP_IN_BED` se lee en una llamada aparte, se consolida aparte y se guarda solo para noches sin muestras de sueño dormido. Nunca se mezcla en la consolidación de SPEC-173.

**Verificación.** No hace falta un proceso nuevo: el estimado se recalcula en cada lectura (al abrir, al volver, al llegar datos de la sync por el stream de Firestore y al dibujar), y es idempotente por construcción porque no escribe.

**Orden de commits** (cada uno con `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde):
1. `SPEC-331: SPEC aprobada`.
2. `SPEC-331: pruebas de caracterización del sueño` (en verde con el código de hoy).
3. `SPEC-331: prioridad por noche y estimado del perfil (dominio)`.
4. `SPEC-331: Apple Health gana dentro de la noche` (repositorio, importación, toque; pruebas 1 a 4, 7 y 9).
5. `SPEC-331: una cifra por noche en Análisis y tarjeta semanal` (prueba 5).
6. `SPEC-331: racha, puntaje y cierre del día con estimado confirmado` (prueba 6).
7. Si P1: `SPEC-331: En cama cuando no hay sueño dormido`.
8. `SPEC-331: pilar Sueño muestra la procedencia` (prueba 8).
9. `SPEC-331: sin voseo en la sincronización` (prueba 10).
10. `SPEC-331: registro de verificación`.

**Comandos para Carlos al terminar** (regla 6), propuesta:
```bash
cd ~/Proyectos/ElenaApp/elena_app
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test test/features/sleep/ test/features/health_sync/ test/features/streak/ \
  test/features/metabolic_cycle/ test/features/analysis/ test/features/dashboard/ test/core/copy/
flutter test test/router/todas_las_pantallas_test.dart
flutter test
# Build (según P3, con docs/RELEASE_CHECKLIST.md completo):
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```

---

## Registro de verificación
Implementado el 5-dic-2026 en la rama `spec-331-sueno` (creada desde `fix/apple-1-4-1-fuentes` en 332d773). No toca versión ni compila .ipa.

**Commits** (todos con `dart format` sin cambios, `flutter analyze --no-fatal-infos` con 26 avisos, los mismos de antes, y `flutter test` en verde):

| Commit | Qué hace | CA |
|---|---|---|
| `49d6ef5` | Costuras sin cambio de comportamiento: `SleepNotifier.reloj()` y `sleepDetectedAfterLastMeal()` | caracterización (c) |
| `e736213` | Caracterización: toque, aviso una vez por día, manual con minutos enteros, una cifra por noche | caracterización (a), (b), (d) |
| `f1c8ec6` | Dominio: `suenoDeLaNoche`, `suenoPorNoche`, `suenoVigente`, `estimadoDelPerfil`, `tieneHuellaDelToque` | CA-1, CA-2, CA-8 |
| `c9743d5` | Apple Health gana dentro de la noche: repositorio, importación, toque, notifier, mapper (P2) | CA-3, CA-4, CA-5, CA-6, CA-7, CA-12, CA-17, CA-18 |
| `9ac8a0e` | Una cifra por noche en Análisis y tarjeta semanal | CA-9 |
| `2d080b0` | Racha, puntaje y cierre del día solo cuentan sueño confirmado (P4) | CA-10, CA-11 |
| `3cfdd2f` | "En cama" cuando no hay sueño dormido (P1) | CA-1 (2.ª fuente) |
| `1536320` | Pilar Sueño muestra la procedencia | CA-13, CA-14, CA-15, CA-6 (widget) |
| `f8edd1e` | Sin voseo en la sincronización | CA-16 |
| `9b00a4a` | Logs de sueño solo con id y procedencia | Restricciones |

**Antes del cambio.** `flutter test` completo contra 332d773: 3448 pasan, 2 omitidas. Las pruebas de caracterización (a) y (d) pasan contra el código de hoy (commits `49d6ef5` y `e736213`); (b) ya estaba cubierta por `sleep_repository_impl_test.dart` y (c) por `sleep_detection_test.dart`.

**Después del cambio.** `flutter test` completo: 3587 pasan, 2 omitidas (+139 pruebas).

**Pruebas existentes que cambian** (en el mismo commit que cambia la regla, `c9743d5`):
1. `sleep_repository_impl_test.dart`: "manual + auto de la MISMA noche → gana el manual" pasa a "gana Apple Health". La de la siesta (manual contra un fragmento corto) no cambia: el fragmento no pasa el filtro.
2. `health_import_service_test.dart`: "se descarta si ya existe registro manual" pasa a "se importa y el `sleep_<día>` queda intacto" (Apple Health y Samsung).
3. Las dos pruebas [CAMBIA] de caracterización del toque se reemplazaron por `sleep_notifier_spec331_test.dart`.
4. `sleep_log_mapper_test.dart:67` no cambió (P2 solo agrega casos nuevos).
Sin cambios y en verde: `sleep_cycle_membership_test`, `sleep_quality_classifier_test`, `sleep_quality_calculator_test`, `sleep_notifier_offline_test`, `sleep_notifier_spec216_test`, `sleep_weekly_computer_test`, `sleep_consolidation_test`, `todas_las_pantallas_test`.

**Las pruebas nuevas fallan sin el cambio por comportamiento.** Se mutó el código final (sin romper la compilación; 0 fallos de carga) y se corrieron los directorios afectados:

| Mutación | Pruebas que fallan |
|---|---|
| Prioridad con el manual primero (vuelve "manual gana") | 13 |
| Importación vuelve a descartar si existe `sleep_<día>` | 2 |
| El toque guarda un manual con la hora del toque | 3 |
| El estimado sin confirmar cuenta (`countedLog` = `lastLog`) | 3 |
| Análisis y tarjeta vuelven a doble conteo | 2 |
| El pilar siempre ofrece Actualizar y Eliminar | 6 |
| Estimado de la noche en curso (sin esperar la hora de despertar) | 3 |
| El aviso sale aunque la noche ya tenga dato | 2 |
| Los toques viejos se leen como manual (P2) | 2 |
| El estimado se escribe en Firestore al recalcular | 22 |
| El evaluador lee `lastLog` (cierre del día) | 1 (la guardia de fuentes) |
| Vuelve el voseo | 1 |
| No se conserva la calidad del aviso | 5 |

Unión: 52 pruebas distintas fallan con al menos una mutación.

**Reservas.**
- CA-10: no hay una prueba con `StreakNotifier` completo (su arnés pide simular seis notifiers con Firestore). Se prueba `countedLog` con el notifier real, las funciones que usan la racha y el cierre del día, y una guardia que fija qué archivo lee `lastLog` y cuál `countedLog`. Revertir el cableado del evaluador o de la racha solo lo detecta la guardia.
- CA-7: la SPEC decía "como hoy", pero el código de hoy no ocultaba el aviso cuando la noche ya tenía dato (solo evitaba guardar). Se implementó lo que pide el criterio.
- CA-2 con toque posterior a Apple Health: si la persona elige calidad y la noche ya trae Apple Health sin calidad, se guarda un estimado confirmado que solo lleva esa calidad (nunca pisa un documento existente), para que la lectura se la pase al dato del reloj.
- Pruebas de widget con Ahem: las filas anteriores a esta SPEC (horas del pilar, "Meta", hoja de registro) desbordan a texto grande; la prueba comprueba la geometría del texto nuevo, no esas filas (deuda anterior a esta SPEC, reportada en la entrega).
- Falta, y no se puede hacer aquí: prueba manual en TestFlight (Protocolo, punto 6), `ciencia-coherencia` sobre CA-13 a CA-15 y el efecto del estimado en el IMR, y `qa-auditor` sobre los commits.
- **`c9743d5` mezcla varias piezas** (repositorio, importación sin "manual gana", toque, notifier y mapper de P2) en un solo commit, contra la regla "un commit, una intención". Quedó así porque las pruebas de caracterización (a) y (b) debían cambiar en el mismo commit que la regla. No se reescribe el historial; se anota para la revisión.

## Ronda de correcciones (5-dic-2026)
Tras `ciencia-coherencia` (INCOHERENTE) y `qa-auditor` (APROBADO con sugerencias) sobre `332d773..3f82ea3`. Cada punto empezó con una prueba que fallaba por comportamiento.

| Punto | Commit | Qué se corrigió | Prueba que demostró rojo |
|---|---|---|---|
| 1 (bloqueante) | `c623802` | El estimado sin confirmar usa la última comida real (la del ayuno), igual que el toque al confirmar. Antes suponía 4 h entre cena y sueño y daba calidad máxima; al confirmar el IMR bajaba. | `sleep_notifier_spec331_ronda2_test.dart`: con cena a las 21:30 la brecha era 4 h en vez de 30 min, y la calidad del estimado (1,0) superaba a la del confirmado (0,74). |
| 9 | `c623802` | Prueba de que `_guardarCalidadDelToque` nunca pisa un documento existente. Defensa alcanzable (manual escondido bajo Apple Health con el mismo id), se conserva. | La misma prueba falla si se quita `if (existente != null) return;`. |
| 6 | `aa37827` | `suenoVigente` decide por solapamiento de ventanas: un dato guardado que se cruza con el estimado siempre le gana. Con Apple Health 19:30 a 3:30 y perfil 22:00 a 6:00 las claves de noche difieren (punto medio) y ganaba el estimado. Sin solape, vale la comparación por clave de noche. Se eligió solapamiento sobre "día de `wokeUp`" porque no depende de la zona horaria ni del corte del día. | `sleep_night_priority_test.dart` (desfase exacto, manual cruzado y caso sin solape) y una prueba del notifier. Con el código anterior fallan las dos primeras. |
| 7 | `64ce781` | La tarjeta semanal lee el triple de documentos (21) y conserva las 7 noches más recientes ya resueltas. | `last_week_sleep_logs_provider_spec331_test.dart`: 10 noches con 2 documentos cada una daban 4 noches, no 7. |
| 8 | `3286c0f`, `81addb7` | Prueba de widget de que el anillo de Sueño no se marca cumplido con el estimado sin confirmar (el anillo salió a `SleepPillarRing`, sin cambio de comportamiento, porque la fila completa necesita seis notifiers con Firestore). | `sleep_pillar_ring_spec331_test.dart` falla si se quita `!sleepEstimateUnconfirmed`. |
| 3 | `9b9c087` | La meta de sueño de "Mis objetivos" lee `countedLog` y no avanza con el estimado sin confirmar. La prueba es de `goalSleepHoursProvider`, no del widget completo (que necesita racha, ejercicio e hidratación con Firestore). | `goal_sleep_hours_spec331_test.dart`: marcaba 8 h en vez de 0. |
| 2, 4, 5 | `c607c54` | Estimado sin confirmar: rótulo "Horas estimadas" (14 pt, opaco, no gris) en lugar de "Dormiste"; sin barra, sin "completado", sin ✓ ni mensaje de sueño reparador. El chip "Entrada manual" no se muestra cuando el dato es el estimado. El mensaje de la hormona de crecimiento cita el sueño profundo (N3), como `SleepStageScience.deep` y `SleepStagesView`, no el REM. | `sleep_pillar_card_spec331_test.dart`: 7 pruebas nuevas fallaban antes del cambio. |

**Decisión (b), pendiente de confirmar por Carlos (commit aparte, el último, fácil de revertir).** La calidad de sueño de un estimado sin confirmar se topa en 0,7 para el IMR (`kTopeCalidadEstimadoSinConfirmar`, aplicada en `MetabolicStateBuilder`). Es el mismo valor que usa el sitio cuando no hay dato de sueño: `Web_Site/metamorfosis-web/src/lib/imr/engine.ts:242`, `sleepQuality: input.sleepQuality ?? 0.7` (verificado). Así un horario declarado nunca suma más que una noche medida. **(b) por defecto, pendiente de confirmar por Carlos.** Alternativa (a): sin tope, como antes de este commit; se vuelve a ella revirtiendo el último commit. Con el tope, un estimado sin confirmar de 8 h con cena a 4 h baja de 1,0 a 0,7 de calidad de sueño; un estimado confirmado, Apple Health y el manual no cambian. Archivos: `sleep_quality_calculator.dart` (constante), `metabolic_state_builder.dart` (tope) y `metabolic_state_provider.dart` (pasa la marca). Prueba: `test/core/engine/metabolic_state_builder_sueno_spec331_test.dart` (falla sin el tope: 1,0 en vez de 0,7). Corre `ciencia-coherencia` sobre este efecto en el IMR.

**Deuda registrada, fuera de alcance de esta SPEC (no se toca aquí):**
- El aviso "¿Ya despertaste?": letra pequeña, dice "Elena detecta actividad matutina" y envía la calidad a Analytics (H2 de arriba).
- "Meta: 7-9 horas" a 12 pt en blanco al 70 %, y "Nuevo día metabólico. El de anoche ya cerró." a 12,5 pt (anteriores a esta SPEC).
- `analysis_series_providers.dart` calcula la duración sin descontar los minutos despierto (H1).
- La frase "edítala en la app Salud" se valida en TestFlight.
- Los textos de `benefitChip` y `completionLabel` (12,5 y 11 pt) siguen por debajo de 14 pt en el estado con dato; son anteriores a esta SPEC.
- Análisis lee hasta 2000 documentos; con dos por noche cubre unos 1000 días (unos 2,7 años), no los ~5 años de SPEC-168.4.7.

## Ronda 3 de correcciones (7-dic-2026)
Tras la segunda revisión de `ciencia-coherencia` (2 bloqueantes y 6 ajustes). Cada arreglo empezó con una prueba que fallaba por comportamiento y el árbol quedó en verde en cada commit. Ninguno depende del tope 0,7 (`eb70a28`): revertirlo deja el árbol en verde (ver más abajo).

| Punto | Commit | Qué se corrigió | Prueba que demostró rojo |
|---|---|---|---|
| 1 (bloqueante) | `a6ea257`, `f8453c5` | La última comida solo es real mientras el ayuno está activo. Al romper el ayuno, `fastingProvider.startTime` pasa a ser la hora de la ruptura (después de dormir) y el estimado, el toque y el manual volvían a suponer 4 h con calidad máxima. Ahora los tres leen la MISMA regla que Apple Health (`ultimaComidaAntesDeDormir`: el inicio de ayuno más reciente anterior a dormir, de los ciclos; el ayuno activo cuenta mientras sigue activo). La importación de Apple Health usa esa misma función. | `sleep_notifier_spec331_ronda3_test.dart`: con perfiles de 8 h, 6,5 h y 5 h y ruptura a las 12:00 o en la mañana, la última comida salía 4 h antes de dormir y no la cena, y la calidad difería de la importación real de Apple Health. 20 de 21 pruebas fallaban contra el código anterior (`a6ea257`); la que pasaba es la del ayuno activo, que ya funcionaba. |
| 2 (bloqueante) | `fe70739` | El texto de la hormona de crecimiento no tenía fuente: Tasali 2008 (`scientific_source.dart`) solo respalda la sensibilidad a la insulina. Se quitó "hormona de crecimiento", "repara músculo" y "reduce inflamación". No se añadió una fuente nueva (no se pudo verificar un PMID aquí). El texto queda con lo respaldado: 7 horas o más (AASM, Watson 2015) y el sueño profundo protege la sensibilidad a la insulina (Tasali 2008). | `sleep_pillar_card_spec331_test.dart`: los dos textos contenían las frases sin fuente. |
| 3 | `fe70739` | Con estimado sin confirmar, "Acostado" pasa a "Hora de dormir" (como "Despertar"). Pruebas que protegen los dos rótulos en los dos estados. | La mutación "Acostado" fijo y las dos de "Despertar"/"Despertaste" ahora fallan (1, 2 y 1 pruebas). |
| 6 | `fe70739` | El texto del sueño de `benefitChip` pasa a 14 pt (parámetro `fontSize` opcional, por defecto 12,5 como antes: los otros 4 usos no cambian). | Con el tamaño fijo en 12,5 fallan 2 pruebas. |
| 4 | `76adeee` | El aviso "Dormiste poco" (`sleep_insufficient`) no se genera con un estimado sin confirmar. La marca viaja por `OrchestratorEngine.calculate(sleepEstimateUnconfirmed:)` y no por `MetabolicState`, para no depender del tope (`eb70a28`). | `orchestrator_sueno_spec331_test.dart`: el aviso salía con el estimado sin confirmar (motor y provider). |
| 5 | `1c989e5` | El anillo de Sueño y "Tu avance de hoy" (Objetivos) no muestran avance lleno ni 100 % con el estimado sin confirmar: el anillo queda vacío y sin porcentaje; la fila de Objetivos dice "8.0h estimadas con tu horario" (14 pt, opaco) sin barra ni porcentaje. | `sleep_pillar_ring_spec331_test.dart` y `todays_progress_sleep_spec331_test.dart` (mostraba "8.0h de 8.0h sugeridas" con barra llena). |
| 7 | `d44579c` | Ventanas que solo se tocan (se durmió de una == despertó de la otra): NO se cruzan; decide la clave de noche y, con empate, gana lo guardado. Un minuto de cruce sí es la misma noche. | Caracterización: ya se comportaba así. Con el cruce no estricto (`!isAfter`) falla 1 prueba. |

**Consumidores del sueño del ciclo, antes de cerrar el alcance del punto 5.**
- Muestran avance y ya tratan el estimado sin confirmar como estimado: pilar (`sleep_pillar_card.dart`), anillo (`sleep_pillar_ring.dart`), "Tu avance de hoy" (`todays_progress_section.dart`), meta de "Mis objetivos" (`goalSleepHoursProvider`, `countedLog`).
- Solo cuentan lo confirmado (`countedLog`): racha, puntaje del día, cierre del día, aviso interactivo del coaching.
- Lo reciben con el tope de calidad 0,7 (`eb70a28`): IMR.
- Lo reciben sin cambio, a propósito: glucosa en ayunas (`glucose_providers.dart`, minutos desde la hora de despertar del perfil; ver L15).
- `shared/providers/sleep_provider.dart` (`sleepDurationProvider` y derivados) no tiene consumidores en `lib/`.
- Siguen reaccionando al estimado sin confirmar (no se tocan aquí; deuda): las reglas del orquestador que leen `sleepQuality` (ejercicio seguro en autofagia con calidad menor de 0,4, tipo de ejercicio recomendado, y la violación "Recovery bajo: calidad sueño X %").

**Supuestos y decisiones que quedan anotados.**
- El factor 3 de `last_week_sleep_logs_provider.dart:35` (lee el triple de documentos que noches muestra) es un **supuesto**: como mucho 3 documentos por noche. No está medido. La importación guarda cada sesión de Apple Health con su propio id (`hk_sleep_*`, ver SPEC-245), así que una noche con varias sesiones puede superar 3 documentos y la tarjeta mostraría menos de 7 noches. Hay que medirlo con datos de prueba de un Watch real en TestFlight.
- La última comida sin ningún inicio de ayuno conocido se supone **3 h antes de dormir** en los tres caminos (antes 4 h en estimado, toque y manual; 3 h solo en Apple Health). Es la regla de Apple Health aplicada a todos.
- Con el ayuno roto, la comida de la noche se toma del ciclo (`startedAt` del ciclo abierto y de los últimos 14 cerrados); `fastingProvider.startTime` solo cuenta mientras el ayuno está activo.

**Deuda registrada en esta ronda (fuera de alcance, no se toca):**
- `SleepStageScience.deep` (`sleep_stage_science.dart`) sigue diciendo que el sueño profundo "concentra la hormona de crecimiento" y cita a Tasali 2008, que no respalda esa frase (SPEC-304). La tarjeta del pilar ya no la repite; falta corregir o respaldar ese texto.
- El chip del estado de espera del pilar ("En el profundo repara músculo…", `sleep_pillar_card.dart`, de 2026-06-11) tiene la misma afirmación sin fuente y 12,5 pt.
- Las demás reglas del orquestador que reaccionan a la calidad del estimado (arriba).
- Las filas de "Tu avance de hoy" (11,5 pt, blanco al 70 %) y su cabecera desbordan a texto muy grande en pruebas con Ahem; solo el texto nuevo del estimado está a 14 pt.
- "Meta: 7-9 horas" (`sleep_pillar_card.dart`): 12 pt, blanco al 70 % (incumple CA-13) y sin fuente para el rango 7-9. Según `ciencia-coherencia`, solo Watson 2015 (AASM) respalda "7 horas o más". Va en la SPEC de deuda.
- El texto del estado de espera ("En el profundo repara músculo…") debe ir PRIMERO en esa SPEC de deuda: es la afirmación sin fuente más visible (ver arriba).

## Ronda 4 de correcciones (7-dic-2026)
`qa-auditor` rechazó la ronda 3 por un bloqueante de pruebas; el código se considera correcto (`ciencia-coherencia` lo dio por COHERENTE). Esta ronda solo agrega pruebas y esta nota: no cambia ninguna línea de `lib/`.

| Punto | Prueba | Mutación que atrapa |
|---|---|---|
| 1 (bloqueante) | `test/features/sleep/application/inicios_de_ayuno_provider_test.dart`: el provider REAL con `ProviderContainer`, sobrescribiendo `currentMetabolicCycleProvider` y `last14ClosedCyclesProvider`. Casos: solo abierto, solo cerrados, ambos (el abierto primero) y ninguno. Mismo resultado que el cargador de la importación (`health_auto_sync_controller.dart`). | Quitar el ciclo abierto: fallan 2 pruebas. Quitar los cerrados: fallan 2. |
| 2 | `sleep_notifier_spec331_ronda3_test.dart`: ayuno roto a las 12:00 de ayer (dentro de las 14 h previas a dormir), sin ayuno nuevo; la última comida sigue siendo la supuesta (19:00, brecha de 3 h). | Quitar `isActive` de `_iniciosDeAyuno`: falla 1 prueba (antes sobrevivía). |
| 3 | `ultima_comida_antes_de_dormir_test.dart`: un inicio de ayuno exactamente a la hora de dormir SÍ cuenta (la regla dice "entre 14 h antes y el momento de dormirse", con ambos límites inclusivos); un minuto después no. | `isAfter(fellAsleep)` a `!isBefore(fellAsleep)` (el `<` a `<=` del informe): falla 1 prueba (antes sobrevivía). |
| 4 | Esta SPEC: "Meta: 7-9 horas" y el estado de espera, anotados en la deuda de la ronda 3. | No aplica. |
