import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:elena_app/src/core/analytics/analytics_events.dart';
import 'package:elena_app/src/core/providers/ticker_providers.dart';
import 'package:elena_app/src/core/orchestrator/biological_phases.dart';
import 'package:elena_app/src/core/data/app_state_repository.dart';
import 'package:elena_app/src/core/services/analytics_service.dart';
import 'package:elena_app/src/core/services/app_logger.dart';
import 'package:elena_app/src/features/coaching/application/coaching_completion_service.dart';
import 'package:elena_app/src/core/services/day_boundary_resolver.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/fasting/application/fasting_notifier.dart';
import 'package:elena_app/src/features/sleep/data/sleep_repository_impl.dart';
import 'package:elena_app/src/features/metabolic_cycle/application/metabolic_cycle_providers.dart';
import 'package:elena_app/src/features/metabolic_cycle/domain/metabolic_cycle.dart';
import '../domain/sleep_log.dart';
import '../domain/sleep_night_priority.dart';
import '../domain/sleep_profile_estimate.dart';
import '../domain/ultima_comida_antes_de_dormir.dart';
import 'inicios_de_ayuno_provider.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';

/// CLASE DE ESTADO (El contrato que el compilador no encontraba)
class SleepState {
  /// El sueño que vale ahora (SPEC-331): el ganador de la noche más reciente
  /// según la prioridad Apple Health > "En cama" > manual > estimado, o el
  /// estimado del perfil si esa noche no tiene ningún dato.
  final SleepLog? lastLog;

  /// SPEC-331 (P4): `true` cuando [lastLog] es el estimado del perfil que la
  /// persona NO confirmó. Se muestra en el pilar y entra al IMR, pero no
  /// cuenta para la racha, el puntaje del día ni el cierre del día: para eso
  /// se lee [countedLog].
  final bool isEstimateUnconfirmed;
  final bool isSleepMode;
  final bool isSaving;
  final bool isWaitingForWakeUp;

  SleepState({
    this.lastLog,
    this.isEstimateUnconfirmed = false,
    this.isSleepMode = false,
    this.isSaving = false,
    this.isWaitingForWakeUp = false,
  });

  /// El sueño que cuenta para racha, puntaje del día y cierre del día:
  /// [lastLog] salvo que sea un estimado sin confirmar (P4, CA-10/CA-11).
  SleepLog? get countedLog => isEstimateUnconfirmed ? null : lastLog;

  SleepState copyWith({
    SleepLog? lastLog,
    bool? isEstimateUnconfirmed,
    bool? isSleepMode,
    bool? isSaving,
    bool? isWaitingForWakeUp,
  }) {
    return SleepState(
      lastLog: lastLog ?? this.lastLog,
      isEstimateUnconfirmed:
          isEstimateUnconfirmed ?? this.isEstimateUnconfirmed,
      isSleepMode: isSleepMode ?? this.isSleepMode,
      isSaving: isSaving ?? this.isSaving,
      isWaitingForWakeUp: isWaitingForWakeUp ?? this.isWaitingForWakeUp,
    );
  }
}

class SleepNotifier extends StateNotifier<SleepState> {
  final Ref _ref;
  // SPEC-194 (2026-06-06): la confirmación del overlay "¿Ya despertaste?"
  // se persiste en SharedPreferences por (userId, díaCalendárico). Antes
  // era una variable de instancia que se reseteaba a `false` en cada
  // cold start, causando que el overlay reapareciera cada vez que Carlos
  // abría la app. El overlay es UI legítima (SPEC-191 §9), pero debe
  // mostrarse UNA sola vez por día.
  StreamSubscription? _sleepSubscription;

  // 17-jul: bulletproofing del stream de sueño (Carlos: "sueño sigue
  // sin actualizar"). `onDone` re-suscribe, pero Firestore NO garantiza
  // que todo error termine el stream con `onDone` — algunos errores
  // (p.ej. permission-denied transitorio por refresh de token, ver
  // feedback_appcheck_watchsince_bugs) pueden dejar el stream "vivo"
  // para Dart pero mudo para siempre. Este timer reintenta activamente
  // tras un breve delay en vez de depender solo de `onDone`.
  Timer? _reconnectTimer;

  /// SPEC-331: ganador de la noche guardada más reciente (lo que emite el
  /// repositorio, o el guardado optimista de este notifier). El estado que ve
  /// la app (`state.lastLog`) lo combina con el estimado del perfil.
  SleepLog? _guardado;

  /// SPEC-331: horario del onboarding de la cuenta actual (`null` sin sesión).
  HorarioDeSueno? _horario;

  SleepNotifier(this._ref) : super(SleepState()) {
    _init();
  }

  /// Hora actual. Las pruebas la sobrescriben para fijar el reloj (SPEC-331);
  /// en producción es `DateTime.now()`.
  DateTime reloj() => DateTime.now();

  /// Clave por día calendárico para el flag de wake-up.
  /// SPEC-228: persiste en Firestore (users/{uid}/app_state/sleep_wakeup)
  /// para que el overlay "¿Ya despertaste?" se muestre una sola vez por día
  /// en CUALQUIER device del mismo usuario.
  static String _dayKey(DateTime dayAnchor) =>
      DayBoundaryResolver.dayKeyIso(dayAnchor);

  Future<bool> _isWakeUpConfirmedFor(String userId, DateTime dayAnchor) {
    return _ref
        .read(appStateRepositoryProvider)
        .isSleepWakeUpConfirmed(userId, _dayKey(dayAnchor));
  }

  Future<void> _markWakeUpConfirmed(String userId, DateTime dayAnchor) async {
    _ref
        .read(appStateRepositoryProvider)
        .confirmSleepWakeUp(userId, _dayKey(dayAnchor));
  }

  void _init() {
    _ref.listen<AsyncValue<UserModel?>>(currentUserStreamProvider,
        (previous, next) {
      next.whenData((user) {
        if (user != null) {
          _horario = _horarioDe(user);
          _initSleepSubscription(user.id);
          _recalcular();
        } else {
          // SPEC-11: Usuario cerró sesión — cancelar suscripción activa y
          // limpiar el estado para que el próximo usuario vea datos en blanco.
          _reconnectTimer?.cancel();
          _reconnectTimer = null;
          _sleepSubscription?.cancel();
          _sleepSubscription = null;
          _guardado = null;
          _horario = null;
          if (mounted) state = SleepState();
        }
      });
    }, fireImmediately: true);

    // SPEC-331: el estimado aparece solo cuando pasa la hora de despertar del
    // perfil; el pulso (10 s) lo recalcula sin escribir nada.
    _ref.listen<AsyncValue<DateTime>>(
      metabolicPulseProvider,
      (_, __) => _recalcular(),
    );
    // SPEC-331 (ronda 3): un ciclo nuevo cambia la última comida del estimado.
    _ref.listen<List<DateTime>>(
      iniciosDeAyunoProvider,
      (_, __) => _recalcular(),
    );
  }

  /// Inicios de ayuno conocidos: los ciclos (la misma fuente que usa la
  /// importación de Apple Health) y, si hay un ayuno ACTIVO, su inicio. Con el
  /// ayuno roto, `startTime` es la hora de la ruptura y NO es una comida de la
  /// noche, así que solo cuenta mientras el ayuno sigue activo.
  List<DateTime> _iniciosDeAyuno() {
    final ayuno = _ref.read(fastingProvider);
    final inicio = ayuno.startTime;
    return [
      ..._ref.read(iniciosDeAyunoProvider),
      if (ayuno.isActive && inicio != null) inicio,
    ];
  }

  static HorarioDeSueno _horarioDe(UserModel user) => HorarioDeSueno(
        dormirHora: user.profile.sleepTime.hour,
        dormirMinuto: user.profile.sleepTime.minute,
        despertarHora: user.profile.wakeUpTime.hour,
        despertarMinuto: user.profile.wakeUpTime.minute,
      );

  static bool _mismoSueno(SleepLog? a, SleepLog? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null) return false;
    return a.id == b.id &&
        a.fellAsleep == b.fellAsleep &&
        a.wokeUp == b.wokeUp &&
        a.lastMealTime == b.lastMealTime &&
        a.source == b.source &&
        a.subjectiveQuality == b.subjectiveQuality &&
        a.sleepLatencyMinutes == b.sleepLatencyMinutes &&
        a.nightAwakenings == b.nightAwakenings &&
        a.stages == b.stages &&
        a.duration == b.duration;
  }

  /// SPEC-331: combina lo guardado con el estimado del perfil y publica el
  /// sueño vigente. Idempotente: no escribe en Firestore y no cambia el
  /// estado si el resultado es el mismo (CA-4, CA-12).
  void _recalcular() {
    if (!mounted) return;
    final horario = _horario;
    // La última comida sale de la misma regla que Apple Health, el toque y el
    // registro manual (`ultimaComidaAntesDeDormir`); así el IMR no cambia al
    // confirmar ni al llegar el dato del reloj con los mismos datos.
    final estimado = horario == null
        ? null
        : estimadoDelPerfil(
            horario: horario,
            now: reloj(),
            iniciosDeAyuno: _iniciosDeAyuno(),
          );
    final vigente = suenoVigente(guardado: _guardado, estimado: estimado);
    final sinConfirmar = vigente?.estimadoSinConfirmar ?? false;
    if (_mismoSueno(state.lastLog, vigente?.log) &&
        state.isEstimateUnconfirmed == sinConfirmar) {
      return;
    }
    state = SleepState(
      lastLog: vigente?.log,
      isEstimateUnconfirmed: sinConfirmar,
      isSleepMode: state.isSleepMode,
      isSaving: state.isSaving,
      isWaitingForWakeUp: state.isWaitingForWakeUp,
    );
  }

  void _initSleepSubscription(String userId) {
    // 17-jul: cancelar cualquier reintento pendiente antes de re-suscribir
    // — evita que un timer viejo dispare una segunda suscripción duplicada
    // sobre la que estamos por crear acá mismo.
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _sleepSubscription?.cancel();
    // SPEC-50: consumimos sleepRepositoryProvider en lugar de
    // userRepositoryProvider — Sleep ya no vive en el repo monolítico.
    // SPEC-211: onDone re-suscribe tras token refresh / reconexión Firestore.
    _sleepSubscription =
        _ref.read(sleepRepositoryProvider).watchLatest(userId).listen(
      (log) {
        _guardado = log;
        _recalcular();
      },
      onError: (Object e) {
        AppLogger.warning('[SleepNotifier] stream error (transitorio): $e');
        // 17-jul (bulletproofing, Carlos: "sueño sigue sin actualizar"):
        // antes solo se logueaba acá. `onDone` re-suscribe, pero
        // Firestore NO garantiza que todo error dispare `onDone` — si
        // no lo dispara, el stream queda "vivo" en Dart pero mudo para
        // siempre y el pilar deja de reflejar registros nuevos hasta
        // reiniciar la app. Reintentamos activamente con un pequeño
        // delay (evita martillar Firestore en loop si el error es
        // persistente, p.ej. permission-denied real).
        _scheduleReconnect(userId);
      },
      onDone: () {
        if (mounted) _initSleepSubscription(userId);
      },
    );
  }

  /// 17-jul: reintento de suscripción tras un error del stream. Delay
  /// fijo de 5s — suficiente para que un token de auth en refresh
  /// transitorio se resuelva, sin ser tan agresivo como para saturar
  /// Firestore si el error persiste (en ese caso, cada reintento vuelve
  /// a fallar y a reprogramarse, con el mismo delay entre intentos).
  void _scheduleReconnect(String userId) {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) _initSleepSubscription(userId);
    });
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    _sleepSubscription?.cancel();
    super.dispose();
  }

  /// SPEC-58 + SPEC-194: Reset diario idempotente.
  ///
  /// Limpia los flags efímeros del ciclo wake-up (`isWaitingForWakeUp`,
  /// `isSleepMode`). Conserva `lastLog` porque proviene de Firestore y
  /// representa el último sueño real registrado, sin importar el día
  /// actual. La flag persistida `wake_up_confirmed_<userId>_<dia>` NO se
  /// borra acá: la clave incluye el día, así que el día nuevo ya tiene
  /// su propia ranura.
  void resetDaily() {
    if (!mounted) return;
    state = state.copyWith(
      isSleepMode: false,
      isWaitingForWakeUp: false,
    );
  }

  // SPEC-228: método async porque el flag de wake-up ahora se lee
  // desde Firestore (cache-first). Los callers usan unawaited.
  Future<void> updateSleepConsciousness() async {
    final userAsync = _ref.read(currentUserStreamProvider);

    // NOTA: whenData() no retorna Future real; el await no espera el
    // callback interno (bug pre-existente, ver auditoría).
    userAsync.whenData((user) async {
      if (user == null) return;

      final now = reloj();

      // SPEC-191: USO LEGÍTIMO — overlay informativo. `sleepTime` y
      // `wakeUpTime` se usan SOLO para decidir si mostrar el overlay
      // "buenos días / hora de dormir" según la configuración del
      // usuario. NO definen el día metabólico (eso lo hace el ciclo).
      // Ver METABOLIC_DAY_CONSTITUTION.md §9 — Test ácido.
      final sleepTime = DateTime(now.year, now.month, now.day,
          user.profile.sleepTime.hour, user.profile.sleepTime.minute);

      final wakeTime = DateTime(now.year, now.month, now.day,
          user.profile.wakeUpTime.hour, user.profile.wakeUpTime.minute);

      // SPEC-228: el flag de wake-up se lee desde Firestore (cache-first)
      // para que sea cross-device. La latencia es mínima por el cache local
      // de Firestore SDK.
      final wakeAlreadyConfirmed = await _isWakeUpConfirmedFor(user.id, now);

      if (!mounted) return;

      // SPEC-331 (CA-7): si la noche ya tiene un dato de Apple Health o
      // escrito por la persona, no hay nada que confirmar: el aviso no sale.
      // El estimado (confirmado o no) no cuenta: es justo lo que el aviso
      // confirma.
      final guardado = _guardado;
      final nocheYaTieneDato = guardado != null &&
          fuenteDeSueno(guardado) != FuenteSueno.estimado &&
          _mismoDiaCalendario(guardado.wokeUp, now);

      // Solo mostramos el overlay si está en rango Y NO ha confirmado.
      final bool inWakeUpWindow = now.isAfter(wakeTime) &&
          now.isBefore(wakeTime.add(const Duration(hours: 4))) &&
          !wakeAlreadyConfirmed &&
          !nocheYaTieneDato;

      final isNight = now.isAfter(sleepTime) || now.isBefore(wakeTime);

      state = state.copyWith(
        isSleepMode: isNight,
        isWaitingForWakeUp: inWakeUpWindow,
      );
      // SPEC-331: al dibujar Hoy se verifica el sueño de la noche (el estimado
      // aparece al pasar la hora de despertar). No escribe nada.
      _recalcular();
    });
  }

  static bool _mismoDiaCalendario(DateTime a, DateTime b) {
    final x = a.toLocal();
    final y = b.toLocal();
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }

  /// SPEC-138: id canónico de un registro de sueño por DÍA DE ATRIBUCIÓN.
  /// El sueño se atribuye al día donde transcurre la mayor parte del intervalo
  /// (punto medio de `[fellAsleep, wokeUp]`), no al día calendario del
  /// despertar. Así un sueño 23:00→00:30 cuenta para el día que la persona
  /// vivió, no para el día nuevo. Unifica confirmManualWakeUp y saveManualSleep
  /// (reemplaza el `_dayDocId` por wokeUp de SPEC-108).
  String _attributionDocId(DateTime fellAsleep, DateTime wokeUp) =>
      'sleep_${DayBoundaryResolver.attributionDayKey(start: fellAsleep, end: wokeUp)}';

  /// SPEC-234: acepta [subjectiveQuality] (1-5) opcional del overlay
  /// "¿Cómo dormiste?". Si se provee, se persiste en el SleepLog.
  ///
  /// SPEC-331: el toque ya NO crea un registro manual con la hora del toque.
  /// Guarda el ESTIMADO CONFIRMADO de la noche (`source: estimated`, con las
  /// horas del perfil y la calidad si se eligió), de modo que Apple Health lo
  /// reemplaza cuando llega, aunque llegue después del toque (CA-5, CA-6).
  Future<void> confirmManualWakeUp({int? subjectiveQuality}) async {
    final now = reloj();
    final userAsync = _ref.read(currentUserStreamProvider);
    // SPEC-50: SleepRepository en lugar de UserRepository.
    final repo = _ref.read(sleepRepositoryProvider);

    if (state.isSaving) return;

    final user = userAsync.value;
    if (user != null && user.id.isNotEmpty) {
      // SPEC-191: USO LEGÍTIMO — el horario del perfil arma el estimado de la
      // noche. NO define el día metabólico. Ver METABOLIC_DAY_CONSTITUTION.md
      // §9 — Test ácido.
      final estimado = estimadoDelPerfil(
        horario: _horarioDe(user),
        now: now,
        iniciosDeAyuno: _iniciosDeAyuno(),
      );

      // SPEC-231 BUG-B (ampliado por SPEC-331): si la noche ya tiene un
      // registro guardado (Apple Health, manual o estimado ya confirmado) no
      // se crea otro. Se lee `_guardado` y NO `state.lastLog`: este último
      // puede ser el estimado sin confirmar de esta misma mañana, que no
      // existe en Firestore.
      final guardado = _guardado;
      if (estimado == null ||
          (guardado != null &&
              (guardado.id == estimado.id ||
                  _mismoDiaCalendario(guardado.wokeUp, now)))) {
        // SPEC-194: persistir la confirmación por (user, día calendárico).
        await _markWakeUpConfirmed(user.id, now);
        state = state.copyWith(
          isWaitingForWakeUp: false,
          isSleepMode: false,
        );
        // SPEC-331 (CA-2): la calidad marcada no se pierde si la noche ya
        // tiene Apple Health sin calidad propia: se guarda en el estimado
        // confirmado de esa noche y la lectura se la pasa al dato del reloj.
        if (estimado != null &&
            guardado != null &&
            subjectiveQuality != null &&
            guardado.subjectiveQuality == null &&
            (fuenteDeSueno(guardado) == FuenteSueno.appleHealth ||
                fuenteDeSueno(guardado) == FuenteSueno.enCama)) {
          unawaited(_guardarCalidadDelToque(
            user.id,
            estimado.copyWith(subjectiveQuality: subjectiveQuality),
          ));
        }
        AppLogger.debug(
          'confirmManualWakeUp: la noche ya tiene registro '
          '(id=${guardado?.id}), no se crea otro',
        );
        return;
      }

      final realLog = estimado.copyWith(subjectiveQuality: subjectiveQuality);

      // SPEC-206 (offline-first): la UI lee `state.lastLog`, así que el cierre
      // del sueño se refleja al instante y los writes van a la caché (sync al
      // reconectar). Antes el `await` colgaba offline → sueño nunca cerraba.
      _guardado = realLog;
      state = state.copyWith(
        isWaitingForWakeUp: false,
        isSleepMode: false,
        isSaving: false,
      );
      _recalcular();
      // SPEC-193/194: analytics (se auto-encola sin red) + coaching.
      AnalyticsService.logEvent(
        AnalyticsEvents.pillarLogged,
        params: const {AnalyticsParams.pillar: 'sleep'},
      );
      _ref.read(coachingCompletionProvider).onPillarActivity(Pillar.sleep);
      unawaited(repo.save(user.id, realLog).catchError((Object e) {
        AppLogger.error('Persistencia de sueño falló (reintenta al sync)', e);
      }));
      // SPEC-194: persistir confirmación por (user, día calendárico).
      unawaited(_markWakeUpConfirmed(user.id, now));
      AppLogger.debug('Ciclo de sueño cerrado (optimista).');
    }
  }

  /// SPEC-331 (CA-2): guarda el estimado confirmado que solo lleva la calidad
  /// del toque, salvo que ya exista un documento con ese id (por ejemplo un
  /// registro manual escondido bajo Apple Health): ese no se pisa.
  Future<void> _guardarCalidadDelToque(String uid, SleepLog portador) async {
    final repo = _ref.read(sleepRepositoryProvider);
    try {
      final existente = await repo.getById(uid, portador.id);
      if (existente != null) return;
      await repo.save(uid, portador);
    } catch (e) {
      AppLogger.error('Persistencia de la calidad del toque falló', e);
    }
  }

  Future<void> saveManualSleep({
    required TimeOfDay bedtime,
    required TimeOfDay wakeTime,
    // SPEC-71.1: metadata multidimensional opcional. Si el usuario no la
    // provee, los campos quedan null y el SleepQualityCalculator degrada
    // graciosamente usando solo la duración (mismo comportamiento previo).
    int? sleepLatencyMinutes,
    int? nightAwakenings,
    int? subjectiveQuality,
  }) async {
    final now = reloj();
    final userAsync = _ref.read(currentUserStreamProvider);
    // SPEC-50: SleepRepository en lugar de UserRepository.
    final repo = _ref.read(sleepRepositoryProvider);

    final user = userAsync.value;
    if (user == null || user.id.isEmpty) return;

    state = state.copyWith(isSaving: true);

    try {
      // 1. Construir fechas base (hoy)
      DateTime wakeTimeDt = DateTime(
          now.year, now.month, now.day, wakeTime.hour, wakeTime.minute);
      DateTime bedtimeDt =
          DateTime(now.year, now.month, now.day, bedtime.hour, bedtime.minute);

      // 2. Si la hora de dormir es mayor a la de despertar (ej: 23:00 vs 07:00),
      // asumimos que se acostó el día anterior.
      if (bedtimeDt.isAfter(wakeTimeDt)) {
        bedtimeDt = bedtimeDt.subtract(const Duration(days: 1));
      }

      final realLog = SleepLog(
        // SPEC-138: id por día de atribución (punto medio del intervalo),
        // unificado con confirmManualWakeUp.
        id: _attributionDocId(bedtimeDt, wakeTimeDt),
        fellAsleep: bedtimeDt,
        wokeUp: wakeTimeDt,
        lastMealTime: ultimaComidaAntesDeDormir(bedtimeDt, _iniciosDeAyuno()),
        sleepLatencyMinutes: sleepLatencyMinutes,
        nightAwakenings: nightAwakenings,
        subjectiveQuality: subjectiveQuality,
      );

      // SPEC-206 (offline-first): registro optimista (la UI lee state.lastLog)
      // + writes no bloqueantes. Antes el `await` colgaba offline.
      _guardado = realLog;
      state = state.copyWith(
        isSaving: false,
        isWaitingForWakeUp: false,
      );
      _recalcular();
      // SPEC-193/194: analytics (se auto-encola sin red) + coaching.
      AnalyticsService.logEvent(
        AnalyticsEvents.pillarLogged,
        params: const {AnalyticsParams.pillar: 'sleep'},
      );
      _ref.read(coachingCompletionProvider).onPillarActivity(Pillar.sleep);
      unawaited(repo.save(user.id, realLog).catchError((Object e) {
        AppLogger.error('Persistencia de sueño falló (reintenta al sync)', e);
      }));
      // SPEC-194: registrar sueño manualmente también baja el overlay.
      unawaited(_markWakeUpConfirmed(user.id, now));

      // SPEC-331: sin horas ni duración en los registros (datos de salud).
      AppLogger.debug('Registro manual de sueño guardado: ${realLog.id}');
    } catch (e, stackTrace) {
      // Errores SÍNCRONOS (construcción de fechas/log). El write ya no lanza.
      AppLogger.error('Error en saveManualSleep', e, stackTrace);
      rethrow;
    } finally {
      // SPEC-216: garantizar que isSaving vuelve a false incluso en paths
      // no capturados por el catch (excepciones futuras, early return, etc.).
      // En el happy path ya se puso a false en el copyWith de arriba;
      // el guard evita el doble setState innecesario.
      if (mounted && state.isSaving) {
        state = state.copyWith(isSaving: false);
      }
    }
  }

  /// SPEC-106: elimina el último registro de sueño persistido del
  /// usuario. Usa el id del `state.lastLog` actual. Si no hay log o
  /// ya hay una operación de guardado en curso, no-op.
  ///
  /// Tras el delete, el stream `watchLatest` re-emite y el state se
  /// actualiza con `lastLog: null` (o el siguiente log más reciente
  /// si existiera).
  Future<void> deleteLastLog() async {
    if (state.isSaving) return;
    final lastLog = state.lastLog;
    if (lastLog == null) return;
    // SPEC-331: el estimado sin confirmar no existe en Firestore; no hay nada
    // que borrar (borrar un estimado haría que reapareciera).
    if (state.isEstimateUnconfirmed) return;

    final uid = _ref.read(authStateProvider).value?.uid;
    if (uid == null) return;

    // SPEC-206 (offline-first): borrado optimista del estado local + delete no
    // bloqueante. SPEC-331: lo guardado queda vacío y `_recalcular` decide qué
    // se ve (el estimado del perfil si la noche ya terminó).
    state = SleepState(
      lastLog: null,
      isSleepMode: state.isSleepMode,
      isSaving: false,
      isWaitingForWakeUp: state.isWaitingForWakeUp,
    );
    _guardado = null;
    _recalcular();
    unawaited(
      _ref.read(sleepRepositoryProvider).delete(uid, lastLog.id).then((_) {
        AppLogger.debug('Registro de sueño eliminado: ${lastLog.id}');
      }).catchError((Object e) {
        AppLogger.error('Borrado de sueño falló (reintenta al sincronizar)', e);
      }),
    );
  }
}

final sleepProvider = StateNotifierProvider<SleepNotifier, SleepState>((ref) {
  return SleepNotifier(ref);
});

// ────────────────────────────────────────────────────────────────────────
// SPEC-175 (2026-06-04): provider derivado cycle-aware del sueño.
//
// Sleep es un dato ÚNICO por noche, no múltiple como exercise/hydration/
// nutrition (donde los notifiers se re-suscriben a `watchSince(cycle.startedAt)`).
// El `SleepNotifier` mantiene `state.lastLog` como el último sleep
// histórico (necesario para detectar duplicados en `confirmManualWakeUp`),
// y este provider derivado expone el `SleepLog?` que pertenece al ciclo
// abierto — null cuando el sleep es de un ciclo anterior.
//
// SPEC-188 v2 (2026-06-05, Carlos): el día metabólico es 100% event-
// driven. CERO referencia al reloj. El sleep pertenece al ciclo
// metabólico si y solo si `wokeUp >= cycle.startedAt`.
//
// Sin gracia previa, sin ventana de 18h, sin reloj. El sleep que
// ocurrió ANTES del inicio del ciclo pertenece al ciclo previo (ya
// cerrado) — el feedback de ese ciclo cerrado lo refleja. El ciclo
// nuevo arranca limpio.
//
// Modelo canon (METABOLIC_DAY_CONSTITUTION.md §1):
//   - Inicio del día metabólico = tap "iniciar ayuno" (startFastingManual)
//   - Fin del día metabólico = fin de ventana de alimentación → inicia
//     nuevo ayuno → nuevo día
//   - Nada más. Ni medianoche, ni startOfDay, ni wakeUpTime, ni gracia.
// ────────────────────────────────────────────────────────────────────────

/// SPEC-175 §RF-175-01: SleepLog del ciclo metabólico abierto. Null si
/// no hay sleep o el sleep no pertenece al ciclo abierto.
///
/// SPEC-188 v2 + SPEC-194.1 (2026-06-06): regla canónica
/// `wokeUp >= cycle.startedAt` cuando HAY ciclo abierto. Cuando NO hay
/// ciclo, fallback al sleep cuyo `wokeUp >= startOfDay(now)` para que
/// el ring no quede en 0 con un registro real del día.
///
/// El fallback se activa SOLO en el caso edge "sin ciclo abierto"
/// (primer uso, post-cierre antes del siguiente ayuno, desync). Cuando
/// el usuario abre su próximo ayuno, el provider re-evalúa con la
/// ventana del ciclo nuevo automáticamente y el sleep volverá a 0 si
/// no pertenece al nuevo ciclo (comportamiento canónico).
///
/// SPEC-245 (2026-07-07): si el ciclo abrió HOY después de que el
/// usuario ya durmió (p.ej., inició ayuno a las 10am y despertó a las
/// 7am), el anchor del ciclo quedaría posterior al wakeUp →
/// `belongs = false` → anillo en 0 a pesar de tener sueño real del día.
/// Fix: usar `max(cycle.startedAt, startOfDay(now))` como effectiveAnchor.
/// Cualquier sueño de HOY siempre se atribuye al ciclo abierto del mismo
/// día, sin importar la hora de inicio del ayuno.
///
/// BUG-02 (2026-07-13, Carlos: "al terminar el día metabólico el
/// anillo de sueño no se resetea a cero"): el relajamiento de SPEC-245
/// no distinguía "primer ciclo del día" de "segundo ciclo del mismo
/// día calendárico" (usuario cierra un ciclo y abre otro más tarde,
/// mismo día). En ambos casos `cycle.startedAt.isAfter(todayStart)` es
/// true, así que el mismo retroceso a medianoche se aplicaba también
/// al ciclo nuevo — colando el sleep de esta madrugada, que ya
/// pertenecía al ciclo recién cerrado, hacia el ciclo que se acaba de
/// abrir. Fix: el relajamiento SOLO aplica si este es el primer ciclo
/// abierto hoy — si `lastClosedMetabolicCycleProvider` ya cerró un
/// ciclo hoy, ese ciclo ya "reclamó" el sueño de esta noche y el
/// nuevo arranca limpio con la regla estricta canónica de SPEC-188 v2
/// (`wokeUp >= cycle.startedAt`), sin importar si eso da 0.
/// 17-jul: lógica PURA (sin Riverpod, sin `DateTime.now()` implícito —
/// recibe `now` explícito) que decide si el último sueño conocido
/// pertenece al "día metabólico" vigente. Extraída de
/// `currentCycleSleepProvider` para poder testearla directamente sin
/// un `ProviderContainer` completo — esta lógica lleva 3 rondas de
/// bugs en la misma sesión (SPEC-245, BUG-02, y el "MUESTRA CERO"
/// reportado por Carlos) y nunca tuvo cobertura de tests.
class SleepCycleMembership {
  SleepCycleMembership._();

  /// Ventana de "sueño vigente" cuando NO hay ciclo metabólico abierto.
  /// Ver comentario extenso en el branch `cycle == null` de [resolve].
  static const Duration noCycleWindow = Duration(hours: 20);

  /// Devuelve [lastLog] si pertenece al día metabólico vigente, o
  /// `null` si pertenece a un ciclo/noche anterior.
  static SleepLog? resolve({
    required SleepLog lastLog,
    required MetabolicCycle? cycle,
    required MetabolicCycle? lastClosedCycle,
    required DateTime now,
  }) {
    final wokeUp = lastLog.wokeUp;

    // 17-jul (Carlos: "MUESTRA CERO" — confirmó que NO tiene ayuno en
    // curso, está en ventana de alimentación; el sueño de Apple Watch
    // sí está en Firestore, confirmado porque Hábitos lo muestra vía
    // watchRecent). Repasé cada rama del anchor viejo para este caso
    // exacto (sin ciclo) y en el papel `wokeUp >= todayStart` debería
    // dar `true` — no logré reproducir estáticamente por qué fallaba.
    //
    // En vez de seguir buscando el bug exacto en una comparación de
    // calendario (que YA causó 2 bugs previos en la rama CON ciclo:
    // SPEC-245 y BUG-02, ambos por el mismo patrón "medianoche
    // local"), simplifico esta rama a algo que no puede tener ese tipo
    // de bug: sin ciclo abierto no hay ningún "día metabólico" real al
    // que anclar nada, así que mostramos el sueño más reciente si
    // ocurrió dentro de las últimas 20h — ventana de duración pura,
    // sin comparar contra ningún límite de calendario (medianoche,
    // DST, etc.).
    if (cycle == null) {
      final elapsed = now.difference(wokeUp);
      // `elapsed` negativo = wokeUp en el futuro (dato corrupto/reloj
      // mal puesto) — no lo mostramos tampoco.
      final belongs = !elapsed.isNegative && elapsed <= noCycleWindow;
      return belongs ? lastLog : null;
    }

    final todayStart = DayBoundaryResolver.startOfDay(now);
    final anchor = cycle.startedAt;

    // BUG-02: si ya hubo un ciclo cerrado HOY, este no es el primer
    // ciclo del día — no se relaja el anchor, el sleep de esta noche
    // pertenece al ciclo cerrado, no al que se acaba de abrir.
    final hasClosedCycleToday = lastClosedCycle?.closedAt != null &&
        !lastClosedCycle!.closedAt!.isBefore(todayStart);

    // SPEC-245: si es el primer ciclo de hoy y su startedAt es
    // posterior al inicio del día local, no penalizamos sueño que sí
    // ocurrió hoy antes de que el ciclo empezara (típico en ayunos que
    // inician tarde en el día).
    final effectiveAnchor = (anchor.isAfter(todayStart) && !hasClosedCycleToday)
        ? todayStart
        : anchor;

    final belongs = !wokeUp.isBefore(effectiveAnchor);
    return belongs ? lastLog : null;
  }
}

/// SPEC-331: `true` cuando el sueño del ciclo actual es el ESTIMADO del
/// horario del perfil que la persona no confirmó. Las pantallas que muestran
/// avance de sueño (anillo de Hoy, "Tu avance de hoy" en Objetivos) lo usan
/// para indicar horas estimadas, sin barra ni 100 %. El pilar y el IMR leen el
/// mismo dato por su cuenta.
final cycleSleepIsUnconfirmedEstimateProvider = Provider<bool>((ref) {
  final log = ref.watch(currentCycleSleepProvider);
  if (log == null) return false;
  final sinConfirmar =
      ref.watch(sleepProvider.select((s) => s.isEstimateUnconfirmed));
  return sinConfirmar && fuenteDeSueno(log) == FuenteSueno.estimado;
});

final currentCycleSleepProvider = Provider<SleepLog?>((ref) {
  final sleep = ref.watch(sleepProvider);
  if (sleep.lastLog == null) {
    // 17-jul (diagnóstico, Carlos: "el anillo muestra cero"): log para
    // distinguir en producción "no hay dato en absoluto" (este caso) de
    // "hay dato pero no pertenece al día vigente" (log de abajo). Sin
    // esto, ambos casos son indistinguibles desde afuera — los dos
    // producen 0 en el anillo pero la causa y el fix son distintos.
    AppLogger.debug(
      '[currentCycleSleepProvider] sleep.lastLog es null — SleepNotifier '
      'todavía no tiene ningún registro (stream sin datos o sin '
      'resolver aún).',
    );
    return null;
  }

  final cycle = ref.watch(currentMetabolicCycleProvider).valueOrNull;
  final lastClosed = ref.watch(lastClosedMetabolicCycleProvider).valueOrNull;

  final resolved = SleepCycleMembership.resolve(
    lastLog: sleep.lastLog!,
    cycle: cycle,
    lastClosedCycle: lastClosed,
    now: DateTime.now(),
  );

  // 17-jul (diagnóstico): visibilidad completa de la decisión — la
  // próxima vez que el anillo muestre algo inesperado, este log dice
  // exactamente qué dato había y qué se resolvió, sin tener que
  // reproducir el bug a ciegas otra vez.
  AppLogger.debug(
    '[currentCycleSleepProvider] lastLog.id=${sleep.lastLog!.id} '
    '(${fuenteDeSueno(sleep.lastLog!).name}) cycleId=${cycle?.cycleId} '
    'resolved=${resolved?.id}',
  );
  return resolved;
});
