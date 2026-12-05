// SPEC-330 (B6) — `release_ios.sh` no puede dejar de comprobar el .ipa.
//
// La comprobación `comprobar_ipa_sin_modo_prueba.sh` solo protege si el
// script de publicación la llama de verdad: después de construir el .ipa y
// antes de commitear el bump o subir nada. Esta prueba lee el script (sin
// comentarios) y fija ese orden. Si alguien quita la llamada, la mueve antes
// del build o la deja después del commit, falla.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _release = 'scripts/release_ios.sh';
const _comprobacion = 'comprobar_ipa_sin_modo_prueba.sh';

/// Líneas de código del script: sin comentarios completos ni líneas vacías.
List<String> _codigo() => File(_release)
    .readAsLinesSync()
    .map((l) => l.trim())
    .where((l) => l.isNotEmpty && !l.startsWith('#'))
    .toList();

int _linea(List<String> lineas, Pattern patron, {int desde = 0}) {
  for (var i = desde; i < lineas.length; i++) {
    if (lineas[i].contains(patron)) return i;
  }
  return -1;
}

void main() {
  test('release_ios.sh y la comprobación existen y son ejecutables', () {
    for (final ruta in [_release, 'scripts/$_comprobacion']) {
      expect(File(ruta).existsSync(), isTrue, reason: ruta);
      final modo = File(ruta).statSync().mode;
      expect(modo & 0x40, isNot(0), reason: '$ruta sin permiso de ejecución');
    }
  });

  test('la comprobación va después del build y antes del commit del bump', () {
    final lineas = _codigo();
    final build = _linea(lineas, 'flutter build ipa');
    final comprueba = _linea(lineas, _comprobacion);
    final commit = _linea(lineas, 'git commit');
    final push = _linea(lineas, 'git push');

    expect(build, isNonNegative, reason: 'falta "flutter build ipa"');
    expect(comprueba, isNonNegative,
        reason: 'release_ios.sh ya no llama a $_comprobacion');
    expect(commit, isNonNegative, reason: 'falta el commit del bump');
    expect(push, isNonNegative, reason: 'falta el push');

    expect(comprueba, greaterThan(build),
        reason: 'la comprobación corre antes de construir el .ipa');
    expect(comprueba, lessThan(commit),
        reason: 'la comprobación corre después del commit del bump');
    expect(comprueba, lessThan(push),
        reason: 'la comprobación corre después de subir');
  });

  test('si la comprobación falla, el script aborta y no commitea', () {
    final lineas = _codigo();
    final comprueba = _linea(lineas, _comprobacion);
    expect(comprueba, isNonNegative);

    // `if ! ./scripts/comprobar_…sh "$IPA"; then … exit 1`, o su equivalente
    // `|| exit 1`. Una llamada sin control (solo `set -e` no basta si se
    // envuelve en `|| true`) deja pasar el .ipa con modo de prueba.
    final llamada = lineas[comprueba];
    expect(llamada.contains('|| true'), isFalse,
        reason: 'la comprobación no puede ignorar su resultado');

    final controlada = llamada.startsWith('if ! ') || llamada.contains('||');
    if (controlada) {
      final siguientes = lineas.sublist(comprueba + 1, comprueba + 5);
      final aborta = llamada.contains('exit') ||
          siguientes.any((l) => l.startsWith('exit '));
      expect(aborta, isTrue, reason: 'la rama de fallo no sale con "exit"');
    }
  });

  test('la comprobación recibe el .ipa recién construido', () {
    final lineas = _codigo();
    final llamada = lineas[_linea(lineas, _comprobacion)];
    expect(llamada, contains(r'"$IPA"'));
  });
}
