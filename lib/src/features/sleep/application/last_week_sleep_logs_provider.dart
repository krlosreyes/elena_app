// SPEC-159: provider que alimenta el SleepQualityCard.
//
// Consume watchRecent(uid, limit: 7) del SleepRepository (extendido
// en SPEC-159) y delega el cálculo al SleepWeeklyComputer.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/sleep/application/sleep_weekly_computer.dart';
import 'package:elena_app/src/features/sleep/data/sleep_repository_impl.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_weekly_insight.dart';

/// Cantidad de noches de la ventana semanal del card. Coherente con
/// el resto de cards de Análisis (7 días).
const int kSleepCardLimit = 7;

final lastWeekSleepLogsProvider =
    StreamProvider.autoDispose<SleepWeeklyInsight>((ref) {
  final account = ref.watch(authStateProvider).value;
  if (account == null) {
    return Stream.value(SleepWeeklyInsight.empty());
  }
  // SPEC-331 (CA-9): una cifra por noche — el ganador de la prioridad Apple
  // Health > En cama > manual > estimado confirmado —. Antes una noche con
  // manual y Apple Health contaba dos veces en el promedio. El filtro
  // nocturno y de calidad del 17-jul (siestas y fragmentos fuera, ver
  // SleepQualityClassifier) ya viene aplicado en la resolución por noche.
  //
  // `limit` de `watchPorNoche` cuenta DOCUMENTOS y una noche puede traer
  // varios (`sleep_<día>` más `hk_*`): se leen el triple y se conservan las 7
  // noches más recientes ya resueltas, para que la tarjeta siempre promedie
  // una semana completa y no 3 o 4 noches.
  return ref
      .watch(sleepRepositoryProvider)
      .watchPorNoche(account.uid, limit: kSleepCardLimit * 3)
      .map((noches) => noches.take(kSleepCardLimit).toList())
      .map(SleepWeeklyComputer.compute);
});
