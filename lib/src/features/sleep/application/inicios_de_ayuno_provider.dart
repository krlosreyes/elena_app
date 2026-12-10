// SPEC-331 (ronda 3) — inicios de ayuno conocidos (= última comida de cada
// día), para calcular la brecha cena-sueño con la misma fuente que usa la
// importación de Apple Health: el ciclo abierto y los últimos 14 cerrados.
//
// Es reactivo: el notifier de sueño lo escucha y recalcula el estimado cuando
// llega un ciclo nuevo.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:elena_app/src/features/metabolic_cycle/application/metabolic_cycle_providers.dart';

final iniciosDeAyunoProvider = Provider<List<DateTime>>((ref) {
  final abierto = ref.watch(currentMetabolicCycleProvider).valueOrNull;
  final cerrados = ref.watch(last14ClosedCyclesProvider).valueOrNull;
  return [
    if (abierto != null) abierto.startedAt,
    if (cerrados != null)
      for (final c in cerrados) c.startedAt,
  ];
});
