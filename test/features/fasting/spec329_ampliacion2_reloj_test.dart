// SPEC-329 — ampliación 2 (4-dic-2026), B1 y B2: la meta del Reloj.
//
// B1: si el hito siguiente queda en la meta o después, el Reloj dice
//     "Llegas a tu meta en 1h 0m" (como Hoy, que no anuncia hitos fuera de
//     la meta).
// B2: la meta del Reloj es la menor entre el protocolo guardado y el tope
//     del cribado.

import 'package:elena_app/src/features/dashboard/presentation/widgets/circadian_clock.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/fasting_countdown_panel.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/fasting_hero_display.dart';
import 'package:elena_app/src/features/fasting/domain/clock_goal.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';
import 'package:elena_app/src/features/streak/domain/fasting_eligibility.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:flutter/material.dart';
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

    test('el Reloj y Hoy anuncian el mismo hito (o ninguno) en toda meta', () {
      // Hoy: `stagesForTarget` (solo hitos antes de la meta) y la primera
      // etapa con inicio posterior al tiempo transcurrido.
      // Reloj: `phase.next`, salvo que `nextMilestoneReachesGoal` lo calle.
      for (final meta in [12, 14, 16, 18, 20, 22]) {
        for (var min = 0; min < meta * 60; min += 15) {
          final elapsed = Duration(minutes: min);
          final elapsedH = elapsed.inSeconds / 3600;
          FastingPhase? hoy;
          for (final st in stagesForTarget(meta)) {
            if (st.$2 > elapsedH) {
              hoy = st.$1;
              break;
            }
          }
          final next = FastingState.determinePhase(elapsed).next;
          final reloj = nextMilestoneReachesGoal(next: next, goalHours: meta)
              ? null
              : next;
          expect(reloj?.milestoneName, hoy?.milestoneName,
              reason: 'meta $meta h, a ${elapsed.inMinutes} min');
        }
      }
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
}
