// SPEC-310 (CA-5): el motor de objetivos clasifica, elige la meta y decide si
// activar con el % redondeado a 1 decimal, el mismo que ve la persona.

import 'package:elena_app/src/features/goals/application/goal_suggestion_engine.dart';
import 'package:elena_app/src/features/goals/domain/user_goal.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

UserModel _user(String gender, double? bodyFat, {double weight = 80}) =>
    UserModel(
      age: 40,
      gender: gender,
      weight: weight,
      height: 175,
      exerciseGoalMinutes: 20,
      bodyFatPercentage: bodyFat,
      profile: CircadianProfile(
        wakeUpTime: DateTime(2026, 1, 1, 6),
        sleepTime: DateTime(2026, 1, 1, 22),
      ),
    );

Map<GoalType, GoalSuggestion> _all(String gender, double? bf) =>
    GoalSuggestionEngine.suggest(_user(gender, bf));

GoalSuggestion _fat(String g, double? bf) =>
    _all(g, bf)[GoalType.bodyFatTarget]!;
GoalSuggestion _weight(String g, double? bf) =>
    _all(g, bf)[GoalType.weightTarget]!;
GoalSuggestion _exercise(String g, double? bf) =>
    _all(g, bf)[GoalType.exerciseMinPerDay]!;

void main() {
  group('CA-5 — grasa: etiqueta, meta y activación coinciden', () {
    test('hombre 24,96 -> Obesidad, meta 20, se activa, el texto lo dice', () {
      final s = _fat('M', 24.96);
      expect(s.currentStatusLabel, 'Obesidad');
      expect(s.suggestedTarget, 20);
      expect(s.shouldActivate, isTrue);
      expect(s.rationale, contains('Obesidad'));
      expect(s.remeasure, isFalse);
    });

    test('hombre 17,96 -> Promedio, meta 17, se activa, sin "ya en zona"', () {
      final s = _fat('M', 17.96);
      expect(s.currentStatusLabel, 'Promedio');
      expect(s.suggestedTarget, 17);
      expect(s.shouldActivate, isTrue);
      expect(s.rationale, isNot(contains('ya está')));
      expect(s.rationale, isNot(contains('mantener')));
      expect(s.rationale, contains('Promedio'));
    });

    test('hombre 17,94 -> Fitness, mantener, no se activa', () {
      final s = _fat('M', 17.94);
      expect(s.currentStatusLabel, 'Fitness');
      expect(s.suggestedTarget, closeTo(17.9, 1e-9));
      expect(s.shouldActivate, isFalse);
      expect(s.rationale, contains('mantener'));
    });

    test('mujer 31,96 -> Obesidad, meta 28', () {
      final s = _fat('F', 31.96);
      expect(s.currentStatusLabel, 'Obesidad');
      expect(s.suggestedTarget, 28);
      expect(s.shouldActivate, isTrue);
    });

    test('mujer 24,96 -> Promedio, meta 24', () {
      final s = _fat('F', 24.96);
      expect(s.currentStatusLabel, 'Promedio');
      expect(s.suggestedTarget, 24);
      expect(s.shouldActivate, isTrue);
    });
  });

  group('CA-5 — peso y grasa de acuerdo en el corte', () {
    test('hombre 18,0 exacto: grasa Promedio y peso fuera del rango óptimo',
        () {
      final fat = _fat('M', 18.0);
      final weight = _weight('M', 18.0);
      expect(fat.currentStatusLabel, 'Promedio');
      expect(fat.shouldActivate, isTrue);
      expect(weight.currentStatusLabel, 'Por encima del rango óptimo');
      expect(weight.shouldActivate, isTrue);
    });

    test('hombre 17,96: el objetivo de peso lo marca fuera del rango', () {
      final weight = _weight('M', 17.96);
      expect(weight.shouldActivate, isTrue);
      expect(weight.currentStatusLabel, 'Por encima del rango óptimo');
    });

    test('mujer 25,0 exacto: peso fuera del rango óptimo (>= 25)', () {
      expect(_weight('F', 25.0).shouldActivate, isTrue);
      expect(_fat('F', 25.0).currentStatusLabel, 'Promedio');
    });

    test('hombre 17,94 y mujer 24,94: peso en rango', () {
      expect(_weight('M', 17.94).shouldActivate, isFalse);
      expect(_weight('F', 24.94).shouldActivate, isFalse);
    });

    test('sin % de grasa el peso se calcula como hoy (relleno 25 mujer)', () {
      // CA-4: "se calculan como hoy cuando no hay % de grasa".
      final s = _weight('F', null);
      expect(s.currentStatusLabel, 'En rango saludable');
      expect(s.shouldActivate, isFalse);
    });
  });

  group('CA-5 — ejercicio usa la misma zona', () {
    test('hombre 24,95 -> protocolo de zona Alto', () {
      expect(_exercise('M', 24.95).currentStatusLabel,
          contains('Cardio + Fuerza funcional'));
    });

    test('hombre 24,94 -> zona Promedio', () {
      expect(_exercise('M', 24.94).currentStatusLabel,
          contains('Fuerza + Cardio moderado'));
    });

    test('hombre 17,95 -> protocolo de zona Promedio', () {
      expect(_exercise('M', 17.95).currentStatusLabel,
          contains('Fuerza + Cardio moderado'));
    });

    test('mujer 31,95 -> protocolo de zona Alto', () {
      expect(_exercise('F', 31.95).currentStatusLabel,
          contains('Cardio + Fuerza funcional'));
    });
  });

  group('CA-5 — % actual sin el tope de 50', () {
    test('hombre 55,0 -> la tarjeta muestra 55, no 50', () {
      final s = _fat('M', 55.0);
      expect(s.currentValue, 55.0);
      expect(s.currentStatusLabel, 'Obesidad');
      expect(s.suggestedTarget, 20);
      expect(s.rationale, contains('(55%)'));
    });

    test('el tope 5-50 sigue siendo interno para la meta de peso', () {
      // Con 55 % la masa magra se calcula con 50 %: 80 kg * 0,5 = 40 kg.
      final s = _weight('M', 55.0);
      expect(s.rationale, contains('40.0 kg'));
    });
  });

  group('CA-4 — repetir medidas en el objetivo de grasa', () {
    for (final entrada in <String, double>{
      '60,1': 60.1,
      'NaN': double.nan,
      '+infinito': double.infinity,
      '-infinito': double.negativeInfinity,
    }.entries) {
      test('${entrada.key}: "Repite tus medidas", sin meta y sin activar', () {
        late Map<GoalType, GoalSuggestion> todas;
        expect(() => todas = _all('M', entrada.value), returnsNormally);
        final s = todas[GoalType.bodyFatTarget]!;
        expect(s.remeasure, isTrue);
        expect(s.currentStatusLabel, 'Repite tus medidas');
        expect(s.shouldActivate, isFalse);
        expect(s.suggestedTarget, 0);
        expect(s.rationale, isNot(contains('%')));
        expect(todas.length, GoalType.values.length);
      });

      test('${entrada.key}: el ejercicio se calcula como sin % de grasa', () {
        final conMedidaMala = _all('M', entrada.value);
        final sinMedida = _all('M', null);
        // (segunda corrección) el objetivo de peso ya no: ver CA-11 abajo.
        for (final t in [GoalType.exerciseMinPerDay]) {
          expect(conMedidaMala[t]!.currentStatusLabel,
              sinMedida[t]!.currentStatusLabel);
          expect(
              conMedidaMala[t]!.suggestedTarget, sinMedida[t]!.suggestedTarget);
          expect(
              conMedidaMala[t]!.shouldActivate, sinMedida[t]!.shouldActivate);
          expect(conMedidaMala[t]!.rationale, sinMedida[t]!.rationale);
        }
      });
    }

    test('60,0 sigue siendo válido (Obesidad)', () {
      final s = _fat('M', 60.0);
      expect(s.remeasure, isFalse);
      expect(s.currentStatusLabel, 'Obesidad');
    });
  });

  // SPEC-310 CA-11, punto 3 (segunda corrección): con "repetir medidas" el
  // objetivo de peso no propone meta ni dice "ya está en rango".
  group('CA-11 — objetivo de peso con repetir medidas', () {
    UserModel persona(double height, double? waist, double? bf,
            {String gender = 'M'}) =>
        UserModel(
          age: 45,
          gender: gender,
          weight: 95,
          height: height,
          waistCircumference: waist,
          exerciseGoalMinutes: 20,
          bodyFatPercentage: bf,
          profile: CircadianProfile(
            wakeUpTime: DateTime(2026, 1, 1, 6),
            sleepTime: DateTime(2026, 1, 1, 22),
          ),
        );
    GoalSuggestion peso(UserModel u) =>
        GoalSuggestionEngine.suggest(u)[GoalType.weightTarget]!;

    for (final entrada in <String, double>{
      '72,01': 72.01,
      '61': 61,
      '150': 150,
      'NaN': double.nan,
      '+infinito': double.infinity,
      '-infinito': double.negativeInfinity,
    }.entries) {
      test('P72 con ${entrada.key}: Riesgo alto, sin meta, sin activar', () {
        final s = peso(persona(150, 190, entrada.value));
        expect(s.currentValue, 95);
        expect(s.suggestedTarget, 0);
        expect(s.shouldActivate, isFalse);
        expect(s.remeasure, isTrue);
        expect(s.currentStatusLabel, 'Riesgo alto');
        expect(s.rationale, isNot(contains('ya está en rango')));
        expect(s.rationale, isNot(contains('mantener')));
        expect(s.rationale, isNot(contains('kg')));
        expect(
          s.rationale,
          'Con tus medidas actuales no podemos estimar tu masa magra, así '
          'que todavía no te proponemos un peso meta. Mide otra vez y '
          'registra tus medidas para ver tu meta.',
        );
      });
    }

    test('P50 con 61: Riesgo aumentado', () {
      final s = peso(persona(175, 87.5, 61));
      expect(s.currentStatusLabel, 'Riesgo aumentado');
      expect(s.shouldActivate, isFalse);
      expect(s.suggestedTarget, 0);
    });

    test('sin cintura y con 61: "Repite tus medidas"', () {
      final s = peso(persona(175, null, 61));
      expect(s.currentStatusLabel, 'Repite tus medidas');
      expect(s.shouldActivate, isFalse);
    });

    test('con ICE bajo y 61: "Repite tus medidas", sin "ya está en rango"', () {
      final s = peso(persona(175, 80, 61));
      expect(s.currentStatusLabel, 'Repite tus medidas');
      expect(s.rationale, isNot(contains('ya está en rango')));
    });

    test('con 60,0 y 60,04 el objetivo de peso es el de hoy', () {
      for (final bf in [60.0, 60.04]) {
        final s = peso(persona(150, 190, bf));
        expect(s.remeasure, isFalse);
        expect(s.currentStatusLabel, 'Riesgo alto');
        expect(s.suggestedTarget, greaterThan(0));
        expect(s.rationale, contains('masa magra'));
      }
    });

    test('"sin medir" sigue con el relleno (caracterización: SPEC-312)', () {
      final s = peso(persona(175, 80, null));
      expect(s.remeasure, isFalse);
      expect(s.suggestedTarget, greaterThan(0));
    });
  });
}
