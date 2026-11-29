// SPEC-322 (CA-9 y CA-7 del encabezado): la pantalla Objetivos completa con
// el texto más grande del sistema. A 390 × 844 pt, perfil ficticio con las 7
// metas activas: sin excepción de layout y con el botón "Confirmar 7
// objetivos" visible completo.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:elena_app/src/core/accessibility/min_size_text_scaler.dart';
import 'package:elena_app/src/features/goals/domain/user_goal.dart';
import 'package:elena_app/src/features/goals/presentation/goal_setup_screen.dart';

import '../../../router/_support/app_harness.dart';
import '_support/goal_harness.dart';

/// Las 7 metas activas (salen del enum; el valor es ficticio).
Map<GoalType, UserGoal> _sieteMetasActivas() => {
      for (final tipo in GoalType.values)
        tipo: UserGoal(
          type: tipo,
          targetValue: switch (tipo) {
            GoalType.weightTarget => 80.0,
            GoalType.bodyFatTarget => 20.0,
            GoalType.fastingDaysPerWeek => 5.0,
            GoalType.exerciseMinPerDay => 35.0,
            GoalType.sleepHoursPerNight => 8.0,
            GoalType.hydrationLitersPerDay => 3.0,
            GoalType.nutritionADominantPercent => 70.0,
          },
          startValue: 1,
          createdAt: DateTime(2026, 1, 1),
        ),
    };

/// Mayor tamaño de accesibilidad de iOS (P3).
const double kEscalaMaxima = 3.12;

void main() {
  setUpAll(prepararEntornoDePrueba);

  for (final escala in [1.0, 2.0, kEscalaMaxima]) {
    testWidgets('con las 7 metas activas y texto ×$escala no desborda',
        (tester) async {
      await montarPantallaDeObjetivos(
        tester,
        escala: escala,
        metasGuardadas: _sieteMetasActivas(),
      );
      expect(tester.takeException(), isNull);

      // El botón dice 7 y se ve completo dentro de su caja.
      final texto = find.text('Confirmar 7 objetivos');
      expect(texto, findsOneWidget);
      final boton = find.byType(ElevatedButton);
      final RenderParagraph parrafo = tester.renderObject(texto);
      expect(parrafo.didExceedMaxLines, isFalse);
      final Rect cajaBoton = tester.getRect(boton);
      final Rect cajaTexto = tester.getRect(texto);
      expect(cajaBoton.contains(cajaTexto.topLeft), isTrue,
          reason: 'el texto del botón queda cortado por arriba o la izquierda');
      expect(cajaBoton.contains(cajaTexto.bottomRight - const Offset(1, 1)),
          isTrue,
          reason: 'el texto del botón queda cortado por abajo o la derecha');
      // El botón entra en la pantalla.
      expect(cajaBoton.bottom, lessThanOrEqualTo(844));
    });
  }

  testWidgets('el encabezado y el resto de textos declaran 12,5 pt o más',
      (tester) async {
    await montarPantallaDeObjetivos(
      tester,
      conPiso: false,
      metasGuardadas: _sieteMetasActivas(),
    );
    expect(find.textContaining('Calculé estos objetivos'), findsOneWidget);
    final menores = <String>[];
    for (final elemento in find
        .descendant(
          of: find.byType(GoalSetupScreen),
          matching: find.byType(RichText),
          skipOffstage: false,
        )
        .evaluate()) {
      for (final t in tramosDe(elemento.widget as RichText)) {
        final double? tam = t.estilo.fontSize;
        if (tam == null || tam < kMinReadableFontSize) {
          final String corto =
              t.texto.length > 40 ? '${t.texto.substring(0, 40)}…' : t.texto;
          menores.add('"$corto" = $tam');
        }
      }
    }
    expect(menores, isEmpty, reason: 'textos declarados por debajo de 12,5 pt');
  });
}
