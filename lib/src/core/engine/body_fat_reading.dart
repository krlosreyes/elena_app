// SPEC-310: lectura única del % de grasa guardado (regla R1) y formato.
//
// Del % guardado en el perfil o en el historial se obtiene UNA sola lectura:
//
//  - [BodyFatMissing] (sin medir): no hay valor, o es finito y menor o igual
//    a cero. Cada pantalla se comporta como antes ("—", "Sin medir",
//    "Falta cadera", "Aún no tenemos tus medidas").
//  - [BodyFatRemeasure] (repetir medidas): el valor no es finito (NaN, +∞,
//    −∞) o, redondeado a 1 decimal, supera 60,0. No se muestra cifra ni
//    categoría: se pide repetir las medidas.
//  - [BodyFatValue] (válido): cualquier otro caso, incluidos los valores
//    entre 0 y 2. Trae el valor ya redondeado a 1 decimal. El número que se
//    ve, la categoría ACE, la zona de la silueta, el plan de ejercicio y los
//    objetivos salen de ese valor y no del guardado.
//
// Nunca se escribe el valor redondeado en Firestore (R3): el redondeo es
// solo al mostrar o usar el valor.
//
// Misma regla que `src/lib/calculators/bodyComposition.ts` del sitio.
//
// Dart puro: sin Flutter ni Firebase.

import 'package:elena_app/src/core/engine/metabolic_formulas.dart';

/// Por encima de este % (ya redondeado a 1 decimal) la medida se considera
/// poco confiable y se pide repetirla.
const double kBodyFatRemeasureAbove = 60.0;

sealed class BodyFatReading {
  const BodyFatReading();

  /// Construye la lectura R1 a partir del % guardado.
  factory BodyFatReading.from(double? stored) {
    if (stored == null) return const BodyFatMissing();
    if (!stored.isFinite) return const BodyFatRemeasure();
    if (stored <= 0) return const BodyFatMissing();
    final double? rounded = MetabolicFormulas.roundBodyFat(stored);
    if (rounded == null || rounded > kBodyFatRemeasureAbove) {
      return const BodyFatRemeasure();
    }
    return BodyFatValue(rounded);
  }

  /// El valor redondeado si la lectura es válida; si no, null.
  double? get roundedOrNull => switch (this) {
        BodyFatValue(:final rounded) => rounded,
        _ => null,
      };

  /// True si hay que pedir repetir las medidas.
  bool get needsRemeasure => this is BodyFatRemeasure;
}

/// Sin medir: no hay valor, o es finito y menor o igual a cero.
final class BodyFatMissing extends BodyFatReading {
  const BodyFatMissing();
}

/// Repetir medidas: valor no finito, o mayor de 60,0 ya redondeado.
final class BodyFatRemeasure extends BodyFatReading {
  const BodyFatRemeasure();
}

/// Valor válido, ya redondeado a 1 decimal.
final class BodyFatValue extends BodyFatReading {
  const BodyFatValue(this.rounded);
  final double rounded;
}

/// True si un punto del historial se puede dibujar y promediar: es finito y
/// su valor redondeado no pasa de 60,0 (CA-2). Los valores menores o
/// iguales a cero se tratan como hoy (no se filtran aquí).
bool isBodyFatPlottable(double? stored) {
  if (stored == null) return false;
  return BodyFatReading.from(stored) is! BodyFatRemeasure;
}

/// Texto que se muestra cuando el valor no se puede redondear (no finito).
/// Los llamadores pasan antes por [BodyFatReading], así que no debería verse.
const String kBodyFatNoValue = '—';

/// Número con coma decimal y 1 decimal, sin signo: "25,0". El formato no
/// depende del idioma del sistema. Redondea por dentro con
/// [MetabolicFormulas.roundBodyFat] (R2), así que da el mismo número aunque
/// reciba el valor guardado sin redondear (24,95 → "25,0") y aplicarlo dos
/// veces no cambia el resultado. Con un valor no finito devuelve "—" sin
/// lanzar.
String formatBodyFatNumber(double value) {
  final double? rounded = MetabolicFormulas.roundBodyFat(value);
  if (rounded == null) return kBodyFatNoValue;
  return rounded.toStringAsFixed(1).replaceAll('.', ',');
}

/// % de grasa para mostrar: "25,0 %" con espacio de no separación, para que
/// el número y el signo nunca queden en líneas distintas (R2). Con un valor
/// no finito devuelve "—".
String formatBodyFatPct(double value) {
  final String number = formatBodyFatNumber(value);
  return number == kBodyFatNoValue ? number : '$number\u00A0%';
}
