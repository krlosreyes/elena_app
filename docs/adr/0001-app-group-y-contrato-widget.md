# ADR-001: App Group y contrato de datos del widget del iPhone

- Estado: aceptada · 3-dic-2026 · SPEC-326

## Contexto
El widget del iPhone (SPEC-326) es una extensión WidgetKit: un proceso aparte
que no comparte memoria ni archivos con la app. Lo que la app deje en el
teléfono para él queda fijado desde el primer build publicado: el identificador
del App Group está en los perfiles de firma, y el formato de los datos lo leen
tanto la app nueva como widgets ya instalados con una versión anterior.
Cambiarlo después cuesta una migración en dos lenguas (Dart y Swift) y un
nuevo perfil de firma. Quien lo mantiene es una sola persona.

## Decisión
1. **App Group:** `group.com.metamorfosis.elena`, en los entitlements de
   Runner y de la extensión `com.metamorfosis.elena.elenaApp.ElenaWidget`.
2. **Dos llaves** en el `UserDefaults` del grupo:
   - `elena_widget_snapshot_v1`: texto JSON con los datos de la cuenta.
     Se borra al cerrar sesión o eliminar la cuenta.
   - `elena_widget_hide_on_lock`: el ajuste "Ocultar mis datos en la pantalla
     de bloqueo". Es del teléfono: sobrevive al cierre de sesión.
3. **Contrato del snapshot v1** (`lib/src/features/home_widget/domain/
   widget_snapshot.dart`): `v` (entero), `kind`, instantes en milisegundos
   desde 1970 (`fastStartMs`, `fastTargetMs`, `windowEndMs`, `closeDayMs`,
   `staleMs`, `metasValidUntilMs`) y `goals` con cuatro booleanos (`sleep`,
   `water`, `exercise`, `meals`). Nada más: ni nombre, ni correo, ni uid, ni
   peso, IMR, % de grasa, glucosa, diagnósticos o respuestas del cribado.
4. **Versión desconocida → E0** ("Abre Elena para empezar"), sin caerse. Un
   cambio incompatible sube `v`; la app nueva escribe la versión nueva y el
   widget viejo muestra E0 hasta actualizarse.
5. **La lógica vive en Dart.** El widget solo compara fechas. Los mismos casos
   (`ios/ElenaWidgetTests/Fixtures/widget_cases.json`) se prueban en Dart y en
   Swift.
6. **Canal propio** `com.metamorfosis.elena/home_widget` en lugar del paquete
   `home_widget`.

## Alternativas consideradas
- Paquete `home_widget`: descartada. Arrastra código de Android que no usamos,
  no resuelve `getCurrentConfigurations` ni el ajuste de ocultar, y el canal
  propio son unas 100 líneas de Swift (regla 11 de la base senior).
- Guardar los datos en Keychain compartido: descartada. El widget no necesita
  secreto; `UserDefaults` del grupo basta y se borra al desinstalar.
- Que el widget lea Firestore: descartada. Exige sesión y red en la extensión,
  amplía la superficie de datos de salud y rompe el modo avión.
- Escribir el ajuste de ocultar dentro del snapshot: descartada. El cierre de
  sesión borra el snapshot y se perdería una preferencia del teléfono.
- Un identificador de grupo derivado del bundle de la app
  (`group.com.metamorfosis.elena.elenaApp`): descartada por no repetir
  `elenaApp`; el nombre corto ya está aprobado en la SPEC.

## Consecuencias
- Positivas: el widget funciona sin red y sin abrir la app; no hay datos
  nuevos en Firestore ni en Analytics; los datos se quedan en el teléfono.
- Negativas: hay que registrar el App Group y el identificador de la extensión
  en el portal de Apple y regenerar los perfiles; cada build lleva un target
  más que firmar; Dart y Swift deben cambiar juntos.
- Pendiente o en riesgo: el dato sensible (estado del ayuno y metas) queda
  visible en la pantalla de bloqueo mientras el ajuste esté desactivado (por
  defecto, decisión 7 de la SPEC). Se compensa con el aviso de la guía y el
  ajuste en Perfil.

## Revisar si
- Se añaden widgets interactivos (fase 2, RF-199-07): los botones necesitan
  App Intents y, probablemente, escribir desde la extensión.
- Se activa la Live Activity (SPEC-235): compartiría este grupo.
- Se cambia el identificador de la app.

## Enmienda 10-dic-2026: `progress` opcional, enteros, compatible con v1 (SPEC-326, V4)
- **Qué cambia el punto 3:** además de `goals`, el snapshot puede llevar
  `progress` con un objeto por pilar (`sleep`, `water`, `exercise`, `meals`).
  Cada uno tiene `cur` y `goal`, enteros >= 0 (`goal` > 0), en minutos (sueño y
  ejercicio), ml (agua) o conteo (comidas). `sleep` puede llevar además
  `est: true`, solo cuando el sueño es el estimado sin confirmar (SPEC-331);
  `est` nunca se escribe como `false`. Nada más: ni fuente del sueño, ni
  nombres, ni peso, IMR, % de grasa, glucosa o diagnósticos.
- **`v` sigue en 1** (punto 4). Un campo opcional es compatible en los dos
  sentidos: un widget del build 100 ignora `progress` y se ve como hoy; el
  widget nuevo con datos del build 100 (sin `progress`) dibuja como hoy. Un
  pilar faltante o no válido (no entero, negativo, meta 0, `est` distinto de
  `true`) se dibuja como hoy y los demás con avance; nunca da E0.
- **El ✓ sigue saliendo de `goals`.** `progress` solo dibuja el anillo y la
  cifra, así el ✓ y el anillo lleno no pueden contradecirse.
- **Alternativa descartada:** subir a v2. Por el punto 4, los datos v1 sin
  releer darían E0 en el widget nuevo, y un widget viejo daría E0 con datos
  v2, sin ganar nada.
- **Consecuencia negativa:** el teléfono guarda un dato de salud más fino que
  el sí/no de las metas (minutos de sueño, ml de agua, minutos de ejercicio).
  Se mitiga igual que las metas: solo en el `UserDefaults` del grupo, se borra
  al cerrar sesión, eliminar la cuenta o cambiar de cuenta, y no va a
  Firestore, Analytics ni a los registros.
- Los mismos casos de lectura (`widget_cases.json`), de formato de litros
  (`liters_format_cases.json`) y de anillo (`ring_cases.json`) se prueban en
  Dart y en Swift.
