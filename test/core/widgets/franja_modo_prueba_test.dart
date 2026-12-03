// SPEC-330 — franja de modo de prueba y entrada con Google/Apple (CA-8 a CA-10).

import 'package:elena_app/src/core/config/modo_emulador.dart';
import 'package:elena_app/src/core/widgets/franja_modo_prueba.dart';
import 'package:elena_app/src/features/auth/data/apple_auth_service.dart';
import 'package:elena_app/src/features/auth/domain/app_account.dart';
import 'package:elena_app/src/features/auth/domain/auth_repository.dart';
import 'package:elena_app/src/features/auth/presentation/widgets/apple_sign_in_button.dart';
import 'package:elena_app/src/features/auth/presentation/widgets/google_sign_in_button.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {bool? activo, double escala = 1}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          textScaler: TextScaler.linear(escala),
          padding: const EdgeInsets.only(top: 47),
        ),
        child: Scaffold(
          body: ConFranjaModoPrueba(activo: activo, child: child),
        ),
      ),
    );

class _AuthFalso extends Fake implements AuthRepository {
  int googleLlamado = 0;
  @override
  Future<AppAccount?> signInWithGoogle() async {
    googleLlamado++;
    return null;
  }
}

class _AppleFalso extends Fake implements AppleAuthService {
  int llamado = 0;
  @override
  Future<bool> signIn() async {
    llamado++;
    return true;
  }
}

void main() {
  tearDown(() {
    fijarModoEmuladorActivo(false);
    debugDefaultTargetPlatformOverride = null;
  });

  group('CA-8 / CA-9 — franja', () {
    testWidgets('con el modo: texto, 16 pt, negrita, negro sobre ámbar',
        (tester) async {
      await tester.pumpWidget(_app(const Text('contenido'), activo: true));
      final t =
          tester.widget<Text>(find.text('Modo de prueba · datos locales'));
      expect(t.style!.fontSize, 16);
      expect(t.style!.fontWeight, FontWeight.w800);
      expect(t.style!.color, Colors.black);
      expect(t.style!.color!.a, 1.0);
      // Contraste mínimo 4,5:1 entre negro y el ámbar.
      final l = ConFranjaModoPrueba.fondo.computeLuminance();
      expect((l + 0.05) / 0.05, greaterThan(4.5));
      expect(find.text('contenido'), findsOneWidget);
    });

    testWidgets('VoiceOver la lee completa', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_app(const Text('contenido'), activo: true));
      expect(
        find.bySemanticsLabel(
            'Modo de prueba. Los datos son locales, no de tu cuenta real.'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('con texto muy grande se lee completa y no tapa el contenido',
        (tester) async {
      await tester
          .pumpWidget(_app(const Text('contenido'), activo: true, escala: 3));
      expect(tester.takeException(), isNull);
      final franja =
          tester.getRect(find.text('Modo de prueba · datos locales'));
      final contenido = tester.getRect(find.text('contenido'));
      expect(contenido.top, greaterThanOrEqualTo(franja.bottom));
      final t =
          tester.widget<Text>(find.text('Modo de prueba · datos locales'));
      expect(t.maxLines, isNull);
      expect(t.overflow, isNull);
    });

    testWidgets('sin el modo la franja no existe en el árbol (CA-9)',
        (tester) async {
      await tester.pumpWidget(_app(const Text('contenido')));
      expect(find.text('Modo de prueba · datos locales'), findsNothing);
      expect(find.byType(ConFranjaModoPrueba), findsOneWidget);
      expect(find.text('contenido'), findsOneWidget);
    });

    testWidgets('lee el modo global cuando no se le pasa activo',
        (tester) async {
      fijarModoEmuladorActivo(true);
      await tester.pumpWidget(_app(const Text('contenido')));
      expect(find.text('Modo de prueba · datos locales'), findsOneWidget);
    });
  });

  group('CA-10 — Google y Apple en modo de prueba', () {
    Future<void> montar(WidgetTester tester, Widget boton, _AuthFalso auth,
        _AppleFalso apple) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          appleAuthServiceProvider.overrideWithValue(apple),
        ],
        child: MaterialApp(home: Scaffold(body: boton)),
      ));
    }

    testWidgets('Google: no abre el proveedor y explica', (tester) async {
      fijarModoEmuladorActivo(true);
      final auth = _AuthFalso();
      await montar(tester, const GoogleSignInButton(), auth, _AppleFalso());
      await tester.tap(find.text('Continuar con Google'));
      await tester.pump();
      expect(auth.googleLlamado, 0);
      expect(
        find.text(
            'En modo de prueba entra con la cuenta de prueba (correo y clave).'),
        findsOneWidget,
      );
    });

    testWidgets('Apple: no abre el proveedor y explica', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        fijarModoEmuladorActivo(true);
        final apple = _AppleFalso();
        await montar(tester, const AppleSignInButton(), _AuthFalso(), apple);
        await tester.tap(find.text('Continuar con Apple'));
        await tester.pump();
        expect(apple.llamado, 0);
        expect(find.text(kMensajeEntradaEnModoPrueba), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('sin modo los botones funcionan como hoy', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        final auth = _AuthFalso();
        final apple = _AppleFalso();
        await montar(tester, const GoogleSignInButton(), auth, apple);
        await tester.tap(find.text('Continuar con Google'));
        await tester.pump();
        expect(auth.googleLlamado, 1);
        await montar(tester, const AppleSignInButton(), auth, apple);
        await tester.tap(find.text('Continuar con Apple'));
        await tester.pump();
        expect(apple.llamado, 1);
        expect(find.text(kMensajeEntradaEnModoPrueba), findsNothing);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });
}
