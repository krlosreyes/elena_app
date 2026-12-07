// SPEC-331 — prioridad por noche (CA-1, CA-2, CA-8), una cifra por noche
// (CA-9) y combinación con el estimado (CA-10/11 dependen de la marca).

import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_night_priority.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_source.dart';
import 'package:flutter_test/flutter_test.dart';

final _dormir = DateTime(2026, 12, 2, 23, 10);
final _despertar = DateTime(2026, 12, 3, 6, 25);

SleepLog _log(
  String id, {
  SleepSource source = SleepSource.device,
  DateTime? dormir,
  DateTime? despertar,
  int? calidad,
}) {
  final d = dormir ?? _dormir;
  return SleepLog(
    id: id,
    fellAsleep: d,
    wokeUp: despertar ?? _despertar,
    lastMealTime: d.subtract(const Duration(hours: 4)),
    source: source,
    subjectiveQuality: calidad,
  );
}

SleepLog get _apple => _log('hk_sleep_a');
SleepLog get _enCama =>
    _log('${kPrefijoIdEnCama}a', dormir: DateTime(2026, 12, 2, 22, 40));
SleepLog get _manual => _log('sleep_20261203',
    source: SleepSource.manual,
    dormir: DateTime(2026, 12, 2, 23),
    despertar: DateTime(2026, 12, 3, 7));
SleepLog get _estimadoConfirmado => _log('sleep_20261203',
    source: SleepSource.estimated,
    dormir: DateTime(2026, 12, 2, 22),
    despertar: DateTime(2026, 12, 3, 6));

void main() {
  group('fuenteDeSueno', () {
    test('por source, con rescate de prefijos anteriores a SPEC-302', () {
      expect(fuenteDeSueno(_apple), FuenteSueno.appleHealth);
      expect(fuenteDeSueno(_enCama), FuenteSueno.enCama);
      expect(fuenteDeSueno(_manual), FuenteSueno.manual);
      expect(fuenteDeSueno(_estimadoConfirmado), FuenteSueno.estimado);
      // Documento viejo de HealthKit sin `source` (se lee como manual).
      expect(fuenteDeSueno(_log('hk_sleep_viejo', source: SleepSource.manual)),
          FuenteSueno.appleHealth);
      expect(fuenteDeSueno(_log('sh_sleep_viejo', source: SleepSource.manual)),
          FuenteSueno.appleHealth);
    });
  });

  group('CA-1 — las 16 combinaciones de las cuatro fuentes', () {
    for (var mask = 0; mask < 16; mask++) {
      final tieneApple = mask & 1 != 0;
      final tieneEnCama = mask & 2 != 0;
      final tieneManual = mask & 4 != 0;
      final tieneEstimado = mask & 8 != 0;
      final nombre = 'apple=$tieneApple enCama=$tieneEnCama '
          'manual=$tieneManual estimado=$tieneEstimado';

      test(nombre, () {
        final registros = [
          if (tieneApple) _apple,
          if (tieneEnCama) _enCama,
          if (tieneManual) _manual,
        ];
        final estimadoLocal = tieneEstimado ? _estimadoConfirmado : null;
        final esperado = tieneApple
            ? _apple.id
            : tieneEnCama
                ? _enCama.id
                : tieneManual
                    ? _manual.id
                    : tieneEstimado
                        ? _estimadoConfirmado.id
                        : null;

        final r = suenoDeLaNoche(
            registrosDeLaNoche: registros, estimado: estimadoLocal);
        expect(r?.id, esperado);
        if (esperado != null) {
          // La fuente que gana es siempre la primera presente.
          final orden = [
            if (tieneApple) FuenteSueno.appleHealth,
            if (tieneEnCama) FuenteSueno.enCama,
            if (tieneManual) FuenteSueno.manual,
            if (tieneEstimado) FuenteSueno.estimado,
          ];
          expect(fuenteDeSueno(r!), orden.first);
        }
      });
    }

    test('el estimado confirmado dentro de los registros también compite', () {
      final r = suenoDeLaNoche(registrosDeLaNoche: [_estimadoConfirmado]);
      expect(fuenteDeSueno(r!), FuenteSueno.estimado);
      final r2 =
          suenoDeLaNoche(registrosDeLaNoche: [_estimadoConfirmado, _apple]);
      expect(fuenteDeSueno(r2!), FuenteSueno.appleHealth);
    });

    test('Apple Health gana aunque el manual tenga el despertar más tardío',
        () {
      final espurio =
          _log('hk_sleep_e', despertar: DateTime(2026, 12, 3, 5, 0));
      final r = suenoDeLaNoche(registrosDeLaNoche: [_manual, espurio]);
      expect(r?.id, 'hk_sleep_e');
    });

    test('varios de Apple Health: el de despertar más tardío (regla de hoy)',
        () {
      final a = _log('hk_sleep_1', despertar: DateTime(2026, 12, 3, 6, 25));
      final b = _log('hk_sleep_2', despertar: DateTime(2026, 12, 3, 6, 40));
      expect(suenoDeLaNoche(registrosDeLaNoche: [a, b])?.id, 'hk_sleep_2');
    });
  });

  group('filtro nocturno', () {
    final fragmento = _log('hk_sleep_frag',
        dormir: DateTime(2026, 12, 3, 1), despertar: DateTime(2026, 12, 3, 3));
    final siesta = _log('hk_sleep_siesta',
        dormir: DateTime(2026, 12, 3, 14),
        despertar: DateTime(2026, 12, 3, 17));

    test(
        'un fragmento de Apple Health (menos de 3 h) no cuenta: gana el manual',
        () {
      final r = suenoDeLaNoche(registrosDeLaNoche: [fragmento, _manual]);
      expect(r?.id, _manual.id);
    });

    test('una siesta de Apple Health no cuenta: gana el estimado', () {
      final r = suenoDeLaNoche(
          registrosDeLaNoche: [siesta], estimado: _estimadoConfirmado);
      expect(fuenteDeSueno(r!), FuenteSueno.estimado);
    });

    test('CA-8: el estimado no pasa por el filtro (perfil diurno 8:00 a 16:00)',
        () {
      final diurno = _log('sleep_20261203',
          source: SleepSource.estimated,
          dormir: DateTime(2026, 12, 3, 8),
          despertar: DateTime(2026, 12, 3, 16));
      expect(suenoDeLaNoche(registrosDeLaNoche: const [], estimado: diurno),
          same(diurno));
      expect(diurno.duration, const Duration(hours: 8));
    });

    test('"En cama" también pasa por el filtro', () {
      final corto = _log('${kPrefijoIdEnCama}x',
          dormir: DateTime(2026, 12, 3, 1),
          despertar: DateTime(2026, 12, 3, 2));
      final r = suenoDeLaNoche(
          registrosDeLaNoche: [corto], estimado: _estimadoConfirmado);
      expect(fuenteDeSueno(r!), FuenteSueno.estimado);
    });
  });

  group('CA-2 — la calidad subjetiva del aviso se conserva', () {
    test('estimado confirmado con 4 y luego Apple Health sin calidad', () {
      final confirmado = _log('sleep_20261203',
          source: SleepSource.estimated,
          dormir: DateTime(2026, 12, 2, 22),
          despertar: DateTime(2026, 12, 3, 6),
          calidad: 4);
      final r = suenoDeLaNoche(registrosDeLaNoche: [confirmado, _apple]);
      expect(r?.id, 'hk_sleep_a');
      expect(r?.subjectiveQuality, 4);
      expect(r?.fellAsleep, _dormir, reason: 'las horas son las del reloj');
    });

    test('si Apple Health trae su propia calidad, se respeta', () {
      final confirmado =
          _log('sleep_20261203', source: SleepSource.estimated, calidad: 4);
      final r = suenoDeLaNoche(registrosDeLaNoche: [
        confirmado,
        _log('hk_sleep_q', calidad: 2),
      ]);
      expect(r?.subjectiveQuality, 2);
    });

    test('calidadDelToque explícita se aplica al ganador sin calidad', () {
      final r =
          suenoDeLaNoche(registrosDeLaNoche: [_manual], calidadDelToque: 5);
      expect(r?.subjectiveQuality, 5);
    });

    test('sin calidad en ninguna parte queda en null', () {
      final r = suenoDeLaNoche(registrosDeLaNoche: [_apple, _manual]);
      expect(r?.subjectiveQuality, isNull);
    });
  });

  group('CA-9 — una cifra por noche', () {
    test('manual de 7 h y Apple Health de 6 h: aporta 6 h, una sola noche', () {
      final manual7 = _log('sleep_20261203',
          source: SleepSource.manual,
          dormir: DateTime(2026, 12, 2, 23),
          despertar: DateTime(2026, 12, 3, 6));
      final apple6 = _log('hk_sleep_6',
          dormir: DateTime(2026, 12, 2, 23, 30),
          despertar: DateTime(2026, 12, 3, 5, 30));
      final r = suenoPorNoche([manual7, apple6]);
      expect(r.length, 1);
      expect(r.single.id, 'hk_sleep_6');
      expect(r.single.duration, const Duration(hours: 6));
    });

    test(
        'noches distintas quedan separadas, de la más reciente a la más antigua',
        () {
      final ayer = _log('hk_sleep_ayer',
          dormir: DateTime(2026, 12, 1, 23),
          despertar: DateTime(2026, 12, 2, 7));
      final r = suenoPorNoche([ayer, _apple]);
      expect(r.map((l) => l.id).toList(), ['hk_sleep_a', 'hk_sleep_ayer']);
    });

    test('una noche con solo siestas no aparece ni se rellena con estimado',
        () {
      final siesta = _log('hk_sleep_siesta',
          dormir: DateTime(2026, 12, 3, 14),
          despertar: DateTime(2026, 12, 3, 15));
      expect(suenoPorNoche([siesta]), isEmpty);
    });
  });

  group('suenoVigente (guardado + estimado)', () {
    final estimado = _log('sleep_20261203',
        source: SleepSource.estimated,
        dormir: DateTime(2026, 12, 2, 22),
        despertar: DateTime(2026, 12, 3, 6));

    test('sin nada: null', () {
      expect(suenoVigente(), isNull);
    });

    test('sin estimado: lo guardado, confirmado', () {
      final v = suenoVigente(guardado: _apple);
      expect(v?.log.id, 'hk_sleep_a');
      expect(v?.estimadoSinConfirmar, isFalse);
    });

    test('sin guardado: el estimado, sin confirmar', () {
      final v = suenoVigente(estimado: estimado);
      expect(v?.estimadoSinConfirmar, isTrue);
      expect(v?.log, same(estimado));
    });

    test('guardado de la misma noche: manda lo guardado', () {
      final v = suenoVigente(guardado: _apple, estimado: estimado);
      expect(v?.log.id, 'hk_sleep_a');
      expect(v?.estimadoSinConfirmar, isFalse);
    });

    test('guardado de una noche anterior: manda el estimado de la noche nueva',
        () {
      final ayer = _log('hk_sleep_ayer',
          dormir: DateTime(2026, 12, 1, 23),
          despertar: DateTime(2026, 12, 2, 7));
      final v = suenoVigente(guardado: ayer, estimado: estimado);
      expect(v?.estimadoSinConfirmar, isTrue);
    });

    test('un estimado confirmado guardado cuenta como confirmado', () {
      final v = suenoVigente(guardado: estimado, estimado: estimado);
      expect(v?.estimadoSinConfirmar, isFalse);
    });

    test(
        'Apple Health 19:30 a 3:30 con perfil 22:00 a 6:00: el dato del reloj '
        'gana aunque su punto medio caiga en la noche anterior', () {
      final reloj = _log('hk_sleep_desfase',
          dormir: DateTime(2026, 12, 2, 19, 30),
          despertar: DateTime(2026, 12, 3, 3, 30));
      // Precondición: son noches distintas por clave (punto medio).
      expect(nocheDeSueno(reloj), '20261202');
      expect(nocheDeSueno(estimado), '20261203');

      final v = suenoVigente(guardado: reloj, estimado: estimado);
      expect(v?.log.id, 'hk_sleep_desfase');
      expect(v?.estimadoSinConfirmar, isFalse);
    });

    test('un registro manual que se cruza con el estimado también le gana', () {
      final manual = _log('sleep_20261202',
          source: SleepSource.manual,
          dormir: DateTime(2026, 12, 2, 20),
          despertar: DateTime(2026, 12, 3, 3, 30));
      expect(nocheDeSueno(manual), '20261202');
      final v = suenoVigente(guardado: manual, estimado: estimado);
      expect(v?.log.id, 'sleep_20261202');
      expect(v?.estimadoSinConfirmar, isFalse);
    });

    test(
        'sin solape (termina antes de que empiece el estimado): manda el '
        'estimado de la noche nueva', () {
      final temprano = _log('hk_sleep_temprano',
          dormir: DateTime(2026, 12, 2, 18, 30),
          despertar: DateTime(2026, 12, 2, 21, 45));
      final v = suenoVigente(guardado: temprano, estimado: estimado);
      expect(v?.estimadoSinConfirmar, isTrue);
      expect(v?.log, same(estimado));
    });

    // Bordes: ventanas que SOLO SE TOCAN (se durmió de uno == despertó del
    // otro). El solapamiento es estricto: tocarse no es cruzarse, y entonces
    // decide la clave de noche; con empate de noche gana lo guardado.
    group('ventanas que solo se tocan', () {
      test(
          'lo guardado termina justo cuando empieza el estimado (22:00): no '
          'hay cruce y es de una noche anterior, manda el estimado', () {
        final termina = _log('hk_sleep_termina',
            dormir: DateTime(2026, 12, 2, 14),
            despertar: DateTime(2026, 12, 2, 22));
        expect(termina.wokeUp, estimado.fellAsleep, reason: 'precondición');
        expect(nocheDeSueno(termina).compareTo(nocheDeSueno(estimado)),
            lessThan(0),
            reason: 'precondición: noche anterior');
        final v = suenoVigente(guardado: termina, estimado: estimado);
        expect(v?.estimadoSinConfirmar, isTrue);
        expect(v?.log, same(estimado));
      });

      test(
          'lo guardado empieza justo cuando termina el estimado (6:00): no '
          'hay cruce y es de la noche del estimado o posterior, manda lo '
          'guardado', () {
        final empieza = _log('hk_sleep_empieza',
            dormir: DateTime(2026, 12, 3, 6),
            despertar: DateTime(2026, 12, 3, 14));
        expect(empieza.fellAsleep, estimado.wokeUp, reason: 'precondición');
        expect(nocheDeSueno(empieza).compareTo(nocheDeSueno(estimado)),
            greaterThanOrEqualTo(0),
            reason: 'precondición: misma noche o posterior');
        final v = suenoVigente(guardado: empieza, estimado: estimado);
        expect(v?.log.id, 'hk_sleep_empieza');
        expect(v?.estimadoSinConfirmar, isFalse);
      });

      test('un minuto de cruce sí cuenta como la misma noche', () {
        final cruza = _log('hk_sleep_cruza',
            dormir: DateTime(2026, 12, 2, 14),
            despertar: DateTime(2026, 12, 2, 22, 1));
        final v = suenoVigente(guardado: cruza, estimado: estimado);
        expect(v?.log.id, 'hk_sleep_cruza');
        expect(v?.estimadoSinConfirmar, isFalse);
      });
    });
  });
}
