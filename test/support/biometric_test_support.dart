// SPEC-310: ayudas para pruebas de historial biométrico (sin datos reales).

import 'package:elena_app/src/features/progress/data/biometric_repository.dart';
import 'package:elena_app/src/features/progress/domain/biometric_checkin.dart';

String claveDeFecha(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Check-in de prueba hace [diasAtras] días con el % de grasa dado.
BiometricCheckIn checkInConGrasa(
  double? grasa, {
  required int diasAtras,
  double peso = 80,
  DateTime? hoy,
}) {
  final base = hoy ?? DateTime.now();
  final dia = DateTime(base.year, base.month, base.day)
      .subtract(Duration(days: diasAtras));
  return BiometricCheckIn(
    date: claveDeFecha(dia),
    userId: 'u-prueba',
    weight: peso,
    bodyFatPercentage: grasa,
    createdAt: dia,
  );
}

/// Repositorio falso que solo sirve el historial indicado.
class RepositorioBiometricoFalso implements BiometricRepository {
  RepositorioBiometricoFalso(this.historial);

  final List<BiometricCheckIn> historial;

  @override
  Stream<List<BiometricCheckIn>> watchHistory(String userId,
          {int limit = 2000}) =>
      Stream.value(historial);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
