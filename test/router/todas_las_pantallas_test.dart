// SPEC-316: todas las pantallas abren sin error.
//
// Recorre el árbol de rutas del `goRouterProvider` REAL, clasifica cada ruta
// y abre cada una en cada estado de sesión (S0, S1, S2, V, C, y C2 solo para
// Hoy y Reloj). Falla con estado, ruta y primer error si algo se rompe.
//
// Un `testWidgets` por caso, con nombre "[ESTADO] /ruta", para que el reporte
// diga cuál falló. Datos ficticios únicamente (dominio spec316.test).
//
// La lista de rutas sale del router, no de una lista escrita a mano: una ruta
// nueva sin clasificar aquí hace fallar la prueba (CA-2). También se compara
// con la sección 5 de `docs/RELEASE_CHECKLIST.md` (CA-3).

import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:elena_app/src/core/config/feature_flags.dart';
import 'package:elena_app/src/core/config/modo_emulador.dart';
import 'package:elena_app/src/core/widgets/franja_modo_prueba.dart';
import 'package:elena_app/src/features/analysis/domain/chart_metric.dart';
import 'package:elena_app/src/router/app_router.dart';

import '../features/billing/fake_billing_service.dart';
import '_support/app_harness.dart';
import '_support/excepciones.dart';

// ---------------------------------------------------------------------------
// Lista de excepciones (vacía por defecto; solo Carlos aprueba entradas).
// Cada entrada: clave "<estado> <ruta>", SPEC que la arregla, motivo y fecha
// de aprobación. Un caso listado se sigue corriendo y debe seguir fallando.
// ---------------------------------------------------------------------------
const List<Excepcion> kExcepciones = <Excepcion>[];

// ---------------------------------------------------------------------------
// Clasificación de rutas (SPEC-316, "Rutas: de dónde salen").
// ---------------------------------------------------------------------------

enum Clase {
  /// Login, registro, olvidé contraseña, crear contraseña.
  publica,

  /// `/splash`.
  inicio,

  /// `/onboarding`.
  onboarding,

  /// Privacidad y Términos: abren en todos los estados con sesión resuelta.
  legal,

  /// Pantallas privadas sin parámetro.
  privada,

  /// `/analysis/pillar/:metric`: una vez por valor de [ChartMetric].
  conParametro,

  /// No son pantallas: solo redirigen.
  soloRedirige,

  /// Ocultas con `kRetosEnabled = false`.
  oculta,
}

const String kRutaPilar = '/analysis/pillar/:metric';
const String kRutaPilarDesconocido = '/analysis/pillar/xyz';
const String kCodigoDeReto = 'SPEC316';

const Map<String, Clase> kClasificacion = {
  '/splash': Clase.inicio,
  '/login': Clase.publica,
  '/register': Clase.publica,
  '/forgot-password': Clase.publica,
  '/set-password': Clase.publica,
  '/onboarding': Clase.onboarding,
  '/dashboard': Clase.privada,
  '/profile': Clase.privada,
  '/analysis': Clase.privada,
  kRutaPilar: Clase.conParametro,
  '/analysis/daily-score': Clase.privada,
  '/analysis/resultados': Clase.privada,
  '/analysis/habitos': Clase.privada,
  '/analysis/racha': Clase.privada,
  '/reloj': Clase.privada,
  '/analysis/reloj': Clase.soloRedirige,
  '/analysis/glucosa': Clase.privada,
  '/aprende': Clase.privada,
  '/estadisticas': Clase.soloRedirige,
  '/retos': Clase.oculta,
  '/retos/:code': Clase.oculta,
  '/nutrition/intake': Clase.privada,
  '/nutrition/minuta': Clase.privada,
  '/profile/body-composition': Clase.privada,
  '/profile/fuentes': Clase.privada,
  '/profile/disclaimer': Clase.privada,
  '/profile/badges': Clase.privada,
  '/profile/biometricos': Clase.privada,
  '/profile/cuenta': Clase.privada,
  '/profile/salud': Clase.privada,
  '/profile/ayuda': Clase.privada,
  '/profile/notificaciones': Clase.privada,
  '/profile/ritmos': Clase.privada,
  '/profile/protocolo': Clase.privada,
  '/profile/objetivos': Clase.privada,
  '/profile/ejercicio': Clase.privada,
  '/profile/widget-guia': Clase.privada, // SPEC-326
  '/legal/privacy': Clase.legal,
  '/legal/terms': Clase.legal,
  '/open': Clase.soloRedirige,
  '/open/imr': Clase.soloRedirige,
  '/open/welcome': Clase.soloRedirige,
  '/goals/setup': Clase.privada,
  '/progress': Clase.privada,
  '/sleep-routine': Clase.privada,
};

List<String> _rutasDeClase(Clase c) => [
      for (final e in kClasificacion.entries)
        if (e.value == c) e.key
    ];

/// Los 8 pilares, a partir del enum (un valor nuevo entra solo).
List<String> _pilares() =>
    [for (final m in ChartMetric.values) '/analysis/pillar/${m.name}'];

// ---------------------------------------------------------------------------
// Casos (estado × ruta → dónde debe terminar).
// ---------------------------------------------------------------------------

class Caso {
  const Caso(this.estado, this.ruta, this.esperada);
  final EstadoPrueba estado;
  final String ruta;
  final String esperada;

  /// Clave de la lista de excepciones y nombre del caso.
  String get clave => '${estado.etiqueta} $ruta';
  String get nombre => '[${estado.etiqueta}] $ruta';
}

/// SPEC-326: la URL con la que el widget del iPhone abre la app.
const String kRutaDelWidget = 'elena://hoy?src=widget&kind=lock_rect';

const String kClaveSplashCargando = 'S0 /splash (sesión cargando)';

/// Rutas que existen solo como redirección, con su destino por estado.
List<Caso> _casosDe(EstadoPrueba estado) {
  final publicas = _rutasDeClase(Clase.publica);
  final legales = _rutasDeClase(Clase.legal);
  final privadas = _rutasDeClase(Clase.privada);
  final pilares = [..._pilares(), kRutaPilarDesconocido];
  final redirigen = [
    ..._rutasDeClase(Clase.soloRedirige),
    '/retos',
    '/retos/$kCodigoDeReto',
  ];

  Caso c(String ruta, String esperada) => Caso(estado, ruta, esperada);

  if (estado == EstadoPrueba.c2) {
    return [c('/dashboard', '/dashboard'), c('/reloj', '/reloj')];
  }

  // Legales: abren con la sesión resuelta, en todos los estados (SPEC-318).
  final casos = <Caso>[for (final r in legales) c(r, r)];

  if (estado.tienePerfilCompleto) {
    casos.addAll([
      for (final r in publicas) c(r, '/dashboard'),
      c('/splash', '/dashboard'),
      c('/onboarding', '/dashboard'),
      for (final r in [...privadas, ...pilares]) c(r, r),
      c('/analysis/reloj', '/reloj'),
      c('/estadisticas', '/analysis/racha'),
      c('/open', '/dashboard'),
      c('/open/imr', '/dashboard'),
      c('/open/welcome', '/dashboard'),
      c('/retos', '/analysis'),
      c('/retos/$kCodigoDeReto', '/analysis'),
      c(kRutaDelWidget, '/dashboard'), // SPEC-326 CA-11
    ]);
    return casos;
  }

  if (estado == EstadoPrueba.s0) {
    casos.addAll([
      for (final r in publicas) c(r, r),
      c('/splash', '/login'),
      c('/onboarding', '/login'),
      for (final r in [...privadas, ...pilares, ...redirigen]) c(r, '/login'),
      c(kRutaDelWidget, '/login'), // SPEC-326 CA-11: sin sesión, el ingreso
    ]);
    return casos;
  }

  // S1 y S2: todo termina en el onboarding, y el onboarding abre.
  casos.addAll([
    for (final r in publicas) c(r, '/onboarding'),
    c('/splash', '/onboarding'),
    c('/onboarding', '/onboarding'),
    for (final r in [...privadas, ...pilares, ...redirigen])
      c(r, '/onboarding'),
    c(kRutaDelWidget, '/onboarding'), // SPEC-326 CA-11
  ]);
  return casos;
}

const List<EstadoPrueba> _estados = [
  EstadoPrueba.s0,
  EstadoPrueba.s1,
  EstadoPrueba.s2,
  EstadoPrueba.v,
  EstadoPrueba.c,
  EstadoPrueba.c2,
];

// ---------------------------------------------------------------------------
// Rutas del router real.
// ---------------------------------------------------------------------------

/// Recorre las rutas del router (anidadas incluidas) y devuelve el path
/// completo de cada una. Las que no son `GoRoute` se listan aparte.
({Set<String> paths, List<String> raras}) _rutasDelRouter(GoRouter router) {
  final paths = <String>{};
  final raras = <String>[];
  void visitar(List<RouteBase> rutas, String prefijo) {
    for (final r in rutas) {
      if (r is! GoRoute) {
        raras.add(r.runtimeType.toString());
        continue;
      }
      final propio = r.path;
      final completo = propio.startsWith('/')
          ? propio
          : (prefijo == '/' ? '/$propio' : '$prefijo/$propio');
      paths.add(completo);
      visitar(r.routes, completo);
    }
  }

  visitar(router.configuration.routes, '');
  return (paths: paths, raras: raras);
}

Future<({Set<String> paths, List<String> raras})> _descubrir(
  WidgetTester tester,
) async {
  // Solo se lee el router del contenedor: no se dibuja ninguna pantalla.
  final fs = FakeFirebaseFirestore();
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
  final container = ProviderContainer(
    overrides: sustitutos(
      fs: fs,
      auth: MockFirebaseAuth(),
      prefs: prefs,
      estado: EstadoPrueba.s0,
      now: DateTime.now(),
      billing: FakeBillingService(),
    ),
  );
  addTearDown(container.dispose);
  return _rutasDelRouter(container.read(goRouterProvider));
}

/// Tokens entre comillas invertidas que empiezan con `/`, de la sección 5.
Set<String> _rutasDeLaChecklist() {
  final texto = File('docs/RELEASE_CHECKLIST.md').readAsStringSync();
  final inicio = texto.indexOf('## 5.');
  final fin = texto.indexOf('## 6.');
  expect(inicio, greaterThanOrEqualTo(0),
      reason: 'No se encontró la sección 5 de RELEASE_CHECKLIST.md');
  final seccion = texto.substring(inicio, fin < 0 ? texto.length : fin);
  return {
    for (final m in RegExp(r'`([^`\n]+)`').allMatches(seccion))
      if (m.group(1)!.startsWith('/')) m.group(1)!,
  };
}

// ---------------------------------------------------------------------------
// Pruebas.
// ---------------------------------------------------------------------------

void main() {
  setUpAll(prepararEntornoDePrueba);

  final todosLosCasos = <Caso>[
    for (final e in _estados) ..._casosDe(e),
  ];
  final clavesReales = <String>{
    for (final c in todosLosCasos) c.clave,
    kClaveSplashCargando,
  };
  final excepciones = {for (final e in kExcepciones) e.clave: e};

  group('Rutas', () {
    test('Retos sigue oculto (P4)', () {
      expect(
        kRetosEnabled,
        isFalse,
        reason: 'Retos está activo: clasifica /retos y /retos/:code como '
            'pantallas',
      );
    });

    testWidgets('CA-1/CA-2: las rutas del router están clasificadas',
        (tester) async {
      final r = await _descubrir(tester);
      expect(r.raras, isEmpty,
          reason: 'Rutas que no son GoRoute: ${r.raras}. Clasifícalas en la '
              'prueba de SPEC-316');
      final sinClasificar = r.paths.difference(kClasificacion.keys.toSet());
      expect(
        sinClasificar,
        isEmpty,
        reason: sinClasificar
            .map((p) => 'Ruta nueva sin clasificar: $p. Clasifícala en la '
                'prueba de SPEC-316 y agrégala a la sección 5 de '
                'docs/RELEASE_CHECKLIST.md')
            .join('\n'),
      );
      final sobrantes = kClasificacion.keys.toSet().difference(r.paths);
      expect(
        sobrantes,
        isEmpty,
        reason: 'Clasificadas en la prueba pero el router ya no las tiene: '
            '$sobrantes',
      );
      expect(r.paths.length, 45);
    });

    testWidgets('CA-3: coincide con la sección 5 de la checklist',
        (tester) async {
      final r = await _descubrir(tester);
      final checklist = _rutasDeLaChecklist();
      final pilares = _pilares().toSet();

      final problemas = <String>[];
      for (final p in r.paths) {
        if (p == kRutaPilar) {
          for (final pilar in pilares.difference(checklist)) {
            problemas.add('Falta en la checklist (sección 5): $pilar');
          }
        } else if (!checklist.contains(p)) {
          problemas.add('Falta en la checklist (sección 5): $p');
        }
      }
      for (final t in checklist) {
        final existe = r.paths.contains(t) || pilares.contains(t);
        if (!existe) {
          problemas.add('La checklist nombra una ruta que el router no '
              'tiene: $t');
        }
      }
      expect(problemas, isEmpty, reason: problemas.join('\n'));
    });
  });

  group('Excepciones', () {
    test('CA-19: la lista de excepciones es válida', () {
      final problemas = validarLista(kExcepciones, clavesReales);
      // ignore: avoid_print
      print('SPEC-316: excepciones activas: ${kExcepciones.length}'
          '${kExcepciones.isEmpty ? '' : ' (${kExcepciones.map((e) => e.clave).join(', ')})'}');
      expect(problemas, isEmpty, reason: problemas.join('\n'));
    });
  });

  group('CA-6: /splash con la sesión cargando', () {
    testWidgets('[S0] /splash (sesión cargando)', (tester) async {
      final m = await montar(
        tester,
        estado: EstadoPrueba.s0,
        ruta: '/splash',
        sesionCargando: true,
      );
      final fallos = await m.detector.inspeccionar(
        tester,
        router: m.router,
        ubicacionEsperada: '/splash',
        permiteCarga: true,
      );
      await m.desmontar();
      final v = veredicto(
        clave: kClaveSplashCargando,
        fallos: fallos,
        excepciones: excepciones,
      );
      expect(v, isNull, reason: v);
    });
  });

  // SPEC-330 (CA-8): con el modo de prueba, TODAS las rutas muestran la
  // franja fija. Se recorren los tres perfiles de sesión que cambian de
  // pantalla (sin sesión, onboarding y perfil completo).
  group('Modo de prueba: franja en todas las rutas', () {
    setUp(() => fijarModoEmuladorActivo(true));
    tearDown(() => fijarModoEmuladorActivo(false));

    for (final estado in const [
      EstadoPrueba.s0,
      EstadoPrueba.s1,
      EstadoPrueba.c,
    ]) {
      for (final caso in _casosDe(estado)) {
        testWidgets('[M-${estado.etiqueta}] ${caso.ruta}', (tester) async {
          final m = await montar(tester, estado: estado, ruta: caso.ruta);
          final fallos = await m.detector.inspeccionar(
            tester,
            router: m.router,
            ubicacionEsperada: caso.esperada,
          );
          expect(find.text(ConFranjaModoPrueba.texto), findsOneWidget,
              reason: 'Falta la franja en ${caso.nombre}');
          await m.desmontar();
          final v = veredicto(
            clave: caso.clave,
            fallos: fallos,
            excepciones: excepciones,
          );
          expect(v, isNull, reason: v);
        });
      }
    }
  });

  for (final estado in _estados) {
    group('Estado ${estado.etiqueta}', () {
      for (final caso in _casosDe(estado)) {
        testWidgets(caso.nombre, (tester) async {
          final m = await montar(tester, estado: estado, ruta: caso.ruta);
          final fallos = await m.detector.inspeccionar(
            tester,
            router: m.router,
            ubicacionEsperada: caso.esperada,
          );
          await m.desmontar();
          final v = veredicto(
            clave: caso.clave,
            fallos: fallos,
            excepciones: excepciones,
          );
          expect(v, isNull, reason: v);
        });
      }
    });
  }
}
