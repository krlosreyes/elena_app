// SPEC-326 — Puente por canal: traduce las familias de WidgetKit, falla con
// seguridad y no hace nada fuera de iOS.

import 'package:elena_app/src/features/home_widget/data/method_channel_home_widget_bridge.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_kind.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(MethodChannelHomeWidgetBridge.channelName);
  final calls = <MethodCall>[];

  MethodChannelHomeWidgetBridge bridge({
    bool ios = true,
    Duration timeout = const Duration(milliseconds: 50),
  }) =>
      MethodChannelHomeWidgetBridge(
        channel: channel,
        isIOS: ios,
        queryTimeout: timeout,
      );

  void handle(Future<Object?> Function(MethodCall) h) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) {
      calls.add(call);
      return h(call);
    });
  }

  setUp(calls.clear);
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('el nombre del canal es el acordado con Swift', () {
    expect(MethodChannelHomeWidgetBridge.channelName,
        'com.metamorfosis.elena/home_widget');
  });

  test('traduce las familias puestas a los cuatro tipos', () async {
    handle((c) async => switch (c.method) {
          'supportsWidgets' => true,
          'installedFamilies' => [
              'accessoryRectangular',
              'systemSmall',
              'systemMedium',
              'systemLarge', // no es de Elena: se ignora
            ],
          _ => null,
        });
    final r = await bridge().installedWidgets();
    expect(r.supported, isTrue);
    expect(r.queryFailed, isFalse);
    expect(r.kinds, {
      WidgetKind.lockRect,
      WidgetKind.homeSmall,
      WidgetKind.homeMedium,
    });
  });

  test('sin widgets puestos: conjunto vacío, sin fallo', () async {
    handle((c) async => switch (c.method) {
          'supportsWidgets' => true,
          'installedFamilies' => <String>[],
          _ => null,
        });
    final r = await bridge().installedWidgets();
    expect(r.kinds, isEmpty);
    expect(r.queryFailed, isFalse);
  });

  test('iOS 15: no soportado y ni siquiera pregunta por los widgets', () async {
    handle((c) async => c.method == 'supportsWidgets' ? false : null);
    final r = await bridge().installedWidgets();
    expect(r.supported, isFalse);
    expect(calls.map((c) => c.method), ['supportsWidgets']);
  });

  test('error de iOS: queryFailed (la fila se muestra)', () async {
    handle((c) async {
      if (c.method == 'supportsWidgets') return true;
      throw PlatformException(code: 'error');
    });
    final r = await bridge().installedWidgets();
    expect(r.supported, isTrue);
    expect(r.queryFailed, isTrue);
  });

  test('iOS no responde a tiempo: queryFailed', () async {
    handle((c) async {
      if (c.method == 'supportsWidgets') return true;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return <String>[];
    });
    final r = await bridge().installedWidgets();
    expect(r.queryFailed, isTrue);
  });

  test('canal sin registrar: no soportado, sin lanzar', () async {
    expect(await bridge().supportsWidgets(), isFalse);
    expect((await bridge().installedWidgets()).supported, isFalse);
    expect(await bridge().getHideOnLock(), isFalse);
  });

  test('fuera de iOS todo es no-op', () async {
    handle((c) async => true);
    final b = bridge(ios: false);
    expect(await b.supportsWidgets(), isFalse);
    await b.write('{}');
    await b.clear();
    await b.reload();
    await b.setHideOnLock(true);
    expect((await b.installedWidgets()).supported, isFalse);
    expect(calls, isEmpty);
  });

  test('write, clear, reload y ajuste usan los nombres acordados', () async {
    handle((c) async => null);
    final b = bridge();
    await b.write('{"v":1}');
    await b.clear();
    await b.reload();
    await b.setHideOnLock(true);
    expect(calls.map((c) => c.method),
        ['write', 'clear', 'reload', 'setHideOnLock']);
    expect(calls.first.arguments, {'json': '{"v":1}'});
    expect(calls.last.arguments, {'value': true});
  });
}
