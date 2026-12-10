// SPEC-326 (V4, CA-V4-17) — El mediano no muestra los nombres de los pilares
// como texto visible. Las vistas SwiftUI no se compilan en el paquete de
// pruebas Swift (ElenaWidgetTests solo lleva Foundation), así que esta prueba
// revisa el código fuente: ningún `Text(...)` ni `Label(...)` de
// `WidgetViews.swift` recibe el nombre de un pilar. Los nombres solo llegan a
// VoiceOver (`accessibilityLabel`, `name:` de `GoalBadge`). Las capturas con
// el arnés (prefijo `v4-`) lo confirman a ojo en todos los tamaños de texto.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final source = File('ios/ElenaWidget/WidgetViews.swift').readAsLinesSync();
  final names = RegExp(r'\.name\b|Sueño|Agua|Ejercicio|Comida');

  test('ningún Text ni Label recibe el nombre de un pilar', () {
    final visible = RegExp(r'\b(Text|Label)\(');
    final offenders = <String>[];
    for (var i = 0; i < source.length; i++) {
      final line = source[i];
      if (line.trimLeft().startsWith('//')) continue;
      if (visible.hasMatch(line) && names.hasMatch(line)) {
        offenders.add('${i + 1}: $line');
      }
    }
    expect(offenders, isEmpty);
  });

  test('el nombre solo se usa para VoiceOver', () {
    final uses = <String>[];
    for (var i = 0; i < source.length; i++) {
      final line = source[i];
      if (line.trimLeft().startsWith('//')) continue;
      if (RegExp(r'\.name\b').hasMatch(line)) uses.add(line.trim());
    }
    // `name: pillar.name` (GoalBadge, que lo pone en accessibilityLabel) y
    // `pillarSpoken` en WidgetPresentation.swift.
    expect(uses, isNotEmpty);
    expect(uses.every((u) => u.contains('name: ')), isTrue, reason: '$uses');
  });
}
