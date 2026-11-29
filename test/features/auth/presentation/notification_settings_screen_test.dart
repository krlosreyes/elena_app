// SPEC-314: pruebas de Perfil › Avisos (NotificationSettingsScreen).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:elena_app/src/core/providers/notification_provider.dart';
import 'package:elena_app/src/core/services/notification_policy.dart';
import 'package:elena_app/src/features/auth/presentation/notification_settings_screen.dart';

/// Doble de [NotificationSchedulerNotifier]: registra los argumentos de
/// `applyPolicy` y guarda la política, sin reprogramar avisos reales.
///
/// Implementa la interfaz (no extiende) para no construir el notifier real,
/// que escucha ayuno, glucosa y metas y necesitaría Firebase.
class _FakeScheduler extends StateNotifier<void>
    implements NotificationSchedulerNotifier {
  _FakeScheduler(this.calls) : super(null);

  final List<({Set<NotificationKind> enabled, int maxPerDay})> calls;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<void> applyPolicy({
    required Set<NotificationKind> enabled,
    required int maxPerDay,
  }) async {
    calls.add((enabled: {...enabled}, maxPerDay: maxPerDay));
    await NotificationPolicy.save(enabled: enabled, maxPerDay: maxPerDay);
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

Future<List<({Set<NotificationKind> enabled, int maxPerDay})>> _pump(
  WidgetTester tester, {
  Widget screen = const NotificationSettingsScreen(),
  Map<String, Object> prefs = const {},
  double textScale = 1.0,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  // El estado de la política es estático: se reinicia a los valores por
  // defecto y luego la pantalla llama a load().
  await NotificationPolicy.save(
    enabled: NotificationPolicy.defaultEnabled,
    maxPerDay: kHardMaxPerDay,
  );
  SharedPreferences.setMockInitialValues(prefs);
  final calls = <({Set<NotificationKind> enabled, int maxPerDay})>[];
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
      expect(find.textContaining('Elena te avisa solo lo importante'),
          findsOneWidget);
      final switches = _switches(tester);
      expect(switches.map(_title).toList(), _ordenCA1);
      expect(
        switches.where((s) => s.value).map(_title).toList(),
        [_tituloCierre, _tituloRescate, _tituloVentana],
      );
      expect(find.text('Límite diario de avisos'), findsOneWidget);
      expect(find.text('3 por día'), findsOneWidget);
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
      expect(find.text('3 por día'), findsOneWidget);
    });

    testWidgets('CA-6 y CA-7: apagar y encender un aviso del ciclo',
        (tester) async {
      final calls = await _pump(tester);

      await _tap(tester, _tituloRescate);
      expect(calls, hasLength(1));
      expect(calls.single.enabled,
          {NotificationKind.cicloVentana, NotificationKind.cicloCierre});
      expect(calls.single.maxPerDay, 3);
      expect(_isOn(tester, _tituloRescate), isFalse);
      expect(NotificationPolicy.allows(312), isFalse);

      await _tap(tester, _tituloRescate);
      expect(calls, hasLength(2));
      expect(calls.last.enabled, {
        NotificationKind.cicloVentana,
        NotificationKind.cicloCierre,
        NotificationKind.cicloRescate,
      });
      expect(calls.last.maxPerDay, 3);
      expect(_isOn(tester, _tituloRescate), isTrue);
      expect(NotificationPolicy.allows(312), isTrue);
    });

    testWidgets('CA-8: límite alcanzado no llama a applyPolicy',
        (tester) async {
      final calls = await _pump(tester);

      await _tap(tester, 'Resumen de la mañana');

      expect(
        find.text('Tu límite es de 3 avisos al día. Apaga otro primero.'),
        findsOneWidget,
      );
      expect(_isOn(tester, 'Resumen de la mañana'), isFalse);
      expect(calls, isEmpty);
    });

    testWidgets('CA-9: bajar el límite a 1 deja solo el de mayor prioridad',
        (tester) async {
      final calls = await _pump(tester);

      await tester.tap(find.text('3 por día'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 por día').last);
      await tester.pumpAndSettle();

      expect(calls, hasLength(1));
      expect(calls.single.enabled, {NotificationKind.cicloCierre});
      expect(calls.single.maxPerDay, 1);
      expect(_isOn(tester, _tituloCierre), isTrue);
      expect(_isOn(tester, _tituloRescate), isFalse);
      expect(_isOn(tester, _tituloVentana), isFalse);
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
  });
}
