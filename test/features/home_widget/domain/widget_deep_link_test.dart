// SPEC-326 CA-11 — La URL del widget lleva a Hoy. El recorrido con el router
// real (con y sin sesión) está en test/router/todas_las_pantallas_test.dart.

import 'package:elena_app/src/features/home_widget/domain/widget_deep_link.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_kind.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseWidgetOpen', () {
    test('reconoce los cuatro tipos de widget', () {
      for (final k in WidgetKind.values) {
        final open = parseWidgetOpen(
          Uri.parse('elena://hoy?src=widget&kind=${k.analytics}'),
        );
        expect(open, isNotNull);
        expect(open!.kind, k);
      }
    });

    test('el mediano se reconoce como home_medium (V3, CA-V3-9)', () {
      final open = parseWidgetOpen(
        Uri.parse('elena://hoy?src=widget&kind=home_medium'),
      );
      expect(open, isNotNull);
      expect(open!.kind, WidgetKind.homeMedium);
    });

    test('un tipo desconocido abre igual, sin tipo (nunca un valor libre)', () {
      final open = parseWidgetOpen(Uri.parse('elena://hoy?src=widget&kind=x'));
      expect(open, isNotNull);
      expect(open!.kind, isNull);
      expect(
          parseWidgetOpen(Uri.parse('elena://hoy?src=widget'))!.kind, isNull);
    });

    test('lo que no viene del widget no se toca', () {
      expect(parseWidgetOpen(Uri.parse('/dashboard')), isNull);
      expect(parseWidgetOpen(Uri.parse('/open/imr')), isNull);
      expect(parseWidgetOpen(Uri.parse('elena://hoy?src=aviso')), isNull);
      // El ingreso con Google (CA-25) no se confunde con el widget.
      expect(
        parseWidgetOpen(Uri.parse(
            'com.googleusercontent.apps.123:/oauth2redirect?code=abc')),
        isNull,
      );
    });

    test('el destino es Hoy', () {
      expect(kWidgetOpenTarget, '/dashboard');
    });
  });
}
