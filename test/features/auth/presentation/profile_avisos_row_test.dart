// SPEC-321 (CA-6): la fila "Avisos" de Perfil no muestra "Máx." ni ningún
// número de avisos, y sigue abriendo /profile/notificaciones.
//
// Usa el montaje de SPEC-316 (router real, sin Firebase ni red) con el perfil
// vacío; datos ficticios.

import 'package:flutter_test/flutter_test.dart';

import 'package:elena_app/src/features/auth/presentation/notification_settings_screen.dart';

import '../../../router/_support/app_harness.dart';

void main() {
  setUpAll(prepararEntornoDePrueba);

  testWidgets('la fila Avisos no habla de un límite y abre sus ajustes',
      (tester) async {
    final m = await montar(tester, estado: EstadoPrueba.v, ruta: '/profile');
    await m.detector.inspeccionar(
      tester,
      router: m.router,
      ubicacionEsperada: '/profile',
    );

    final titulo = find.text('Avisos', skipOffstage: false);
    expect(titulo, findsOneWidget);

    // Ningún texto de Perfil habla de un máximo ni de "N al día".
    expect(find.textContaining('Máx', skipOffstage: false), findsNothing);
    expect(find.textContaining('al día', skipOffstage: false), findsNothing);

    await tester.ensureVisible(titulo);
    await tester.pump();
    await tester.tap(titulo);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(NotificationSettingsScreen), findsOneWidget);
    await m.desmontar();
  });
}
