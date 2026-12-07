// SPEC-326 CA-20 — Visibilidad de la fila "Pon a Elena en tu pantalla".

import 'package:elena_app/src/features/home_widget/domain/widget_kind.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  bool show({
    bool supports = true,
    Set<WidgetKind> kinds = const {},
    bool failed = false,
  }) =>
      shouldShowWidgetRow(
        supportsWidgets: supports,
        installedKinds: kinds,
        queryFailed: failed,
      );

  group('shouldShowWidgetRow', () {
    test('iOS 15 (o sin soporte): nunca', () {
      expect(show(supports: false), isFalse);
      expect(show(supports: false, failed: true), isFalse);
      expect(show(supports: false, kinds: {WidgetKind.homeSmall}), isFalse);
    });

    test('iOS 16 sin widgets: se ve', () {
      expect(show(), isTrue);
    });

    test('con cada uno de los cuatro tipos: no se ve (PN-1 por defecto)', () {
      for (final k in WidgetKind.values) {
        expect(show(kinds: {k}), isFalse, reason: k.name);
      }
    });

    test('con varios tipos: no se ve', () {
      expect(show(kinds: WidgetKind.values.toSet()), isFalse);
    });

    test('la consulta falla: se ve (mejor una fila de más)', () {
      expect(show(failed: true), isTrue);
      expect(show(failed: true, kinds: {WidgetKind.lockRect}), isTrue);
    });
  });

  group('WidgetKind', () {
    test('nombres de Analytics: lista cerrada', () {
      expect(WidgetKind.values.map((k) => k.analytics),
          ['lock_rect', 'lock_circular', 'home_small', 'home_medium']);
    });

    test('traduce las familias de WidgetKit', () {
      expect(
          WidgetKind.fromFamily('accessoryRectangular'), WidgetKind.lockRect);
      expect(
          WidgetKind.fromFamily('accessoryCircular'), WidgetKind.lockCircular);
      expect(WidgetKind.fromFamily('systemSmall'), WidgetKind.homeSmall);
      // SPEC-326 V3: el mediano pasó a ser de Elena (antes daba null).
      expect(WidgetKind.fromFamily('systemMedium'), WidgetKind.homeMedium);
      // El grande sigue sin ser de Elena.
      expect(WidgetKind.fromFamily('systemLarge'), isNull);
      expect(WidgetKind.fromFamily(null), isNull);
    });
  });
}
