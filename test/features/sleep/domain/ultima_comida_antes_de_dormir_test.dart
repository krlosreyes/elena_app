// SPEC-331 (ronda 3): la regla única de "última comida antes de dormir".

import 'package:elena_app/src/features/health_sync/application/health_import_service.dart';
import 'package:elena_app/src/features/sleep/domain/ultima_comida_antes_de_dormir.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final dormir = DateTime(2026, 12, 2, 22);

  group('ultimaComidaAnteriorADormir', () {
    test('toma el inicio de ayuno más reciente anterior a dormir', () {
      final r = ultimaComidaAnteriorADormir(dormir, [
        DateTime(2026, 12, 2, 19),
        DateTime(2026, 12, 2, 21),
        DateTime(2026, 12, 1, 21),
      ]);
      expect(r, DateTime(2026, 12, 2, 21));
    });

    test('ignora lo posterior a dormir (por ejemplo la ruptura del ayuno)', () {
      expect(
        ultimaComidaAnteriorADormir(dormir, [DateTime(2026, 12, 3, 12)]),
        isNull,
      );
    });

    test('un inicio de ayuno exactamente a la hora de dormir sí cuenta', () {
      // La regla es "entre 14 h antes y el momento de dormirse": el límite de
      // dormir es inclusivo, como el de las 14 h. Solo lo estrictamente
      // posterior se ignora.
      expect(ultimaComidaAnteriorADormir(dormir, [dormir]), dormir);
      expect(
        ultimaComidaAnteriorADormir(
            dormir, [DateTime(2026, 12, 2, 21), dormir]),
        dormir,
      );
      expect(
        ultimaComidaAnteriorADormir(
            dormir, [dormir.add(const Duration(minutes: 1))]),
        isNull,
      );
    });

    test('ignora lo que cae 14 h o más antes; el límite exacto sí cuenta', () {
      expect(
        ultimaComidaAnteriorADormir(dormir, [DateTime(2026, 12, 2, 7, 59)]),
        isNull,
      );
      expect(
        ultimaComidaAnteriorADormir(dormir, [DateTime(2026, 12, 2, 8)]),
        DateTime(2026, 12, 2, 8),
      );
    });

    test('lista vacía: null', () {
      expect(ultimaComidaAnteriorADormir(dormir, const []), isNull);
    });
  });

  group('ultimaComidaAntesDeDormir', () {
    test('sin inicios de ayuno supone 3 h antes de dormir', () {
      expect(ultimaComidaAntesDeDormir(dormir, const []),
          DateTime(2026, 12, 2, 19));
    });

    test('con inicio de ayuno usa ese', () {
      expect(
        ultimaComidaAntesDeDormir(dormir, [DateTime(2026, 12, 2, 21, 30)]),
        DateTime(2026, 12, 2, 21, 30),
      );
    });
  });

  test('Apple Health (importación) usa la misma regla', () {
    final inicios = [DateTime(2026, 12, 2, 20), DateTime(2026, 12, 3, 12)];
    expect(HealthImportService.lastMealBefore(dormir, inicios),
        ultimaComidaAnteriorADormir(dormir, inicios));
  });
}
