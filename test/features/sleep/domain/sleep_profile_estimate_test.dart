// SPEC-331 — estimado del perfil (CA-4/5/8, casos borde) y huella del toque
// (P2, CA de registros viejos).

import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_profile_estimate.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_source.dart';
import 'package:flutter_test/flutter_test.dart';

const _noche = HorarioDeSueno(
    dormirHora: 22, dormirMinuto: 0, despertarHora: 6, despertarMinuto: 0);

void main() {
  group('estimadoDelPerfil', () {
    test('perfil 22:00 a 6:00 a las 5:59: la noche sigue en curso, no existe',
        () {
      expect(
          estimadoDelPerfil(horario: _noche, now: DateTime(2026, 12, 3, 5, 59)),
          isNull);
    });

    test('a las 6:00 existe: 22:00 de ayer a 6:00, 8 h, source estimated', () {
      final e =
          estimadoDelPerfil(horario: _noche, now: DateTime(2026, 12, 3, 6, 0))!;
      expect(e.fellAsleep, DateTime(2026, 12, 2, 22));
      expect(e.wokeUp, DateTime(2026, 12, 3, 6));
      expect(e.duration, const Duration(hours: 8));
      expect(e.source, SleepSource.estimated);
      expect(e.id, 'sleep_20261203');
    });

    test('sigue siendo el mismo toda la mañana y la tarde', () {
      final a =
          estimadoDelPerfil(horario: _noche, now: DateTime(2026, 12, 3, 6, 1))!;
      final b = estimadoDelPerfil(
          horario: _noche, now: DateTime(2026, 12, 3, 23, 59))!;
      expect(a.id, b.id);
      expect(a.wokeUp, b.wokeUp);
    });

    test('CA-8: perfil diurno 8:00 a 16:00: a las 16:00 existe, 8 h', () {
      const diurno = HorarioDeSueno(
          dormirHora: 8,
          dormirMinuto: 0,
          despertarHora: 16,
          despertarMinuto: 0);
      expect(
          estimadoDelPerfil(
              horario: diurno, now: DateTime(2026, 12, 3, 15, 59)),
          isNull);
      final e = estimadoDelPerfil(
          horario: diurno, now: DateTime(2026, 12, 3, 16, 0))!;
      expect(e.fellAsleep, DateTime(2026, 12, 3, 8));
      expect(e.duration, const Duration(hours: 8));
    });

    test('horas iguales: no se puede estimar', () {
      const igual = HorarioDeSueno(
          dormirHora: 6,
          dormirMinuto: 30,
          despertarHora: 6,
          despertarMinuto: 30);
      expect(igual.esDegenerado, isTrue);
      expect(estimadoDelPerfil(horario: igual, now: DateTime(2026, 12, 3, 12)),
          isNull);
    });

    test('cruce de mes y de año usa el día anterior del calendario', () {
      final e =
          estimadoDelPerfil(horario: _noche, now: DateTime(2027, 1, 1, 9))!;
      expect(e.fellAsleep, DateTime(2026, 12, 31, 22));
    });

    test('con minutos: 23:30 a 7:15 son 7 h 45 min', () {
      const h = HorarioDeSueno(
          dormirHora: 23,
          dormirMinuto: 30,
          despertarHora: 7,
          despertarMinuto: 15);
      final e = estimadoDelPerfil(horario: h, now: DateTime(2026, 12, 3, 8))!;
      expect(e.duration, const Duration(hours: 7, minutes: 45));
    });

    test('es puro: la misma entrada da el mismo resultado', () {
      final now = DateTime(2026, 12, 3, 9);
      final a = estimadoDelPerfil(horario: _noche, now: now)!;
      final b = estimadoDelPerfil(horario: _noche, now: now)!;
      expect(a.id, b.id);
      expect(a.fellAsleep, b.fellAsleep);
      expect(a.wokeUp, b.wokeUp);
    });

    test('la última comida solo se usa si es anterior a la hora de dormir', () {
      final now = DateTime(2026, 12, 3, 9);
      final ok = estimadoDelPerfil(
          horario: _noche,
          now: now,
          iniciosDeAyuno: [DateTime(2026, 12, 2, 20)])!;
      expect(ok.lastMealTime, DateTime(2026, 12, 2, 20));
      // Un "inicio" posterior a dormir (la ruptura del ayuno) no es la comida
      // de la noche: se supone 3 h antes, como Apple Health.
      final tarde = estimadoDelPerfil(
          horario: _noche,
          now: now,
          iniciosDeAyuno: [DateTime(2026, 12, 3, 7)])!;
      expect(tarde.lastMealTime, DateTime(2026, 12, 2, 19));
    });

    test('textos del horario: hora sin relleno, minutos con dos cifras', () {
      expect(_noche.dormirTexto, '22:00');
      expect(_noche.despertarTexto, '6:00');
      expect(horaSinRelleno(7, 5), '7:05');
    });
  });

  group('tieneHuellaDelToque (P2)', () {
    SleepLog doc(
      String id, {
      required DateTime despertar,
      int? latencia,
      int? despertares,
    }) =>
        SleepLog(
          id: id,
          fellAsleep: DateTime(2026, 12, 2, 22),
          wokeUp: despertar,
          lastMealTime: DateTime(2026, 12, 2, 18),
          sleepLatencyMinutes: latencia,
          nightAwakenings: despertares,
        );

    test('toque viejo: segundos, sin latencia ni despertares: sí', () {
      expect(
          tieneHuellaDelToque(doc('sleep_20261203',
              despertar: DateTime(2026, 12, 3, 8, 37, 12))),
          isTrue);
      expect(
          tieneHuellaDelToque(doc('sleep_20261203',
              despertar: DateTime(2026, 12, 3, 8, 37, 0, 345))),
          isTrue);
    });

    test('manual escrito con horas y minutos enteros y sin detalle: no', () {
      expect(
          tieneHuellaDelToque(
              doc('sleep_20261203', despertar: DateTime(2026, 12, 3, 7))),
          isFalse,
          reason: 'sin segundos: lo escribió la persona');
    });

    test('manual con latencia o despertares: no, aunque tenga segundos', () {
      final w = DateTime(2026, 12, 3, 8, 37, 12);
      expect(
          tieneHuellaDelToque(
              doc('sleep_20261203', despertar: w, latencia: 10)),
          isFalse);
      expect(
          tieneHuellaDelToque(
              doc('sleep_20261203', despertar: w, despertares: 1)),
          isFalse);
    });

    test('un documento de Apple Health nunca tiene la huella', () {
      expect(
          tieneHuellaDelToque(
              doc('hk_sleep_x', despertar: DateTime(2026, 12, 3, 6, 25, 31))),
          isFalse);
    });
  });
}
