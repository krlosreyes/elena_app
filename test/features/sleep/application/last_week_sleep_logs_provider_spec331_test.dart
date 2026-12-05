// SPEC-331 (CA-9) — la tarjeta semanal promedia las 7 noches más recientes
// aunque cada noche tenga dos documentos (`sleep_<día>` y `hk_*`).

import 'package:elena_app/src/features/auth/domain/app_account.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/sleep/application/last_week_sleep_logs_provider.dart';
import 'package:elena_app/src/features/sleep/data/sleep_repository_impl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/sleep_harness.dart';

void main() {
  test(
      '10 noches con dos documentos cada una: la tarjeta usa 7 noches, una '
      'cifra por noche', () async {
    final fuente = FakeSleepDataSource();
    // Noches terminadas el 1.º..10.º de dic-2026. Cada una con un manual de
    // 7 h (sleep_*) y un dato de Apple Health de 6 h (hk_*): gana Apple Health.
    for (var d = 1; d <= 10; d++) {
      final despierta = DateTime(2026, 12, d, 6, 30);
      final dia = d.toString().padLeft(2, '0');
      fuente.sembrar('sleep_202612$dia',
          fellAsleep: DateTime(2026, 11, 30 + d, 23, 30), wokeUp: despierta);
      fuente.sembrar('hk_sleep_$d',
          fellAsleep: DateTime(2026, 12, d, 0, 30),
          wokeUp: despierta,
          source: 'device');
    }
    final container = ProviderContainer(overrides: [
      authStateProvider.overrideWith((ref) => Stream.value(AppAccount(
            uid: 'u1',
            email: 'prueba@example.com',
            profileStatus: AppProfileStatus.completeProfile,
          ))),
      sleepRepositoryProvider
          .overrideWithValue(SleepRepositoryImpl(source: fuente)),
    ]);
    addTearDown(container.dispose);
    container.listen(authStateProvider, (_, __) {});
    container.listen(lastWeekSleepLogsProvider, (_, __) {});

    final insight = await container.read(lastWeekSleepLogsProvider.future);

    expect(insight.logs.length, kSleepCardLimit,
        reason: 'siete noches, no las 3 o 4 que caben en 7 documentos');
    expect(insight.logs.every((l) => l.id.startsWith('hk_')), isTrue,
        reason: 'una cifra por noche: gana Apple Health');
    expect(insight.logs.first.id, 'hk_sleep_10');
    expect(insight.logs.last.id, 'hk_sleep_4');
  });
}
