// SPEC-323 — el aviso de 16 h no habla de "limpieza profunda".
//
// ciencia-coherencia (30-nov-2026): no hay respaldo en humanos de que la
// autofagia ("limpieza profunda") empiece a una hora exacta, y menos a las
// 16 h. Estas pruebas leen el código fuente (como `no_voseo_test.dart` y
// `citation_coverage_test.dart`) porque `NotificationService` es estático y
// no tiene costura de prueba.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';
import 'package:elena_app/src/features/science/domain/scientific_source.dart';

const _schedulerPath = 'lib/src/core/services/notification_scheduler.dart';

/// Archivos cuyos literales de texto se muestran como aviso.
const _archivosDeAvisos = <String>[
  _schedulerPath,
  'lib/src/core/services/metabolic_day_reminders.dart',
  'lib/src/features/coaching/application/predictive_trigger_engine.dart',
];

/// Quita comentarios (`//`, `///` y `/* */`) respetando comillas, para que
/// un comentario histórico no haga fallar la prueba.
String _sinComentarios(String codigo) {
  final out = StringBuffer();
  String? comilla; // ' o "
  var i = 0;
  while (i < codigo.length) {
    final c = codigo[i];
    if (comilla != null) {
      out.write(c);
      if (c == r'\' && i + 1 < codigo.length) {
        out.write(codigo[i + 1]);
        i += 2;
        continue;
      }
      if (c == comilla) comilla = null;
      i++;
      continue;
    }
    if (c == "'" || c == '"') {
      comilla = c;
      out.write(c);
      i++;
    } else if (codigo.startsWith('//', i)) {
      while (i < codigo.length && codigo[i] != '\n') {
        i++;
      }
    } else if (codigo.startsWith('/*', i)) {
      final fin = codigo.indexOf('*/', i + 2);
      i = fin == -1 ? codigo.length : fin + 2;
    } else {
      out.write(c);
      i++;
    }
  }
  return out.toString();
}

/// Une los literales adyacentes ('a ' 'b') y devuelve solo texto plano,
/// en minúsculas, sin comillas: lo que la persona leería.
String _textoPlano(String codigoSinComentarios) {
  return codigoSinComentarios
      .replaceAll(RegExp(r'''(['"])\s+(['"])'''), '')
      .replaceAll(RegExp(r'''['"]'''), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .toLowerCase();
}

/// Título y cuerpo del `scheduleAt` con ese ID, tal como se escriben.
({String title, String body}) _textoDelHito(String codigo, String idName) {
  final m = RegExp(
    'id:\\s*NotificationIds\\.$idName,\\s*'
    r'title:\s*((?:\s*(?:'
    r"'(?:[^'\\]|\\.)*'"
    r'|"(?:[^"\\]|\\.)*"'
    r'))+)\s*,\s*'
    r'body:\s*((?:\s*(?:'
    r"'(?:[^'\\]|\\.)*'"
    r'|"(?:[^"\\]|\\.)*"'
    r'))+)\s*,',
  ).firstMatch(codigo);
  expect(m, isNotNull, reason: 'No se encontró el aviso $idName');
  String literal(String s) {
    final partes = RegExp(
      r"""'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)" """.trim(),
    ).allMatches(s);
    return partes.map((p) => p.group(1) ?? p.group(2)!).join();
  }

  return (title: literal(m!.group(1)!), body: literal(m.group(2)!));
}

void main() {
  final scheduler = File(_schedulerPath).readAsStringSync();
  final schedulerCodigo = _sinComentarios(scheduler);

  group('SPEC-323 CA-1 — texto del aviso de 16 h', () {
    test('título y cuerpo exactos, con el emoji U+23F3', () {
      final t = _textoDelHito(schedulerCodigo, 'fasting16h');
      expect(t.title, '⏳ 16 horas de ayuno');
      expect(
        t.body,
        'Llegaste a 16 horas. A esta altura tu cuerpo usa más grasa como '
        'energía. ¿Cómo te sientes? Si sientes mareo o temblor, termina el '
        'ayuno.',
      );
    });
  });

  group('SPEC-323 CA-2 — ningún aviso dice "limpieza profunda"', () {
    for (final ruta in _archivosDeAvisos) {
      test(ruta, () {
        final plano =
            _textoPlano(_sinComentarios(File(ruta).readAsStringSync()));
        expect(
          plano.contains('limpieza profunda'),
          isFalse,
          reason: '$ruta todavía contiene "limpieza profunda" en un texto',
        );
      });
    }
  });

  group('SPEC-323 CA-3 — hitos de menos de 24 h no adelantan fases', () {
    const hitos = <String, int>{
      'fasting12h': 12,
      'fasting16h': 16,
      'fasting18h': 18,
    };
    hitos.forEach((idName, horas) {
      test('el aviso de $horas h', () {
        final t = _textoDelHito(schedulerCodigo, idName);
        final texto = '${t.title} ${t.body}'.toLowerCase();
        expect(texto, isNot(contains('autofagia')));
        for (final fase in FastingPhase.values) {
          if (Duration(hours: horas) >= fase.startsAt) continue;
          for (final palabra in <String>{
            fase.milestoneName.toLowerCase(),
            fase.displayName.toLowerCase(),
          }) {
            if (palabra.isEmpty) continue;
            expect(
              texto.contains(palabra),
              isFalse,
              reason: 'El aviso de $horas h dice "$palabra", pero esa fase '
                  'empieza a las ${fase.startsAt.inHours} h.',
            );
          }
        }
      });
    });
  });

  group('SPEC-323 CA-4 — fuentes del aviso de 16 h', () {
    test('mattson2017 y cahill1966 están en el catálogo', () {
      expect(ScientificSources.all, contains(ScientificSources.mattson2017));
      expect(ScientificSources.all, contains(ScientificSources.cahill1966));
    });

    test('el comentario del hito de 16 h nombra las dos', () {
      expect(scheduler, contains('ScientificSources.mattson2017'));
      expect(scheduler, contains('ScientificSources.cahill1966'));
    });
  });

  group('SPEC-323 CA-5 — el aviso conserva su configuración', () {
    test('ID, sin repetición, accionable y payload de 16 h', () {
      final m = RegExp(
        r'id:\s*NotificationIds\.fasting16h,[^;]*?scheduledTime:\s*m16h,\s*'
        r'repeatsDaily:\s*false,\s*actionableMilestone:\s*true,\s*'
        r'payload:\s*NotificationRouter\.fastingMilestonePayload\(hours:\s*16\)',
      ).hasMatch(schedulerCodigo);
      expect(m, isTrue);
    });
  });
}
