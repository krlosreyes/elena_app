// SPEC-330 (R4) — el plist de demostración de Firebase solo llega al .app en
// Debug, en el simulador y con USE_EMULATORS=true.
//
// Corre `ios/Emuladores/sustituir_plist_demo.sh` con las variables que Xcode
// le da, sobre carpetas temporales, y mira qué plist queda en el "app".

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _carpeta = 'ios/Emuladores';
const _reales = 'ios/Runner/GoogleService-Info.plist';

String _b64(String s) => base64.encode(utf8.encode(s));

String _defines(List<String> pares) => pares.map(_b64).join(',');

/// Valor de una llave `<string>` de un plist de texto.
String? _valor(String plist, String llave) =>
    RegExp('<key>$llave</key>\\s*<string>([^<]*)</string>')
        .firstMatch(plist)
        ?.group(1);

void main() {
  late Directory tmp;
  late Directory srcroot;
  late Directory app;
  late String real;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('plist_demo_');
    srcroot = Directory('${tmp.path}/ios')..createSync();
    Directory('${srcroot.path}/Emuladores').createSync();
    Directory('${srcroot.path}/Runner').createSync();
    app = Directory('${tmp.path}/build/ElenaApp.app')
      ..createSync(recursive: true);
    for (final f in [
      'GoogleService-Info-demo.plist',
      'sustituir_plist_demo.sh',
    ]) {
      File('$_carpeta/$f').copySync('${srcroot.path}/Emuladores/$f');
    }
    real = File(_reales).readAsStringSync();
    File('${srcroot.path}/Runner/GoogleService-Info.plist')
        .writeAsStringSync(real);
    File('${app.path}/GoogleService-Info.plist').writeAsStringSync(real);
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  Future<String> correr({
    String configuracion = 'Debug',
    String sdk = 'iphonesimulator26.0',
    List<String> defines = const [],
  }) async {
    final r = await Process.run(
      '/bin/sh',
      ['${srcroot.path}/Emuladores/sustituir_plist_demo.sh'],
      environment: {
        'CONFIGURATION': configuracion,
        'SDK_NAME': sdk,
        'DART_DEFINES': _defines(defines),
        'SRCROOT': srcroot.path,
        'TARGET_BUILD_DIR': '${tmp.path}/build',
        'WRAPPER_NAME': 'ElenaApp.app',
      },
    );
    expect(r.exitCode, 0, reason: '${r.stderr}');
    return File('${app.path}/GoogleService-Info.plist').readAsStringSync();
  }

  group('tres condiciones', () {
    test('Debug + simulador + USE_EMULATORS=true: plist de demostración',
        () async {
      final plist = await correr(defines: [
        'FLUTTER_VERSION=3.41.5',
        'USE_EMULATORS=true',
        'APP_VERSION=1.0.1',
      ]);
      expect(_valor(plist, 'PROJECT_ID'), 'demo-elena');
    });

    test('sin la bandera el plist del .app queda igual', () async {
      expect(await correr(defines: ['FLUTTER_VERSION=3.41.5']), real);
      expect(await correr(), real);
    });

    test('bandera con otro valor no cuenta', () async {
      for (final v in ['TRUE', '1', 'si', 'false', '']) {
        expect(await correr(defines: ['USE_EMULATORS=$v']), real, reason: v);
      }
      // Un define que solo CONTIENE el texto tampoco.
      expect(await correr(defines: ['OTRO_USE_EMULATORS=true']), real);
    });

    test('SDK de iPhone físico: queda igual', () async {
      expect(
        await correr(sdk: 'iphoneos26.0', defines: ['USE_EMULATORS=true']),
        real,
      );
    });

    test('Release y Profile con la bandera: queda igual', () async {
      for (final c in ['Release', 'Profile']) {
        expect(
          await correr(configuracion: c, defines: ['USE_EMULATORS=true']),
          real,
          reason: c,
        );
      }
    });

    test('Release no toca nada ni siquiera un plist de demostración ajeno',
        () async {
      final demo =
          File('${srcroot.path}/Emuladores/GoogleService-Info-demo.plist')
              .readAsStringSync();
      File('${app.path}/GoogleService-Info.plist').writeAsStringSync(demo);
      expect(await correr(configuracion: 'Release'), demo);
    });
  });

  group('el plist de demostración es ficticio', () {
    late String demo;
    setUp(() => demo =
        File('$_carpeta/GoogleService-Info-demo.plist').readAsStringSync());

    test('projectId demo-elena', () {
      expect(_valor(demo, 'PROJECT_ID'), 'demo-elena');
    });

    test('ningún valor del plist real aparece en el de demostración', () {
      for (final k in [
        'API_KEY',
        'GCM_SENDER_ID',
        'GOOGLE_APP_ID',
        'CLIENT_ID',
        'REVERSED_CLIENT_ID',
        'ANDROID_CLIENT_ID',
        'STORAGE_BUCKET',
        'PROJECT_ID',
      ]) {
        final v = _valor(real, k);
        if (v == null || v.isEmpty) continue;
        expect(demo.contains(v), isFalse, reason: 'el valor real de $k');
      }
    });
  });

  test('el plist de demostración no es recurso del target y la fase existe',
      () {
    final proyecto =
        File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    expect(proyecto.contains('GoogleService-Info-demo'), isFalse);
    expect(proyecto.contains('sustituir_plist_demo.sh'), isTrue);
    expect(proyecto.contains('Plist del modo de prueba (SPEC-330)'), isTrue);
  });
}
