// SPEC-331 — caracterización (d): puntos del gráfico de Sueño de Análisis y
// tarjeta semanal con UN documento por noche. Deben seguir en verde cuando el
// gráfico pase a usar "una cifra por noche" (CA-9).

import 'package:elena_app/src/features/analysis/application/analysis_series_providers.dart';
import 'package:elena_app/src/features/analysis/domain/metric_series.dart';
import 'package:elena_app/src/features/auth/domain/app_account.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/metabolic_cycle/application/metabolic_cycle_providers.dart';
import 'package:elena_app/src/features/sleep/application/last_week_sleep_logs_provider.dart';
import 'package:elena_app/src/features/sleep/data/sleep_repository_impl.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_weekly_insight.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../sleep/support/sleep_harness.dart';

const _cuenta = AppAccount(
  uid: 'u1',
  email: 'prueba@example.com',
  profileStatus: AppProfileStatus.completeProfile,
);

/// Noche que despierta hace [hace] días a las 7:00 y duerme 8 h antes (23:00).
({DateTime dormir, DateTime despertar}) _noche(int hace, {int horas = 8}) {
  final n = DateTime.now();
  final despertar = DateTime(n.year, n.month, n.day - hace, 7);
  return (
    dormir: despertar.subtract(Duration(hours: horas)),
    despertar: despertar
  );
}

ProviderContainer _montar(FakeSleepDataSource fuente) {
  final c = ProviderContainer(overrides: [
    authStateProvider.overrideWith((ref) => Stream.value(_cuenta)),
    lastClosedMetabolicCycleProvider.overrideWith((ref) => Stream.value(null)),
    sleepRepositoryProvider
        .overrideWithValue(SleepRepositoryImpl(source: fuente)),
  ]);
  c.listen(sleepHabitSeriesProvider, (_, __) {});
  c.listen(lastWeekSleepLogsProvider, (_, __) {});
  return c;
}

Future<void> _asentar() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late FakeSleepDataSource fuente;
  late ProviderContainer c;

  setUp(() {
    fuente = FakeSleepDataSource();
    final n1 = _noche(1, horas: 8);
    final n2 = _noche(2, horas: 6);
    fuente.sembrar('hk_sleep_1',
        fellAsleep: n1.dormir, wokeUp: n1.despertar, source: 'device');
    fuente.sembrar('hk_sleep_2',
        fellAsleep: n2.dormir, wokeUp: n2.despertar, source: 'device');
    c = _montar(fuente);
  });
  tearDown(() async {
    c.dispose();
    await fuente.cerrar();
  });

  test('gráfico de Sueño: un punto por noche con su duración en horas',
      () async {
    await _asentar();
    final MetricSeries serie = c.read(sleepHabitSeriesProvider).requireValue;
    expect(serie.points.length, 2);
    expect(serie.points.map((p) => p.value).toList()..sort(), [6.0, 8.0]);
  });

  test('tarjeta semanal: promedio de las dos noches', () async {
    await _asentar();
    final SleepWeeklyInsight w = c.read(lastWeekSleepLogsProvider).requireValue;
    expect(w.logs.length, 2);
    expect(w.durationAvgHours, closeTo(7.0, 0.01));
  });

  test('una siesta suelta no entra al gráfico ni a la tarjeta (17-jul)',
      () async {
    final n = DateTime.now();
    fuente.sembrar('hk_sleep_siesta',
        fellAsleep: DateTime(n.year, n.month, n.day - 1, 14),
        wokeUp: DateTime(n.year, n.month, n.day - 1, 14, 40),
        source: 'device');
    fuente.emitir();
    await _asentar();
    expect(c.read(sleepHabitSeriesProvider).requireValue.points.length, 2);
    expect(c.read(lastWeekSleepLogsProvider).requireValue.logs.length, 2);
  });

  group('SPEC-331 CA-9 — una cifra por noche', () {
    test(
        'manual de 7 h y Apple Health de 6 h de la misma noche: el gráfico aporta 6 h (un punto)',
        () async {
      final n = _noche(1, horas: 8);
      fuente.docs.clear();
      // Manual de 7 h: 23:00 a 6:00. Apple Health de 6 h: 0:00 a 6:00 del
      // mismo día de despertar (misma noche de atribución).
      final despertar = n.despertar.subtract(const Duration(hours: 1));
      fuente.sembrar('sleep_manual',
          fellAsleep: despertar.subtract(const Duration(hours: 7)),
          wokeUp: despertar);
      fuente.sembrar('hk_sleep_6h',
          fellAsleep: despertar.subtract(const Duration(hours: 6)),
          wokeUp: despertar,
          source: 'device');
      fuente.emitir();
      await _asentar();

      final serie = c.read(sleepHabitSeriesProvider).requireValue;
      expect(serie.points.length, 1);
      expect(serie.points.single.value, 6.0,
          reason: 'no 6,5 h (promedio de los dos) ni dos noches');
      final semana = c.read(lastWeekSleepLogsProvider).requireValue;
      expect(semana.logs.length, 1);
      expect(semana.durationAvgHours, closeTo(6.0, 0.01));
    });

    test('las noches sin documento no se rellenan con estimados', () async {
      await _asentar();
      // Solo existen 2 noches guardadas: el historial no inventa las otras 5.
      expect(c.read(sleepHabitSeriesProvider).requireValue.points.length, 2);
      expect(c.read(lastWeekSleepLogsProvider).requireValue.logs.length, 2);
    });

    test('un estimado confirmado es un documento: cuenta como su noche',
        () async {
      final n = _noche(3, horas: 8);
      fuente.sembrar('sleep_confirmado',
          fellAsleep: n.dormir, wokeUp: n.despertar, source: 'estimated');
      fuente.emitir();
      await _asentar();
      expect(c.read(sleepHabitSeriesProvider).requireValue.points.length, 3);
    });
  });
}
