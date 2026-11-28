// SPEC-310 (CA-1, CA-2, CA-3, CA-4): pantalla de composición corporal,
// tarjeta de Perfil y silueta muestran el mismo número y la misma categoría,
// con coma decimal, y piden repetir medidas cuando el % no es confiable.

import 'package:elena_app/src/features/analysis/presentation/widgets/body_silhouette.dart';
import 'package:elena_app/src/features/profile/presentation/body_composition_screen.dart';
import 'package:elena_app/src/features/profile/presentation/widgets/body_composition_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/body_fat_test_support.dart';

const String _nb = ' ';

Future<void> _pantalla(
  WidgetTester tester,
  double? grasa, {
  String sexo = 'M',
  double? cintura = 90,
  double? cadera,
}) async {
  await tester.pumpWidget(montarConUsuario(
    const BodyCompositionScreen(),
    usuarioConGrasa(grasa, sexo: sexo, cintura: cintura, cadera: cadera),
  ));
  await tester.pump();
}

Future<void> _tarjeta(
  WidgetTester tester,
  double? grasa, {
  String sexo = 'M',
  double? cadera,
}) async {
  await tester.pumpWidget(montarConUsuario(
    const Scaffold(body: BodyCompositionCard()),
    usuarioConGrasa(grasa, sexo: sexo, cadera: cadera),
  ));
  await tester.pump();
}

Future<void> _silueta(WidgetTester tester, double? grasa,
    {bool hombre = true}) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: BodySilhouette(bodyFatPct: grasa, isMale: hombre),
      ),
    ),
  ));
}

Color _color(WidgetTester tester, String texto) =>
    tester.widget<Text>(find.text(texto)).style!.color!;

/// Busca un texto con cifra de grasa ("25,0 %", "25.0%", "25%").
Finder _cifraDeGrasa() => find.byWidgetPredicate(
      (w) => w is Text && RegExp(r'\d+([.,]\d)?\s*%').hasMatch(w.data ?? ''),
    );

final Map<String, double> _noConfiables = {
  '60,1': 60.1,
  'NaN': double.nan,
  '+infinito': double.infinity,
  '-infinito': double.negativeInfinity,
};

void main() {
  group('CA-1 — pantalla de composición corporal', () {
    testWidgets('24,95 hombre: "25,0 %" y Obesidad', (tester) async {
      await _pantalla(tester, 24.95);
      expect(find.text('25,0$_nb%'), findsOneWidget);
      expect(find.text('Zona Obesidad'), findsOneWidget);
      expect(_color(tester, '25,0$_nb%'), Colors.redAccent);
    });

    testWidgets('24,94 hombre: "24,9 %" y Promedio', (tester) async {
      await _pantalla(tester, 24.94);
      expect(find.text('24,9$_nb%'), findsOneWidget);
      expect(find.text('Zona Promedio'), findsOneWidget);
    });

    testWidgets('17,95 y 17,94 hombre', (tester) async {
      await _pantalla(tester, 17.95);
      expect(find.text('18,0$_nb%'), findsOneWidget);
      expect(find.text('Zona Promedio'), findsOneWidget);
      await _pantalla(tester, 17.94);
      expect(find.text('17,9$_nb%'), findsOneWidget);
      expect(find.text('Zona Fitness'), findsOneWidget);
    });

    testWidgets('31,95 y 24,95 mujer', (tester) async {
      await _pantalla(tester, 31.95, sexo: 'F', cadera: 100);
      expect(find.text('32,0$_nb%'), findsOneWidget);
      expect(find.text('Zona Obesidad'), findsOneWidget);
      await _pantalla(tester, 24.95, sexo: 'F', cadera: 100);
      expect(find.text('25,0$_nb%'), findsOneWidget);
      expect(find.text('Zona Promedio'), findsOneWidget);
    });

    testWidgets('24,9937 (178 / 40 / 99,2): "25,0 %" Obesidad', (tester) async {
      await _pantalla(tester, 24.9937);
      expect(find.text('25,0$_nb%'), findsOneWidget);
      expect(find.text('Zona Obesidad'), findsOneWidget);
    });

    testWidgets('1,5: se muestra tal cual, Esencial', (tester) async {
      await _pantalla(tester, 1.5);
      expect(find.text('1,5$_nb%'), findsOneWidget);
      expect(find.text('Zona Esencial'), findsOneWidget);
    });

    testWidgets('60,0 y 60,04: "60,0 %" Obesidad', (tester) async {
      await _pantalla(tester, 60.0);
      expect(find.text('60,0$_nb%'), findsOneWidget);
      expect(find.text('Zona Obesidad'), findsOneWidget);
      await _pantalla(tester, 60.04);
      expect(find.text('60,0$_nb%'), findsOneWidget);
    });

    testWidgets('el hero nunca usa punto decimal', (tester) async {
      await _pantalla(tester, 19.21);
      expect(find.text('19,2$_nb%'), findsOneWidget);
      expect(find.text('19.2%'), findsNothing);
    });
  });

  group('CA-4 — pantalla: repetir medidas', () {
    for (final e in _noConfiables.entries) {
      testWidgets('${e.key} hombre: bloque y botón, sin cifras',
          (tester) async {
        await _pantalla(tester, e.value);
        expect(tester.takeException(), isNull);
        expect(find.text('Revisemos tus medidas'), findsOneWidget);
        expect(
          find.textContaining(
              'Mide otra vez tu cintura y tu cuello y regístralos de nuevo.'),
          findsOneWidget,
        );
        expect(find.text('Registrar mis medidas'), findsOneWidget);
        expect(find.textContaining('%'), findsNothing);
        expect(find.textContaining('Zona'), findsNothing);
        expect(find.text('Masa Magra'), findsNothing);
        expect(find.textContaining('GRASA CORPORAL'), findsNothing);
      });
    }

    testWidgets('mujer: el texto pide también la cadera', (tester) async {
      await _pantalla(tester, 60.1, sexo: 'F', cadera: 100);
      expect(
        find.textContaining(
            'Mide otra vez tu cintura, tu cuello y tu cadera y regístralos '
            'de nuevo.'),
        findsOneWidget,
      );
    });

    testWidgets('el bloque usa el estilo legible (20 pt / 16 pt)',
        (tester) async {
      await _pantalla(tester, 60.1);
      final titulo = tester.widget<Text>(find.text('Revisemos tus medidas'));
      expect(titulo.style!.fontSize, 20);
      expect(titulo.style!.color, Colors.white);
      final cuerpo = tester.widget<Text>(
          find.textContaining('Con estas medidas el cálculo no da'));
      expect(cuerpo.style!.fontSize, 16);
    });

    testWidgets('sin medir sigue igual (no es repetir medidas)',
        (tester) async {
      await _pantalla(tester, null);
      expect(find.text('Aún no tenemos tus medidas'), findsOneWidget);
      expect(find.text('Revisemos tus medidas'), findsNothing);
    });
  });

  group('CA-1 / CA-3 — tarjeta de Perfil', () {
    testWidgets('24,95 hombre: "25,0 %" · Por mejorar', (tester) async {
      await _tarjeta(tester, 24.95);
      expect(find.text('25,0$_nb%'), findsOneWidget);
      expect(find.text('Por mejorar'), findsWidgets);
      expect(find.text('Obesidad'), findsNothing);
      expect(_color(tester, '25,0$_nb%'), Colors.redAccent);
    });

    testWidgets('24,94 hombre: "24,9 %" · Promedio', (tester) async {
      await _tarjeta(tester, 24.94);
      expect(find.text('24,9$_nb%'), findsOneWidget);
      expect(find.text('Promedio'), findsOneWidget);
    });

    testWidgets('31,95 mujer: "32,0 %" · Por mejorar', (tester) async {
      await _tarjeta(tester, 31.95, sexo: 'F', cadera: 100);
      expect(find.text('32,0$_nb%'), findsOneWidget);
      expect(find.text('Por mejorar'), findsWidgets);
    });

    testWidgets('1,5 y 60,0', (tester) async {
      await _tarjeta(tester, 1.5);
      expect(find.text('1,5$_nb%'), findsOneWidget);
      expect(find.text('Esencial'), findsOneWidget);
      await _tarjeta(tester, 60.0);
      expect(find.text('60,0$_nb%'), findsOneWidget);
      expect(find.text('Por mejorar'), findsWidgets);
    });

    testWidgets('60,04 se muestra "60,0 %"', (tester) async {
      await _tarjeta(tester, 60.04);
      expect(find.text('60,0$_nb%'), findsOneWidget);
    });

    for (final e in _noConfiables.entries) {
      testWidgets('${e.key}: "—" y "Repite tus medidas", ICE intacto',
          (tester) async {
        await _tarjeta(tester, e.value);
        expect(tester.takeException(), isNull);
        expect(find.text('Repite tus medidas'), findsOneWidget);
        expect(_cifraDeGrasa(), findsNothing);
        // % GRASA (valor), MASA MAGRA (valor) y FFMI muestran "—".
        expect(find.text('—'), findsNWidgets(3));
        // El ICE se muestra como hoy (90 / 175 = 0,51).
        expect(find.text('0.51'), findsOneWidget);
      });
    }

    testWidgets('"Repite tus medidas" no tiene opacidad menor a 0,7',
        (tester) async {
      await _tarjeta(tester, 60.1);
      final texto = tester.widget<Text>(find.text('Repite tus medidas'));
      final color = texto.style!.color!;
      expect(color.a, greaterThanOrEqualTo(0.7));
    });

    testWidgets('sin medir y mujer sin cadera siguen igual', (tester) async {
      await _tarjeta(tester, null);
      expect(find.text('Sin medir'), findsWidgets);
      await _tarjeta(tester, null, sexo: 'F');
      expect(find.text('Falta cadera'), findsOneWidget);
    });
  });

  group('CA-3 — texto grande (Dynamic Type)', () {
    // Con texto muy grande otros elementos de estas pantallas (títulos del
    // encabezado) pueden desbordar; eso no es de SPEC-310. Aquí solo se
    // comprueba que el número y el "%" viajan juntos, en una línea y
    // escalados para caber, nunca partidos.
    void ignorarDesbordesAjenos() {
      final anterior = FlutterError.onError;
      FlutterError.onError = (detalles) {
        if (!detalles.toString().contains('overflowed')) {
          anterior?.call(detalles);
        }
      };
      addTearDown(() => FlutterError.onError = anterior);
    }

    Future<void> comprobar(WidgetTester tester, Widget hijo) async {
      ignorarDesbordesAjenos();
      await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(3.0)),
        child: hijo,
      ));
      await tester.pump();
      final texto = find.text('25,0$_nb%');
      expect(texto, findsOneWidget);
      expect(tester.widget<Text>(texto).maxLines, 1);
      expect(
        find.ancestor(of: texto, matching: find.byType(FittedBox)),
        findsOneWidget,
      );
    }

    testWidgets('tarjeta de Perfil', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await comprobar(
        tester,
        montarConUsuario(
          const Scaffold(body: BodyCompositionCard()),
          usuarioConGrasa(24.95),
        ),
      );
    });

    testWidgets('hero de 64 pt', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await comprobar(
        tester,
        montarConUsuario(
          const BodyCompositionScreen(),
          usuarioConGrasa(24.95),
        ),
      );
    });
  });

  group('CA-1 / CA-3 / CA-4 — silueta', () {
    testWidgets('24,95 hombre: Obesidad, "25,0 % grasa" y pin', (tester) async {
      await _silueta(tester, 24.95);
      expect(find.text('Obesidad'), findsOneWidget);
      expect(find.text('25,0$_nb% grasa'), findsOneWidget);
      expect(find.text('25,0$_nb%'), findsOneWidget); // pin del medidor
    });

    testWidgets('17,95 hombre: Promedio; 31,95 mujer: Obesidad',
        (tester) async {
      await _silueta(tester, 17.95);
      expect(find.text('Promedio'), findsOneWidget);
      expect(find.text('18,0$_nb% grasa'), findsOneWidget);
      await _silueta(tester, 31.95, hombre: false);
      expect(find.text('Obesidad'), findsOneWidget);
      expect(find.text('32,0$_nb% grasa'), findsOneWidget);
    });

    testWidgets('60,0 y 1,5 se dibujan', (tester) async {
      await _silueta(tester, 60.0);
      expect(find.text('60,0$_nb% grasa'), findsOneWidget);
      await _silueta(tester, 1.5);
      expect(find.text('1,5$_nb% grasa'), findsOneWidget);
    });

    for (final e in _noConfiables.entries) {
      testWidgets('${e.key}: "Repite tus medidas" y medidor sin pin',
          (tester) async {
        await _silueta(tester, e.value);
        expect(tester.takeException(), isNull);
        expect(find.text('Repite tus medidas'), findsOneWidget);
        expect(find.text('Registra tu % de grasa'), findsNothing);
        expect(find.textContaining('$_nb%'), findsNothing);
        expect(find.textContaining('grasa'), findsNothing);
      });
    }

    testWidgets('sin medir: "Registra tu % de grasa"', (tester) async {
      await _silueta(tester, null);
      expect(find.text('Registra tu % de grasa'), findsOneWidget);
      expect(find.text('Repite tus medidas'), findsNothing);
    });
  });
}
