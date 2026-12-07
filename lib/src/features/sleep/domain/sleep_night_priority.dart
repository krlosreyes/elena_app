// SPEC-331 — Una sola fuente de sueño por noche.
//
// Orden fijado por Carlos (5-dic-2026): 1) Apple Health, 2) "En cama" de
// Apple Health cuando la noche no tiene sueño dormido (P1), 3) lo que la
// persona escribió en "Registrar sueño", 4) el estimado con el horario del
// onboarding. Esta función es la ÚNICA que decide; el pilar, el puntaje, la
// racha, el IMR, el cierre del día, el gráfico de Análisis y la tarjeta
// semanal reciben su resultado.
//
// Dart puro: sin Flutter, sin Riverpod, sin Firebase; no lee la hora.

import 'package:elena_app/src/core/services/day_boundary_resolver.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_quality_classifier.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_source.dart';

/// De dónde sale el sueño de una noche, de mayor a menor prioridad.
enum FuenteSueno { appleHealth, enCama, manual, estimado }

/// Prefijo del id de un registro de "En cama" de Apple Health (P1). No
/// agrega campos a Firestore: se reconoce por el id.
const String kPrefijoIdEnCama = 'hk_inbed_';

/// Procedencia de [log]. Se decide por `source`; los prefijos `hk_` y `sh_`
/// solo rescatan documentos anteriores a SPEC-302, que no traían `source` y
/// se leerían como manuales.
FuenteSueno fuenteDeSueno(SleepLog log) {
  if (log.source == SleepSource.estimated) return FuenteSueno.estimado;
  if (log.id.startsWith(kPrefijoIdEnCama)) return FuenteSueno.enCama;
  if (log.source == SleepSource.device ||
      log.id.startsWith('hk_') ||
      log.id.startsWith('sh_')) {
    return FuenteSueno.appleHealth;
  }
  return FuenteSueno.manual;
}

/// Noche a la que pertenece [log] (día de atribución, SPEC-138).
String nocheDeSueno(SleepLog log) => DayBoundaryResolver.attributionDayKey(
      start: log.fellAsleep,
      end: log.wokeUp,
    );

SleepLog? _masTardio(Iterable<SleepLog> logs) {
  SleepLog? mejor;
  for (final l in logs) {
    if (mejor == null || l.wokeUp.isAfter(mejor.wokeUp)) mejor = l;
  }
  return mejor;
}

/// El sueño que vale para UNA noche, o `null` si ninguna fuente aplica.
///
/// - [registrosDeLaNoche]: los documentos de esa noche (ya agrupados).
/// - [estimado]: el estimado del perfil calculado en el teléfono (sin
///   escribirlo en Firestore); `null` si la noche no terminó o no se puede
///   estimar. Un estimado CONFIRMADO ya viene dentro de [registrosDeLaNoche]
///   con `source: estimated` y tiene prioridad sobre [estimado].
/// - [calidadDelToque]: calidad subjetiva (1-5) del aviso de despertar; si
///   es `null` se toma la del estimado confirmado de la noche.
///
/// El filtro nocturno (SleepQualityClassifier, 17-jul) se aplica a Apple
/// Health, "En cama" y manual; el estimado NO pasa por él (CA-8). La
/// calidad subjetiva se conserva en el ganador si este no trae una propia
/// (CA-2).
SleepLog? suenoDeLaNoche({
  required List<SleepLog> registrosDeLaNoche,
  SleepLog? estimado,
  int? calidadDelToque,
}) {
  bool cuenta(SleepLog l) => SleepQualityClassifier.isNocturnalQualitySleep(l);
  Iterable<SleepLog> deFuente(FuenteSueno f) =>
      registrosDeLaNoche.where((l) => fuenteDeSueno(l) == f);

  final apple = _masTardio(deFuente(FuenteSueno.appleHealth).where(cuenta));
  final enCama = _masTardio(deFuente(FuenteSueno.enCama).where(cuenta));
  final manual = _masTardio(deFuente(FuenteSueno.manual).where(cuenta));
  final confirmado = _masTardio(deFuente(FuenteSueno.estimado));

  final ganador = apple ?? enCama ?? manual ?? confirmado ?? estimado;
  if (ganador == null) return null;

  final calidad = calidadDelToque ?? confirmado?.subjectiveQuality;
  if (ganador.subjectiveQuality == null && calidad != null) {
    return ganador.copyWith(subjectiveQuality: calidad);
  }
  return ganador;
}

/// Un sueño por noche (el ganador de [suenoDeLaNoche]) para todos los
/// registros de [registros], de la noche más reciente a la más antigua.
/// Las noches sin ganador (solo siestas o fragmentos) no aparecen. Nunca
/// inventa estimados: solo usa documentos guardados (CA-9).
List<SleepLog> suenoPorNoche(List<SleepLog> registros) {
  final porNoche = <String, List<SleepLog>>{};
  for (final l in registros) {
    porNoche.putIfAbsent(nocheDeSueno(l), () => []).add(l);
  }
  // Claves YYYYMMDD: el orden de texto es el cronológico.
  final noches = porNoche.keys.toList()..sort((a, b) => b.compareTo(a));
  final out = <SleepLog>[];
  for (final n in noches) {
    final s = suenoDeLaNoche(registrosDeLaNoche: porNoche[n]!);
    if (s != null) out.add(s);
  }
  return out;
}

/// El sueño que vale AHORA: lo guardado (ya resuelto por noche) o, si la
/// noche más reciente no tiene ningún dato, el estimado del perfil.
class SuenoVigente {
  const SuenoVigente(this.log, {required this.estimadoSinConfirmar});

  final SleepLog log;

  /// `true` cuando [log] es el estimado calculado en el teléfono y la persona
  /// no lo confirmó (no existe en Firestore). Se muestra y entra al IMR, pero
  /// no cuenta para racha, puntaje del día ni cierre del día (P4).
  final bool estimadoSinConfirmar;
}

/// Combina el [guardado] (ganador de la noche guardada más reciente, o
/// `null`) con el [estimado] del perfil de la noche que acaba de terminar.
///
/// El estimado solo gana si no hay nada guardado de esa noche ni de una
/// posterior; si hay un dato de esa noche (Apple Health, manual o estimado
/// confirmado), manda ese. La noche que no terminó no tiene estimado.
///
/// "De esa noche" se decide por SOLAPAMIENTO de ventanas, no por la clave de
/// noche: un dato guardado cuya ventana `[se durmió, despertó]` se cruza con
/// la del estimado es la misma noche aunque su punto medio caiga en otro día.
/// Ejemplo: Apple Health 19:30 a 3:30 (punto medio 23:30, noche anterior) y
/// perfil 22:00 a 6:00 (punto medio 2:00, noche de hoy): el dato del reloj
/// manda, porque Carlos fijó que Apple Health va primero. Respaldo: si no se
/// cruzan, vale la comparación por clave de noche de siempre.
SuenoVigente? suenoVigente({SleepLog? guardado, SleepLog? estimado}) {
  if (estimado == null) {
    return guardado == null
        ? null
        : SuenoVigente(guardado, estimadoSinConfirmar: false);
  }
  if (guardado != null &&
      (_seSolapan(guardado, estimado) ||
          nocheDeSueno(guardado).compareTo(nocheDeSueno(estimado)) >= 0)) {
    return SuenoVigente(guardado, estimadoSinConfirmar: false);
  }
  return SuenoVigente(estimado, estimadoSinConfirmar: true);
}

/// Las ventanas `[se durmió, despertó]` de [a] y [b] comparten algún tramo.
/// Es estricto: si solo se tocan (se durmió de una == despertó de la otra) NO
/// se cruzan, y decide la clave de noche (con empate de noche gana lo guardado).
bool _seSolapan(SleepLog a, SleepLog b) =>
    a.fellAsleep.isBefore(b.wokeUp) && b.fellAsleep.isBefore(a.wokeUp);
