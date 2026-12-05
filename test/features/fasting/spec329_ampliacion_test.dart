// SPEC-329 — ampliación aprobada por Carlos (3-dic-2026), A1 a A7 y ajustes
// de auditoría. Cada prueba falla sin el cambio.

import 'package:elena_app/src/features/dashboard/presentation/widgets/clock_explainer_sheet.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/fasting_hero_display.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_benefits.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';
import 'package:elena_app/src/features/onboarding/application/app_tour_notifier.dart';
import 'package:elena_app/src/features/onboarding/presentation/widgets/intro_screens.dart';
import 'package:elena_app/src/features/science/domain/scientific_source.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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

void main() {
  test('A1 — tour, paso 2 sin cetosis', () {
    final cuerpo = kTourSteps[2].body;
    expect(
      cuerpo,
      'Mientras ayunas, la insulina baja y tu cuerpo va usando más grasa '
      'como energía, poco a poco. Inicia tu ayuno con el botón verde de la '
      'tarjeta de abajo.',
    );
    expect(cuerpo.toLowerCase(), isNot(contains('cetosis')));
  });

  group('A2 — Reloj: "Meta cumplida" a partir de la meta', () {
    testWidgets('tope 14:10 a 14 h no anuncia 18 horas', (tester) async {
      await tester.pumpWidget(
          _hero(_stateAt(const Duration(hours: 14), protocolo: '14:10')));
      expect(find.text('Meta cumplida'), findsOneWidget);
      expect(find.textContaining('Llegas a'), findsNothing);
      expect(_vozDelReloj(tester),
          'Ayuno en curso: 14 horas 0 minutos. Meta cumplida');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('tope 14:10 a 13 h anuncia la meta, no las 18 horas (B1)',
        (tester) async {
      // Antes de la ampliación 2 decía "Llegas a 18 horas en 5h 0m": un hito
      // que quien tiene 14:10 no va a alcanzar.
      await tester.pumpWidget(
          _hero(_stateAt(const Duration(hours: 13), protocolo: '14:10')));
      expect(find.text('Llegas a tu meta en 1h 0m'), findsOneWidget);
      expect(find.textContaining('18 horas'), findsNothing);
      expect(find.text('Meta cumplida'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('meta 16 h a 19 h y a 25 h: "Meta cumplida"', (tester) async {
      for (final h in [19, 25]) {
        await tester.pumpWidget(_hero(_stateAt(Duration(hours: h))));
        expect(find.text('Meta cumplida'), findsOneWidget, reason: '$h h');
        expect(find.textContaining('Llegas a'), findsNothing, reason: '$h h');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('meta 20 h a 19 h anuncia la meta, no las 24 horas (B1)',
        (tester) async {
      await tester.pumpWidget(
          _hero(_stateAt(const Duration(hours: 19), protocolo: '20:4')));
      expect(find.text('Llegas a tu meta en 1h 0m'), findsOneWidget);
      expect(find.textContaining('24 horas'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('A3 — alerta de Hoy con fuente', () {
    test('texto exacto y cita Gu 2020 que resuelve', () {
      final alerta = FastingState(nearSleepWarning: true).metabolicAlert;
      expect(
        alerta,
        'Faltan menos de 3 horas para dormir: buen momento para cerrar tu '
        'ventana de comida. Cenar muy cerca de dormir empeora la glucosa de '
        'la noche. · Gu, 2020',
      );
      final cita = alerta!.split(' · ').last;
      expect(ScientificSources.unresolvedSegments(cita), isEmpty);
      expect(
          ScientificSources.resolve(cita), contains(ScientificSources.gu2020));
      expect(alerta.toLowerCase(), isNot(contains('reparación')));
    });

    test('sin aviso de sueño o con ayuno activo no hay alerta', () {
      expect(FastingState().metabolicAlert, isNull);
      expect(
          FastingState(nearSleepWarning: true, isActive: true).metabolicAlert,
          isNull);
    });
  });

  testWidgets('A4 — leyenda del Reloj sin voseo', (tester) async {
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
    expect(find.textContaining('Tú solo sigue con tu día.'), findsOneWidget);
    expect(find.textContaining('segui'), findsNothing);
  });

  test('A5 — beneficios del diálogo con matiz', () {
    final transicion =
        FastingBenefits.benefitsFor(FastingPhase.transition, const Duration());
    expect(transicion, contains('Tu cuerpo va usando más grasa como energía'));
    expect(transicion,
        isNot(contains('Tu cuerpo empieza a usar más grasa como energía')));
    final fat =
        FastingBenefits.benefitsFor(FastingPhase.fatBurning, const Duration());
    expect(
        fat,
        contains('Es probable que la grasa ya sea una de tus principales '
            'fuentes de energía'));
    expect(
        fat, isNot(contains('La grasa es ya una fuente principal de energía')));
  });

  group('A6 — pie del onboarding', () {
    for (final p in ['14:10', '16:8', '18:6', '20:4']) {
      testWidgets('$p no promete avisos en cada hito', (tester) async {
        tester.view.physicalSize = const Size(1080, 3200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: IntroInsightStep(isDark: true, protocol: p)),
        ));
        await tester.pumpAndSettle();
        final pie = tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data ?? '')
            .firstWhere((x) => x.startsWith('Estos eventos'));
        expect(pie, isNot(contains('en cada hito')));
        if (p == '14:10' || p == '16:8') {
          expect(
              pie, contains('Elena puede avisarte cuando llegues a tu meta.'));
        }
      });
    }
  });

  group('A7 — "Anton, 2018" resuelve y "Anton, 2019" no', () {
    test('catálogo', () {
      expect(ScientificSources.anton2018.matchTerms, ['anton 2018']);
      expect(ScientificSources.resolveSegment('Anton, 2018 — Obesity'),
          [ScientificSources.anton2018]);
      expect(ScientificSources.resolveSegment('Anton, 2018'),
          [ScientificSources.anton2018]);
      expect(ScientificSources.resolveSegment('Anton, 2019'), isEmpty);
      expect(ScientificSources.resolveSegment('Anton'), isEmpty);
    });
  });

  group('Auditoría — subtítulo del Reloj a escala 3,1 con reloj de 327 pt', () {
    testWidgets('sin desborde y a 14 pt o más', (tester) async {
      await tester.pumpWidget(_hero(
          _stateAt(const Duration(hours: 2, minutes: 5)),
          size: 327,
          textScale: 3.1));
      expect(tester.takeException(), isNull);
      final t = tester.widget<Text>(find.text('Llegas a 12 horas en 9h 55m'));
      expect(t.style!.fontSize, greaterThanOrEqualTo(14));
      expect(t.overflow, isNot(TextOverflow.ellipsis));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('"Meta cumplida" también cabe a escala 3,1', (tester) async {
      await tester.pumpWidget(_hero(
          _stateAt(const Duration(hours: 14), protocolo: '14:10'),
          size: 327,
          textScale: 3.1));
      expect(tester.takeException(), isNull);
      expect(find.text('Meta cumplida'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
