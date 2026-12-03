// SPEC-316: montaje de la app para probar que cada pantalla abre.
//
// Monta el `goRouterProvider` REAL con la misma configuración visual que
// `ElenaApp` (ver "Configuración visual" abajo), sin Firebase real, sin red
// y sin datos reales (regla 5 de CLAUDE.md). Todo lo que en `lib/` crea su
// fuente con `FirebaseFirestore.instance` o `FirebaseAuth.instance` se
// sustituye por la misma clase real apuntando a un `FakeFirebaseFirestore`
// por caso. Si algo se escapa del montaje, lanza "No Firebase App" y el caso
// falla (punto 5 de "Qué cuenta como fallo"): nunca se conecta a nada real.
//
// Esta prueba no importa las opciones de Firebase del proyecto ni inicializa
// Firebase (CA-13).

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
// ignore: implementation_imports
import 'package:google_fonts/src/google_fonts_base.dart' as gf_base;
import 'package:intl/date_symbol_data_local.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:elena_app/src/core/widgets/franja_modo_prueba.dart';
import 'package:elena_app/src/core/accessibility/min_size_text_scaler.dart';
import 'package:elena_app/src/core/data/app_state_repository.dart';
import 'package:elena_app/src/core/providers/notification_provider.dart';
import 'package:elena_app/src/core/providers/shared_preferences_provider.dart';
import 'package:elena_app/src/core/providers/ticker_providers.dart';
import 'package:elena_app/src/core/services/notification_policy.dart';
import 'package:elena_app/src/core/theme/app_theme.dart';
import 'package:elena_app/src/features/analysis/data/daily_summary_repository_impl.dart';
import 'package:elena_app/src/features/analysis/data/sources/firestore_daily_summary_v1_source.dart';
import 'package:elena_app/src/features/auth/data/account_email_service.dart';
import 'package:elena_app/src/features/auth/data/apple_auth_service.dart';
import 'package:elena_app/src/features/auth/data/firebase_auth_repository.dart';
import 'package:elena_app/src/features/auth/domain/app_account.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/badges/data/badge_repository_impl.dart';
import 'package:elena_app/src/features/billing/application/billing_providers.dart';
import 'package:elena_app/src/features/challenges/application/challenge_providers.dart';
import 'package:elena_app/src/features/challenges/data/challenge_repository.dart';
import 'package:elena_app/src/features/challenges/data/nudge_repository.dart';
import 'package:elena_app/src/features/challenges/data/sources/firestore_challenge_v1_source.dart';
import 'package:elena_app/src/features/challenges/data/sources/firestore_nudge_v1_source.dart';
import 'package:elena_app/src/features/coaching/data/check_in_repository.dart';
import 'package:elena_app/src/features/coaching/data/sleep_routine_repository.dart';
import 'package:elena_app/src/features/content/application/post_providers.dart';
import 'package:elena_app/src/features/content/data/firestore_post_source.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/calc_update_notice.dart';
import 'package:elena_app/src/features/exercise/data/exercise_profile_repository_impl.dart';
import 'package:elena_app/src/features/exercise/data/exercise_repository_impl.dart';
import 'package:elena_app/src/features/exercise/data/sources/firestore_exercise_v1_source.dart';
import 'package:elena_app/src/features/fasting/data/fasting_interval_repository_impl.dart';
import 'package:elena_app/src/features/fasting/data/sources/firestore_fasting_interval_v1_source.dart';
import 'package:elena_app/src/features/gamification/data/gamification_repository.dart';
import 'package:elena_app/src/features/gamification/data/sources/firestore_gamification_v1_source.dart';
import 'package:elena_app/src/features/glucose/data/glucose_repository_impl.dart';
import 'package:elena_app/src/features/goals/data/goal_repository.dart';
import 'package:elena_app/src/features/health_sync/application/health_auto_sync_controller.dart';
import 'package:elena_app/src/features/health_sync/application/health_sync_providers.dart';
import 'package:elena_app/src/features/health_sync/domain/health_permission_status.dart';
import 'package:elena_app/src/features/hydration/data/hydration_repository_impl.dart';
import 'package:elena_app/src/features/hydration/data/sources/firestore_hydration_v1_source.dart';
import 'package:elena_app/src/features/metabolic_cycle/data/metabolic_cycle_repository_impl.dart';
import 'package:elena_app/src/features/nutrition/data/meal_plan_repository_impl.dart';
import 'package:elena_app/src/features/nutrition/data/meal_preset_repository_impl.dart';
import 'package:elena_app/src/features/nutrition/data/nutrition_intake_repository_impl.dart';
import 'package:elena_app/src/features/nutrition/data/nutrition_repository_impl.dart';
import 'package:elena_app/src/features/nutrition/data/sources/firestore_nutrition_v1_source.dart';
import 'package:elena_app/src/features/onboarding/presentation/app_tour_overlay.dart';
import 'package:elena_app/src/features/progress/data/biometric_repository.dart';
import 'package:elena_app/src/features/sleep/data/sleep_repository_impl.dart';
import 'package:elena_app/src/features/sleep/data/sources/firestore_sleep_v1_source.dart';
import 'package:elena_app/src/features/streak/data/rest_day_policy_repository.dart';
import 'package:elena_app/src/features/streak/data/sources/firestore_streak_v1_source.dart';
import 'package:elena_app/src/features/streak/data/streak_repository_impl.dart';
import 'package:elena_app/src/router/app_router.dart';
import 'package:elena_app/src/shared/data/sources/firestore_user_profile_v1_source.dart';
import 'package:elena_app/src/shared/data/user_profile_repository_impl.dart';

import '../../features/billing/fake_billing_service.dart';
import 'detector.dart';
import 'fakes.dart';
import 'perfil_completo.dart';
import 'perfil_vacio.dart';

/// Los cinco estados de la SPEC (más C2, solo para `/dashboard` y `/reloj`).
enum EstadoPrueba {
  /// Sin sesión.
  s0('S0'),

  /// Cuenta nueva, sin documento `users/{uid}`.
  s1('S1'),

  /// Perfil parcial (documento sin los mínimos).
  s2('S2'),

  /// Perfil vacío: acaba de terminar el onboarding.
  v('V'),

  /// Perfil completo con 30 días de historial.
  c('C'),

  /// C con el último ayuno cerrado hace 2 h (ventana de comida abierta).
  c2('C2');

  const EstadoPrueba(this.etiqueta);
  final String etiqueta;

  bool get sinSesion => this == s0;
  bool get tienePerfilCompleto => this == v || this == c || this == c2;
  bool get esPremium => this == c || this == c2;
}

/// Superficie del iPhone de referencia: 390 × 844 puntos a 3×
/// (`designSize` de la app, `lib/src/app.dart`).
const Size kPantallaReferencia = Size(390, 844);

/// Tipografías de `google_fonts` sin red (decisión de Carlos, 28-nov).
///
/// `GoogleFonts.config.allowRuntimeFetching = false` y fuentes locales: las
/// familias que usa `AppTypography` (Inter y Space Grotesk) se sirven desde
/// un Roboto incluido en `test/router/_support/fonts/` (Apache 2.0). Las
/// métricas son parecidas a las reales; no son idénticas.
///
/// No toca `pubspec.yaml`: la lista de recursos (manifiesto) y los bytes de
/// la fuente se sirven solo dentro de la prueba, con un manejador del canal
/// de recursos que deja pasar todo lo demás.
class FuentesLocales {
  FuentesLocales._();

  static const List<String> _familias = ['Inter', 'SpaceGrotesk'];
  static const List<String> _pesos = [
    'Thin',
    'ExtraLight',
    'Light',
    'Regular',
    'Medium',
    'SemiBold',
    'Bold',
    'ExtraBold',
    'Black',
  ];

  static const String _archivo =
      'test/router/_support/fonts/Roboto-Regular.ttf';

  static final List<String> _claves = [
    for (final f in _familias)
      for (final p in _pesos) 'google_fonts/$f-$p.ttf',
  ];

  static bool _listo = false;

  static void instalar() {
    GoogleFonts.config.allowRuntimeFetching = false;
    if (_listo) return;
    _listo = true;
    gf_base.assetManifest = _ManifiestoDeFuentes(_claves);
    final bytes = File(_archivo).readAsBytesSync();
    final datos = ByteData.view(Uint8List.fromList(bytes).buffer);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMessageHandler('flutter/assets',
        (ByteData? mensaje) async {
      if (mensaje != null) {
        final clave = utf8.decode(
          mensaje.buffer
              .asUint8List(mensaje.offsetInBytes, mensaje.lengthInBytes),
        );
        if (clave.startsWith('google_fonts/')) return datos;
      }
      return messenger.delegate.send('flutter/assets', mensaje);
    });
  }

  /// Registra de antemano todas las variantes de Inter y Space Grotesk.
  ///
  /// `google_fonts` carga cada fuente de forma asíncrona la primera vez que
  /// un texto la pide. Sin esta precarga, el primer caso de cada proceso se
  /// medía con la fuente de respaldo de flutter_test (más ancha) y daba un
  /// falso desborde (p. ej. `[S0] /login` corrido solo). Se llama desde
  /// `setUpAll`, que corre con tiempo real, antes de montar nada.
  static Future<void> precargar() async {
    for (final peso in FontWeight.values) {
      GoogleFonts.inter(fontWeight: peso);
      GoogleFonts.spaceGrotesk(fontWeight: peso);
    }
    await GoogleFonts.pendingFonts();
  }
}

class _ManifiestoDeFuentes implements AssetManifest {
  _ManifiestoDeFuentes(this._claves);
  final List<String> _claves;

  @override
  List<String> listAssets() => _claves;

  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}

/// Preparación única del archivo de prueba (se llama en `setUpAll`).
Future<void> prepararEntornoDePrueba() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  FuentesLocales.instalar();
  await FuentesLocales.precargar();
  await initializeDateFormatting('es');
  // Sin ruido del registro de la app: los fallos los detecta el detector.
  Logger.level = Level.off;
}

/// Un caso montado: el contenedor, el router y el detector.
class Montaje {
  Montaje._({
    required this.tester,
    required this.container,
    required this.router,
    required this.detector,
    required this.firestore,
  });

  final WidgetTester tester;
  final ProviderContainer container;
  final GoRouter router;
  final DetectorDeFallos detector;
  final FakeFirebaseFirestore firestore;

  Future<void> desmontar() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    container.dispose();
  }
}

/// Reinicia el estado estático que usan las pantallas (los dos que la SPEC
/// nombra: `NotificationPolicy` y, sin cambios, `NotificationRouter`, que
/// aquí nunca recibe un payload).
Future<void> reiniciarEstadoEstatico() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await NotificationPolicy.load();
}

/// Arma el [FakeFirebaseFirestore] y las preferencias del [estado].
Future<FakeFirebaseFirestore> _sembrar(
  EstadoPrueba estado,
  DateTime now,
) async {
  final fs = FakeFirebaseFirestore();
  switch (estado) {
    case EstadoPrueba.s0:
    case EstadoPrueba.s1:
      break;
    case EstadoPrueba.s2:
      await fs.collection('users').doc(kUidParcial).set({
        'id': kUidParcial,
        'name': 'Prueba Parcial',
        'email': kCorreoParcial,
      });
    case EstadoPrueba.v:
      sembrarPreferenciasVacio();
      await sembrarPerfilVacio(fs, now);
    case EstadoPrueba.c:
    case EstadoPrueba.c2:
      await sembrarPerfilCompleto(fs, now,
          ventanaDeComida: estado == EstadoPrueba.c2);
      await sembrarPreferenciasCompleto();
  }
  return fs;
}

const String kUidParcial = 'spec316-parcial';
const String kCorreoParcial = 'parcial@spec316.test';
const String kUidNuevo = 'spec316-nuevo';
const String kCorreoNuevo = 'nuevo@spec316.test';

MockUser _usuario(EstadoPrueba estado) {
  switch (estado) {
    case EstadoPrueba.s0:
      throw StateError('S0 no tiene usuario');
    case EstadoPrueba.s1:
      return MockUser(
          uid: kUidNuevo, email: kCorreoNuevo, displayName: 'Prueba Nueva');
    case EstadoPrueba.s2:
      return MockUser(
          uid: kUidParcial,
          email: kCorreoParcial,
          displayName: 'Prueba Parcial');
    case EstadoPrueba.v:
      return MockUser(
          uid: kUidVacio, email: kCorreoVacio, displayName: kNombreVacio);
    case EstadoPrueba.c:
    case EstadoPrueba.c2:
      return MockUser(
          uid: kUidCompleto,
          email: kCorreoCompleto,
          displayName: kNombreCompleto);
  }
}

/// Todos los sustitutos (una sola lista, compartida por todos los casos).
List<Override> sustitutos({
  required FakeFirebaseFirestore fs,
  required MockFirebaseAuth auth,
  required SharedPreferences prefs,
  required EstadoPrueba estado,
  required DateTime now,
  required FakeBillingService billing,
  bool sesionCargando = false,
}) {
  return [
    // Sesión: el repositorio real con Auth y Firestore de mentira, así el
    // estado (nueva, parcial, completa) lo calcula el código real.
    authRepositoryProvider.overrideWithValue(
      FirebaseAuthRepository(auth: auth, firestore: fs),
    ),
    if (sesionCargando)
      // Un stream que no emite: la sesión nunca termina de cargar.
      authStateProvider.overrideWith(
        (ref) => StreamController<AppAccount?>().stream,
      ),
    accountEmailServiceProvider.overrideWithValue(AccountEmailService(auth)),
    appleAuthServiceProvider.overrideWithValue(AppleAuthService(auth)),

    // Repositorios de Firestore: la misma clase real sobre el fake.
    userProfileRepositoryProvider.overrideWithValue(
      UserProfileRepositoryImpl(
        source: FirestoreUserProfileV1Source(firestore: fs),
      ),
    ),
    appStateRepositoryProvider
        .overrideWithValue(AppStateRepository(firestore: fs)),
    dailySummaryRepositoryProvider.overrideWithValue(
      DailySummaryRepositoryImpl(
        source: FirestoreDailySummaryV1Source(firestore: fs),
      ),
    ),
    badgeRepositoryProvider
        .overrideWithValue(BadgeRepositoryImpl(firestore: fs)),
    challengeRepositoryProvider.overrideWithValue(
      ChallengeRepositoryImpl(
        source: FirestoreChallengeV1Source(firestore: fs),
      ),
    ),
    nudgeRepositoryProvider.overrideWithValue(
      NudgeRepositoryImpl(source: FirestoreNudgeV1Source(firestore: fs)),
    ),
    checkInRepositoryProvider
        .overrideWithValue(CheckInRepository(firestore: fs)),
    sleepRoutineRepositoryProvider
        .overrideWithValue(SleepRoutineRepository(firestore: fs)),
    postDataSourceProvider
        .overrideWithValue(FirestorePostSource(firestore: fs)),
    exerciseProfileRepositoryProvider.overrideWithValue(
      ExerciseProfileRepositoryImpl(firestore: fs),
    ),
    exerciseRepositoryProvider.overrideWithValue(
      ExerciseRepositoryImpl(source: FirestoreExerciseV1Source(firestore: fs)),
    ),
    fastingIntervalRepositoryProvider.overrideWithValue(
      FastingIntervalRepositoryImpl(
        source: FirestoreFastingIntervalV1Source(firestore: fs),
      ),
    ),
    gamificationRepositoryProvider.overrideWithValue(
      GamificationRepositoryImpl(
        source: FirestoreGamificationV1Source(firestore: fs),
      ),
    ),
    glucoseRepositoryProvider
        .overrideWithValue(GlucoseRepositoryImpl(firestore: fs)),
    goalRepositoryProvider.overrideWithValue(GoalRepositoryImpl(fs)),
    hydrationRepositoryProvider.overrideWithValue(
      HydrationRepositoryImpl(
        source: FirestoreHydrationV1Source(firestore: fs),
      ),
    ),
    metabolicCycleRepositoryProvider
        .overrideWithValue(MetabolicCycleRepositoryImpl(fs)),
    mealPlanRepositoryProvider
        .overrideWithValue(MealPlanRepositoryImpl(firestore: fs)),
    mealPresetRepositoryProvider
        .overrideWithValue(MealPresetRepositoryImpl(firestore: fs)),
    nutritionIntakeRepositoryProvider
        .overrideWithValue(NutritionIntakeRepositoryImpl(firestore: fs)),
    nutritionDataSourceProvider
        .overrideWithValue(FirestoreNutritionV1Source(fs)),
    biometricRepositoryProvider.overrideWithValue(BiometricRepository(fs)),
    sleepRepositoryProvider.overrideWithValue(
      SleepRepositoryImpl(source: FirestoreSleepV1Source(firestore: fs)),
    ),
    restDayPolicyRepositoryProvider
        .overrideWithValue(RestDayPolicyRepositoryImpl(firestore: fs)),
    streakRepositoryProvider.overrideWithValue(
      StreakRepositoryImpl(source: FirestoreStreakV1Source(firestore: fs)),
    ),

    // Providers que leen Firestore directo.
    // Valor fijo: sin aviso de actualización de cálculo (SPEC-316).
    calcUpdateNoticeProvider.overrideWith(
      (ref) => Stream<CalcUpdateNoticeData?>.value(null),
    ),
    receiveNudgesProvider.overrideWith((ref) => Stream<bool>.value(true)),

    // Apple Salud: sin plugin ni canales nativos. Permiso concedido en C,
    // no pedido en V.
    healthSyncServiceProvider.overrideWithValue(
      FakeHealthSyncService(
        permission: estado.esPremium
            ? const HealthPermissionGranted()
            : const HealthPermissionDenied(),
      ),
    ),
    healthImportServiceProvider.overrideWithValue(FakeHealthImportService()),

    // Avisos: sin programar nada real.
    notificationSchedulerProvider
        .overrideWith((ref) => FakeNotificationScheduler()),

    // Cobro habilitado: Free en V, Premium en C (P5).
    billingServiceProvider.overrideWithValue(billing),
    billingEnabledProvider.overrideWithValue(true),

    sharedPreferencesProvider.overrideWithValue(prefs),

    // Reloj: un solo valor, para que no deje un temporizador vivo.
    metabolicPulseProvider.overrideWith((ref) => Stream.value(now)),
  ];
}

/// Monta la app con el router real y llega a [ruta] en el [estado].
///
/// [sesionCargando]: la sesión nunca termina de cargar (solo `/splash`).
/// [extras]: sustitutos adicionales (las pruebas del detector).
Future<Montaje> montar(
  WidgetTester tester, {
  required EstadoPrueba estado,
  required String ruta,
  bool sesionCargando = false,
}) async {
  final now = DateTime.now();
  await reiniciarEstadoEstatico();

  final fs = (await tester.runAsync(() => _sembrar(estado, now)))!;
  final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
  final auth = estado.sinSesion
      ? MockFirebaseAuth()
      : MockFirebaseAuth(signedIn: true, mockUser: _usuario(estado));

  final billing = FakeBillingService();
  if (estado.esPremium) {
    await tester.runAsync(() async {
      final paquetes = await billing.currentOfferingPackages();
      await billing.purchase(paquetes.first);
    });
  }

  final detector = DetectorDeFallos();
  final container = ProviderContainer(
    overrides: sustitutos(
      fs: fs,
      auth: auth,
      prefs: prefs,
      estado: estado,
      now: now,
      billing: billing,
      sesionCargando: sesionCargando,
    ),
    observers: [detector.observador],
  );

  if (!sesionCargando) {
    // Esperar a que la sesión se resuelva ANTES de montar, para que la
    // primera ubicación ya pase por la redirección real.
    await tester.runAsync(() => container.read(authStateProvider.future));
  }

  final router = container.read(goRouterProvider);
  if (!sesionCargando) router.go(ruta);

  tester.view.physicalSize = kPantallaReferencia * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: _AppDePrueba(router: router),
    ),
  );

  return Montaje._(
    tester: tester,
    container: container,
    router: router,
    detector: detector,
    firestore: fs,
  );
}

/// Misma configuración visual que `ElenaApp` (`lib/src/app.dart`, bloque
/// `ScreenUtilInit` + `MaterialApp.router`). Si alguien cambia ese bloque,
/// esta copia queda distinta (P1): por eso apunta a esas líneas.
class _AppDePrueba extends StatelessWidget {
  const _AppDePrueba({required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'Elena',
        locale: const Locale('es'),
        supportedLocales: const [Locale('es'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.dark,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        routerConfig: router,
        builder: (ctx, child) {
          final mq = MediaQuery.of(ctx);
          return MediaQuery(
            data: mq.copyWith(textScaler: MinSizeTextScaler(mq.textScaler)),
            child: Stack(
              children: [
                ConFranjaModoPrueba(child: child ?? const SizedBox.shrink()),
                const AppTourOverlay(),
              ],
            ),
          );
        },
      ),
    );
  }
}
