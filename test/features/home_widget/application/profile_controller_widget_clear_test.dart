// SPEC-326 CA-15: al cerrar sesión y al eliminar la cuenta se borra el
// snapshot del widget (`clear()`), de modo que el widget pasa a E0. Quitar
// la llamada en `ProfileController.signOut` o `deleteAccount` debe hacer
// fallar estas pruebas.

import 'package:elena_app/src/features/auth/application/profile_controller.dart';
import 'package:elena_app/src/features/auth/domain/auth_repository.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/home_widget/application/home_widget_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_home_widget_bridge.dart';

/// Registra en una lista común lo que hace el puente y el repositorio, para
/// comprobar el orden.
class _LoggingBridge extends FakeHomeWidgetBridge {
  _LoggingBridge(this.events);
  final List<String> events;

  @override
  Future<void> clear() async {
    events.add('widget.clear');
    await super.clear();
  }
}

class _Repo implements AuthRepository {
  _Repo(this.events);
  final List<String> events;

  @override
  Future<void> signOut() async => events.add('repo.signOut');

  @override
  Future<void> deleteAccount() async => events.add('repo.deleteAccount');

  @override
  List<AuthProviderKind> currentUserProviders() =>
      const [AuthProviderKind.password];

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  late List<String> events;
  late _LoggingBridge bridge;
  late ProviderContainer container;

  setUp(() {
    events = [];
    bridge = _LoggingBridge(events)..stored = '{"cuenta":"de prueba"}';
    container = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(_Repo(events)),
      homeWidgetBridgeProvider.overrideWithValue(bridge),
    ]);
  });

  tearDown(() => container.dispose());

  test('signOut borra el snapshot del widget ANTES de cerrar la sesión',
      () async {
    await container.read(profileControllerProvider.notifier).signOut();

    expect(bridge.clearCount, 1);
    expect(bridge.stored, isNull);
    expect(events, ['widget.clear', 'repo.signOut']);
  });

  test('deleteAccount borra el snapshot del widget al eliminar la cuenta',
      () async {
    await container.read(profileControllerProvider.notifier).deleteAccount();

    expect(bridge.clearCount, 1);
    expect(bridge.stored, isNull);
    expect(events, contains('repo.deleteAccount'));
    expect(events, contains('widget.clear'));
  });
}
