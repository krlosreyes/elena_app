// SPEC-310 (CA-2): historial y gráficas de % de grasa no dibujan, no
// promedian y no se cierran con puntos no finitos o mayores de 60.

import 'package:elena_app/src/features/analysis/application/analysis_series_providers.dart';
import 'package:elena_app/src/features/analysis/application/biometric_trend_provider.dart';
import 'package:elena_app/src/features/analysis/application/chart_hero_computer.dart';
import 'package:elena_app/src/features/analysis/domain/hero_aggregation.dart';
import 'package:elena_app/src/features/analysis/presentation/widgets/body_composition_trend_chart.dart';
import 'package:elena_app/src/features/auth/domain/app_account.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/progress/data/biometric_repository.dart';
import 'package:elena_app/src/features/progress/domain/biometric_checkin.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/biometric_test_support.dart';
import '../../../../support/body_fat_test_support.dart';

/// Serie que mezcla valores válidos con 60,1, NaN e infinito.
List<BiometricCheckIn> _serieMixta() => [
      checkInConGrasa(24.0, diasAtras: 12),
      checkInConGrasa(60.1, diasAtras: 10),
      checkInConGrasa(double.nan, diasAtras: 8),
      checkInConGrasa(double.infinity, diasAtras: 6),
      checkInConGrasa(double.negativeInfinity, diasAtras: 5),
      checkInConGrasa(23.0, diasAtras: 3),
      checkInConGrasa(22.0, diasAtras: 1),
    ];

Future<void> _montarGrafica(
  WidgetTester tester,
  List<BiometricCheckIn> historial,
) async {
  await tester.pumpWidget(montarConUsuario(
    const Scaffold(
      body: SingleChildScrollView(child: BodyCompositionTrendChart()),
    ),
    usuarioConGrasa(22.0),
    extra: [
      biometricTrendProvider
          .overrideWith((ref, days) => Stream.value(historial)),
    ],
  ));
  await tester.pump();
  await tester.tap(find.text('% Grasa'));
  await tester.pump();
}

List<double> _valoresDibujados(WidgetTester tester) {
  for (final cp in tester.widgetList<CustomPaint>(find.byType(CustomPaint))) {
    final painter = cp.painter;
    if (painter != null && painter.runtimeType.toString() == '_LinePainter') {
      return List<double>.from((painter as dynamic).values as List);
    }
  }
  return const [];
}

ProviderContainer _contenedorConHistorial(List<BiometricCheckIn> historial) {
  final c = ProviderContainer(overrides: [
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
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('Gráfica de tendencia de % de grasa', () {
    testWidgets(
        'mezcla válidos con 60,1, NaN e infinito: sin excepción y sin '
        'esos puntos', (tester) async {
      await _montarGrafica(tester, _serieMixta());

      expect(tester.takeException(), isNull);
      expect(_valoresDibujados(tester), [24.0, 23.0, 22.0]);
      // El valor y el cambio salen solo de los puntos válidos (24 -> 22).
      expect(find.text('22,0'), findsOneWidget);
      expect(find.textContaining('2,0 % menos'), findsOneWidget);
    });

    testWidgets('solo puntos inválidos: estado sin datos de hoy',
        (tester) async {
      await _montarGrafica(tester, [
        checkInConGrasa(60.1, diasAtras: 4),
        checkInConGrasa(double.nan, diasAtras: 3),
        checkInConGrasa(double.infinity, diasAtras: 2),
      ]);

      expect(tester.takeException(), isNull);
      expect(find.text('Registra tu % de grasa para ver la tendencia.'),
          findsOneWidget);
      expect(_valoresDibujados(tester), isEmpty);
    });

    testWidgets('la masa magra de un punto no confiable tampoco se dibuja',
        (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const Scaffold(
          body: SingleChildScrollView(child: BodyCompositionTrendChart()),
        ),
        usuarioConGrasa(22.0),
        extra: [
          biometricTrendProvider
              .overrideWith((ref, days) => Stream.value(_serieMixta())),
        ],
      ));
      await tester.pump();
      await tester.tap(find.text('% Masa Magra'));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(_valoresDibujados(tester).length, 3);
      expect(_valoresDibujados(tester).every((v) => v.isFinite), isTrue);
    });

    testWidgets('con un % NaN guardado la silueta de la gráfica no falla',
        (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const Scaffold(
          body: SingleChildScrollView(child: BodyCompositionTrendChart()),
        ),
        usuarioConGrasa(double.nan),
        extra: [
          biometricTrendProvider
              .overrideWith((ref, days) => Stream.value(const [])),
        ],
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Repite tus medidas'), findsOneWidget);
    });
  });

  group('Serie de % de grasa (promedios)', () {
    test('no dibuja ni promedia los puntos no confiables', () async {
      final c = _contenedorConHistorial(_serieMixta());
      await c.read(authStateProvider.future);
      final serie = await c.read(bodyFatSeriesProvider.future);

      expect(serie.points.map((p) => p.value).toList(), [24.0, 23.0, 22.0]);
      // El promedio que se ve es el de los válidos: (24 + 23 + 22) / 3.
      expect(
        ChartHeroComputer.aggregateValue(serie, HeroAggregation.avg),
        closeTo(23.0, 1e-9),
      );
      expect(serie.delta, closeTo(-2.0, 1e-9));
    });

    test('60,0 y 60,04 sí cuentan; 60,1 no', () async {
      final c = _contenedorConHistorial([
        checkInConGrasa(60.0, diasAtras: 5),
        checkInConGrasa(60.04, diasAtras: 4),
        checkInConGrasa(60.1, diasAtras: 3),
      ]);
      await c.read(authStateProvider.future);
      final serie = await c.read(bodyFatSeriesProvider.future);
      expect(serie.points.map((p) => p.value).toList(), [60.0, 60.04]);
    });

    test('si todos los puntos quedan fuera: serie vacía (sin datos)', () async {
      final c = _contenedorConHistorial([
        checkInConGrasa(double.nan, diasAtras: 3),
        checkInConGrasa(double.infinity, diasAtras: 2),
      ]);
      await c.read(authStateProvider.future);
      final serie = await c.read(bodyFatSeriesProvider.future);
      expect(serie.points, isEmpty);
      expect(
          ChartHeroComputer.aggregateValue(serie, HeroAggregation.avg), isNull);
    });
  });
}
