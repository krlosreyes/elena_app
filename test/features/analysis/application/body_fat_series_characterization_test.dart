// SPEC-310 (no regresión 8): una serie de % de grasa con solo valores
// válidos se arma igual antes y después: mismos puntos, mismo promedio y
// mismo cambio.

import 'package:elena_app/src/features/analysis/application/analysis_series_providers.dart';
import 'package:elena_app/src/features/analysis/application/chart_hero_computer.dart';
import 'package:elena_app/src/features/analysis/domain/hero_aggregation.dart';
import 'package:elena_app/src/features/auth/domain/app_account.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/progress/data/biometric_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/biometric_test_support.dart';

void main() {
  test('serie con solo valores válidos: mismos puntos, promedio y cambio',
      () async {
    final historial = [
      checkInConGrasa(23.0, diasAtras: 1),
      checkInConGrasa(23.5, diasAtras: 3),
      checkInConGrasa(24.0, diasAtras: 5),
      checkInConGrasa(25.0, diasAtras: 7),
    ];
    final container = ProviderContainer(overrides: [
      authStateProvider.overrideWith(
        (ref) => Stream.value(const AppAccount(
          uid: 'u-prueba',
          email: 'prueba@example.com',
          profileStatus: AppProfileStatus.completeProfile,
        )),
      ),
      biometricRepositoryProvider
          .overrideWithValue(RepositorioBiometricoFalso(historial)),
      cycleClosureBumpProvider.overrideWithValue(null),
    ]);
    addTearDown(container.dispose);

    // La serie lee la cuenta al armarse: primero se resuelve la sesión.
    await container.read(authStateProvider.future);
    final serie = await container.read(bodyFatSeriesProvider.future);

    final valores = serie.points.map((p) => p.value).toList();
    expect(valores, [25.0, 24.0, 23.5, 23.0]);
    expect(
      ChartHeroComputer.aggregateValue(serie, HeroAggregation.avg),
      closeTo(23.875, 1e-9),
    );
    expect(serie.delta, closeTo(-2.0, 1e-9));
    expect(serie.currentValue, 23.0);
  });
}
