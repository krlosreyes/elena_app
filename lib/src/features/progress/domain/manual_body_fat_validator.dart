// SPEC-310 (CA-10): validador del campo manual de % de grasa del check-in.
//
// Acepta de 3 a 60 y rechaza cualquier valor no finito ("NaN", "Infinity",
// "-Infinity"): `double.tryParse` los acepta y, como las comparaciones con NaN
// dan falso, antes pasaban el rango. El mensaje es el de siempre.
//
// Dart puro: sin Flutter ni Firebase.

/// Mensaje de error del campo.
const String kBodyFatOutOfRangeMessage = 'Valor fuera de rango';

/// Devuelve null si el texto es válido (o está vacío: el campo es opcional);
/// si no, el mensaje de error.
String? validateManualBodyFat(String? text) {
  if (text == null || text.isEmpty) return null;
  final double? n = double.tryParse(text.replaceAll(',', '.'));
  if (n == null || !n.isFinite || n < 3 || n > 60) {
    return kBodyFatOutOfRangeMessage;
  }
  return null;
}
