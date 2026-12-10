// SPEC-326 — Construcción del snapshot (pura, con `now` inyectado) y su
// contrato de datos. Cubre E0 a E7, CA-5, CA-7, CA-9, CA-10 y CA-17.

import 'dart:convert';

import 'package:elena_app/src/core/services/metabolic_day_reminders.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

const _goals = WidgetGoals(
  sleep: true,
  water: false,
  exercise: true,
  meals: false,
);

WidgetSnapshot _build({
  required DateTime now,
  bool signedIn = true,
  int hours = 16,
  bool fasting = false,
  DateTime? anchor,
  DateTime? cycle,
  WidgetGoals goals = _goals,
  WidgetProgress? progress,
}) =>
    buildWidgetSnapshot(
      now: now,
      signedIn: signedIn,
      protocolHours: hours,
      fastingActive: fasting,
      fastingAnchor: anchor,
      cycleStartedAt: cycle,
      goals: goals,
      progress: progress,
    );

WidgetDisplay _at(WidgetSnapshot s, DateTime now) =>
    resolveWidgetDisplay(s, now: now);

void main() {
  // Un ayuno 16:8 que empieza el lunes 30-nov-2026 a las 8:00 p. m.
  final start = DateTime(2026, 11, 30, 20);
  final target = start.add(const Duration(hours: 16)); // 12:00 m. del martes
  final windowEnd = start.add(const Duration(hours: 24)); // 8:00 p. m.
  final closeDay = windowEnd.add(const Duration(minutes: 30));

  group('Estados', () {
    test('E0: sin sesión', () {
      final s = _build(now: start, signedIn: false);
      expect(s.kind, WidgetSnapshotKind.signedOut);
      expect(_at(s, start).state, WidgetState.e0SignedOut);
    });

    test('E1: ayunando antes de la meta, con tiempo y metas', () {
      final now = start.add(const Duration(hours: 3));
      final s = _build(now: now, fasting: true, anchor: start, cycle: start);
      expect(s.kind, WidgetSnapshotKind.fasting);
      expect(s.fastStartAt, start);
      expect(s.fastTargetAt, target);
      expect(_at(s, now).state, WidgetState.e1Fasting);
      expect(_at(s, now).goalsVisible, isTrue);
    });

    test('E2: meta cumplida sin terminar el ayuno sigue contando', () {
      final s = _build(
        now: start,
        fasting: true,
        anchor: start,
        cycle: start,
      );
      expect(_at(s, target.subtract(const Duration(seconds: 1))).state,
          WidgetState.e1Fasting);
      expect(_at(s, target).state, WidgetState.e2GoalReached);
      expect(_at(s, target.add(const Duration(hours: 5))).state,
          WidgetState.e2GoalReached);
    });

    test('E3: ventana abierta con el fin estimado de la ventana', () {
      // Terminó el ayuno a las 12:00 m. del martes.
      final now = target.add(const Duration(minutes: 5));
      final s = _build(now: now, anchor: target, cycle: start);
      expect(s.kind, WidgetSnapshotKind.window);
      expect(s.windowEndAt, windowEnd);
      expect(_at(s, now).state, WidgetState.e3WindowOpen);
    });

    test('E4: "Cierra tu día" en la misma hora que el aviso (CA-5)', () {
      final now = target.add(const Duration(minutes: 5));
      final s = _build(now: now, anchor: target, cycle: start);
      // El plan del aviso 311, pedido antes de que llegue la hora.
      final plan = MetabolicDayReminders.plan(
        isFasting: false,
        anchor: target,
        targetHours: 16,
        wakeHour: 6,
        wakeMinute: 0,
        now: now,
      );
      expect(plan.closeDayAt, isNotNull);
      expect(s.closeDayAt, plan.closeDayAt);
      expect(
          _at(s, plan.closeDayAt!.subtract(const Duration(seconds: 1))).state,
          WidgetState.e3WindowOpen);
      expect(_at(s, plan.closeDayAt!).state, WidgetState.e4CloseDay);
    });

    test('E4 también ocurre con el ayuno activo y la ventana ya cerrada (CA-5)',
        () {
      final plan = MetabolicDayReminders.plan(
        isFasting: true,
        anchor: start,
        targetHours: 16,
        wakeHour: 6,
        wakeMinute: 0,
        now: start,
      );
      final s = _build(now: start, fasting: true, anchor: start, cycle: start);
      expect(s.closeDayAt, plan.closeDayAt);
      expect(s.closeDayAt, closeDay);
    });

    test('E5: protocolo con ayuno y ningún ciclo abierto', () {
      final s = _build(now: start);
      expect(s.kind, WidgetSnapshotKind.noDay);
      expect(_at(s, start).state, WidgetState.e5NoDay);
    });

    test('E6: protocolo "Ninguno" nunca trae línea de ayuno', () {
      final s = _build(
        now: start,
        hours: 0,
        fasting: true, // ni con un ayuno viejo colgado
        anchor: start,
        cycle: start,
      );
      expect(s.kind, WidgetSnapshotKind.noFast);
      expect(s.fastStartAt, isNull);
      expect(s.fastTargetAt, isNull);
      expect(_at(s, start).state, WidgetState.e6NoFast);
    });

    test('E7: pasadas 50 h del inicio del ciclo sin escribir (CA-7)', () {
      final s = _build(now: start, fasting: true, anchor: start, cycle: start);
      final at50 = start.add(const Duration(hours: 50));
      expect(_at(s, at50.subtract(const Duration(seconds: 1))).state,
          WidgetState.e2GoalReached);
      expect(_at(s, at50).state, WidgetState.e7Stale);
      expect(_at(s, at50).goalsVisible, isFalse);
    });

    test('E7 se mide desde el inicio del ciclo, no del ayuno', () {
      final cycleStart = start.subtract(const Duration(hours: 10));
      final s = _build(
        now: start,
        fasting: true,
        anchor: start,
        cycle: cycleStart,
      );
      expect(s.staleAt, cycleStart.add(const Duration(hours: 50)));
    });

    test('día abierto sin hora de fin de ayuno: E4 sin metas', () {
      final s = _build(now: start, cycle: start); // anchor null
      expect(s.kind, WidgetSnapshotKind.closeDay);
      expect(_at(s, start).state, WidgetState.e4CloseDay);
      expect(_at(s, start).goalsVisible, isFalse);
    });
  });

  group('Metas: vigencia por día metabólico (CA-9, CA-10)', () {
    test('con ciclo abierto, se ocultan en closeDayAt (CA-9)', () {
      final s = _build(now: start, fasting: true, anchor: start, cycle: start);
      expect(s.metasValidUntil, closeDay);
      expect(_at(s, closeDay.subtract(const Duration(seconds: 1))).goalsVisible,
          isTrue);
      expect(_at(s, closeDay).goalsVisible, isFalse);
    });

    test('pasar la medianoche con el ciclo abierto NO reinicia las metas', () {
      final s = _build(now: start, fasting: true, anchor: start, cycle: start);
      final afterMidnight = DateTime(2026, 12, 1, 0, 30);
      expect(afterMidnight.isAfter(start), isTrue);
      expect(_at(s, afterMidnight).goalsVisible, isTrue);
      expect(s.goals, _goals);
    });

    test('sin ciclo abierto, valen hasta las 00:00 siguientes (CA-10)', () {
      final now = DateTime(2026, 12, 3, 15, 20);
      final s = _build(now: now); // E5
      expect(s.metasValidUntil, DateTime(2026, 12, 4));
      expect(_at(s, DateTime(2026, 12, 3, 23, 59, 59)).goalsVisible, isTrue);
      expect(_at(s, DateTime(2026, 12, 4)).goalsVisible, isFalse);
    });

    test('protocolo "Ninguno" también vence a medianoche (CA-10)', () {
      final now = DateTime(2026, 12, 3, 23, 50);
      final s = _build(now: now, hours: 0);
      expect(s.metasValidUntil, DateTime(2026, 12, 4));
    });

    test('la medianoche sigue la zona de `now` (UTC o local)', () {
      final utc = DateTime.utc(2026, 12, 3, 15);
      expect(_build(now: utc).metasValidUntil, DateTime.utc(2026, 12, 4));
      // El ayuno es un instante absoluto: no depende de la zona.
      final a = _build(
        now: utc,
        fasting: true,
        anchor: DateTime.utc(2026, 12, 3, 12),
        cycle: DateTime.utc(2026, 12, 3, 12),
      );
      final b = _build(
        now: utc.toLocal(),
        fasting: true,
        anchor: DateTime.utc(2026, 12, 3, 12).toLocal(),
        cycle: DateTime.utc(2026, 12, 3, 12).toLocal(),
      );
      expect(a.fastStartAt!.millisecondsSinceEpoch,
          b.fastStartAt!.millisecondsSinceEpoch);
      expect(a.closeDayAt!.millisecondsSinceEpoch,
          b.closeDayAt!.millisecondsSinceEpoch);
    });
  });

  group('Dos ciclos el mismo día', () {
    test('al iniciar otro ayuno vuelve a E1 con la hora nueva y metas en 0',
        () {
      final first =
          _build(now: start, fasting: true, anchor: start, cycle: start);
      final secondStart = start.add(const Duration(hours: 26));
      final second = _build(
        now: secondStart,
        fasting: true,
        anchor: secondStart,
        cycle: secondStart,
        goals: WidgetGoals.none,
      );
      expect(first.fastStartAt, start);
      expect(second.fastStartAt, secondStart);
      expect(_at(second, secondStart).state, WidgetState.e1Fasting);
      expect(second.goals!.done, 0);
    });
  });

  group('Ajuste de ocultar (CA-14)', () {
    final s = _build(now: start, fasting: true, anchor: start, cycle: start);

    test('activado y bloqueado: solo "Desbloquea para ver tu día"', () {
      final d = resolveWidgetDisplay(s,
          now: start, hideOnLock: true, deviceLocked: true);
      expect(d.state, WidgetState.hidden);
      expect(d.goalsVisible, isFalse);
    });

    test('activado y desbloqueado: se ven los datos', () {
      final d = resolveWidgetDisplay(s,
          now: start, hideOnLock: true, deviceLocked: false);
      expect(d.state, WidgetState.e1Fasting);
    });

    test('desactivado (por defecto): se ven los datos aunque esté bloqueado',
        () {
      final d = resolveWidgetDisplay(s, now: start, deviceLocked: true);
      expect(d.state, WidgetState.e1Fasting);
      expect(d.goalsVisible, isTrue);
    });
  });

  group('Metas (WidgetGoals)', () {
    test('cuenta X de N con las 16 combinaciones (CA-8)', () {
      for (var m = 0; m < 16; m++) {
        final g = WidgetGoals(
          sleep: m & 1 != 0,
          water: m & 2 != 0,
          exercise: m & 4 != 0,
          meals: m & 8 != 0,
        );
        final expected =
            [m & 1, m & 2, m & 4, m & 8].where((b) => b != 0).length;
        expect(g.done, expected, reason: 'combinación $m');
        expect(WidgetGoals.total, 4);
      }
    });
  });

  group('Contrato de datos (CA-17)', () {
    final all = <WidgetSnapshot>[
      WidgetSnapshot.signedOut,
      _build(now: start, fasting: true, anchor: start, cycle: start),
      _build(now: start, anchor: target, cycle: start),
      _build(now: start, cycle: start),
      _build(now: start),
      _build(now: start, hours: 0),
    ];

    test('solo se escriben los campos permitidos y la versión', () {
      for (final s in all) {
        final json = s.toJson();
        expect(WidgetSnapshot.allowedKeys.containsAll(json.keys), isTrue,
            reason: 'llaves: ${json.keys}');
        expect(json['v'], kWidgetSnapshotVersion);
        // Metas: solo 4 booleanos.
        final g = json['goals'];
        if (g != null) {
          expect(
              (g as Map).keys.toSet(), {'sleep', 'water', 'exercise', 'meals'});
          expect(g.values.every((v) => v is bool), isTrue);
        }
        // Instantes: enteros (milisegundos), no texto con zona.
        for (final e in json.entries.where((e) => e.key.endsWith('Ms'))) {
          expect(e.value, isA<int>());
        }
      }
    });

    test('ida y vuelta por JSON conserva el snapshot', () {
      for (final s in all) {
        expect(WidgetSnapshot.decode(s.encode()), s);
      }
    });

    test('versión desconocida, tipo desconocido o texto roto: E0 sin caerse',
        () {
      expect(WidgetSnapshot.decode(null), WidgetSnapshot.signedOut);
      expect(WidgetSnapshot.decode('no es json'), WidgetSnapshot.signedOut);
      expect(WidgetSnapshot.decode(jsonEncode({'v': 2, 'kind': 'fasting'})),
          WidgetSnapshot.signedOut);
      expect(WidgetSnapshot.decode(jsonEncode({'v': 1, 'kind': 'otro'})),
          WidgetSnapshot.signedOut);
    });

    test('dos snapshots iguales dan el mismo texto', () {
      final a = _build(now: start, fasting: true, anchor: start, cycle: start);
      final b = _build(now: start, fasting: true, anchor: start, cycle: start);
      expect(a.encode(), b.encode());
    });
  });

  group('Avance por pilar (V4, CA-V4-1, CA-V4-2)', () {
    const progress = WidgetProgress(
      sleep: WidgetPillarAmount(cur: 400, goal: 480),
      water: WidgetPillarAmount(cur: 1250, goal: 2500),
      exercise: WidgetPillarAmount(cur: 20, goal: 30),
      meals: WidgetPillarAmount(cur: 1, goal: 2),
    );
    const estimated = WidgetProgress(
      sleep: WidgetPillarAmount(cur: 480, goal: 480, estimated: true),
      water: WidgetPillarAmount(cur: 0, goal: 2500),
      exercise: WidgetPillarAmount(cur: 0, goal: 20),
      meals: WidgetPillarAmount(cur: 0, goal: 2),
    );

    test('el snapshot lleva progress con las unidades de la tabla', () {
      final s = _build(
        now: start,
        fasting: true,
        anchor: start,
        cycle: start,
        progress: progress,
      );
      final json = s.toJson();
      expect(json['progress'], {
        'sleep': {'cur': 400, 'goal': 480},
        'water': {'cur': 1250, 'goal': 2500},
        'exercise': {'cur': 20, 'goal': 30},
        'meals': {'cur': 1, 'goal': 2},
      });
      expect(json['v'], 1);
    });

    test('progress viaja en todos los estados con metas', () {
      for (final s in [
        _build(
            now: start,
            fasting: true,
            anchor: start,
            cycle: start,
            progress: progress),
        _build(now: start, anchor: target, cycle: start, progress: progress),
        _build(now: start, cycle: start, progress: progress),
        _build(now: start, progress: progress),
        _build(now: start, hours: 0, progress: progress),
      ]) {
        expect(s.progress, progress, reason: '${s.kind}');
      }
    });

    test('sin sesión no se escribe progress', () {
      final s = _build(now: start, signedIn: false, progress: progress);
      expect(s.toJson().containsKey('progress'), isFalse);
      expect(s.progress, isNull);
    });

    test('sin progress (o vacío) la llave no se escribe', () {
      expect(_build(now: start).toJson().containsKey('progress'), isFalse);
      final vacio = _build(now: start, progress: WidgetProgress.none);
      expect(vacio.toJson().containsKey('progress'), isFalse);
    });

    test('est se escribe solo con true y nunca como false', () {
      final json = _build(now: start, progress: estimated).toJson();
      final p = json['progress'] as Map;
      expect((p['sleep'] as Map)['est'], true);
      for (final k in ['water', 'exercise', 'meals']) {
        expect((p[k] as Map).containsKey('est'), isFalse, reason: k);
      }
      final raw = jsonEncode(_build(now: start, progress: progress).toJson());
      expect(raw, isNot(contains('"est"')));
    });

    test('CA-17: las llaves internas están en la lista cerrada', () {
      for (final pr in [progress, estimated]) {
        final p = _build(now: start, progress: pr).toJson()['progress'] as Map;
        expect(WidgetProgress.pillarKeys.containsAll(p.keys), isTrue);
        for (final v in p.values) {
          expect(WidgetPillarAmount.progressKeys.containsAll((v as Map).keys),
              isTrue);
          expect(v.values.every((x) => x is int || x == true), isTrue);
        }
      }
    });

    test('ida y vuelta por JSON conserva progress', () {
      for (final pr in [progress, estimated]) {
        final s = _build(now: start, cycle: start, progress: pr);
        expect(WidgetSnapshot.decode(s.encode()).progress, pr);
        expect(WidgetSnapshot.decode(s.encode()), s);
      }
    });

    WidgetSnapshot decodeWith(Object? progressJson) => WidgetSnapshot.decode(
          jsonEncode({
            'v': 1,
            'kind': 'noFast',
            'metasValidUntilMs': 1,
            'goals': {
              'sleep': false,
              'water': false,
              'exercise': false,
              'meals': false,
            },
            'progress': progressJson,
          }),
        );

    test('un payload sin progress sigue leyéndose (build 100)', () {
      final s = WidgetSnapshot.decode(jsonEncode({
        'v': 1,
        'kind': 'noFast',
        'goals': {'sleep': true, 'water': false, 'exercise': false},
      }));
      expect(s.kind, WidgetSnapshotKind.noFast);
      expect(s.progress, isNull);
      expect(s.goals!.sleep, isTrue);
    });

    test('un pilar faltante o no válido se descarta; los demás se conservan',
        () {
      final s = decodeWith({
        'sleep': {'cur': true, 'goal': 480},
        'water': {'cur': 1250, 'goal': 2500},
        'exercise': {'cur': 1.5, 'goal': 30},
        'meals': {'cur': 1, 'goal': '2'},
      });
      expect(s.progress!.sleep, isNull);
      expect(s.progress!.exercise, isNull);
      expect(s.progress!.meals, isNull);
      expect(
          s.progress!.water, const WidgetPillarAmount(cur: 1250, goal: 2500));
    });

    test('negativo, meta 0 y est distinto de true no son válidos', () {
      for (final bad in [
        {'cur': -1, 'goal': 480},
        {'cur': 10, 'goal': 0},
        {'cur': 10, 'goal': -5},
        {'cur': 10, 'goal': 480, 'est': false},
        {'cur': 10, 'goal': 480, 'est': 1},
        {'cur': 10, 'goal': 480, 'est': 'true'},
        {'cur': 10},
      ]) {
        expect(WidgetPillarAmount.fromJson(bad), isNull, reason: '$bad');
      }
      expect(
        WidgetPillarAmount.fromJson({'cur': 0, 'goal': 480, 'est': true}),
        const WidgetPillarAmount(cur: 0, goal: 480, estimated: true),
      );
    });

    test('progress que no es un objeto no rompe nada ni da E0', () {
      for (final bad in [
        'x',
        3,
        [1],
        null
      ]) {
        final s = decodeWith(bad);
        expect(s.kind, WidgetSnapshotKind.noFast, reason: '$bad');
        expect(s.progress, isNull);
      }
    });
  });
}
