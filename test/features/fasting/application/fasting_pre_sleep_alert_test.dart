// SPEC-329 (B4, B5) — alerta de Hoy "Faltan menos de 3 horas para dormir".
//
// Notifier real, con el reloj fijado y sin Firebase: auth, usuario y
// repositorios se sustituyen por streams locales (mismo montaje que
// `fasting_account_switch_test.dart`).

import 'dart:async';

import 'package:elena_app/src/core/providers/ticker_providers.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/fasting/application/fasting_notifier.dart';
import 'package:elena_app/src/features/streak/domain/fasting_eligibility.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Notifier real con la hora fijada por la prueba.
class _RelojFijo extends FastingNotifier {
  _RelojFijo(super.ref, this.ahora);
  DateTime ahora;

  @override
  DateTime reloj() => ahora;
}

/// Hora de dormir a las 22:30.
UserModel _usuario({List<String> pathologies = const ['Ninguna']}) => UserModel(
      age: 40,
      gender: 'F',
      weight: 65,
      height: 165,
      pathologies: pathologies,
      profile: CircadianProfile(
        wakeUpTime: DateTime(2026, 1, 1, 6),
        sleepTime: DateTime(2026, 1, 1, 22, 30),
      ),
    );

void main() {
  late StreamController<DateTime> pulso;
  late ProviderContainer container;
  late _RelojFijo notifier;

  Future<void> montar(UserModel user) async {
    pulso = StreamController<DateTime>.broadcast();
    container = ProviderContainer(overrides: [
      authStateProvider.overrideWith((ref) => const Stream.empty()),
      currentUserStreamProvider.overrideWith((ref) => Stream.value(user)),
      lastFastingIntervalProvider.overrideWith((ref) => Stream<Never>.empty()),
      lastCompletedFastingProvider.overrideWith((ref) => Stream<Never>.empty()),
      metabolicPulseProvider.overrideWith((ref) => pulso.stream),
      fastingProvider
          .overrideWith((ref) => _RelojFijo(ref, DateTime(2026, 12, 4, 12))),
    ]);
    container.listen(authStateProvider, (_, __) {});
    container.listen(currentUserStreamProvider, (_, __) {});
    container.listen(metabolicPulseProvider, (_, __) {});
    notifier = container.read(fastingProvider.notifier) as _RelojFijo;
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  tearDown(() async {
    container.dispose();
    await pulso.close();
  });

  /// Fija el reloj a [faltan] antes de las 22:30 y deja pasar un pulso.
  Future<bool> alertaCon(Duration faltan) async {
    notifier.ahora = DateTime(2026, 12, 4, 22, 30).subtract(faltan);
    pulso.add(notifier.ahora);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    return container.read(fastingProvider).nearSleepWarning;
  }

  group('B5 — ventana medida en minutos (0 < faltan < 3 h)', () {
    setUp(() => montar(_usuario()));

    test('3 h 01 min y 3 h 00 min antes: sin alerta', () async {
      expect(await alertaCon(const Duration(hours: 3, minutes: 1)), isFalse);
      expect(await alertaCon(const Duration(hours: 3)), isFalse);
    });

    test('2 h 59 min antes: con alerta', () async {
      expect(await alertaCon(const Duration(hours: 2, minutes: 59)), isTrue);
    });

    test('59 min antes: con alerta', () async {
      expect(await alertaCon(const Duration(minutes: 59)), isTrue);
    });

    test('a la hora de dormir: sin alerta', () async {
      expect(await alertaCon(Duration.zero), isFalse);
    });

    test('30 min después de la hora de dormir: sin alerta', () async {
      // Antes: `inHours` truncaba -30 min a 0 y la alerta seguía.
      expect(await alertaCon(const Duration(minutes: -30)), isFalse);
    });

    test('la alerta se apaga al pasar la hora de dormir', () async {
      expect(await alertaCon(const Duration(minutes: 5)), isTrue);
      expect(await alertaCon(const Duration(minutes: -5)), isFalse);
    });
  });

  group('B4 — sin alerta si el cribado bloquea el ayuno', () {
    // 1 h antes de dormir: dentro de la ventana para cualquiera.
    const faltan = Duration(hours: 1);

    test('referencia: sin restricciones, con alerta', () async {
      await montar(_usuario());
      expect(await alertaCon(faltan), isTrue);
    });

    for (final (nombre, flag) in [
      ('trastorno alimentario', FastingPathologyFlags.trastornoAlimentario),
      ('embarazo o lactancia', FastingPathologyFlags.embarazoLactancia),
    ]) {
      test('$nombre: nunca hay alerta', () async {
        await montar(_usuario(pathologies: [flag]));
        expect(FastingEligibility.assess(_usuario(pathologies: [flag])).blocked,
            isTrue);
        expect(await alertaCon(faltan), isFalse);
        expect(container.read(fastingProvider).metabolicAlert, isNull);
      });
    }

    test('menor de edad: nunca hay alerta', () async {
      await montar(UserModel(
        age: 16,
        gender: 'F',
        weight: 60,
        height: 165,
        profile: CircadianProfile(
          wakeUpTime: DateTime(2026, 1, 1, 6),
          sleepTime: DateTime(2026, 1, 1, 22, 30),
        ),
      ));
      expect(await alertaCon(faltan), isFalse);
    });

    test('con un tope (no bloqueo), la alerta sigue', () async {
      // Diabetes medicada: tope 14:10, pero el ayuno NO está bloqueado.
      final u = _usuario(pathologies: [FastingPathologyFlags.diabetesMedicada]);
      expect(FastingEligibility.assess(u).blocked, isFalse);
      await montar(u);
      expect(await alertaCon(faltan), isTrue);
    });
  });
}
