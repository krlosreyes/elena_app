// SPEC-329 — B11 (5-dic-2026, opción a): la meta con tope se aplica en la raíz.
//
// Con 22:2 guardado y tope 16 (diabetes medicada con supervisión), la meta
// efectiva es 16 h para TODO: progreso, completado, botón principal, avisos,
// racha, puntaje, Live Activity, overlay y notificación. El protocolo guardado
// y su etiqueta no cambian. Sin tope, nada cambia (regresión).

import 'dart:async';

import 'package:elena_app/src/core/providers/notification_provider.dart';
import 'package:elena_app/src/core/providers/ticker_providers.dart';
import 'package:elena_app/src/core/services/live_activity_service.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/circadian_clock.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/dashboard_fasting_overlays.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/early_fasting_end_dialog.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/fasting_consciousness_card.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/hoy_cards.dart';
import 'package:elena_app/src/features/fasting/application/fasting_notifier.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';
import 'package:elena_app/src/features/metabolic_cycle/application/metabolic_cycle_providers.dart';
import 'package:elena_app/src/features/streak/domain/fasting_eligibility.dart';
import 'package:elena_app/src/features/streak/domain/streak_engine.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:elena_app/src/features/metabolic_cycle/application/metabolic_cycle_service.dart';
import 'package:elena_app/src/features/metabolic_cycle/data/metabolic_cycle_repository_impl.dart';
import 'package:elena_app/src/features/metabolic_cycle/domain/metabolic_cycle.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

UserModel _usuario({
  List<String> pathologies = const ['Ninguna'],
  String protocolo = '22:2',
}) =>
    UserModel(
      age: 40,
      gender: 'F',
      weight: 65,
      height: 165,
      pathologies: pathologies,
      fastingProtocol: protocolo,
      profile: CircadianProfile(
        wakeUpTime: DateTime(2026, 1, 1, 6),
        sleepTime: DateTime(2026, 1, 1, 22, 30),
      ),
    );

/// Tope 16 (diabetes medicada con supervisión médica activa).
UserModel _conTope16() => _usuario(pathologies: [
      FastingPathologyFlags.diabetesMedicada,
      FastingPathologyFlags.supervisionMedicaActiva,
    ]);

FastingState _activo(Duration d, {int? tope, String protocolo = '22:2'}) =>
    FastingState(
      startTime: DateTime.now().subtract(d + const Duration(seconds: 30)),
      duration: d,
      phase: FastingState.determinePhase(d),
      isActive: true,
      fastingProtocol: protocolo,
      screeningCapHours: tope,
    );

/// Notifier real con un método para sembrar el estado.
class _Sembrable extends FastingNotifier {
  _Sembrable(super.ref);
  void sembrar(FastingState s) => state = s;
}

Future<void> _esperar() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  group('FastingState: la meta efectiva sale de una sola fuente', () {
    test('22:2 con tope 16: la meta es 16 h y el protocolo guardado, 22', () {
      final s = _activo(const Duration(hours: 16), tope: 16);
      expect(s.targetHours, 16);
      expect(s.protocolHours, 22);
      expect(s.fastingProtocol, '22:2'); // la etiqueta no se toca
      expect(s.progressPercentage, 1.0);
      expect(s.timeUntilWindowOpens, Duration.zero);
      expect(
          s.eatingWindowOpensAt, s.startTime!.add(const Duration(hours: 16)));
    });

    test('sin tope manda el protocolo (regresión)', () {
      final s = _activo(const Duration(hours: 16));
      expect(s.targetHours, 22);
      expect(s.protocolHours, 22);
      expect(s.progressPercentage, closeTo(16 / 22, 1e-3));
    });

    test('un tope mayor que el protocolo no lo alarga', () {
      expect(
          _activo(const Duration(hours: 1), tope: 22, protocolo: '16:8')
              .targetHours,
          16);
    });

    test('copyWith: clearScreeningCap quita el tope; sin él se conserva', () {
      final s = _activo(Duration.zero, tope: 16);
      expect(s.copyWith(isActive: false).screeningCapHours, 16);
      expect(s.copyWith(clearScreeningCap: true).screeningCapHours, isNull);
      expect(s.copyWith(clearScreeningCap: true).targetHours, 22);
    });
  });

  group('FastingNotifier: el tope sale del usuario cargado', () {
    late ProviderContainer container;
    late StreamController<UserModel?> usuarios;
    late StreamController<FastingInterval?> cerrados;
    late StreamController<FastingInterval?> ultimos;
    late StreamController<DateTime> pulso;

    FastingNotifier armar() {
      usuarios = StreamController<UserModel?>.broadcast();
      cerrados = StreamController<FastingInterval?>.broadcast();
      ultimos = StreamController<FastingInterval?>.broadcast();
      pulso = StreamController<DateTime>.broadcast();
      container = ProviderContainer(overrides: [
        authStateProvider.overrideWith((ref) => const Stream.empty()),
        currentUserStreamProvider.overrideWith((ref) => usuarios.stream),
        lastFastingIntervalProvider.overrideWith((ref) => ultimos.stream),
        lastCompletedFastingProvider.overrideWith((ref) => cerrados.stream),
        metabolicPulseProvider.overrideWith((ref) => pulso.stream),
        fastingProvider.overrideWith((ref) => _Sembrable(ref)),
      ]);
      container.listen(currentUserStreamProvider, (_, __) {});
      container.listen(lastCompletedFastingProvider, (_, __) {});
      container.listen(lastFastingIntervalProvider, (_, __) {});
      container.listen(metabolicPulseProvider, (_, __) {});
      return container.read(fastingProvider.notifier);
    }

    tearDown(() async {
      container.dispose();
      await usuarios.close();
      await cerrados.close();
      await ultimos.close();
      await pulso.close();
    });

    FastingInterval cerradoHoy(Duration d) {
      final fin = DateTime.now().subtract(const Duration(minutes: 1));
      return FastingInterval(
        id: 'i1',
        userId: 'u1',
        startTime: fin.subtract(d),
        endTime: fin,
      );
    }

    test('con tope 16 la meta es 16 y el protocolo guardado sigue en 22:2',
        () async {
      armar();
      usuarios.add(_conTope16());
      await _esperar();
      final s = container.read(fastingProvider);
      expect(s.screeningCapHours, 16);
      expect(s.targetHours, 16);
      expect(s.fastingProtocol, '22:2');
    });

    test('sin tope en horas (OMAD) o sin condiciones, manda el protocolo',
        () async {
      armar();
      usuarios.add(_usuario(pathologies: [
        FastingPathologyFlags.supervisionMedicaActiva,
      ]));
      await _esperar();
      expect(container.read(fastingProvider).targetHours, 22);
      expect(container.read(fastingProvider).screeningCapHours, isNull);
    });

    test('un ayuno de 16 h cerrado hoy cuenta como completado (tope conocido)',
        () async {
      armar();
      usuarios.add(_conTope16());
      await _esperar();
      cerrados.add(cerradoHoy(const Duration(hours: 16, minutes: 5)));
      await _esperar();
      final s = container.read(fastingProvider);
      expect(s.completedToday, isTrue);
      expect(s.closedProgressToday, 1.0);
      expect(s.progressPercentage, 1.0);
    });

    test('lo mismo si el usuario carga DESPUÉS del ayuno cerrado', () async {
      armar();
      // Tope 14 (diabetes medicada), 20:4 guardado. Sin usuario cargado el
      // estado usa el protocolo por defecto (16:8): 14 h 30 no alcanzan.
      cerrados.add(cerradoHoy(const Duration(hours: 14, minutes: 30)));
      await _esperar();
      expect(container.read(fastingProvider).completedToday, isNot(true));
      usuarios.add(_usuario(
        pathologies: [FastingPathologyFlags.diabetesMedicada],
        protocolo: '20:4',
      ));
      await _esperar();
      final s = container.read(fastingProvider);
      expect(s.targetHours, 14);
      expect(s.completedToday, isTrue);
      expect(s.closedProgressToday, 1.0);
    });

    test('regresión: sin tope, 16 h NO completan un 22:2', () async {
      armar();
      usuarios.add(_usuario());
      await _esperar();
      cerrados.add(cerradoHoy(const Duration(hours: 16, minutes: 5)));
      await _esperar();
      final s = container.read(fastingProvider);
      expect(s.completedToday, isNot(true));
      expect(s.closedProgressToday, closeTo(16.08 / 22, 0.01));
    });

    test('a las 16 h con tope 16 el aviso de meta alcanzada aparece (overlay)',
        () async {
      armar();
      usuarios.add(_conTope16());
      await _esperar();
      ultimos.add(FastingInterval(
        id: 'a1',
        userId: 'u1',
        startTime:
            DateTime.now().subtract(const Duration(hours: 16, minutes: 1)),
      ));
      await _esperar();
      pulso.add(DateTime.now());
      await _esperar();
      final s = container.read(fastingProvider);
      expect(s.isActive, isTrue);
      expect(s.isWaitingForFastingEnd, isTrue);
      expect(s.targetHours, 16);
    });

    test('regresión: sin tope, a las 16 h de un 22:2 no hay aviso de meta',
        () async {
      armar();
      usuarios.add(_usuario());
      await _esperar();
      ultimos.add(FastingInterval(
        id: 'a1',
        userId: 'u1',
        startTime:
            DateTime.now().subtract(const Duration(hours: 16, minutes: 1)),
      ));
      await _esperar();
      pulso.add(DateTime.now());
      await _esperar();
      expect(container.read(fastingProvider).isWaitingForFastingEnd, isFalse);
    });

    group('Live Activity', () {
      const canal = MethodChannel('elena/live_activity');
      late List<MethodCall> llamadas;

      setUp(() {
        llamadas = [];
        TestWidgetsFlutterBinding.ensureInitialized();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(canal, (call) async {
          llamadas.add(call);
          return null;
        });
      });

      tearDown(() async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(canal, null);
      });

      test('el minuto que falta para la meta se mide contra 16 h, no 22 h',
          () async {
        armar();
        usuarios.add(_conTope16());
        await _esperar();
        // Se activa la Live Activity (el canal simulado responde bien).
        await LiveActivityService.start(
            startedAt: DateTime.now(), protocol: '22:2', targetHours: 16);
        ultimos.add(FastingInterval(
          id: 'a1',
          userId: 'u1',
          startTime:
              DateTime.now().subtract(const Duration(hours: 15, minutes: 30)),
        ));
        await _esperar();
        pulso.add(DateTime.now());
        await _esperar();
        final update =
            llamadas.where((c) => c.method == 'updateFastingActivity');
        expect(update, isNotEmpty);
        final restante = update.last.arguments['nextMilestoneMinutes'] as int;
        // Faltan ~30 min para las 16 h (con 22 h serían ~390).
        expect(restante, inInclusiveRange(28, 31));
        await LiveActivityService.end();
      });
    });
  });

  group('Botón principal y diálogo de fin anticipado', () {
    Widget tarjeta(FastingState s, UserModel user) => ProviderScope(
          overrides: [
            currentUserStreamProvider
                .overrideWith((ref) => Stream<UserModel?>.value(user)),
            // El selector de hora lee `fastingProvider`: sin Firebase.
            authStateProvider.overrideWith((ref) => const Stream.empty()),
            lastFastingIntervalProvider
                .overrideWith((ref) => Stream<Never>.empty()),
            lastCompletedFastingProvider
                .overrideWith((ref) => Stream<Never>.empty()),
            metabolicPulseProvider
                .overrideWith((ref) => Stream<DateTime>.empty()),
            fastingProvider.overrideWith((ref) => _Sembrable(ref)),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: Scaffold(
              body: SingleChildScrollView(
                child: FastingConsciousnessCard(state: s),
              ),
            ),
          ),
        );

    Future<void> tocarFinalizar(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 3200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pump();
      final boton = find.byType(ElevatedButton).first;
      await tester.ensureVisible(boton);
      await tester.tap(boton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets(
        '22:2 con tope 16, a las 16 h: va directo al selector de hora, sin '
        'diálogo de fin anticipado', (tester) async {
      await tester.pumpWidget(
          tarjeta(_activo(const Duration(hours: 16), tope: 16), _conTope16()));
      await tocarFinalizar(tester);
      expect(find.byType(EarlyFastingEndDialog), findsNothing);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('con tope 16, a las 15 h el diálogo dice "de 16h"',
        (tester) async {
      await tester.pumpWidget(
          tarjeta(_activo(const Duration(hours: 15), tope: 16), _conTope16()));
      await tocarFinalizar(tester);
      expect(find.byType(EarlyFastingEndDialog), findsOneWidget);
      expect(find.textContaining('de 16h'), findsOneWidget);
      expect(find.textContaining('de 22h'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets(
        'regresión: sin tope, a las 16 h de un 22:2 el diálogo dice '
        '"de 22h"', (tester) async {
      await tester
          .pumpWidget(tarjeta(_activo(const Duration(hours: 16)), _usuario()));
      await tocarFinalizar(tester);
      expect(find.byType(EarlyFastingEndDialog), findsOneWidget);
      expect(find.textContaining('de 22h'), findsOneWidget);
      expect(find.byType(DatePickerDialog), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Hoy y el overlay', () {
    testWidgets('Tu cuerpo ahora: "Cumpliste tu meta" a las 16 h con tope 16',
        (tester) async {
      final user = _conTope16();
      final inicio =
          DateTime.now().subtract(const Duration(hours: 16, minutes: 1));
      late ProviderContainer c;
      await tester.pumpWidget(ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => const Stream.empty()),
          currentUserStreamProvider
              .overrideWith((ref) => Stream<UserModel?>.value(user)),
          currentMetabolicCycleProvider
              .overrideWith((ref) => Stream.value(null)),
          lastFastingIntervalProvider
              .overrideWith((ref) => Stream<Never>.empty()),
          lastCompletedFastingProvider
              .overrideWith((ref) => Stream<Never>.empty()),
          metabolicPulseProvider
              .overrideWith((ref) => Stream<DateTime>.empty()),
          fastingProvider.overrideWith((ref) => _Sembrable(ref)),
        ],
        child: Consumer(builder: (context, ref, _) {
          c = ProviderScope.containerOf(context);
          return const MaterialApp(home: Scaffold(body: BodyNowCard()));
        }),
      ));
      await tester.pump();
      await tester.pump();
      (c.read(fastingProvider.notifier) as _Sembrable).sembrar(FastingState(
        startTime: inicio,
        duration: const Duration(hours: 16, minutes: 1),
        phase: FastingPhase.transition,
        isActive: true,
        fastingProtocol: '22:2',
        screeningCapHours: 16,
      ));
      await tester.pump();
      expect(find.textContaining('Cumpliste tu meta'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('overlay "¡META ALCANZADA!" dice 16h', (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: FastingEndOverlay(
              state: _activo(const Duration(hours: 16), tope: 16),
            ),
          ),
        ),
      ));
      await tester.pump();
      expect(find.text('Has completado tus 16h de ayuno.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('regresión: sin tope el overlay dice 22h', (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: FastingEndOverlay(state: _activo(const Duration(hours: 22))),
          ),
        ),
      ));
      await tester.pump();
      expect(find.text('Has completado tus 22h de ayuno.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Racha, puntaje y notificación', () {
    test('racha: con 22:2 y tope 16, 13 h (80 % de 16) cuentan', () {
      bool cuenta(double h, {int? tope}) => StreakEngine.evaluateFasting(
            fastingHours: h,
            fastingProtocol: '22:2',
            capHours: tope,
          );
      expect(cuenta(12.8, tope: 16), isTrue);
      expect(cuenta(12.7, tope: 16), isFalse);
      // Sin tope, la misma duración no cuenta (80 % de 22 = 17,6 h).
      expect(cuenta(12.8), isFalse);
      expect(cuenta(17.6), isTrue);
    });

    test('puntaje: la magnitud de 16 h es 1,0 con tope 16 y 0,73 sin tope', () {
      final conTope = StreakEngine.fastingTargetHours('22:2', capHours: 16);
      final sinTope = StreakEngine.fastingTargetHours('22:2');
      expect(16 / conTope, 1.0);
      expect(16 / sinTope, closeTo(0.727, 0.001));
    });

    test('fastingTargetHours: Ninguno y protocolos raros no cambian', () {
      expect(StreakEngine.fastingTargetHours('Ninguno', capHours: 14), 10.0);
      expect(StreakEngine.fastingTargetHours('abc'), 16.0);
      expect(StreakEngine.fastingTargetHours('16:8', capHours: 22), 16.0);
      expect(StreakEngine.fastingTargetHours('20:4', capHours: 14), 14.0);
    });

    test('la notificación "Cumpliste tu ayuno de X h" usa la meta con tope',
        () {
      expect(NotificationSchedulerNotifier.metabolicDayGoalHours(_conTope16()),
          16);
      expect(
          NotificationSchedulerNotifier.metabolicDayGoalHours(_usuario()), 22);
      // Sin protocolo no se programa nada.
      expect(
          NotificationSchedulerNotifier.metabolicDayGoalHours(
              _usuario(protocolo: 'Ninguno')),
          0);
    });
  });

  group('Celebración del Reloj con meta 0 o protocolo desconocido', () {
    late int vibraciones;

    Widget reloj(FastingState s) => MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 327,
                height: 327,
                child: CircadianClock(user: _usuario(), fastingState: s),
              ),
            ),
          ),
        );

    setUp(() {
      vibraciones = 0;
      TestWidgetsFlutterBinding.ensureInitialized();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') vibraciones++;
        return null;
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    Future<void> cruzar(
      WidgetTester tester,
      String protocolo,
      Duration antes,
      Duration despues,
    ) async {
      final inicio = DateTime.now().subtract(const Duration(days: 2));
      FastingState en(Duration d) => FastingState(
            startTime: inicio,
            duration: d,
            phase: FastingState.determinePhase(d),
            isActive: true,
            fastingProtocol: protocolo,
          );
      await tester.pumpWidget(reloj(en(antes)));
      await tester.pumpWidget(reloj(en(despues)));
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('meta de 0 h ("0:24"): no celebra ningún hito', (tester) async {
      const h = Duration(hours: 1);
      await cruzar(tester, '0:24', h * 11.9, h * 12.1);
      await cruzar(tester, '0:24', h * 17.9, h * 18.1);
      await cruzar(tester, '0:24', h * 23.9, h * 24.1);
      expect(vibraciones, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('protocolo ilegible ("abc:6"): cae a 16 h y celebra 12 y 16',
        (tester) async {
      const h = Duration(hours: 1);
      await cruzar(tester, 'abc:6', h * 11.9, h * 12.1);
      await cruzar(tester, 'abc:6', h * 15.9, h * 16.1);
      expect(vibraciones, 2);
      await cruzar(tester, 'abc:6', h * 17.9, h * 18.1);
      expect(vibraciones, 2, reason: 'a las 18 h no, la meta es 16 h');
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Ciclo metabólico: las horas de ayuno guardadas usan la meta efectiva',
      () {
    Future<double?> horasGuardadas({int? meta}) async {
      final repo = MetabolicCycleRepositoryImpl(FakeFirebaseFirestore());
      final service = MetabolicCycleService(repository: repo);
      await repo.save(
        'u1',
        MetabolicCycle.open(
          startedAt: DateTime(2026, 6, 1, 21),
          fastingProtocol: '22:2',
          tzOffsetMinutes: 0,
        ),
      );
      final siguiente = DateTime(2026, 6, 2, 21);
      final r = await service.evaluateAndApply(
        userId: 'u1',
        input: MetabolicCycleEvaluationInput(
          now: siguiente,
          currentProtocol: '22:2',
          fastingGoalHours: meta,
          currentDailyScore: 90,
          // 16 h de ayuno medidas contra una meta de 16 h (o de 22 h).
          currentMagnitudes: CycleMagnitudes(
            fastingMagnitude: meta == null ? 16 / 22 : 1.0,
            sleepQualityScore: 0.9,
            hydrationMagnitude: 0.9,
            exerciseMagnitude: 0.9,
            nutritionMagnitude: 0.9,
          ),
          currentPillarsCompleted: const CyclePillarsCompleted(
            fasting: true,
            sleep: true,
            hydration: true,
            exercise: true,
            nutrition: true,
          ),
          newFastingStartedExplicitly: true,
          newFastingStartedAt: siguiente,
        ),
      );
      return r.closed!.fastingDurationHours;
    }

    test('con tope 16: 16 h de ayuno se guardan como 16 h, no como 22 h',
        () async {
      expect(await horasGuardadas(meta: 16), closeTo(16, 1e-9));
    });

    test('regresión: sin meta efectiva manda el protocolo', () async {
      expect(await horasGuardadas(), closeTo(16, 0.01));
    });
  });
}
