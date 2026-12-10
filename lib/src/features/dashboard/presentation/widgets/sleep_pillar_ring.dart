// SPEC-331 — anillo del pilar Sueño de la fila "Tu día", extraído de
// `dashboard_pillars_row.dart` sin cambiar su comportamiento para poder
// probarlo con solo tres providers (el resto de la fila necesita seis
// notifiers con Firestore).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:elena_app/src/features/dashboard/domain/pillar_checks.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/pillar_ring.dart';
import 'package:elena_app/src/features/goals/application/pillar_goal_providers.dart';
import 'package:elena_app/src/features/sleep/application/sleep_notifier.dart';

class SleepPillarRing extends ConsumerWidget {
  const SleepPillarRing({
    super.key,
    required this.isSelected,
    required this.isStreakAnchor,
    required this.onTap,
  });

  final bool isSelected;
  final bool isStreakAnchor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // SPEC-175 (2026-06-04): la regla "el sleep pertenece al ciclo"
    // vive en `currentCycleSleepProvider`. Si no pertenece, devuelve
    // null y el ring queda en 0. La regla canónica es:
    //   wokeUp ∈ [startedAt - 18h, startedAt)
    // Histórico: SPEC-149.2.bugfix2 introdujo la ventana 18h previas;
    // SPEC-149.2.bugfix3 agregó el límite superior `< startedAt` para
    // que el sleep post-startedAt no contara al ciclo recién abierto;
    // SPEC-175 movió la lógica a un provider derivado limpio.
    final cycleSleep = ref.watch(currentCycleSleepProvider);
    // BUGFIX objetivos: meta de sueño desde "Mis objetivos" (SoT) con
    // fallback a 8h. Antes el progreso usaba 8h y el completado 7h hardcoded;
    // ahora ambos siguen el objetivo del usuario.
    final sleepTargetH = ref.watch(effectiveSleepGoalProvider);
    // SPEC-331 (P4, ronda 3): el estimado sin confirmar no se presenta como
    // avance: el anillo queda vacío y sin porcentaje (igual que el pilar, que
    // muestra "Horas estimadas" sin barra), y tampoco marca el pilar como
    // cumplido (igual que la racha y el puntaje).
    final sleepEstimateUnconfirmed =
        ref.watch(cycleSleepIsUnconfirmedEstimateProvider);
    final sleepProgress = cycleSleep == null || sleepEstimateUnconfirmed
        ? 0.0
        : (cycleSleep.duration.inMinutes / (sleepTargetH * 60)).clamp(0.0, 1.0);
    // SPEC-326: la regla del check vive en `PillarChecks` (la comparte el
    // widget del iPhone). Un estimado sin confirmar no cuenta como horas.
    final sleepCompleted = PillarChecks.sleep(
      cycleSleepDuration:
          sleepEstimateUnconfirmed ? null : cycleSleep?.duration,
      goalHours: sleepTargetH,
    );

    return PillarRing(
      icon: Icons.nightlight_round,
      color: const Color(0xFF818CF8),
      progress: sleepProgress,
      label: 'Sueño',
      compact: true,
      isSelected: isSelected,
      completed: sleepCompleted,
      showPercent: !sleepEstimateUnconfirmed,
      isStreakAnchor: isStreakAnchor,
      onTap: onTap,
    );
  }
}
