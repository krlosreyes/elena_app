// SPEC-329 — ampliación 2 (4-dic-2026), B1 y B2: la meta del Reloj.
//
// B1: si el hito siguiente queda en la meta o después, el Reloj dice
//     "Llegas a tu meta en 1h 0m" (como Hoy, que no anuncia hitos fuera de
//     la meta).
// B2: la meta del Reloj es la menor entre el protocolo guardado y el tope
//     del cribado.

import 'package:elena_app/src/core/providers/ticker_providers.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/circadian_clock.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/fasting_consciousness_card.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/fasting_hero_display.dart';
import 'package:elena_app/src/features/fasting/domain/clock_goal.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';
import 'package:elena_app/src/features/streak/domain/fasting_eligibility.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/metabolic_day_widgets.dart';
import 'package:elena_app/src/features/fasting/application/fasting_notifier.dart';
import 'package:elena_app/src/features/metabolic_cycle/application/metabolic_cycle_providers.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

FastingState _stateAt(Duration d, {String protocolo = '16:8'}) => FastingState(
      startTime: DateTime.now().subtract(d + const Duration(seconds: 30)),
      duration: d,
      phase: FastingState.determinePhase(d),
      isActive: true,
      fastingProtocol: protocolo,
    );

Widget _hero(FastingState s, {int? tope, double size = 300}) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        body: Center(
          child: SizedBox(
            width: size,
            height: size,
            child: FastingHeroDisplay(
              fastingState: s,
              eatingWindow: null,
              size: size,
              screeningCapHours: tope,
            ),
          ),
        ),
      ),
    );

String _vozDelReloj(WidgetTester tester) => tester
    .widgetList<Semantics>(find.byType(Semantics))
    .map((s) => s.properties.label ?? '')
    .firstWhere((l) => l.startsWith('Ayuno en curso'));

UserModel _usuario({List<String> pathologies = const ['Ninguna']}) => UserModel(
      age: 40,
      gender: 'F',
      weight: 65,
      height: 165,
      pathologies: pathologies,
      profile: CircadianProfile(
        wakeUpTime: DateTime(2026, 1, 1, 6),
        sleepTime: DateTime(2026, 1, 1, 22, 30),
      ),
    );

void main() {
  group('B1 — "Llegas a tu meta en…" cuando el hito queda en la meta o después',
      () {
    testWidgets('caso real: tope 14:10 entre las 12 h y las 14 h',
        (tester) async {
      for (final (d, texto) in [
        (const Duration(hours: 12), 'Llegas a tu meta en 2h 0m'),
        (const Duration(hours: 12, minutes: 30), 'Llegas a tu meta en 1h 30m'),
        (const Duration(hours: 13), 'Llegas a tu meta en 1h 0m'),
        (const Duration(hours: 13, minutes: 59), 'Llegas a tu meta en 1m'),
      ]) {
        await tester.pumpWidget(_hero(_stateAt(d, protocolo: '14:10')));
        expect(find.text(texto), findsOneWidget, reason: '$d');
        expect(find.textContaining('18 horas'), findsNothing, reason: '$d');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('antes del primer hito sigue anunciando las 12 horas',
        (tester) async {
      await tester.pumpWidget(_hero(
          _stateAt(const Duration(hours: 2, minutes: 5), protocolo: '14:10')));
      expect(find.text('Llegas a 12 horas en 9h 55m'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('16:8: a 13 h la meta; a 1 h el hito de 12 horas',
        (tester) async {
      await tester.pumpWidget(_hero(_stateAt(const Duration(hours: 13))));
      expect(find.text('Llegas a tu meta en 3h 0m'), findsOneWidget);
      await tester.pumpWidget(_hero(_stateAt(const Duration(hours: 1))));
      expect(find.text('Llegas a 12 horas en 11h 0m'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('el hito justo en la meta también cuenta (18:6 a 12 h)',
        (tester) async {
      await tester.pumpWidget(
          _hero(_stateAt(const Duration(hours: 12), protocolo: '18:6')));
      expect(find.text('Llegas a tu meta en 6h 0m'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('20:4: a 13 h todavía anuncia las 18 horas; a 19 h la meta',
        (tester) async {
      await tester.pumpWidget(
          _hero(_stateAt(const Duration(hours: 13), protocolo: '20:4')));
      expect(find.text('Llegas a 18 horas en 5h 0m'), findsOneWidget);
      await tester.pumpWidget(_hero(
          _stateAt(const Duration(hours: 18, minutes: 30), protocolo: '20:4')));
      expect(find.text('Llegas a tu meta en 1h 30m'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a la meta y después: "Meta cumplida"', (tester) async {
      await tester.pumpWidget(
          _hero(_stateAt(const Duration(hours: 14), protocolo: '14:10')));
      expect(find.text('Meta cumplida'), findsOneWidget);
      expect(find.textContaining('Llegas a'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('VoiceOver dice lo mismo, en formato hablado', (tester) async {
      await tester.pumpWidget(
          _hero(_stateAt(const Duration(hours: 13), protocolo: '14:10')));
      expect(_vozDelReloj(tester),
          'Ayuno en curso: 13 horas 0 minutos. Llegas a tu meta en 1 hora 0 minutos');
      await tester.pumpWidget(_hero(_stateAt(
          const Duration(hours: 12, minutes: 30),
          protocolo: '14:10')));
      expect(_vozDelReloj(tester),
          'Ayuno en curso: 12 horas 30 minutos. Llegas a tu meta en 1 hora 30 minutos');
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('B2 — la meta es la menor entre el protocolo y el tope del cribado',
      () {
    test('clockGoalHours', () {
      expect(clockGoalHours(protocolHours: 20, capHours: 14), 14);
      expect(clockGoalHours(protocolHours: 12, capHours: 14), 12);
      expect(clockGoalHours(protocolHours: 14, capHours: 14), 14);
      expect(clockGoalHours(protocolHours: 20), 20);
      expect(clockGoalHours(protocolHours: 16, capHours: null), 16);
    });

    test('FastingEligibility.maxHours sale del tope del cribado', () {
      expect(FastingEligibility.assess(_usuario()).maxHours, 22);
      expect(
          FastingEligibility.assess(_usuario(
              pathologies: [FastingPathologyFlags.diabetesMedicada])).maxHours,
          14);
      expect(
          FastingEligibility.assess(_usuario(pathologies: [
            FastingPathologyFlags.diabetesMedicada,
            FastingPathologyFlags.supervisionMedicaActiva,
          ])).maxHours,
          16);
      // Bloqueado: no hay tope en horas.
      expect(
          FastingEligibility.assess(_usuario(
                  pathologies: [FastingPathologyFlags.trastornoAlimentario]))
              .maxHours,
          isNull);
      // OMAD (con supervisión médica): sin tope práctico.
      expect(
          FastingEligibility.assess(_usuario(
                  pathologies: [FastingPathologyFlags.supervisionMedicaActiva]))
              .maxHours,
          isNull);
    });

    testWidgets('20:4 guardado con tope 14: a 13 h anuncia la meta de 14 h',
        (tester) async {
      await tester.pumpWidget(_hero(
          _stateAt(const Duration(hours: 13), protocolo: '20:4'),
          tope: 14));
      expect(find.text('Llegas a tu meta en 1h 0m'), findsOneWidget);
      expect(find.textContaining('18 horas'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('20:4 guardado con tope 14: a 14 h, "Meta cumplida"',
        (tester) async {
      await tester.pumpWidget(_hero(
          _stateAt(const Duration(hours: 14), protocolo: '20:4'),
          tope: 14));
      expect(find.text('Meta cumplida'), findsOneWidget);
      expect(_vozDelReloj(tester),
          'Ayuno en curso: 14 horas 0 minutos. Meta cumplida');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('sin tope, o con un tope mayor, manda el protocolo',
        (tester) async {
      for (final tope in [null, 22]) {
        await tester.pumpWidget(_hero(
            _stateAt(const Duration(hours: 14), protocolo: '16:8'),
            tope: tope));
        expect(find.text('Llegas a tu meta en 2h 0m'), findsOneWidget,
            reason: 'tope $tope');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('CircadianClock pasa el tope del cribado del usuario',
        (tester) async {
      Widget reloj(UserModel u) => MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 327,
                  height: 327,
                  child: CircadianClock(
                    user: u,
                    fastingState:
                        _stateAt(const Duration(hours: 13), protocolo: '20:4'),
                  ),
                ),
              ),
            ),
          );

      // Con diabetes medicada el tope es 14:10: la meta del Reloj es 14 h.
      await tester.pumpWidget(reloj(
          _usuario(pathologies: [FastingPathologyFlags.diabetesMedicada])));
      expect(find.text('Llegas a tu meta en 1h 0m'), findsOneWidget);

      // Sin restricciones, el mismo ayuno anuncia las 18 horas.
      await tester.pumpWidget(reloj(_usuario()));
      expect(find.text('Llegas a 18 horas en 5h 0m'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  // ── B10 (cierre de B1/B2): Hoy y la celebración del Reloj usan la misma
  // meta con tope. Cada pantalla recibe aquí lo que recibe en producción:
  // Hoy (`FastingConsciousnessCard`) el protocolo guardado SIN tope
  // (`state.targetHours`) y el usuario; el Reloj (`CircadianClock`) el
  // usuario, del que saca el tope.
  group('B10 — Hoy y el Reloj anuncian lo mismo con tope del cribado', () {
    final diabetes = [FastingPathologyFlags.diabetesMedicada];
    final diabetesYSupervision = [
      FastingPathologyFlags.diabetesMedicada,
      FastingPathologyFlags.supervisionMedicaActiva,
    ];
    final soloSupervision = [FastingPathologyFlags.supervisionMedicaActiva];

    Widget hoy(FastingState s, UserModel user) => ProviderScope(
          overrides: [
            currentUserStreamProvider
                .overrideWith((ref) => Stream<UserModel?>.value(user)),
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

    Widget reloj(FastingState s, UserModel user) => MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 327,
                height: 327,
                child: CircadianClock(user: user, fastingState: s),
              ),
            ),
          ),
        );

    /// Qué anuncia una pantalla: 'cumplida', 'meta' (Reloj: "tu meta"),
    /// el nombre del hito ("18 horas") o `null` si no anuncia nada.
    String? anuncio(WidgetTester tester) {
      if (find.text('Meta cumplida').evaluate().isNotEmpty) return 'cumplida';
      final llegas = find.textContaining('Llegas a ');
      if (llegas.evaluate().isEmpty) return null;
      final texto = tester.widget<Text>(llegas.first).data!;
      final nombre = RegExp(r'Llegas a (.+?) en ').firstMatch(texto)!.group(1)!;
      return nombre == 'tu meta' ? null : nombre;
    }

    final casos = <(String, List<String>, int)>[
      // (protocolo guardado, patologías, meta esperada = menor de ambos)
      ('22:2', diabetesYSupervision, 16), // tope 16
      ('20:4', diabetes, 14), // tope 14:10
      ('22:2', const ['Ninguna'], 22), // tope 22 (sin recorte)
      ('16:8', const ['Ninguna'], 16),
      ('22:2', soloSupervision, 22), // OMAD: sin tope en horas
    ];

    testWidgets('misma meta y mismo hito en Hoy y en el Reloj', (tester) async {
      const horas = [
        0.0, 1.0, 11.5, 12.0, 12.5, 13.0, 13.9, 14.0, 15.5, //
        16.0, 17.5, 18.0, 19.0, 20.0, 21.5, 22.0, 23.0, 24.0,
      ];
      for (final (protocolo, patologias, meta) in casos) {
        final user = _usuario(pathologies: patologias);
        for (final h in horas) {
          final d = Duration(minutes: (h * 60).round());
          final s = _stateAt(d, protocolo: protocolo);
          final razon = '$protocolo, meta $meta h, a $h h';

          await tester.pumpWidget(hoy(s, user));
          await tester.pump();
          final enHoy = anuncio(tester);
          await tester.pumpWidget(const SizedBox());

          await tester.pumpWidget(reloj(s, user));
          await tester.pump();
          final enReloj = anuncio(tester);
          await tester.pumpWidget(const SizedBox());

          expect(enHoy, enReloj, reason: razon);
          // Oráculo independiente: "Meta cumplida" exactamente desde la meta,
          // y ningún hito anunciado cae en la meta o después de ella.
          expect(enHoy == 'cumplida', d >= Duration(hours: meta),
              reason: razon);
          final hito = enHoy;
          if (hito != null && hito != 'cumplida') {
            final fase =
                FastingPhase.values.firstWhere((p) => p.milestoneName == hito);
            expect(fase.startsAt < Duration(hours: meta), isTrue,
                reason: '$razon: anunció "$hito"');
          }
        }
      }
    });

    testWidgets(
        '22:2 guardado con tope 16: Hoy dice "Meta cumplida" a las 16 h',
        (tester) async {
      final user = _usuario(pathologies: diabetesYSupervision);
      await tester.pumpWidget(
          hoy(_stateAt(const Duration(hours: 16), protocolo: '22:2'), user));
      await tester.pump();
      expect(find.text('Meta cumplida'), findsOneWidget);
      // La etiqueta del protocolo guardado no se toca.
      expect(find.textContaining('AYUNANDO · 22:2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('20:4 guardado con tope 14: Hoy no anuncia las 18 horas',
        (tester) async {
      final user = _usuario(pathologies: diabetes);
      await tester.pumpWidget(
          hoy(_stateAt(const Duration(hours: 13), protocolo: '20:4'), user));
      await tester.pump();
      expect(find.textContaining('18 horas'), findsNothing);
      expect(find.text('Meta cumplida'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    group('la celebración del Reloj', () {
      late int vibraciones;

      setUp(() {
        vibraciones = 0;
      });

      Future<void> cruzar(
        WidgetTester tester,
        UserModel user,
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
        await tester.pumpWidget(reloj(en(antes), user));
        await tester.pumpWidget(reloj(en(despues), user));
        await tester.pump(const Duration(seconds: 1));
      }

      setUp(() {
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

      testWidgets('tope 14: celebra las 12 h y la meta, no las 18 ni las 24',
          (tester) async {
        final user = _usuario(pathologies: diabetes);
        const h = Duration(hours: 1);
        await cruzar(tester, user, '20:4', h * 11.9, h * 12.1);
        expect(vibraciones, 1, reason: '12 h');
        await cruzar(tester, user, '20:4', h * 13.9, h * 14.1);
        expect(vibraciones, 2, reason: 'la meta de 14 h');
        await cruzar(tester, user, '20:4', h * 17.9, h * 18.1);
        expect(vibraciones, 2, reason: 'a las 18 h no debe vibrar');
        await cruzar(tester, user, '20:4', h * 23.9, h * 24.1);
        expect(vibraciones, 2, reason: 'a las 24 h no debe vibrar');
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('22:2 guardado con tope 16: celebra 12 h y 16 h, no 18 h',
          (tester) async {
        final user = _usuario(pathologies: diabetesYSupervision);
        const h = Duration(hours: 1);
        await cruzar(tester, user, '22:2', h * 11.9, h * 12.1);
        await cruzar(tester, user, '22:2', h * 15.9, h * 16.1);
        expect(vibraciones, 2);
        await cruzar(tester, user, '22:2', h * 17.9, h * 18.1);
        expect(vibraciones, 2, reason: 'a las 18 h no debe vibrar');
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('sin tope (22:2, tope 22): celebra 12, 18 y la meta de 22 h',
          (tester) async {
        final user = _usuario();
        const h = Duration(hours: 1);
        await cruzar(tester, user, '22:2', h * 11.9, h * 12.1);
        await cruzar(tester, user, '22:2', h * 17.9, h * 18.1);
        await cruzar(tester, user, '22:2', h * 21.9, h * 22.1);
        expect(vibraciones, 3);
        await tester.pumpWidget(const SizedBox());
      });
    });

    group('el día metabólico de Hoy', () {
      late ProviderContainer container;

      Future<MetabolicDayView> vista(
          UserModel user, FastingState sembrado) async {
        container = ProviderContainer(overrides: [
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
        ]);
        container.listen(currentUserStreamProvider, (_, __) {});
        container.listen(currentMetabolicCycleProvider, (_, __) {});
        (container.read(fastingProvider.notifier) as _Sembrable)
            .sembrar(sembrado);
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        return container.read(metabolicDayViewProvider);
      }

      tearDown(() => container.dispose());

      test('20:4 con tope 14: la ventana abre a las 14 h, no a las 20 h',
          () async {
        final inicio = DateTime(2026, 12, 4, 6);
        final v = await vista(
          _usuario(pathologies: diabetes).copyWith(fastingProtocol: '20:4'),
          FastingState(
            startTime: inicio,
            isActive: true,
            fastingProtocol: '20:4',
          ),
        );
        expect(v.windowStart, inicio.add(const Duration(hours: 14)));
      });

      test('sin tope manda el protocolo guardado (20:4 abre a las 20 h)',
          () async {
        final inicio = DateTime(2026, 12, 4, 6);
        final v = await vista(
          _usuario().copyWith(fastingProtocol: '20:4'),
          FastingState(
            startTime: inicio,
            isActive: true,
            fastingProtocol: '20:4',
          ),
        );
        expect(v.windowStart, inicio.add(const Duration(hours: 20)));
      });
    });
  });
}

/// Notifier real con un método para sembrar el estado (como en SPEC-308).
class _Sembrable extends FastingNotifier {
  _Sembrable(super.ref);
  void sembrar(FastingState s) => state = s;
}
