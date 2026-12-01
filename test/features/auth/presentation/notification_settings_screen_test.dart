// SPEC-314: pruebas de Perfil › Avisos (NotificationSettingsScreen).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:elena_app/src/core/providers/notification_provider.dart';
import 'package:elena_app/src/core/services/notification_policy.dart';
import 'package:elena_app/src/features/auth/presentation/notification_settings_screen.dart';

/// Doble de [NotificationSchedulerNotifier]: registra los tipos que recibe
/// `applyPolicy` y guarda la política, sin reprogramar avisos reales.
///
/// Implementa la interfaz (no extiende) para no construir el notifier real,
/// que escucha ayuno, glucosa y metas y necesitaría Firebase.
class _FakeScheduler extends StateNotifier<void>
    implements NotificationSchedulerNotifier {
  _FakeScheduler(this.calls) : super(null);

  final List<Set<NotificationKind>> calls;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<void> applyPolicy({required Set<NotificationKind> enabled}) async {
    calls.add({...enabled});
    await NotificationPolicy.save(enabled: enabled);
  }
}

const _tituloCierre = 'Cierra tu día metabólico';
const _tituloRescate = 'Tu día de ayer sigue abierto';
const _tituloVentana = 'Tu ventana de comida abrió';

const _ordenCA1 = [
  _tituloCierre,
  _tituloRescate,
  _tituloVentana,
  'Resumen de la mañana',
  'Cierre de la ventana de comida',
  'Buenas noches',
  'Ayuno de 16 horas',
  'Recordatorio de agua',
];

Future<List<Set<NotificationKind>>> _pump(
  WidgetTester tester, {
  Widget screen = const NotificationSettingsScreen(),
  Map<String, Object> prefs = const {},
  double textScale = 1.0,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  // El estado de la política es estático: se reinicia a los valores por
  // defecto y luego la pantalla llama a load().
  await NotificationPolicy.save(enabled: NotificationPolicy.defaultEnabled);
  SharedPreferences.setMockInitialValues(prefs);
  final calls = <Set<NotificationKind>>[];
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        notificationSchedulerProvider
            .overrideWith((ref) => _FakeScheduler(calls)),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return calls;
}

Map<String, Object> _prefsV2(Iterable<NotificationKind> kinds, int max) => {
      'notificationPolicy.version': 2,
      'notificationPolicy.enabledKinds': [for (final k in kinds) k.name],
      'notificationPolicy.maxPerDay': max,
    };

List<SwitchListTile> _switches(WidgetTester tester) =>
    tester.widgetList<SwitchListTile>(find.byType(SwitchListTile)).toList();

String _title(SwitchListTile s) => ((s.title) as Text).data!;

bool _isOn(WidgetTester tester, String title) =>
    _switches(tester).firstWhere((s) => _title(s) == title).value;

Future<void> _tap(WidgetTester tester, String title) async {
  final finder = find.widgetWithText(SwitchListTile, title);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('Perfil › Avisos', () {
    testWidgets('CA-1: abre con preferencias vacías', (tester) async {
      await _pump(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Notificaciones'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
      // SPEC-321 CA-5: texto de introducción, carácter por carácter.
      expect(
        find.text(
          'Elena te avisa solo lo importante. Activa los avisos que quieras '
          'recibir.',
        ),
        findsOneWidget,
      );
      final switches = _switches(tester);
      expect(switches.map(_title).toList(), _ordenCA1);
      expect(
        switches.where((s) => s.value).map(_title).toList(),
        [_tituloCierre, _tituloRescate, _tituloVentana],
      );
      // SPEC-321 CA-4: sin selector de límite.
      expect(find.text('Límite diario de avisos'), findsNothing);
      expect(find.text('Evita la sobrecarga'), findsNothing);
      expect(find.textContaining('por día'), findsNothing);
      expect(find.byType(DropdownButton<int>), findsNothing);
      // Las 5 filas existentes conservan su subtítulo.
      expect(find.text('Tus objetivos del día, al despertar'), findsOneWidget);
      expect(find.text('30 minutos antes de cerrar la cocina'), findsOneWidget);
      expect(find.text('A tu hora de dormir'), findsOneWidget);
      expect(find.text('Cuando cumples 16 h de ayuno'), findsOneWidget);
      expect(find.text('Uno solo, a mitad del día'), findsOneWidget);
    });

    test('CA-4: todo tipo de priority tiene título y subtítulo', () {
      for (final kind in NotificationPolicy.priority) {
        final copy = notificationSettingsCopy[kind];
        expect(copy, isNotNull, reason: '$kind sin texto');
        expect(copy!.$2.trim(), isNotEmpty, reason: '$kind sin título');
        expect(copy.$3.trim(), isNotEmpty, reason: '$kind sin subtítulo');
      }
    });

    testWidgets('CA-3: textos exactos de las 3 filas del ciclo',
        (tester) async {
      await _pump(tester);

      final esperado = {
        _tituloVentana: 'Cuando cumples tus horas de ayuno',
        _tituloCierre:
            'Si tu ventana de comida terminó y no has iniciado el ayuno',
        _tituloRescate: 'A la mañana siguiente, si tu día quedó sin cerrar',
      };
      for (final e in esperado.entries) {
        final fila = find.widgetWithText(SwitchListTile, e.key);
        expect(fila, findsOneWidget);
        expect(
          find.descendant(of: fila, matching: find.text(e.value)),
          findsOneWidget,
        );
      }
      final c = notificationSettingsCopy;
      expect(c[NotificationKind.cicloVentana]!.$1, Icons.lock_open_rounded);
      expect(c[NotificationKind.cicloCierre]!.$1,
          Icons.check_circle_outline_rounded);
      expect(c[NotificationKind.cicloRescate]!.$1, Icons.history_rounded);
    });

    testWidgets('CA-5: una fila sin texto se omite y se registra no fatal',
        (tester) async {
      final registros = <({Object error, bool fatal, String? reason})>[];
      final copy = {...notificationSettingsCopy}
        ..remove(NotificationKind.cicloRescate)
        ..remove(NotificationKind.agua);

      await _pump(
        tester,
        screen: NotificationSettingsScreen(
          copy: copy,
          recordError: (error, stack, {reason, bool fatal = false}) =>
              registros.add((error: error, fatal: fatal, reason: reason)),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(_switches(tester).map(_title).toList(), [
        _tituloCierre,
        _tituloVentana,
        'Resumen de la mañana',
        'Cierre de la ventana de comida',
        'Buenas noches',
        'Ayuno de 16 horas',
      ]);
      // Una llamada por tipo omitido, no fatal, solo el nombre del tipo.
      expect(registros, hasLength(2));
      expect(registros.every((r) => !r.fatal), isTrue);
      expect(
        registros.map((r) => r.error.toString()).toList(),
        ['NotificationKind.cicloRescate', 'NotificationKind.agua'],
      );
    });

    testWidgets('CA-2: abre con los 8 tipos activos', (tester) async {
      await _pump(tester, prefs: _prefsV2(NotificationKind.values, 3));

      expect(tester.takeException(), isNull);
      final switches = _switches(tester);
      expect(switches, hasLength(8));
      expect(switches.every((s) => s.value), isTrue);
    });

    testWidgets('CA-6 y CA-7: apagar y encender un aviso del ciclo',
        (tester) async {
      final calls = await _pump(tester);

      await _tap(tester, _tituloRescate);
      expect(calls, hasLength(1));
      expect(calls.single,
          {NotificationKind.cicloVentana, NotificationKind.cicloCierre});
      expect(_isOn(tester, _tituloRescate), isFalse);
      expect(NotificationPolicy.allows(312), isFalse);

      await _tap(tester, _tituloRescate);
      expect(calls, hasLength(2));
      expect(calls.last, {
        NotificationKind.cicloVentana,
        NotificationKind.cicloCierre,
        NotificationKind.cicloRescate,
      });
      expect(_isOn(tester, _tituloRescate), isTrue);
      expect(NotificationPolicy.allows(312), isTrue);
    });

    testWidgets(
        'SPEC-321 CA-1: encender un cuarto aviso lo enciende, sin mensaje',
        (tester) async {
      final calls = await _pump(tester);

      await _tap(tester, 'Resumen de la mañana');

      expect(_isOn(tester, 'Resumen de la mañana'), isTrue);
      expect(calls, hasLength(1));
      expect(calls.single, {
        NotificationKind.cicloVentana,
        NotificationKind.cicloCierre,
        NotificationKind.cicloRescate,
        NotificationKind.manana,
      });
      for (final id in [108, 310, 311, 312]) {
        expect(NotificationPolicy.allows(id), isTrue, reason: 'ID $id');
      }
      expect(find.byType(SnackBar), findsNothing);
      expect(_textosQueHablanDeLimite(tester), isEmpty);
    });

    testWidgets('SPEC-321 CA-2: se pueden encender los 8, uno por uno',
        (tester) async {
      final calls = await _pump(tester);

      const apagadas = [
        'Resumen de la mañana',
        'Cierre de la ventana de comida',
        'Buenas noches',
        'Ayuno de 16 horas',
        'Recordatorio de agua',
      ];
      for (final titulo in apagadas) {
        await _tap(tester, titulo);
      }

      expect(_switches(tester).every((s) => s.value), isTrue);
      expect(calls, hasLength(5));
      expect(calls.last, NotificationKind.values.toSet());
      for (final id in [310, 311, 312, 108, 102, 611, 203, 400]) {
        expect(NotificationPolicy.allows(id), isTrue, reason: 'ID $id');
      }
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('SPEC-321 CA-3: todos apagados, y siguen apagados al reabrir',
        (tester) async {
      final calls =
          await _pump(tester, prefs: _prefsV2(NotificationKind.values, 3));

      for (final titulo in _ordenCA1) {
        await _tap(tester, titulo);
      }

      expect(tester.takeException(), isNull);
      expect(_switches(tester).every((s) => !s.value), isTrue);
      expect(calls, hasLength(8));
      expect(calls.last, isEmpty);
      for (final id in [310, 311, 312, 108, 102, 611, 203, 400]) {
        expect(NotificationPolicy.allows(id), isFalse, reason: 'ID $id');
      }

      // Volver a abrir la pantalla: lo guardado se lee de las preferencias.
      final prefs = await SharedPreferences.getInstance();
      final guardado = <String, Object>{
        for (final k in prefs.getKeys()) k: prefs.get(k)!,
      };
      expect(guardado['notificationPolicy.enabledKinds'], isEmpty);
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, prefs: guardado);

      expect(tester.takeException(), isNull);
      expect(_switches(tester), hasLength(8));
      expect(_switches(tester).every((s) => !s.value), isTrue);
    });

    testWidgets(
        'SPEC-321 CA-9: con lo que dejó el build 92 (límite 1) se puede '
        'encender más', (tester) async {
      final calls = await _pump(
        tester,
        prefs: _prefsV2([NotificationKind.cicloCierre], 1),
      );

      expect(
        _switches(tester).where((s) => s.value).map(_title).toList(),
        [_tituloCierre],
      );
      expect(
          NotificationPolicy.allowedIdsFor(NotificationPolicy.enabled), {311});

      await _tap(tester, _tituloVentana);
      await _tap(tester, _tituloRescate);
      await _tap(tester, 'Resumen de la mañana');

      expect(calls, hasLength(3));
      expect(calls.last, {
        NotificationKind.cicloVentana,
        NotificationKind.cicloCierre,
        NotificationKind.cicloRescate,
        NotificationKind.manana,
      });
      expect(_switches(tester).where((s) => s.value), hasLength(4));
      expect(find.byType(SnackBar), findsNothing);
      expect(_textosQueHablanDeLimite(tester), isEmpty);
    });

    testWidgets('CA-11: texto grande (2,0) sin desbordes en filas del ciclo',
        (tester) async {
      await _pump(tester, textScale: 2.0);

      expect(tester.takeException(), isNull);
      for (final t in [_tituloCierre, _tituloRescate, _tituloVentana]) {
        await tester.ensureVisible(find.text(t));
        expect(find.text(t), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'SPEC-321 CA-11: texto grande (2,0), pantalla completa sin desbordes',
        (tester) async {
      await _pump(
        tester,
        prefs: _prefsV2(NotificationKind.values, 3),
        textScale: 2.0,
      );

      expect(tester.takeException(), isNull);
      final intro = find.textContaining('Elena te avisa solo lo importante');
      expect(intro, findsOneWidget);
      for (final t in _ordenCA1) {
        final fila = find.widgetWithText(SwitchListTile, t);
        await tester.ensureVisible(fila);
        await tester.pump();
        expect(fila, findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  });
}

/// Textos en pantalla que hablan de un límite de avisos (no debe haber).
List<String> _textosQueHablanDeLimite(WidgetTester tester) => [
      for (final t in tester.widgetList<Text>(find.byType(Text)))
        if ((t.data ?? '').toLowerCase().contains('límite')) t.data!,
    ];
