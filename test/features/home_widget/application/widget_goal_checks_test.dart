// SPEC-326 CA-8 — Las 16 combinaciones de las 4 metas: "X de N" del widget
// coincide con los checks verdes que muestra Hoy en esos pilares, en el
// mismo momento y con los mismos providers.

import 'package:elena_app/src/features/dashboard/presentation/widgets/dashboard_pillars_row.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/pillar_ring.dart';
import 'package:elena_app/src/features/home_widget/application/home_widget_providers.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_snapshot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pillar_fakes.dart';

void main() {
  testWidgets('16 combinaciones: el widget cuenta lo mismo que Hoy',
      (tester) async {
    for (var m = 0; m < 16; m++) {
      final sleepOn = m & 1 != 0;
      final waterOn = m & 2 != 0;
      final exerciseOn = m & 4 != 0;
      final mealsOn = m & 8 != 0;

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: pillarOverrides(
            sleep:
                sleepOn ? const Duration(hours: 8) : const Duration(hours: 5),
            hydrationReached: waterOn,
            exerciseMinutes: exerciseOn ? 25 : 5,
            meals: mealsOn ? 3 : 1,
          ),
          child: MaterialApp(
            home: Scaffold(
              body: DashboardPillarsRow(
                selectedPillar: null,
                onSelectPillar: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final hoy = {
        for (final r in tester.widgetList<PillarRing>(find.byType(PillarRing)))
          r.label: r.completed,
      };
      final container = ProviderScope.containerOf(
        tester.element(find.byType(DashboardPillarsRow)),
      );
      final widgetGoals = container.read(widgetGoalChecksProvider);

      final reason = 'combinación $m';
      expect(widgetGoals.sleep, hoy['Sueño'], reason: reason);
      expect(widgetGoals.water, hoy['Agua'], reason: reason);
      expect(widgetGoals.exercise, hoy['Ejercicio'], reason: reason);
      expect(widgetGoals.meals, hoy['Comida'], reason: reason);
      expect(
        widgetGoals.done,
        [hoy['Sueño'], hoy['Agua'], hoy['Ejercicio'], hoy['Comida']]
            .where((c) => c == true)
            .length,
        reason: reason,
      );
      expect(WidgetGoals.total, 4);
    }
  });

  // CA-V4-18: con el sueño estimado sin confirmar, Hoy no marca Sueño
  // cumplido; el widget tampoco, aunque las horas estimadas alcancen la meta.
  testWidgets(
      'sueño estimado sin confirmar: el widget no lo cuenta, igual '
      'que Hoy', (tester) async {
    for (final sinConfirmar in [true, false]) {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: pillarOverrides(
            sleep: const Duration(hours: 8),
            sleepUnconfirmed: sinConfirmar,
          ),
          child: MaterialApp(
            home: Scaffold(
              body: DashboardPillarsRow(
                selectedPillar: null,
                onSelectPillar: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final hoy = tester
          .widgetList<PillarRing>(find.byType(PillarRing))
          .firstWhere((r) => r.label == 'Sueño')
          .completed;
      final widgetSleep = ProviderScope.containerOf(
        tester.element(find.byType(DashboardPillarsRow)),
      ).read(widgetGoalChecksProvider).sleep;

      final reason = 'sinConfirmar=$sinConfirmar';
      expect(hoy, !sinConfirmar, reason: reason);
      expect(widgetSleep, hoy, reason: reason);
    }
  });
}
