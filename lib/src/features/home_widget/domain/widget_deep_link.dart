// SPEC-326: la URL con la que el widget abre la app. Dart puro.
//
// Los cuatro widgets abren `elena://hoy?src=widget&kind=lock_rect|
// lock_circular|home_small|home_medium`. iOS entrega esa URL a Flutter como cualquier
// otra ruta y el redirect del router la lleva a Hoy (`/dashboard`) con la
// app cerrada, en segundo plano o abierta en otra pantalla (CA-11). Sin
// sesión, el redirect de siempre manda al ingreso.

import 'package:elena_app/src/features/home_widget/domain/widget_kind.dart';

/// Ruta de destino: Hoy.
const String kWidgetOpenTarget = '/dashboard';

/// Un toque en el widget. [kind] es null si la URL traía un tipo que no
/// está en la lista cerrada (nunca se manda a Analytics un valor libre).
class WidgetOpen {
  const WidgetOpen(this.kind);
  final WidgetKind? kind;
}

/// Interpreta [uri] como un toque en el widget, o null si no lo es.
WidgetOpen? parseWidgetOpen(Uri uri) {
  if (uri.queryParameters['src'] != 'widget') return null;
  return WidgetOpen(WidgetKind.fromAnalytics(uri.queryParameters['kind']));
}
