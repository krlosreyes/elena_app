// Puente falso para las pruebas del widget (SPEC-326): registra las llamadas
// y guarda el contenido como lo haría el App Group.

import 'package:elena_app/src/features/home_widget/domain/home_widget_bridge.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_kind.dart';

class FakeHomeWidgetBridge implements HomeWidgetBridge {
  /// Contenido actual del "App Group": snapshot de la cuenta.
  String? stored;

  /// Ajuste de ocultar: vive aparte del snapshot, como en el teléfono.
  bool hideOnLock = false;

  /// Orden de las llamadas: 'write', 'clear', 'reload', 'setHide:true'…
  final List<String> calls = [];

  /// Cada texto escrito, en orden.
  final List<String> writes = [];

  bool supports = true;
  InstalledWidgets installed = const InstalledWidgets(supported: true);
  bool failWrites = false;

  int get writeCount => writes.length;
  int get clearCount => calls.where((c) => c == 'clear').length;
  int get reloadCount => calls.where((c) => c == 'reload').length;

  @override
  Future<bool> supportsWidgets() async => supports;

  @override
  Future<void> write(String json) async {
    if (failWrites) throw StateError('sin App Group');
    calls.add('write');
    writes.add(json);
    stored = json;
  }

  @override
  Future<void> clear() async {
    calls.add('clear');
    stored = null; // el ajuste de ocultar NO se toca
  }

  @override
  Future<void> reload() async => calls.add('reload');

  @override
  Future<InstalledWidgets> installedWidgets() async => installed;

  @override
  Future<bool> getHideOnLock() async => hideOnLock;

  @override
  Future<void> setHideOnLock(bool value) async {
    calls.add('setHide:$value');
    hideOnLock = value;
  }
}
