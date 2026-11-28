// SPEC-310: bodyZoneFor clasifica con el % redondeado a 1 decimal y no da
// zona cuando hay que repetir medidas.

import 'package:elena_app/src/features/analysis/domain/body_zone.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('bodyZoneFor con redondeo', () {
    test('24,95 hombre -> alto; 24,94 -> promedio', () {
      expect(bodyZoneFor(24.95, true), BodyZone.alto);
      expect(bodyZoneFor(24.94, true), BodyZone.promedio);
    });

    test('17,95 hombre -> promedio; 17,94 -> fitness', () {
      expect(bodyZoneFor(17.95, true), BodyZone.promedio);
      expect(bodyZoneFor(17.94, true), BodyZone.fitness);
    });

    test('31,95 mujer -> alto; 31,94 -> promedio', () {
      expect(bodyZoneFor(31.95, false), BodyZone.alto);
      expect(bodyZoneFor(31.94, false), BodyZone.promedio);
    });

    test('24,95 mujer -> fitness cierra en 25: promedio', () {
      expect(bodyZoneFor(24.95, false), BodyZone.promedio);
    });

    test('60,0 y 60,04 -> alto (el límite usa el valor redondeado)', () {
      expect(bodyZoneFor(60.0, true), BodyZone.alto);
      expect(bodyZoneFor(60.04, true), BodyZone.alto);
    });

    test('entre 0 y 2 se clasifica (esencial)', () {
      expect(bodyZoneFor(1.5, true), BodyZone.esencial);
    });
  });

  group('bodyZoneFor sin zona', () {
    test('60,1, NaN e infinito -> sin zona (repetir medidas)', () {
      expect(bodyZoneFor(60.1, true), isNull);
      expect(bodyZoneFor(double.nan, true), isNull);
      expect(bodyZoneFor(double.infinity, false), isNull);
      expect(bodyZoneFor(double.negativeInfinity, false), isNull);
    });

    test('sin medir -> sin zona', () {
      expect(bodyZoneFor(null, true), isNull);
      expect(bodyZoneFor(0, true), isNull);
      expect(bodyZoneFor(-1, false), isNull);
    });
  });
}
