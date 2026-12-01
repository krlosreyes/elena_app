// SPEC-310 (CA-4): la tarjeta de objetivo de grasa no muestra % ni propone
// meta cuando hay que repetir medidas, y no se activa sola.

import 'package:elena_app/src/features/goals/domain/user_goal.dart';
import 'package:elena_app/src/features/goals/presentation/goal_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _tarjeta(GoalDraft draft, ValueChanged<GoalDraft> onChanged) =>
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: GoalSuggestionCard(draft: draft, onChanged: onChanged),
        ),
      ),
    );

GoalDraft _grasa({
  double target = 20,
  double current = 25,
  bool isActive = true,
  bool remeasure = false,
  String estado = 'Obesidad',
}) =>
    GoalDraft(
      type: GoalType.bodyFatTarget,
      target: target,
      current: current,
      rationale: 'texto',
      statusLabel: estado,
      isActive: isActive,
      originalSuggestion: remeasure ? null : target,
      remeasure: remeasure,
    );

void main() {
  testWidgets('con valor válido muestra el % actual y la meta (entero)',
      (tester) async {
    await tester.pumpWidget(_tarjeta(_grasa(current: 55), (_) {}));
    expect(find.text('Obesidad'), findsOneWidget);
    expect(find.text('Actual:'), findsOneWidget);
    expect(find.text('55%'), findsOneWidget);
    expect(find.text('20%'), findsOneWidget);
  });

  testWidgets('repetir medidas: "—" en vez del % y de la meta, sin activar',
      (tester) async {
    final cambios = <GoalDraft>[];
    await tester.pumpWidget(_tarjeta(
      _grasa(
        target: 0,
        current: 0,
        isActive: false,
        remeasure: true,
        estado: 'Repite tus medidas',
      ),
      cambios.add,
    ));

    expect(find.text('Repite tus medidas'), findsOneWidget);
    // SPEC-322 separa la etiqueta de la cifra: dos "—" (actual y meta).
    expect(find.text('Actual:'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(2));
    expect(find.text('0%'), findsNothing);

    // El interruptor no lo activa.
    await tester.tap(find.byType(AnimatedAlign).first);
    await tester.pump();
    expect(cambios, isEmpty);
  });

  testWidgets('repetir medidas con una meta activa: se conserva la meta',
      (tester) async {
    final cambios = <GoalDraft>[];
    await tester.pumpWidget(_tarjeta(
      _grasa(
        target: 18,
        current: 25,
        isActive: true,
        remeasure: true,
        estado: 'Repite tus medidas',
      ),
      cambios.add,
    ));

    expect(find.text('Actual:'), findsOneWidget);
    expect(find.text('—'), findsOneWidget); // solo el actual
    expect(find.text('18%'), findsOneWidget); // la meta no cambia
    expect(find.textContaining('Sugerencia de Elena'), findsNothing);

    // Sí se puede desactivar.
    await tester.tap(find.byType(AnimatedAlign).first);
    await tester.pump();
    expect(cambios.length, 1);
    expect(cambios.single.isActive, isFalse);
    expect(cambios.single.remeasure, isTrue);
    expect(cambios.single.target, 18);
  });
}
