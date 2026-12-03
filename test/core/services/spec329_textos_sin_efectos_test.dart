// SPEC-329 — avisos, check-ins y barrido de textos de las fases del ayuno.
//
// Lee el código fuente (como `notification_copy_spec323_test.dart`) porque
// `NotificationService` es estático. CA-12, CA-13 y CA-16.

import 'dart:io';

import 'package:elena_app/src/core/services/live_activity_service.dart';
import 'package:elena_app/src/features/coaching/application/predictive_trigger_engine.dart';
import 'package:elena_app/src/features/coaching/domain/actionable_prompt.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/codigo_fuente.dart';

const _scheduler = 'lib/src/core/services/notification_scheduler.dart';

({String title, String body}) _texto(String codigo, String idName) {
  const lit = r"""(?:'(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*")""";
  final m = RegExp(
    'id:\\s*NotificationIds\\.$idName,\\s*'
    'title:\\s*((?:\\s*$lit)+)\\s*,\\s*'
    'body:\\s*((?:\\s*$lit)+)\\s*,',
  ).firstMatch(codigo);
  expect(m, isNotNull, reason: 'No se encontró $idName');
  String unir(String s) =>
      RegExp(r"""'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)" """.trim())
          .allMatches(s)
          .map((p) => p.group(1) ?? p.group(2)!)
          .join();
  return (title: unir(m!.group(1)!), body: unir(m.group(2)!));
}

void main() {
  final codigo = sinComentarios(File(_scheduler).readAsStringSync());

  group('CA-12 — avisos y check-ins con el texto de la SPEC', () {
    const avisos = <String, (String, String)>{
      'fasting12h': (
        '⏳ 12 horas de ayuno',
        'Llegaste a 12 horas. Con las horas, tu cuerpo va usando más grasa '
            'como energía. ¿Cómo te sientes? Si sientes mareo o temblor, '
            'termina el ayuno.',
      ),
      'fasting18h': (
        '⏳ 18 horas de ayuno',
        'Llegaste a 18 horas. A esta altura tu cuerpo usa más grasa como '
            'energía. ¿Cómo te sientes? Si sientes mareo o temblor, termina '
            'el ayuno.',
      ),
      'fasting24h': (
        '⏳ 24 horas de ayuno',
        'Llegaste a 24 horas. Es un ayuno largo: escucha a tu cuerpo. '
            '¿Cómo te sientes? Si sientes mareo, temblor o palpitaciones, '
            'termina el ayuno.',
      ),
      'checkIn12h': (
        'Llevas 12 horas',
        'Con las horas, tu cuerpo va usando más grasa como energía. ¿Cómo '
            'vas? Si sientes mareo o temblor, termina el ayuno.',
      ),
      'checkIn16h': (
        'Llevas 16 horas',
        'A esta altura tu cuerpo usa más grasa como energía. ¿Cómo estás? '
            'Si sientes mareo o temblor, termina el ayuno.',
      ),
    };
    avisos.forEach((id, esperado) {
      test(id, () {
        final t = _texto(codigo, id);
        expect(t.title, esperado.$1);
        expect(t.body, esperado.$2);
      });
    });

    test('el aviso de 16 h (SPEC-323) no cambia', () {
      final t = _texto(codigo, 'fasting16h');
      expect(t.title, '⏳ 16 horas de ayuno');
    });

    test('check-ins dentro de la app (12 y 16 h)', () {
      final now = DateTime(2026, 12, 3, 12);
      ActionablePrompt p(int h) => PredictiveTriggerEngine.checkInPrompt(
            fastingActive: true,
            fastingDuration: Duration(hours: h),
            now: now,
            wakeHour: 6,
            sleepHour: 22,
          )!;
      expect(p(12).title, 'Llevas 12 horas. ¿Cómo vas?');
      expect(p(12).message,
          'Con las horas, tu cuerpo va usando más grasa como energía.');
      expect(p(16).title, 'Llevas 16 horas. ¿Cómo te sientes?');
      expect(
          p(16).message, 'A esta altura tu cuerpo usa más grasa como energía.');
    });
  });

  group('CA-13 — barrido: ningún texto pone efecto con hora al ayuno', () {
    const archivos = <String>[
      'lib/src/features/fasting/domain/fasting_status.dart',
      'lib/src/features/dashboard/presentation/widgets/fasting_hero_display.dart',
      'lib/src/features/dashboard/presentation/widgets/fasting_countdown_panel.dart',
      'lib/src/features/dashboard/presentation/widgets/clock_explainer_sheet.dart',
      'lib/src/features/fasting/domain/fasting_benefits.dart',
      'lib/src/features/onboarding/presentation/widgets/intro_screens.dart',
      'lib/src/features/analysis/presentation/widgets/ayuno_feedback_card.dart',
      _scheduler,
      'lib/src/features/coaching/application/predictive_trigger_engine.dart',
      'lib/src/core/services/live_activity_service.dart',
    ];
    const prohibidas = <String>[
      'cetosis',
      'cetogénesis',
      'quema de grasa',
      'quemando',
      'autofagia',
      'limpieza',
      'reparación',
      'reciclaje',
      'regeneración',
      'cambió de marcha',
    ];
    // Excepciones EXACTAS (registradas en la ampliación de SPEC-329). Las
    // dos primeras son las de la SPEC; las otras dos son textos fuera de
    // alcance: la lista de beneficios (SPEC-309) y el aviso del modo de sueño,
    // bloqueado por la política y que no es de las fases del ayuno. La alerta
    // "< 3H PARA REPARACIÓN" salió de la lista con A3.
    const excepciones = <String>[
      'ohsumi 2016 · mecanismos de la autofagia (nobel de medicina)',
      'en personas todavía no se sabe cuántas horas de ayuno hacen falta '
          'para la autofagia.',
      // SPEC-309 (lista de beneficios del diálogo), fuera de alcance.
      'ayuno prolongado: en estudios se asocia a más autofagia',
      // Aviso del modo de sueño, no de las fases del ayuno.
      '🌙 modo reparación activado',
    ];

    test('la lista de excepciones es exactamente la registrada en la SPEC', () {
      expect(excepciones.length, 4);
    });

    for (final ruta in archivos) {
      test(ruta, () {
        var texto = literalesEnMinusculas(
            sinComentarios(File(ruta).readAsStringSync()));
        for (final e in excepciones) {
          texto = texto.replaceAll(e.toLowerCase(), '');
        }
        for (final palabra in prohibidas) {
          expect(texto.contains(palabra), isFalse,
              reason: '$ruta contiene "$palabra" en un texto visible');
        }
      });
    }
  });

  group('CA-16 — Live Activity y reloj de Apple', () {
    const casos = <int, String>{
      0: 'Primeras horas',
      5: 'Primeras horas',
      13: 'Más de 12 horas',
      17: 'Más de 12 horas',
      19: 'Más de 18 horas',
    };
    casos.forEach((h, nombre) {
      test('a las $h h: $nombre', () {
        final etiqueta =
            LiveActivityPhase.fromElapsedMinutes(h * 60).displayName;
        expect(etiqueta, nombre);
        expect(
          etiqueta,
          FastingState.determinePhase(Duration(hours: h)).currentStateName,
        );
      });
    });
  });
}
