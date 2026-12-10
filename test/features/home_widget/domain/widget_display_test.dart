// SPEC-326 — Qué muestra el widget en cada instante. Los casos salen de
// `ios/ElenaWidgetTests/Fixtures/widget_cases.json`, el MISMO archivo que
// lee la prueba Swift: así Dart y Swift no pueden divergir sin que una
// de las dos pruebas falle (pruebas 3 y 10 de la SPEC).

import 'dart:convert';
import 'dart:io';

import 'package:elena_app/src/features/home_widget/domain/widget_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final file = File('ios/ElenaWidgetTests/Fixtures/widget_cases.json');
  final cases = (jsonDecode(file.readAsStringSync())['cases'] as List)
      .cast<Map<String, dynamic>>();

  group('SPEC-326 — resolveWidgetDisplay con los casos compartidos', () {
    test('el archivo de casos no está vacío', () {
      expect(cases, isNotEmpty);
    });

    for (final c in cases) {
      test(c['name'] as String, () {
        final raw = c.containsKey('snapshotRaw')
            ? c['snapshotRaw'] as String
            : jsonEncode(c['snapshot']);
        final snapshot = WidgetSnapshot.decode(raw);
        final now = DateTime.fromMillisecondsSinceEpoch(c['nowMs'] as int);
        final display = resolveWidgetDisplay(
          snapshot,
          now: now,
          hideOnLock: c['hideOnLock'] as bool,
          deviceLocked: c['deviceLocked'] as bool,
        );
        final expected = c['expect'] as Map<String, dynamic>;
        expect(display.state.code, expected['state']);
        expect(display.goalsVisible, expected['goalsVisible']);
        // V4: qué pilares del `progress` se leen y si el sueño es estimado.
        if (expected.containsKey('progressPillars')) {
          final p = snapshot.progress;
          final read = <String>[
            if (p?.sleep != null) 'sleep',
            if (p?.water != null) 'water',
            if (p?.exercise != null) 'exercise',
            if (p?.meals != null) 'meals',
          ];
          expect(read, expected['progressPillars']);
          expect(p?.sleep?.estimated ?? false, expected['sleepEstimated']);
        }
      });
    }
  });
}
