// SPEC-329 (B5): ventana de la alerta de antes de dormir.
//
// Dominio puro: sin Flutter, Firebase ni Riverpod; `now` llega por parámetro.

/// Duración de la ventana previa a la hora de dormir.
const Duration kPreSleepWindow = Duration(hours: 3);

/// `true` si falta MENOS de [window] y MÁS de cero para [sleepAt].
///
/// El texto de la alerta dice "Faltan menos de 3 horas para dormir", así que
/// la ventana se mide con la duración completa (minutos y segundos), no con
/// `Duration.inHours`, que trunca hacia cero: con `inHours`, 59 minutos
/// DESPUÉS de la hora de dormir daba 0 y la alerta seguía diciendo que
/// faltaba tiempo.
///
/// - 2 h 59 min antes: sí.
/// - Exactamente 3 h, o más: no ("menos de 3 horas" sería falso).
/// - Exactamente a la hora de dormir, o después: no.
bool isInPreSleepWindow({
  required DateTime now,
  required DateTime sleepAt,
  Duration window = kPreSleepWindow,
}) {
  final remaining = sleepAt.difference(now);
  return remaining > Duration.zero && remaining < window;
}
