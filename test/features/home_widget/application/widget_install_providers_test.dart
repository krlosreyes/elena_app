// SPEC-326 — Widgets puestos, fila de Perfil y ajuste de ocultar.
// CA-14 (ajuste desactivado por defecto), CA-15 (se conserva al cerrar
// sesión), CA-20 (visibilidad de la fila) y CA-21 (iOS 15).

import 'package:elena_app/src/features/home_widget/application/home_widget_analytics.dart';
import 'package:elena_app/src/features/home_widget/application/home_widget_providers.dart';
import 'package:elena_app/src/features/home_widget/application/widget_install_providers.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_kind.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_home_widget_bridge.dart';

/// Analytics mudo: estas pruebas no miden eventos.
final _quiet = HomeWidgetAnalytics(
  logEvent: (name, {params}) async {},
  setUserProperty: (name, value) async {},
);

void main() {
  late FakeHomeWidgetBridge bridge;
  late ProviderContainer container;

  ProviderContainer make() {
    final c = ProviderContainer(overrides: [
      homeWidgetBridgeProvider.overrideWithValue(bridge),
      homeWidgetAnalyticsProvider.overrideWithValue(_quiet),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  setUp(() => bridge = FakeHomeWidgetBridge());

  Future<void> settle() => pumpEventQueue(times: 20);

  group('fila "Pon a Elena en tu pantalla" (CA-20)', () {
    test('iOS 16 sin widgets: se ve', () async {
      bridge.installed = const InstalledWidgets(supported: true);
      container = make();
      container.listen(showWidgetRowProvider, (_, __) {});
      await settle();
      expect(container.read(showWidgetRowProvider), isTrue);
    });

    test('mientras iOS no responde todavía no se ve (sin parpadeo)', () {
      container = make();
      expect(container.read(showWidgetRowProvider), isFalse);
    });

    test('con un widget puesto, desaparece; al quitarlo, vuelve', () async {
      bridge.installed = const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.homeSmall},
      );
      container = make();
      container.listen(showWidgetRowProvider, (_, __) {});
      await settle();
      expect(container.read(showWidgetRowProvider), isFalse);

      bridge.installed = const InstalledWidgets(supported: true);
      await container.read(installedWidgetsProvider.notifier).refresh();
      expect(container.read(showWidgetRowProvider), isTrue);
    });

    test('con solo un mediano puesto, desaparece; al quitarlo, vuelve (V3)',
        () async {
      bridge.installed = const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.homeMedium},
      );
      container = make();
      container.listen(showWidgetRowProvider, (_, __) {});
      await settle();
      expect(container.read(showWidgetRowProvider), isFalse);

      bridge.installed = const InstalledWidgets(supported: true);
      await container.read(installedWidgetsProvider.notifier).refresh();
      expect(container.read(showWidgetRowProvider), isTrue);
    });

    test('la consulta falla: se ve', () async {
      bridge.installed =
          const InstalledWidgets(supported: true, queryFailed: true);
      container = make();
      container.listen(showWidgetRowProvider, (_, __) {});
      await settle();
      expect(container.read(showWidgetRowProvider), isTrue);
    });

    test('iOS 15: ni fila ni ajuste (CA-21)', () async {
      bridge.installed = InstalledWidgets.unsupported;
      container = make();
      container.listen(showWidgetRowProvider, (_, __) {});
      container.listen(supportsWidgetsProvider, (_, __) {});
      await settle();
      expect(container.read(showWidgetRowProvider), isFalse);
      expect(container.read(supportsWidgetsProvider), isFalse);
    });

    test('el ajuste se ofrece en iOS 16 aunque ya haya un widget puesto',
        () async {
      bridge.installed = const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.lockRect, WidgetKind.lockCircular},
      );
      container = make();
      container.listen(supportsWidgetsProvider, (_, __) {});
      await settle();
      expect(container.read(supportsWidgetsProvider), isTrue);
    });

    test('dos consultas seguidas: gana la última', () async {
      bridge.installed = const InstalledWidgets(supported: true);
      container = make();
      container.listen(installedWidgetsProvider, (_, __) {});
      final notifier = container.read(installedWidgetsProvider.notifier);
      bridge.installed = const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.homeSmall},
      );
      await Future.wait([notifier.refresh(), notifier.refresh()]);
      expect(container.read(installedWidgetsProvider).kinds,
          {WidgetKind.homeSmall});
    });
  });

  group('ajuste "Ocultar mis datos en la pantalla de bloqueo"', () {
    test('en una instalación nueva está desactivado (CA-14)', () async {
      container = make();
      container.listen(hideOnLockProvider, (_, __) {});
      await settle();
      expect(container.read(hideOnLockProvider), isFalse);
      expect(bridge.hideOnLock, isFalse);
    });

    test('al activarlo y desactivarlo se guarda en el teléfono', () async {
      container = make();
      container.listen(hideOnLockProvider, (_, __) {});
      await container.read(hideOnLockProvider.notifier).set(true);
      expect(container.read(hideOnLockProvider), isTrue);
      expect(bridge.hideOnLock, isTrue);
      await container.read(hideOnLockProvider.notifier).set(false);
      expect(bridge.hideOnLock, isFalse);
    });

    test('lee el valor guardado al arrancar', () async {
      bridge.hideOnLock = true;
      container = make();
      container.listen(hideOnLockProvider, (_, __) {});
      await settle();
      expect(container.read(hideOnLockProvider), isTrue);
    });

    test('se conserva al cerrar sesión (borrar los datos no lo toca, CA-15)',
        () async {
      container = make();
      container.listen(hideOnLockProvider, (_, __) {});
      await container.read(hideOnLockProvider.notifier).set(true);
      await bridge.clear(); // lo que hace el cierre de sesión
      expect(bridge.hideOnLock, isTrue);
      expect(container.read(hideOnLockProvider), isTrue);
    });

    test('si guardar falla, vuelve al valor anterior', () async {
      final failing = _FailingBridge();
      final c = ProviderContainer(overrides: [
        homeWidgetBridgeProvider.overrideWithValue(failing),
      ]);
      addTearDown(c.dispose);
      c.listen(hideOnLockProvider, (_, __) {});
      await c.read(hideOnLockProvider.notifier).set(true);
      expect(c.read(hideOnLockProvider), isFalse);
    });
  });
}

class _FailingBridge extends FakeHomeWidgetBridge {
  @override
  Future<void> setHideOnLock(bool value) async => throw StateError('falla');
}
