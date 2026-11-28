// SPEC-308 — Estado del ayuno al cambiar de cuenta.
//
// Protege dos piezas del arreglo:
//   1. `FastingState.copyWith(clearStartTime: true)` borra de verdad la
//      hora de inicio (antes `startTime: null` no borraba nada).
//   2. `FastingNotifier` reinicia su estado cuando cambia el uid de la
//      sesión (el provider sobrevive al cierre de sesión).
//
// Sin Firebase: auth y repositorios se sustituyen por streams locales.

import 'dart:async';

import 'package:elena_app/src/core/providers/ticker_providers.dart';
import 'package:elena_app/src/features/auth/domain/app_account.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/fasting/application/fasting_notifier.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Notifier real con un método para sembrar el estado "sucio" de la
/// cuenta anterior. La lógica de reinicio es la de producción (`_init`).
class _SeedableFastingNotifier extends FastingNotifier {
  _SeedableFastingNotifier(super.ref);
  void seed(FastingState s) => state = s;
}

AppAccount _account(String uid) => AppAccount(
      uid: uid,
      email: '$uid@example.test',
      profileStatus: AppProfileStatus.newProfile,
    );

void main() {
  group('SPEC-308 — copyWith(clearStartTime)', () {
    final base = FastingState(
      startTime: DateTime(2026, 11, 27, 7, 33),
      isActive: true,
    );

    test('clearStartTime: true deja startTime en null', () {
      expect(base.copyWith(clearStartTime: true).startTime, isNull);
    });

    test('sin clearStartTime se conserva la hora de inicio', () {
      expect(base.copyWith(isActive: false).startTime, base.startTime);
    });
  });

  group('SPEC-308 — cambio de uid reinicia el ayuno', () {
    late StreamController<AppAccount?> auth;
    late ProviderContainer container;
    late _SeedableFastingNotifier notifier;

    setUp(() {
      auth = StreamController<AppAccount?>.broadcast();
      container = ProviderContainer(overrides: [
        authStateProvider.overrideWith((ref) => auth.stream),
        currentUserStreamProvider
            .overrideWith((ref) => Stream<UserModel?>.value(null)),
        lastFastingIntervalProvider
            .overrideWith((ref) => Stream<Never>.empty()),
        lastCompletedFastingProvider
            .overrideWith((ref) => Stream<Never>.empty()),
        metabolicPulseProvider.overrideWith((ref) => Stream<DateTime>.empty()),
        fastingProvider.overrideWith((ref) => _SeedableFastingNotifier(ref)),
      ]);
      // Mantiene vivos los providers que el notifier escucha.
      container.listen(authStateProvider, (_, __) {});
      notifier =
          container.read(fastingProvider.notifier) as _SeedableFastingNotifier;
    });

    tearDown(() async {
      container.dispose();
      await auth.close();
    });

    Future<void> emit(AppAccount? a) async {
      auth.add(a);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }

    test('otra cuenta no hereda hora de inicio ni progreso', () async {
      await emit(_account('cuenta-a'));
      notifier.seed(FastingState(
        startTime: DateTime(2026, 11, 27, 7, 33),
        isActive: true,
        completedToday: true,
        closedProgressToday: 1.0,
        fastingProtocol: '16:8',
      ));
      expect(container.read(fastingProvider).startTime, isNotNull);

      await emit(_account('cuenta-b'));

      final s = container.read(fastingProvider);
      expect(s.startTime, isNull);
      expect(s.isActive, isFalse);
      expect(s.completedToday ?? false, isFalse);
      expect(s.closedProgressToday ?? 0, 0);
    });

    test('cerrar sesión (uid null) también reinicia', () async {
      await emit(_account('cuenta-a'));
      notifier.seed(FastingState(
        startTime: DateTime(2026, 11, 27, 7, 33),
        completedToday: true,
        closedProgressToday: 0.8,
      ));

      await emit(null);

      final s = container.read(fastingProvider);
      expect(s.startTime, isNull);
      expect(s.completedToday ?? false, isFalse);
      expect(s.closedProgressToday ?? 0, 0);
    });

    test('mismo uid re-emitido no borra el estado', () async {
      await emit(_account('cuenta-a'));
      notifier.seed(FastingState(
        startTime: DateTime(2026, 11, 27, 7, 33),
        isActive: true,
      ));

      await emit(_account('cuenta-a'));

      expect(container.read(fastingProvider).startTime, isNotNull);
    });
  });
}
