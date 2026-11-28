// SPEC-310 (no regresión 4): silueta y gráfica de tendencia con valores
// válidos lejos de los cortes. SPEC-310 solo cambia "19.2" a "19,2" (coma decimal).

import 'package:elena_app/src/features/analysis/application/biometric_trend_provider.dart';
import 'package:elena_app/src/features/analysis/domain/body_zone.dart';
import 'package:elena_app/src/features/analysis/presentation/widgets/body_composition_trend_chart.dart';
import 'package:elena_app/src/features/analysis/presentation/widgets/body_silhouette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/biometric_test_support.dart';
import '../../../../support/body_fat_test_support.dart';

Widget _silueta(double? grasa, {bool hombre = true}) => MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: BodySilhouette(bodyFatPct: grasa, isMale: hombre),
        ),
      ),
    );

void main() {
  group('bodyZoneFor (hoy)', () {
    test('valores lejos de los cortes', () {
      expect(bodyZoneFor(19.21, true), BodyZone.promedio);
      expect(bodyZoneFor(31.89, false), BodyZone.promedio);
      expect(bodyZoneFor(12.05, true), BodyZone.atletico);
      expect(bodyZoneFor(25.16, true), BodyZone.alto);
    });

    test('sin dato: null', () {
      expect(bodyZoneFor(null, true), isNull);
      expect(bodyZoneFor(0, true), isNull);
      expect(bodyZoneFor(-3, false), isNull);
    });
  });

  group('Silueta (hoy)', () {
    testWidgets('19,21 hombre: Promedio, "19.2 % grasa" y pin', (tester) async {
      await tester.pumpWidget(_silueta(19.21));

      expect(find.text('Promedio'), findsOneWidget);
      expect(find.text('19,2\u00A0% grasa'), findsOneWidget);
      expect(find.text('19,2\u00A0%'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Promedio')).style!.color,
        BodyZone.promedio.color,
      );
    });

    testWidgets('12,05 hombre: Atletas, verde', (tester) async {
      await tester.pumpWidget(_silueta(12.05));

      expect(find.text('Atletas'), findsOneWidget);
      expect(find.text('12,1\u00A0% grasa'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Atletas')).style!.color,
        BodyZone.atletico.color,
      );
    });

    testWidgets('sin dato: "Registra tu % de grasa" y sin pin', (tester) async {
      await tester.pumpWidget(_silueta(null));

      expect(find.text('Registra tu % de grasa'), findsOneWidget);
      expect(find.textContaining(' % grasa'), findsNothing);
    });
  });

  group('Gráfica de tendencia de % de grasa (hoy)', () {
    testWidgets('serie válida: último valor y cambio', (tester) async {
      final historial = [
        checkInConGrasa(24.0, diasAtras: 10),
        checkInConGrasa(22.5, diasAtras: 5),
        checkInConGrasa(21.0, diasAtras: 1),
      ];
      await tester.pumpWidget(montarConUsuario(
        const Scaffold(
            body: SingleChildScrollView(
          child: BodyCompositionTrendChart(),
        )),
        usuarioConGrasa(21.0),
        extra: [
          biometricTrendProvider
              .overrideWith((ref, days) => Stream.value(historial)),
        ],
      ));
      await tester.pump();
      await tester.tap(find.text('% Grasa'));
      await tester.pump();

      expect(find.text('21,0'), findsOneWidget);
      expect(find.textContaining('3,0 % menos'), findsOneWidget);
    });
  });
}
