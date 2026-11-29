// SPEC-316: perfil V ("vacío"): la cuenta que acaba de terminar el
// onboarding. Datos ficticios. Lo mínimo que deja el onboarding y nada de
// historial (es el estado "primer ayuno" de SPEC-313).

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:elena_app/src/features/auth/domain/health_disclaimer.dart';
import 'package:elena_app/src/shared/data/sources/firestore_user_profile_v1_source.dart';
import 'package:elena_app/src/shared/data/user_profile_repository_impl.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';

const String kUidVacio = 'spec316-vacio';
const String kCorreoVacio = 'vacio@spec316.test';
const String kNombreVacio = 'Prueba Vacío';

DateTime _hora(DateTime now, int h, int m) =>
    DateTime(now.year, now.month, now.day, h, m);

/// Perfil V: edad, sexo, peso y estatura; horarios de despertar, dormir y
/// comidas; protocolo 16:8; aviso de salud aceptado. Sin % de grasa, sin
/// cintura, cadera ni cuello.
UserModel perfilVacio(DateTime now) => UserModel(
      id: kUidVacio,
      name: kNombreVacio,
      age: 58,
      gender: 'F',
      weight: 82,
      height: 170,
      fastingProtocol: '16:8',
      healthDisclaimerAccepted: true,
      healthDisclaimerAcceptedAt: now,
      healthDisclaimerVersion: kHealthDisclaimerVersion,
      profile: CircadianProfile(
        wakeUpTime: _hora(now, 6, 30),
        sleepTime: _hora(now, 22, 30),
        firstMealGoal: _hora(now, 12, 0),
        lastMealGoal: _hora(now, 20, 0),
      ),
    );

/// Siembra V en Firestore con el mismo repositorio que usa la app.
Future<void> sembrarPerfilVacio(
  FakeFirebaseFirestore firestore,
  DateTime now,
) async {
  final repo = UserProfileRepositoryImpl(
    source: FirestoreUserProfileV1Source(firestore: firestore),
  );
  await repo.saveProfile(perfilVacio(now));
  await firestore
      .collection('users')
      .doc(kUidVacio)
      .set({'email': kCorreoVacio}, SetOptions(merge: true));
}

/// SharedPreferences de una instalación nueva.
void sembrarPreferenciasVacio() {
  SharedPreferences.setMockInitialValues(<String, Object>{});
}
