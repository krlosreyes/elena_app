// SPEC-324 — dominio y correo del texto legal.
//
// La caracterización de CA-6 compara contra una copia exacta de los textos
// en e6b7db0 (`fixtures/legal_text_e6b7db0.json`). Lo único que puede
// diferir son los fragmentos que la SPEC autoriza.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:elena_app/src/core/accessibility/min_size_text_scaler.dart';
import 'package:elena_app/src/core/theme/app_theme.dart';
import 'package:elena_app/src/features/auth/domain/legal_text.dart';
import 'package:elena_app/src/features/auth/presentation/privacy_policy_screen.dart';
import 'package:elena_app/src/features/auth/presentation/terms_of_service_screen.dart';

import '../../router/_support/app_harness.dart';

const _correo = 'metamorfosisvitaloficial@gmail.com';

typedef _Cambio = ({String de, String a});

/// Cambios autorizados por la SPEC sobre los textos de e6b7db0.
const _cambiosPrivacidad = <_Cambio>[
  (
    de: 'Metamorfosis Real (https://metamorfosisreal.com), ambos parte',
    a: 'Metamorfosis Real (https://metamorfosisvital.com.co/), ambos parte',
  ),
  (
    de: 'datos: contacto@metamorfosisreal.com.',
    a: 'datos: $_correo.',
  ),
  // P3: versión 4 y fecha de diciembre.
  (
    de: 'Versión actual: 3. Última actualización: noviembre 2026 (se '
        'agregaron la sección "Datos de la app Salud", el ingreso con '
        'Apple y Google, las estadísticas de uso y la nueva ruta para '
        'eliminar la cuenta).',
    a: 'Versión actual: 4. Última actualización: diciembre 2026 (se '
        'actualizaron el sitio web y el correo de contacto).',
  ),
];

const _cambiosTerminos = <_Cambio>[
  (
    de: 'escríbenos inmediatamente a contacto@metamorfosisreal.com.',
    a: 'escríbenos inmediatamente a $_correo.',
  ),
  // P3: versión 2 y fecha de diciembre.
  (
    de: 'Versión actual: 1. Última actualización: mayo 2026.',
    a: 'Versión actual: 2. Última actualización: diciembre 2026 (se '
        'actualizaron el sitio web y el correo de contacto).',
  ),
];

List<Map<String, String>> _fixture(String clave) {
  final json = jsonDecode(
    File('test/features/auth/fixtures/legal_text_e6b7db0.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  return [
    for (final s in json[clave] as List<dynamic>)
      <String, String>{
        'title': (s as Map<String, dynamic>)['title'] as String,
        'body': s['body'] as String,
      },
  ];
}

/// Aplica [cambios] al texto de e6b7db0 y exige que cada uno ocurra una vez.
List<Map<String, String>> _esperado(
  List<Map<String, String>> base,
  List<_Cambio> cambios,
) {
  final resultado = [for (final s in base) Map<String, String>.of(s)];
  for (final c in cambios) {
    var aplicados = 0;
    for (final s in resultado) {
      final cuerpo = s['body']!;
      final n = c.de.allMatches(cuerpo).length;
      if (n > 0) {
        aplicados += n;
        s['body'] = cuerpo.replaceAll(c.de, c.a);
      }
    }
    expect(aplicados, 1, reason: 'El fragmento "${c.de}" debe estar una vez');
  }
  return resultado;
}

LegalSection _seccion(List<LegalSection> l, String titulo) =>
    l.singleWhere((s) => s.title == titulo);

void main() {
  group('SPEC-324 CA-2 a CA-5 — dominio y correo', () {
    test('CA-2: sitio en "Para qué usamos tus datos"', () {
      final s = _seccion(kPrivacyPolicySections, 'Para qué usamos tus datos');
      expect(
        s.body,
        contains('Metamorfosis Real (https://metamorfosisvital.com.co/), '
            'ambos parte del mismo ecosistema de salud metabólica.'),
      );
    });

    test('CA-3: correo al final de "Tus derechos"', () {
      final s = _seccion(kPrivacyPolicySections, 'Tus derechos');
      expect(s.body.endsWith('datos: $_correo.'), isTrue);
    });

    test('CA-4: correo al final de "Tu cuenta"', () {
      final s = _seccion(kTermsOfServiceSections, 'Tu cuenta');
      expect(
        s.body.endsWith('escríbenos inmediatamente a $_correo.'),
        isTrue,
      );
    });

    test('CA-5: ningún correo viejo en privacidad ni términos', () {
      for (final s in [...kPrivacyPolicySections, ...kTermsOfServiceSections]) {
        for (final texto in [s.title, s.body]) {
          expect(texto, isNot(contains('contacto@')));
          expect(texto.toLowerCase(), isNot(contains('@metamorfosisreal')));
        }
      }
    });
  });

  group('SPEC-324 CA-6 — el resto del texto no cambia', () {
    void comparar(
      List<LegalSection> actual,
      List<Map<String, String>> esperado,
    ) {
      expect(actual.length, esperado.length);
      for (var i = 0; i < esperado.length; i++) {
        expect(actual[i].title, esperado[i]['title'], reason: 'título $i');
        expect(actual[i].body, esperado[i]['body'],
            reason: 'cuerpo de "${esperado[i]['title']}"');
      }
    }

    test('política de privacidad', () {
      comparar(
        kPrivacyPolicySections,
        _esperado(_fixture('privacy'), _cambiosPrivacidad),
      );
    });

    test('términos de uso', () {
      comparar(
        kTermsOfServiceSections,
        _esperado(_fixture('terms'), _cambiosTerminos),
      );
    });

    test('P3: versiones 4 y 2', () {
      expect(kPrivacyPolicyVersion, 4);
      expect(kTermsOfServiceVersion, 2);
    });
  });

  group('SPEC-324 CA-1 — sin el dominio viejo en lib/', () {
    test('ningún .dart de lib/ contiene "metamorfosisreal.com"', () {
      final hallazgos = <String>[];
      for (final f in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        final lineas = f.readAsLinesSync();
        for (var i = 0; i < lineas.length; i++) {
          if (lineas[i].toLowerCase().contains('metamorfosisreal.com')) {
            hallazgos.add('${f.path}:${i + 1}');
          }
        }
      }
      expect(hallazgos, isEmpty,
          reason: 'Dominio aparcado en: ${hallazgos.join(', ')}');
    });

    test('el canal técnico de Samsung Health no cambia', () {
      final f = File(
        'lib/src/features/health_sync/application/samsung_health_service.dart',
      ).readAsStringSync();
      expect(f, contains('com.metamorfosisreal.elena/samsung_health'));
    });
  });

  group('SPEC-324 CA-8 — copia web', () {
    final html = File('public/privacy.html').readAsStringSync();

    test('sin el dominio viejo', () {
      expect(html.toLowerCase(), isNot(contains('metamorfosisreal.com')));
    });

    test('enlace del sitio y mailto nuevos', () {
      expect(
        html,
        contains('<a href="https://metamorfosisvital.com.co/">'
            'https://metamorfosisvital.com.co/</a>'),
      );
      expect(html, contains('<a href="mailto:$_correo">$_correo</a>'));
    });
  });

  group('SPEC-324 CA-7 — pantallas legales con texto grande', () {
    setUpAll(prepararEntornoDePrueba);

    final rutas = <String, Widget>{
      '/legal/privacy': const PrivacyPolicyScreen(),
      '/legal/terms': const TermsOfServiceScreen(),
    };

    for (final entrada in rutas.entries) {
      for (final ancho in <double>[320, 390]) {
        for (final escala in <double>[2.0, 3.12]) {
          testWidgets('${entrada.key} a $ancho pt, escala $escala',
              (tester) async {
            FuentesLocales.instalar();
            tester.view.physicalSize = Size(ancho, 60000);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);

            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.dark,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: MinSizeTextScaler(TextScaler.linear(escala)),
                  ),
                  child: child!,
                ),
                home: entrada.value,
              ),
            );
            await tester.pump();

            expect(tester.takeException(), isNull);
            // El correo aparece completo en el texto (puede partirse en
            // líneas al pintarse, pero no se corta).
            final cuerpos = tester
                .widgetList<Text>(find.byType(Text))
                .map((t) => t.data ?? '')
                .where((t) => t.contains(_correo))
                .toList();
            expect(cuerpos, isNotEmpty);
            for (final t in cuerpos) {
              expect(t, contains('$_correo.'));
            }
          });
        }
      }
    }
  });
}
