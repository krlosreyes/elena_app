// SPEC-329 (B1, B2): la meta que usa el subtítulo del Reloj.
//
// Dominio puro: sin Flutter, Firebase ni Riverpod.

import 'fasting_status.dart';

/// Meta del Reloj, en horas: la MENOR entre la del protocolo guardado y el
/// tope del cribado ([capHours], de `FastingEligibility.maxHours`).
///
/// Quien tiene guardado un protocolo más largo que su tope (por ejemplo, 20:4
/// guardado y un tope de 14:10 por diabetes medicada) no debe ver el hito de
/// 18 horas como si fuera su meta, ni esperar "Meta cumplida" a las 20 h.
/// Con [capHours] nulo (sin tope, o ayuno bloqueado) vale el protocolo.
int clockGoalHours({required int protocolHours, int? capHours}) =>
    capHours == null || protocolHours <= capHours ? protocolHours : capHours;

/// `true` si el hito de [next] queda en la meta o después de ella: en ese
/// caso el Reloj dice "Llegas a tu meta en…" y no anuncia un hito que la
/// persona no va a alcanzar con su protocolo.
bool nextMilestoneReachesGoal({
  required FastingPhase? next,
  required int goalHours,
}) =>
    next != null && next.startsAt >= Duration(hours: goalHours);
