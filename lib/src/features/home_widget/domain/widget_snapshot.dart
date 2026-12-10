// SPEC-326: contrato de datos entre la app (Dart) y la extensión WidgetKit
// (Swift). Valor puro: sin Flutter, sin plataforma, sin reloj.
//
// El snapshot es lo ÚNICO que el widget lee del teléfono. Solo contiene el
// estado, las horas (instantes absolutos en milisegundos), las 4 metas del
// día (sí/no) y, desde la V4, el avance de cada meta (enteros: minutos, ml o
// conteos, con su meta). Nunca nombre, correo, peso, IMR, % de grasa, glucosa,
// diagnósticos ni respuestas del cribado (sección 6 de la SPEC, CA-17).
//
// El widget no calcula nada de salud: solo compara fechas contra estos
// instantes. La lógica vive en Dart y se prueba aquí; el archivo
// `ios/ElenaWidgetTests/Fixtures/widget_cases.json` fija los mismos casos
// para la prueba Swift.

import 'dart:convert';

import 'package:elena_app/src/core/services/metabolic_day_reminders.dart';
import 'package:elena_app/src/features/metabolic_cycle/domain/metabolic_cycle_resolver.dart'
    show kAbsoluteCycleLimit;

/// Versión del contrato. Si Swift recibe otra, muestra E0 sin caerse.
/// Cambiarla exige un ADR (docs/adr/0001-app-group-y-contrato-widget.md).
const int kWidgetSnapshotVersion = 1;

/// Tipo base del día cuando se escribió el snapshot. Los cambios con el
/// paso del tiempo (E2, E4, E7) los resuelve [resolveWidgetDisplay] contra
/// los instantes del snapshot.
enum WidgetSnapshotKind {
  /// Sin sesión o nunca se escribió nada (E0).
  signedOut('signedOut'),

  /// Ayuno activo (E1 o E2 según la hora).
  fasting('fasting'),

  /// Ayuno terminado con el día abierto (E3, luego E4).
  window('window'),

  /// Día abierto sin horas de ventana conocidas (E4).
  closeDay('closeDay'),

  /// Protocolo con ayuno y ningún ciclo abierto (E5).
  noDay('noDay'),

  /// Protocolo "Ninguno" (E6).
  noFast('noFast');

  const WidgetSnapshotKind(this.wire);

  /// Nombre estable en el JSON.
  final String wire;

  static WidgetSnapshotKind? fromWire(Object? v) {
    for (final k in values) {
      if (k.wire == v) return k;
    }
    return null;
  }
}

/// Las 4 metas de "Metas de hoy", en el orden de Hoy: Sueño, Agua,
/// Ejercicio y Comidas. Cada una es `true` exactamente cuando Hoy muestra
/// su check verde (`PillarChecks`).
class WidgetGoals {
  const WidgetGoals({
    required this.sleep,
    required this.water,
    required this.exercise,
    required this.meals,
  });

  static const none =
      WidgetGoals(sleep: false, water: false, exercise: false, meals: false);

  /// N de "X de N".
  static const int total = 4;

  final bool sleep;
  final bool water;
  final bool exercise;
  final bool meals;

  /// X de "X de N".
  int get done => [sleep, water, exercise, meals].where((g) => g).length;

  Map<String, Object?> toJson() => {
        'sleep': sleep,
        'water': water,
        'exercise': exercise,
        'meals': meals,
      };

  static WidgetGoals? fromJson(Object? json) {
    if (json is! Map) return null;
    bool b(String k) => json[k] == true;
    return WidgetGoals(
      sleep: b('sleep'),
      water: b('water'),
      exercise: b('exercise'),
      meals: b('meals'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WidgetGoals &&
      other.sleep == sleep &&
      other.water == water &&
      other.exercise == exercise &&
      other.meals == meals;

  @override
  int get hashCode => Object.hash(sleep, water, exercise, meals);
}

/// Avance de un pilar para dibujar su anillo y su cifra (SPEC-326, V4).
/// Enteros en unidades fijas: minutos (sueño y ejercicio), ml (agua) o
/// conteo (comidas). El ✓ NO sale de aquí sino de [WidgetGoals].
class WidgetPillarAmount {
  const WidgetPillarAmount({
    required this.cur,
    required this.goal,
    this.estimated = false,
  });

  /// Lo que lleva el día, en la unidad del pilar. >= 0.
  final int cur;

  /// La meta, en la misma unidad. > 0.
  final int goal;

  /// Solo Sueño: las horas son el estimado del horario del perfil que la
  /// persona no confirmó (SPEC-331). Se escribe solo con `true`.
  final bool estimated;

  /// Llaves internas permitidas (CA-17).
  static const Set<String> progressKeys = {'cur', 'goal', 'est'};

  Map<String, Object?> toJson() => {
        'cur': cur,
        'goal': goal,
        if (estimated) 'est': true,
      };

  /// Lee un pilar; `null` si falta o trae valores no válidos (no entero,
  /// negativo, meta 0, `est` distinto de `true`). Nunca lanza.
  static WidgetPillarAmount? fromJson(Object? json) {
    if (json is! Map) return null;
    final cur = json['cur'];
    final goal = json['goal'];
    if (cur is! int || goal is! int || cur < 0 || goal <= 0) return null;
    final est = json['est'];
    if (json.containsKey('est') && est != true) return null;
    return WidgetPillarAmount(cur: cur, goal: goal, estimated: est == true);
  }

  @override
  bool operator ==(Object other) =>
      other is WidgetPillarAmount &&
      other.cur == cur &&
      other.goal == goal &&
      other.estimated == estimated;

  @override
  int get hashCode => Object.hash(cur, goal, estimated);

  @override
  String toString() =>
      'WidgetPillarAmount($cur/$goal${estimated ? ' est' : ''})';
}

/// Avance de los 4 pilares (SPEC-326, V4). Cada uno es opcional: si falta o
/// no es válido, el widget dibuja ese pilar como en el build 100.
class WidgetProgress {
  const WidgetProgress({this.sleep, this.water, this.exercise, this.meals});

  static const none = WidgetProgress();

  final WidgetPillarAmount? sleep;
  final WidgetPillarAmount? water;
  final WidgetPillarAmount? exercise;
  final WidgetPillarAmount? meals;

  /// Llaves de pilar permitidas (CA-17).
  static const Set<String> pillarKeys = {'sleep', 'water', 'exercise', 'meals'};

  bool get isEmpty =>
      sleep == null && water == null && exercise == null && meals == null;

  Map<String, Object?> toJson() => {
        if (sleep != null) 'sleep': sleep!.toJson(),
        if (water != null) 'water': water!.toJson(),
        if (exercise != null) 'exercise': exercise!.toJson(),
        if (meals != null) 'meals': meals!.toJson(),
      };

  static WidgetProgress? fromJson(Object? json) {
    if (json is! Map) return null;
    final p = WidgetProgress(
      sleep: WidgetPillarAmount.fromJson(json['sleep']),
      water: WidgetPillarAmount.fromJson(json['water']),
      exercise: WidgetPillarAmount.fromJson(json['exercise']),
      meals: WidgetPillarAmount.fromJson(json['meals']),
    );
    return p.isEmpty ? null : p;
  }

  @override
  bool operator ==(Object other) =>
      other is WidgetProgress &&
      other.sleep == sleep &&
      other.water == water &&
      other.exercise == exercise &&
      other.meals == meals;

  @override
  int get hashCode => Object.hash(sleep, water, exercise, meals);
}

class WidgetSnapshot {
  const WidgetSnapshot({
    required this.kind,
    this.fastStartAt,
    this.fastTargetAt,
    this.windowEndAt,
    this.closeDayAt,
    this.staleAt,
    this.metasValidUntil,
    this.goals,
    this.progress,
  });

  /// Sin datos de ninguna cuenta (E0).
  static const signedOut = WidgetSnapshot(kind: WidgetSnapshotKind.signedOut);

  final WidgetSnapshotKind kind;

  /// Inicio del ayuno activo (el widget cuenta el tiempo desde aquí).
  final DateTime? fastStartAt;

  /// Inicio + meta de horas: aquí pasa de E1 a E2.
  final DateTime? fastTargetAt;

  /// Fin estimado de la ventana de comida (`estimatedWindowEnd`).
  final DateTime? windowEndAt;

  /// Fin estimado + 30 min: la hora del aviso "Cierra tu día" (CA-5).
  final DateTime? closeDayAt;

  /// Inicio del ciclo + 50 h (`kAbsoluteCycleLimit`): desde aquí, E7.
  final DateTime? staleAt;

  /// Hasta cuándo valen las metas (CA-9: `closeDayAt`; CA-10: medianoche).
  final DateTime? metasValidUntil;

  final WidgetGoals? goals;

  /// Avance por pilar (V4). Opcional: sin él, el widget dibuja como el
  /// build 100.
  final WidgetProgress? progress;

  /// Campos que puede tener el JSON. Lo que no esté aquí no se escribe
  /// nunca (CA-17).
  static const Set<String> allowedKeys = {
    'v',
    'kind',
    'fastStartMs',
    'fastTargetMs',
    'windowEndMs',
    'closeDayMs',
    'staleMs',
    'metasValidUntilMs',
    'goals',
    'progress',
  };

  Map<String, Object?> toJson() {
    int ms(DateTime t) => t.millisecondsSinceEpoch;
    return {
      'v': kWidgetSnapshotVersion,
      'kind': kind.wire,
      if (fastStartAt != null) 'fastStartMs': ms(fastStartAt!),
      if (fastTargetAt != null) 'fastTargetMs': ms(fastTargetAt!),
      if (windowEndAt != null) 'windowEndMs': ms(windowEndAt!),
      if (closeDayAt != null) 'closeDayMs': ms(closeDayAt!),
      if (staleAt != null) 'staleMs': ms(staleAt!),
      if (metasValidUntil != null) 'metasValidUntilMs': ms(metasValidUntil!),
      if (goals != null) 'goals': goals!.toJson(),
      if (progress != null && !progress!.isEmpty)
        'progress': progress!.toJson(),
    };
  }

  /// Texto que se guarda en el App Group. El orden de las llaves es fijo,
  /// así que dos snapshots iguales dan el mismo texto (el escritor lo usa
  /// para no escribir si nada cambió, CA-13).
  String encode() => jsonEncode(toJson());

  /// Lee un snapshot. Versión desconocida, tipo desconocido o texto roto
  /// → E0 ([signedOut]); nunca lanza.
  static WidgetSnapshot decode(String? raw) {
    if (raw == null) return signedOut;
    try {
      final json = jsonDecode(raw);
      if (json is! Map || json['v'] != kWidgetSnapshotVersion) return signedOut;
      final kind = WidgetSnapshotKind.fromWire(json['kind']);
      if (kind == null) return signedOut;
      DateTime? at(String k) {
        final v = json[k];
        return v is int ? DateTime.fromMillisecondsSinceEpoch(v) : null;
      }

      return WidgetSnapshot(
        kind: kind,
        fastStartAt: at('fastStartMs'),
        fastTargetAt: at('fastTargetMs'),
        windowEndAt: at('windowEndMs'),
        closeDayAt: at('closeDayMs'),
        staleAt: at('staleMs'),
        metasValidUntil: at('metasValidUntilMs'),
        goals: WidgetGoals.fromJson(json['goals']),
        progress: WidgetProgress.fromJson(json['progress']),
      );
    } catch (_) {
      return signedOut;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is WidgetSnapshot && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}

/// Qué muestra el widget en un instante. E0 a E7 son los de la SPEC.
enum WidgetState {
  e0SignedOut('E0'),
  e1Fasting('E1'),
  e2GoalReached('E2'),
  e3WindowOpen('E3'),
  e4CloseDay('E4'),
  e5NoDay('E5'),
  e6NoFast('E6'),
  e7Stale('E7'),

  /// Solo si la persona activó "Ocultar mis datos" y el teléfono está
  /// bloqueado.
  hidden('HIDDEN');

  const WidgetState(this.code);
  final String code;
}

class WidgetDisplay {
  const WidgetDisplay({required this.state, required this.goalsVisible});

  final WidgetState state;

  /// `true`: se muestra "X de N". `false`: "Toca para registrar tu día"
  /// (metas vencidas) o no hay línea de metas (E0, E7, oculto).
  final bool goalsVisible;

  @override
  bool operator ==(Object other) =>
      other is WidgetDisplay &&
      other.state == state &&
      other.goalsVisible == goalsVisible;

  @override
  int get hashCode => Object.hash(state, goalsVisible);

  @override
  String toString() => 'WidgetDisplay(${state.code}, metas: $goalsVisible)';
}

/// Qué debe mostrar el widget en [now]. Es la regla que Swift repite
/// comparando fechas; los mismos casos se prueban en las dos lenguas.
WidgetDisplay resolveWidgetDisplay(
  WidgetSnapshot s, {
  required DateTime now,
  bool hideOnLock = false,
  bool deviceLocked = false,
}) {
  // Oculto: manda sobre todo lo demás (CA-14).
  if (hideOnLock && deviceLocked) {
    return const WidgetDisplay(state: WidgetState.hidden, goalsVisible: false);
  }
  if (s.kind == WidgetSnapshotKind.signedOut) {
    return const WidgetDisplay(
        state: WidgetState.e0SignedOut, goalsVisible: false);
  }

  final stale = s.staleAt;
  final hasDay = s.kind == WidgetSnapshotKind.fasting ||
      s.kind == WidgetSnapshotKind.window ||
      s.kind == WidgetSnapshotKind.closeDay;
  if (hasDay && stale != null && !now.isBefore(stale)) {
    return const WidgetDisplay(state: WidgetState.e7Stale, goalsVisible: false);
  }

  final validUntil = s.metasValidUntil;
  final goalsVisible =
      s.goals != null && validUntil != null && now.isBefore(validUntil);

  final WidgetState state;
  switch (s.kind) {
    case WidgetSnapshotKind.fasting:
      final target = s.fastTargetAt;
      state = (target != null && !now.isBefore(target))
          ? WidgetState.e2GoalReached
          : WidgetState.e1Fasting;
    case WidgetSnapshotKind.window:
      final close = s.closeDayAt;
      state = (close != null && !now.isBefore(close))
          ? WidgetState.e4CloseDay
          : WidgetState.e3WindowOpen;
    case WidgetSnapshotKind.closeDay:
      state = WidgetState.e4CloseDay;
    case WidgetSnapshotKind.noDay:
      state = WidgetState.e5NoDay;
    case WidgetSnapshotKind.noFast:
      state = WidgetState.e6NoFast;
    case WidgetSnapshotKind.signedOut:
      state = WidgetState.e0SignedOut;
  }
  return WidgetDisplay(state: state, goalsVisible: goalsVisible);
}

/// Instante de la próxima medianoche local después de [now] (CA-10). Usa la
/// zona de [now]: si es UTC, medianoche UTC.
DateTime nextMidnightAfter(DateTime now) => now.isUtc
    ? DateTime.utc(now.year, now.month, now.day + 1)
    : DateTime(now.year, now.month, now.day + 1);

/// Construye el snapshot a partir del estado de la app. Pura: `now` llega
/// de fuera. No calcula nada de salud: reutiliza `estimatedWindowEnd` y la
/// gracia de "Cierra tu día" de `MetabolicDayReminders`.
///
/// - [protocolHours] <= 0: protocolo "Ninguno" (E6).
/// - [fastingAnchor]: inicio del ayuno si [fastingActive]; si no, el momento
///   en que terminó (abrió la ventana). Es el mismo ancla que usa
///   `MetabolicDayReminders.plan`.
/// - [cycleStartedAt]: inicio del ciclo metabólico abierto (null = ninguno).
WidgetSnapshot buildWidgetSnapshot({
  required DateTime now,
  required bool signedIn,
  required int protocolHours,
  required bool fastingActive,
  required DateTime? fastingAnchor,
  required DateTime? cycleStartedAt,
  required WidgetGoals goals,
  WidgetProgress? progress,
}) {
  if (!signedIn) return WidgetSnapshot.signedOut;

  // Sin ciclo abierto (Ninguno o sin día iniciado): las metas valen hasta
  // las 00:00 siguientes (CA-10).
  final midnight = nextMidnightAfter(now);

  if (protocolHours <= 0) {
    return WidgetSnapshot(
      kind: WidgetSnapshotKind.noFast,
      metasValidUntil: midnight,
      goals: goals,
      progress: progress,
    );
  }

  DateTime closeFor(DateTime windowEnd) =>
      windowEnd.add(MetabolicDayReminders.closeGrace);

  if (fastingActive && fastingAnchor != null) {
    final windowEnd = MetabolicDayReminders.estimatedWindowEnd(
      isFasting: true,
      anchor: fastingAnchor,
      targetHours: protocolHours,
    )!;
    final close = closeFor(windowEnd);
    return WidgetSnapshot(
      kind: WidgetSnapshotKind.fasting,
      fastStartAt: fastingAnchor,
      fastTargetAt: fastingAnchor.add(Duration(hours: protocolHours)),
      windowEndAt: windowEnd,
      closeDayAt: close,
      staleAt: (cycleStartedAt ?? fastingAnchor).add(kAbsoluteCycleLimit),
      metasValidUntil: close,
      goals: goals,
      progress: progress,
    );
  }

  if (cycleStartedAt != null) {
    // Día abierto y sin ayuno en curso: ventana de comida.
    final stale = cycleStartedAt.add(kAbsoluteCycleLimit);
    if (fastingAnchor == null) {
      return WidgetSnapshot(
        kind: WidgetSnapshotKind.closeDay,
        staleAt: stale,
        goals: goals,
        progress: progress,
      );
    }
    final windowEnd = MetabolicDayReminders.estimatedWindowEnd(
      isFasting: false,
      anchor: fastingAnchor,
      targetHours: protocolHours,
    )!;
    final close = closeFor(windowEnd);
    return WidgetSnapshot(
      kind: WidgetSnapshotKind.window,
      windowEndAt: windowEnd,
      closeDayAt: close,
      staleAt: stale,
      metasValidUntil: close,
      goals: goals,
      progress: progress,
    );
  }

  return WidgetSnapshot(
    kind: WidgetSnapshotKind.noDay,
    metasValidUntil: midnight,
    goals: goals,
    progress: progress,
  );
}
