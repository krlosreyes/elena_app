// SPEC-306: Elena y el sitio prueban contra el mismo archivo de casos.
// Si este test falla, la app y metamorfosisvital.com.co ya no calculan lo
// mismo: corrige la fórmula en ambos repos o actualiza el archivo en los dos.

import 'dart:convert';
import 'dart:io';

import 'package:elena_app/src/core/engine/body_fat_reading.dart';
import 'package:elena_app/src/core/engine/metabolic_formulas.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final Map<String, dynamic> fixtures = jsonDecode(
    File('test/fixtures/metabolic_cases.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('misma versión de motor que el sitio', () {
    expect(fixtures['engineVersion'], kMetabolicEngineVersion);
  });

  for (final c in (fixtures['cases'] as List).cast<Map<String, dynamic>>()) {
    test('caso compartido: ${c['name']}', () {
      final i = c['input'] as Map<String, dynamic>;
      final e = c['expected'] as Map<String, dynamic>;
      final bool isMale = i['gender'] == 'male';
      final double h = (i['heightCm'] as num).toDouble();
      final double w = (i['weightKg'] as num).toDouble();
      final double waist = (i['waistCm'] as num).toDouble();
      final double neck = (i['neckCm'] as num).toDouble();
      final double? hip = (i['hipCm'] as num?)?.toDouble();
      final int age = i['age'] as int;

      final double? bf = MetabolicFormulas.bodyFatNavy(
        heightCm: h,
        waistCm: waist,
        neckCm: neck,
        hipCm: hip,
        isMale: isMale,
      );
      expect(
        MetabolicFormulas.bmrMifflin(
            weightKg: w, heightCm: h, age: age, isMale: isMale),
        closeTo((e['bmrMifflin'] as num).toDouble(), 0.05),
      );
      expect(MetabolicFormulas.whtrCategory(waist / h).name, e['whtrCategory']);
      if (e['bodyFatPct'] == null) {
        expect(bf, isNull);
        return;
      }
      expect(bf, isNotNull);
      expect(bf!, closeTo((e['bodyFatPct'] as num).toDouble(), 0.05));
      expect(
        MetabolicFormulas.metabolicAge(
          age: age,
          weightKg: w,
          heightCm: h,
          bodyFatPct: bf,
          isMale: isMale,
        ),
        e['metabolicAge'],
      );
      // SPEC-310: la categoría sale del % redondeado a 1 decimal; con más de
      // 60,0 no hay categoría y se pide repetir las medidas (`remeasure`).
      final reading = BodyFatReading.from(bf);
      if (e['remeasure'] == true) {
        expect(e['fatCategory'], isNull);
        expect(reading, isA<BodyFatRemeasure>());
        return;
      }
      expect(reading, isA<BodyFatValue>());
      final double rounded = (reading as BodyFatValue).rounded;
      expect(MetabolicFormulas.fatCategory(bf, isMale).name, e['fatCategory']);
      expect(MetabolicFormulas.fatCategory(rounded, isMale).name,
          e['fatCategory']);
    });
  }

  // SPEC-310: casos directos desde el % guardado (el quiz del sitio guarda 2
  // decimales: 24,95 se ve "25,0 %" y es Obesidad). Mismos casos que prueba el
  // sitio en sharedFixtures.test.ts.
  for (final c
      in (fixtures['fatCategoryCases'] as List).cast<Map<String, dynamic>>()) {
    test('% guardado compartido: ${c['name']}', () {
      final bool isMale = c['gender'] == 'male';
      final double stored = (c['bodyFatPct'] as num).toDouble();
      final reading = BodyFatReading.from(stored);

      if (c['remeasure'] == true) {
        expect(reading, isA<BodyFatRemeasure>());
        expect(reading.roundedOrNull, isNull);
        expect(c['roundedPct'], isNull);
        expect(c['display'], isNull);
        expect(c['fatCategory'], isNull);
        return;
      }
      expect(reading, isA<BodyFatValue>());
      final double rounded = (reading as BodyFatValue).rounded;
      expect(rounded, (c['roundedPct'] as num).toDouble());
      expect(formatBodyFatNumber(rounded), c['display']);
      expect(formatBodyFatPct(rounded), '${c['display']}\u00A0%');
      expect(
          MetabolicFormulas.fatCategory(stored, isMale).name, c['fatCategory']);
    });
  }

  test('el archivo compartido trae los casos nuevos de SPEC-310', () {
    final names = (fixtures['cases'] as List)
        .map((c) => (c as Map<String, dynamic>)['name'])
        .toSet();
    expect(
      names,
      containsAll([
        'hombre_corte_obesidad',
        'hombre_corte_promedio',
        'mujer_corte_obesidad',
        'hombre_mayor_60',
      ]),
    );
    expect((fixtures['fatCategoryCases'] as List).length, 10);
    expect((fixtures['structureCases'] as List).length, 7);
  });

  group('SPEC-310 — roundBodyFat', () {
    test('no lanza con NaN ni infinito y devuelve "sin valor"', () {
      expect(MetabolicFormulas.roundBodyFat(double.nan), isNull);
      expect(MetabolicFormulas.roundBodyFat(double.infinity), isNull);
      expect(MetabolicFormulas.roundBodyFat(double.negativeInfinity), isNull);
    });

    test('redondea a 1 decimal (mitades hacia arriba)', () {
      expect(MetabolicFormulas.roundBodyFat(24.95), 25.0);
      expect(MetabolicFormulas.roundBodyFat(17.95), 18.0);
      expect(MetabolicFormulas.roundBodyFat(31.95), 32.0);
      expect(MetabolicFormulas.roundBodyFat(24.94), 24.9);
      expect(MetabolicFormulas.roundBodyFat(24.9937), 25.0);
      expect(MetabolicFormulas.roundBodyFat(60.04), 60.0);
      expect(MetabolicFormulas.roundBodyFat(60.05), 60.1);
    });

    test('fatCategory clasifica con el valor redondeado', () {
      expect(MetabolicFormulas.fatCategory(24.95, true), FatCategory.obesidad);
      expect(MetabolicFormulas.fatCategory(24.94, true), FatCategory.promedio);
      expect(MetabolicFormulas.fatCategory(17.95, true), FatCategory.promedio);
      expect(MetabolicFormulas.fatCategory(17.94, true), FatCategory.fitness);
      expect(MetabolicFormulas.fatCategory(31.95, false), FatCategory.obesidad);
      expect(MetabolicFormulas.fatCategory(24.95, false), FatCategory.promedio);
    });

    test('fatCategory no lanza con un valor no finito', () {
      expect(() => MetabolicFormulas.fatCategory(double.nan, true),
          returnsNormally);
      expect(() => MetabolicFormulas.fatCategory(double.infinity, false),
          returnsNormally);
    });
  });

  group('casos límite', () {
    test('cintura menor o igual al cuello en hombres: sin cálculo', () {
      expect(
        MetabolicFormulas.bodyFatNavy(
            heightCm: 175, waistCm: 38, neckCm: 40, isMale: true),
        isNull,
      );
    });
    test('medidas en cero: sin cálculo', () {
      expect(
        MetabolicFormulas.bodyFatNavy(
            heightCm: 0, waistCm: 80, neckCm: 33, isMale: false),
        isNull,
      );
    });
    test('mujer sin cadera: no se calcula ni se inventa', () {
      expect(MetabolicFormulas.needsHip(isMale: false), isTrue);
      expect(MetabolicFormulas.needsHip(isMale: false, hipCm: 100), isFalse);
      expect(MetabolicFormulas.needsHip(isMale: true), isFalse);
      expect(
        MetabolicFormulas.bodyFatNavy(
            heightCm: 170, waistCm: 60, neckCm: 32, isMale: false),
        isNull,
      );
    });
    test('edad metabólica limitada a 18–80', () {
      expect(
        MetabolicFormulas.metabolicAge(
            age: 20, weightKg: 55, heightCm: 180, bodyFatPct: 5, isMale: true),
        18,
      );
    });
  });
}
