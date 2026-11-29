// SPEC-316: pruebas del detector de fallos (CA-11) y de las reglas de la
// lista de excepciones (CA-19).
//
// Cada tipo de fallo se monta con una pantalla de prueba y el MISMO detector
// que usa el recorrido: debe dar fallo. Quedan en el repo para que nadie
// debilite el detector sin darse cuenta.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '_support/app_harness.dart';
import '_support/detector.dart';
import '_support/excepciones.dart';

final _proveedorQueLanza = FutureProvider<int>((ref) async {
  throw StateError('proveedor roto a propósito');
});

/// Monta un router de juguete con pantallas de prueba y pasa por el mismo
/// detector. Devuelve los fallos.
Future<List<String>> _abrir(
  WidgetTester tester, {
  required List<GoRoute> rutas,
  required String inicial,
  String? esperada,
  bool permiteCarga = false,
}) async {
  final detector = DetectorDeFallos();
  final router = GoRouter(initialLocation: inicial, routes: rutas);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      observers: [detector.observador],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  final fallos = await detector.inspeccionar(
    tester,
    router: router,
    ubicacionEsperada: esperada,
    permiteCarga: permiteCarga,
  );
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  return fallos;
}

GoRoute _ruta(String path, Widget Function() pantalla) =>
    GoRoute(path: path, builder: (_, __) => pantalla());

class _PantallaQueLanza extends StatelessWidget {
  const _PantallaQueLanza();
  @override
  Widget build(BuildContext context) =>
      throw StateError('build roto a propósito');
}

class _PantallaConProvider extends ConsumerWidget {
  const _PantallaConProvider();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(_proveedorQueLanza);
    return Scaffold(body: Text(v.hasError ? 'con error' : 'cargando'));
  }
}

void main() {
  setUpAll(prepararEntornoDePrueba);

  group('CA-11: el detector detecta cada tipo de fallo', () {
    testWidgets('una pantalla sana no da fallo', (tester) async {
      final fallos = await _abrir(
        tester,
        rutas: [_ruta('/ok', () => const Scaffold(body: Text('hola')))],
        inicial: '/ok',
        esperada: '/ok',
      );
      expect(fallos, isEmpty);
    });

    testWidgets('1. excepción en build', (tester) async {
      final fallos = await _abrir(
        tester,
        rutas: [_ruta('/x', () => const _PantallaQueLanza())],
        inicial: '/x',
      );
      expect(fallos.any((f) => f.startsWith('excepción')), isTrue,
          reason: '$fallos');
    });

    testWidgets('2. ErrorWidget en el árbol', (tester) async {
      final fallos = await _abrir(
        tester,
        rutas: [
          _ruta('/x', () => Scaffold(body: ErrorWidget('pantalla gris'))),
        ],
        inicial: '/x',
      );
      expect(fallos, contains('ErrorWidget en el árbol'));
    });

    testWidgets('3. desborde de una fila', (tester) async {
      final fallos = await _abrir(
        tester,
        rutas: [
          _ruta(
            '/x',
            () => Scaffold(
              body: Row(
                children: [
                  for (var i = 0; i < 6; i++)
                    const SizedBox(width: 200, height: 20),
                ],
              ),
            ),
          ),
        ],
        inicial: '/x',
      );
      expect(fallos.any((f) => f.startsWith('desborde')), isTrue,
          reason: '$fallos');
    });

    testWidgets('4. indicador de carga que no termina', (tester) async {
      final fallos = await _abrir(
        tester,
        rutas: [
          _ruta(
            '/x',
            () => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          ),
        ],
        inicial: '/x',
      );
      expect(fallos, contains('un indicador de carga no terminó'));
    });

    testWidgets('4b. la excepción de /splash (P10) sí permite la carga',
        (tester) async {
      final fallos = await _abrir(
        tester,
        rutas: [
          _ruta(
            '/splash',
            () => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          ),
        ],
        inicial: '/splash',
        permiteCarga: true,
      );
      expect(fallos, isEmpty);
    });

    testWidgets('5. un provider que lanza', (tester) async {
      final fallos = await _abrir(
        tester,
        rutas: [_ruta('/x', () => const _PantallaConProvider())],
        inicial: '/x',
      );
      expect(fallos.any((f) => f.startsWith('provider falló')), isTrue,
          reason: '$fallos');
    });

    testWidgets('6. una redirección que lleva a otro lugar', (tester) async {
      final fallos = await _abrir(
        tester,
        rutas: [
          GoRoute(
            path: '/a',
            redirect: (_, __) => '/b',
            builder: (_, __) => const SizedBox(),
          ),
          _ruta('/b', () => const Scaffold(body: Text('b'))),
        ],
        inicial: '/a',
        esperada: '/a',
      );
      expect(fallos, contains('terminó en /b en vez de /a'));
    });
  });

  group('CA-19: reglas de la lista de excepciones', () {
    const claves = {'V /dashboard', 'C /profile'};
    const buena = Excepcion(
      clave: 'V /dashboard',
      spec: 'SPEC-999',
      motivo: 'motivo',
      aprobada: '28-nov-2026',
    );

    test('lista vacía y lista bien formada son válidas', () {
      expect(validarLista(const [], claves), isEmpty);
      expect(validarLista(const [buena], claves), isEmpty);
    });

    test('una entrada sin número de SPEC hace fallar', () {
      const sinSpec = Excepcion(
        clave: 'V /dashboard',
        spec: '',
        motivo: 'motivo',
        aprobada: '28-nov-2026',
      );
      expect(
        validarLista(const [sinSpec], claves),
        contains('Excepción sin número de SPEC: V /dashboard'),
      );
    });

    test('una clave que no es un caso real hace fallar', () {
      const inexistente = Excepcion(
        clave: 'V /no-existe',
        spec: 'SPEC-999',
        motivo: 'motivo',
        aprobada: '28-nov-2026',
      );
      expect(
        validarLista(const [inexistente], claves),
        contains('La excepción V /no-existe no es un caso real'),
      );
    });

    test('un caso fuera de la lista con fallos falla', () {
      expect(
        veredicto(
          clave: 'C /profile',
          fallos: ['boom'],
          excepciones: const {},
        ),
        'C /profile — boom',
      );
      expect(
        veredicto(clave: 'C /profile', fallos: [], excepciones: const {}),
        isNull,
      );
    });

    test('un caso en la lista que sigue fallando está bien', () {
      expect(
        veredicto(
          clave: 'V /dashboard',
          fallos: ['boom'],
          excepciones: {buena.clave: buena},
        ),
        isNull,
      );
    });

    testWidgets('una excepción que ya no falla hace fallar la prueba',
        (tester) async {
      // Con el detector sobre una pantalla sana: sin fallos, pero la clave
      // está en la lista.
      final fallos = await _abrir(
        tester,
        rutas: [_ruta('/ok', () => const Scaffold(body: Text('hola')))],
        inicial: '/ok',
      );
      expect(
        veredicto(
          clave: 'V /dashboard',
          fallos: fallos,
          excepciones: {buena.clave: buena},
        ),
        'La excepción V /dashboard ya no falla: quítala de la lista',
      );
    });
  });
}
