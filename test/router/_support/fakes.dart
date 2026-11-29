// SPEC-316: dobles compartidos del montaje de "todas las pantallas abren".
//
// Son copias de los dobles privados de otras pruebas (P15: no se tocan los
// archivos originales):
//   - `_FakeScheduler`: test/features/auth/presentation/
//     notification_settings_screen_test.dart (SPEC-314).
//   - `_FakeHealthSyncService` y `_FakeHealthImportService`:
//     test/features/health_sync/application/health_auto_sync_controller_test.dart
//
// Ninguno toca el plugin de Salud, canales nativos ni avisos reales.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:elena_app/src/core/providers/notification_provider.dart';
import 'package:elena_app/src/core/services/notification_policy.dart';
import 'package:elena_app/src/features/health_sync/application/health_import_service.dart';
import 'package:elena_app/src/features/health_sync/application/health_sync_service.dart';
import 'package:elena_app/src/features/health_sync/application/samsung_health_service.dart'
    as samsung_health;
import 'package:elena_app/src/features/health_sync/domain/health_permission_status.dart';
import 'package:elena_app/src/features/health_sync/domain/health_sync_result.dart';
import 'package:elena_app/src/features/progress/data/biometric_repository.dart';

/// Doble de [NotificationSchedulerNotifier]: guarda la política sin
/// reprogramar avisos reales. Implementa la interfaz (no extiende) para no
/// construir el notifier real, que escucha ayuno, glucosa y metas.
class FakeNotificationScheduler extends StateNotifier<void>
    implements NotificationSchedulerNotifier {
  FakeNotificationScheduler() : super(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<void> applyPolicy({
    required Set<NotificationKind> enabled,
    required int maxPerDay,
  }) async {
    await NotificationPolicy.save(enabled: enabled, maxPerDay: maxPerDay);
  }
}

/// Doble de Apple Salud: no toca el plugin. El permiso se fija al crearlo
/// (concedido en C, no pedido en V).
class FakeHealthSyncService implements HealthSyncService {
  FakeHealthSyncService({this.permission = const HealthPermissionDenied()});

  HealthPermissionStatus permission;

  @override
  bool get isPlatformSupported => true;

  @override
  Future<HealthPermissionStatus> checkPermissions() async => permission;

  @override
  Future<HealthPermissionStatus> requestAuthorization() async => permission;

  @override
  Future<void> openHealthConnectInstall() async {}

  @override
  Future<void> openHealthConnectSettings() async {}

  @override
  Future<HealthSyncResult> sync({
    Duration window = const Duration(days: 7),
    DateTime? now,
  }) async {
    final end = now ?? DateTime.now();
    return HealthSyncResult(
      windowStart: end.subtract(window),
      windowEnd: end,
      samplesByMetric: const {},
      errors: const {},
      completedAt: end,
    );
  }
}

class FakeHealthImportService implements HealthImportService {
  @override
  BiometricRepository get biometricRepository =>
      throw UnimplementedError('no usado en la prueba de pantallas');

  @override
  Future<HealthImportSummary> importResult(
    String userId,
    HealthSyncResult result,
  ) async =>
      const HealthImportSummary();

  @override
  Future<int> importSamsungSleep(
    String userId,
    List<samsung_health.SamsungSleepSession> sessions,
  ) async =>
      0;
}
