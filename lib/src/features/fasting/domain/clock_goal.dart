// SPEC-329 (B1, B2): la meta que usa el subtítulo del Reloj.
//
// Dominio puro: sin Flutter, Firebase ni Riverpod.

import 'package:elena_app/src/features/streak/domain/fasting_eligibility.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';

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

/// Tope del cribado de [user], en horas, para el Reloj; `null` si no hay un
/// tope en horas (ayuno bloqueado u OMAD). Solo decide qué meta anuncia el
/// Reloj: la pantalla no muestra ningún resultado del cribado, por eso vive
/// aquí y no en el widget.
int? clockScreeningCapHours(UserModel user) =>
    FastingEligibility.assess(user).maxHours;

/// `true` si el cribado le bloquea el ayuno a [user] (embarazo, trastorno
/// alimentario, bajo peso, menor de edad). Misma fuente que el botón de
/// iniciar y la alerta previa al sueño; vive aquí para que la capa de
/// aplicación del widget no consulte la elegibilidad por su cuenta.
bool clockScreeningBlocksFasting(UserModel user) =>
    FastingEligibility.assess(user).blocked;

/// Meta, en horas, que Hoy y el Reloj anuncian para [user] (SPEC-329, B10):
/// la menor entre el protocolo guardado ([protocolHours]) y el tope del
/// cribado. Sin usuario cargado todavía vale el protocolo.
///
/// Una sola fuente para que Hoy (cuenta regresiva, ventana abierta y día
/// metabólico) y el Reloj (subtítulo y celebración de hitos) no se contradigan.
int clockGoalHoursFor({required int protocolHours, UserModel? user}) =>
    clockGoalHours(
      protocolHours: protocolHours,
      capHours: user == null ? null : clockScreeningCapHours(user),
    );
