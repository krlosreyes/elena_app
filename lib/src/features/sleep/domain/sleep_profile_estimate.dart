// SPEC-331 — Estimado de sueño con el horario del onboarding, y huella del
// registro viejo del toque "Sí, desperté" (P2).
//
// Dart puro: la hora llega como parámetro; nada lee `DateTime.now()`.

import 'package:elena_app/src/core/services/day_boundary_resolver.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_source.dart';
import 'package:elena_app/src/features/sleep/domain/ultima_comida_antes_de_dormir.dart';

/// Hora de dormir y de despertar del perfil (onboarding), en hora local.
class HorarioDeSueno {
  const HorarioDeSueno({
    required this.dormirHora,
    required this.dormirMinuto,
    required this.despertarHora,
    required this.despertarMinuto,
  });

  final int dormirHora;
  final int dormirMinuto;
  final int despertarHora;
  final int despertarMinuto;

  /// Dormir y despertar a la misma hora: no hay duración que estimar.
  bool get esDegenerado =>
      dormirHora == despertarHora && dormirMinuto == despertarMinuto;

  String get dormirTexto => horaSinRelleno(dormirHora, dormirMinuto);
  String get despertarTexto => horaSinRelleno(despertarHora, despertarMinuto);
}

/// Hora para mostrar en el horario del perfil: "22:00", "6:00" (la hora sin
/// cero a la izquierda, los minutos siempre con dos cifras).
String horaSinRelleno(int hora, int minuto) =>
    '$hora:${minuto.toString().padLeft(2, '0')}';

/// Estimado de la noche que TERMINA hoy, con el horario del perfil.
///
/// - Solo existe cuando ya pasó la hora de despertar de hoy (`now >=` hora de
///   despertar): nunca se estima una noche en curso.
/// - se durmió = la ocurrencia de la hora de dormir anterior a la de despertar
///   (ayer si el perfil cruza la medianoche; hoy si es diurno).
/// - Con horas iguales devuelve `null`.
/// - Lleva `source: estimated` y el id `sleep_<noche>` que tendría su
///   documento si la persona lo confirmara.
///
/// [iniciosDeAyuno] son los inicios de ayuno conocidos. La última comida del
/// estimado sale de la MISMA regla que usa Apple Health
/// (`ultimaComidaAntesDeDormir`): el inicio de ayuno más reciente anterior a
/// la hora de dormir, o 3 h antes de dormir si no hay ninguno. La hora en que
/// la persona rompe el ayuno no es un inicio de ayuno y no va en la lista.
SleepLog? estimadoDelPerfil({
  required HorarioDeSueno horario,
  required DateTime now,
  List<DateTime> iniciosDeAyuno = const [],
}) {
  if (horario.esDegenerado) return null;
  final despertar = DateTime(now.year, now.month, now.day,
      horario.despertarHora, horario.despertarMinuto);
  if (now.isBefore(despertar)) return null;
  var dormir = DateTime(
      now.year, now.month, now.day, horario.dormirHora, horario.dormirMinuto);
  if (!dormir.isBefore(despertar)) {
    dormir = DateTime(now.year, now.month, now.day - 1, horario.dormirHora,
        horario.dormirMinuto);
  }
  final noche =
      DayBoundaryResolver.attributionDayKey(start: dormir, end: despertar);
  final comida = ultimaComidaAntesDeDormir(dormir, iniciosDeAyuno);
  return SleepLog(
    id: 'sleep_$noche',
    fellAsleep: dormir,
    wokeUp: despertar,
    lastMealTime: comida,
    source: SleepSource.estimated,
  );
}

/// P2 — huella del registro viejo del toque "Sí, desperté".
///
/// El toque guardaba `sleep_<día>` sin `source` con la hora EXACTA del reloj
/// como despertar (segundos o milésimas distintos de cero) y sin latencia ni
/// despertares. Lo que la persona escribe en "Registrar sueño" usa horas y
/// minutos enteros (`saveManualSleep`), así que un despertar con segundos
/// distingue ambos casos: "sin latencia ni despertares" sola NO basta (el
/// registro escrito permite dejarlos vacíos).
///
/// Solo mira el registro: el llamador decide si aplica (documento sin
/// `source` en Firestore).
bool tieneHuellaDelToque(SleepLog log) {
  if (!log.id.startsWith('sleep_')) return false;
  final w = log.wokeUp;
  final horaExacta = w.second != 0 || w.millisecond != 0 || w.microsecond != 0;
  return horaExacta &&
      log.sleepLatencyMinutes == null &&
      log.nightAwakenings == null &&
      log.stages == null;
}
