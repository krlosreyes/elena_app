// SPEC-326 CA-22 — Eventos de Analytics del widget: están en el catálogo,
// sus parámetros solo toman valores de listas cerradas y no llevan datos
// personales.

import 'package:elena_app/src/core/analytics/analytics_events.dart';
import 'package:elena_app/src/features/home_widget/application/home_widget_analytics.dart';
import 'package:elena_app/src/features/home_widget/application/home_widget_providers.dart';
import 'package:elena_app/src/features/home_widget/application/widget_install_providers.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_kind.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_home_widget_bridge.dart';

class Recorder {
  final List<(String, Map<String, Object>?)> events = [];
  final List<(String, String?)> properties = [];

  HomeWidgetAnalytics get analytics => HomeWidgetAnalytics(
        logEvent: (name, {params}) async => events.add((name, params)),
        setUserProperty: (name, value) async => properties.add((name, value)),
      );

  List<String> get names => [for (final e in events) e.$1];

  /// `nombre` o `nombre:clave=valor`: los mapas no se comparan por valor.
  List<String> get shown => [for (final e in events) show(e.$1, e.$2)];
}

String show(String name, Map<String, Object>? params) => params == null
    ? name
    : '$name:${params.entries.map((e) => '${e.key}=${e.value}').join(',')}';

void main() {
  group('Catálogo (CA-22)', () {
    const widgetEvents = [
      AnalyticsEvents.widgetInstalled,
      AnalyticsEvents.widgetRemoved,
      AnalyticsEvents.widgetOpened,
      AnalyticsEvents.widgetGuideShown,
      AnalyticsEvents.widgetGuideClosed,
    ];

    test('los cinco eventos están en AnalyticsEvents.all', () {
      expect(AnalyticsEvents.all, containsAll(widgetEvents));
    });

    test('los nombres son los de la SPEC y no se repiten', () {
      expect(widgetEvents, [
        'widget_installed',
        'widget_removed',
        'widget_opened',
        'widget_guide_shown',
        'widget_guide_closed',
      ]);
      expect(AnalyticsEvents.all.toSet().length, AnalyticsEvents.all.length);
    });

    test('parámetro y propiedad de usuario', () {
      expect(AnalyticsParams.widgetKind, 'widget_kind');
      expect(AnalyticsUserProperties.hasWidget, 'has_widget');
    });

    test('listas cerradas de valores', () {
      expect(WidgetKind.values.map((k) => k.analytics),
          ['lock_rect', 'lock_circular', 'home_small', 'home_medium']);
      expect(
          WidgetGuideOutcome.values.map((o) => o.analytics), ['done', 'later']);
    });
  });

  group('HomeWidgetAnalytics', () {
    test('cada evento lleva solo su parámetro de lista cerrada', () async {
      final r = Recorder();
      final a = r.analytics;
      await a.installed(WidgetKind.lockRect);
      await a.removed(WidgetKind.homeSmall);
      await a.opened(WidgetKind.lockCircular);
      await a.installed(WidgetKind.homeMedium);
      await a.removed(WidgetKind.homeMedium);
      await a.opened(WidgetKind.homeMedium);
      await a.guideShown();
      await a.guideClosed(WidgetGuideOutcome.done);
      await a.guideClosed(WidgetGuideOutcome.later);

      expect(r.shown, [
        'widget_installed:widget_kind=lock_rect',
        'widget_removed:widget_kind=home_small',
        'widget_opened:widget_kind=lock_circular',
        'widget_installed:widget_kind=home_medium',
        'widget_removed:widget_kind=home_medium',
        'widget_opened:widget_kind=home_medium',
        'widget_guide_shown',
        'widget_guide_closed:outcome=done',
        'widget_guide_closed:outcome=later',
      ]);
    });

    test('un toque con tipo desconocido se registra sin parámetro', () async {
      final r = Recorder();
      await r.analytics.opened(null);
      expect(r.shown, ['widget_opened']);
    });

    test('has_widget es yes o no', () async {
      final r = Recorder();
      await r.analytics.hasWidget(true);
      await r.analytics.hasWidget(false);
      expect(r.properties, [('has_widget', 'yes'), ('has_widget', 'no')]);
    });
  });

  group('widget_installed / widget_removed al consultar a iOS', () {
    late FakeHomeWidgetBridge bridge;
    late Recorder rec;
    late ProviderContainer container;

    Future<void> query(InstalledWidgets next) async {
      bridge.installed = next;
      await container.read(installedWidgetsProvider.notifier).refresh();
    }

    setUp(() {
      bridge = FakeHomeWidgetBridge();
      rec = Recorder();
      container = ProviderContainer(overrides: [
        homeWidgetBridgeProvider.overrideWithValue(bridge),
        homeWidgetAnalyticsProvider.overrideWithValue(rec.analytics),
      ]);
      addTearDown(container.dispose);
    });

    Future<void> start(InstalledWidgets first) async {
      bridge.installed = first;
      container.listen(installedWidgetsProvider, (_, __) {});
      await pumpEventQueue();
    }

    test('la primera consulta fija la línea de base: no hay eventos', () async {
      await start(const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.homeSmall},
      ));
      expect(rec.names, isEmpty);
      expect(rec.properties, [('has_widget', 'yes')]);
    });

    test('aparece un widget nuevo: widget_installed', () async {
      await start(const InstalledWidgets(supported: true));
      await query(const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.lockRect},
      ));
      expect(rec.shown, ['widget_installed:widget_kind=lock_rect']);
      expect(rec.properties, [('has_widget', 'no'), ('has_widget', 'yes')]);
    });

    test('desaparece uno: widget_removed', () async {
      await start(const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.lockRect, WidgetKind.homeSmall},
      ));
      await query(const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.homeSmall},
      ));
      expect(rec.shown, ['widget_removed:widget_kind=lock_rect']);
      // Sigue habiendo un widget: la propiedad no cambia.
      expect(rec.properties, [('has_widget', 'yes')]);
    });

    test('de ningún widget a solo un mediano: widget_installed home_medium',
        () async {
      await start(const InstalledWidgets(supported: true));
      await query(const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.homeMedium},
      ));
      expect(rec.shown, ['widget_installed:widget_kind=home_medium']);
      expect(rec.properties, [('has_widget', 'no'), ('has_widget', 'yes')]);
    });

    test('quitar el último widget cambia has_widget a no', () async {
      await start(const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.homeSmall},
      ));
      await query(const InstalledWidgets(supported: true));
      expect(rec.properties, [('has_widget', 'yes'), ('has_widget', 'no')]);
    });

    test('una consulta fallida no cuenta como "se quitaron los widgets"',
        () async {
      await start(const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.homeSmall},
      ));
      await query(const InstalledWidgets(supported: true, queryFailed: true));
      expect(rec.events, isEmpty);
      // Y la siguiente buena compara contra la última buena.
      await query(const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.homeSmall},
      ));
      expect(rec.events, isEmpty);
    });

    test('iOS 15: no se registra nada', () async {
      await start(InstalledWidgets.unsupported);
      expect(rec.events, isEmpty);
      expect(rec.properties, isEmpty);
    });

    test('sin cambios no hay eventos', () async {
      await start(const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.lockCircular},
      ));
      await query(const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.lockCircular},
      ));
      expect(rec.events, isEmpty);
    });
  });
}
