// SPEC-322: apoyo de las pruebas de Objetivos (pantalla y tarjeta).
//
// Datos ficticios, sin Firebase ni red. Las fuentes de `google_fonts` salen
// del Roboto local que ya usa la prueba de SPEC-316.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:elena_app/src/core/accessibility/min_size_text_scaler.dart';
import 'package:elena_app/src/core/theme/app_theme.dart';
import 'package:elena_app/src/features/exercise/application/last_week_exercise_provider.dart';
import 'package:elena_app/src/features/goals/application/goal_notifier.dart';
import 'package:elena_app/src/features/goals/data/goal_repository.dart';
import 'package:elena_app/src/features/goals/domain/goal_repository.dart';
import 'package:elena_app/src/features/goals/domain/user_goal.dart';
import 'package:elena_app/src/features/goals/presentation/goal_setup_screen.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';

import '../../../../router/_support/app_harness.dart';

/// Perfil ficticio (no es una persona real).
UserModel usuarioFicticio() => UserModel(
      id: 'spec322-uid',
      name: 'Prueba Ficticia',
      age: 52,
      gender: 'M',
      weight: 86,
      height: 172,
      waistCircumference: 98,
      neckCircumference: 39,
      bodyFatPercentage: 27,
      profile: CircadianProfile(
        wakeUpTime: DateTime(2026, 1, 1, 6),
        sleepTime: DateTime(2026, 1, 1, 22),
        firstMealGoal: DateTime(2026, 1, 1, 8),
        lastMealGoal: DateTime(2026, 1, 1, 18),
      ),
    );

/// Repositorio de metas que no toca Firebase: devuelve las metas que se le
/// den y registra lo que recibe `saveGoals`.
class RepoDeMetasEspia implements GoalRepository {
  RepoDeMetasEspia([this.iniciales = const <GoalType, UserGoal>{}]);

  final Map<GoalType, UserGoal> iniciales;
  final List<Map<GoalType, UserGoal>> guardados = [];

  @override
  Future<void> saveGoals(String userId, Map<GoalType, UserGoal> goals) async {
    guardados.add(Map<GoalType, UserGoal>.of(goals));
  }

  @override
  Stream<Map<GoalType, UserGoal>> watchGoals(String userId) =>
      Stream.value(iniciales);

  @override
  Future<Map<GoalType, UserGoal>> fetchGoals(String userId) async => iniciales;
}

/// Pantalla de Objetivos montada con el `MinSizeTextScaler` real sobre un
/// escalador lineal de [escala], a [ancho] × [alto] pt.
///
/// Los proveedores se resuelven ANTES de abrir la pantalla (la ruta real está
/// protegida por el router, así que el usuario ya existe al abrirla).
Future<RepoDeMetasEspia> montarPantallaDeObjetivos(
  WidgetTester tester, {
  double ancho = 390,
  double alto = 844,
  double escala = 1.0,
  bool conPiso = true,
  Map<GoalType, UserGoal> metasGuardadas = const <GoalType, UserGoal>{},
}) async {
  FuentesLocales.instalar();
  tester.view.physicalSize = Size(ancho, alto);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repo = RepoDeMetasEspia(metasGuardadas);
  final container = ProviderContainer(overrides: [
    currentUserStreamProvider
        .overrideWith((ref) => Stream.value(usuarioFicticio())),
    lastWeekExerciseProvider.overrideWith((ref) => const Stream.empty()),
    goalRepositoryProvider.overrideWithValue(repo),
  ]);
  addTearDown(container.dispose);

  await container.read(currentUserStreamProvider.future);
  container.read(goalsProvider);
  await tester.pump();
  await tester.pump();

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: conPiso
                ? MinSizeTextScaler(TextScaler.linear(escala))
                : TextScaler.linear(escala),
          ),
          child: child!,
        ),
        home: const GoalSetupScreen(),
      ),
    ),
  );
  await tester.pump();
  return repo;
}

/// Texto visible de un widget, sin marcadores de WidgetSpan ni glifos de
/// íconos (zona de uso privado) y con los espacios de no separación y los
/// saltos convertidos a espacios simples. Así la comparación no depende de
/// cómo se parta el texto en piezas.
String textoNormalizado(Iterable<RichText> textos) {
  final unido = textos.map((t) => t.text.toPlainText()).join(' ');
  return unido
      .replaceAll('\uFFFC', ' ')
      .replaceAll(
        RegExp('[\u{E000}-\u{F8FF}\u{F0000}-\u{10FFFD}]', unicode: true),
        ' ',
      )
      .replaceAll(' ', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Todos los `RichText` dentro de [raiz] (incluye los de hijos ocultos).
List<RichText> richTextsDe(WidgetTester tester, Finder raiz) => tester
    .widgetList<RichText>(
      find.descendant(
        of: raiz,
        matching: find.byType(RichText),
        skipOffstage: false,
      ),
    )
    .toList();

final RegExp _soloIconos =
    RegExp('^[\u{E000}-\u{F8FF}\u{F0000}-\u{10FFFD}\uFFFC]+\$', unicode: true);

/// Cada tramo de texto (no ícono) con su estilo ya heredado.
class Tramo {
  Tramo(this.texto, this.estilo);
  final String texto;
  final TextStyle estilo;
}

List<Tramo> tramosDe(RichText rt) {
  final tramos = <Tramo>[];
  void visitar(InlineSpan span, TextStyle heredado) {
    if (span is! TextSpan) return;
    final TextStyle efectivo =
        span.style == null ? heredado : heredado.merge(span.style);
    final String? texto = span.text;
    if (texto != null && texto.isNotEmpty && !_soloIconos.hasMatch(texto)) {
      tramos.add(Tramo(texto, efectivo));
    }
    for (final hijo in span.children ?? const <InlineSpan>[]) {
      visitar(hijo, efectivo);
    }
  }

  visitar(rt.text, const TextStyle());
  return tramos;
}
