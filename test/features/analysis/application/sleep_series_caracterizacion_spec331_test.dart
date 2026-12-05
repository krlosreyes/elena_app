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
}
