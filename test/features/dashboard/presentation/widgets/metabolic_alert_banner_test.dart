// SPEC-329 (B3) — la alerta de antes de dormir cumple la regla 4 de
// CLAUDE.md: 14 pt o más, sin rojo, sin gris, ícono informativo, y aguanta
// la letra al máximo del sistema sin desbordar.

import 'dart:math' as math;

import 'package:elena_app/src/core/theme/app_theme.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/metabolic_alert_banner.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _mensaje = FastingState(nearSleepWarning: true).metabolicAlert!;

Widget _banner({double textScale = 1, double ancho = 327}) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          backgroundColor: AppColors.backgroundDark,
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints.tightFor(width: ancho),
              child: MetabolicAlertBanner(message: _mensaje),
            ),
          ),
        ),
      ),
    );

bool _esRojo(Color c) => c.r > 0.8 && c.g < 0.45 && c.b < 0.45;

/// Luminancia relativa de WCAG 2.x.
double _luminanciaRelativa(Color c) {
  double lin(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

void main() {
  testWidgets('el texto del aviso es el aprobado en A3', (tester) async {
    await tester.pumpWidget(_banner());
    expect(find.text(_mensaje), findsOneWidget);
    expect(
        _mensaje,
        'Faltan menos de 3 horas para dormir: buen momento para cerrar tu '
        'ventana de comida. Cenar muy cerca de dormir empeora la glucosa de '
        'la noche. · Gu, 2020');
  });

  testWidgets('texto de 14 pt o más, opaco y sin rojo', (tester) async {
    await tester.pumpWidget(_banner());
    final texto = tester.widget<Text>(find.text(_mensaje));
    expect(texto.style!.fontSize, greaterThanOrEqualTo(14));
    expect(texto.style!.color!.a, 1.0, reason: 'color opaco, sin gris tenue');
    expect(_esRojo(texto.style!.color!), isFalse);
  });

  testWidgets('ícono informativo, no de advertencia, y sin rojo',
      (tester) async {
    await tester.pumpWidget(_banner());
    final icono = tester.widget<Icon>(find.byType(Icon));
    expect(icono.icon, Icons.info_outline_rounded);
    expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
    expect(_esRojo(icono.color!), isFalse);
  });

  testWidgets('ningún color del aviso es rojo (texto, ícono, fondo, borde)',
      (tester) async {
    await tester.pumpWidget(_banner());
    final caja = tester.widget<Container>(find
        .descendant(
            of: find.byType(MetabolicAlertBanner),
            matching: find.byType(Container))
        .first);
    final deco = caja.decoration! as BoxDecoration;
    expect(_esRojo(deco.color!), isFalse);
    final borde = (deco.border! as Border).top.color;
    expect(_esRojo(borde), isFalse);
  });

  testWidgets('contraste del texto sobre el fondo de al menos 7:1',
      (tester) async {
    await tester.pumpWidget(_banner());
    final texto = tester.widget<Text>(find.text(_mensaje)).style!.color!;
    final caja = tester.widget<Container>(find
        .descendant(
            of: find.byType(MetabolicAlertBanner),
            matching: find.byType(Container))
        .first);
    final fondo = (caja.decoration! as BoxDecoration).color!;
    final l1 = _luminanciaRelativa(texto);
    final l2 = _luminanciaRelativa(fondo);
    final contraste =
        (l1 > l2 ? l1 + 0.05 : l2 + 0.05) / (l1 > l2 ? l2 + 0.05 : l1 + 0.05);
    expect(contraste, greaterThanOrEqualTo(7.0));
  });

  for (final escala in [1.0, 2.0, 3.1]) {
    testWidgets('con letra a escala $escala y 327 pt de ancho: sin desborde',
        (tester) async {
      await tester.pumpWidget(_banner(textScale: escala));
      await tester.pump();
      expect(tester.takeException(), isNull);
      // El texto completo está en pantalla, sin recorte con "…".
      final texto = tester.widget<Text>(find.text(_mensaje));
      expect(texto.overflow, isNull);
      expect(texto.maxLines, isNull);
      final caja = tester.getSize(find.byType(MetabolicAlertBanner));
      expect(caja.width, 327);
    });
  }

  testWidgets('con letra a 3,1 el aviso crece en alto en vez de recortar',
      (tester) async {
    await tester.pumpWidget(_banner());
    final normal = tester.getSize(find.byType(MetabolicAlertBanner)).height;
    await tester.pumpWidget(_banner(textScale: 3.1));
    await tester.pump();
    final grande = tester.getSize(find.byType(MetabolicAlertBanner)).height;
    expect(grande, greaterThan(normal));
    expect(tester.takeException(), isNull);
  });

  testWidgets('en un ancho de 280 pt con letra a 3,1 tampoco desborda',
      (tester) async {
    await tester.pumpWidget(_banner(textScale: 3.1, ancho: 280));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
