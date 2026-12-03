// SPEC-326 — Filas de Perfil › Ajustes del widget: visibilidad (CA-20, CA-21),
// textos aprobados (CA-23, CA-26) y CA-27 (la guía solo se abre desde la fila).

import 'dart:io';

import 'package:elena_app/src/features/home_widget/application/home_widget_analytics.dart';
import 'package:elena_app/src/features/home_widget/application/home_widget_providers.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_kind.dart';
import 'package:elena_app/src/features/home_widget/presentation/widget_guide_screen.dart';
import 'package:elena_app/src/features/home_widget/presentation/widget_profile_rows.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/fake_home_widget_bridge.dart';

Future<String?> _pumpRows(
  WidgetTester tester,
  FakeHomeWidgetBridge bridge, {
  double textScale = 1.0,
}) async {
  String? pushed;
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => Scaffold(
          body: ListView(children: const [WidgetGuideRow(), HideOnLockTile()]),
        ),
      ),
      GoRoute(
        path: kWidgetGuideRoute,
        builder: (_, __) {
          pushed = kWidgetGuideRoute;
          return const Scaffold(body: Text('GUIA'));
        },
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        homeWidgetBridgeProvider.overrideWithValue(bridge),
        homeWidgetAnalyticsProvider.overrideWithValue(_quiet),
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
  await tester.pumpAndSettle();
  return pushed;
}

/// Analytics mudo: estas pruebas no miden eventos.
final _quiet = HomeWidgetAnalytics(
  logEvent: (name, {params}) async {},
  setUserProperty: (name, value) async {},
);

void main() {
  const rowKey = ValueKey('profile-row-widget-guia');

  testWidgets('iOS 16 sin widgets: se ven la fila y el ajuste', (tester) async {
    final bridge = FakeHomeWidgetBridge();
    await _pumpRows(tester, bridge);
    expect(find.byKey(rowKey), findsOneWidget);
    expect(find.text('Pon a Elena en tu pantalla'), findsOneWidget);
    expect(find.text(HideOnLockCopy.title), findsOneWidget);
    expect(find.text(HideOnLockCopy.description), findsOneWidget);
  });

  testWidgets('con un widget puesto: la fila no se ve, el ajuste sí',
      (tester) async {
    final bridge = FakeHomeWidgetBridge()
      ..installed = const InstalledWidgets(
        supported: true,
        kinds: {WidgetKind.lockCircular},
      );
    await _pumpRows(tester, bridge);
    expect(find.byKey(rowKey), findsNothing);
    expect(find.text(HideOnLockCopy.title), findsOneWidget);
  });

  testWidgets('la consulta falla: la fila se ve', (tester) async {
    final bridge = FakeHomeWidgetBridge()
      ..installed = const InstalledWidgets(supported: true, queryFailed: true);
    await _pumpRows(tester, bridge);
    expect(find.byKey(rowKey), findsOneWidget);
  });

  testWidgets('iOS 15: ni fila ni ajuste, sin errores (CA-21)', (tester) async {
    final bridge = FakeHomeWidgetBridge()
      ..installed = InstalledWidgets.unsupported;
    await _pumpRows(tester, bridge);
    expect(find.byKey(rowKey), findsNothing);
    expect(find.text(HideOnLockCopy.title), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tocar la fila abre la guía', (tester) async {
    final bridge = FakeHomeWidgetBridge();
    await _pumpRows(tester, bridge);
    await tester.tap(find.byKey(rowKey));
    await tester.pumpAndSettle();
    expect(find.text('GUIA'), findsOneWidget);
  });

  testWidgets('el interruptor parte apagado y guarda al encenderlo (CA-14)',
      (tester) async {
    final bridge = FakeHomeWidgetBridge();
    await _pumpRows(tester, bridge);
    final switchFinder = find.byKey(const ValueKey('hide-on-lock-switch'));
    expect(tester.widget<Switch>(switchFinder).value, isFalse);
    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(switchFinder).value, isTrue);
    expect(bridge.hideOnLock, isTrue);
    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(bridge.hideOnLock, isFalse);
  });

  testWidgets(
      'VoiceOver: el interruptor tiene nombre (título y descripción) y '
      'valor, y no se mezcla con las filas vecinas', (tester) async {
    final handle = tester.ensureSemantics();
    final bridge = FakeHomeWidgetBridge();
    // Como en Perfil: filas dentro de una Column, sin separación propia. Sin
    // MergeSemantics el interruptor se fundiría con "OTRA FILA".
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeWidgetBridgeProvider.overrideWithValue(bridge),
          homeWidgetAnalyticsProvider.overrideWithValue(_quiet),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [Text('OTRA FILA'), HideOnLockTile()],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final node = tester.getSemantics(
      find.byKey(const ValueKey('hide-on-lock-switch')),
    );
    expect(node.label, contains(HideOnLockCopy.title));
    expect(node.label, contains(HideOnLockCopy.description));
    expect(node.label, isNot(contains('OTRA FILA')));
    expect(
      node,
      isSemantics(
        hasToggledState: true,
        isToggled: false,
        hasTapAction: true,
      ),
    );

    // Se activa desde el elemento fusionado, como con doble toque.
    tester.semantics.tap(find.semantics.byLabel(RegExp('Ocultar mis datos')));
    await tester.pumpAndSettle();
    expect(bridge.hideOnLock, isTrue);
    handle.dispose();
  });

  testWidgets('el ajuste y su descripción no desbordan a texto doble',
      (tester) async {
    final bridge = FakeHomeWidgetBridge();
    await _pumpRows(tester, bridge, textScale: 2.0);
    expect(tester.takeException(), isNull);
    expect(find.text(HideOnLockCopy.description), findsOneWidget);
  });

  test('textos aprobados del ajuste (CA-23)', () {
    expect(HideOnLockCopy.title, 'Ocultar mis datos en la pantalla de bloqueo');
    expect(
      HideOnLockCopy.description,
      'Si está apagado, quien mire tu iPhone bloqueado puede ver tu ayuno y '
      'tus metas. Si lo enciendes, solo se verán cuando desbloquees tu iPhone.',
    );
  });

  // CA-27: la guía nunca se abre sola. En el código, la ruta de la guía solo
  // se navega desde la fila de Perfil.
  test('CA-27: solo la fila de Perfil navega a la ruta de la guía', () {
    final offenders = <String>[];
    final navigation = RegExp(
      r'(context|router|GoRouter\.of\([^)]*\))\s*\.\s*(push|go|pushNamed|goNamed|replace|pushReplacement)\s*\(\s*kWidgetGuideRoute',
    );
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final text = f.readAsStringSync();
      if (navigation.hasMatch(text)) offenders.add(f.path);
      // Cualquier otro uso del literal de la ruta fuera de su definición.
      if (text.contains("'/profile/widget-guia'") &&
          !f.path.endsWith('widget_guide_screen.dart')) {
        offenders.add('${f.path} (literal)');
      }
    }
    expect(offenders, [
      'lib/src/features/home_widget/presentation/widget_profile_rows.dart',
    ]);
  });
}
