// SPEC-326: qué widgets de Elena hay puestos y el ajuste "Ocultar mis datos
// en la pantalla de bloqueo". La respuesta de iOS vive solo en memoria: no
// se guarda en Firestore (decisión 8). El ajuste vive en el teléfono (App
// Group), no en la cuenta.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:elena_app/src/features/home_widget/application/home_widget_providers.dart';
import 'package:elena_app/src/features/home_widget/domain/home_widget_bridge.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_kind.dart';

/// Pregunta a iOS qué widgets de Elena hay puestos. Se llama al abrir la app
/// (al crearse), al volver a primer plano, al abrir Perfil y al tocar "Ya lo
/// puse".
class InstalledWidgetsNotifier extends StateNotifier<InstalledWidgets> {
  InstalledWidgetsNotifier(this._bridge) : super(InstalledWidgets.unsupported) {
    refresh();
  }

  final HomeWidgetBridge _bridge;

  /// Evita que dos consultas seguidas (p. ej. resumed + abrir Perfil)
  /// pisen la respuesta de la otra.
  int _generation = 0;

  Future<void> refresh() async {
    final generation = ++_generation;
    final next = await _bridge.installedWidgets();
    if (!mounted || generation != _generation) return;
    state = next;
  }
}

final installedWidgetsProvider =
    StateNotifierProvider<InstalledWidgetsNotifier, InstalledWidgets>(
  (ref) => InstalledWidgetsNotifier(ref.watch(homeWidgetBridgeProvider)),
);

/// ¿Se ve la fila "Pon a Elena en tu pantalla" en Perfil? (CA-20)
final showWidgetRowProvider = Provider<bool>((ref) {
  final installed = ref.watch(installedWidgetsProvider);
  return shouldShowWidgetRow(
    supportsWidgets: installed.supported,
    installedKinds: installed.kinds,
    queryFailed: installed.queryFailed,
  );
});

/// ¿El teléfono admite widgets (iOS 16 o posterior)? Gobierna también si se
/// muestra el ajuste de ocultar (CA-21). Hasta que iOS responde, no.
final supportsWidgetsProvider = Provider<bool>(
  (ref) => ref.watch(installedWidgetsProvider.select((s) => s.supported)),
);

/// Ajuste "Ocultar mis datos en la pantalla de bloqueo". Por defecto
/// desactivado; se conserva al cerrar sesión (CA-14, CA-15).
class HideOnLockNotifier extends StateNotifier<bool> {
  HideOnLockNotifier(this._bridge) : super(false) {
    _load();
  }

  final HomeWidgetBridge _bridge;

  /// La persona ya tocó el interruptor: la lectura inicial, que puede llegar
  /// después, no debe pisar su elección.
  bool _touched = false;

  Future<void> _load() async {
    final saved = await _bridge.getHideOnLock();
    if (mounted && !_touched) state = saved;
  }

  Future<void> set(bool value) async {
    _touched = true;
    final previous = state;
    state = value;
    try {
      // El lado nativo guarda el ajuste y pide redibujar los widgets.
      await _bridge.setHideOnLock(value);
    } catch (_) {
      if (mounted) state = previous;
    }
  }
}

final hideOnLockProvider = StateNotifierProvider<HideOnLockNotifier, bool>(
  (ref) => HideOnLockNotifier(ref.watch(homeWidgetBridgeProvider)),
);
