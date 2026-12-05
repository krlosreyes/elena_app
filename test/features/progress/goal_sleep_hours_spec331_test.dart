// SPEC-331 (P4, coherente con countedLog) — la meta de sueño de "Mis
// objetivos" no avanza con un estimado sin confirmar.

import 'package:elena_app/src/features/progress/presentation/widgets/goal_progress_section.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sleep/support/sleep_harness.dart';

void main() {
  final manana = DateTime(2026, 12, 3, 8, 37, 12);

  test('estimado sin confirmar: la meta de sueño marca 0 h', () async {
    final h = await SleepHarness.montar(reloj: manana);
    addTearDown(h.cerrar);
    expect(h.estado.isEstimateUnconfirmed, isTrue);
    expect(h.estado.lastLog, isNotNull);

    expect(h.container.read(goalSleepHoursProvider), 0.0);
  });

  test('al confirmar el estimado, la meta avanza con sus 8 h', () async {
    final h = await SleepHarness.montar(reloj: manana);
    addTearDown(h.cerrar);
    await h.notifier.confirmManualWakeUp();
    await h.asentar();

    expect(h.container.read(goalSleepHoursProvider), 8.0);
  });
}
