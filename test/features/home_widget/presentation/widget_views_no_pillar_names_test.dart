// SPEC-326 (V4, CA-V4-17) — El mediano no muestra los nombres de los pilares
// como texto visible. Las vistas SwiftUI no se compilan en el paquete de
// pruebas Swift (ElenaWidgetTests solo lleva Foundation), así que esta prueba
// revisa el código fuente: ningún `Text(...)` ni `Label(...)` de
// `WidgetViews.swift` recibe el nombre de un pilar. Los nombres solo llegan a
// VoiceOver (`accessibilityLabel`, `name:` de `GoalBadge`). Las capturas con
// el arnés (prefijo `v4-`) lo confirman a ojo en todos los tamaños de texto.
//
// La búsqueda no depende de los saltos de línea: se une el fuente, se quitan
// los comentarios de línea y se normaliza el espacio, y se revisa cada
// `Text(`/`Label(` hasta su paréntesis de cierre (aunque el nombre vaya en
// la línea siguiente). NO cubre: nombres que lleguen por una constante o una
// variable intermedia (`let t = pillar.name; Text(t)`), `Text` armado con
// funciones de otros archivos, ni `.name` pasado a vistas propias; para eso
// están las capturas y la revisión de qa-auditor.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final source = File('ios/ElenaWidget/WidgetViews.swift').readAsLinesSync();
  final names = RegExp(r'\.name\b|Sueño|Agua|Ejercicio|Comida');

  /// Fuente sin comentarios de línea, unida y con el espacio normalizado.
  String joined() => source
      .where((l) => !l.trimLeft().startsWith('//'))
      .join(' ')
      .replaceAll(RegExp(r'\s+'), ' ');

  /// Contenido de cada `Text(`/`Label(` hasta su paréntesis de cierre.
  List<String> visibleCalls(String text) {
    final calls = <String>[];
    for (final m in RegExp(r'\b(Text|Label)\(').allMatches(text)) {
      var depth = 1;
      var i = m.end;
      while (i < text.length && depth > 0) {
        final c = text[i];
        if (c == '(') depth++;
        if (c == ')') depth--;
        i++;
      }
      calls.add(text.substring(m.start, i));
    }
    return calls;
  }

  test('el detector encuentra un Text con el nombre en la línea siguiente', () {
    const sample = 'Text(\n    pillar.name\n)';
    final calls = visibleCalls(sample.replaceAll(RegExp(r'\s+'), ' '));
    expect(calls.where(names.hasMatch), hasLength(1));
  });

  test('ningún Text ni Label recibe el nombre de un pilar', () {
    final calls = visibleCalls(joined());
    expect(calls, isNotEmpty);
    expect(calls.where(names.hasMatch).toList(), isEmpty);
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
