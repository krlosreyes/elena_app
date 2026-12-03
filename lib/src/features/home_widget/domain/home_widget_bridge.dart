// SPEC-326: contrato del puente con iOS (App Group + WidgetCenter). La
// implementación vive en `data/`; el dominio solo declara qué necesita.

import 'package:elena_app/src/features/home_widget/domain/widget_kind.dart';

abstract class HomeWidgetBridge {
  /// El teléfono admite widgets (iOS 16 o posterior).
  Future<bool> supportsWidgets();

  /// Guarda el snapshot (texto JSON) en el App Group.
  Future<void> write(String json);

  /// Borra el snapshot (todos los datos de la cuenta). NO toca el ajuste de
  /// ocultar, que es del teléfono (CA-15).
  Future<void> clear();

  /// Pide a iOS que redibuje los widgets.
  Future<void> reload();

  /// Widgets de Elena puestos. No lanza: si falla, `queryFailed`.
  Future<InstalledWidgets> installedWidgets();

  /// Ajuste "Ocultar mis datos en la pantalla de bloqueo" (por defecto
  /// `false`). Se guarda en el teléfono, fuera del bloque de la cuenta.
  Future<bool> getHideOnLock();
  Future<void> setHideOnLock(bool value);
}
