// SPEC-326: regla del check verde de cada pilar de Hoy, extraída tal cual de
// `DashboardPillarsRow` para que el widget del iPhone cuente las metas con
// EXACTAMENTE la misma regla (CA-8). Dart puro: sin Flutter ni plataforma.
//
// Esta extracción no cambia el comportamiento de Hoy; lo protege
// `dashboard_pillars_row_checks_test.dart`.

class PillarChecks {
  PillarChecks._();

  /// Sueño: hay un registro del ciclo y sus horas ENTERAS alcanzan la meta
  /// de "Mis objetivos" (7 h 59 min con meta de 8 h no cuenta).
  ///
  /// SPEC-331 / CA-V4-18: si el sueño es un estimado del horario del perfil
  /// que la persona no confirmó ([estimateUnconfirmed]), no cuenta como
  /// cumplido aunque sus horas alcancen la meta.
  static bool sleep({
    required Duration? cycleSleepDuration,
    required double goalHours,
    bool estimateUnconfirmed = false,
  }) =>
      cycleSleepDuration != null &&
      !estimateUnconfirmed &&
      cycleSleepDuration.inHours >= goalHours;

  /// Agua: la bandera `isGoalReached` del estado de hidratación.
  static bool hydration({required bool goalReached}) => goalReached;

  /// Ejercicio: minutos del ciclo >= meta, con la meta recortada a 1..240.
  static bool exercise({
    required int todayMinutes,
    required int goalMinutes,
  }) =>
      todayMinutes >= goalMinutes.clamp(1, 240);

  /// Comidas: registradas >= planeadas.
  static bool meals({required int logged, required int planned}) =>
      logged >= planned;
}
