// SPEC-50.5: tests del UserProfileMapper.

import 'package:elena_app/src/core/engine/score_engine.dart';
import 'package:elena_app/src/core/errors/validation_error.dart';
import 'package:elena_app/src/shared/data/mappers/user_profile_mapper.dart';
import 'package:elena_app/src/shared/data/sources/user_profile_data_source.dart';
import 'package:elena_app/src/shared/data/user_profile_repository_impl.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mapper = UserProfileMapper();

  CircadianProfile profile() => CircadianProfile(
        wakeUpTime: DateTime(2026, 5, 1, 6),
        sleepTime: DateTime(2026, 5, 1, 22),
      );

  UserModel user({
    String id = 'user-1',
    int age = 30,
    String gender = 'M',
    double weight = 75,
    double height = 175,
    // SPEC-92: bodyFatPercentage es nullable. Tests que necesiten un
    // valor concreto siguen pasándolo; los que prueban "sin medir"
    // pasan null explícito.
    double? bodyFatPercentage = 20,
  }) {
    return UserModel(
      id: id,
      age: age,
      gender: gender,
      weight: weight,
      height: height,
      bodyFatPercentage: bodyFatPercentage,
      profile: profile(),
    );
  }

  group('toMap (delegación a Freezed.toJson)', () {
    test('Persiste campos requeridos del UserModel', () {
      final map = mapper.toMap(user());
      expect(map['id'], 'user-1');
      expect(map['age'], 30);
      expect(map['gender'], 'M');
      expect(map['weight'], 75);
      expect(map['height'], 175);
    });

    test('Persiste el CircadianProfile como sub-objeto', () {
      final map = mapper.toMap(user());
      expect(map['profile'], isA<Map<String, dynamic>>());
    });
  });

  group('fromMap', () {
    test('Round-trip preserva campos primarios', () {
      final original = user();
      final map = mapper.toMap(original);
      final round = mapper.fromMap(map);
      expect(round.id, original.id);
      expect(round.age, original.age);
      expect(round.weight, original.weight);
    });
  });

  group('toMap — validaciones SPEC-62', () {
    test('rechaza id vacío con EmptyField', () {
      expect(
        () => mapper.toMap(user(id: '')),
        throwsA(isA<EmptyField>()
            .having((e) => e.fieldName, 'fieldName', 'UserModel.id')),
      );
    });

    test('rechaza age fuera de [0, 130] con OutOfRange', () {
      expect(
        () => mapper.toMap(user(age: -1)),
        throwsA(isA<OutOfRange>()),
      );
      expect(
        () => mapper.toMap(user(age: 200)),
        throwsA(isA<OutOfRange>()),
      );
    });

    test('rechaza weight <= 0 con OutOfRange', () {
      expect(
        () => mapper.toMap(user(weight: 0)),
        throwsA(isA<OutOfRange>()),
      );
      expect(
        () => mapper.toMap(user(weight: -10)),
        throwsA(isA<OutOfRange>()),
      );
    });

    test('rechaza height <= 0 con OutOfRange', () {
      expect(
        () => mapper.toMap(user(height: 0)),
        throwsA(isA<OutOfRange>()),
      );
    });

    test('rechaza bodyFatPercentage negativo con OutOfRange', () {
      expect(
        () => mapper.toMap(user(bodyFatPercentage: -5)),
        throwsA(isA<OutOfRange>()),
      );
      expect(
        () => mapper.toMap(user(bodyFatPercentage: -0.1)),
        throwsA(isA<OutOfRange>()),
      );
    });

    // SPEC-310 (R3, CA-6): sin tope superior. Antes un % > 70 hacía fallar
    // el guardado del perfil (onboarding, datos básicos).
    test('SPEC-310: acepta un % alto (72 y 75,65) y lo guarda tal cual', () {
      for (final bf in <double>[72, 75.65, 80, 150]) {
        final map = mapper.toMap(user(bodyFatPercentage: bf));
        expect(map['bodyFatPercentage'], bf);
        final bio = map['bio'] as Map<String, dynamic>;
        expect(bio['bodyFatPct'], bf);
      }
    });

    test('Acepta valores en frontera', () {
      expect(() => mapper.toMap(user(age: 0)), returnsNormally);
      expect(() => mapper.toMap(user(age: 130)), returnsNormally);
      expect(
        () => mapper.toMap(user(bodyFatPercentage: 0)),
        returnsNormally,
      );
      expect(
        () => mapper.toMap(user(bodyFatPercentage: 70)),
        returnsNormally,
      );
      expect(
        () => mapper.toMap(user(bodyFatPercentage: 72)),
        returnsNormally,
      );
    });

    test('SPEC-92: bodyFatPercentage null no lanza, persiste como null', () {
      expect(
        () => mapper.toMap(user(bodyFatPercentage: null)),
        returnsNormally,
      );
      final map = mapper.toMap(user(bodyFatPercentage: null));
      expect(map['bodyFatPercentage'], isNull);
    });
  });

  group('SPEC-137 — sistema nervioso en shape canónico', () {
    UserModel userWithSN({
      String nervousSystem = 'unknown',
      bool nervousSystemDeclared = false,
      Map<String, int> nervousSystemScore = const {},
      String? protocolWarningAccepted,
    }) {
      return UserModel(
        id: 'user-sn',
        age: 30,
        gender: 'M',
        weight: 75,
        height: 175,
        bodyFatPercentage: 20,
        profile: profile(),
        nervousSystem: nervousSystem,
        nervousSystemDeclared: nervousSystemDeclared,
        nervousSystemScore: nervousSystemScore,
        protocolWarningAccepted: protocolWarningAccepted,
      );
    }

    test('por defecto persiste unknown / not declared / score vacío', () {
      final map = mapper.toMap(user());
      final habits = map['habits'] as Map<String, dynamic>;
      final ns = habits['nervousSystem'] as Map<String, dynamic>;
      expect(ns['classification'], 'unknown');
      expect(ns['declared'], isFalse);
      expect(ns['score'], <String, int>{});
    });

    test('usuario clasificado excited con score 1/3/1 persiste correctamente',
        () {
      final u = userWithSN(
        nervousSystem: 'excited',
        nervousSystemDeclared: true,
        nervousSystemScore: const {'passive': 1, 'excited': 3, 'unknown': 1},
      );
      final map = mapper.toMap(u);
      final habits = map['habits'] as Map<String, dynamic>;
      final ns = habits['nervousSystem'] as Map<String, dynamic>;
      expect(ns['classification'], 'excited');
      expect(ns['declared'], isTrue);
      expect(ns['score'], {'passive': 1, 'excited': 3, 'unknown': 1});
    });

    test('protocolWarningAccepted null persiste como null en onboarding', () {
      final map = mapper.toMap(user());
      final onboarding = map['onboarding'] as Map<String, dynamic>;
      expect(onboarding['protocolWarningAccepted'], isNull);
    });

    test('protocolWarningAccepted con valor persiste el string', () {
      final u = userWithSN(protocolWarningAccepted: '20:4-on-excited');
      final map = mapper.toMap(u);
      final onboarding = map['onboarding'] as Map<String, dynamic>;
      expect(onboarding['protocolWarningAccepted'], '20:4-on-excited');
    });

    test('round-trip preserva los campos SN (toJson → fromJson)', () {
      final original = userWithSN(
        nervousSystem: 'passive',
        nervousSystemDeclared: true,
        nervousSystemScore: const {'passive': 4, 'excited': 0, 'unknown': 1},
        protocolWarningAccepted: '20:4-on-excited',
      );
      final map = mapper.toMap(original);
      final round = mapper.fromMap(map);
      expect(round.nervousSystem, 'passive');
      expect(round.nervousSystemDeclared, isTrue);
      expect(
          round.nervousSystemScore, {'passive': 4, 'excited': 0, 'unknown': 1});
      expect(round.protocolWarningAccepted, '20:4-on-excited');
    });
  });

  // SPEC-310 CA-11 (segunda corrección, D1): `imr.current` lleva siempre las
  // claves `metabolicAge` y `ffmi`; con "repetir medidas" valen null.
  group('SPEC-310: imrToCanonicalMap con repetir medidas', () {
    UserModel persona(double? bf) => UserModel(
          id: 'p72',
          age: 45,
          gender: 'M',
          weight: 95,
          height: 150,
          bodyFatPercentage: bf,
          waistCircumference: 190,
          profile: profile(),
        );

    test('con 72,01: claves presentes con null y E solo del ICE', () {
      final map =
          imrToCanonicalMap(ScoreEngine.calculateBaseline(persona(72.01)));
      expect(map.containsKey('metabolicAge'), isTrue);
      expect(map.containsKey('ffmi'), isTrue);
      expect(map['metabolicAge'], isNull);
      expect(map['ffmi'], isNull);
      expect((map['blocks'] as Map)['E'], 0.0);
      for (final k in [
        'imrScore',
        'blocks',
        'ica',
        'imc',
        'tmb',
        'whtr',
        'schemaVersion',
        'scoreVariant',
        'label',
      ]) {
        expect(map.containsKey(k), isTrue, reason: k);
      }
    });

    test('con un resultado válido, igual que hoy (números)', () {
      final map =
          imrToCanonicalMap(ScoreEngine.calculateBaseline(persona(60.0)));
      expect(map['metabolicAge'], 80);
      expect(map['ffmi'], isA<double>());
      expect((map['ffmi'] as double), closeTo(16.89, 0.01));
    });

    test('NaN y +infinito también dan null sin lanzar', () {
      for (final bf in [double.nan, double.infinity]) {
        final map =
            imrToCanonicalMap(ScoreEngine.calculateBaseline(persona(bf)));
        expect(map['metabolicAge'], isNull);
        expect(map['ffmi'], isNull);
      }
    });
  });

  // SPEC-310 (R3, CA-6): el guardado del perfil no falla con un % alto.
  group('SPEC-310: saveProfile con % alto', () {
    for (final bf in <double>[72, 75.65]) {
      test('guarda $bf tal cual', () async {
        final source = _CapturingSource();
        final repo = UserProfileRepositoryImpl(source: source);
        await repo.saveProfile(user(bodyFatPercentage: bf));
        expect(source.saved, hasLength(1));
        expect(source.saved.single['bodyFatPercentage'], bf);
        final bio = source.saved.single['bio'] as Map<String, dynamic>;
        expect(bio['bodyFatPct'], bf);
      });
    }

    test('con un % negativo sigue lanzando OutOfRange y no escribe', () async {
      final source = _CapturingSource();
      final repo = UserProfileRepositoryImpl(source: source);
      await expectLater(
        repo.saveProfile(user(bodyFatPercentage: -0.1)),
        throwsA(isA<OutOfRange>()),
      );
      expect(source.saved, isEmpty);
    });
  });
}

/// Origen falso: captura lo que se guarda. Cualquier otro método falla.
class _CapturingSource implements UserProfileDataSource {
  final List<Map<String, dynamic>> saved = <Map<String, dynamic>>[];

  @override
  Future<void> saveProfile({
    required String userId,
    required Map<String, dynamic> data,
  }) async {
    saved.add(data);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
