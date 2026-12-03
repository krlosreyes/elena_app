// SPEC-330 (CA-14 y ampliación R4) — `comprobar_ipa_sin_modo_prueba.sh`
// falla si el .app o el .ipa trae rastros del modo de prueba: cadenas en el
// binario de Dart o el GoogleService-Info.plist de demostración.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _script = 'scripts/comprobar_ipa_sin_modo_prueba.sh';

void main() {
  late Directory tmp;
  late Directory app;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('comprobar_ipa_');
    app = Directory('${tmp.path}/Payload/ElenaApp.app/Frameworks/App.framework')
      ..createSync(recursive: true);
    File('${app.path}/App').writeAsStringSync('binario sin rastros\n');
    File('${tmp.path}/Payload/ElenaApp.app/GoogleService-Info.plist')
        .writeAsStringSync(
            File('ios/Runner/GoogleService-Info.plist').readAsStringSync());
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  String appPath() => '${tmp.path}/Payload/ElenaApp.app';

  Future<ProcessResult> correr(String objetivo) =>
      Process.run('/bin/bash', [_script, objetivo]);

  test('un .app de producción pasa', () async {
    final r = await correr(appPath());
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
  });

  test('un .app con el plist de demostración falla', () async {
    File('ios/Emuladores/GoogleService-Info-demo.plist')
        .copySync('${appPath()}/GoogleService-Info.plist');
    final r = await correr(appPath());
    expect(r.exitCode, 1);
    expect('${r.stderr}', contains('demo-elena'));
  });

  test('un .app con el plist de demostración en binario también falla',
      () async {
    final xml = '${tmp.path}/demo.plist';
    File('ios/Emuladores/GoogleService-Info-demo.plist').copySync(xml);
    final conv = await Process.run('plutil', [
      '-convert',
      'binary1',
      '-o',
      '${appPath()}/GoogleService-Info.plist',
      xml
    ]);
    expect(conv.exitCode, 0);
    final r = await correr(appPath());
    expect(r.exitCode, 1);
  });

  test('un binario con "Modo de prueba" sigue fallando', () async {
    File('${app.path}/App').writeAsStringSync('xx Modo de prueba xx\n');
    final r = await correr(appPath());
    expect(r.exitCode, 1);
  });

  test('un .ipa con el plist de demostración falla y uno limpio pasa',
      () async {
    final ipa = '${tmp.path}/limpio.ipa';
    var z = await Process.run('zip', ['-qr', ipa, 'Payload'],
        workingDirectory: tmp.path);
    expect(z.exitCode, 0);
    var r = await correr(ipa);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');

    File('ios/Emuladores/GoogleService-Info-demo.plist')
        .copySync('${appPath()}/GoogleService-Info.plist');
    final malo = '${tmp.path}/malo.ipa';
    z = await Process.run('zip', ['-qr', malo, 'Payload'],
        workingDirectory: tmp.path);
    expect(z.exitCode, 0);
    r = await correr(malo);
    expect(r.exitCode, 1);
  });

  test('sin plist en el .app: error de uso (2)', () async {
    File('${appPath()}/GoogleService-Info.plist').deleteSync();
    final r = await correr(appPath());
    expect(r.exitCode, 2);
  });
}
