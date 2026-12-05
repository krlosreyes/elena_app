// SPEC-330 — la semilla de los emuladores sigue valiendo para el modelo
// de la app (CA-19, CA-20, CA-21, CA-22).
//
// Lee scripts/emuladores/semilla/*.json, resuelve los marcadores igual que
// `sembrar.mjs` y comprueba el perfil con `UserModel.fromJson`,
// `UserProfileValidator.isCompleteFromRaw` y `FastingEligibility.assess`.
// Si el modelo cambia y la semilla queda vieja, esta prueba falla.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:elena_app/src/features/auth/domain/health_disclaimer.dart';
import 'package:elena_app/src/features/streak/domain/fasting_eligibility.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:elena_app/src/shared/domain/validators/user_profile_validator.dart';

const _dir = 'scripts/emuladores/semilla';
const _uid = 'uid-de-prueba';
final _ahora = DateTime(2026, 12, 3, 15, 30);

/// Mismos marcadores que `resolverMarcador` de sembrar.mjs.
dynamic _resolver(dynamic v) {
  if (v == r'$UID') return _uid;
  if (v is List) return v.map(_resolver).toList();
  if (v is Map) return v.map((k, x) => MapEntry(k as String, _resolver(x)));
  if (v is! String) return v;
  final m =
      RegExp(r'^\$HOY(?:([+-])(\d+)D)?(?:@(\d{2}):(\d{2}))?$').firstMatch(v);
  if (m == null) return v;
  final dias = m.group(2) == null
      ? 0
      : int.parse(m.group(2)!) * (m.group(1) == '-' ? -1 : 1);
  final fecha = m.group(3) == null
      ? _ahora.add(Duration(days: dias))
      : DateTime(_ahora.year, _ahora.month, _ahora.day + dias,
          int.parse(m.group(3)!), int.parse(m.group(4)!));
  return fecha.toIso8601String();
}

Map<String, dynamic> _semilla(String nombre) =>
    _resolver(jsonDecode(File('$_dir/$nombre.json').readAsStringSync()))
        as Map<String, dynamic>;

void main() {
  group('CA-19 — cuenta completa', () {
    final s = _semilla('completa');
    final perfil = Map<String, dynamic>.from(s['perfil'] as Map);

    test('correo en el dominio reservado .test y nombre ficticio', () {
      expect(s['correo'], 'completa@elena.test');
      expect(perfil['name'], 'Cuenta de prueba');
    });

    test('el perfil pasa el modelo y es completo', () {
      final user = UserModel.fromJson(perfil);
      expect(user.id, _uid);
      expect(UserProfileValidator.isComplete(user), isTrue);
      expect(UserProfileValidator.isCompleteFromRaw(perfil), isTrue);
    });

    test('aviso de salud aceptado con la versión vigente', () {
      final user = UserModel.fromJson(perfil);
      expect(user.healthDisclaimerAccepted, isTrue);
      expect(user.healthDisclaimerVersion, kHealthDisclaimerVersion);
      expect(user.healthDisclaimerAcceptedAt, isNotNull);
    });

    test('sin condiciones de salud y 16:8 permitido', () {
      final user = UserModel.fromJson(perfil);
      expect(user.pathologies, ['Ninguna']);
      expect(user.fastingProtocol, '16:8');
      final e = FastingEligibility.assess(user);
      expect(e.allows('16:8'), isTrue);
      expect(e.blocked, isFalse);
    });

    test('onboarding completado en app_state y claim del periodo de prueba',
        () {
      expect((s['app_state'] as Map)['onboarding'], {'completed': true});
      final claim =
          DateTime.parse((s['claims'] as Map)['trialExpiresAt'] as String);
      expect(claim.difference(_ahora).inDays, 14);
    });
  });

  group('CA-20 — cuenta nueva', () {
    test('sin documento de perfil: va al onboarding', () {
      final s = _semilla('nueva');
      expect(s['correo'], 'nueva@elena.test');
      expect(s['perfil'], isNull);
      expect(s['app_state'], isEmpty);
    });
  });

  group('P3 — perfil con diabetes medicada', () {
    final s = _semilla('diabetes');
    final perfil = Map<String, dynamic>.from(s['perfil'] as Map);

    test('perfil completo, tope 14:10 y sin supervisión', () {
      expect(s['correo'], 'diabetes@elena.test');
      final user = UserModel.fromJson(perfil);
      expect(UserProfileValidator.isCompleteFromRaw(perfil), isTrue);
      expect(user.healthDisclaimerVersion, kHealthDisclaimerVersion);
      expect(user.pathologies, [FastingPathologyFlags.diabetesMedicada]);
      final e = FastingEligibility.assess(user);
      expect(e.hasMedicalSupervision, isFalse);
      expect(e.maxProtocol, '14:10');
      expect(e.allows(user.fastingProtocol), isTrue);
    });
  });

  group('CA-22 — credenciales fuera del repositorio', () {
    test('la clave local y los datos de los emuladores están ignorados', () {
      final g = File('.gitignore').readAsStringSync();
      expect(g, contains('.emuladores/'));
      expect(g, contains('scripts/emuladores/cuenta_prueba.local'));
    });

    test('el ejemplo no trae clave', () {
      final e =
          File('scripts/emuladores/cuenta_prueba.example').readAsStringSync();
      expect(e, contains('CLAVE=<se genera al primer arranque>'));
      expect(e, contains('completa@elena.test'));
      expect(e, contains('nueva@elena.test'));
    });
  });
}
