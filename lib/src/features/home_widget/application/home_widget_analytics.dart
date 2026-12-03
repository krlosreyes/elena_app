// SPEC-326, sección "Medición": eventos del widget del iPhone, sin datos
// personales ni de salud. Los parámetros solo toman valores de listas
// cerradas (`WidgetKind.analytics` y `WidgetGuideOutcome`).

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:elena_app/src/core/analytics/analytics_events.dart';
import 'package:elena_app/src/core/services/analytics_service.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_kind.dart';

/// Cómo se cerró la guía (lista cerrada del parámetro `outcome`).
enum WidgetGuideOutcome {
  /// "Ya lo puse".
  done('done'),

  /// "Ahora no" o gesto de volver.
  later('later');

  const WidgetGuideOutcome(this.analytics);
  final String analytics;
}

typedef AnalyticsEventSink = Future<void> Function(
  String name, {
  Map<String, Object>? params,
});
typedef AnalyticsPropertySink = Future<void> Function(
  String name,
  String? value,
);

class HomeWidgetAnalytics {
  HomeWidgetAnalytics({
    AnalyticsEventSink? logEvent,
    AnalyticsPropertySink? setUserProperty,
  })  : _logEvent = logEvent ?? AnalyticsService.logEvent,
        _setUserProperty = setUserProperty ?? AnalyticsService.setUserProperty;

  final AnalyticsEventSink _logEvent;
  final AnalyticsPropertySink _setUserProperty;

  Future<void> installed(WidgetKind kind) => _logEvent(
        AnalyticsEvents.widgetInstalled,
        params: {AnalyticsParams.widgetKind: kind.analytics},
      );

  Future<void> removed(WidgetKind kind) => _logEvent(
        AnalyticsEvents.widgetRemoved,
        params: {AnalyticsParams.widgetKind: kind.analytics},
      );

  /// [kind] es null si la URL traía un tipo fuera de la lista cerrada: se
  /// registra el toque sin parámetro.
  Future<void> opened(WidgetKind? kind) => _logEvent(
        AnalyticsEvents.widgetOpened,
        params:
            kind == null ? null : {AnalyticsParams.widgetKind: kind.analytics},
      );

  Future<void> guideShown() => _logEvent(AnalyticsEvents.widgetGuideShown);

  Future<void> guideClosed(WidgetGuideOutcome outcome) => _logEvent(
        AnalyticsEvents.widgetGuideClosed,
        params: {AnalyticsParams.outcome: outcome.analytics},
      );

  /// Propiedad de usuario `has_widget`: `yes` o `no`.
  Future<void> hasWidget(bool value) => _setUserProperty(
        AnalyticsUserProperties.hasWidget,
        value ? 'yes' : 'no',
      );
}

final homeWidgetAnalyticsProvider = Provider<HomeWidgetAnalytics>(
  (ref) => HomeWidgetAnalytics(),
);
