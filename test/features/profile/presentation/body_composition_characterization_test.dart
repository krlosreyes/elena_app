// SPEC-310 (no regresión 3, 4 y 5): lo que la pantalla de composición
// corporal y la tarjeta de Perfil muestran HOY. Se escribe antes de cambiar
// nada; SPEC-310 solo cambia el formato "19.2%" a "19,2 %" (coma y espacio
// de no separación): la categoría y el color siguen igual.
//
//  - Sin medidas / mujer sin cadera: "Aún no tenemos tus medidas",
//    "Sin medir", "Falta cadera".
//  - Valores lejos de los cortes: misma categoría y mismo color.
//  - "Por mejorar" en la tarjeta para Obesidad.

import 'package:elena_app/src/features/profile/presentation/body_composition_screen.dart';
import 'package:elena_app/src/features/profile/presentation/widgets/body_composition_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/body_fat_test_support.dart';

Color _colorDe(WidgetTester tester, String texto) =>
    tester.widget<Text>(find.text(texto)).style!.color!;

void main() {
  group('Pantalla de composición corporal (hoy)', () {
    testWidgets('sin medidas: "Aún no tenemos tus medidas"', (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const BodyCompositionScreen(),
        usuarioConGrasa(null, cintura: null),
      ));
      await tester.pump();

      expect(find.text('Aún no tenemos tus medidas'), findsOneWidget);
      expect(find.textContaining('tu cintura y tu cuello'), findsOneWidget);
      expect(find.text('Registrar mis medidas'), findsOneWidget);
      expect(find.textContaining('GRASA CORPORAL'), findsNothing);
    });

    testWidgets('mujer sin cadera: pide también la cadera', (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const BodyCompositionScreen(),
        usuarioConGrasa(null, sexo: 'F', cintura: 80, cuello: 33),
      ));
      await tester.pump();

      expect(find.text('Aún no tenemos tus medidas'), findsOneWidget);
      expect(find.textContaining('tu cadera'), findsOneWidget);
    });

    testWidgets('19,21 hombre: Promedio, ámbar', (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const BodyCompositionScreen(),
        usuarioConGrasa(19.21),
      ));
      await tester.pump();

      expect(find.text('19,2\u00A0%'), findsOneWidget);
      expect(find.text('Zona Promedio'), findsOneWidget);
      expect(_colorDe(tester, '19,2\u00A0%'), Colors.orangeAccent);
    });

    testWidgets('31,89 mujer: Promedio, ámbar', (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const BodyCompositionScreen(),
        usuarioConGrasa(31.89, sexo: 'F', cadera: 100),
      ));
      await tester.pump();

      expect(find.text('31,9\u00A0%'), findsOneWidget);
      expect(find.text('Zona Promedio'), findsOneWidget);
      expect(_colorDe(tester, '31,9\u00A0%'), Colors.orangeAccent);
    });

    testWidgets('12,05 hombre: Atletas, verde', (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const BodyCompositionScreen(),
        usuarioConGrasa(12.05),
      ));
      await tester.pump();

      expect(find.text('12,1\u00A0%'), findsOneWidget);
      expect(find.text('Zona Atletas'), findsOneWidget);
      expect(_colorDe(tester, '12,1\u00A0%'), const Color(0xFF2D9B60));
    });

    testWidgets('25,16 hombre: Obesidad, rojo', (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const BodyCompositionScreen(),
        usuarioConGrasa(25.16),
      ));
      await tester.pump();

      expect(find.text('25,2\u00A0%'), findsOneWidget);
      expect(find.text('Zona Obesidad'), findsOneWidget);
      expect(_colorDe(tester, '25,2\u00A0%'), Colors.redAccent);
    });
  });

  group('Tarjeta de Perfil (hoy)', () {
    testWidgets('sin medida: "—" y "Sin medir"', (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const Scaffold(body: BodyCompositionCard()),
        usuarioConGrasa(null),
      ));
      await tester.pump();

      expect(find.text('% GRASA'), findsOneWidget);
      expect(find.text('Sin medir'), findsWidgets);
    });

    testWidgets('mujer sin cadera: "Falta cadera"', (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const Scaffold(body: BodyCompositionCard()),
        usuarioConGrasa(null, sexo: 'F', cintura: 80, cuello: 33),
      ));
      await tester.pump();

      expect(find.text('Falta cadera'), findsOneWidget);
    });

    testWidgets('Obesidad se llama "Por mejorar" y es roja', (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const Scaffold(body: BodyCompositionCard()),
        usuarioConGrasa(25.16),
      ));
      await tester.pump();

      expect(find.text('25,2\u00A0%'), findsOneWidget);
      expect(find.text('Por mejorar'), findsWidgets);
      expect(_colorDe(tester, '25,2\u00A0%'), Colors.redAccent);
      expect(find.text('Obesidad'), findsNothing);
    });

    testWidgets('19,21 hombre: Promedio, ámbar', (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const Scaffold(body: BodyCompositionCard()),
        usuarioConGrasa(19.21),
      ));
      await tester.pump();

      expect(find.text('19,2\u00A0%'), findsOneWidget);
      expect(find.text('Promedio'), findsOneWidget);
      expect(_colorDe(tester, '19,2\u00A0%'), Colors.orangeAccent);
    });

    testWidgets('31,89 mujer: Promedio, ámbar', (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const Scaffold(body: BodyCompositionCard()),
        usuarioConGrasa(31.89, sexo: 'F', cadera: 100),
      ));
      await tester.pump();

      expect(find.text('31,9\u00A0%'), findsOneWidget);
      expect(find.text('Promedio'), findsOneWidget);
      expect(_colorDe(tester, '31,9\u00A0%'), Colors.orangeAccent);
    });

    testWidgets('12,05 hombre: Atletas, verde', (tester) async {
      await tester.pumpWidget(montarConUsuario(
        const Scaffold(body: BodyCompositionCard()),
        usuarioConGrasa(12.05),
      ));
      await tester.pump();

      expect(find.text('12,1\u00A0%'), findsOneWidget);
      expect(find.text('Atletas'), findsOneWidget);
      expect(_colorDe(tester, '12,1\u00A0%'), const Color(0xFF2D9B60));
    });
  });
}
