// SPEC-316: perfil C ("completo"): una cuenta llena de datos. Datos
// ficticios, con todos los campos que la app sabe leer y 30 días de
// historial relativo al momento de la prueba (así el estado de la cuenta es
// siempre el mismo, corra la prueba a la hora que corra).
//
// Todo se escribe con los mismos repositorios que usa la app, para que la
// prueba también ejercite los mapeos. La prueba no comprueba ningún número:
// solo que cada pantalla abra.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:elena_app/src/core/engine/score_engine.dart';
import 'package:elena_app/src/features/analysis/data/daily_summary_doc.dart';
import 'package:elena_app/src/features/analysis/data/daily_summary_repository_impl.dart';
import 'package:elena_app/src/features/analysis/data/sources/firestore_daily_summary_v1_source.dart';
import 'package:elena_app/src/features/auth/domain/health_disclaimer.dart';
import 'package:elena_app/src/features/badges/data/badge_repository_impl.dart';
import 'package:elena_app/src/features/badges/domain/earned_badge.dart';
import 'package:elena_app/src/features/coaching/data/check_in_repository.dart';
import 'package:elena_app/src/features/coaching/data/sleep_routine_repository.dart';
import 'package:elena_app/src/features/coaching/domain/fasting_check_in.dart';
import 'package:elena_app/src/features/coaching/domain/sleep_routine_check_in.dart';
import 'package:elena_app/src/features/exercise/data/exercise_profile_repository_impl.dart';
import 'package:elena_app/src/features/exercise/data/exercise_repository_impl.dart';
import 'package:elena_app/src/features/exercise/data/sources/firestore_exercise_v1_source.dart';
import 'package:elena_app/src/features/exercise/domain/exercise_log.dart';
import 'package:elena_app/src/features/exercise/domain/exercise_profile.dart';
import 'package:elena_app/src/features/gamification/data/gamification_repository.dart';
import 'package:elena_app/src/features/gamification/data/sources/firestore_gamification_v1_source.dart';
import 'package:elena_app/src/features/gamification/domain/gamification_state.dart';
import 'package:elena_app/src/features/glucose/data/glucose_repository_impl.dart';
import 'package:elena_app/src/features/glucose/domain/glucose_protocol_state.dart';
import 'package:elena_app/src/features/glucose/domain/glucose_reading.dart';
import 'package:elena_app/src/features/goals/data/goal_repository.dart';
import 'package:elena_app/src/features/goals/domain/user_goal.dart';
import 'package:elena_app/src/features/hydration/data/hydration_repository_impl.dart';
import 'package:elena_app/src/features/hydration/data/sources/firestore_hydration_v1_source.dart';
import 'package:elena_app/src/features/hydration/domain/hydration_log.dart';
import 'package:elena_app/src/features/metabolic_cycle/data/metabolic_cycle_repository_impl.dart';
import 'package:elena_app/src/features/metabolic_cycle/domain/closure_reason.dart';
import 'package:elena_app/src/features/metabolic_cycle/domain/cycle_feedback.dart';
import 'package:elena_app/src/features/metabolic_cycle/domain/metabolic_cycle.dart';
import 'package:elena_app/src/features/nutrition/data/meal_plan_repository_impl.dart';
import 'package:elena_app/src/features/nutrition/data/meal_preset_repository_impl.dart';
import 'package:elena_app/src/features/nutrition/data/nutrition_intake_repository_impl.dart';
import 'package:elena_app/src/features/nutrition/data/nutrition_repository_impl.dart';
import 'package:elena_app/src/features/nutrition/data/sources/firestore_nutrition_v1_source.dart';
import 'package:elena_app/src/features/nutrition/domain/meal_plan.dart';
import 'package:elena_app/src/features/nutrition/domain/meal_preset.dart';
import 'package:elena_app/src/features/nutrition/domain/meal_ratio.dart';
import 'package:elena_app/src/features/nutrition/domain/nutrition_intake.dart';
import 'package:elena_app/src/features/nutrition/domain/nutrition_log.dart';
import 'package:elena_app/src/features/progress/data/biometric_repository.dart';
import 'package:elena_app/src/features/progress/domain/biometric_checkin.dart';
import 'package:elena_app/src/features/sleep/data/sleep_repository_impl.dart';
import 'package:elena_app/src/features/sleep/data/sources/firestore_sleep_v1_source.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_stages.dart';
import 'package:elena_app/src/features/streak/data/streak_repository_impl.dart';
import 'package:elena_app/src/features/streak/data/sources/firestore_streak_v1_source.dart';
import 'package:elena_app/src/features/streak/domain/streak_entry.dart';
import 'package:elena_app/src/shared/data/mappers/user_profile_mapper.dart';
import 'package:elena_app/src/shared/data/sources/firestore_user_profile_v1_source.dart';
import 'package:elena_app/src/shared/data/user_profile_repository_impl.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';

const String kUidCompleto = 'spec316-completo';
const String kCorreoCompleto = 'completo@spec316.test';
const String kNombreCompleto = 'Prueba Completo';

/// Días de historial.
const int kDiasDeHistorial = 30;

/// Igual que `seedFastingInterval` (test/features/fasting/_fixtures), con
/// la ruta real `users/{uid}/fasting_history`, pero además escribe el campo
/// `id`, que el escritor real (`FastingInterval.toJson`) siempre incluye y
/// sin el cual el mapeador de la app descarta el documento.
Future<void> _sembrarIntervalo(
  FakeFirebaseFirestore fs, {
  required String userId,
  required DateTime startTime,
  DateTime? endTime,
  required bool isFasting,
}) async {
  final ref =
      fs.collection('users').doc(userId).collection('fasting_history').doc();
  await ref.set({
    'id': ref.id,
    'userId': userId,
    'startTime': Timestamp.fromDate(startTime),
    'endTime': endTime == null ? null : Timestamp.fromDate(endTime),
    'isFasting': isFasting,
  });
}

DateTime _hora(DateTime base, int h, int m) =>
    DateTime(base.year, base.month, base.day, h, m);

String _fecha(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Perfil C: todos los datos personales, biométricos y horarios.
UserModel perfilCompleto(DateTime now) => UserModel(
      id: kUidCompleto,
      name: kNombreCompleto,
      age: 58,
      gender: 'F',
      weight: 82,
      height: 170,
      waistCircumference: 92,
      neckCircumference: 34,
      hipCircumference: 104,
      bodyFatPercentage: 31,
      isMeasurementEstimated: false,
      confidenceLevel: 'ALTA',
      mealsPerDay: 2,
      fastingProtocol: '16:8',
      pathologies: const ['Ninguna'],
      activityLevel: 1.375,
      weeklyAdherence: 0.8,
      exerciseGoalMinutes: 30,
      healthDisclaimerAccepted: true,
      healthDisclaimerAcceptedAt: now.subtract(const Duration(days: 40)),
      healthDisclaimerVersion: kHealthDisclaimerVersion,
      nervousSystem: 'passive',
      nervousSystemDeclared: true,
      nervousSystemScore: const {'passive': 3, 'excited': 1, 'unknown': 1},
      profile: CircadianProfile(
        wakeUpTime: _hora(now, 6, 30),
        sleepTime: _hora(now, 22, 30),
        firstMealGoal: _hora(now, 12, 0),
        lastMealGoal: _hora(now, 20, 0),
      ),
    );

/// Siembra C. [ventanaDeComida] = variante C2: sin ayuno en curso y con el
/// último ayuno cerrado hace 2 h.
Future<void> sembrarPerfilCompleto(
  FakeFirebaseFirestore fs,
  DateTime now, {
  bool ventanaDeComida = false,
}) async {
  const uid = kUidCompleto;
  final usuario = perfilCompleto(now);

  // ── Cuenta y perfil ────────────────────────────────────────────────────
  final perfilRepo = UserProfileRepositoryImpl(
    source: FirestoreUserProfileV1Source(firestore: fs),
  );
  await perfilRepo.saveProfile(usuario);
  await fs
      .collection('users')
      .doc(uid)
      .set({'email': kCorreoCompleto}, SetOptions(merge: true));
  // IMR guardado (`imr.current`), con el mismo cálculo y mapeo del onboarding.
  await perfilRepo.updateCurrentImr(
    uid,
    imrToCanonicalMap(ScoreEngine.calculateBaseline(usuario)),
  );

  // ── Ayunos y ciclos metabólicos ─────────────────────────────────────────
  // Ancla: inicio del ayuno en curso (hace 5 h) o fin del último ayuno
  // cerrado (hace 2 h, en C2). Todo el historial cuelga de ella.
  final ancla = ventanaDeComida
      ? now.subtract(const Duration(hours: 2))
      : now.subtract(const Duration(hours: 5));
  final ciclos = MetabolicCycleRepositoryImpl(fs);

  // El ayuno número i (1 = el más reciente) dura 16 h y termina 8 h antes
  // de que empiece el siguiente. En C2 el más reciente termina en el ancla.
  DateTime inicioDe(int i) => ventanaDeComida
      ? ancla.subtract(Duration(hours: 24 * (i - 1) + 16))
      : ancla.subtract(Duration(hours: 24 * i));
  DateTime finDe(int i) => inicioDe(i).add(const Duration(hours: 16));

  for (var i = 1; i <= kDiasDeHistorial - 1; i++) {
    final ini = inicioDe(i);
    final fin = finDe(i);
    await _sembrarIntervalo(fs,
        userId: uid, startTime: ini, endTime: fin, isFasting: true);
    // Ventana de comida cerrada entre este ayuno y el siguiente.
    if (i > 1 || !ventanaDeComida) {
      final siguiente = i == 1 ? ancla : inicioDe(i - 1);
      await _sembrarIntervalo(fs,
          userId: uid, startTime: fin, endTime: siguiente, isFasting: false);
    }
    await ciclos.save(
      uid,
      MetabolicCycle(
        cycleId: MetabolicCycle.buildCycleId(ini),
        startedAt: ini,
        closedAt: fin.add(const Duration(hours: 8)),
        closureReason: ClosureReason.manualNextFasting,
        fastingDurationHours: 16,
        feedingWindowHours: 8,
        dailyScore: 70 + (i % 20),
        pillarsCompleted: CyclePillarsCompleted(
          fasting: true,
          sleep: i % 3 != 0,
          hydration: i % 2 == 0,
          exercise: i % 4 != 0,
          nutrition: i % 5 != 0,
        ),
        magnitudes: CycleMagnitudes(
          fastingMagnitude: 1,
          sleepQualityScore: 0.6 + (i % 4) / 10,
          hydrationMagnitude: 0.5 + (i % 5) / 10,
          exerciseMagnitude: (i % 4) / 3,
          nutritionMagnitude: 0.5 + (i % 5) / 10,
        ),
        feedback: const CycleFeedback(
          achievements: ['Ayuno de 16 h cumplido'],
          gaps: ['Hidratación por debajo de la meta'],
          insight: 'Un día más de constancia.',
        ),
        fastingProtocol: '16:8',
        tzOffsetMinutes: ini.timeZoneOffset.inMinutes,
      ),
    );
  }

  // Un día con DOS ciclos cerrados el mismo día: un ayuno corto dentro de la
  // ventana de comida del ayuno número 3.
  final iniCorto = finDe(3).add(const Duration(hours: 1));
  final finCorto = iniCorto.add(const Duration(hours: 5));
  await _sembrarIntervalo(fs,
      userId: uid, startTime: iniCorto, endTime: finCorto, isFasting: true);
  await ciclos.save(
    uid,
    MetabolicCycle(
      cycleId: MetabolicCycle.buildCycleId(iniCorto),
      startedAt: iniCorto,
      closedAt: finCorto.add(const Duration(minutes: 30)),
      closureReason: ClosureReason.fallbackAbsolute,
      fastingDurationHours: 5,
      feedingWindowHours: 0.5,
      dailyScore: 55,
      pillarsCompleted: const CyclePillarsCompleted(
        fasting: false,
        sleep: false,
        hydration: true,
        exercise: false,
        nutrition: false,
      ),
      magnitudes: const CycleMagnitudes(
        fastingMagnitude: 0.3,
        sleepQualityScore: 0,
        hydrationMagnitude: 1,
        exerciseMagnitude: 0,
        nutritionMagnitude: 0,
      ),
      feedback: const CycleFeedback(
        achievements: [],
        gaps: ['Ayuno corto'],
        insight: 'Dos ciclos el mismo día.',
      ),
      fastingProtocol: '16:8',
      tzOffsetMinutes: iniCorto.timeZoneOffset.inMinutes,
    ),
  );

  if (ventanaDeComida) {
    // Ventana de comida abierta desde hace 2 h.
    await _sembrarIntervalo(fs,
        userId: uid, startTime: ancla, endTime: null, isFasting: false);
  } else {
    // Ayuno en curso (empezó hace 5 h) y su ciclo abierto.
    await _sembrarIntervalo(fs,
        userId: uid, startTime: ancla, endTime: null, isFasting: true);
    await ciclos.save(
      uid,
      MetabolicCycle.open(
        startedAt: ancla,
        fastingProtocol: '16:8',
        tzOffsetMinutes: ancla.timeZoneOffset.inMinutes,
      ),
    );
  }
  // Datos que usa el reloj y la tarjeta del ayuno al abrir.
  await fs.collection('users').doc(uid).set({
    'lastFastingStartTime': Timestamp.fromDate(ancla),
  }, SetOptions(merge: true));

  // ── Hidratación, sueño, ejercicio, comidas ─────────────────────────────
  final agua = HydrationRepositoryImpl(
    source: FirestoreHydrationV1Source(firestore: fs),
  );
  final sueno = SleepRepositoryImpl(
    source: FirestoreSleepV1Source(firestore: fs),
  );
  final ejercicio = ExerciseRepositoryImpl(
    source: FirestoreExerciseV1Source(firestore: fs),
  );
  final comidas = NutritionRepositoryImpl(
    source: FirestoreNutritionV1Source(fs),
  );
  final racha = StreakRepositoryImpl(
    source: FirestoreStreakV1Source(firestore: fs),
  );
  final resumenes = DailySummaryRepositoryImpl(
    source: FirestoreDailySummaryV1Source(firestore: fs),
  );

  for (var d = 0; d < kDiasDeHistorial; d++) {
    final dia =
        DateTime(now.year, now.month, now.day).subtract(Duration(days: d));
    // Hoy solo se siembra lo que ya pasó a la hora de la prueba.
    DateTime ya(DateTime t) => t.isAfter(now) ? now : t;

    for (var v = 0; v < 6; v++) {
      await agua.add(
        uid,
        HydrationLog(
          amountInLiters: 0.25,
          timestamp: ya(_hora(dia, 8 + v * 2, 0)),
        ),
      );
    }

    await sueno.save(
      uid,
      SleepLog(
        id: 'sleep-${_fecha(dia)}',
        fellAsleep: _hora(dia.subtract(const Duration(days: 1)), 22, 30),
        wokeUp: _hora(dia, 6, 30),
        lastMealTime: _hora(dia.subtract(const Duration(days: 1)), 19, 30),
        sleepLatencyMinutes: 15,
        nightAwakenings: d % 3,
        subjectiveQuality: 3 + d % 3,
        stages: const SleepStages(
          deepMinutes: 80,
          remMinutes: 100,
          lightMinutes: 260,
          awakeMinutes: 20,
        ),
      ),
    );

    if (d % 2 == 0) {
      await ejercicio.save(
        uid,
        ExerciseLog(
          id: 'ex-${_fecha(dia)}',
          userId: uid,
          durationMinutes: 30 + d % 3 * 10,
          activityType: 'Caminata',
          timestamp: ya(_hora(dia, 17, 30)),
          type: ExerciseType.liss,
          intensity: ExerciseIntensity.moderate,
          rpe: 5,
          caloriesKcal: 180,
          distanceKm: 3.2,
        ),
      );
    }

    final menus = <(String, int, int, MealRatio, int?)>[
      ('Almuerzo', 12, 30, MealRatio.allA, 0),
      ('Cena', 18, 30, MealRatio.a2e1, 1),
    ];
    for (final (i, m) in menus.indexed) {
      await comidas.saveMeal(
        uid,
        NutritionLog(
          id: 'meal-${_fecha(dia)}-$i',
          timestamp: ya(_hora(dia, m.$2, m.$3)),
          label: m.$1,
          withinCircadianWindow: true,
          calories: 520,
          protein: 32,
          carbs: 45,
          fat: 20,
          fiber: 9,
          glycemicIndex: 45,
          ratio: m.$4,
          isCheatDay: d == 6 && i == 1,
          upfSlots: m.$5,
          totalSlots: 4,
          plateItemIds: const ['pollo', 'brocoli', 'arroz'],
          quality: 0.8,
        ),
      );
    }

    final ds = _fecha(dia);
    await racha.save(
      uid,
      StreakEntry(
        date: ds,
        fastingCompleted: true,
        sleepCompleted: d % 3 != 0,
        hydrationCompleted: d % 2 == 0,
        exerciseLogged: d % 2 == 0,
        nutritionLogged: true,
        imrScore: 65 + d % 20,
        fastingMagnitude: 1,
        sleepQualityScore: 0.8,
        hydrationMagnitude: 0.9,
        exerciseMagnitude: d % 2 == 0 ? 1 : 0,
        nutritionMagnitude: 0.8,
      ),
    );
    await resumenes.save(
      uid,
      DailySummaryDoc(
        date: ds,
        imrScore: 65 + d % 20,
        fastingProgress: 1,
        sleepProgress: 0.9,
        hydrationProgress: 0.8,
        exerciseProgress: d % 2 == 0 ? 1 : 0,
        mealsProgress: 1,
        updatedAt: ya(_hora(dia, 23, 0)),
        tzOffsetMinutes: dia.timeZoneOffset.inMinutes,
      ),
    );
  }

  // ── Medidas (4 check-ins, uno por semana) ───────────────────────────────
  final biometria = BiometricRepository(fs);
  for (var s = 0; s < 4; s++) {
    final dia = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: 7 * s + 1));
    await biometria.saveCheckIn(
      BiometricCheckIn(
        date: _fecha(dia),
        userId: uid,
        weight: 82 + s * 0.4,
        bodyFatPercentage: 31 + s * 0.2,
        waistCircumference: 92 + s * 0.5,
        neckCircumference: 34,
        hipCircumference: 104,
        imrScore: 68 - s,
        notes: 'Dato ficticio',
        createdAt: _hora(dia, 7, 15),
        source: 'manual',
        recordedAt: _hora(dia, 7, 15),
      ),
    );
  }

  // ── Check-ins de coaching y rutina nocturna ─────────────────────────────
  final checkIns = CheckInRepository(firestore: fs);
  for (var h = 0; h < 4; h++) {
    final hora = const [4, 8, 12, 16][h];
    final cuando = ancla.add(Duration(hours: hora - 4)).isAfter(now)
        ? now
        : ancla.add(Duration(hours: hora - 4));
    checkIns.save(
      FastingCheckIn(
        id: FastingCheckIn.buildId(uid, cuando, hora),
        userId: uid,
        timestamp: cuando,
        fastingHour: hora,
        feeling: FastingFeeling.values[h],
      ),
    );
  }
  final rutina = SleepRoutineRepository(firestore: fs);
  final ayer =
      DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1));
  rutina.save(
    SleepRoutineCheckIn(
      id: SleepRoutineCheckIn.buildId(uid, ayer),
      userId: uid,
      date: ayer,
      screensOff: true,
      lastMealOk: true,
      tempCool: true,
      noCaffeine: false,
      completedAt: _hora(ayer, 22, 0),
    ),
  );

  // ── Gamificación e insignias ────────────────────────────────────────────
  await GamificationRepositoryImpl(
    source: FirestoreGamificationV1Source(firestore: fs),
  ).save(
    uid,
    const GamificationState(
      stars: 42,
      totalStarsEarned: 120,
      xp: 640,
      frosties: 2,
      daysTowardFrosty: 3,
      lifetimeFastingHours: 480,
    ),
  );
  final insignias = BadgeRepositoryImpl(firestore: fs);
  for (final (i, id) in ['fasting_7', 'hydration_7', 'sleep_7'].indexed) {
    await insignias.create(
      uid,
      EarnedBadge(
        badgeId: id,
        category: id.split('_').first,
        level: 1,
        unlockedAt: now.subtract(Duration(days: 3 + i)),
      ),
    );
  }

  // ── Glucosa: protocolo activo y lecturas ────────────────────────────────
  final glucosa = GlucoseRepositoryImpl(firestore: fs);
  await glucosa.saveProtocolState(
    uid,
    GlucoseProtocolState(
      protocolActive: true,
      activatedAt: now.subtract(const Duration(days: 20)),
      consentAccepted: true,
      consentVersion: 1,
      consentAcceptedAt: now.subtract(const Duration(days: 20)),
    ),
  );
  for (var g = 0; g < 10; g++) {
    final medida = _hora(
      DateTime(now.year, now.month, now.day).subtract(Duration(days: g * 2)),
      7,
      30,
    );
    await glucosa.saveReading(
      uid,
      GlucoseReading(
        id: 'glu-$g',
        userId: uid,
        valueMgDl: 88 + g * 2,
        context: GlucoseReadingContext.values[g % 4],
        measuredAt: medida,
        minutesSinceWaking: 30,
        relatedFastingHours: 14,
        symptomsReported: const [GlucoseSymptom.ninguno],
        createdAt: medida,
        updatedAt: medida,
      ),
    );
  }

  // ── Metas activas de peso y de cada pilar ───────────────────────────────
  await GoalRepositoryImpl(fs).saveGoals(uid, {
    for (final (i, t) in GoalType.values.indexed)
      t: UserGoal(
        type: t,
        targetValue: const [75.0, 28.0, 5.0, 40.0, 7.5, 2.5, 70.0][i],
        startValue: const [82.0, 31.0, 3.0, 20.0, 6.5, 1.5, 55.0][i],
        createdAt: now.subtract(const Duration(days: 25)),
        deadline: now.add(const Duration(days: 60)),
      ),
  });

  // ── Perfil de ejercicio ─────────────────────────────────────────────────
  await ExerciseProfileRepositoryImpl(firestore: fs).save(
    uid,
    ExerciseProfile(
      currentLevel: ExerciseFrequencyLevel.occasional,
      strengthExperience: ExerciseExperienceLevel.lessThan6Months,
      equipment: ExerciseEquipment.homeBasic,
      likedActivities: const [
        ExercisePreferenceTag.caminar,
        ExercisePreferenceTag.bicicleta,
      ],
      availableWeekdays: const [1, 3, 5],
      injuries: const [InjuryTag.rodilla],
      injuryNotes: 'Molestia leve',
      goal: BodyCompositionGoal.loseFat,
      updatedAt: now.subtract(const Duration(days: 10)),
    ),
  );

  // ── Evaluación de alimentación, minuta y combinaciones guardadas ────────
  await NutritionIntakeRepositoryImpl(firestore: fs).saveIntake(
    uid,
    NutritionIntake(
      updatedAt: now.subtract(const Duration(days: 12)),
      mealsPerDay: 2,
      meals: const [
        IntakeMeal(
          slot: MealSlot.lunch,
          timeApprox: '12:30',
          items: [
            IntakeItem(foodId: 'pollo'),
            IntakeItem(foodId: 'arroz'),
            IntakeItem(foodId: 'brocoli'),
          ],
        ),
        IntakeMeal(
          slot: MealSlot.dinner,
          timeApprox: '18:30',
          items: [IntakeItem(foodId: 'huevo'), IntakeItem(foodId: 'aguacate')],
        ),
      ],
      repertoire: const [
        IntakeItem(foodId: 'pollo'),
        IntakeItem(foodId: 'huevo'),
        IntakeItem(foodId: 'aguacate'),
        IntakeItem(foodId: 'brocoli'),
        IntakeItem(foodId: 'arroz'),
      ],
      snacks: const [
        IntakeSnack(freeText: 'Fruta', frequency: ConsumptionFrequency.daily),
      ],
      derived: const DerivedTargets(
        idealWeightKg: 66,
        targetProteinG: 90,
        windowFirst: '12:00',
        windowLast: '20:00',
      ),
    ),
  );
  final hoy = _fecha(now);
  await MealPlanRepositoryImpl(firestore: fs).savePlan(
    uid,
    MealPlan(
      date: hoy,
      windowFirst: '12:00',
      windowLast: '20:00',
      status: PlanStatus.accepted,
      generatedAt: now,
      meals: const [
        MealPlanEntry(
          slot: MealSlot.lunch,
          targetProteinG: 45,
          items: [
            PlanItem(foodId: 'pollo', role: PlanItemRole.protein),
            PlanItem(foodId: 'brocoli', role: PlanItemRole.veg),
          ],
          rationale: 'Proteína y verduras',
        ),
        MealPlanEntry(
          slot: MealSlot.dinner,
          targetProteinG: 45,
          items: [PlanItem(foodId: 'huevo', role: PlanItemRole.protein)],
          rationale: 'Cena ligera',
        ),
      ],
    ),
  );
  await MealPresetRepositoryImpl(firestore: fs).savePreset(
    uid,
    MealPreset(
      id: 'preset-1',
      name: 'Mi almuerzo de siempre',
      foodIds: const ['pollo', 'arroz', 'brocoli'],
      createdAt: now.subtract(const Duration(days: 9)),
      lastUsedAt: now.subtract(const Duration(days: 1)),
      useCount: 4,
    ),
  );

  // ── Artículos de "Aprende con Elena" (sin imágenes: P12) ────────────────
  for (final (i, titulo)
      in ['Por qué importa el ayuno', 'Hidratación'].indexed) {
    await fs.collection('metamorfosis_posts').doc('post-$i').set({
      'title': titulo,
      'slug': 'articulo-$i',
      'pillar': i == 0 ? 'fasting' : 'hydration',
      'content': '# $titulo\n\nTexto ficticio de prueba.',
      'status': 'published',
      'publishedAt': now.subtract(Duration(days: i + 1)).toIso8601String(),
    });
  }
}

/// SharedPreferences de C: avisos v2 por defecto y el tour ya visto.
Future<void> sembrarPreferenciasCompleto() async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'notificationPolicy.version': 2,
    'appTourDone_$kUidCompleto': true,
  });
}
