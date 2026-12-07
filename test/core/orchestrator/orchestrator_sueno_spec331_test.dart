// SPEC-331 (ronda 3) — el aviso "Dormiste poco" (`sleep_insufficient`) no se
// activa con un estimado del horario que la persona no confirmó: no es una
// noche medida ni registrada. Con Apple Health, manual o estimado confirmado
// sigue funcionando como siempre.

import 'package:elena_app/src/core/engine/metabolic_state.dart';
import 'package:elena_app/src/core/engine/metabolic_state_provider.dart';
import 'package:elena_app/src/core/orchestrator/orchestrator_engine.dart';
import 'package:elena_app/src/core/orchestrator/orchestrator_provider.dart';
import 'package:elena_app/src/features/streak/application/streak_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../features/sleep/support/sleep_harness.dart';

class _StreakFalso extends StateNotifier<StreakState>
    implements StreakNotifier {
  _StreakFalso() : super(const StreakState());
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Estado con sueño deficiente (5 h, calidad 0,3), listo para el orquestador.
MetabolicState _estadoConPocoSueno() => MetabolicState(
      fastingHours: 0.5,
      glycogenLevel: 0.7,
      circadianAlignment: 1.0,
      sleepQuality: 0.3,
      exerciseLoad: 0.0,
      glycemicLoad: 0.0,
      hydrationLevel: 0.5,
      metabolicCoherence: 0.9,
      fastingHoursRaw: 10,
      sleepHoursRaw: 5,
      exerciseMinutesRaw: 0,
      nutritionScoreRaw: 0,
      weeklyAdherence: 0.7,
      lastMealTime: DateTime(2026, 12, 2, 19),
      timestamp: DateTime(2026, 12, 3, 12),
    );

bool _avisaDormistePoco(List<dynamic> recs) =>
    recs.any((r) => r.id == 'sleep_insufficient');

void main() {
  group('Motor: sleep_insufficient', () {
    test('sueño deficiente medido o confirmado: el aviso sale (como siempre)',
        () {
      final r = OrchestratorEngine.calculate(
        state: _estadoConPocoSueno(),
        user: usuarioDeSueno(),
        streak: const StreakState(),
      );
      expect(_avisaDormistePoco(r.recommendations), isTrue);
    });

    test('estimado sin confirmar: el aviso NO sale', () {
      final r = OrchestratorEngine.calculate(
        state: _estadoConPocoSueno(),
        user: usuarioDeSueno(),
        streak: const StreakState(),
        sleepEstimateUnconfirmed: true,
      );
      expect(_avisaDormistePoco(r.recommendations), isFalse);
    });
  });

  group('orchestratorProvider lee la marca del sueño', () {
    Future<SleepHarness> montar({required DateTime reloj}) async {
      final h = await SleepHarness.montar(
        reloj: reloj,
        extraOverrides: [
          metabolicStateProvider.overrideWithValue(_estadoConPocoSueno()),
          streakProvider.overrideWith((ref) => _StreakFalso()),
        ],
      );
      addTearDown(h.cerrar);
      return h;
    }

    test('con el estimado sin confirmar de esta mañana: sin aviso', () async {
      final h = await montar(reloj: DateTime(2026, 12, 3, 12));
      expect(h.estado.isEstimateUnconfirmed, isTrue);
      final r = h.container.read(orchestratorProvider);
      expect(_avisaDormistePoco(r.recommendations), isFalse);
    });

    test('con el estimado confirmado: el aviso sale', () async {
      final h = await montar(reloj: DateTime(2026, 12, 3, 12));
      await h.notifier.confirmManualWakeUp();
      await h.asentar();
      expect(h.estado.isEstimateUnconfirmed, isFalse);
      final r = h.container.read(orchestratorProvider);
      expect(_avisaDormistePoco(r.recommendations), isTrue);
    });
  });
}
