# SPEC-321 — Avisos sin límite de 3 al día

Estado: APROBADA (29-nov-2026) por Carlos · Prioridad: ALTA (pedido de Carlos para la 1.0.1) · Versión: 1.0.1 (P1)

Rama: `fix/apple-1-4-1-fuentes` (HEAD 7da6e0a, `pubspec.yaml` en 1.0.1+92; hay un cambio sin commit en `test/router/todas_las_pantallas_test.dart`, de SPEC-316). Número 317 reservado para otra SPEC; esta usa el 321. Relacionadas: SPEC-314 (Perfil › Avisos, que dejó visibles el límite y el mensaje), SPEC-316 (prueba de todas las pantallas, obligatoria desde el build 93), SPEC-313 (aviso `primerAyuno`, ID 320, rama `spec-313-primer-ayuno`), SPEC-309 (legibilidad 55+), commit 43c0379 (origen del tope, 30-oct).

## Decisiones de Carlos (29-nov), tras recorrer el build 1.0.1+92 en TestFlight
1. "El usuario debe poder activar los avisos como quiera sin límite de 3."
2. "Al intentar activar teniendo ese límite se queda una ventana pequeña en la parte inferior que es molesta que dice el límite." Ese mensaje debe dejar de aparecer.
3. "Lo quiero en esta versión." Es una excepción explícita al congelamiento, que hasta la 1.0.2 solo permite SPEC-314, 313 y 310.

Todo lo demás de esta SPEC es propuesta y queda sujeto a su aprobación. Lo que Carlos no ha dicho va en "Preguntas abiertas", cada pregunta con su valor por defecto.

## Problema (verificado en el código de 7da6e0a)

**Qué ve la persona.**
- Perfil › AJUSTES › "Avisos · Máx. 3 al día" (`lib/src/features/auth/presentation/profile_screen.dart:144-149`).
- La pantalla dice "Elige qué avisos quieres recibir; nunca más de 3 al día" (`notification_settings_screen.dart:190-198`).
- Con los 3 avisos de fábrica activos, al encender cualquier otro, el interruptor no se mueve y aparece abajo el mensaje "Tu límite es de 3 avisos al día. Apaga otro primero." (`_toggle`, `:137-153`; mensaje en `:139-146`). Es la "ventana pequeña" de la decisión 2.
- Al final hay una fila "Límite diario de avisos · Evita la sobrecarga" con un selector de 1 a 3 (`_maxRow`, `:237-262`). Al bajarlo se apagan solos los avisos de menor prioridad (`_setMax`, `:155-162`).

**Dónde vive el tope.**
- `kHardMaxPerDay = 3` (`lib/src/core/services/notification_policy.dart:53`).
- `effectiveKinds` recorta los tipos activos al menor entre el límite elegido y el tope, en el orden de `priority` (`:80-90, 132-138`).
- `load()` y `save()` fuerzan el límite guardado entre 1 y 3 (`:178-180, 191`).
- Esa política es el único filtro de todo aviso: `showImmediate` (`notification_service_mobile.dart:724`) y `scheduleAt` (`:767-771`) consultan `allows(id)`, y `purgeDisallowed` cancela en el iPhone lo no permitido (`:827-840`).

**Por qué nació el tope.** Antes del 30-oct la app mandaba entre 30 y 40 avisos al día (unos 20 de agua) y la gente desinstalaba (`notification_policy.dart:1-19`, commit 43c0379). Lo que realmente cortó eso fue reducir todo a **8 tipos, uno por tipo**, y bloquear cualquier otro ID (`:17-19, 98-110`). El tope de 3 se agregó encima de eso. Esta SPEC quita el tope y conserva la reducción a 8 tipos.

**Estado de las personas hoy.** La pantalla estuvo rota de los builds 76 a 91 (SPEC-314), así que casi nadie pudo cambiar sus avisos. En los teléfonos solo puede haber:
- los 3 del día metabólico de fábrica (instalación nueva o migración v1→v2, `:161-169`), o
- lo que alguien dejó en el build 92: como máximo 3 tipos y nunca más tipos activos que su límite, porque `_toggle` y `_setMax` no permiten otra cosa.

En los dos casos, lo que se envía hoy es exactamente lo que está activo. Ignorar el límite guardado no le cambia los avisos a nadie (ver CA-9).

## Propósito
Que cada persona active en Perfil › Avisos los avisos que quiera, sin tope y sin mensajes que la frenen, y que nadie reciba más avisos que hoy sin haberlos pedido. Se mantiene la protección que de verdad evitó los 30–40 avisos diarios: solo existen 8 tipos de aviso y cualquier otro queda bloqueado.

## Historia
- Como persona que usa Elena, quiero encender los avisos que me sirven sin tener que apagar otros, para recibir lo que yo elegí.

## Alcance (propuesta)
1. **Sin tope.** Se pueden tener activos de 0 a 8 tipos. Cada tipo activo se envía.
2. **Sin mensaje de límite.** Encender un interruptor siempre lo enciende. No aparece ningún mensaje abajo.
3. **Sin selector de límite diario.** Desaparece la fila "Límite diario de avisos" y su grupo.
4. **Textos que hoy hablan del límite**, en la pantalla y en la fila de Perfil (ver "Textos propuestos").
5. **De fábrica, igual que hoy:** activos solo los 3 del día metabólico (`cicloVentana`, `cicloCierre`, `cicloRescate`). Nadie recibe más avisos sin pedirlos.
6. **Se conserva el filtro de IDs permitidos:** solo los IDs de los 8 tipos activos pasan. Hitos de 12/18/24 h, check-ins, rutina de sueño, muro de pago, agua cada 45 min, etc. siguen bloqueados.
7. **Usuarios existentes:** el límite guardado se ignora. Los tipos que cada persona tenga activos se respetan tal cual.
8. Pruebas actualizadas y nuevas (ver "Pruebas requeridas").

## Textos propuestos
Español neutro, sin voseo, cercano y no clínico.

| Dónde | Hoy | Propuesta |
|---|---|---|
| Introducción de la pantalla (`notification_settings_screen.dart:190-198`) | "Elena te avisa solo lo importante. Elige qué avisos quieres recibir; nunca más de 3 al día." | "Elena te avisa solo lo importante. Activa los avisos que quieras recibir." (P5) |
| Fila de Perfil (`profile_screen.dart:147`) | "Avisos" · "Máx. 3 al día" | "Avisos", sin valor a la derecha (P7) |
| Mensaje al encender (`:139-146`) | "Tu límite es de N avisos al día. Apaga otro primero." | Se elimina, sin reemplazo |
| Fila "Límite diario de avisos" (`:237-262`) | "Límite diario de avisos" · "Evita la sobrecarga" · "N por día" | Se elimina |

Los títulos y subtítulos de las 8 filas (SPEC-314) no cambian. El texto de los avisos que llegan al iPhone no cambia.

## Criterios de aceptación

**CA-1. Encender un cuarto aviso.** Con los valores de fábrica, al encender "Resumen de la mañana":
- El interruptor queda encendido.
- Se llama una sola vez a `applyPolicy` con `{cicloVentana, cicloCierre, cicloRescate, manana}`.
- `NotificationPolicy.allows(108)` es verdadero, y 310, 311 y 312 siguen permitidos.
- No hay ningún `SnackBar` en pantalla y ningún texto que contenga "límite".

**CA-2. Los 8 activos.** Desde los valores de fábrica, al encender una por una las 5 filas apagadas:
- Las 8 filas quedan encendidas.
- Hay 5 llamadas a `applyPolicy`, una por toque; la última con los 8 tipos.
- `allows` es verdadero para 310, 311, 312, 108, 102, 611, 203 y 400.

**CA-3. Todos apagados.** Al apagar las 8 filas, la pantalla sigue abierta sin error, las 8 quedan apagadas y `allows` es falso para los 8 IDs. Al volver a abrir la pantalla, siguen las 8 apagadas.

**CA-4. Sin selector de límite.** La pantalla no muestra "Límite diario de avisos", "Evita la sobrecarga", ningún texto "N por día" ni ningún `DropdownButton`.

**CA-5. Texto de introducción.** La pantalla muestra el texto de introducción aprobado (P5), carácter por carácter.

**CA-6. Fila de Perfil.** La fila "Avisos" de Perfil no muestra "Máx." ni ningún número de avisos (P7). Sigue abriendo `/profile/notificaciones`.

**CA-7. Instalación nueva.** Con SharedPreferences vacío, los activos son solo los 3 del día metabólico, en el orden actual de las filas (SPEC-314, CA-1), y los IDs permitidos son exactamente `{310, 311, 312}`.

**CA-8. El filtro de IDs se conserva.** Con los 8 tipos activos:
- Los IDs permitidos son exactamente `{310, 311, 312, 108, 102, 611, 203, 400}`.
- Siguen bloqueados, entre otros: 100, 101, 103, 104, 105, 107, 109, 200, 201, 202, 300, 301, 401 a 450, 500, 501, 600 a 603 y 610.
- `purgeTargets` de ese conjunto incluye todos esos IDs bloqueados y no incluye los 8 permitidos ni el 700.

**CA-9. Usuarios existentes.** El límite guardado (`notificationPolicy.maxPerDay`) no cambia qué se envía:

| Preferencias guardadas | Activos al cargar | IDs permitidos |
|---|---|---|
| v2, `{cicloCierre}`, límite 1 (alguien que bajó a 1 en el build 92) | `{cicloCierre}` | `{311}` |
| v2, los 3 del ciclo, límite 3 | los 3 del ciclo | `{310, 311, 312}` |
| v2, `{manana, agua}`, límite 2 | `{manana, agua}` | `{108, 400}` |
| v2, los 8 tipos, límite 3 (no se puede crear desde la app; ver "Casos borde") | los 8 | los 8 IDs |
| v2, sin clave de límite, o con 0 o 99 | los guardados | los de los guardados |
| v1 (antes del build 74) | los 3 del ciclo (migración actual, sin cambio) | `{310, 311, 312}` |

Además, en la primera fila, al encender después "Tu ventana de comida abrió", "Tu día de ayer sigue abierto" y "Resumen de la mañana", los cuatro quedan encendidos sin ningún mensaje.

**CA-10. Nada más cambia.** Los 8 tipos, sus IDs, `priority` (orden de las filas), `defaultEnabled`, la migración v1→v2, `purgeTargets`, el programador de avisos, las horas y el texto de los avisos que llegan al iPhone quedan como en 7da6e0a.

**CA-11. Texto grande.** Con el tamaño de texto del sistema al doble (escalador 2,0), la pantalla completa (introducción y 8 filas) se ve sin desbordes ni cortes.

**CA-12. Las pantallas siguen abriendo.** La prueba de SPEC-316 pasa en `/profile` y `/profile/notificaciones` con perfil vacío y completo.

**CA-13. Ningún texto visible habla de un límite de avisos.** Una búsqueda en `lib/` de "Máx.", "límite" y "por día" no encuentra ningún texto visible relacionado con avisos.

## Casos borde
- **Varios ciclos el mismo día:** los avisos del día metabólico y el de 16 h se programan por ayuno. Con dos ayunos el mismo día, pueden sonar otra vez con el segundo. Pasa hoy y no cambia. Lo que cambia es que ahora una persona puede tener los 8 activos a la vez.
- **16:8 con "Ayuno de 16 horas" y "Tu ventana de comida abrió" activos:** los dos suenan a las 16 h. Antes, con el tope, había que apagar otro para tener los dos. Ahora se pueden tener juntos sin aviso previo (P8).
- **Estado no alcanzable con los 8 activos y límite 3** (SPEC-314, CA-2): hoy solo se envían 3. Con esta SPEC se envían los 8, porque se respetan los tipos guardados. Solo existe si alguien escribió las preferencias a mano o con un build interno. Se acepta.
- **Volver a un build anterior** (TestFlight 92 o App Store) con más de 3 tipos activos: el build viejo lee los tipos guardados y el límite guardado, y recorta a 3 por prioridad. Nadie queda sin avisos. Por eso la clave del límite no se borra (P10).
- **Cambio de cuenta:** la configuración es del teléfono, no de la cuenta (SharedPreferences y estado estático de `NotificationPolicy`). La cuenta B ve lo que dejó la A. Sin cambio (fuera de alcance).
- **Sin red:** la pantalla y los avisos son locales. Funciona igual en modo avión.
- **Zona horaria:** los avisos se programan en hora local, como hoy. Sin cambio.
- **Sin permiso de notificaciones del iPhone:** los interruptores se guardan igual y no suena nada, como hoy. Sin cambio.
- **Protocolo "Ninguno":** los 3 del ciclo no suenan aunque estén activos (SPEC-314, P5). Sin cambio.
- **Toques rápidos seguidos:** cada toque llama a `applyPolicy`, que guarda y reprograma. El programador cancela 310–312 antes de programar (`notification_scheduler.dart:314`), así que no se duplican. Sin cambio.
- **`primerAyuno` (SPEC-313, ID 320):** sigue fuera de `priority`, sin fila y siempre permitido. Ver "Publicación" y P4.

## Fuera de alcance
- Agregar tipos de aviso nuevos o volver a habilitar IDs bloqueados.
- Cambiar textos, horas o frecuencia de los avisos que llegan al iPhone, incluido el texto del aviso de 16 h (P9).
- Cambiar el orden de las filas, agruparlas o explicar el día metabólico en la pantalla.
- Avisar o advertir cuando alguien activa muchos avisos (P11).
- Unir "Ayuno de 16 horas" y "Tu ventana de comida abrió" cuando coinciden (P8).
- Configuración de avisos por cuenta.
- Medir en Analytics cuántos tipos activa la gente (P13).
- El estilo de los subtítulos de las filas (12 pt, opacidad 0,7). Ya cumple el piso de SPEC-309 (SPEC-314, "Fuera de alcance") y esta SPEC no toca esas líneas.
- Que el nombre de la fila en Perfil ("Avisos") y el título de la pantalla ("Notificaciones") coincidan.

## Restricciones
- **Legibilidad 55+:**
  - El texto de introducción se reescribe, así que su línea debe cumplir la regla 4 de `CLAUDE.md` ("nada de texto gris pequeño"). Hoy es de 13 pt con opacidad 0,65 (`:193-197`). Propuesta en P6.
  - La pantalla respeta el tamaño de texto del sistema (CA-11).
  - VoiceOver lee cada fila con su título, su subtítulo y el estado del interruptor, como hoy. Al quitar el mensaje de límite, VoiceOver ya no anuncia un mensaje que no cambia nada.
- **Coherencia con el sitio:** el sitio no tiene esta pantalla ni lee la configuración de avisos, que vive solo en el teléfono. No cambia ningún cálculo de salud (IMR, % de grasa, día metabólico). No hay campos nuevos en Firestore.
- **Datos de salud:** no se registra nada nuevo en registros, Analytics ni Crashlytics. El registro no fatal de SPEC-314 (fila sin texto) se mantiene igual.
- **Guía 1.4.1:** los textos nuevos no afirman nada de salud y no necesitan fuente en `ScientificSources`.
- **Congelamiento:** excepción pedida por Carlos (decisión 3). El cambio se limita a la política de avisos, la pantalla, la fila de Perfil y sus pruebas.
- **Dispositivo:** iPhone. Verificación en TestFlight por Carlos.

## Pruebas requeridas
Se cambian pruebas existentes, porque fijan el tope que esta SPEC quita. Cada cambio se lista para que se revise uno por uno:

`test/core/services/notification_policy_test.dart`:
1. "nunca más de 3, aunque se activen los 5 tipos" (`:19-27`): se reemplaza por "con los 8 activos, se permiten los 8 IDs" (CA-8).
2. "respeta un límite menor elegido por el usuario" (`:29-35`): se elimina. La reemplaza la prueba 6.
3. "guarda y carga la configuración, recortando el límite a 3" (`:84-102`): se deja como "guarda y carga los tipos activos", sin el límite.
4. Nueva: bloqueo de IDs con los 8 activos y purga (CA-8).
5. Nueva: instalación nueva, solo los 3 del ciclo (CA-7).
6. Nueva: las 6 filas de la tabla de CA-9.
7. Sin cambio: valores de fábrica (`:11-17`), agua (`:37-46`), bloqueos con valores de fábrica (`:48-60`), purga (`:62-71`), migración v1 (`:73-82`).

`test/features/auth/presentation/notification_settings_screen_test.dart`:
8. CA-1 de SPEC-314 (`:126-127`): deja de esperar "Límite diario de avisos" y "3 por día", y espera el texto nuevo de introducción (CA-4, CA-5).
9. CA-2 de SPEC-314 (`:211`): deja de esperar "3 por día".
10. CA-8 de SPEC-314, "límite alcanzado" (`:238-250`): se reemplaza por CA-1 de esta SPEC (encender un cuarto aviso, sin mensaje).
11. CA-9 de SPEC-314, "bajar el límite" (`:252-267`): se elimina.
12. Nuevas: CA-2 (los 8), CA-3 (todos apagados y al reabrir), CA-9 (fila 1 de la tabla con tres toques) y CA-11 (pantalla completa a 2,0).
13. Sin cambio: CA-3, CA-4, CA-5 y CA-6/CA-7 de SPEC-314, salvo el argumento del límite si cambia la firma de `applyPolicy` (ver "Plan técnico").

Otras:
14. Fila de Perfil (CA-6): prueba nueva o, si ya existe una de Perfil, agregar el caso.
15. SPEC-316 (CA-12): sin cambios en la prueba. Solo el doble `FakeNotificationScheduler` (`test/router/_support/fakes.dart:35-40`) si cambia la firma de `applyPolicy`.

## Protocolo de no regresión
1. Antes del primer commit de código: `flutter test` completo en verde y número de pruebas anotado. Hay que partir con el cambio pendiente de `test/router/todas_las_pantallas_test.dart` (SPEC-316) ya en un commit, para no mezclar intenciones.
2. Se protege y debe seguir igual (pruebas sin tocar, ítem 7 y 13 de arriba): valores de fábrica, migración v1→v2, IDs bloqueados con valores de fábrica, purga de lo heredado de versiones anteriores, agua con un solo ID, textos e íconos de las 8 filas, omisión de fila sin texto con registro no fatal.
3. `test/core/services/metabolic_day_reminders_test.dart`, `notification_scheduler_smart_test.dart` y `notification_scheduler_hydration_test.dart` en verde sin tocarlos.
4. `notification_scheduler.dart`, `metabolic_day_reminders.dart` y `notification_service_mobile.dart` sin cambios en su comportamiento. Si cambia la firma de `allowedIdsFor`, solo cambia la llamada de `purgeDisallowed` (`:829-832`).
5. Prueba de SPEC-316 en verde (CA-12).
6. Revisión de qa-auditor sobre los commits de la SPEC.
7. Recorrido de Carlos en TestFlight: encender los 8, apagar todos, volver a fábrica (encender los 3 del ciclo), salir y volver a entrar; Perfil muestra "Avisos" sin "Máx.". Con un iPhone que ya tenía el build 92 instalado, comprobar que los avisos activos siguen iguales tras actualizar.
8. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.

## Archivos afectados
- `lib/src/core/services/notification_policy.dart`: sin tope; el límite guardado deja de usarse; comentario de cabecera actualizado (también corrige "uno de estos 5", `:17`).
- `lib/src/features/auth/presentation/notification_settings_screen.dart`: `_toggle` sin mensaje, sin `_setMax` ni `_maxRow`, texto de introducción, comentario de cabecera (`:1-6`).
- `lib/src/features/auth/presentation/profile_screen.dart:147`: fila "Avisos" sin valor.
- `lib/src/core/providers/notification_provider.dart:201-215` y `notification_service_mobile.dart:829-832`: solo si cambia la firma (ver "Plan técnico").
- Pruebas: `test/core/services/notification_policy_test.dart`, `test/features/auth/presentation/notification_settings_screen_test.dart`, `test/router/_support/fakes.dart` (solo firma), prueba de Perfil (CA-6).
- `docs/RELEASE_CHECKLIST.md`: el registro del build 93 (lo llena quien compila).
- No cambian: `notification_scheduler.dart`, `metabolic_day_reminders.dart`, `app_router.dart`, `docs/METABOLIC_DAY_CONSTITUTION.md` (su línea 68 sigue siendo cierta: los 3 avisos de fábrica).

## Publicación
- **En qué build entra:** 1.0.1+93, compilado en esta rama junto con SPEC-316 y SPEC-318 (P1).
- **Puerta de calidad:** desde el build 93, sin SPEC-316 en verde no se compila nada (`docs/RELEASE_CHECKLIST.md:169`). SPEC-321 no puede salir antes que SPEC-316 termine.
- **El build 92:** está en TestFlight. Qué pasa con él si ya se envió a revisión: P3.
- **Cómo llega a la 1.0.2:** con merge, no rebase, de `fix/apple-1-4-1-fuentes` en `spec-310-coherencia-grasa` y `spec-313-primer-ayuno`, igual que SPEC-314 y 316.
- **Conflictos esperados con SPEC-313** (P4). SPEC-313 todavía no toca `notification_policy.dart` en su worktree (comprobado: el archivo no tiene `primerAyuno`), pero su texto asume el tope:
  - CA-18.2: "`allowedIdsFor(NotificationKind.values.toSet(), 99)` sigue siendo `{310, 311, 312}` … el tope de 3 tipos configurables no cambia". Con esta SPEC daría los 8 IDs.
  - R8, "Lugar de `primerAyuno` en la política" (motivos a–c) y "Restricciones": dicen que 320 va "fuera del tope de 3" y que se cumple "nunca más de 3 al día".
  - CA-18.1 habla de "límite 1, 2 o 3", que deja de existir.
  - La decisión de fondo de SPEC-313 no cambia: `primerAyuno` fuera de `priority` y de `defaultEnabled`, sin fila y con `allows(320)` siempre verdadero. Solo hay que reescribir esos textos y la prueba de CA-18.2.
  - Si el merge llega a `spec-313-primer-ayuno` antes de que SPEC-313 implemente su cambio en la política, no hay conflicto de código en `notification_policy.dart`.
- **Conflictos con SPEC-310:** ninguno esperado. SPEC-310 no toca la política ni la pantalla de avisos (SPEC-314, "Publicación").
- **Después de cada merge:** `dart format`, `flutter analyze` y `flutter test` en verde en esa rama.

## Preguntas abiertas (cada una con respuesta por defecto)
- **P1. ¿En qué build entra?** → Por defecto: 1.0.1+93, en `fix/apple-1-4-1-fuentes`, junto con SPEC-316 (y SPEC-318, ya en la rama). Llega a la 1.0.2 por merge.
- **P2. ¿Hace falta revisión de ciencia-coherencia?** → Por defecto: no. No cambia ningún cálculo de salud ni ningún texto con afirmaciones de salud. En el registro del build queda "no aplica".
- **P3. Si el 92 ya se envió a revisión de Apple, ¿qué se hace?** → Por defecto: cuando el 93 esté procesado y probado en TestFlight, se retira el 92 de revisión y se envía el 93, para que la 1.0.1 salga sin tope, como pidió Carlos. Si el 92 no se envió, no se envía.
- **P4. Interacción con SPEC-313 (`primerAyuno`, ID 320).** → Por defecto: se mantiene lo que decidió SPEC-313: fuera de `priority` y `defaultEnabled`, sin fila, siempre permitido. Después del merge, en su rama, SPEC-313 reescribe CA-18.1, CA-18.2, R8, los motivos a–c y "Restricciones" para quitar el tope. CA-18.2 pasa a decir que con los 8 tipos activos se permiten los 8 IDs, y que el 320 se permite aparte. Esta SPEC no escribe en ese worktree. El merge en `spec-313-primer-ayuno` se hace antes de que SPEC-313 modifique `notification_policy.dart`.
- **P5. Texto de introducción.** → Por defecto: "Elena te avisa solo lo importante. Activa los avisos que quieras recibir."
- **P6. Estilo de la introducción.** Hoy es de 13 pt, blanco al 65 % (`:193-197`). La línea se reescribe, así que le aplica la regla 4 de `CLAUDE.md`. → Por defecto: 14 pt, blanco al 85 %, sin cambiar el resto de la pantalla.
- **P7. Fila "Avisos" de Perfil.** ¿Qué se muestra a la derecha en lugar de "Máx. 3 al día"? → Por defecto: nada, solo el título y la flecha. Mostrar cuántos hay activos ("3 activos") exigiría que Perfil cargue la política y podría quedar desactualizado. Se puede agregar después.
- **P8. "Ayuno de 16 horas" y "Tu ventana de comida abrió" suenan juntos con 16:8.** Ahora es más fácil tener los dos. → Por defecto: no se cambia en esta SPEC. Se anota para una SPEC posterior si Carlos lo ve molesto en TestFlight.
- **P9. Texto del aviso de 16 h** ("✨ 16 horas — Limpieza profunda · Tu cuerpo entró en limpieza profunda…", `notification_scheduler.dart:395-404`). Es una afirmación de salud en un aviso que ahora se activa sin trabas, y el build está en una revisión por la guía 1.4.1. → Por defecto: no se toca aquí (fuera de alcance). Se le muestra a Carlos como hallazgo, para decidir si se revisa con ciencia-coherencia en una SPEC aparte antes o después de la 1.0.2.
- **P10. ¿Qué pasa con el límite guardado en el teléfono?** → Por defecto: la app deja de leerlo y de escribirlo, pero no lo borra. Así, si alguien vuelve a un build anterior, ese build sigue funcionando con el límite que ya tenía. No hace falta subir la versión de las preferencias ni migrar nada.
- **P11. ¿Algún aviso suave al activar muchos** (p. ej. "Puedes apagar cualquiera cuando quieras")? → Por defecto: no. Carlos pidió quitar el mensaje molesto, no cambiarlo por otro.
- **P12. ¿La SPEC se versiona en la rama antes del código?** → Por defecto: sí, `SPEC-321: SPEC aprobada` como primer commit, solo con este documento.
- **P13. ¿Medir cuántos tipos activa la gente** (Analytics, sin datos personales)? → Por defecto: no en esta SPEC.

---

## Plan técnico (orientativo, no es requisito)

**Diseño sugerido (lo decide quien implemente, sin cambiar los criterios):**
- `notification_policy.dart`: quitar `kHardMaxPerDay`, `_maxPerDay`, `maxPerDay` y el recorte. `effectiveKinds(enabled)` devuelve `priority.where(enabled.contains)`. `allowedIdsFor(enabled)` y `allows(id)` sin límite. `load()` no lee `_kPrefsMax` y `save({required enabled})` no lo escribe (P10). La migración v1→v2 sigue igual. No se sube `_kCurrentVersion`.
- `applyPolicy({required enabled})` sin `maxPerDay` (`notification_provider.dart:203-215`). Cambia también `purgeDisallowed` (`notification_service_mobile.dart:829-832`) y los dos dobles (`notification_settings_screen_test.dart:17-34`, `test/router/_support/fakes.dart:35-40`).
  - Alternativa descartada: conservar el parámetro y no usarlo. Deja una opción muerta que invita a volver a poner el tope sin pasar por una SPEC.
- Pantalla: `_toggle` sin la condición ni el `SnackBar`; quitar `_maxPerDay`, `_setMax`, `_maxRow` y su grupo; texto de introducción (P5, P6).
- Perfil: quitar `value:` de la fila (P7) y el import de `notification_policy.dart` si queda sin uso.

**Orden de commits** (en `fix/apple-1-4-1-fuentes`; cada uno con `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde; mensajes en español):
1. `SPEC-321: SPEC aprobada`. Solo este documento (P12).
2. `SPEC-321: la política de avisos ya no limita cuántos tipos se activan`. Política, `applyPolicy`, `purgeDisallowed`, dobles y pruebas de la política (pruebas 1 a 7).
3. `SPEC-321: Perfil › Avisos sin mensaje ni selector de límite`. Pantalla, fila de Perfil y sus pruebas (pruebas 8 a 14).
4. Auditoría de qa-auditor sobre los commits 2 y 3. Si hay correcciones, van en commits `SPEC-321: …`.
5. Con SPEC-316 en verde: puerta de calidad completa y `./scripts/release_ios.sh` (genera 1.0.1+93).
6. Merges (no rebase) en `spec-310-coherencia-grasa` y `spec-313-primer-ayuno` (P4).

**Comandos para Carlos al terminar** (regla 6 de `CLAUDE.md`), propuesta:
```bash
cd ~/Proyectos/ElenaApp/elena_app
git checkout fix/apple-1-4-1-fuentes
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test test/core/services/notification_policy_test.dart test/features/auth/presentation/notification_settings_screen_test.dart
flutter test test/router/todas_las_pantallas_test.dart
flutter test
# Build (solo con SPEC-316 en verde y docs/RELEASE_CHECKLIST.md completo):
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```


## Registro de verificación
Implementado el 29-nov-2026 en `fix/apple-1-4-1-fuentes`, commit `7f38482`. Antes: 3007 pruebas en verde (2 omitidas), 26 avisos de `flutter analyze`. Después: 3021 en verde (2 omitidas), 26 avisos (0 nuevos). `dart format` sin cambios. La prueba de SPEC-316 pasa entera (CA-12), con `/profile` y `/profile/notificaciones` en V y C.

**Un solo commit de código, no dos.** El plan proponía separar la política (commit 2) de la pantalla y Perfil (commit 3). No es posible sin romper la compilación: `applyPolicy`, `allowedIdsFor` y `effectiveKinds` pierden el parámetro del límite y la pantalla y la fila de Perfil lo usaban (`kHardMaxPerDay`).

**Pruebas existentes que cambiaron (una por una).**
- `test/core/services/notification_policy_test.dart`: 1) "nunca más de 3, aunque se activen los 5 tipos" reemplazada por "con los 8 activos, se permiten los 8 IDs"; 2) "respeta un límite menor elegido por el usuario" eliminada; 3) "guarda y carga la configuración, recortando el límite a 3" pasa a "guarda y carga los tipos activos". Las demás (valores de fábrica, agua, bloqueos con valores de fábrica, purga, migración v1) conservan su contenido; solo se quitó el argumento del límite de la llamada a `allowedIdsFor`.
- `test/features/auth/presentation/notification_settings_screen_test.dart`: 8) CA-1 de SPEC-314 ya no espera "Límite diario de avisos" ni "3 por día" y espera el texto nuevo; 9) CA-2 de SPEC-314 ya no espera "3 por día"; 10) CA-8 de SPEC-314 ("límite alcanzado") reemplazada por CA-1 de esta SPEC; 11) CA-9 de SPEC-314 ("bajar el límite") eliminada. Cambio de firma, sin tocar lo que comprueban: el doble `_FakeScheduler`, `_pump` y las dos pruebas CA-6/CA-7 de SPEC-314 solo pierden el argumento del límite.
- `test/router/_support/fakes.dart`: solo la firma de `applyPolicy` (ítem 15).

**Pruebas nuevas.** Política: bloqueo de IDs con los 8 activos y purga (CA-8), instalación nueva (CA-7), las 6 filas de CA-9 (8 casos, con los límites 0 y 99 y la ausencia de clave), y que guardar no toca la clave del límite (P10). Pantalla: CA-1, CA-2, CA-3 (con reapertura), CA-9 fila 1 con tres toques y CA-11 con la pantalla completa a 2,0. Perfil: `test/features/auth/presentation/profile_avisos_row_test.dart` (CA-6), con el montaje de SPEC-316.

**CA-13.** Búsqueda en `lib/` de "Máx.", "límite" y "por día": sin ningún texto visible sobre avisos. Quedaron dos comentarios que hablaban del tope y se actualizaron.

**Diferencia con lo propuesto.** La migración v1 a v2 ya no escribe `notificationPolicy.maxPerDay` (el resultado es el mismo: los 3 del ciclo). La clave que ya existe en un teléfono no se borra.

**Pendiente.** Recorrido de Carlos en TestFlight (Protocolo punto 7), revisión de qa-auditor (punto 6), la fusión con `spec-313-primer-ayuno` y la reescritura de CA-18 de SPEC-313 (P4), y la decisión sobre el texto del aviso de 16 h (P9, hallazgo).

## Decisiones de aprobación (29-nov)
- Aprobada por Carlos con los valores por defecto de todas las preguntas abiertas.
- Excepción explícita al congelamiento hasta la 1.0.2: entra en 1.0.1+93, rama `fix/apple-1-4-1-fuentes`.
