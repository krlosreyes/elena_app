// SPEC-310 (CA-10): el campo manual de % de grasa del check-in rechaza
// valores no finitos y conserva el rango 3-60.

import 'package:elena_app/src/features/progress/domain/manual_body_fat_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validateManualBodyFat', () {
    test('rechaza NaN, Infinity y -Infinity con el mensaje de siempre', () {
      for (final texto in ['NaN', 'Infinity', '-Infinity']) {
        expect(validateManualBodyFat(texto), 'Valor fuera de rango',
            reason: texto);
      }
    });

    test('el rango 3-60 no cambia', () {
      expect(validateManualBodyFat('3'), isNull);
      expect(validateManualBodyFat('60'), isNull);
      expect(validateManualBodyFat('22,5'), isNull);
      expect(validateManualBodyFat('22.5'), isNull);
      expect(validateManualBodyFat('2.9'), 'Valor fuera de rango');
      expect(validateManualBodyFat('60.1'), 'Valor fuera de rango');
    });

    test('vacío es válido (el campo es opcional); texto no numérico no', () {
      expect(validateManualBodyFat(null), isNull);
      expect(validateManualBodyFat(''), isNull);
      expect(validateManualBodyFat('abc'), 'Valor fuera de rango');
    });
  });
}
