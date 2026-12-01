// SPEC-322 (CA-10): caracterización de lo que muestra Objetivos y de lo que
// guarda. Se escribió y se dejó en verde contra 7da6e0a (antes de tocar
// `lib/`) y no cambia con el arreglo de layout: los valores, su orden y lo
// que recibe `saveAll` son los mismos, carácter por carácter.
//
// La comparación usa el texto de cada tarjeta normalizado (espacios de no
// separación y marcadores de íconos como espacios simples), para que no dependa
// de en cuántas piezas de texto se reparte la fila.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:elena_app/src/features/goals/domain/user_goal.dart';
import 'package:elena_app/src/features/goals/presentation/goal_setup_screen.dart';

import '../../../router/_support/app_harness.dart';
import '_support/goal_harness.dart';

/// Esta prueba mira valores, no layout: contra 7da6e0a la fila "Actual →
/// Elena" desborda unos píxeles (ese es el fallo de SPEC-322, que prueban
/// otros archivos). Aquí el aviso de desborde se ignora para poder fijar los
/// valores contra el código anterior.
void ignorarDesbordes() {
  final previo = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails detalles) {
    if (detalles.exceptionAsString().contains('overflowed')) return;
    previo?.call(detalles);
  };
  addTearDown(() => FlutterError.onError = previo);
}

void main() {
  setUpAll(prepararEntornoDePrueba);

  // Texto de cada tarjeta, en el orden de GoalType.values.
  const esperadoTarjetas = <GoalType, String>{
    GoalType.weightTarget:
        'Peso Objetivo Riesgo aumentado Actual: 86.0 kg Elena: 78.5 kg ✓ 58.9 '
            'kg 98.1 kg ¿Por qué este objetivo? Tu masa magra es 62.8 kg. Llegar a '
            '78.5 kg preserva músculo mientras reduce la grasa que limita tu IMR.',
    GoalType.bodyFatTarget:
        'Grasa Corporal Obesidad Actual: 27% Elena: 20% ✓ 15% 25% ¿Por qué este '
            'objetivo? Estás en zona Obesidad (27%). El rango Fitness para hombres '
            'es 14–17%. Alcanzar Promedio activa sensibilidad a la insulina y '
            'mejora tu bloque de Estructura en el IMR.',
    GoalType.fastingDaysPerWeek:
        'Días de Ayuno Alta consistencia Actual: 6 días/sem Elena: 5 días/sem ✓ '
            '4 días/sem 6 días/sem ¿Por qué este objetivo? Tu adherencia actual es '
            '6.0 días/semana. La investigación muestra que mantener el protocolo ≥5 '
            'días activa adaptaciones metabólicas sostenidas que no ocurren con '
            'menos frecuencia.',
    GoalType.exerciseMinPerDay:
        'Ejercicio Diario Cardio diario + Fuerza funcional (estimado) Actual: '
            '20 min/día Elena: 35 min/día ✓ 26 min/día 44 min/día ¿Por qué este '
            'objetivo? Tu zona actual (Alto) prioriza reducción de grasa mientras '
            'preservas músculo. Protocolo recomendado: · 3 días — cardio moderado-'
            'intenso: caminata rápida, bici o natación (30-40 min) · 2 días — '
            'fuerza funcional: sentadillas, peso corporal, mancuernas ligeras '
            '(25-30 min) Tu cintura indica grasa visceral — la caminata diaria de '
            '30+ min es la intervención más efectiva documentada para reducirla. La '
            'combinación genera EPOC (quema elevada post-ejercicio) y preserva tu '
            'masa magra durante el déficit del ayuno. Cada sesión de fuerza mejora '
            'la sensibilidad a la insulina hasta 48 h después.',
    GoalType.sleepHoursPerNight:
        'Sueño En rango óptimo Actual: 8.0 h/noche Elena: 8.0 h/noche ✓ 6.0 '
            'h/noche 10.0 h/noche ¿Por qué este objetivo? 7–9 horas optimizan la '
            'regulación de cortisol y grelina. En ese rango, tu ayuno es '
            'significativamente más eficiente porque el hambre hormonal se regula '
            'durante la noche.',
    GoalType.hydrationLitersPerDay:
        'Hidratación Nivel estimado (sin registro) Actual: 1.50 L/día Elena: '
            '3.00 L/día ✓ 2.25 L/día 3.75 L/día ¿Por qué este objetivo? Tu cuerpo '
            'necesita 3.00 L/día: 35 ml × 86 kg. La hidratación adecuada mejora el '
            'transporte de cetonas durante el ayuno y reduce el cortisol de estrés '
            'metabólico.',
    GoalType.nutritionADominantPercent:
        'Nutrición A-dominante Calidad media Actual: 50% Elena: 70% ✓ 53% 88% '
            '¿Por qué este objetivo? Aún no tenemos historial suficiente; partimos '
            'del promedio poblacional (50%). El sistema metabólico se vuelve más '
            'eficiente cuando llegas a 70%: la insulina baja, el ayuno siguiente se '
            'sostiene mejor y la flexibilidad metabólica se consolida.',
  };

  // Metas que recibe saveAll al confirmar sin tocar nada:
  // tipo -> [targetValue, startValue].
  const esperadoGuardado = <GoalType, List<double>>{
    GoalType.weightTarget: [78.5, 86.0],
    GoalType.bodyFatTarget: [20.0, 27.0],
    GoalType.exerciseMinPerDay: [35.0, 20.0],
    GoalType.hydrationLitersPerDay: [3.0, 1.5],
    GoalType.nutritionADominantPercent: [70.0, 50.0],
  };

  testWidgets('cada tarjeta muestra los mismos valores', (tester) async {
    ignorarDesbordes();
    await montarPantallaDeObjetivos(tester, alto: 4000);
    final tarjetas = find.byType(GoalSuggestionCard);
    expect(tarjetas, findsNWidgets(GoalType.values.length));
    final reales = <GoalType, String>{};
    for (var i = 0; i < GoalType.values.length; i++) {
      reales[GoalType.values[i]] =
          textoNormalizado(richTextsDe(tester, tarjetas.at(i)));
    }
    expect(reales, esperadoTarjetas);
  });

  testWidgets('confirmar sin tocar nada guarda las mismas metas',
      (tester) async {
    ignorarDesbordes();
    final repo = await montarPantallaDeObjetivos(tester, alto: 4000);
    final boton = find.byType(ElevatedButton);
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pump();
    await tester.pump();
    expect(repo.guardados, hasLength(1));
    final reales = <GoalType, List<double>>{
      for (final e in repo.guardados.single.entries)
        e.key: [e.value.targetValue, e.value.startValue],
    };
    expect(repo.guardados.single.values.every((g) => g.isActive), isTrue);
    expect(reales, esperadoGuardado);
  });
}
