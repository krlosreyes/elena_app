// SPEC-326 CA-8 — Las 32 combinaciones (16 de las 4 metas, con y sin sueño
// estimado sin confirmar): "X de N" del widget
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
  testWidgets('32 combinaciones: el widget cuenta lo mismo que Hoy',
      (tester) async {
    for (var m = 0; m < 32; m++) {
      final sleepUnconfirmed = m >= 16;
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
            sleepUnconfirmed: sleepUnconfirmed,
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
      final widgetGoals = container.read(widgetGoalChecksProvider).$1;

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
      ).read(widgetGoalChecksProvider).$1.sleep;

      final reason = 'sinConfirmar=$sinConfirmar';
      expect(hoy, !sinConfirmar, reason: reason);
      expect(widgetSleep, hoy, reason: reason);
    }
  });

  // CA-V4-3: `cur`, `goal` y `est` salen de los mismos valores que el ✓.
  group('avance (V4)', () {
    WidgetProgress progressOf({
      Duration? sleep,
      double sleepGoal = 8,
      bool sleepUnconfirmed = false,
      double waterLiters = 0,
      double waterGoalLiters = 2.5,
      bool waterReached = false,
      int exerciseMinutes = 0,
      int exerciseGoal = 20,
      int meals = 0,
      int targetMeals = 3,
    }) {
      final container = ProviderContainer(
        overrides: pillarOverrides(
          sleep: sleep,
          sleepGoal: sleepGoal,
          sleepUnconfirmed: sleepUnconfirmed,
          waterLiters: waterLiters,
          waterGoalLiters: waterGoalLiters,
          hydrationReached: waterReached,
          exerciseMinutes: exerciseMinutes,
          exerciseGoal: exerciseGoal,
          meals: meals,
          targetMeals: targetMeals,
        ),
      );
      addTearDown(container.dispose);
      return container.read(widgetGoalChecksProvider).$2;
    }

    test('unidades de la tabla del contrato', () {
      final p = progressOf(
        sleep: const Duration(hours: 6, minutes: 40),
        sleepGoal: 7.5,
        waterLiters: 1.25,
        waterGoalLiters: 2.5,
        exerciseMinutes: 20,
        exerciseGoal: 30,
        meals: 1,
        targetMeals: 2,
      );
      expect(p.sleep, const WidgetPillarAmount(cur: 400, goal: 450));
      expect(p.water, const WidgetPillarAmount(cur: 1250, goal: 2500));
      expect(p.exercise, const WidgetPillarAmount(cur: 20, goal: 30));
      expect(p.meals, const WidgetPillarAmount(cur: 1, goal: 2));
    });

    test('la meta de ejercicio se recorta a 1..240, como el ✓', () {
      expect(progressOf(exerciseGoal: 500).exercise!.goal, 240);
      expect(progressOf(exerciseGoal: 0).exercise!.goal, 1);
    });

    test(
        'el agua pasa a ml con redondeo (no trunca el ruido de la coma '
        'flotante)', () {
      final p = progressOf(waterLiters: 0.1 + 0.2, waterGoalLiters: 2.45);
      expect(p.water, const WidgetPillarAmount(cur: 300, goal: 2450));
    });

    test('sueño sin ningún dato: no hay progress.sleep', () {
      expect(progressOf(sleep: null).sleep, isNull);
    });

    test('estimado sin confirmar: est = true, con las horas del estimado', () {
      final p = progressOf(
        sleep: const Duration(hours: 8),
        sleepUnconfirmed: true,
      );
      expect(p.sleep,
          const WidgetPillarAmount(cur: 480, goal: 480, estimated: true));
      expect(p.sleep!.toJson().containsKey('est'), isTrue);
    });

    test('registro, manual o Apple Health: sin est', () {
      final p = progressOf(sleep: const Duration(hours: 8));
      expect(p.sleep, const WidgetPillarAmount(cur: 480, goal: 480));
      expect(p.sleep!.toJson().containsKey('est'), isFalse);
    });

    test('la meta de sueño se redondea al minuto, no se trunca', () {
      expect(
          progressOf(sleep: const Duration(hours: 1), sleepGoal: 7.99)
              .sleep!
              .goal,
          479);
    });

    test('el ✓ y el avance salen del mismo provider', () {
      final container = ProviderContainer(
        overrides: pillarOverrides(
          sleep: const Duration(hours: 8),
          sleepUnconfirmed: true,
        ),
      );
      addTearDown(container.dispose);
      final (goals, progress) = container.read(widgetGoalChecksProvider);
      expect(goals.sleep, isFalse);
      expect(progress.sleep!.estimated, isTrue);
    });
  });
}
