// SPEC-330 — decisión del modo emulador y conexión local (CA-1 a CA-7, CA-11).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:elena_app/src/core/config/modo_emulador.dart';

import '../../_support/codigo_fuente.dart';

/// Registra el orden de las llamadas del arranque.
class _Registro {
  final llamadas = <String>[];
  String projectId = 'elena-app-2026-v1';
  String? projectIdQueDevuelve;

  Future<bool> conectar({required bool posible, required bool simulador}) =>
      conectarFirebase(
        modoPosible: posible,
        esSimulador: simulador,
        inicializar: (id) async {
          llamadas.add('inicializar:${id ?? 'defecto'}');
          if (id != null) projectId = projectIdQueDevuelve ?? id;
        },
        projectIdActual: () => projectId,
        fijarPersistencia: () => llamadas.add('persistencia'),
        usarAuthEmulador: (h, p) async => llamadas.add('auth:$h:$p'),
        usarFirestoreEmulador: (h, p) => llamadas.add('firestore:$h:$p'),
      );
}

void main() {
  group('CA-1 — decisión del modo', () {
    test('solo Debug + bandera true + simulador lo activan (8 combinaciones)',
        () {
      for (final debug in [false, true]) {
        for (final bandera in ['', 'true']) {
          for (final sim in [false, true]) {
            final activo = decidirModoEmulador(
                esDebug: debug, bandera: bandera, esSimulador: sim);
            expect(activo, debug && bandera == 'true' && sim,
                reason: 'debug=$debug bandera="$bandera" simulador=$sim');
          }
        }
      }
    });

    test('cualquier valor de la bandera distinto de "true" lo deja inactivo',
        () {
      for (final raro in ['1', 'TRUE', 'True', 'si', 'yes', ' true', 'false']) {
        expect(
          decidirModoEmulador(esDebug: true, bandera: raro, esSimulador: true),
          isFalse,
          reason: raro,
        );
      }
    });

    test('en las pruebas (sin --dart-define) el modo no es posible', () {
      expect(kModoEmuladorPosible, isFalse);
      expect(modoEmuladorActivo, isFalse);
    });
  });

  group('Detección del simulador (CA-3)', () {
    test('simulador: variable SIMULATOR_* o ruta de CoreSimulator', () {
      expect(
        pareceSimuladorIos(
            entorno: {'SIMULATOR_DEVICE_NAME': 'iPhone 17 Pro'},
            ejecutable: '/private/var/Runner.app/Runner'),
        isTrue,
      );
      expect(
        pareceSimuladorIos(
            entorno: const {},
            ejecutable:
                '/Users/x/Library/Developer/CoreSimulator/Devices/ABC/data/Containers/Bundle/Application/1/Runner.app/Runner'),
        isTrue,
      );
    });

    test('iPhone físico: ninguna de las dos', () {
      expect(
        pareceSimuladorIos(
            entorno: {'HOME': '/var/mobile', 'TMPDIR': '/var/tmp'},
            ejecutable:
                '/private/var/containers/Bundle/Application/1/Runner.app/Runner'),
        isFalse,
      );
    });
  });

  group('CA-4 / CA-5 / CA-7 — conexión', () {
    test('modo local: demo-elena, persistencia y emuladores antes de seguir',
        () async {
      final r = _Registro();
      final activo = await r.conectar(posible: true, simulador: true);
      expect(activo, isTrue);
      expect(r.llamadas, [
        'inicializar:demo-elena',
        'persistencia',
        'firestore:localhost:8080',
        'auth:localhost:9099',
      ]);
    });

    test('sin modo: igual que hoy, sin tocar emuladores ni projectId',
        () async {
      final r = _Registro();
      final activo = await r.conectar(posible: false, simulador: true);
      expect(activo, isFalse);
      expect(r.llamadas, ['inicializar:defecto', 'persistencia']);
      expect(r.projectId, 'elena-app-2026-v1');
    });

    test('CA-3: iPhone físico con la bandera: error y sin initializeApp',
        () async {
      final r = _Registro();
      await expectLater(
        r.conectar(posible: true, simulador: false),
        throwsA(isA<ModoPruebaNoDisponible>()),
      );
      expect(r.llamadas, isEmpty);
      expect(
        const ModoPruebaNoDisponible().toString(),
        'El modo de prueba solo funciona en el simulador. '
        'Quita USE_EMULATORS para usar este iPhone.',
      );
    });

    test('CA-5 / R4: si la plataforma ignora demo-elena, se detiene', () async {
      final r = _Registro()..projectIdQueDevuelve = 'elena-app-2026-v1';
      await expectLater(
        r.conectar(posible: true, simulador: true),
        throwsA(isA<ProjectIdEmuladorIgnorado>()),
      );
      expect(r.llamadas, ['inicializar:demo-elena']);
    });
  });

  group('R3 — cambio de modo en el mismo simulador', () {
    test('cierra sesión solo si el modo cambió', () {
      expect(cambioElModoDeFirebase(ultimo: null, activo: false), isFalse);
      expect(cambioElModoDeFirebase(ultimo: null, activo: true), isTrue);
      expect(
          cambioElModoDeFirebase(ultimo: 'produccion', activo: true), isTrue);
      expect(cambioElModoDeFirebase(ultimo: 'emulador', activo: false), isTrue);
      expect(cambioElModoDeFirebase(ultimo: 'emulador', activo: true), isFalse);
      expect(
          cambioElModoDeFirebase(ultimo: 'produccion', activo: false), isFalse);
    });
  });

  group('Barrido de código (CA-2, CA-4, CA-11)', () {
    final archivosLib = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

    test('useAuthEmulator y useFirestoreEmulator, en un solo archivo de lib/',
        () {
      final usos = <String>{};
      for (final f in archivosLib) {
        final c = sinComentarios(f.readAsStringSync());
        if (c.contains('useAuthEmulator') ||
            c.contains('useFirestoreEmulator')) {
          usos.add(f.path);
        }
      }
      // main.dart pasa los métodos como argumentos; los define y los
      // documenta `modo_emulador.dart`. Nadie más puede apuntar a emuladores.
      expect(usos, {'lib/main.dart'});
    });

    test('la constante del modo depende de kDebugMode', () {
      final c =
          File('lib/src/core/config/modo_emulador.dart').readAsStringSync();
      expect(
        c,
        contains('const bool kModoEmuladorPosible = kDebugMode && '
            "kBanderaEmuladores == 'true';"),
      );
    });

    test('main.dart solo conecta emuladores a través de conectarFirebase', () {
      final main = sinComentarios(File('lib/main.dart').readAsStringSync());
      expect(main, contains('await conectarFirebase('));
      // CA-11: el cobro simulado en modo local sale antes de mirar claves.
      final billing = main.substring(main.indexOf('_initBilling(bool'));
      expect(billing.indexOf('if (modoEmulador)'),
          lessThan(billing.indexOf("String.fromEnvironment('RC_IOS_KEY')")));
      expect(billing.substring(0, billing.indexOf("RC_IOS_KEY")),
          contains('FakeBillingService()'));
    });
  });
}
