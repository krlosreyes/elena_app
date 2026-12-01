# SPEC-323 — Aviso de 16 h sin "limpieza profunda"

Estado: APROBADA por Carlos el 1-dic-2026, con las recomendaciones de las preguntas abiertas · Prioridad: ALTA (bloqueante de ciencia-coherencia para enviar a Apple) · Versión: 1.0.1, build 94

Rama: `fix/apple-1-4-1-fuentes` (HEAD e6b7db0, `pubspec.yaml` en 1.0.1+93). Relacionadas: SPEC-169 v1.1 (origen del hito de 16 h), SPEC-241 (hitos accionables "¿Cómo te sientes?"), SPEC-305 (catálogo de fuentes, guía 1.4.1), SPEC-321 (avisos sin límite; P9 dejó este texto como hallazgo), SPEC-324 (texto legal, también en el build 94), registro del build 93 en `docs/RELEASE_CHECKLIST.md:174-193`.

## Decisiones de Carlos (1-dic)
1. **Texto aprobado** para el aviso de 16 h (ID 203):
   - Título: "⏳ 16 horas de ayuno"
   - Cuerpo: "Llegaste a 16 horas. A esta altura tu cuerpo usa más grasa como energía. ¿Cómo te sientes? Si sientes mareo o temblor, termina el ayuno."
2. **Fuentes del texto:** `mattson2017` y `cahill1966`.
3. **Sale en el build 1.0.1+94.** Excepción al congelamiento (hasta la 1.0.2 solo SPEC-314, 313 y 310): el 93 no se envía a Apple por el bloqueante de ciencia-coherencia.
4. **Queda fuera** el texto de 24 h de `fasting_status.dart` ("Reciclaje celular profundo. Tu cuerpo se repara."): SPEC propia después de la 1.0.2.

Todo lo demás de esta SPEC es propuesta. Lo que Carlos no ha dicho va en "Preguntas abiertas", cada una con su valor por defecto.

## Problema (verificado en el código de e6b7db0)

**Qué recibe la persona.** Quien activó "Ayuno de 16 horas" en Perfil › Avisos (apagado de fábrica, `notification_policy.dart:48`) recibe a las 16 h de iniciar el ayuno:
- Título: "✨ 16 horas — Limpieza profunda" (`lib/src/core/services/notification_scheduler.dart:397`)
- Cuerpo: "Tu cuerpo entró en limpieza profunda gracias a lo de hoy. ¿Cómo te sientes?" (`:398-399`)
- Botones del hito accionable (SPEC-241), en la pantalla de bloqueo.

**Por qué es bloqueante.** ciencia-coherencia (30-nov): no hay respaldo en humanos de que la autofagia ("limpieza profunda") empiece a una hora exacta, y menos a las 16 h. La propia app sitúa la autofagia a las 24 h (`FastingPhase.autophagy.startsAt`, ver `test/features/coaching/check_in_copy_coherence_test.dart:107-118`). El check-in de 16 h ya se corrigió el 27-jul por lo mismo (`notification_scheduler.dart:466-473`); este aviso quedó con la frase vieja. Desde SPEC-321 cualquiera puede activarlo sin trabas.

**Las fuentes existen en el catálogo.** `ScientificSources.mattson2017` (`lib/src/features/science/domain/scientific_source.dart:218-230`, "Cambio metabólico durante el ayuno…") y `ScientificSources.cahill1966` (`:247-258`, "El paso de glucosa a grasa como combustible durante el ayuno"). Las dos están en `ScientificSources.all` (`:700, 702`) y, por tanto, en la pantalla "Fuentes científicas", categoría Ayuno. No hay que agregar ninguna.

**Comentario técnico desactualizado.** `notification_scheduler.dart:373-377` justifica el hito de 16 h con "autofagia inicial — Ohsumi 2016". Con el texto nuevo esa justificación deja de ser cierta.

### Dónde más aparece "limpieza profunda" (búsqueda en todo el repo, sin `specs/`)

| Lugar | ¿Visible hoy? | Decisión propuesta |
|---|---|---|
| `notification_scheduler.dart:397-398`, aviso 203 | Sí, si está activo | **Entra** (es el aviso) |
| `notification_scheduler.dart:466` | No (comentario histórico del check-in) | No se toca: documenta el error de julio |
| `lib/src/core/services/live_activity_service.dart:33`, `LiveActivityPhase.autophagy.displayName` = "Limpieza profunda" (16 h o más, `:38`) | **No.** Se envía por los canales `elena/live_activity` (`:99`) y al reloj (`watch_state_sync.dart:50`), pero `ios/Runner` no registra ninguno de los dos (solo `healthkit_observer` y `background_refresh`); la llamada termina en `MissingPluginException` | **Fuera de alcance** (no es un aviso ni se ve). Ver P2 |
| `test/features/coaching/check_in_copy_coherence_test.dart:104` | Prueba | Se conserva |
| `docs/SPEC-232_CHECKINS_EMOCIONALES.md:55`, `docs/SPEC-235_LIVE_ACTIVITY_ISLA_DINAMICA.md:64` | Documentos históricos | Fuera de alcance |
| `.claude/agent-memory/ciencia-coherencia/MEMORY.md:6`, `docs/RELEASE_CHECKLIST.md:185` | Notas de proceso | Fuera de alcance |

**Relacionados sin la frase exacta (hallazgos, fuera de alcance):**
- Aviso de 24 h (ID 202, `notification_scheduler.dart:417-426`): "✨ 24 horas — Reparación profunda · La limpieza llegó a su punto más alto…". Presupone la "limpieza" de las 16 h. **Hoy no se envía:** el 202 está bloqueado por la política (SPEC-321, CA-8). Va con la SPEC de `fasting_status.dart` después de la 1.0.2.
- Aviso de 18 h (ID 201, `:406-415`): su cuerpo dice "A esta altura tu cuerpo usa más grasa como energía", la misma frase que el texto nuevo de 16 h. También bloqueado; nadie recibe los dos.

## Propósito
Que el aviso de 16 h de ayuno diga solo lo que tiene respaldo (a las 16 h el cuerpo usa más grasa como energía), sin prometer "limpieza profunda", y que le recuerde a la persona cuándo parar. Así el build 94 levanta el bloqueante de ciencia-coherencia y puede enviarse a Apple.

## Historia
- Como persona de 55+ que hace ayuno de 16 horas, quiero que el aviso me diga qué está pasando sin exagerar y qué hacer si me siento mal, para seguir o parar con tranquilidad.

## Alcance
1. Título y cuerpo del aviso 203 con el texto aprobado (decisión 1), carácter por carácter.
2. El comentario técnico de `:373-377` cita las fuentes nuevas (`mattson2017`, `cahill1966`) en lugar de Ohsumi 2016 para el hito de 16 h.
3. Prueba nueva que fija el texto del 203 y barre todos los textos de avisos contra "limpieza profunda".

## Criterios de aceptación

**CA-1. Texto del aviso.** Cuando se programan los hitos de un ayuno, el aviso con ID 203 (`NotificationIds.fasting16h`) tiene:
- título exactamente `⏳ 16 horas de ayuno`;
- cuerpo exactamente `Llegaste a 16 horas. A esta altura tu cuerpo usa más grasa como energía. ¿Cómo te sientes? Si sientes mareo o temblor, termina el ayuno.`

Una prueba lo fija carácter por carácter (incluido el emoji ⏳, U+23F3).

**CA-2. Ningún aviso dice "limpieza profunda".** Una prueba recorre todos los títulos y cuerpos de avisos que la app puede programar o mostrar y comprueba que ninguno contiene "limpieza profunda" (sin distinguir mayúsculas). Cubre al menos: hitos de ayuno (200–203), check-ins (600–603), avisos del día metabólico (310–312) y los del día circadiano (`scheduleCircadianDay`), incluidos los IDs bloqueados por la política. Extiende la idea de `check_in_copy_coherence_test.dart:93-105`, que hoy solo cubre check-ins.

**CA-3. Ningún aviso de menos de 24 h nombra la autofagia.** En la misma prueba, los hitos de 12, 16 y 18 h no contienen "autofagia" ni el vocabulario de fases que `_noAdelantaFases` deriva de `FastingPhase` para fases que empiezan después de esa hora.

**CA-4. Fuentes.** `ScientificSources.all` contiene `mattson2017` y `cahill1966`, y el comentario del hito de 16 h en `notification_scheduler.dart` nombra las dos. El texto nuevo no menciona autores, así que `test/features/science/citation_coverage_test.dart` sigue en verde sin cambios.

**CA-5. Nada más cambia en el aviso.** ID 203, hora (inicio + 16 h), sin repetición diaria, hito accionable con los mismos botones, mismo `payload` (`fastingMilestonePayload(hours: 16)`), misma política (apagado de fábrica, `allows(203)` solo si "Ayuno de 16 horas" está activo).

**CA-6. Otros textos intactos.** Los textos de los avisos 200, 201, 202, de los check-ins 600–603 y de los demás avisos quedan iguales a e6b7db0. `live_activity_service.dart` y `fasting_status.dart` no cambian.

**CA-7. Nombre de la fila en Perfil › Avisos.** La fila "Ayuno de 16 horas" (SPEC-314) no cambia y su prueba (`notification_settings_screen_test.dart:44, 196, 268`) sigue en verde sin tocarla.

## Casos borde
- **Ayuno en curso al actualizar al 94:** el aviso 203 ya quedó programado en el iPhone con el texto viejo. Solo se reprograma al iniciar un ayuno, corregir la hora de inicio o registrar uno en curso (`fasting_notifier.dart:240, 323, 417`); abrir la app no lo reprograma. Esa persona puede recibir **una vez** el texto viejo. Ver P1.
- **Hito ya pasado:** si la hora de inicio se corrige a más de 16 h atrás, el aviso no se programa (`notification_service_mobile.dart:779-784`). Sin cambio.
- **Varios ayunos el mismo día:** cada inicio cancela los hitos anteriores (`cancelFasting`, `notification_scheduler.dart:371`) y programa los nuevos. No hay duplicados. Sin cambio.
- **Ayuno terminado antes de 16 h:** el aviso no suena, como hoy.
- **Zona horaria / viaje:** la hora se calcula al programar, en hora local. Sin cambio; el texto no depende de la hora.
- **Cambio de cuenta:** la configuración de avisos es del teléfono (SPEC-321). Sin cambio.
- **Sin red:** el aviso es local. Sin cambio.
- **Aviso apagado (valor de fábrica):** no se programa. La revisión de Apple, con instalación nueva, no lo ve salvo que lo active.
- **16:8 con "Tu ventana de comida abrió" activo:** los dos suenan a las 16 h (SPEC-321, P8). Sin cambio.
- **Texto largo en la pantalla de bloqueo:** el cuerpo nuevo tiene unos 140 caracteres. En el aviso contraído iOS puede cortar el final, justo donde está "Si sientes mareo o temblor, termina el ayuno", sobre todo con texto grande. Al desplegarlo se lee completo. Ver P3.
- **Usuarios existentes:** no hay datos guardados que migrar. Quien tenga el aviso activo lo sigue teniendo.

## Fuera de alcance
- `fasting_status.dart:34` ("Reciclaje celular profundo. Tu cuerpo se repara.", 24 h) y los nombres "Autofagia" / "Autofagia Activa" (`:22, 114, 129`): SPEC propia después de la 1.0.2 (decisión 4).
- Avisos 201 (18 h) y 202 (24 h, "Reparación profunda"): bloqueados por la política; van con la SPEC de 24 h.
- La etiqueta "Limpieza profunda" de la Live Activity y del reloj (`live_activity_service.dart:33`): no se ve hoy (P2).
- Mostrar las fuentes dentro del aviso o abrirlas al tocarlo. El aviso sigue llevando al Dashboard.
- Reordenar o acortar el texto aprobado.
- Cambiar los botones del hito accionable, la hora o la política del aviso.
- Documentos históricos de `docs/` que citan el texto viejo.

## Restricciones
- **Legibilidad 55+:** el aviso lo dibuja iOS y respeta el tamaño de texto del sistema. El texto es corto, en segunda persona, sin voseo ni términos clínicos.
- **Coherencia con el sitio:** no cambia ningún cálculo de salud (IMR, % de grasa, día metabólico). El sitio no envía este aviso.
- **Coherencia dentro de la app:** a las 16 h el motor dice `transition` (12–18 h); el texto habla de usar más grasa, que es coherente con esa fase y con la frase ya aprobada del aviso de 18 h. La indicación "mareo o temblor" coincide con las señales de alarma que la app ya usa (`hoy_cards.dart:41`, `fasting_consciousness_card.dart:461`).
- **Guía 1.4.1 y datos de salud:** el texto no nombra autores; sus fuentes están en el catálogo (CA-4). No se registra nada nuevo en registros, Analytics ni Crashlytics.
- **Revisión:** ciencia-coherencia revisa el texto implementado antes del build 94 y su veredicto queda en el registro del build.
- **Congelamiento:** excepción de Carlos (decisión 3). En `lib/` solo cambia `notification_scheduler.dart` (texto del 203 y su comentario).

## Pruebas requeridas
1. **Nueva:** texto exacto del 203 (CA-1).
2. **Nueva:** barrido de textos de avisos contra "limpieza profunda" y fases adelantadas (CA-2, CA-3). Debe fallar hoy por el 203; anotarlo en el registro de verificación.
3. **Nueva o ampliada:** fuentes en el catálogo (CA-4).
4. **Sin cambios, en verde:** `check_in_copy_coherence_test.dart`, `citation_coverage_test.dart`, `notification_scheduler_smart_test.dart`, `notification_policy_test.dart`, `notification_settings_screen_test.dart`, `no_voseo_test.dart` y la prueba de SPEC-316.

## Protocolo de no regresión
1. Antes de tocar `lib/`: `flutter test` completo en verde y número de pruebas anotado.
2. Comprobar que las pruebas 1 y 2 fallan hoy por el texto del 203.
3. Después del cambio: las pruebas del punto 4 en verde sin modificarlas.
4. `git diff --stat e6b7db0 -- lib` muestra solo `notification_scheduler.dart` (o también el archivo nuevo de textos si se elige esa opción del plan).
5. ciencia-coherencia sobre el commit de código; qa-auditor sobre los commits de la SPEC.
6. TestFlight (Carlos): activar "Ayuno de 16 horas", iniciar un ayuno con la hora de inicio corregida a 15 h 58 min atrás y esperar el aviso; leerlo contraído y desplegado, con texto normal y grande; tocar un botón del hito.
7. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.

## Publicación
- Build 1.0.1+94, en `fix/apple-1-4-1-fuentes`, junto con SPEC-324. El 93 se queda en TestFlight y no se envía (`docs/RELEASE_CHECKLIST.md:191`).
- Puerta de calidad completa de `docs/RELEASE_CHECKLIST.md` para el 94, con ciencia-coherencia ☑.
- Llega a la 1.0.2 por merge (no rebase) en `spec-310-coherencia-grasa` y `spec-313-primer-ayuno`. En los dos worktrees `notification_scheduler.dart:397-398` es idéntico a esta rama (búsqueda de solo lectura); no se esperan conflictos.

## Preguntas abiertas (cada una con respuesta por defecto)

**Respondidas el 1-dic-2026: Carlos aprueba todas con la respuesta por defecto.**
- **P1. ¿Se reprograma el aviso de quien esté en ayuno al actualizar?** → Por defecto: **no**. El riesgo es un solo aviso con el texto viejo por persona, solo si tenía el aviso activo (apagado de fábrica) y estaba en ayuno al actualizar. Reprogramar al abrir la app tocaría el arranque del ayuno en un hotfix.
- **P2. ¿La etiqueta "Limpieza profunda" de la Live Activity y del reloj entra aquí?** → Por defecto: **no**. Hoy no se ve en ningún dispositivo (no existe el lado nativo). Se agrega a la SPEC de 24 h posterior a la 1.0.2, para que no aparezca el día que se construya la Live Activity.
- **P3. Si en TestFlight el aviso contraído corta "Si sientes mareo o temblor, termina el ayuno", ¿se reordena el texto?** → Por defecto: **no se cambia sin una nueva aprobación de Carlos**. Se anota en el registro del build y Carlos decide si el 94 sale así.

---

## Plan técnico (orientativo, no es requisito)

**Texto.** Dos opciones; las dos cumplen los criterios:
- (a) Cambiar solo las dos cadenas en `notification_scheduler.dart:397-399` y probar con una prueba que lea el código fuente, como `no_voseo_test.dart` y `citation_coverage_test.dart`.
- (b) Sacar los textos de los hitos a constantes puras (p. ej. un mapa por hora) que el programador usa y la prueba importa. Más limpio para CA-1, pero toca más líneas.
- Recomendado: (a) para el hotfix. `NotificationService` es estático y no tiene costura de prueba; crearla ahora agranda el cambio. La alternativa (b) se descarta por tamaño, no por diseño.

**Barrido (CA-2, CA-3).** Prueba que lee los literales de texto de `notification_scheduler.dart` y `metabolic_day_reminders.dart` (y de `predictive_trigger_engine.dart` para los check-ins), sin incluir comentarios. Así `:466` (comentario) no hace fallar la prueba. Mismo enfoque de lectura de código que las pruebas citadas.

**Comentario `:373-377`.** Reemplazar la referencia a Ohsumi 2016 para el hito de 16 h por `ScientificSources.mattson2017` y `ScientificSources.cahill1966`, con la fecha y el motivo (ciencia-coherencia, 30-nov).

**Orden de commits** (en `fix/apple-1-4-1-fuentes`; cada uno con `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde):
1. `SPEC-323: SPEC aprobada`. Solo este documento.
2. `SPEC-323: el aviso de 16 h ya no habla de limpieza profunda`. Pruebas (comprobadas en rojo antes) y cambio de texto.
3. `SPEC-323: registro de verificación`.
4. ciencia-coherencia y qa-auditor; correcciones en commits `SPEC-323: …`.

**Comandos para Carlos al terminar** (regla 6 de `CLAUDE.md`), propuesta:
```bash
cd ~/Proyectos/ElenaApp/elena_app
git checkout fix/apple-1-4-1-fuentes
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test test/features/coaching/check_in_copy_coherence_test.dart test/features/science/
flutter test test/router/todas_las_pantallas_test.dart
flutter test
# Build 94 (con SPEC-324 terminada y docs/RELEASE_CHECKLIST.md completo):
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```
