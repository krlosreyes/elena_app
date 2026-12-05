// SPEC-329 — las fases del ayuno se nombran por el tiempo, no por un efecto.
//
// ciencia-coherencia (3-dic-2026): no hay evidencia en personas de que la
// cetosis, la quema de grasa o la autofagia empiecen a una hora exacta. Estas
// pruebas fijan los nombres de tiempo (CA-1 a CA-11, CA-14, CA-17).

import 'package:elena_app/src/features/analysis/domain/metric_series.dart';
import 'package:elena_app/src/features/analysis/domain/time_series_point.dart';
import 'package:elena_app/src/features/analysis/presentation/widgets/ayuno_feedback_card.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/clock_explainer_sheet.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/early_fasting_end_dialog.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/fasting_countdown_panel.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/fasting_hero_display.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_benefits.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';
import 'package:elena_app/src/features/onboarding/presentation/widgets/intro_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// ── Dominio ────────────────────────────────────────────────────────────

FastingState _stateAt(Duration d, {String protocolo = '16:8'}) => FastingState(
      startTime: DateTime.now().subtract(d + const Duration(seconds: 30)),
      duration: d,
      phase: FastingState.determinePhase(d),
      isActive: true,
      fastingProtocol: protocolo,
    );

Widget _hero(FastingState s, {double size = 300, double textScale = 1}) =>
    MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          body: Center(
            child: SizedBox(
              width: size,
              height: size,
              child: FastingHeroDisplay(
                  fastingState: s, eatingWindow: null, size: size),
            ),
          ),
        ),
      ),
    );

String _vozDelReloj(WidgetTester tester) => tester
    .widgetList<Semantics>(find.byType(Semantics))
    .map((s) => s.properties.label ?? '')
    .firstWhere((l) => l.startsWith('Ayuno en curso'));

Widget _panel(int horas, int meta, {double textScale = 1}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 360,
              child: FastingCountdownPanel(
                startTime: DateTime.now().subtract(Duration(hours: horas)),
                targetHours: meta,
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  group('CA-6 — un solo nombre por tiempo', () {
    const casos = <int, String>{
      0: 'Primeras horas',
      5: 'Primeras horas',
      11: 'Primeras horas',
      12: 'Más de 12 horas',
      17: 'Más de 12 horas',
      18: 'Más de 18 horas',
      23: 'Más de 18 horas',
      24: 'Ayuno prolongado',
      47: 'Ayuno prolongado',
      48: 'Ayuno muy prolongado',
      80: 'Ayuno muy prolongado',
    };
    casos.forEach((h, nombre) {
      test('a las $h h: $nombre en Hoy, Reloj y diálogo', () {
        final fase = FastingState.determinePhase(Duration(hours: h));
        expect(fastingStageLabel(fase), nombre);
        expect(fase.currentStateName, nombre);
        expect(fase.displayName, nombre);
        expect(FastingBenefits.milestoneLabel(fase), nombre);
        expect(_stateAt(Duration(hours: h)).metabolicMilestone, nombre);
      });
    });

    test(
        'none: "Alimentación" y "Ayuno iniciado" no cambian; Reloj dice '
        '"Primeras horas"', () {
      expect(FastingPhase.none.displayName, 'Alimentación');
      expect(
          FastingBenefits.milestoneLabel(FastingPhase.none), 'Ayuno iniciado');
      expect(FastingPhase.none.currentStateName, 'Primeras horas');
    });

    test('hitos que se anuncian: solo el tiempo', () {
      expect(FastingPhase.transition.milestoneName, '12 horas');
      expect(FastingPhase.fatBurning.milestoneName, '18 horas');
      expect(FastingPhase.autophagy.milestoneName, '24 horas');
      expect(FastingPhase.survival.milestoneName, '48 horas');
    });

    test('nextMilestoneLabel (N11) sin repetir la hora', () {
      expect(_stateAt(const Duration(hours: 2)).nextMilestoneLabel,
          'SIGUIENTE ETAPA: 12 HORAS');
      expect(_stateAt(const Duration(hours: 14)).nextMilestoneLabel,
          'SIGUIENTE ETAPA: 18 HORAS');
      expect(_stateAt(const Duration(hours: 20)).nextMilestoneLabel,
          'SIGUIENTE ETAPA: 24 HORAS');
    });

    test('N9: descripciones de fase sin efecto con hora', () {
      expect(FastingPhase.transition.description,
          'Tu cuerpo va usando más grasa como energía, poco a poco.');
      expect(FastingPhase.fatBurning.description,
          'Tu cuerpo sigue usando más grasa como energía.');
      expect(
          FastingPhase.autophagy.description,
          'Ayuno prolongado. Escucha a tu cuerpo: si sientes mareo o '
          'temblor, termina el ayuno.');
      expect(FastingPhase.survival.description,
          'Ayuno muy prolongado. Solo con supervisión médica.');
    });
  });

  group('CA-1 / CA-2 — Reloj', () {
    testWidgets('subtítulo con 2 h 5 min, 13 h y 19 h', (tester) async {
      for (final (d, texto) in [
        (const Duration(hours: 2, minutes: 5), 'Llegas a 12 horas en 9h 55m'),
        (const Duration(hours: 13), 'Llegas a 18 horas en 5h 0m'),
        // B1 (ampliación 2): el hito de 24 h queda después de la meta de
        // 20 h, así que el Reloj anuncia la meta, no el hito.
        (const Duration(hours: 19), 'Llegas a tu meta en 1h 0m'),
        // A2: por encima de la meta ya no se anuncia nada más.
        (const Duration(hours: 25), 'Meta cumplida'),
        (const Duration(hours: 50), 'Meta cumplida'),
      ]) {
        // A2 (ampliación): a partir de la meta el Reloj dice "Meta cumplida".
        // Para ver el hito de 24 h hace falta una meta mayor (20:4).
        await tester.pumpWidget(_hero(_stateAt(d, protocolo: '20:4')));
        expect(find.text(texto), findsOneWidget, reason: '$d');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('primer segundo (fase none): "Primeras horas"', (tester) async {
      final s = FastingState(
        startTime: DateTime.now(),
        duration: Duration.zero,
        phase: FastingPhase.none,
        isActive: true,
      );
      await tester.pumpWidget(_hero(s));
      expect(find.text('Primeras horas'), findsOneWidget);
      expect(find.text('Estado Anabólico'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('VoiceOver', (tester) async {
      await tester
          .pumpWidget(_hero(_stateAt(const Duration(hours: 2, minutes: 5))));
      expect(_vozDelReloj(tester),
          'Ayuno en curso: 2 horas 5 minutos. Llegas a 12 horas en 9 horas 55 minutos');
      await tester.pumpWidget(_hero(_stateAt(const Duration(hours: 25))));
      expect(_vozDelReloj(tester),
          'Ayuno en curso: 25 horas 0 minutos. Meta cumplida');
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('CA-3 — leyenda del aro', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (c) => TextButton(
            onPressed: () => showClockExplainerSheet(c),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(
      find.text('Marcan 12, 18 y 24 horas de ayuno. Con las horas, tu cuerpo '
          'va usando más grasa como energía, poco a poco y a su propio ritmo.'),
      findsOneWidget,
    );
  });

  group('CA-4 / CA-5 — Hoy', () {
    testWidgets('meta 16 h a 1 h', (tester) async {
      await tester.pumpWidget(_panel(1, 16));
      expect(find.text('Primeras horas'), findsOneWidget);
      expect(find.text('Llegas a 12 horas en 11 h 0 min'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('meta 16 h a 13 h: "Más de 12 horas" y sin línea',
        (tester) async {
      await tester.pumpWidget(_panel(13, 16));
      expect(find.text('Más de 12 horas'), findsOneWidget);
      expect(find.textContaining('Llegas a'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('meta 20 h a 13 h y a 19 h', (tester) async {
      await tester.pumpWidget(_panel(13, 20));
      expect(find.text('Llegas a 18 horas en 5 h 0 min'), findsOneWidget);
      await tester.pumpWidget(_panel(19, 20));
      expect(find.text('Más de 18 horas'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('meta cumplida sigue diciendo "Meta cumplida"', (tester) async {
      await tester.pumpWidget(_panel(17, 16));
      expect(find.text('Meta cumplida'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('CA-7 — diálogo de terminar antes', () {
    for (final (h, nombre) in [
      (5, 'Primeras horas'),
      (13, 'Más de 12 horas'),
      (19, 'Más de 18 horas'),
    ]) {
      testWidgets('a las $h h: $nombre', (tester) async {
        final d = Duration(hours: h);
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: EarlyFastingEndDialog(
              elapsed: d,
              targetHours: 24,
              phase: FastingState.determinePhase(d),
            ),
          ),
        ));
        expect(find.textContaining(nombre), findsWidgets);
      });
    }
  });

  group('CA-8 / CA-9 / CA-10 — onboarding', () {
    const metas = {'14:10': 14, '16:8': 16, '18:6': 18, '20:4': 20};

    Future<List<String>> textos(WidgetTester tester, String p) async {
      tester.view.physicalSize = const Size(1080, 3200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: IntroInsightStep(isDark: true, protocol: p)),
      ));
      await tester.pumpAndSettle();
      return tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .toList();
    }

    metas.forEach((p, n) {
      testWidgets('$p: cuatro filas y pie sin "24 h"', (tester) async {
        final t = await textos(tester, p);
        final horas = t.where((x) =>
            RegExp(r'^(Hora \d+|Primeras horas|Con las horas)$').hasMatch(x));
        expect(horas.toList(),
            ['Hora 0', 'Primeras horas', 'Con las horas', 'Hora $n']);
        expect(
          t,
          contains('Tu cuerpo va usando más grasa como energía, poco a poco. '
              'No pasa a la misma hora en todas las personas.'),
        );
        expect(t, contains('· Anton, 2018 — Obesity'));
        expect(t, contains('· Cahill, 1966 — J Clin Invest'));
        expect(t.where((x) => x.startsWith('Meta alcanzada')).toList(),
            ['Meta alcanzada.']);
        if (n != 18) expect(t, isNot(contains('Hora 18')));
        expect(t, isNot(contains('Hora 12')));
        final pie = t.firstWhere((x) => x.startsWith('Estos eventos'));
        expect(pie, isNot(contains('24 h')));
        expect(
          pie,
          contains('En personas todavía no se sabe cuántas horas de ayuno '
              'hacen falta para la autofagia. Tu protocolo no la busca, y no '
              'hace falta para lo que quieres lograr.'),
        );
        expect(t.join(' ').toLowerCase(), isNot(contains('quema de grasa')));
      });
    });
  });

  group('CA-11 — Análisis', () {
    testWidgets('estado oportunidad', (tester) async {
      final serie = MetricSeries(
        label: 'Ayuno',
        unit: 'h',
        points: [
          TimeSeriesPoint(
              weekStart: DateTime(2026, 11, 2), value: 8, sampleCount: 3),
        ],
      );
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AyunoFeedbackCard(series: serie, targetHours: 16),
          ),
        ),
      ));
      final texto = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .firstWhere((t) => t.startsWith('Tu promedio'));
      expect(
        texto,
        contains('Apunta a tus 16 h la mayoría de los días: con las horas de '
            'ayuno, tu cuerpo va usando más grasa como energía.'),
      );
      expect(texto.toLowerCase(), isNot(contains('cetosis')));
      expect(texto, contains('Comienza cerrando'));
    });
  });

  group('CA-17 — legibilidad 55+', () {
    testWidgets('línea "Llegas a…" de Hoy a 14 pt o más, opacidad >= 0,7',
        (tester) async {
      await tester.pumpWidget(_panel(1, 16));
      final t =
          tester.widget<Text>(find.text('Llegas a 12 horas en 11 h 0 min'));
      expect(t.style!.fontSize, greaterThanOrEqualTo(14));
      expect(t.style!.color!.a, greaterThanOrEqualTo(0.7));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets(
        'subtítulo del Reloj a 14 pt o más, sin recorte con texto '
        'grande', (tester) async {
      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(_hero(
            _stateAt(const Duration(hours: 2, minutes: 5)),
            textScale: scale));
        final t = tester.widget<Text>(find.text('Llegas a 12 horas en 9h 55m'));
        expect(t.style!.fontSize, greaterThanOrEqualTo(14));
        expect(t.style!.color!.a, 1.0);
        expect(t.overflow, isNot(TextOverflow.ellipsis));
        expect(t.maxLines, isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });
}
