// SPEC-331 (P4, CA-10) — el anillo de Sueño de la fila "Tu día" se dibuja con
// el estimado sin confirmar, pero NO queda marcado como cumplido.

import 'package:elena_app/src/core/providers/ticker_providers.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/pillar_ring.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/sleep_pillar_ring.dart';
import 'package:elena_app/src/features/goals/application/pillar_goal_providers.dart';
import 'package:elena_app/src/features/sleep/application/sleep_notifier.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_source.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Notifier con el estado fijado por la prueba (el usuario nunca emite, así
/// que el estado no se reinicia).
class _SuenoFijo extends SleepNotifier {
  _SuenoFijo(super.ref, SleepState fijo) {
    state = fijo;
  }
}

SleepLog _estimado8h() => SleepLog(
      id: 'sleep_20261203',
      fellAsleep: DateTime(2026, 12, 2, 22),
      wokeUp: DateTime(2026, 12, 3, 6),
      lastMealTime: DateTime(2026, 12, 2, 18),
      source: SleepSource.estimated,
    );

Future<PillarRing> _montar(
  WidgetTester tester, {
  required SleepLog? log,
  required bool sinConfirmar,
}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      currentUserStreamProvider.overrideWith((ref) => const Stream.empty()),
      metabolicPulseProvider.overrideWith((ref) => const Stream.empty()),
      currentCycleSleepProvider.overrideWithValue(log),
      effectiveSleepGoalProvider.overrideWithValue(8.0),
      sleepProvider.overrideWith((ref) => _SuenoFijo(
          ref, SleepState(lastLog: log, isEstimateUnconfirmed: sinConfirmar))),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: SleepPillarRing(
          isSelected: false,
          isStreakAnchor: false,
          onTap: () {},
        ),
      ),
    ),
  ));
  await tester.pump();
  return tester.widget<PillarRing>(find.byType(PillarRing));
}

void main() {
  testWidgets(
      'estimado sin confirmar de 8 h con meta de 8 h: el anillo no se llena, '
      'no muestra 100 % y no queda cumplido', (tester) async {
    final ring = await _montar(tester, log: _estimado8h(), sinConfirmar: true);
    expect(ring.progress, 0.0,
        reason: 'las horas estimadas no se presentan como avance');
    expect(ring.showPercent, isFalse);
    expect(ring.completed, isFalse,
        reason: 'el estimado sin confirmar no marca el pilar como cumplido');
    expect(find.text('100%'), findsNothing);
  });

  testWidgets('el mismo sueño ya confirmado sí queda cumplido', (tester) async {
    final ring = await _montar(tester, log: _estimado8h(), sinConfirmar: false);
    expect(ring.progress, 1.0);
    expect(ring.showPercent, isTrue);
    expect(ring.completed, isTrue);
    expect(find.text('100%'), findsOneWidget);
  });

  testWidgets('sin sueño: anillo en cero y sin cumplir', (tester) async {
    final ring = await _montar(tester, log: null, sinConfirmar: false);
    expect(ring.progress, 0.0);
    expect(ring.completed, isFalse);
  });
}
