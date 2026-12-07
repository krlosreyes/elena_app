// SPEC-331 — pilar Sueño: procedencia legible (CA-13), sin corrección manual
// cuando manda Apple Health (CA-14), "Corregir mis horas" con estimado y
// horario en la noche en curso (CA-15), y la carrera de la mañana vista desde
// el widget (CA-6), con la hora inyectada y con el texto más grande.

import 'package:elena_app/src/core/providers/ticker_providers.dart';
import 'package:elena_app/src/features/dashboard/presentation/sleep_input_sheet.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/sleep_pillar_card.dart';
import 'package:elena_app/src/features/health_sync/application/health_sync_providers.dart';
import 'package:elena_app/src/features/health_sync/domain/health_permission_status.dart';
import 'package:elena_app/src/features/sleep/application/sleep_notifier.dart';
import 'package:elena_app/src/features/sleep/data/sleep_repository_impl.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_night_priority.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_source.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../sleep/support/sleep_harness.dart';

SleepLog _log(
  String id, {
  SleepSource source = SleepSource.device,
  DateTime? dormir,
  DateTime? despertar,
  int? calidad,
}) {
  final d = dormir ?? DateTime(2026, 12, 2, 23, 10);
  return SleepLog(
    id: id,
    fellAsleep: d,
    wokeUp: despertar ?? DateTime(2026, 12, 3, 6, 25),
    lastMealTime: d.subtract(const Duration(hours: 4)),
    source: source,
    subjectiveQuality: calidad,
  );
}

/// En las pruebas de widget la fuente es Ahem (cada letra es un cuadrado), que
/// desborda filas anteriores a esta SPEC (fila de horas, "Meta", hoja de
/// registro). Esos desbordes de OTRAS partes se descartan; lo de esta SPEC se
/// comprueba con la geometría del propio texto (`_cabeEnPantalla`).
void _ignorarDesbordesAjenos() {
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exceptionAsString().contains('overflowed')) return;
    original?.call(details);
  };
  addTearDown(() => FlutterError.onError = original);
}

/// El texto de [f] está completo dentro de los 390 pt de la pantalla.
void _cabeEnPantalla(WidgetTester tester, Finder f) {
  final r = tester.getRect(f);
  expect(r.left, greaterThanOrEqualTo(0));
  expect(r.right, lessThanOrEqualTo(390.0));
  expect(r.height, greaterThan(0));
}

Future<void> _montar(
  WidgetTester tester, {
  required SleepLog? log,
  double escala = 1.0,
  bool estimadoSinConfirmar = false,
  bool saving = false,
  bool saludConectada = true,
}) async {
  _ignorarDesbordesAjenos();
  tester.view.physicalSize = const Size(390 * 3, 2400 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      currentCycleSleepProvider.overrideWithValue(log),
      healthPermissionStatusProvider.overrideWith((ref) => saludConectada
          ? const HealthPermissionGranted()
          : const HealthPermissionDenied()),
      currentUserStreamProvider
          .overrideWith((ref) => Stream.value(usuarioDeSueno())),
      // La hoja de registro monta el SleepNotifier real, que escucha el pulso.
      metabolicPulseProvider.overrideWith((ref) => const Stream.empty()),
      ...overridesAyunoQuieto(),
      sleepRepositoryProvider.overrideWithValue(
          SleepRepositoryImpl(source: FakeSleepDataSource())),
    ],
    child: MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(escala)),
        child: Scaffold(
          body: SingleChildScrollView(
            child: SleepPillarCard(
              state: SleepState(
                lastLog: log,
                isEstimateUnconfirmed: estimadoSinConfirmar,
                isSaving: saving,
              ),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.pump();
}

double _tamano(WidgetTester tester, Finder f) {
  final t = tester.widget<Text>(f);
  return t.style!.fontSize!;
}

Color _color(WidgetTester tester, Finder f) =>
    tester.widget<Text>(f).style!.color!;

bool _esGris(Color c) {
  final mx = [c.r, c.g, c.b].reduce((a, b) => a > b ? a : b);
  final mn = [c.r, c.g, c.b].reduce((a, b) => a < b ? a : b);
  return (mx - mn) < 0.15;
}

void main() {
  const textoEstimado = 'Estimado con tu horario (22:00 a 6:00)';
  const explicacion =
      'Aún no hay datos de Apple Health de esta noche. Si llegan, reemplazan '
      'este estimado.';
  const edicionSalud = 'Para corregir esta noche, edítala en la app Salud.';

  final estimado = _log('sleep_20261203',
      source: SleepSource.estimated,
      dormir: DateTime(2026, 12, 2, 22),
      despertar: DateTime(2026, 12, 3, 6));

  group('CA-13 — procedencia legible', () {
    testWidgets('Apple Health: "De Apple Health"', (tester) async {
      await _montar(tester, log: _log('hk_sleep_a'));
      final f = find.text('De Apple Health');
      expect(f, findsOneWidget);
      expect(_tamano(tester, f), greaterThanOrEqualTo(14));
      expect(_esGris(_color(tester, f)), isFalse);
      expect(_color(tester, f).a, greaterThanOrEqualTo(0.7));
    });

    testWidgets('"En cama": "De Apple Health (tiempo en cama)"',
        (tester) async {
      await _montar(tester, log: _log('${kPrefijoIdEnCama}a'));
      final f = find.text('De Apple Health (tiempo en cama)');
      expect(f, findsOneWidget);
      expect(_tamano(tester, f), greaterThanOrEqualTo(14));
    });

    testWidgets('manual: "Lo registraste tú" (no gris)', (tester) async {
      await _montar(tester,
          log: _log('sleep_20261203', source: SleepSource.manual));
      final f = find.text('Lo registraste tú');
      expect(f, findsOneWidget);
      expect(_tamano(tester, f), greaterThanOrEqualTo(14));
      expect(_esGris(_color(tester, f)), isFalse);
    });

    testWidgets('estimado: horario entre paréntesis y la explicación debajo',
        (tester) async {
      await _montar(tester, log: estimado, estimadoSinConfirmar: true);
      final f = find.text(textoEstimado);
      final e = find.text(explicacion);
      expect(f, findsOneWidget);
      expect(e, findsOneWidget);
      for (final x in [f, e]) {
        expect(_tamano(tester, x), greaterThanOrEqualTo(14));
        expect(_esGris(_color(tester, x)), isFalse);
        expect(_color(tester, x).a, greaterThanOrEqualTo(0.7));
      }
    });

    for (final escala in [1.0, 2.0, 3.1]) {
      testWidgets('con texto ${escala}x la procedencia se lee completa',
          (tester) async {
        await _montar(tester,
            log: estimado, estimadoSinConfirmar: true, escala: escala);
        expect(find.text(textoEstimado), findsOneWidget);
        expect(find.text(explicacion), findsOneWidget);
        _cabeEnPantalla(tester, find.text(textoEstimado));
        _cabeEnPantalla(tester, find.text(explicacion));
        // Con letra grande el texto baja de línea en vez de cortarse.
        if (escala > 1) {
          expect(tester.getSize(find.text(explicacion)).height,
              greaterThan(14 * escala));
        }
      });
    }
  });

  group('Estimado sin confirmar: no se presenta como dormido ni cumplido', () {
    testWidgets('el rótulo dice "Horas estimadas", no "Dormiste"',
        (tester) async {
      await _montar(tester, log: estimado, estimadoSinConfirmar: true);
      final f = find.text('Horas estimadas');
      expect(f, findsOneWidget);
      expect(find.text('Dormiste'), findsNothing);
      expect(_tamano(tester, f), greaterThanOrEqualTo(14));
      expect(_esGris(_color(tester, f)), isFalse);
      expect(_color(tester, f).a, 1.0, reason: 'color opaco');
      expect(find.text('8h 0m'), findsOneWidget);
    });

    testWidgets('sin "completado", sin ✓ y sin mensaje de sueño reparador',
        (tester) async {
      await _montar(tester, log: estimado, estimadoSinConfirmar: true);
      expect(find.textContaining('completado'), findsNothing);
      expect(find.textContaining('✓'), findsNothing);
      expect(find.textContaining('reparador'), findsNothing);
      expect(find.textContaining('hormona de crecimiento'), findsNothing);
    });

    testWidgets('sin el chip "Entrada manual" aunque Salud no esté conectada',
        (tester) async {
      await _montar(tester,
          log: estimado, estimadoSinConfirmar: true, saludConectada: false);
      expect(find.textContaining('Entrada manual'), findsNothing);
    });

    testWidgets('el estimado ya confirmado conserva "Dormiste" y el avance',
        (tester) async {
      await _montar(tester, log: estimado, saludConectada: false);
      expect(find.text('Dormiste'), findsOneWidget);
      expect(find.text('Horas estimadas'), findsNothing);
      expect(find.text('100% completado'), findsOneWidget);
      expect(find.textContaining('Entrada manual'), findsNothing,
          reason: 'el dato es el estimado: el chip no aplica');
    });

    testWidgets('con texto 3,1x el rótulo y la procedencia caben',
        (tester) async {
      await _montar(tester,
          log: estimado, estimadoSinConfirmar: true, escala: 3.1);
      _cabeEnPantalla(tester, find.text(textoEstimado));
    });
  });

  group('Sueño medido: el mensaje solo dice lo que tiene fuente', () {
    // La fuente citada para el sueño profundo (Tasali et al., PNAS 2008) solo
    // respalda la sensibilidad a la insulina; "hormona de crecimiento",
    // "repara músculo" y "reduce inflamación" no tienen fuente en el registro.
    const sinFuente = [
      'hormona de crecimiento',
      'repara músculo',
      'reduce inflamación',
      'inflamación',
    ];

    testWidgets(
        'con 7 h o más: sueño profundo e insulina, sin lo no respaldado',
        (tester) async {
      await _montar(tester, log: _log('hk_sleep_a'));
      expect(find.textContaining('ciclos REM'), findsNothing);
      expect(find.textContaining('sensibilidad a la insulina'), findsOneWidget);
      expect(find.text('Dormiste'), findsOneWidget);
      for (final frase in sinFuente) {
        expect(find.textContaining(frase), findsNothing, reason: frase);
      }
    });

    testWidgets(
        'con menos de 7 h: sueño profundo e insulina, sin lo no '
        'respaldado', (tester) async {
      await _montar(tester,
          log: _log('hk_sleep_corto',
              dormir: DateTime(2026, 12, 3, 0, 30),
              despertar: DateTime(2026, 12, 3, 5, 30)));
      expect(find.textContaining('GH pulsátil'), findsNothing);
      expect(find.textContaining('sensibilidad a la insulina'), findsOneWidget);
      for (final frase in sinFuente) {
        expect(find.textContaining(frase), findsNothing, reason: frase);
      }
    });

    for (final corto in [false, true]) {
      testWidgets(
          'el mensaje se lee a 14 pt o más y opaco '
          '(${corto ? "menos de 7 h" : "7 h o más"})', (tester) async {
        await _montar(tester,
            log: corto
                ? _log('hk_sleep_corto',
                    dormir: DateTime(2026, 12, 3, 0, 30),
                    despertar: DateTime(2026, 12, 3, 5, 30))
                : _log('hk_sleep_a'));
        final f = find.textContaining('sensibilidad a la insulina');
        expect(_tamano(tester, f), greaterThanOrEqualTo(14));
        expect(_color(tester, f).a, 1.0, reason: 'blanco opaco, no gris');
      });
    }

    testWidgets('el chip "Entrada manual" sigue con un registro manual',
        (tester) async {
      await _montar(tester,
          log: _log('sleep_20261203', source: SleepSource.manual),
          saludConectada: false);
      expect(find.textContaining('Entrada manual'), findsOneWidget);
    });
  });

  group('Rótulos de las horas', () {
    testWidgets('estimado sin confirmar: "Hora de dormir" y "Despertar"',
        (tester) async {
      await _montar(tester, log: estimado, estimadoSinConfirmar: true);
      expect(find.text('Hora de dormir'), findsOneWidget);
      expect(find.text('Despertar'), findsOneWidget);
      expect(find.text('Acostado'), findsNothing);
      expect(find.text('Despertaste'), findsNothing);
    });

    testWidgets('dato medido o confirmado: "Acostado" y "Despertaste"',
        (tester) async {
      await _montar(tester, log: _log('hk_sleep_a'));
      expect(find.text('Acostado'), findsOneWidget);
      expect(find.text('Despertaste'), findsOneWidget);
      expect(find.text('Hora de dormir'), findsNothing);
      expect(find.text('Despertar'), findsNothing);
    });

    testWidgets('estimado ya confirmado: "Acostado" y "Despertaste"',
        (tester) async {
      await _montar(tester, log: estimado);
      expect(find.text('Acostado'), findsOneWidget);
      expect(find.text('Despertaste'), findsOneWidget);
    });
  });

  group('CA-14 — con Apple Health no se ofrece corregir aquí', () {
    for (final id in ['hk_sleep_a', '${kPrefijoIdEnCama}a']) {
      testWidgets('$id: sin "Actualizar Registro" ni "Eliminar…"',
          (tester) async {
        await _montar(tester, log: _log(id));
        expect(find.text('Actualizar Registro'), findsNothing);
        expect(
            find.text('Eliminar registro y volver a registrar'), findsNothing);
        expect(find.text(edicionSalud), findsOneWidget);
        expect(
            _tamano(tester, find.text(edicionSalud)), greaterThanOrEqualTo(14));
      });
    }
  });

  group('CA-15 — estimado', () {
    testWidgets('"Corregir mis horas" y sin "Eliminar registro…"',
        (tester) async {
      await _montar(tester, log: estimado, estimadoSinConfirmar: true);
      expect(find.text('Corregir mis horas'), findsOneWidget);
      expect(find.textContaining('Eliminar registro'), findsNothing);
      expect(find.text('Actualizar Registro'), findsNothing);
    });

    testWidgets(
        '"Corregir mis horas" abre el registro con las horas del estimado',
        (tester) async {
      await _montar(tester, log: estimado, estimadoSinConfirmar: true);
      await tester.tap(find.text('Corregir mis horas'));
      await tester.pumpAndSettle();
      expect(find.byType(SleepInputSheet), findsOneWidget);
      // La hoja precarga 22:00 y 6:00 (el formato depende de la localización
      // del selector: 24 h o 12 h).
      expect(
          find.descendant(
              of: find.byType(SleepInputSheet),
              matching: find.textContaining(RegExp(r'22:00|10:00'))),
          findsWidgets);
      expect(
          find.descendant(
              of: find.byType(SleepInputSheet),
              matching: find.textContaining(RegExp(r'6:00|06:00'))),
          findsWidgets);
    });

    testWidgets('el estimado confirmado también ofrece corregir',
        (tester) async {
      await _montar(tester, log: estimado);
      expect(find.text('Corregir mis horas'), findsOneWidget);
      expect(find.textContaining('Eliminar registro'), findsNothing);
    });

    testWidgets('manual: conserva Actualizar y Eliminar', (tester) async {
      await _montar(tester,
          log: _log('sleep_20261203', source: SleepSource.manual));
      expect(find.text('Actualizar Registro'), findsOneWidget);
      expect(
          find.text('Eliminar registro y volver a registrar'), findsOneWidget);
    });

    testWidgets(
        'noche en curso: "Tu horario: 22:00 a 6:00", sin "~Xh según tu perfil"',
        (tester) async {
      await _montar(tester, log: null);
      await tester.pump();
      expect(find.text('Tu horario: 22:00 a 6:00'), findsOneWidget);
      expect(find.textContaining('según tu perfil'), findsNothing);
      expect(_tamano(tester, find.text('Tu horario: 22:00 a 6:00')),
          greaterThanOrEqualTo(14));
    });
  });

  group('CA-6 — la carrera de la mañana vista desde el pilar', () {
    testWidgets('estimado → toque → llega Apple Health: el pilar cambia solo',
        (tester) async {
      _ignorarDesbordesAjenos();
      late SleepHarness h;
      await tester.runAsync(() async {
        h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 8, 37, 12),
          extraOverrides: [
            // La pertenencia al ciclo tiene sus propias pruebas
            // (sleep_cycle_membership_test): aquí se aísla el pilar.
            currentCycleSleepProvider
                .overrideWith((ref) => ref.watch(sleepProvider).lastLog),
            healthPermissionStatusProvider
                .overrideWith((ref) => const HealthPermissionGranted()),
          ],
        );
      });
      addTearDown(() async {
        await tester.runAsync(h.cerrar);
      });

      tester.view.physicalSize = const Size(390 * 3, 2400 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: h.container,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Consumer(
                builder: (context, ref, _) =>
                    SleepPillarCard(state: ref.watch(sleepProvider)),
              ),
            ),
          ),
        ),
      ));
      await tester.pump();

      // 1) Sin datos del reloj: estimado con el horario.
      expect(find.text(textoEstimado), findsOneWidget);
      expect(find.text('Corregir mis horas'), findsOneWidget);
      expect(find.textContaining('8h 0m'), findsOneWidget);

      // 2) Toca "Sí, desperté" con calidad 4: sigue el estimado, ya confirmado.
      await tester.runAsync(() async {
        await h.notifier.confirmManualWakeUp(subjectiveQuality: 4);
        await h.asentar();
      });
      await tester.pump();
      expect(find.text(textoEstimado), findsOneWidget);

      // 3) 8:40: llega la noche del reloj. Sin reiniciar nada.
      await tester.runAsync(() async {
        (h.notifier as SleepConReloj).ahora = DateTime(2026, 12, 3, 8, 40);
        h.fuente.sembrar('hk_sleep_reloj',
            fellAsleep: DateTime(2026, 12, 2, 23, 10),
            wokeUp: DateTime(2026, 12, 3, 6, 25),
            source: 'device',
            stages: {'deep': 90, 'light': 240, 'rem': 90, 'awake': 15});
        h.fuente.emitir();
        await h.asentar();
      });
      await tester.pump();

      expect(find.text('De Apple Health'), findsOneWidget);
      expect(find.text(textoEstimado), findsNothing);
      expect(find.text('23:10'), findsOneWidget);
      expect(find.text('06:25'), findsOneWidget);
      expect(find.textContaining('7h 0m'), findsOneWidget);
      expect(find.text(edicionSalud), findsOneWidget);
      expect(find.text('Actualizar Registro'), findsNothing);
      expect(h.estado.lastLog?.subjectiveQuality, 4);
    });
  });
}
