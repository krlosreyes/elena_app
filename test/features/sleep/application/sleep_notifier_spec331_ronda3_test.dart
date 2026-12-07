// SPEC-331, ronda 3 — la última comida del estimado, del toque y del registro
// manual sale de la MISMA regla que usa Apple Health (el inicio de ayuno más
// reciente antes de dormir), también cuando la persona ya rompió el ayuno.
//
// Al romper el ayuno, `fastingProvider.startTime` pasa a ser la hora de la
// ruptura (después de la hora de dormir): leerla suponía 4 h entre la cena y el
// sueño y daba la calidad máxima. Cada prueba compara la calidad con la de la
// importación REAL de Apple Health con los mismos datos (sin el tope del IMR:
// la calidad se calcula directo con `SleepQualityCalculator`).

import 'package:elena_app/src/features/health_sync/application/health_import_service.dart';
import 'package:elena_app/src/features/health_sync/domain/health_metric.dart';
import 'package:elena_app/src/features/health_sync/domain/health_sample.dart';
import 'package:elena_app/src/features/health_sync/domain/health_sync_result.dart';
import 'package:elena_app/src/features/progress/data/biometric_repository.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_quality_calculator.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_repository.dart';
import 'package:elena_app/src/features/exercise/domain/exercise_log.dart';
import 'package:elena_app/src/features/exercise/domain/exercise_repository.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';

import '../support/sleep_harness.dart';

class _SleepRepoCapturando implements SleepRepository {
  final List<SleepLog> saved = [];
  @override
  Future<void> save(String userId, SleepLog log) async => saved.add(log);
  @override
  Future<void> delete(String userId, String logId) async {}
  @override
  Stream<SleepLog?> watchLatest(String userId) => const Stream.empty();
  @override
  Stream<List<SleepLog>> watchRecent(String userId, {int limit = 7}) =>
      const Stream.empty();
  @override
  Stream<List<SleepLog>> watchPorNoche(String userId, {int limit = 7}) =>
      const Stream.empty();
  @override
  Future<SleepLog?> getById(String userId, String docId) async => null;
}

class _EjercicioVacio implements ExerciseRepository {
  @override
  Future<void> save(String userId, ExerciseLog log) async {}
  @override
  Stream<List<ExerciseLog>> watchToday(String userId) => const Stream.empty();
  @override
  Stream<List<ExerciseLog>> watchSince(String userId, DateTime since,
          {DateTime? until}) =>
      const Stream.empty();
  @override
  Future<void> removeLastSession(String userId, DateTime since) async {}
  @override
  Future<void> deleteById(String userId, String logId) async {}
}

/// El registro que la importación REAL de Apple Health guardaría para la noche
/// [dormir] a [despertar], con [inicios] como inicios de ayuno conocidos.
Future<SleepLog> _appleHealth(
  DateTime dormir,
  DateTime despertar,
  List<DateTime> inicios,
) async {
  final repo = _SleepRepoCapturando();
  final servicio = HealthImportService(
    biometricRepository: BiometricRepository(FakeFirebaseFirestore()),
    sleepRepository: repo,
    exerciseRepository: _EjercicioVacio(),
    fastStartsLoader: (_) async => inicios,
  );
  await servicio.importResult(
    'u1',
    HealthSyncResult(
      windowStart: dormir.subtract(const Duration(days: 1)),
      windowEnd: despertar.add(const Duration(days: 1)),
      samplesByMetric: {
        HealthMetric.sleepSession: [
          HealthSample(
            metric: HealthMetric.sleepSession,
            value: despertar.difference(dormir).inMinutes.toDouble(),
            start: dormir,
            end: despertar,
            sourceName: 'Apple Watch',
            uuid: 'ah-1',
            sleepStage: 'ASLEEP',
          ),
        ],
      },
      errors: const {},
      completedAt: despertar,
    ),
  );
  return repo.saved.single;
}

double _calidad(SleepLog log) => SleepQualityCalculator.calculate(
      sleepHours: log.duration.inMinutes / 60.0,
      metabolicGapMinutes: log.metabolicGap.inMinutes,
      sleepLatencyMinutes: log.sleepLatencyMinutes,
      nightAwakenings: log.nightAwakenings,
      subjectiveQuality: log.subjectiveQuality,
    );

class _Perfil {
  const _Perfil(this.nombre, this.dormirH, this.dormirM, this.cena);
  final String nombre;
  final int dormirH;
  final int dormirM;

  /// Última comida de la noche anterior (inicio del ayuno).
  final DateTime cena;
}

class _Ruptura {
  const _Ruptura(this.nombre, this.ruptura, this.ahora);
  final String nombre;
  final DateTime ruptura;
  final DateTime ahora;
}

void main() {
  final perfiles = [
    _Perfil('8 h (22:00 a 6:00)', 22, 0, DateTime(2026, 12, 2, 20, 30)),
    _Perfil('6,5 h (23:30 a 6:00)', 23, 30, DateTime(2026, 12, 2, 22, 30)),
    // Dormir pasada la medianoche: 1:00 a 6:00 (5 h).
    _Perfil('5 h (1:00 a 6:00)', 1, 0, DateTime(2026, 12, 2, 21, 30)),
  ];
  final rupturas = [
    _Ruptura('rompe el ayuno a las 12:00', DateTime(2026, 12, 3, 12),
        DateTime(2026, 12, 3, 12, 30, 15)),
    _Ruptura('rompe el ayuno en la mañana', DateTime(2026, 12, 3, 8),
        DateTime(2026, 12, 3, 8, 37, 12)),
  ];

  for (final p in perfiles) {
    for (final r in rupturas) {
      group('${p.nombre}, ${r.nombre}', () {
        final dormir = p.dormirH < 6
            ? DateTime(2026, 12, 3, p.dormirH, p.dormirM)
            : DateTime(2026, 12, 2, p.dormirH, p.dormirM);
        final despertar = DateTime(2026, 12, 3, 6);

        Future<SleepHarness> montar() async {
          final h = await SleepHarness.montar(
            user: usuarioDeSueno(dormirH: p.dormirH, dormirM: p.dormirM),
            reloj: r.ahora,
            iniciosDeAyuno: [p.cena],
            ruptura: r.ruptura,
          );
          addTearDown(h.cerrar);
          h.pulso.add(r.ahora);
          await h.asentar();
          return h;
        }

        test(
            'estimado sin confirmar: misma última comida y calidad que '
            'Apple Health', () async {
          final h = await montar();
          final ref = await _appleHealth(dormir, despertar, [p.cena]);

          final log = h.estado.lastLog!;
          expect(h.estado.isEstimateUnconfirmed, isTrue);
          expect(log.fellAsleep, dormir);
          expect(log.lastMealTime, p.cena,
              reason: 'la cena, no la hora de romper el ayuno');
          expect(log.lastMealTime, ref.lastMealTime);
          expect(_calidad(log), closeTo(_calidad(ref), 1e-9));
        });

        test('toque "Sí, desperté": misma calidad que Apple Health', () async {
          final h = await montar();
          final ref = await _appleHealth(dormir, despertar, [p.cena]);

          await h.notifier.confirmManualWakeUp();
          await h.asentar();

          final log = h.estado.lastLog!;
          expect(h.estado.isEstimateUnconfirmed, isFalse);
          expect(log.lastMealTime, p.cena);
          expect(_calidad(log), closeTo(_calidad(ref), 1e-9));
          // Lo que se escribió en Firestore lleva la misma comida.
          final doc = h.fuente.docs.values.single;
          expect(doc['lastMealTime'].toDate(), p.cena);
        });

        test(
            'registro manual de las mismas horas: misma calidad que '
            'Apple Health', () async {
          final h = await montar();
          final ref = await _appleHealth(dormir, despertar, [p.cena]);

          await h.notifier.saveManualSleep(
            bedtime: TimeOfDay(hour: dormir.hour, minute: dormir.minute),
            wakeTime: const TimeOfDay(hour: 6, minute: 0),
          );
          await h.asentar();

          final doc = h.fuente.docs.values.single;
          expect(doc['lastMealTime'].toDate(), p.cena,
              reason: 'la cena, no la hora de romper el ayuno');
          final log = h.estado.lastLog!;
          expect(log.fellAsleep, dormir);
          expect(_calidad(log), closeTo(_calidad(ref), 1e-9));
        });
      });
    }
  }

  group('Ayuno activo y sin datos', () {
    final ahora = DateTime(2026, 12, 3, 8, 37, 12);
    final cena = DateTime(2026, 12, 2, 21, 30);

    test(
        'con el ayuno activo, su inicio cuenta aunque el ciclo no haya '
        'llegado', () async {
      final h = await SleepHarness.montar(reloj: ahora, ultimaComida: cena);
      addTearDown(h.cerrar);
      h.pulso.add(ahora); // el pulso recalcula con el ayuno registrado
      await h.asentar();
      expect(h.estado.lastLog!.lastMealTime, cena);
    });

    test(
        'un inicio de ayuno que llega después recalcula el estimado '
        'sin escribir', () async {
      final h = await SleepHarness.montar(reloj: ahora);
      addTearDown(h.cerrar);
      expect(h.estado.lastLog!.metabolicGap, const Duration(hours: 3));

      h.ponerIniciosDeAyuno([cena]);
      await h.asentar();

      expect(h.estado.lastLog!.lastMealTime, cena);
      expect(h.fuente.escrituras, isEmpty);
    });

    test(
        'un ayuno roto ANTES de dormir (a las 12:00 de ayer) no cuenta como '
        'última comida: solo isActive lo decide', () async {
      // startTime = 12:00 cae dentro de las 14 h previas a dormir (22:00), así
      // que solo `isActive == false` lo deja fuera.
      final h = await SleepHarness.montar(
          reloj: ahora, ruptura: DateTime(2026, 12, 2, 12));
      addTearDown(h.cerrar);
      h.pulso.add(ahora); // el pulso recalcula el estimado con el ayuno roto
      await h.asentar();
      expect(h.estado.lastLog!.lastMealTime, DateTime(2026, 12, 2, 19));
      expect(h.estado.lastLog!.metabolicGap, const Duration(hours: 3));
    });

    test('sin ningún inicio de ayuno se supone 3 h, como Apple Health',
        () async {
      final h = await SleepHarness.montar(reloj: ahora);
      addTearDown(h.cerrar);
      final ref = await _appleHealth(
          DateTime(2026, 12, 2, 22), DateTime(2026, 12, 3, 6), const []);
      expect(h.estado.lastLog!.metabolicGap, ref.metabolicGap);
      expect(h.estado.lastLog!.metabolicGap, const Duration(hours: 3));
    });
  });
}
