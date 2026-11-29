// SPEC-322: la tarjeta de metas (GoalSuggestionCard) no corta texto.
//
// Cubre CA-2 a CA-8 y CA-11. Datos ficticios, sin Firebase ni red.
// Un `testWidgets` por combinación, con nombre
// "<tipo> <activa|apagada> <ancho> ×<escala>", para que el reporte diga cuál
// falló. La tarjeta se monta con el `MinSizeTextScaler` real (SPEC-309), el
// tema real y el mismo margen lateral que en la pantalla (24 pt por lado).

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:elena_app/src/core/accessibility/min_size_text_scaler.dart';
import 'package:elena_app/src/core/theme/app_theme.dart';
import 'package:elena_app/src/features/goals/application/goal_suggestion_engine.dart';
import 'package:elena_app/src/features/goals/domain/user_goal.dart';
import 'package:elena_app/src/features/goals/presentation/goal_setup_screen.dart';

import '../../../router/_support/app_harness.dart';
import '_support/goal_harness.dart';

/// Anchos de iPhone (P4): SE con Zoom, SE/mini, referencia y Pro Max.
const List<double> kAnchos = [320, 375, 390, 430];

/// Escaladores (P3): normal, el de SPEC-314 y el mayor tamaño de
/// accesibilidad de iOS.
const List<double> kEscalas = [1.0, 2.0, 3.12];

/// La etiqueta de estado más larga que genera el motor
/// (`goal_suggestion_engine.dart`, "Sin actividad" más el tipo de ejercicio).
const String kEtiquetaLarga =
    'Sin actividad · Fuerza progresiva + Cardio zona 2';

/// Valores de la prueba para cada tipo: el caso más largo dentro del rango del
/// deslizador. `sugerido` es lo que propone Elena; `distinto` es un valor que
/// la persona movió (para que aparezca "↺ Sugerencia de Elena").
typedef _Valores = ({double actual, double sugerido, double distinto});

_Valores _valores(GoalType tipo) {
  switch (tipo) {
    case GoalType.weightTarget:
      return (actual: 150.0, sugerido: 112.5, distinto: 120.0);
    case GoalType.bodyFatTarget:
      return (actual: 45.0, sugerido: 40.0, distinto: 42.0);
    case GoalType.fastingDaysPerWeek:
      return (actual: 7.0, sugerido: 7.0, distinto: 6.0);
    case GoalType.exerciseMinPerDay:
      return (actual: 120.0, sugerido: 120.0, distinto: 110.0);
    case GoalType.sleepHoursPerNight:
      return (actual: 10.0, sugerido: 10.0, distinto: 9.5);
    case GoalType.hydrationLitersPerDay:
      return (actual: 0.0, sugerido: 4.0, distinto: 3.5);
    case GoalType.nutritionADominantPercent:
      return (actual: 90.0, sugerido: 90.0, distinto: 85.0);
  }
}

/// Explicación real del motor para el tipo (perfil ficticio).
String _explicacion(GoalType tipo) =>
    GoalSuggestionEngine.suggest(usuarioFicticio())[tipo]!.rationale;

GoalDraft _borrador(
  GoalType tipo, {
  required bool activa,
  required bool igualASugerencia,
  String etiqueta = kEtiquetaLarga,
}) {
  final v = _valores(tipo);
  return GoalDraft(
    type: tipo,
    target: igualASugerencia ? v.sugerido : v.distinto,
    current: v.actual,
    rationale: _explicacion(tipo),
    statusLabel: etiqueta,
    isActive: activa,
    originalSuggestion: v.sugerido,
  );
}

Future<void> _montar(
  WidgetTester tester,
  GoalDraft borrador, {
  required double ancho,
  required double escala,
  bool conPiso = true,
  ValueChanged<GoalDraft>? onChanged,
}) async {
  FuentesLocales.instalar();
  tester.view.physicalSize = Size(ancho, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final TextScaler base = TextScaler.linear(escala);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: conPiso ? MinSizeTextScaler(base) : base,
        ),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: GoalSuggestionCard(
            draft: borrador,
            onChanged: onChanged ?? (_) {},
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Finder get _tarjeta => find.byType(GoalSuggestionCard);

// ---------------------------------------------------------------------------
// Recorrido de textos
// ---------------------------------------------------------------------------

/// Los `RichText` de la tarjeta (incluye los de hijos ocultos).
List<Element> _parrafos(Finder raiz) => find
    .descendant(
      of: raiz,
      matching: find.byType(RichText),
      skipOffstage: false,
    )
    .evaluate()
    .toList();

// ---------------------------------------------------------------------------
// Verificaciones
// ---------------------------------------------------------------------------

/// Alturas (redondeadas) de las líneas que ocupa el tramo [ini, fin) del
/// párrafo. Con `BoxHeightStyle.max` todas las cajas de una línea comparten
/// la misma altura, aunque mezclen tamaños de letra.
Set<int> _lineasDe(RenderParagraph ro, int ini, int fin) => {
      for (final caja in ro.getBoxesForSelection(
        TextSelection(baseOffset: ini, extentOffset: fin),
        boxHeightStyle: ui.BoxHeightStyle.max,
      ))
        caja.top.round(),
    };

final RegExp _cifra = RegExp(
  r'(\d+(?:\.\d+)?)([  ])?(kg|días/sem|min/día|h/noche|L/día|%)',
);

/// CA-2/CA-3: sin excepción; CA-4: cifras completas; CA-6: etiqueta completa.
void _verificar(WidgetTester tester, GoalDraft borrador, String contexto) {
  expect(tester.takeException(), isNull, reason: contexto);

  var vioEtiqueta = false;
  var cifrasRevisadas = 0;
  for (final elemento in _parrafos(_tarjeta)) {
    final rt = elemento.widget as RichText;
    final ro = elemento.renderObject! as RenderParagraph;
    final plano = rt.text.toPlainText();

    expect(rt.overflow, isNot(TextOverflow.ellipsis),
        reason: '$contexto: "$plano" no debe llevar puntos suspensivos');
    expect(rt.maxLines, isNull,
        reason: '$contexto: "$plano" no debe limitar sus líneas');
    expect(ro.didExceedMaxLines, isFalse, reason: '$contexto: "$plano"');

    if (borrador.statusLabel.isNotEmpty && plano == borrador.statusLabel) {
      vioEtiqueta = true;
    }
    if (plano == borrador.rationale) continue;
    // Los hijos que `AnimatedCrossFade` deja ocultos se miden con ancho 0:
    // no se ven y no hay nada que comprobar.
    if (ro.constraints.maxWidth <= 0) continue;
    cifrasRevisadas += _verificarCifras(rt, ro, plano, contexto);
  }
  // Actual, sugerido y, con la meta activa, los dos extremos del deslizador.
  // (Una tarjeta sin etiqueta y en cero también muestra sus dos cifras.)
  expect(cifrasRevisadas, borrador.isActive ? 4 : 2,
      reason: '$contexto: cifras revisadas');
  if (borrador.statusLabel.isNotEmpty) {
    expect(vioEtiqueta, isTrue,
        reason: '$contexto: la etiqueta de estado debe verse completa');
  }
}

/// CA-4: el número nunca se parte; la unidad solo puede saltar de línea si la
/// cifra con su unidad no cabe sola en el ancho disponible.
int _verificarCifras(
  RichText rt,
  RenderParagraph ro,
  String plano,
  String contexto,
) {
  var revisadas = 0;
  for (final m in _cifra.allMatches(plano)) {
    revisadas++;
    final String numero = m.group(1)!;
    final int iniNumero = m.start;
    final int finNumero = m.start + numero.length;
    final int finUnidad = m.end;

    expect(_lineasDe(ro, iniNumero, finNumero), hasLength(1),
        reason: '$contexto: el número "$numero" en "$plano" se partió');

    if (_lineasDe(ro, iniNumero, finUnidad).length == 1) continue;

    // La unidad saltó: solo vale si número + unidad no caben en una línea.
    final TextSpan raiz = rt.text as TextSpan;
    final InlineSpan? tramo =
        raiz.getSpanForPosition(TextPosition(offset: iniNumero));
    final TextStyle estilo =
        (raiz.style ?? const TextStyle()).merge(tramo?.style);
    final painter = TextPainter(
      text: TextSpan(
        text: '$numero ${m.group(3)}',
        style: estilo,
      ),
      textDirection: TextDirection.ltr,
      textScaler: rt.textScaler,
    )..layout();
    final double disponible = ro.constraints.maxWidth;
    expect(painter.width, greaterThan(disponible),
        reason: '$contexto: la unidad de "${m.group(0)}" saltó de línea en '
            '"$plano" aunque cabía junto al número '
            '(${painter.width} <= $disponible)');
  }
  return revisadas;
}

// ---------------------------------------------------------------------------
// Contraste (WCAG 2.2)
// ---------------------------------------------------------------------------

double _contraste(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double claro = la > lb ? la : lb;
  final double oscuro = la > lb ? lb : la;
  return (claro + 0.05) / (oscuro + 0.05);
}

const Color _fondoPantalla = Color(0xFF0F172A);

void main() {
  setUpAll(prepararEntornoDePrueba);

  // -------------------------------------------------------------------------
  // CA-2, CA-3, CA-4, CA-6: matriz tipo × estado × ancho × escala
  // -------------------------------------------------------------------------
  group('no desborda ni corta texto', () {
    for (final tipo in GoalType.values) {
      for (final activa in [true, false]) {
        for (final ancho in kAnchos) {
          for (final escala in kEscalas) {
            final nombre = '${tipo.name} ${activa ? 'activa' : 'apagada'} '
                '${ancho.toInt()} ×$escala';
            testWidgets(nombre, (tester) async {
              // Valor distinto de la sugerencia: aparece "↺ Sugerencia".
              var b = _borrador(tipo, activa: activa, igualASugerencia: false);
              await _montar(tester, b, ancho: ancho, escala: escala);
              _verificar(tester, b, '$nombre (distinto)');
              expect(find.text('↺ Sugerencia de Elena'), findsOneWidget);

              // Explicación desplegada.
              if (activa) {
                await tester.tap(find.text('¿Por qué este objetivo?'));
                await tester.pumpAndSettle();
                _verificar(tester, b, '$nombre (explicación)');
              }

              // Valor igual a la sugerencia: aparece "✓".
              b = _borrador(tipo, activa: activa, igualASugerencia: true);
              await _montar(tester, b, ancho: ancho, escala: escala);
              _verificar(tester, b, '$nombre (igual)');
              expect(find.text('↺ Sugerencia de Elena'), findsNothing);
            });
          }
        }
      }
    }

    // Etiqueta vacía y valores en cero (fallback de la pantalla).
    for (final ancho in kAnchos) {
      for (final escala in kEscalas) {
        final nombre = 'sin etiqueta y en cero ${ancho.toInt()} ×$escala';
        testWidgets(nombre, (tester) async {
          for (final tipo in GoalType.values) {
            final b = GoalDraft(
              type: tipo,
              target: 0,
              current: 0,
              rationale: '',
              statusLabel: '',
              isActive: false,
            );
            await _montar(tester, b, ancho: ancho, escala: escala);
            _verificar(tester, b, '$nombre ${tipo.name}');
          }
        });
      }
    }
  });

  // -------------------------------------------------------------------------
  // CA-5: una línea cuando cabe
  // -------------------------------------------------------------------------
  testWidgets('la fila "Actual → Elena" cabe en una línea a 390 pt ×1.0',
      (tester) async {
    final b = GoalDraft(
      type: GoalType.weightTarget,
      target: 75.5,
      current: 82.0,
      rationale: 'x',
      statusLabel: 'Riesgo aumentado',
      isActive: true,
      originalSuggestion: 75.5,
    );
    await _montar(tester, b, ancho: 390, escala: 1.0);
    expect(tester.takeException(), isNull);
    // Todas las piezas de la fila quedan a la misma altura: una sola línea.
    double centroY(Finder f) => tester.getCenter(f).dy;
    final double y = centroY(find.text('Actual:'));
    for (final pieza in ['82.0 kg', 'Elena:', '75.5 kg', '✓']) {
      expect(centroY(find.text(pieza)), closeTo(y, 2),
          reason: '"$pieza" cayó a otra línea');
    }
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
    expect(tester.getCenter(find.byIcon(Icons.arrow_forward_rounded)).dy,
        closeTo(y, 2));
  });

  // -------------------------------------------------------------------------
  // CA-7: tamaño declarado de 12,5 pt o más (sin el piso del escalador)
  // -------------------------------------------------------------------------
  group('tamaño declarado', () {
    for (final tipo in GoalType.values) {
      for (final activa in [true, false]) {
        testWidgets('${tipo.name} ${activa ? 'activa' : 'apagada'}',
            (tester) async {
          final b = _borrador(tipo, activa: activa, igualASugerencia: false);
          await _montar(tester, b, ancho: 390, escala: 1.0, conPiso: false);
          final menores = <String>[];
          for (final elemento in _parrafos(_tarjeta)) {
            for (final t in tramosDe(elemento.widget as RichText)) {
              final double? tam = t.estilo.fontSize;
              if (tam == null || tam < kMinReadableFontSize) {
                menores.add('"${t.texto}" = $tam');
              }
            }
          }
          expect(menores, isEmpty,
              reason: 'textos declarados por debajo de 12,5 pt');
        });
      }
    }
  });

  // -------------------------------------------------------------------------
  // CA-8: contraste de 4,5:1 o más
  // -------------------------------------------------------------------------
  group('contraste', () {
    for (final tipo in GoalType.values) {
      for (final activa in [true, false]) {
        testWidgets('${tipo.name} ${activa ? 'activa' : 'apagada'}',
            (tester) async {
          final b = _borrador(tipo, activa: activa, igualASugerencia: false);
          await _montar(tester, b, ancho: 390, escala: 1.0);

          final Color pilar = UserGoal(
            type: tipo,
            targetValue: 0,
            startValue: 0,
            createdAt: DateTime(2026),
          ).pillarColor;
          final Color tarjeta = activa
              ? Color.alphaBlend(pilar.withValues(alpha: 0.07), _fondoPantalla)
              : const Color(0xFF1E293B);
          final Color c = activa ? pilar : Colors.white24;
          final Color pildora =
              Color.alphaBlend(c.withValues(alpha: 0.12), tarjeta);
          final Color explicacion =
              Color.alphaBlend(Colors.white.withValues(alpha: 0.03), tarjeta);

          final bajos = <String>[];
          var revisados = 0;
          for (final elemento in _parrafos(_tarjeta)) {
            final rt = elemento.widget as RichText;
            final plano = rt.text.toPlainText();
            final Color fondo = plano == b.statusLabel
                ? pildora
                : plano == b.rationale
                    ? explicacion
                    : tarjeta;
            for (final t in tramosDe(rt)) {
              final Color? tinta = t.estilo.color;
              expect(tinta, isNotNull, reason: '"${t.texto}" sin color');
              final Color visible = Color.alphaBlend(tinta!, fondo);
              final double ratio = _contraste(visible, fondo);
              revisados++;
              if (ratio < 4.5) {
                bajos.add('"${t.texto}" ${ratio.toStringAsFixed(2)}:1');
              }
            }
          }
          expect(revisados, greaterThan(5));
          expect(bajos, isEmpty, reason: 'contraste menor a 4,5:1');
        });
      }
    }
  });

  // -------------------------------------------------------------------------
  // CA-11: interacción intacta
  // -------------------------------------------------------------------------
  group('interacción', () {
    testWidgets('el interruptor invierte isActive', (tester) async {
      final cambios = <GoalDraft>[];
      final b = _borrador(GoalType.weightTarget,
          activa: true, igualASugerencia: true);
      await _montar(tester, b, ancho: 390, escala: 1.0, onChanged: cambios.add);
      await tester.tap(find.byType(AnimatedAlign));
      await tester.pump();
      expect(cambios, hasLength(1));
      expect(cambios.single.isActive, isFalse);
      expect(cambios.single.target, b.target);

      final apagada = _borrador(GoalType.weightTarget,
          activa: false, igualASugerencia: true);
      await _montar(tester, apagada,
          ancho: 390, escala: 1.0, onChanged: cambios.add);
      await tester.tap(find.byType(AnimatedAlign));
      await tester.pump();
      expect(cambios.last.isActive, isTrue);
    });

    testWidgets('el deslizador entrega el valor redondeado por _snap',
        (tester) async {
      final cambios = <GoalDraft>[];
      final b = _borrador(GoalType.weightTarget,
          activa: true, igualASugerencia: true);
      await _montar(tester, b, ancho: 390, escala: 1.0, onChanged: cambios.add);
      await tester.drag(find.byType(Slider), const Offset(-60, 0));
      await tester.pump();
      expect(cambios, isNotEmpty);
      final double v = cambios.last.target;
      expect(v, isNot(b.target));
      expect((v * 2) % 1, 0, reason: 'el peso va en pasos de 0,5 kg');
      expect(v, inInclusiveRange(84.375, 140.625));
    });

    testWidgets('el deslizador de ejercicio va en pasos de 5', (tester) async {
      final cambios = <GoalDraft>[];
      final b = _borrador(GoalType.exerciseMinPerDay,
          activa: true, igualASugerencia: true);
      await _montar(tester, b, ancho: 390, escala: 1.0, onChanged: cambios.add);
      await tester.drag(find.byType(Slider), const Offset(-60, 0));
      await tester.pump();
      expect(cambios, isNotEmpty);
      expect(cambios.last.target % 5, 0);
    });

    testWidgets('"↺ Sugerencia de Elena" vuelve a la sugerencia',
        (tester) async {
      final cambios = <GoalDraft>[];
      final b = _borrador(GoalType.weightTarget,
          activa: true, igualASugerencia: false);
      await _montar(tester, b, ancho: 390, escala: 1.0, onChanged: cambios.add);
      await tester.tap(find.text('↺ Sugerencia de Elena'));
      await tester.pump();
      expect(cambios, hasLength(1));
      expect(cambios.single.target, b.originalSuggestion);
    });

    testWidgets('"¿Por qué este objetivo?" muestra y oculta la explicación',
        (tester) async {
      final b = _borrador(GoalType.weightTarget,
          activa: true, igualASugerencia: true);
      await _montar(tester, b, ancho: 390, escala: 1.0);
      AnimatedCrossFade explicacion() => tester
          .widgetList<AnimatedCrossFade>(find.byType(AnimatedCrossFade))
          .last;

      expect(find.text('¿Por qué este objetivo?'), findsOneWidget);
      expect(explicacion().crossFadeState, CrossFadeState.showSecond);

      await tester.tap(find.text('¿Por qué este objetivo?'));
      await tester.pumpAndSettle();
      expect(find.text('Ocultar explicación'), findsOneWidget);
      expect(explicacion().crossFadeState, CrossFadeState.showFirst);

      await tester.tap(find.text('Ocultar explicación'));
      await tester.pumpAndSettle();
      expect(find.text('¿Por qué este objetivo?'), findsOneWidget);
      expect(explicacion().crossFadeState, CrossFadeState.showSecond);
    });
  });
}
