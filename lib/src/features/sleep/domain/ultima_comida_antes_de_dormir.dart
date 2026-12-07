// SPEC-331 (ronda 3) — UNA sola regla para "la última comida antes de dormir".
//
// La usan Apple Health al importar (`HealthImportService`), el estimado del
// perfil, el toque "Sí, desperté" y el registro manual. Así la calidad del
// sueño (brecha entre la cena y el sueño) sale igual con los mismos datos,
// sea cual sea la fuente de la noche.
//
// Dart puro: nada lee el reloj; las horas llegan como parámetro.

/// Cuánto antes de dormir se supone la última comida cuando no hay ningún
/// inicio de ayuno que la respalde (el mismo valor que usaba la importación de
/// Apple Health).
const Duration kComidaSupuestaAntesDeDormir = Duration(hours: 3);

/// La última comida antes de dormir: el inicio de ayuno más reciente entre
/// 14 h antes y el momento de dormirse. `null` si no hay ninguno.
///
/// [iniciosDeAyuno] son los inicios de ayuno conocidos (cada uno es la última
/// comida de su día). La hora en que la persona ROMPE el ayuno no es un inicio
/// de ayuno y no debe estar en la lista.
DateTime? ultimaComidaAnteriorADormir(
  DateTime fellAsleep,
  List<DateTime> iniciosDeAyuno,
) {
  DateTime? best;
  final earliest = fellAsleep.subtract(const Duration(hours: 14));
  for (final t in iniciosDeAyuno) {
    if (t.isAfter(fellAsleep) || t.isBefore(earliest)) continue;
    if (best == null || t.isAfter(best)) best = t;
  }
  return best;
}

/// [ultimaComidaAnteriorADormir] o, si no hay ninguna, [fellAsleep] menos
/// [kComidaSupuestaAntesDeDormir].
DateTime ultimaComidaAntesDeDormir(
  DateTime fellAsleep,
  List<DateTime> iniciosDeAyuno,
) =>
    ultimaComidaAnteriorADormir(fellAsleep, iniciosDeAyuno) ??
    fellAsleep.subtract(kComidaSupuestaAntesDeDormir);
