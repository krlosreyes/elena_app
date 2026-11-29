// SPEC-316: todas las pantallas abren sin error.
//
// Este archivo crece en el commit siguiente (recorrido completo). Por ahora
// solo el caso de humo del montaje: `[V] /dashboard` abre.

import 'package:flutter_test/flutter_test.dart';

import '_support/app_harness.dart';

void main() {
  setUpAll(prepararEntornoDePrueba);

  testWidgets('[V] /dashboard', (tester) async {
    final m = await montar(tester, estado: EstadoPrueba.v, ruta: '/dashboard');
    final fallos = await m.detector.inspeccionar(
      tester,
      router: m.router,
      ubicacionEsperada: '/dashboard',
    );
    await m.desmontar();
    expect(fallos, isEmpty, reason: '[V] /dashboard — ${fallos.join(' | ')}');
  });
}
