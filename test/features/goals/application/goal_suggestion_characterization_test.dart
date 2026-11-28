// SPEC-310 (no regresión 2): pruebas de caracterización del motor de objetivos
// con los 8 casos compartidos (test/fixtures/metabolic_cases.json).
//
// Fijan lo que el motor sugiere HOY para peso, grasa y ejercicio: estado,
// meta, si se activa y texto. Ninguno de los 8 casos queda a menos de 0,05 de
// un corte ACE, así que SPEC-310 no debe cambiar ninguno de estos resultados.
//
// Los valores `actual` y `meta` se comparan con tolerancia de 0,051: SPEC-310
// pasa a usar el % redondeado a 1 decimal (p. ej. 12,05 -> 12,1) y esa
// diferencia no se ve (la tarjeta de objetivo muestra enteros). Estado, texto
// y activación se comparan exactos.

import 'dart:convert';
import 'dart:io';

import 'package:elena_app/src/features/goals/application/goal_suggestion_engine.dart';
import 'package:elena_app/src/features/goals/domain/user_goal.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _Esperado {
  const _Esperado({
    required this.caso,
    required this.tipo,
    required this.actual,
    required this.meta,
    required this.activar,
    required this.estado,
    required this.texto,
  });

  final String caso;
  final GoalType tipo;
  final double actual;
  final double meta;
  final bool activar;
  final String estado;

  /// Texto completo. Para ejercicio solo la primera línea (el resto es el
  /// protocolo, que depende de la zona y lo cubre el estado).
  final String texto;
}

const List<_Esperado> _esperados = [
  _Esperado(
    caso: "mujer_sin_cadera",
    tipo: GoalType.weightTarget,
    actual: 65.0,
    meta: 64.0,
    activar: false,
    estado: "En rango saludable",
    texto:
        "Tu composición ya está en rango. El objetivo es mantener el peso que sostiene tu masa magra actual.",
  ),
  _Esperado(
    caso: "mujer_sin_cadera",
    tipo: GoalType.bodyFatTarget,
    actual: 25.0,
    meta: 24.0,
    activar: true,
    estado: "Promedio",
    texto:
        "Estás en zona Promedio (25%). El rango Fitness para mujeres es 21–24%. Alcanzar Fitness activa sensibilidad a la insulina y mejora tu bloque de Estructura en el IMR.",
  ),
  _Esperado(
    caso: "mujer_sin_cadera",
    tipo: GoalType.exerciseMinPerDay,
    actual: 20.0,
    meta: 35.0,
    activar: true,
    estado: "Fuerza + Cardio moderado (estimado)",
    texto:
        "Tu zona (Promedio) es ideal para recomposición corporal: ganar músculo mientras reduces grasa.",
  ),
  _Esperado(
    caso: "mujer_con_cadera",
    tipo: GoalType.weightTarget,
    actual: 65.0,
    meta: 58.5,
    activar: true,
    estado: "Por encima del rango óptimo",
    texto:
        "Tu masa magra es 44.3 kg. Llegar a 58.3 kg preserva músculo mientras reduce la grasa que limita tu IMR.",
  ),
  _Esperado(
    caso: "mujer_con_cadera",
    tipo: GoalType.bodyFatTarget,
    actual: 31.89,
    meta: 24.0,
    activar: true,
    estado: "Promedio",
    texto:
        "Estás en zona Promedio (32%). El rango Fitness para mujeres es 21–24%. Alcanzar Fitness activa sensibilidad a la insulina y mejora tu bloque de Estructura en el IMR.",
  ),
  _Esperado(
    caso: "mujer_con_cadera",
    tipo: GoalType.exerciseMinPerDay,
    actual: 20.0,
    meta: 35.0,
    activar: true,
    estado: "Fuerza + Cardio moderado (estimado)",
    texto:
        "Tu zona (Promedio) es ideal para recomposición corporal: ganar músculo mientras reduces grasa.",
  ),
  _Esperado(
    caso: "hombre_promedio",
    tipo: GoalType.weightTarget,
    actual: 85.0,
    meta: 82.5,
    activar: true,
    estado: "Riesgo aumentado",
    texto:
        "Tu masa magra es 68.7 kg. Llegar a 82.7 kg preserva músculo mientras reduce la grasa que limita tu IMR.",
  ),
  _Esperado(
    caso: "hombre_promedio",
    tipo: GoalType.bodyFatTarget,
    actual: 19.21,
    meta: 17.0,
    activar: true,
    estado: "Promedio",
    texto:
        "Estás en zona Promedio (19%). El rango Fitness para hombres es 14–17%. Alcanzar Fitness activa sensibilidad a la insulina y mejora tu bloque de Estructura en el IMR.",
  ),
  _Esperado(
    caso: "hombre_promedio",
    tipo: GoalType.exerciseMinPerDay,
    actual: 20.0,
    meta: 35.0,
    activar: true,
    estado: "Fuerza + Cardio moderado (estimado)",
    texto:
        "Tu zona (Promedio) es ideal para recomposición corporal: ganar músculo mientras reduces grasa.",
  ),
  _Esperado(
    caso: "hombre_sobrepeso",
    tipo: GoalType.weightTarget,
    actual: 100.0,
    meta: 93.5,
    activar: true,
    estado: "Riesgo aumentado",
    texto:
        "Tu masa magra es 74.8 kg. Llegar a 93.5 kg preserva músculo mientras reduce la grasa que limita tu IMR.",
  ),
  _Esperado(
    caso: "hombre_sobrepeso",
    tipo: GoalType.bodyFatTarget,
    actual: 25.16,
    meta: 20.0,
    activar: true,
    estado: "Obesidad",
    texto:
        "Estás en zona Obesidad (25%). El rango Fitness para hombres es 14–17%. Alcanzar Promedio activa sensibilidad a la insulina y mejora tu bloque de Estructura en el IMR.",
  ),
  _Esperado(
    caso: "hombre_sobrepeso",
    tipo: GoalType.exerciseMinPerDay,
    actual: 20.0,
    meta: 35.0,
    activar: true,
    estado: "Cardio diario + Fuerza funcional (estimado)",
    texto:
        "Tu zona actual (Alto) prioriza reducción de grasa mientras preservas músculo.",
  ),
  _Esperado(
    caso: "hombre_atletico",
    tipo: GoalType.weightTarget,
    actual: 75.0,
    meta: 75.0,
    activar: false,
    estado: "En rango saludable",
    texto:
        "Tu composición ya está en rango. El objetivo es mantener el peso que sostiene tu masa magra actual.",
  ),
  _Esperado(
    caso: "hombre_atletico",
    tipo: GoalType.bodyFatTarget,
    actual: 12.05,
    meta: 12.05,
    activar: false,
    estado: "Atletas",
    texto:
        "Tu %grasa ya está en zona Atletas. El objetivo es mantener o mejorar gradualmente.",
  ),
  _Esperado(
    caso: "hombre_atletico",
    tipo: GoalType.exerciseMinPerDay,
    actual: 20.0,
    meta: 45.0,
    activar: true,
    estado: "Fuerza periodizada + Cardio activo (estimado)",
    texto:
        "Tu composición atlética soporta entrenamiento de alto rendimiento y periodización estructurada.",
  ),
  _Esperado(
    caso: "mujer_joven",
    tipo: GoalType.weightTarget,
    actual: 58.0,
    meta: 58.0,
    activar: false,
    estado: "En rango saludable",
    texto:
        "Tu composición ya está en rango. El objetivo es mantener el peso que sostiene tu masa magra actual.",
  ),
  _Esperado(
    caso: "mujer_joven",
    tipo: GoalType.bodyFatTarget,
    actual: 24.09,
    meta: 24.09,
    activar: false,
    estado: "Fitness",
    texto:
        "Tu %grasa ya está en zona Fitness. El objetivo es mantener o mejorar gradualmente.",
  ),
  _Esperado(
    caso: "mujer_joven",
    tipo: GoalType.exerciseMinPerDay,
    actual: 20.0,
    meta: 40.0,
    activar: true,
    estado: "Fuerza progresiva + HIIT (estimado)",
    texto:
        "Tu zona Fitness permite entrenamientos de mayor intensidad para seguir mejorando composición corporal.",
  ),
  _Esperado(
    caso: "mujer_mayor",
    tipo: GoalType.weightTarget,
    actual: 72.0,
    meta: 59.0,
    activar: true,
    estado: "Riesgo aumentado",
    texto:
        "Tu masa magra es 42.5 kg. Llegar a 59.1 kg preserva músculo mientras reduce la grasa que limita tu IMR.",
  ),
  _Esperado(
    caso: "mujer_mayor",
    tipo: GoalType.bodyFatTarget,
    actual: 40.94,
    meta: 28.0,
    activar: true,
    estado: "Obesidad",
    texto:
        "Estás en zona Obesidad (41%). El rango Fitness para mujeres es 21–24%. Alcanzar Promedio activa sensibilidad a la insulina y mejora tu bloque de Estructura en el IMR.",
  ),
  _Esperado(
    caso: "mujer_mayor",
    tipo: GoalType.exerciseMinPerDay,
    actual: 20.0,
    meta: 35.0,
    activar: true,
    estado: "Cardio diario + Fuerza funcional (estimado)",
    texto:
        "Tu zona actual (Alto) prioriza reducción de grasa mientras preservas músculo.",
  ),
  _Esperado(
    caso: "hombre_mayor",
    tipo: GoalType.weightTarget,
    actual: 82.0,
    meta: 75.5,
    activar: true,
    estado: "Riesgo aumentado",
    texto:
        "Tu masa magra es 60.5 kg. Llegar a 75.6 kg preserva músculo mientras reduce la grasa que limita tu IMR.",
  ),
  _Esperado(
    caso: "hombre_mayor",
    tipo: GoalType.bodyFatTarget,
    actual: 26.28,
    meta: 20.0,
    activar: true,
    estado: "Obesidad",
    texto:
        "Estás en zona Obesidad (26%). El rango Fitness para hombres es 14–17%. Alcanzar Promedio activa sensibilidad a la insulina y mejora tu bloque de Estructura en el IMR.",
  ),
  _Esperado(
    caso: "hombre_mayor",
    tipo: GoalType.exerciseMinPerDay,
    actual: 20.0,
    meta: 35.0,
    activar: true,
    estado: "Cardio diario + Fuerza funcional (estimado)",
    texto:
        "Tu zona actual (Alto) prioriza reducción de grasa mientras preservas músculo.",
  ),
];

UserModel _usuarioDe(Map<String, dynamic> c) {
  final i = c['input'] as Map<String, dynamic>;
  final e = c['expected'] as Map<String, dynamic>;
  return UserModel(
    age: i['age'] as int,
    gender: i['gender'] == 'male' ? 'M' : 'F',
    weight: (i['weightKg'] as num).toDouble(),
    height: (i['heightCm'] as num).toDouble(),
    waistCircumference: (i['waistCm'] as num).toDouble(),
    neckCircumference: (i['neckCm'] as num).toDouble(),
    hipCircumference: (i['hipCm'] as num?)?.toDouble(),
    bodyFatPercentage: (e['bodyFatPct'] as num?)?.toDouble(),
    profile: CircadianProfile(
      wakeUpTime: DateTime(2026, 1, 1, 6),
      sleepTime: DateTime(2026, 1, 1, 22),
    ),
  );
}

void main() {
  final Map<String, dynamic> fixtures = jsonDecode(
    File('test/fixtures/metabolic_cases.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final List<Map<String, dynamic>> casos =
      (fixtures['cases'] as List).cast<Map<String, dynamic>>();

  test('el archivo compartido conserva los 8 casos de hoy', () {
    final nombres = casos.map((c) => c['name']).toSet();
    for (final e in _esperados) {
      expect(nombres, contains(e.caso));
    }
    expect(_esperados.length, 24); // 8 casos x peso, grasa y ejercicio
  });

  for (final e in _esperados) {
    test('sugerencia de ${e.tipo.name} para ${e.caso} no cambia', () {
      final caso = casos.firstWhere((c) => c['name'] == e.caso);
      final GoalSuggestion s =
          GoalSuggestionEngine.suggest(_usuarioDe(caso))[e.tipo]!;
      expect(s.currentStatusLabel, e.estado);
      expect(s.shouldActivate, e.activar);
      expect(s.currentValue, closeTo(e.actual, 0.051));
      expect(s.suggestedTarget, closeTo(e.meta, 0.051));
      if (e.tipo == GoalType.exerciseMinPerDay) {
        expect(s.rationale.split('\n').first, e.texto);
      } else {
        expect(s.rationale, e.texto);
      }
    });
  }
}
