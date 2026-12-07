// SPEC-331 (ronda 4) — prueba del provider REAL `iniciosDeAyunoProvider`
// (el arnés de sueño lo reemplaza con overrideWith). Debe dar lo mismo que el
// cargador de la importación de Apple Health: el ciclo abierto y los
// últimos 14 cerrados.

import 'package:elena_app/src/features/metabolic_cycle/application/metabolic_cycle_providers.dart';
import 'package:elena_app/src/features/metabolic_cycle/domain/metabolic_cycle.dart';
import 'package:elena_app/src/features/sleep/application/inicios_de_ayuno_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

MetabolicCycle _ciclo(DateTime inicio) => MetabolicCycle.open(
      startedAt: inicio,
      fastingProtocol: '16:8',
      tzOffsetMinutes: 0,
    );

Future<List<DateTime>> _inicios({
  MetabolicCycle? abierto,
  List<MetabolicCycle> cerrados = const [],
}) async {
  final container = ProviderContainer(overrides: [
    currentMetabolicCycleProvider.overrideWith((ref) => Stream.value(abierto)),
    last14ClosedCyclesProvider.overrideWith((ref) => Stream.value(cerrados)),
  ]);
  addTearDown(container.dispose);
  container.listen(iniciosDeAyunoProvider, (_, __) {});
  await container.read(currentMetabolicCycleProvider.future);
  await container.read(last14ClosedCyclesProvider.future);
  return container.read(iniciosDeAyunoProvider);
}

void main() {
  final abierto = _ciclo(DateTime(2026, 12, 2, 21));
  final cerrados = [
    _ciclo(DateTime(2026, 12, 1, 20)),
    _ciclo(DateTime(2026, 11, 30, 19, 30)),
  ];

  test('solo ciclo abierto', () async {
    expect(await _inicios(abierto: abierto), [DateTime(2026, 12, 2, 21)]);
  });

  test('solo ciclos cerrados', () async {
    expect(await _inicios(cerrados: cerrados), [
      DateTime(2026, 12, 1, 20),
      DateTime(2026, 11, 30, 19, 30),
    ]);
  });

  test('ciclo abierto y cerrados: el abierto va primero', () async {
    expect(await _inicios(abierto: abierto, cerrados: cerrados), [
      DateTime(2026, 12, 2, 21),
      DateTime(2026, 12, 1, 20),
      DateTime(2026, 11, 30, 19, 30),
    ]);
  });

  test('ninguno: lista vacía', () async {
    expect(await _inicios(), isEmpty);
  });
}
