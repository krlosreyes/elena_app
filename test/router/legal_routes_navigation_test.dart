// SPEC-318 CA-6, CA-7 y CA-8: las rutas legales se abren con push y se
// vuelve al punto de origen sin perder el estado de la pantalla de abajo.
//
// GoRouter mínimo con el computeRedirect real. Sin Firebase ni red.

import 'package:elena_app/src/features/auth/domain/app_account.dart';
import 'package:elena_app/src/features/auth/presentation/privacy_policy_screen.dart';
import 'package:elena_app/src/features/auth/presentation/terms_of_service_screen.dart';
import 'package:elena_app/src/router/router_redirect.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

AppAccount _account(AppProfileStatus status) => AppAccount(
      uid: 'u1',
      email: 'test@example.com',
      displayName: 'Test',
      profileStatus: status,
      rawProfile: null,
      createdAt: DateTime(2026, 6, 1),
    );

/// Pantalla de prueba con estado propio, para comprobar que el State se
/// conserva mientras la legal está encima.
class _PasoOnboarding extends StatefulWidget {
  const _PasoOnboarding();

  @override
  State<_PasoOnboarding> createState() => _PasoOnboardingState();
}

class _PasoOnboardingState extends State<_PasoOnboarding> {
  String paso = 'paso 1';

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(
          children: [
            Text('onboarding:$paso'),
            TextButton(
              onPressed: () => setState(() => paso = 'paso 3'),
              child: const Text('avanzar'),
            ),
          ],
        ),
      );
}

Widget _pantalla(String texto) => Scaffold(body: Text(texto));

({
  GoRouter router,
  ValueNotifier<AsyncValue<AppAccount?>> estado,
  int Function() llamadasRedirect,
}) _montar(
  AsyncValue<AppAccount?> inicial,
  String ubicacionInicial,
) {
  final estado = ValueNotifier<AsyncValue<AppAccount?>>(inicial);
  var llamadas = 0;
  final router = GoRouter(
    initialLocation: ubicacionInicial,
    refreshListenable: estado,
    redirect: (context, state) {
      llamadas++;
      return computeRedirect(
        authState: estado.value,
        location: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => _pantalla('splash')),
      GoRoute(path: '/login', builder: (_, __) => _pantalla('login')),
      GoRoute(
        path: '/dashboard',
        builder: (_, __) => _pantalla('dashboard'),
      ),
      GoRoute(
        path: '/profile/ayuda',
        builder: (_, __) => _pantalla('ayuda'),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const _PasoOnboarding(),
      ),
      GoRoute(
        path: '/legal/privacy',
        builder: (_, __) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: '/legal/terms',
        builder: (_, __) => const TermsOfServiceScreen(),
      ),
    ],
  );
  addTearDown(() {
    router.dispose();
    estado.dispose();
  });
  return (router: router, estado: estado, llamadasRedirect: () => llamadas);
}

Future<void> _pump(WidgetTester tester, GoRouter router) async {
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
}

String _ubicacion(GoRouter r) =>
    r.routerDelegate.currentConfiguration.last.matchedLocation;

void main() {
  for (final status in [
    AppProfileStatus.newProfile,
    AppProfileStatus.partialProfile,
  ]) {
    const legales = <String, Type>{
      '/legal/privacy': PrivacyPolicyScreen,
      '/legal/terms': TermsOfServiceScreen,
    };
    legales.forEach((ruta, tipo) {
      testWidgets('CA-6: $status, onboarding → $ruta → atrás conserva el paso',
          (tester) async {
        final m = _montar(AsyncData(_account(status)), '/onboarding');
        await _pump(tester, m.router);

        await tester.tap(find.text('avanzar'));
        await tester.pump();
        expect(find.text('onboarding:paso 3'), findsOneWidget);
        final stateAntes = tester.state(find.byType(_PasoOnboarding));

        m.router.push(ruta);
        await tester.pumpAndSettle();
        expect(_ubicacion(m.router), ruta);
        expect(find.byType(tipo), findsOneWidget);

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(_ubicacion(m.router), '/onboarding');
        expect(find.text('onboarding:paso 3'), findsOneWidget);
        expect(tester.state(find.byType(_PasoOnboarding)), same(stateAntes));
      });
    });
  }

  testWidgets('CA-7: sin sesión, login → términos → atrás vuelve a /login',
      (tester) async {
    final m = _montar(const AsyncData<AppAccount?>(null), '/login');
    await _pump(tester, m.router);

    m.router.push('/legal/terms');
    await tester.pumpAndSettle();
    expect(find.byType(TermsOfServiceScreen), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(_ubicacion(m.router), '/login');
  });

  testWidgets('CA-7: perfil completo, ayuda → privacidad → atrás a ayuda',
      (tester) async {
    final m = _montar(
      AsyncData(_account(AppProfileStatus.completeProfile)),
      '/profile/ayuda',
    );
    await _pump(tester, m.router);

    m.router.push('/legal/privacy');
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyPolicyScreen), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(_ubicacion(m.router), '/profile/ayuda');
  });

  testWidgets('CA-8: el router reevalúa mientras se lee y no saca a la persona',
      (tester) async {
    final cuenta = _account(AppProfileStatus.partialProfile);
    final m = _montar(AsyncData(cuenta), '/onboarding');
    await _pump(tester, m.router);

    m.router.push('/legal/privacy');
    await tester.pumpAndSettle();
    expect(_ubicacion(m.router), '/legal/privacy');

    // La sesión emite una cuenta parcial distinta (otro nombre). AppAccount
    // es Equatable: reasignar la misma cuenta no notificaría al listenable.
    final antes = m.llamadasRedirect();
    m.estado.value = AsyncData(
      AppAccount(
        uid: cuenta.uid,
        email: cuenta.email,
        displayName: 'Otro nombre',
        profileStatus: AppProfileStatus.partialProfile,
        rawProfile: null,
        createdAt: cuenta.createdAt,
      ),
    );
    await tester.pumpAndSettle();

    // El redirect se evaluó de verdad durante la lectura.
    expect(m.llamadasRedirect(), greaterThan(antes));

    expect(_ubicacion(m.router), '/legal/privacy');
    expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
  });
}
