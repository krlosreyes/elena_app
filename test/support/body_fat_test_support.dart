// SPEC-310: ayudas compartidas por las pruebas del % de grasa.

import 'package:elena_app/src/features/billing/application/billing_providers.dart';
import 'package:elena_app/src/features/billing/application/feature_gate.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Usuario de prueba (sin datos reales) con el % de grasa indicado.
UserModel usuarioConGrasa(
  double? grasa, {
  String sexo = 'M',
  double? cintura = 90,
  double? cuello = 40,
  double? cadera,
  double peso = 80,
  double estatura = 175,
}) =>
    UserModel(
      id: 'u-prueba',
      age: 40,
      gender: sexo,
      weight: peso,
      height: estatura,
      waistCircumference: cintura,
      neckCircumference: cuello,
      hipCircumference: cadera,
      bodyFatPercentage: grasa,
      profile: CircadianProfile(
        wakeUpTime: DateTime(2026, 1, 1, 6),
        sleepTime: DateTime(2026, 1, 1, 22),
      ),
    );

/// Monta [hijo] con el usuario dado y acceso completo (sin muro de pago).
Widget montarConUsuario(
  Widget hijo,
  UserModel? usuario, {
  List<Override> extra = const [],
}) =>
    ProviderScope(
      // Clave única: así un segundo pumpWidget en la misma prueba reinicia
      // los providers en vez de reutilizar el usuario anterior.
      key: UniqueKey(),
      overrides: [
        currentUserStreamProvider.overrideWith((ref) => Stream.value(usuario)),
        featureGateProvider.overrideWithValue(
          const FeatureGate(isPremium: true, isInTrial: false),
        ),
        ...extra,
      ],
      child: MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: hijo,
      ),
    );
