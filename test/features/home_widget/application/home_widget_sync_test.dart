// SPEC-326 — Cuándo se escribe el widget: en cada cambio (CA-12), al pasar a
// segundo plano (CA-13), se vacía al cerrar sesión (CA-15) y nunca mezcla
// cuentas (CA-16). Sin Firebase: las entradas se simulan con un estado.

import 'dart:convert';

import 'package:elena_app/src/features/home_widget/application/home_widget_providers.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_snapshot.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_home_widget_bridge.dart';

final _fixedNow = DateTime(2026, 12, 3, 15);
final _start = DateTime(2026, 12, 3, 8);

WidgetSnapshotInputs _inputs({
  bool authKnown = true,
  String? uid = 'cuenta-a',
  bool ready = true,
  int hours = 16,
  bool fasting = true,
  DateTime? anchor,
  DateTime? cycle,
  WidgetGoals goals = WidgetGoals.none,
  WidgetProgress progress = WidgetProgress.none,
}) =>
    WidgetSnapshotInputs(
      authKnown: authKnown,
      uid: uid,
      ready: ready,
      protocolHours: hours,
      fastingActive: fasting,
      fastingAnchor: anchor ?? _start,
      cycleStartedAt: cycle ?? _start,
      goals: goals,
      progress: progress,
    );

void main() {
  late FakeHomeWidgetBridge bridge;
  late StateProvider<WidgetSnapshotInputs> source;
  late ProviderContainer container;

  Future<void> settle() => pumpEventQueue(times: 50);

  void setUpWith(WidgetSnapshotInputs initial, {String? stored}) {
    bridge = FakeHomeWidgetBridge()..stored = stored;
    source = StateProvider<WidgetSnapshotInputs>((ref) => initial);
    final syncProvider = Provider<HomeWidgetSync>((ref) {
      return HomeWidgetSync(
        ref,
        debounce: Duration.zero,
        clock: () => _fixedNow,
      )..start();
    });
    container = ProviderContainer(overrides: [
      homeWidgetBridgeProvider.overrideWithValue(bridge),
      widgetSnapshotInputsProvider.overrideWith((ref) => ref.watch(source)),
    ]);
    addTearDown(container.dispose);
    container.read(syncProvider);
    _sync = container.read(syncProvider);
  }

  void emit(WidgetSnapshotInputs next) =>
      container.read(source.notifier).state = next;

  group('cuándo se escribe', () {
    test('al tener todo cargado escribe el estado inicial', () async {
      setUpWith(_inputs());
      await settle();
      expect(bridge.writeCount, 1);
      final json = jsonDecode(bridge.stored!) as Map<String, dynamic>;
      expect(json['kind'], 'fasting');
    });

    test('mientras la app carga (ready = false) no escribe ni borra', () async {
      setUpWith(_inputs(ready: false));
      await settle();
      expect(bridge.writeCount, 0);
      expect(bridge.clearCount, 0);
    });

    test('mientras Firebase no responde no toca lo que hay escrito', () async {
      setUpWith(_inputs(authKnown: false, uid: null), stored: 'previo');
      await settle();
      expect(bridge.clearCount, 0);
      expect(bridge.stored, 'previo');
    });

    test('cada cambio (meta, ayuno, protocolo) vuelve a escribir (CA-12)',
        () async {
      setUpWith(_inputs());
      await settle();
      emit(_inputs(
        goals: const WidgetGoals(
            sleep: true, water: false, exercise: false, meals: false),
      ));
      await settle();
      expect(bridge.writeCount, 2);
      emit(_inputs(hours: 0));
      await settle();
      expect(bridge.writeCount, 3);
      expect(jsonDecode(bridge.stored!)['kind'], 'noFast');
    });

    test('un cambio que no altera el snapshot no escribe (CA-13)', () async {
      setUpWith(_inputs());
      await settle();
      // Cambia la hora de inicio de un ayuno YA terminado (no afecta a E6):
      emit(_inputs(hours: 0, anchor: _start));
      await settle();
      final before = bridge.writeCount;
      emit(_inputs(hours: 0, anchor: _start.add(const Duration(hours: 1))));
      await settle();
      expect(bridge.writeCount, before);
    });

    test('varios cambios seguidos terminan con el estado final', () async {
      setUpWith(_inputs());
      await settle();
      container.read(source.notifier).state = _inputs(hours: 18);
      container.read(source.notifier).state = _inputs(hours: 14);
      await settle();
      final last = jsonDecode(bridge.stored!) as Map<String, dynamic>;
      expect(
        last['fastTargetMs'],
        _start.add(const Duration(hours: 14)).millisecondsSinceEpoch,
      );
    });
  });

  group('segundo plano (CA-13)', () {
    test('escribe lo que falta y siempre pide redibujar', () async {
      setUpWith(_inputs(ready: false));
      await settle();
      emit(_inputs());
      // Sin esperar el debounce: la app pasa a segundo plano.
      await _sync.onPaused();
      expect(bridge.writeCount, 1);
      expect(bridge.reloadCount, greaterThanOrEqualTo(1));
    });

    test('si nada cambió no escribe pero sí pide redibujar', () async {
      setUpWith(_inputs());
      await settle();
      final writes = bridge.writeCount;
      final reloads = bridge.reloadCount;
      await _sync.onPaused();
      expect(bridge.writeCount, writes);
      expect(bridge.reloadCount, reloads + 1);
    });

    test('recalcula con la hora de ahora (medianoche de las metas)', () async {
      setUpWith(_inputs(hours: 0));
      await settle();
      final json = jsonDecode(bridge.stored!) as Map<String, dynamic>;
      expect(json['metasValidUntilMs'],
          DateTime(2026, 12, 4).millisecondsSinceEpoch);
    });
  });

  group('cierre de sesión y cambio de cuenta', () {
    test('al cerrar sesión borra los datos y conserva el ajuste (CA-15)',
        () async {
      setUpWith(_inputs());
      bridge.hideOnLock = true;
      await settle();
      expect(bridge.stored, isNotNull);
      emit(_inputs(uid: null));
      await settle();
      expect(bridge.stored, isNull);
      expect(bridge.hideOnLock, isTrue);
    });

    test('con otra cuenta, E0 hasta que se escriben sus datos (CA-16)',
        () async {
      setUpWith(_inputs(uid: 'cuenta-a'));
      await settle();
      final firstWrite = bridge.stored;

      // Entra la cuenta B: sus datos todavía no cargaron.
      emit(_inputs(uid: 'cuenta-b', ready: false, hours: 0));
      await settle();
      expect(bridge.stored, isNull, reason: 'E0: nada de la cuenta A');

      // Cargan los datos de B.
      emit(_inputs(uid: 'cuenta-b', hours: 0));
      await settle();
      expect(bridge.stored, isNotNull);
      expect(bridge.stored, isNot(firstWrite));
      expect(jsonDecode(bridge.stored!)['kind'], 'noFast');
    });

    test('un cambio de cuenta cancela la escritura pendiente de la anterior',
        () async {
      setUpWith(_inputs(uid: 'cuenta-a'));
      // Sin esperar: cambia de cuenta antes de que se escriba.
      emit(_inputs(uid: 'cuenta-b', ready: false));
      await settle();
      expect(bridge.stored, isNull);
    });
  });

  group('avance por pilar (V4, CA-V4-6, CA-V4-15)', () {
    const base = WidgetProgress(
      sleep: WidgetPillarAmount(cur: 480, goal: 480, estimated: true),
      water: WidgetPillarAmount(cur: 0, goal: 2500),
      exercise: WidgetPillarAmount(cur: 0, goal: 20),
      meals: WidgetPillarAmount(cur: 0, goal: 2),
    );

    WidgetProgress withWater(int ml) => WidgetProgress(
          sleep: base.sleep,
          water: WidgetPillarAmount(cur: ml, goal: 2500),
          exercise: base.exercise,
          meals: base.meals,
        );

    test('sumar agua, ejercicio o comida reescribe', () async {
      setUpWith(_inputs(progress: base));
      await settle();
      expect(bridge.writeCount, 1);
      emit(_inputs(progress: withWater(250)));
      await settle();
      expect(bridge.writeCount, 2);
      expect(jsonDecode(bridge.stored!)['progress']['water']['cur'], 250);
      emit(_inputs(
        progress: WidgetProgress(
          sleep: base.sleep,
          water: withWater(250).water,
          exercise: const WidgetPillarAmount(cur: 10, goal: 20),
          meals: base.meals,
        ),
      ));
      await settle();
      expect(bridge.writeCount, 3);
      emit(_inputs(
        progress: WidgetProgress(
          sleep: base.sleep,
          water: withWater(250).water,
          exercise: const WidgetPillarAmount(cur: 10, goal: 20),
          meals: const WidgetPillarAmount(cur: 1, goal: 2),
        ),
      ));
      await settle();
      expect(bridge.writeCount, 4);
    });

    test('pasar de estimado sin confirmar a confirmado reescribe', () async {
      setUpWith(_inputs(progress: base));
      await settle();
      expect(jsonDecode(bridge.stored!)['progress']['sleep']['est'], true);
      emit(_inputs(
        progress: WidgetProgress(
          sleep: const WidgetPillarAmount(cur: 480, goal: 480),
          water: base.water,
          exercise: base.exercise,
          meals: base.meals,
        ),
        goals: const WidgetGoals(
            sleep: true, water: false, exercise: false, meals: false),
      ));
      await settle();
      expect(bridge.writeCount, 2);
      final sleep = jsonDecode(bridge.stored!)['progress']['sleep'] as Map;
      expect(sleep.containsKey('est'), isFalse);
    });

    test('repetir el mismo valor no reescribe (CA-13)', () async {
      setUpWith(_inputs(progress: base));
      await settle();
      emit(_inputs(progress: withWater(0)));
      await settle();
      expect(bridge.writeCount, 1);
    });

    test('cerrar sesión borra todo, incluido progress (CA-V4-15)', () async {
      setUpWith(_inputs(progress: base));
      await settle();
      expect(bridge.stored, contains('progress'));
      emit(_inputs(uid: null, progress: base));
      await settle();
      expect(bridge.stored, isNull);
    });

    test('con otra cuenta no queda progress de la anterior', () async {
      setUpWith(_inputs(uid: 'cuenta-a', progress: withWater(1250)));
      await settle();
      emit(_inputs(uid: 'cuenta-b', ready: false, progress: withWater(1250)));
      await settle();
      expect(bridge.stored, isNull);
    });
  });

  group('contenido (CA-17)', () {
    test('lo escrito solo tiene campos permitidos', () async {
      setUpWith(_inputs(
        goals: const WidgetGoals(
            sleep: true, water: true, exercise: true, meals: true),
        progress: const WidgetProgress(
          sleep: WidgetPillarAmount(cur: 480, goal: 480, estimated: true),
          water: WidgetPillarAmount(cur: 2500, goal: 2500),
          exercise: WidgetPillarAmount(cur: 20, goal: 20),
          meals: WidgetPillarAmount(cur: 2, goal: 2),
        ),
      ));
      await settle();
      final json = jsonDecode(bridge.stored!) as Map<String, dynamic>;
      expect(WidgetSnapshot.allowedKeys.containsAll(json.keys), isTrue);
      final progress = json['progress'] as Map<String, dynamic>;
      expect(WidgetProgress.pillarKeys.containsAll(progress.keys), isTrue);
      for (final v in progress.values) {
        expect(WidgetPillarAmount.progressKeys.containsAll((v as Map).keys),
            isTrue);
      }
      expect(bridge.stored, isNot(contains('cuenta-a')),
          reason: 'el uid nunca va al widget');
    });
  });
}

late HomeWidgetSync _sync;
