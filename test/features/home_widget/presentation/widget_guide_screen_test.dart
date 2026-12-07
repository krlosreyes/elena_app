// SPEC-326 — Guía "Pon a Elena en tu pantalla": textos exactos (CA-23),
// texto al doble sin desbordes y "Tu privacidad" completa (CA-18, CA-26),
// botones de al menos 44 pt, ningún texto menor de 16 pt ni con opacidad
// menor al 85 %.

import 'package:elena_app/src/features/home_widget/application/home_widget_analytics.dart';
import 'package:elena_app/src/features/home_widget/application/home_widget_providers.dart';
import 'package:elena_app/src/features/home_widget/presentation/widget_guide_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/fake_home_widget_bridge.dart';

final List<(String, Map<String, Object>?)> _events = [];

/// `nombre` o `nombre:clave=valor`: los mapas no se comparan por valor.
List<String> _shown() => [
      for (final e in _events)
        e.$2 == null
            ? e.$1
            : '${e.$1}:${e.$2!.entries.map((x) => '${x.key}=${x.value}').join(',')}',
    ];

Future<FakeHomeWidgetBridge> _pump(
  WidgetTester tester, {
  double textScale = 1.0,
}) async {
  _events.clear();
  final bridge = FakeHomeWidgetBridge();
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => const Scaffold(body: Text('PERFIL')),
        routes: [
          GoRoute(
            path: 'guia',
            builder: (_, __) => const WidgetGuideScreen(),
          ),
        ],
      ),
    ],
  );
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        homeWidgetBridgeProvider.overrideWithValue(bridge),
        homeWidgetAnalyticsProvider.overrideWithValue(HomeWidgetAnalytics(
          logEvent: (name, {params}) async => _events.add((name, params)),
          setUserProperty: (_, __) async {},
        )),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  router.push('/guia');
  await tester.pumpAndSettle();
  return bridge;
}

void main() {
  testWidgets('muestra los textos aprobados carácter por carácter (CA-23)',
      (tester) async {
    await _pump(tester);
    expect(find.text('Pon a Elena en tu pantalla'), findsOneWidget);
    expect(find.text('Así ves tu ayuno y tus metas sin abrir la app.'),
        findsOneWidget);
    expect(find.text('En tu pantalla de inicio'), findsOneWidget);

    Future<void> shown(String text) async {
      await tester.scrollUntilVisible(find.text(text), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text(text), findsOneWidget);
    }

    for (final s in WidgetGuideCopy.homeSteps) {
      await shown('${WidgetGuideCopy.homeSteps.indexOf(s) + 1}. $s');
    }
    await shown('En tu pantalla de bloqueo');
    for (final s in WidgetGuideCopy.lockSteps) {
      await shown('${WidgetGuideCopy.lockSteps.indexOf(s) + 1}. $s');
    }
    await shown('Tu privacidad');
    for (final p in WidgetGuideCopy.privacyParagraphs) {
      await shown(p);
    }
    await shown('Ya lo puse');
    await shown('Ahora no');
  });

  test('los pasos coinciden con la SPEC (8 pasos)', () {
    expect(WidgetGuideCopy.homeSteps, [
      'Mantén presionado un espacio vacío de tu pantalla de inicio.',
      'Toca Editar y luego Agregar widget.',
      'Busca Elena y elige el tamaño pequeño o el mediano.',
      'Toca Agregar widget.',
    ]);
    expect(WidgetGuideCopy.lockSteps, [
      'Con el iPhone desbloqueado, mantén presionada la pantalla de bloqueo.',
      'Toca Personalizar y luego Pantalla de bloqueo.',
      'Toca el espacio debajo de la hora.',
      'Elige Elena.',
    ]);
    expect(WidgetGuideCopy.privacyParagraphs, [
      'Lo que muestra Elena en la pantalla de bloqueo se ve aunque tu iPhone '
          'esté bloqueado. También cuando lo cargas de lado (StandBy).',
      'Si prefieres que no se vea, enciende Ocultar mis datos en la pantalla '
          'de bloqueo, en Perfil › Ajustes.',
      'Tus datos se quedan en tu iPhone. Elena no los envía a ningún lado '
          'para mostrarlos.',
    ]);
  });

  testWidgets('a texto doble no desborda y "Tu privacidad" se ve completa',
      (tester) async {
    await _pump(tester, textScale: 2.0);
    expect(tester.takeException(), isNull);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('guide-privacy')),
      300,
      scrollable: scrollable,
    );
    for (final p in WidgetGuideCopy.privacyParagraphs) {
      await tester.scrollUntilVisible(find.text(p), 150,
          scrollable: scrollable);
      expect(find.text(p), findsOneWidget);
      // El párrafo cabe en pantalla, no queda cortado.
      final rect = tester.getRect(find.text(p));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(390.0));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('ningún texto es menor de 16 pt ni con opacidad menor al 85 %',
      (tester) async {
    await _pump(tester);
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Ahora no'), 300,
        scrollable: scrollable);

    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      // Solo los textos de la guía (no el "PERFIL" de la ruta de fondo).
      if (t.data == 'PERFIL') continue;
      // Estilo efectivo (el del botón o el del tema ya mezclados).
      final paragraph = tester.renderObject<RenderParagraph>(
        find.byWidget(t),
      );
      final style = paragraph.text.style;
      expect(style?.fontSize ?? 14, greaterThanOrEqualTo(16),
          reason: '"${t.data}" mide menos de 16 pt');
      final a = style?.color?.a ?? 1.0;
      expect(a, greaterThanOrEqualTo(0.85),
          reason: '"${t.data}" tiene opacidad menor al 85 %');
    }
  });

  testWidgets('los botones miden al menos 44 pt de alto', (tester) async {
    await _pump(tester);
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Ahora no'), 300,
        scrollable: scrollable);
    for (final key in const ['guide-done', 'guide-later']) {
      expect(tester.getSize(find.byKey(ValueKey(key))).height,
          greaterThanOrEqualTo(44));
    }
  });

  testWidgets('"Ahora no" cierra la guía y vuelve a Perfil', (tester) async {
    await _pump(tester);
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('guide-later')), 300,
        scrollable: scrollable);
    await tester.ensureVisible(find.byKey(const ValueKey('guide-later')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('guide-later')));
    await tester.pumpAndSettle();
    expect(find.text('PERFIL'), findsOneWidget);
  });

  testWidgets(
      '"Ya lo puse" consulta a iOS de inmediato y vuelve a Perfil; sin widget '
      'no muestra error', (tester) async {
    final bridge = await _pump(tester);
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('guide-done')), 300,
        scrollable: scrollable);
    await tester.ensureVisible(find.byKey(const ValueKey('guide-done')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('guide-done')));
    await tester.pumpAndSettle();
    expect(find.text('PERFIL'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(bridge.supports, isTrue);
  });

  group('Analytics de la guía (CA-22)', () {
    testWidgets('al abrirla: widget_guide_shown', (tester) async {
      await _pump(tester);
      expect(_shown(), ['widget_guide_shown']);
    });

    testWidgets('"Ya lo puse": widget_guide_closed con outcome done',
        (tester) async {
      await _pump(tester);
      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('guide-done')), 300,
          scrollable: scrollable);
      await tester.ensureVisible(find.byKey(const ValueKey('guide-done')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('guide-done')));
      await tester.pumpAndSettle();
      expect(_shown().last, 'widget_guide_closed:outcome=done');
      expect(_events.where((e) => e.$1 == 'widget_guide_closed'), hasLength(1));
    });

    testWidgets('"Ahora no": outcome later', (tester) async {
      await _pump(tester);
      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('guide-later')), 300,
          scrollable: scrollable);
      await tester.ensureVisible(find.byKey(const ValueKey('guide-later')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('guide-later')));
      await tester.pumpAndSettle();
      expect(_shown().last, 'widget_guide_closed:outcome=later');
      expect(_events.where((e) => e.$1 == 'widget_guide_closed'), hasLength(1));
    });

    testWidgets('el gesto de volver también es later', (tester) async {
      await _pump(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(_shown().last, 'widget_guide_closed:outcome=later');
      expect(find.text('PERFIL'), findsOneWidget);
    });
  });
}
