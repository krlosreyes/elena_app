// SPEC-310: lectura única del % de grasa (R1) y formato (R2).

import 'package:elena_app/src/core/engine/body_fat_reading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  group('BodyFatReading.from (R1)', () {
    test('sin valor o finito <= 0: sin medir', () {
      expect(BodyFatReading.from(null), isA<BodyFatMissing>());
      expect(BodyFatReading.from(0), isA<BodyFatMissing>());
      expect(BodyFatReading.from(-3.5), isA<BodyFatMissing>());
      expect(BodyFatReading.from(null).roundedOrNull, isNull);
      expect(BodyFatReading.from(0).needsRemeasure, isFalse);
    });

    test('NaN, +infinito y -infinito: repetir medidas', () {
      for (final v in [
        double.nan,
        double.infinity,
        double.negativeInfinity,
      ]) {
        final r = BodyFatReading.from(v);
        expect(r, isA<BodyFatRemeasure>());
        expect(r.needsRemeasure, isTrue);
        expect(r.roundedOrNull, isNull);
      }
    });

    test('el límite de 60 se compara con el valor redondeado', () {
      expect(BodyFatReading.from(60.0).roundedOrNull, 60.0);
      expect(BodyFatReading.from(60.04).roundedOrNull, 60.0);
      expect(BodyFatReading.from(60.1), isA<BodyFatRemeasure>());
      expect(BodyFatReading.from(60.05), isA<BodyFatRemeasure>());
      expect(BodyFatReading.from(72.0), isA<BodyFatRemeasure>());
    });

    test('entre 0 y 2 se muestra tal cual', () {
      expect(BodyFatReading.from(1.5).roundedOrNull, 1.5);
      expect(BodyFatReading.from(0.04).roundedOrNull, 0.0);
    });

    test('valores válidos salen redondeados a 1 decimal', () {
      expect(BodyFatReading.from(24.95).roundedOrNull, 25.0);
      expect(BodyFatReading.from(24.94).roundedOrNull, 24.9);
      expect(BodyFatReading.from(17.95).roundedOrNull, 18.0);
      expect(BodyFatReading.from(31.95).roundedOrNull, 32.0);
      expect(BodyFatReading.from(24.9937).roundedOrNull, 25.0);
    });
  });

  group('isBodyFatPlottable (CA-2)', () {
    test('descarta null, no finitos y mayores de 60 redondeado', () {
      expect(isBodyFatPlottable(null), isFalse);
      expect(isBodyFatPlottable(double.nan), isFalse);
      expect(isBodyFatPlottable(double.infinity), isFalse);
      expect(isBodyFatPlottable(double.negativeInfinity), isFalse);
      expect(isBodyFatPlottable(60.1), isFalse);
      expect(isBodyFatPlottable(72.0), isFalse);
    });

    test('conserva los demás', () {
      expect(isBodyFatPlottable(60.0), isTrue);
      expect(isBodyFatPlottable(60.04), isTrue);
      expect(isBodyFatPlottable(22.4), isTrue);
      expect(isBodyFatPlottable(1.5), isTrue);
    });
  });

  group('formato (R2)', () {
    test('coma decimal, 1 decimal y espacio de no separación', () {
      expect(formatBodyFatNumber(24.9), '24,9');
      expect(formatBodyFatNumber(25), '25,0');
      expect(formatBodyFatPct(24.9), '24,9 %');
      expect(formatBodyFatPct(25), '25,0 %');
      expect(formatBodyFatPct(24.9).contains(' '), isFalse);
    });

    test('es igual con el idioma del sistema en inglés', () {
      final anterior = Intl.defaultLocale;
      addTearDown(() => Intl.defaultLocale = anterior);
      Intl.defaultLocale = 'en_US';
      expect(formatBodyFatPct(24.9), '24,9 %');
      Intl.defaultLocale = 'es_CO';
      expect(formatBodyFatPct(24.9), '24,9 %');
    });
  });
}
