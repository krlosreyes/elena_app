// SPEC-327 — caracterización de la regla del selector "Diagnósticos".
//
// Fija lo que hace HOY `pathologiesTrasDiagnostico` (extraída sin cambiar
// resultado de `onChanged` en onboarding_screen.dart). El grupo marcado
// como "con marcas del paso 0" documenta el defecto: "Ninguna" las borra.
// El commit del arreglo cambia solo esos casos.

import 'package:elena_app/src/features/auth/domain/health_disclaimer.dart';
import 'package:elena_app/src/features/streak/domain/fasting_eligibility.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _tocar(List<String> actual, String opcion,
        {bool marcada = true}) =>
    pathologiesTrasDiagnostico(
        actual: actual, opcion: opcion, marcada: marcada);

void main() {
  group('Diagnósticos — caracterización (sin marcas del paso 0)', () {
    test('marcar una opción quita "Ninguna" (CA-11)', () {
      expect(_tocar([kSinPatologias], 'Hipertensión'), ['Hipertensión']);
    });

    test('marcar otra suma a las existentes', () {
      expect(_tocar(['Hipertensión'], 'SOP'), ['Hipertensión', 'SOP']);
    });

    test('quedarse sin opciones deja ["Ninguna"] (CA-7, CA-8)', () {
      expect(_tocar(['Hipertensión'], 'Hipertensión', marcada: false),
          [kSinPatologias]);
    });

    test('"Ninguna" con opciones propias deja ["Ninguna"] (CA-7)', () {
      expect(_tocar(['Hipertensión', 'SOP'], kSinPatologias), [kSinPatologias]);
    });

    test('no modifica la lista recibida', () {
      final actual = ['Hipertensión'];
      _tocar(actual, 'SOP');
      expect(actual, ['Hipertensión']);
    });
  });

  group('Diagnósticos — caracterización (con marcas del paso 0)', () {
    test('desmarcar a propósito una condición del paso 0 la quita (P2)', () {
      final r = _tocar([
        FastingPathologyFlags.diabetesMedicada,
        'Hipertensión'
      ], FastingPathologyFlags.diabetesMedicada, marcada: false);
      expect(r, ['Hipertensión']);
    });

    test('quedarse sin opciones propias conserva la marca oculta (CA-8)', () {
      final r = _tocar([
        DisclaimerOnlyFlags.insuficienciaRenal,
        'Hipertensión'
      ], 'Hipertensión', marcada: false);
      expect(r, [DisclaimerOnlyFlags.insuficienciaRenal]);
    });

    test('HOY: "Ninguna" borra las marcas del paso 0 (defecto de SPEC-327)',
        () {
      expect(_tocar([FastingPathologyFlags.diabetesMedicada], kSinPatologias),
          [kSinPatologias]);
    });
  });
}
