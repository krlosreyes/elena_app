// SPEC-327: el diálogo "Diagnósticos" avisa bajo "Ninguna" solo si hay
// marcas del paso 0 (CA-9, CA-10) y el aviso se lee bien (>= 14 pt, sin gris).

import 'package:elena_app/src/features/auth/domain/health_disclaimer.dart';
import 'package:elena_app/src/features/onboarding/presentation/widgets/diagnosticos_checklist.dart';
import 'package:elena_app/src/features/streak/domain/fasting_eligibility.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Monta el diálogo con la misma regla que usa la pantalla.
class _Host extends StatefulWidget {
  const _Host(this.inicial, {this.isDark = false});
  final List<String> inicial;
  final bool isDark;
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late List<String> lista = List.of(widget.inicial);

  @override
  Widget build(BuildContext context) => MaterialApp(
        home: Scaffold(
          body: DiagnosticosChecklist(
            options: const [
              kSinPatologias,
              'Hipertensión',
              FastingPathologyFlags.diabetesMedicada,
            ],
            selected: lista,
            isDark: widget.isDark,
            onChanged: (p, v) => setState(() => lista =
                pathologiesTrasDiagnostico(
                    actual: lista, opcion: p, marcada: v)),
          ),
        ),
      );
}

void main() {
  const diab = FastingPathologyFlags.diabetesMedicada;

  testWidgets('CA-10: con marcas del paso 0 muestra el texto bajo "Ninguna"',
      (t) async {
    await t.pumpWidget(const _Host([diab, 'Hipertensión']));
    expect(find.text(kNingunaConservaPaso0ConAyuno), findsOneWidget);
  });

  testWidgets('CA-10: sin marcas del paso 0 no lo muestra', (t) async {
    await t.pumpWidget(const _Host(['Hipertensión']));
    expect(find.textContaining('Antes de comenzar'), findsNothing);
  });

  testWidgets(
      'CA-9: tras "Ninguna" la marca sigue y "Ninguna" queda sin marcar',
      (t) async {
    await t.pumpWidget(const _Host([diab, 'Hipertensión']));
    await t.tap(find.text(kSinPatologias));
    await t.pump();
    final tiles = t.widgetList<CheckboxListTile>(find.byType(CheckboxListTile));
    expect(tiles.map((c) => c.value), [false, false, true]);
    expect(find.text(kNingunaConservaPaso0ConAyuno), findsOneWidget);
  });

  testWidgets('el texto mide >= 14 pt y usa el color de los títulos',
      (t) async {
    for (final dark in [false, true]) {
      await t.pumpWidget(_Host(const [diab], isDark: dark));
      final w = t.widget<Text>(find.text(kNingunaConservaPaso0ConAyuno));
      expect(w.style!.fontSize, greaterThanOrEqualTo(14));
      expect(w.style!.color, dark ? Colors.white : const Color(0xFF0F172A));
    }
  });
}
