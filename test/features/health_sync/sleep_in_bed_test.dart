// SPEC-331 (P1) — "En cama" de Apple Health solo para noches sin sueño
// dormido. Consolidación aparte (nunca mezclada con la de SPEC-173) y
// descarte de las sesiones que se solapan con sueño dormido.

import 'package:elena_app/src/features/health_sync/application/health_sync_service.dart';
import 'package:elena_app/src/features/health_sync/domain/health_metric.dart';
import 'package:elena_app/src/features/health_sync/domain/health_sample.dart';
import 'package:flutter_test/flutter_test.dart';

HealthSample _cama(DateTime start, DateTime end, {String? uuid}) =>
    HealthSample(
      metric: HealthMetric.sleepSession,
      value: end.difference(start).inMinutes.toDouble(),
      start: start,
      end: end,
      sourceName: 'iPhone',
      uuid: uuid ?? 'cama-${start.toIso8601String()}',
      sleepStage: kSleepStageInBed,
    );

HealthSample _dormido(String etapa, DateTime start, DateTime end) =>
    HealthSample(
      metric: HealthMetric.sleepSession,
      value: end.difference(start).inMinutes.toDouble(),
      start: start,
      end: end,
      sourceName: 'Apple Watch',
      uuid: '$etapa-${start.toIso8601String()}',
      sleepStage: etapa,
    );

DateTime _t(int day, int h, [int m = 0]) => DateTime(2026, 12, day, h, m);

void main() {
  group('consolidateInBedByNight', () {
    test('iPhone + Watch reportando la misma noche: una sola sesión', () {
      final r = consolidateInBedByNight([
        _cama(_t(2, 22, 40), _t(3, 6, 30), uuid: 'iphone'),
        _cama(_t(2, 22, 45), _t(3, 6, 20), uuid: 'watch'),
      ]);
      expect(r.length, 1);
      expect(r.single.start, _t(2, 22, 40));
      expect(r.single.end, _t(3, 6, 30));
      expect(r.single.value, 470);
      expect(r.single.sleepStage, kSleepStageInBed);
      expect(r.single.sleepStages, isNull);
    });

    test('noches distintas quedan separadas', () {
      final r = consolidateInBedByNight([
        _cama(_t(1, 22, 40), _t(2, 6, 30)),
        _cama(_t(2, 22, 40), _t(3, 6, 30)),
      ]);
      expect(r.length, 2);
    });

    test('no mezcla muestras de sueño dormido ni despierto', () {
      final r = consolidateInBedByNight([
        _dormido('deep', _t(3, 1), _t(3, 3)),
        _dormido('awake', _t(3, 3), _t(3, 4)),
        _cama(_t(2, 22, 40), _t(3, 6, 30)),
      ]);
      expect(r.length, 1);
      expect(r.single.start, _t(2, 22, 40));
    });

    test('sin muestras: vacío', () {
      expect(consolidateInBedByNight(const []), isEmpty);
    });
  });

  group('inBedWithoutAsleep', () {
    final dormida = consolidateSleepByNight([
      _dormido('light', _t(2, 23, 10), _t(3, 2)),
      _dormido('deep', _t(3, 2), _t(3, 6, 25)),
    ]);

    test('la noche con sueño dormido NO usa "En cama"', () {
      final r = inBedWithoutAsleep(
        inBedNights: [_cama(_t(2, 22, 40), _t(3, 6, 30))],
        asleepNights: dormida,
      );
      expect(r, isEmpty);
    });

    test('la noche sin sueño dormido sí usa "En cama"', () {
      final cama = _cama(_t(2, 22, 40), _t(3, 6, 30));
      final r = inBedWithoutAsleep(inBedNights: [cama], asleepNights: const []);
      expect(r, [cama]);
    });

    test('mezcla: la noche con reloj descarta; la noche sin reloj conserva',
        () {
      final conReloj = _cama(_t(2, 22, 40), _t(3, 6, 30));
      final sinReloj = _cama(_t(3, 22, 50), _t(4, 6, 40));
      final r = inBedWithoutAsleep(
        inBedNights: [conReloj, sinReloj],
        asleepNights: dormida,
      );
      expect(r, [sinReloj]);
    });

    test('un fragmento dormido corto también cuenta como "tiene sueño dormido"',
        () {
      final fragmento = consolidateSleepByNight([
        _dormido('light', _t(3, 1), _t(3, 2)),
      ]);
      final r = inBedWithoutAsleep(
        inBedNights: [_cama(_t(2, 22, 40), _t(3, 6, 30))],
        asleepNights: fragmento,
      );
      expect(r, isEmpty, reason: 'P1: solo noches SIN ninguna muestra dormida');
    });
  });

  test('la consolidación de sueño dormido de SPEC-173 no cambia con "En cama"',
      () {
    // consolidateSleepByNight nunca recibe 'inbed' (se lee aparte): con solo
    // dormido, el resultado es el de siempre.
    final n = consolidateSleepByNight([
      _dormido('light', _t(2, 23, 10), _t(3, 2)),
      _dormido('rem', _t(3, 2), _t(3, 5, 30)),
    ]);
    expect(n.single.start, _t(2, 23, 10));
    expect(n.single.end, _t(3, 5, 30));
  });
}
