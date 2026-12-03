// SPEC-326 — Escritor del snapshot: solo escribe si cambió (CA-13), borra
// los datos de la cuenta sin tocar el ajuste de ocultar (CA-15) y no se cae
// si iOS falla.

import 'package:elena_app/src/features/home_widget/application/home_widget_writer.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_home_widget_bridge.dart';

WidgetSnapshot _snap({bool sleep = false}) => WidgetSnapshot(
      kind: WidgetSnapshotKind.noFast,
      metasValidUntil: DateTime(2026, 12, 4),
      goals: WidgetGoals(
        sleep: sleep,
        water: false,
        exercise: false,
        meals: false,
      ),
    );

void main() {
  late FakeHomeWidgetBridge bridge;
  late HomeWidgetWriter writer;

  setUp(() {
    bridge = FakeHomeWidgetBridge();
    writer = HomeWidgetWriter(bridge);
  });

  test('escribe y pide redibujar', () async {
    expect(await writer.write(_snap()), isTrue);
    expect(bridge.calls, ['write', 'reload']);
    expect(bridge.stored, _snap().encode());
  });

  test('no escribe si el estado no cambió (CA-13)', () async {
    await writer.write(_snap());
    expect(await writer.write(_snap()), isFalse);
    expect(bridge.writeCount, 1);
  });

  test('escribe de nuevo cuando algo cambió', () async {
    await writer.write(_snap());
    expect(await writer.write(_snap(sleep: true)), isTrue);
    expect(bridge.writeCount, 2);
  });

  test('clear borra los datos y conserva el ajuste de ocultar (CA-15)',
      () async {
    bridge.hideOnLock = true;
    await writer.write(_snap());
    await writer.clear();
    expect(bridge.stored, isNull);
    expect(bridge.hideOnLock, isTrue);
    expect(bridge.calls.last, 'reload');
  });

  test('después de clear vuelve a escribir aunque sea el mismo estado',
      () async {
    await writer.write(_snap());
    await writer.clear();
    expect(await writer.write(_snap()), isTrue);
    expect(bridge.stored, _snap().encode());
  });

  test('si iOS falla no lanza y reintenta en la próxima', () async {
    bridge.failWrites = true;
    expect(await writer.write(_snap()), isFalse);
    bridge.failWrites = false;
    expect(await writer.write(_snap()), isTrue);
  });

  test('reload solo pide redibujar', () async {
    await writer.reload();
    expect(bridge.calls, ['reload']);
  });
}
