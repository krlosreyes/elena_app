// SPEC-327 — caracterización de la regla del selector "Diagnósticos".
//
// Fija lo que hace HOY `pathologiesTrasDiagnostico` (extraída sin cambiar
// resultado de `onChanged` en onboarding_screen.dart). El grupo marcado
// como "con marcas del paso 0" documenta el defecto: "Ninguna" las borra.
// El commit del arreglo cambia solo esos casos.

import 'package:elena_app/src/features/auth/domain/health_disclaimer.dart';
import 'package:elena_app/src/features/streak/domain/fasting_eligibility.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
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
  });

  group('Diagnósticos — "Ninguna" conserva el paso 0 (SPEC-327)', () {
    const diab = FastingPathologyFlags.diabetesMedicada;
    const emb = FastingPathologyFlags.embarazoLactancia;
    const tca = FastingPathologyFlags.trastornoAlimentario;
    const sup = FastingPathologyFlags.supervisionMedicaActiva;
    const renal = DisclaimerOnlyFlags.insuficienciaRenal;
    const sarc = DisclaimerOnlyFlags.sarcopeniaSevera;

    FastingEligibility evaluar(List<String> p) => FastingEligibility.assess(
          UserModel(
            age: 45,
            gender: 'F',
            weight: 65,
            height: 164,
            pathologies: p,
            profile: CircadianProfile(
              wakeUpTime: DateTime(2026, 1, 1, 7),
              sleepTime: DateTime(2026, 1, 1, 23),
            ),
          ),
        );

    test('CA-1: diabetes medicada + "Ninguna" se conserva, tope 14:10', () {
      final r = _tocar([diab], kSinPatologias);
      expect(r, [diab]);
      expect(evaluar(r).maxProtocol, '14:10');
    });

    test('CA-2: embarazo + "Ninguna" se conserva y bloquea', () {
      final r = _tocar([emb], kSinPatologias);
      expect(r, [emb]);
      expect(evaluar(r).blocked, isTrue);
      expect(evaluar(r).maxProtocol, 'Ninguno');
    });

    test('CA-3: trastorno alimentario + "Ninguna" se conserva y bloquea', () {
      final r = _tocar([tca], kSinPatologias);
      expect(r, [tca]);
      expect(evaluar(r).blocked, isTrue);
    });

    test('CA-4: la supervisión se quita (14:10) y al remarcarla vuelve 16:8',
        () {
      expect(evaluar([diab, sup]).maxProtocol, '16:8');
      final r = _tocar([diab, sup], kSinPatologias);
      expect(r, [diab]);
      expect(evaluar(r).maxProtocol, '14:10');
      expect(evaluar(_tocar(r, sup)).maxProtocol, '16:8');
    });

    test('CA-5: renal o sarcopenia + Hipertensión + "Ninguna" queda la marca',
        () {
      expect(_tocar([renal, 'Hipertensión'], kSinPatologias), [renal]);
      expect(_tocar([sarc, 'Hipertensión'], kSinPatologias), [sarc]);
    });

    test('CA-6: varias marcas del paso 0 y de Diagnósticos, mismo orden', () {
      final r = _tocar(
          [emb, 'Hipertensión', renal, 'SOP', diab, sup], kSinPatologias);
      expect(r, [emb, renal, diab]);
    });

    test('CA-7: sin paso 0, "Ninguna" deja ["Ninguna"] y 22:2', () {
      final r = _tocar(['Hipertensión'], kSinPatologias);
      expect(r, [kSinPatologias]);
      expect(evaluar(r).maxProtocol, '22:2');
    });

    test('CA-8: la última propia se desmarca y queda la marca, sin Ninguna',
        () {
      final r = _tocar([diab, 'Hipertensión'], 'Hipertensión', marcada: false);
      expect(r, [diab]);
      expect(evaluar(r).maxProtocol, '14:10');
      expect(_tocar([renal, 'Hipertensión'], 'Hipertensión', marcada: false),
          [renal]);
      expect(_tocar([sarc, 'Hipertensión'], 'Hipertensión', marcada: false),
          [sarc]);
    });

    test('CA-11: marcar una opción quita "Ninguna"', () {
      expect(_tocar([kSinPatologias], 'SOP'), isNot(contains(kSinPatologias)));
    });

    test('CA-12: diabetes medicada marcada solo en Diagnósticos se conserva',
        () {
      final r = _tocar(['Hipertensión', diab], kSinPatologias);
      expect(r, [diab]);
      expect(evaluar(r).maxProtocol, '14:10');
    });

    test('nunca se guardan juntas "Ninguna" y una marca del paso 0', () {
      for (final m in [diab, emb, tca, renal, sarc]) {
        expect(_tocar([m, 'SOP'], kSinPatologias), isNot(contains('Ninguna')));
      }
    });
  });

  group('Texto bajo "Ninguna" (P1, ciencia-coherencia)', () {
    test('sin marcas del paso 0 no hay texto (CA-10)', () {
      expect(textoNingunaConservaPaso0([kSinPatologias]), isNull);
      expect(textoNingunaConservaPaso0(['Hipertensión']), isNull);
    });

    test('con marca que afecta al ayuno, variante con "limitando"', () {
      for (final m in [
        FastingPathologyFlags.embarazoLactancia,
        FastingPathologyFlags.trastornoAlimentario,
        FastingPathologyFlags.diabetesMedicada,
      ]) {
        expect(textoNingunaConservaPaso0([m]), kNingunaConservaPaso0ConAyuno);
      }
      expect(
          kNingunaConservaPaso0ConAyuno,
          'Esto no quita lo que marcaste en «Antes de comenzar». '
          'Eso sigue limitando tu ayuno.');
    });

    test('solo renal o sarcopenia, variante corta', () {
      expect(textoNingunaConservaPaso0([DisclaimerOnlyFlags.sarcopeniaSevera]),
          kNingunaConservaPaso0);
      expect(
          textoNingunaConservaPaso0([
            DisclaimerOnlyFlags.insuficienciaRenal,
            DisclaimerOnlyFlags.sarcopeniaSevera
          ]),
          'Esto no quita lo que marcaste en «Antes de comenzar».');
    });

    test('renal + embarazo usa la variante con ayuno', () {
      expect(
          textoNingunaConservaPaso0([
            DisclaimerOnlyFlags.insuficienciaRenal,
            FastingPathologyFlags.embarazoLactancia
          ]),
          kNingunaConservaPaso0ConAyuno);
    });
  });
}
