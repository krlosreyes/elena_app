// SPEC-331: montaje compartido de las pruebas de sueño con el notifier REAL.
//
// - `FakeSleepDataSource`: Firestore en memoria. Guarda los mapas que genera
//   `SleepLogMapper.toMap` y emite la lista ordenada por `wokeUp` desc, igual
//   que la consulta real. Registra cada escritura para comprobar CA-4 y CA-12.
// - `FakeAppState`: el aviso "¿Ya despertaste?" confirmado por día (SPEC-228).
// - `SleepHarness`: ProviderContainer con usuario, ayuno, pulso y repositorio
//   sustituidos; sin Firebase.

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:elena_app/src/core/data/app_state_repository.dart';
import 'package:elena_app/src/core/providers/ticker_providers.dart';
import 'package:elena_app/src/features/auth/domain/app_account.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/coaching/application/coaching_completion_service.dart';
import 'package:elena_app/src/features/fasting/application/fasting_notifier.dart';
import 'package:elena_app/src/features/sleep/application/inicios_de_ayuno_provider.dart';
import 'package:elena_app/src/features/sleep/application/sleep_notifier.dart';
import 'package:elena_app/src/features/sleep/data/sleep_repository_impl.dart';
import 'package:elena_app/src/features/sleep/data/sources/sleep_data_source.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Firestore en memoria para `sleep_history`.
class FakeSleepDataSource implements SleepDataSource {
  final Map<String, Map<String, dynamic>> docs = {};
  final _controller =
      StreamController<List<Map<String, dynamic>>>.broadcast(sync: true);

  /// Cada `persist` en orden de llegada (id).
  final List<String> escrituras = [];
  final List<String> borrados = [];

  @override
  Stream<Map<String, dynamic>?> streamLatest(String userId) =>
      const Stream.empty();

  List<Map<String, dynamic>> _snapshot(int limit) {
    final lista = docs.entries
        .map((e) => <String, dynamic>{...e.value, '__docId': e.key})
        .toList()
      ..sort((a, b) => (b['wokeUp'] as Timestamp)
          .toDate()
          .compareTo((a['wokeUp'] as Timestamp).toDate()));
    return lista.take(limit).toList();
  }

  @override
  Stream<List<Map<String, dynamic>>> streamRecent({
    required String userId,
    required int limit,
  }) async* {
    yield _snapshot(limit);
    yield* _controller.stream.map((_) => _snapshot(limit));
  }

  @override
  Future<void> persist({
    required String userId,
    required String docId,
    required Map<String, dynamic> data,
  }) async {
    escrituras.add(docId);
    docs[docId] = Map<String, dynamic>.from(data);
    _controller.add(const []);
  }

  @override
  Future<void> deleteDoc({
    required String userId,
    required String docId,
  }) async {
    borrados.add(docId);
    docs.remove(docId);
    _controller.add(const []);
  }

  @override
  Future<Map<String, dynamic>?> fetchById({
    required String userId,
    required String docId,
  }) async {
    final d = docs[docId];
    if (d == null) return null;
    return {...d, '__docId': docId};
  }

  /// Siembra un documento como lo dejaría Firestore (sin pasar por `persist`).
  void sembrar(
    String id, {
    required DateTime fellAsleep,
    required DateTime wokeUp,
    String? source,
    int? subjectiveQuality,
    int? latencia,
    int? despertares,
    DateTime? lastMeal,
    Map<String, dynamic>? stages,
  }) {
    docs[id] = {
      'fellAsleep': Timestamp.fromDate(fellAsleep),
      'wokeUp': Timestamp.fromDate(wokeUp),
      'lastMealTime': Timestamp.fromDate(
          lastMeal ?? fellAsleep.subtract(const Duration(hours: 4))),
      if (source != null) 'source': source,
      if (subjectiveQuality != null) 'subjectiveQuality': subjectiveQuality,
      if (latencia != null) 'sleepLatencyMinutes': latencia,
      if (despertares != null) 'nightAwakenings': despertares,
      if (stages != null) 'stages': stages,
    };
  }

  /// Avisa a los oyentes de que cambió el contenido (lo que haría Firestore).
  void emitir() => _controller.add(const []);

  Future<void> cerrar() => _controller.close();
}

class FakeAppState extends Fake implements AppStateRepository {
  final Set<String> confirmados = {};

  @override
  Future<bool> isSleepWakeUpConfirmed(String uid, String dayKey) async =>
      confirmados.contains('$uid|$dayKey');

  @override
  void confirmSleepWakeUp(String uid, String dayKey) =>
      confirmados.add('$uid|$dayKey');
}

class _AyunoQuieto extends FastingNotifier {
  _AyunoQuieto(super.ref);

  /// Ayuno ACTIVO que empezó a [t] (= la última comida), como lo dejaría la
  /// persona al terminar de cenar.
  void ponerUltimaComida(DateTime t) =>
      state = state.copyWith(startTime: t, isActive: true);

  /// Ayuno ya roto: tras romperlo, `startTime` pasa a ser la hora de la
  /// ruptura (`confirmManualFastingEnd`) y `isActive` queda en falso.
  void ponerRuptura(DateTime t) =>
      state = state.copyWith(startTime: t, isActive: false);
}

/// Inicios de ayuno que daría el ciclo abierto y los cerrados (SPEC-331,
/// ronda 3); la prueba los cambia con [SleepHarness.ponerIniciosDeAyuno].
final _iniciosFalsos = StateProvider<List<DateTime>>((ref) => const []);

/// Notifier de sueño con el reloj fijado por la prueba (disponible desde la
/// costura `SleepNotifier.reloj()`).
class SleepConReloj extends SleepNotifier {
  SleepConReloj(super.ref, this.ahora);
  DateTime ahora;

  @override
  DateTime reloj() => ahora;
}

/// Ayuno sin Firestore, para pruebas que montan el `SleepNotifier` real (lee
/// la última comida del ayuno al calcular el estimado).
List<Override> overridesAyunoQuieto() => [
      iniciosDeAyunoProvider.overrideWith((ref) => ref.watch(_iniciosFalsos)),
      lastFastingIntervalProvider.overrideWith((ref) => Stream<Never>.empty()),
      lastCompletedFastingProvider.overrideWith((ref) => Stream<Never>.empty()),
      fastingProvider.overrideWith((ref) => _AyunoQuieto(ref)),
    ];

UserModel usuarioDeSueno({
  String id = 'u1',
  int dormirH = 22,
  int dormirM = 0,
  int despertarH = 6,
  int despertarM = 0,
}) =>
    UserModel(
      id: id,
      age: 40,
      gender: 'F',
      weight: 65,
      height: 165,
      profile: CircadianProfile(
        wakeUpTime: DateTime(2026, 1, 1, despertarH, despertarM),
        sleepTime: DateTime(2026, 1, 1, dormirH, dormirM),
      ),
    );

class SleepHarness {
  SleepHarness._(
      this.container, this.fuente, this.appState, this.pulso, this.usuario);

  final ProviderContainer container;
  final FakeSleepDataSource fuente;
  final FakeAppState appState;
  final StreamController<DateTime> pulso;
  final StreamController<UserModel?> usuario;

  SleepNotifier get notifier => container.read(sleepProvider.notifier);
  SleepState get estado => container.read(sleepProvider);

  /// Monta el arnés. [reloj] != null instala `SleepConReloj` con esa hora.
  static Future<SleepHarness> montar({
    UserModel? user,
    DateTime? reloj,
    FakeSleepDataSource? fuente,
    DateTime? ultimaComida,
    List<DateTime> iniciosDeAyuno = const [],
    DateTime? ruptura,
    List<Override> extraOverrides = const [],
  }) async {
    final src = fuente ?? FakeSleepDataSource();
    final app = FakeAppState();
    // ignore: close_sinks
    final pulso = StreamController<DateTime>.broadcast();
    // ignore: close_sinks
    final usuario = StreamController<UserModel?>.broadcast();
    final u = user ?? usuarioDeSueno();
    final container = ProviderContainer(overrides: [
      authStateProvider.overrideWith((ref) => Stream.value(AppAccount(
            uid: u.id,
            email: 'prueba@example.com',
            profileStatus: AppProfileStatus.completeProfile,
          ))),
      currentUserStreamProvider.overrideWith((ref) async* {
        yield u;
        yield* usuario.stream;
      }),
      ...overridesAyunoQuieto(),
      metabolicPulseProvider.overrideWith((ref) => pulso.stream),
      sleepRepositoryProvider
          .overrideWithValue(SleepRepositoryImpl(source: src)),
      appStateRepositoryProvider.overrideWithValue(app),
      coachingCompletionProvider
          .overrideWithValue(CoachingCompletionService(onCompleted: (_) {})),
      if (reloj != null)
        sleepProvider.overrideWith((ref) => SleepConReloj(ref, reloj)),
      ...extraOverrides,
    ]);
    container.listen(authStateProvider, (_, __) {});
    container.listen(currentUserStreamProvider, (_, __) {});
    container.listen(metabolicPulseProvider, (_, __) {});
    container.listen(sleepProvider, (_, __) {});
    final h = SleepHarness._(container, src, app, pulso, usuario);
    await h.asentar();
    if (ultimaComida != null) {
      (container.read(fastingProvider.notifier) as _AyunoQuieto)
          .ponerUltimaComida(ultimaComida);
      await h.asentar();
    }
    if (iniciosDeAyuno.isNotEmpty) h.ponerIniciosDeAyuno(iniciosDeAyuno);
    if (ruptura != null) h.romperAyuno(ruptura);
    if (iniciosDeAyuno.isNotEmpty || ruptura != null) await h.asentar();
    return h;
  }

  /// Cambia los inicios de ayuno que ve el notifier (ciclo abierto + cerrados).
  void ponerIniciosDeAyuno(List<DateTime> inicios) =>
      container.read(_iniciosFalsos.notifier).state = inicios;

  /// La persona rompe el ayuno a [t]: `startTime` = [t], ayuno inactivo.
  void romperAyuno(DateTime t) =>
      (container.read(fastingProvider.notifier) as _AyunoQuieto)
          .ponerRuptura(t);

  /// Deja correr los microtareas pendientes (streams sincrónicos y asincrónicos).
  Future<void> asentar() async {
    for (var i = 0; i < 6; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> cerrar() async {
    container.dispose();
    await pulso.close();
    await usuario.close();
    await fuente.cerrar();
  }
}
