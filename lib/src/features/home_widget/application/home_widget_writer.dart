// SPEC-326: escribe el snapshot en el App Group solo si cambió (CA-13) y
// pide a iOS que redibuje. No lanza: un widget que no se actualiza no debe
// romper la app.

import 'package:elena_app/src/core/services/app_logger.dart';
import 'package:elena_app/src/features/home_widget/domain/home_widget_bridge.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_snapshot.dart';

class HomeWidgetWriter {
  HomeWidgetWriter(this._bridge);

  final HomeWidgetBridge _bridge;

  /// Último texto escrito en esta sesión; null = nada escrito (o borrado).
  String? _last;

  /// Escribe [snapshot] si es distinto del último. Devuelve true si escribió.
  Future<bool> write(WidgetSnapshot snapshot) async {
    final json = snapshot.encode();
    if (json == _last) return false;
    try {
      await _bridge.write(json);
      _last = json;
      await _bridge.reload();
      return true;
    } catch (e) {
      AppLogger.debug('[HomeWidget] No se pudo escribir el snapshot: $e');
      return false;
    }
  }

  /// Borra todos los datos de la cuenta del almacenamiento compartido y
  /// pide redibujar: el widget pasa a E0 (CA-15, CA-16). No toca el ajuste
  /// de ocultar.
  Future<void> clear() async {
    _last = null;
    try {
      await _bridge.clear();
      await _bridge.reload();
    } catch (e) {
      AppLogger.debug('[HomeWidget] No se pudo borrar el snapshot: $e');
    }
  }

  /// Pide a iOS que redibuje sin escribir (al pasar a segundo plano).
  Future<void> reload() async {
    try {
      await _bridge.reload();
    } catch (e) {
      AppLogger.debug('[HomeWidget] No se pudo pedir el redibujado: $e');
    }
  }
}
