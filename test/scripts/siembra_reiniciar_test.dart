// SPEC-330 (B7) — si la siembra de cuentas de prueba falla a medias, el
// mensaje de error sugiere volver a correr con `--reiniciar`.
//
// Una cuenta creada sin su perfil cuenta como "ya existe" en la corrida
// siguiente y no se completa sola; la salida es borrar los datos locales.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('emuladores.sh: el mensaje de siembra fallida sugiere --reiniciar', () {
    final lineas = File('scripts/emuladores.sh').readAsLinesSync();
    final falla = lineas.firstWhere((l) => l.contains('la siembra falló'),
        orElse: () => '');
    expect(falla, isNotEmpty, reason: 'no hay mensaje de siembra fallida');
    expect(falla, contains('./scripts/emuladores.sh --reiniciar'));
    expect(falla, isNot(contains('no se dejó nada a medias')),
        reason: 'la afirmación es falsa: una cuenta puede quedar creada');
  });

  test('sembrar.mjs: el aviso conserva la causa y sugiere --reiniciar',
      () async {
    final r = await Process.run('node', [
      '--input-type=module',
      '-e',
      "import { mensajeSiembraIncompleta as m } from "
          "'./scripts/emuladores/sembrar.mjs'; "
          "process.stdout.write(m('PATCH x → 500'));",
    ]);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    final salida = '${r.stdout}';
    expect(salida, startsWith('PATCH x → 500'));
    expect(salida, contains('a medias'));
    expect(salida, contains('./scripts/emuladores.sh --reiniciar'));
  });

  test('sembrar.mjs: el fallo durante la siembra pasa por ese aviso', () {
    final codigo = File('scripts/emuladores/sembrar.mjs')
        .readAsLinesSync()
        .where((l) => !l.trim().startsWith('//') && !l.trim().startsWith('*'))
        .join('\n');
    final bloque = RegExp(r'try \{\s*for \(const n of CUENTAS\)[^}]*\}\s*catch'
            r' \(e\) \{\s*throw new Error\(mensajeSiembraIncompleta\(e\.message\)\)')
        .hasMatch(codigo);
    expect(bloque, isTrue,
        reason: 'el bucle de siembra no envuelve el error con el aviso');
  });

  test('la autoprueba de node sigue en verde', () async {
    final r =
        await Process.run('node', ['scripts/emuladores/sembrar.selftest.mjs']);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
  });
}
