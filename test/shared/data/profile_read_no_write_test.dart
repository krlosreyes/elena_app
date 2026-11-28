// SPEC-310 (corrección tras auditoría, CA-7): leer el perfil con un % de dos
// decimales (24,95) o alto (72,01) y formatearlo no escribe nada en
// Firestore: el documento queda igual byte a byte.

import 'package:elena_app/src/core/engine/body_fat_reading.dart';
import 'package:elena_app/src/shared/data/mappers/user_profile_mapper.dart';
import 'package:elena_app/src/shared/data/sources/firestore_user_profile_v1_source.dart';
import 'package:elena_app/src/shared/data/sources/user_profile_data_source.dart';
import 'package:elena_app/src/shared/data/user_profile_repository_impl.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// Envuelve el origen real y falla ante cualquier método de escritura.
class _ReadOnlySource implements UserProfileDataSource {
  _ReadOnlySource(this._inner);
  final UserProfileDataSource _inner;
  final List<String> writes = <String>[];

  @override
  Stream<Map<String, dynamic>?> streamProfile(String userId) =>
      _inner.streamProfile(userId);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    writes.add(invocation.memberName.toString());
    throw StateError('Escritura inesperada: ${invocation.memberName}');
  }
}

UserModel _user(double bf) => UserModel(
      id: 'u1',
      age: 40,
      gender: 'M',
      weight: 80,
      height: 175,
      bodyFatPercentage: bf,
      profile: CircadianProfile(
        wakeUpTime: DateTime(2026, 5, 1, 6),
        sleepTime: DateTime(2026, 5, 1, 22),
      ),
    );

void main() {
  for (final bf in <double>[24.95, 72.01]) {
    test('leer y formatear un perfil con $bf no escribe nada', () async {
      final firestore = FakeFirebaseFirestore();
      final data = const UserProfileMapper().toMap(_user(bf));
      await firestore.collection('users').doc('u1').set(data);
      final antes = (await firestore.collection('users').doc('u1').get())
          .data()
          .toString();

      final source = _ReadOnlySource(
        FirestoreUserProfileV1Source(firestore: firestore),
      );
      final repo = UserProfileRepositoryImpl(source: source);
      final user = await repo.watchProfile('u1').first;

      expect(user, isNotNull);
      expect(user!.bodyFatPercentage, bf);
      // Lo que ve la persona sale de la lectura R1 y del formateador, sin
      // tocar el valor guardado.
      final reading = BodyFatReading.from(user.bodyFatPercentage);
      if (bf == 24.95) {
        expect(formatBodyFatPct(user.bodyFatPercentage!), '25,0\u00A0%');
        expect(reading, isA<BodyFatValue>());
      } else {
        expect(reading, isA<BodyFatRemeasure>());
      }

      final despues = (await firestore.collection('users').doc('u1').get())
          .data()
          .toString();
      expect(despues, antes);
      expect(source.writes, isEmpty);
      expect(user.bodyFatPercentage, bf);
    });
  }
}
