// SPEC-330 — caracterización del arranque (`_bootstrap` de lib/main.dart).
//
// `_bootstrap` es privado y llama a plugins reales, así que se fija su ORDEN
// leyendo el código fuente (como `notification_copy_spec323_test.dart`). Se
// escribió y pasó en verde ANTES de tocar `main.dart`; debe seguir en verde
// después (CA-7: sin la bandera, mismas llamadas en el mismo orden).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el arranque sigue este orden', () {
    final codigo = File('lib/main.dart').readAsStringSync();
    final inicio = codigo.indexOf('Future<void> _bootstrap() async {');
    expect(inicio, greaterThanOrEqualTo(0));
    final cuerpo = codigo.substring(inicio);

    // Marcas del orden de hoy: inicializar → persistencia → Crashlytics /
    // Analytics / App Check → preferencias y avisos → cobro → runApp.
    const marcas = <String>[
      'WidgetsFlutterBinding.ensureInitialized()',
      "initializeDateFormatting('es', null)",
      'Firebase.initializeApp(',
      'persistenceEnabled: true',
      'CrashlyticsService.init()',
      'AnalyticsService.init()',
      '_activateAppCheck(),',
      'SharedPreferences.getInstance()',
      'NotificationService.init()',
      'NotificationService.requestPermissions()',
      'await _initBilling(',
      'runApp(',
    ];
    var anterior = -1;
    for (final m in marcas) {
      final i = cuerpo.indexOf(m);
      expect(i, greaterThan(anterior),
          reason: '"$m" ya no aparece después de la marca anterior');
      anterior = i;
    }
  });

  test('sin bandera el proyecto sigue siendo el de las opciones de la app', () {
    final codigo = File('lib/main.dart').readAsStringSync();
    expect(codigo, contains('DefaultFirebaseOptions.currentPlatform'));
  });

  test(
      'en modo local no se pasan las opciones reales a initializeApp '
      '(R4: chocan con el plist de demostración del .app)', () {
    final codigo = File('lib/main.dart').readAsStringSync();
    expect(codigo, isNot(contains('copyWith(projectId')));
    expect(codigo, contains(': Firebase.initializeApp(),'));
  });
}
