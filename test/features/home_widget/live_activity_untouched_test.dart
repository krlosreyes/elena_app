// SPEC-326 CA-24 — La Live Activity (SPEC-235) queda fuera: ningún archivo
// nativo registra su canal, así que `LiveActivityService` sigue terminando en
// MissingPluginException, como hoy.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CA-24: ningún archivo nativo registra el canal elena/live_activity',
      () {
    final offenders = <String>[];
    for (final dir in ['ios/Runner', 'ios/ElenaWidget', 'ios/Shared']) {
      for (final f in Directory(dir)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) =>
              f.path.endsWith('.swift') ||
              f.path.endsWith('.m') ||
              f.path.endsWith('.h'))) {
        if (f.readAsStringSync().contains('elena/live_activity')) {
          offenders.add(f.path);
        }
      }
    }
    expect(offenders, isEmpty);
  });

  test('el canal del widget es distinto del de la Live Activity', () {
    final dart = File('lib/src/core/services/live_activity_service.dart')
        .readAsStringSync();
    expect(dart, contains('elena/live_activity'));
    final channel = File('lib/src/features/home_widget/data/'
            'method_channel_home_widget_bridge.dart')
        .readAsStringSync();
    expect(channel, isNot(contains('live_activity')));
  });
}
