// SPEC-302 — Procedencia de un registro de sueño, para etiquetarla en la UI.
//
// SPEC-331 (5-dic-2026, Carlos): cada noche tiene UNA sola fuente, elegida
// siempre con el mismo orden: 1) Apple Health (`device`), 2) "En cama" de
// Apple Health cuando la noche no tiene sueño dormido, 3) lo que la persona
// registró a mano (`manual`), 4) el estimado con el horario del onboarding
// (`estimated`). Ver `sleep_night_priority.dart`.
//
// La suposición anterior de SPEC-302 ("un registro manual solo existe si el
// usuario lo ingresó, así que el dispositivo nunca pisa una edición manual")
// era falsa: el toque de "Sí, desperté" también creaba uno sin `source`. Hoy
// el toque guarda un estimado confirmado (`estimated`), y los `sleep_<día>`
// viejos sin `source` con la huella del toque se leen como estimado
// (`tieneHuellaDelToque`).

enum SleepSource {
  /// Sincronizado desde Apple Health / Health Connect (reloj, anillo, etc.).
  device,

  /// Ingresado o editado por el usuario a mano.
  manual,

  /// Estimado a partir del perfil (onboarding) cuando no hay dato real.
  estimated;

  String get wire => switch (this) {
        SleepSource.device => 'device',
        SleepSource.manual => 'manual',
        SleepSource.estimated => 'estimated',
      };

  static SleepSource fromWire(String? w) => switch (w) {
        'device' => SleepSource.device,
        'estimated' => SleepSource.estimated,
        _ => SleepSource.manual,
      };

  String get label => switch (this) {
        SleepSource.device => 'Sincronizado',
        SleepSource.manual => 'Manual',
        SleepSource.estimated => 'Estimado',
      };
}
