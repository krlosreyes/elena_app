// SPEC-115: hero display del centro del reloj circadiano.
//
// Reemplaza el bloque "IMR SCORE / 75" original. El IMR sigue
// existiendo y se muestra en Análisis con su rediseño dedicado.
//
// Cuatro modos:
//   A) Ayuno en curso → cronómetro ascendente + próximo hito.
//   B) Ayuno completado hoy → duración total + próximo proyectado.
//   C) En ventana de alimentación → countdown a `windowEnd`.
//   D) Sin estado útil → placeholder + CTA implícito.
//
// Diseño: el contenido vive dentro del "área central segura" del reloj
// (~55% del diámetro) para no chocar con los marcadores de fase del
// aro de ayuno ni con los textos verticales del fondo de ciclos
// biológicos. FittedBox garantiza que el cronómetro siempre encaje
// aunque la fuente del sistema sea ligeramente más ancha.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:elena_app/src/core/theme/app_theme.dart';
import 'package:elena_app/src/features/fasting/domain/clock_goal.dart';
import 'package:elena_app/src/features/fasting/domain/eating_window_state.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';

class FastingHeroDisplay extends StatefulWidget {
  final FastingState fastingState;
  final EatingWindowState? eatingWindow;

  /// Lado (diámetro) del reloj. Define la escala de todo el contenido.
  final double size;

  /// SPEC-329 (B2): tope del cribado en horas (`FastingEligibility.maxHours`),
  /// o `null` si no hay tope. La meta del Reloj es la menor entre este tope y
  /// la del protocolo guardado.
  final int? screeningCapHours;

  const FastingHeroDisplay({
    super.key,
    required this.fastingState,
    required this.eatingWindow,
    required this.size,
    this.screeningCapHours,
  });

  @override
  State<FastingHeroDisplay> createState() => _FastingHeroDisplayState();
}

class _FastingHeroDisplayState extends State<FastingHeroDisplay> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  _Mode get _mode {
    final s = widget.fastingState;
    if (s.isActive) return _Mode.activeFasting;
    if (s.completedToday == true) return _Mode.completedToday;
    final w = widget.eatingWindow;
    if (w != null && _now.isBefore(w.windowEnd)) {
      return _Mode.eatingWindow;
    }
    return _Mode.idle;
  }

  bool get _needsTicker =>
      _mode == _Mode.activeFasting || _mode == _Mode.eatingWindow;

  @override
  void initState() {
    super.initState();
    if (_needsTicker) _startTicker();
  }

  @override
  void didUpdateWidget(covariant FastingHeroDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);
    // SPEC-118.bugfix: solo re-iniciar el ticker si cambian props
    // relevantes. Antes el ticker se cancelaba y recreaba en CADA
    // rebuild del parent — si los rebuilds llegan más rápido que el
    // periodo (1s), el Timer.periodic nunca dispara su primera
    // ejecución y el cronómetro queda congelado visualmente.
    // Mismo patrón que LiveFastingClock (fix análogo de SPEC-61).
    final activeChanged =
        oldWidget.fastingState.isActive != widget.fastingState.isActive;
    final startChanged =
        oldWidget.fastingState.startTime != widget.fastingState.startTime;
    final completedChanged = oldWidget.fastingState.completedToday !=
        widget.fastingState.completedToday;
    final windowChanged =
        oldWidget.eatingWindow?.windowEnd != widget.eatingWindow?.windowEnd;
    if (activeChanged || startChanged || completedChanged || windowChanged) {
      if (_needsTicker) {
        _startTicker();
      } else {
        _stopTicker();
      }
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorBase = Theme.of(context).colorScheme.onSurface;
    // Área central segura: 55% del diámetro deja respiración respecto
    // a los marcadores del aro y los textos verticales del fondo.
    final maxWidth = widget.size * 0.55;

    final content = switch (_mode) {
      _Mode.activeFasting => _buildActive(colorBase),
      _Mode.completedToday => _buildCompleted(colorBase),
      _Mode.eatingWindow => _buildEatingWindow(colorBase),
      _Mode.idle => _buildIdle(colorBase),
    };

    // A11y (#5): el centro del reloj es CustomPaint + textos sueltos; para
    // VoiceOver lo colapsamos en una sola frase hablada con contexto
    // (estado + tiempo + próximo hito) y excluimos los fragmentos visuales.
    return Semantics(
      label: _semanticLabel,
      excludeSemantics: true,
      child: SizedBox(
        width: maxWidth,
        child: content,
      ),
    );
  }

  /// Frase hablada del estado actual del ayuno para lectores de pantalla.
  /// Usa horas/minutos (no segundos) para no re-anunciar cada tick.
  String get _semanticLabel {
    final s = widget.fastingState;
    switch (_mode) {
      case _Mode.activeFasting:
        final elapsed = _now.difference(s.startTime ?? _now);
        final next = _subtitleActive(elapsed, _spokenHm);
        return 'Ayuno en curso: ${_spokenHm(elapsed)}. $next';
      case _Mode.completedToday:
        final w = widget.eatingWindow;
        final next = w != null
            ? 'Próximo ayuno a las ${_fmtClock(w.windowEnd)}'
            : 'Próximo ayuno mañana';
        return 'Ayuno completado: ${s.targetHours} horas. $next';
      case _Mode.eatingWindow:
        final w = widget.eatingWindow!;
        final remaining = w.windowEnd.difference(_now);
        final safe = remaining.isNegative ? Duration.zero : remaining;
        return 'Próximo ayuno en ${_spokenHm(safe)}. '
            'Cierra ventana a las ${_fmtClock(w.windowEnd)}';
      case _Mode.idle:
        // Esta cadena es lo que oye alguien que usa VoiceOver. Decía
        // "Toca para iniciar": le anunciaba a una persona ciega una
        // acción que no existe — tocaba y recibía la leyenda del reloj.
        // Ver la nota en `_buildIdle`.
        return 'Ayuno sin iniciar. Toca para ver la leyenda del reloj';
    }
  }

  /// Meta del Reloj en horas (SPEC-329, B2): la menor entre la del protocolo
  /// guardado y el tope del cribado.
  int get _goalHours => clockGoalHours(
        protocolHours: widget.fastingState.targetHours,
        capHours: widget.screeningCapHours,
      );

  /// SPEC-329 (A2): con la duración en la meta del protocolo o por encima,
  /// el Reloj dice "Meta cumplida" (igual que Hoy) y no anuncia el hito
  /// siguiente: quien tiene un tope de 14:10 no debe leer "Llegas a 18 horas".
  bool _metaCumplida(Duration elapsed) =>
      elapsed >= Duration(hours: _goalHours);

  /// Subtítulo del ayuno en curso, con la duración dada por [fmt] (formato
  /// visual o hablado). Una sola fuente para la pantalla y VoiceOver.
  ///
  /// 1. En la meta o después: "Meta cumplida" (A2).
  /// 2. Si el hito siguiente queda en la meta o después: "Llegas a tu meta
  ///    en 1h 0m" (B1). Es lo que dice Hoy: dentro de la meta solo cuentan
  ///    los hitos que caben antes de ella.
  /// 3. Si no, "Llegas a 18 horas en 5h 0m".
  String _subtitleActive(Duration elapsed, String Function(Duration) fmt) {
    if (_metaCumplida(elapsed)) return 'Meta cumplida';
    final s = widget.fastingState;
    final remaining = s.timeRemainingForNextMilestone;
    if (remaining == Duration.zero) return s.metabolicMilestone;
    if (nextMilestoneReachesGoal(next: s.phase.next, goalHours: _goalHours)) {
      final toGoal = Duration(hours: _goalHours) - s.duration;
      if (toGoal <= Duration.zero) return 'Meta cumplida';
      return 'Llegas a tu meta en ${fmt(toGoal)}';
    }
    return 'Llegas a ${_friendlyMilestone(s.phase)} en ${fmt(remaining)}';
  }

  /// "3 horas 18 minutos" / "42 minutos" — formato hablado, sin segundos.
  String _spokenHm(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final hp = h == 1 ? '1 hora' : '$h horas';
    final mp = m == 1 ? '1 minuto' : '$m minutos';
    if (h == 0) return mp;
    return '$hp $mp';
  }

  // ─────────────────────────────────────────────────────────────────
  // MODOS
  // ─────────────────────────────────────────────────────────────────

  Widget _buildActive(Color colorBase) {
    final s = widget.fastingState;
    final start = s.startTime ?? _now;
    final elapsed = _now.difference(start);

    return _Layout(
      label: 'AYUNO EN CURSO',
      labelColor: colorBase.withValues(alpha: 0.55),
      mainText: _fmtHms(elapsed),
      mainColor: colorBase,
      subIcon: _iconForPhase(s.phase),
      subText: _subtitleActive(elapsed, _fmtHmShort),
      subColor: AppColors.metabolicGreen,
      size: widget.size,
      // SPEC-329 (P3): regla 4 de CLAUDE.md. 14 pt o más y puede ocupar
      // más de una línea con el texto grande del sistema.
      legibleSub: true,
    );
  }

  Widget _buildCompleted(Color colorBase) {
    final s = widget.fastingState;
    final w = widget.eatingWindow;
    final nextLabel = w != null
        ? 'Próximo: ${_fmtClock(w.windowEnd)}'
        : 'Próximo ayuno: mañana';

    return _Layout(
      label: 'AYUNO COMPLETADO',
      labelColor: colorBase.withValues(alpha: 0.55),
      mainText: '${s.targetHours}h',
      mainColor: colorBase,
      subIcon: Icons.check_circle_rounded,
      subText: nextLabel,
      subColor: AppColors.metabolicGreen,
      size: widget.size,
    );
  }

  Widget _buildEatingWindow(Color colorBase) {
    final w = widget.eatingWindow!;
    final remaining = w.windowEnd.difference(_now);
    final remainingSafe = remaining.isNegative ? Duration.zero : remaining;
    final closesAt = _fmtClock(w.windowEnd);

    return _Layout(
      label: 'PRÓXIMO AYUNO',
      labelColor: colorBase.withValues(alpha: 0.55),
      mainText: _fmtHms(remainingSafe),
      mainColor: colorBase.withValues(alpha: 0.92),
      subIcon: Icons.nightlight_round,
      subText: 'Cierra ventana $closesAt',
      subColor: colorBase.withValues(alpha: 0.65),
      size: widget.size,
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // POR QUÉ ESTE TEXTO YA NO DICE "Toca para iniciar"
  // (recorrido en Simulador, 27-jul-2026)
  // ─────────────────────────────────────────────────────────────────
  // Decía "⏵ Toca para iniciar" y al tocar el anillo se abría la
  // leyenda del reloj. Reproducido tres veces, en tres coordenadas
  // distintas dentro del anillo.
  //
  // No era un conflicto de hit-testing: `dashboard_screen.dart` envuelve
  // TODO el cuadrado del reloj en un `GestureDetector` con
  // `HitTestBehavior.opaque` que abre el explainer (SPEC-202), y este
  // archivo no tiene —ni tuvo nunca— un solo `onTap`. El rótulo
  // describía una acción que el widget no implementa.
  //
  // POR QUÉ NO SE CONECTA EN VEZ DE CAMBIAR EL TEXTO
  // Iniciar un ayuno no es una llamada suelta: pasa por
  // `_handleFastingPrimaryTap` en `fasting_consciousness_card.dart`, que
  // antes de arrancar avisa si hay comidas registradas en el ciclo
  // actual (SPEC-254) y gestiona el cierre anticipado. Cablear el anillo
  // a un atajo propio saltaría esas guardas en el flujo de más tráfico
  // de la app. Unificarlo bien es un refactor con su propio riesgo, no
  // un arreglo de una línea — queda propuesto aparte.
  //
  // Mientras tanto el centro dice la verdad y el botón verde "Iniciar
  // Ayuno" de la tarjeta de abajo sigue siendo la vía única y correcta.
  Widget _buildIdle(Color colorBase) {
    return _Layout(
      label: 'AYUNO',
      labelColor: colorBase.withValues(alpha: 0.55),
      mainText: '--:--:--',
      mainColor: colorBase.withValues(alpha: 0.30),
      subIcon: Icons.info_outline_rounded,
      subText: 'Sin ayuno en curso',
      subColor: colorBase.withValues(alpha: 0.50),
      size: widget.size,
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────────────────────────────────

  String _twoDigits(int n) => n.toString().padLeft(2, '0');

  String _fmtHms(Duration d) => '${_twoDigits(d.inHours)}:'
      '${_twoDigits(d.inMinutes.remainder(60))}:'
      '${_twoDigits(d.inSeconds.remainder(60))}';

  /// `3h 42m` o `42m` si menos de 1h.
  String _fmtHmShort(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h == 0) return '${m}m';
    return '${h}h ${m}m';
  }

  String _fmtClock(DateTime t) =>
      '${_twoDigits(t.hour)}:${_twoDigits(t.minute)}';

  /// Tiempo del hito que viene DESPUÉS de [phase] ("12 horas").
  ///
  /// Auditoría 2026-07-27 (C-01): esta función tenía su propia tabla de
  /// nombres, que adelantaba una fase respecto del enum canónico —
  /// anunciaba un hito de efecto a un usuario con menos de 12h de ayuno,
  /// dos fases por delante del enum canónico (SPEC-329: hoy los hitos se
  /// nombran solo por el tiempo, "18 horas"). El mapeo vive ahora en `FastingPhase.next` + `milestoneName`, compartido
  /// con la tarjeta Ayuno Consciente, de modo que ambas vistas no pueden
  /// volver a divergir.
  String _friendlyMilestone(FastingPhase phase) =>
      phase.next?.milestoneName ?? 'Próximo hito';

  IconData _iconForPhase(FastingPhase phase) {
    switch (phase) {
      case FastingPhase.postAbsorption:
        return Icons.water_drop_rounded;
      case FastingPhase.transition:
      case FastingPhase.fatBurning:
        return Icons.local_fire_department_rounded;
      case FastingPhase.autophagy:
      case FastingPhase.survival:
        return Icons.recycling_rounded;
      case FastingPhase.none:
        return Icons.bolt_rounded;
    }
  }
}

enum _Mode { activeFasting, completedToday, eatingWindow, idle }

/// Layout común a los 4 modos.
///
/// Estructura:
///   - Label superior (tipo eyebrow, pequeña, opaca, tracking amplio).
///   - Texto principal (cronómetro o número grande). Autoescala con
///     FittedBox para que nunca se desborde del área asignada.
///   - Línea inferior: icono pequeño + texto descriptivo del próximo hito.
///
/// Tipografía intencionalmente más ligera que `w900` para sentir
/// limpio y profesional, no apretado.
class _Layout extends StatelessWidget {
  final String label;
  final Color labelColor;
  final String mainText;
  final Color mainColor;
  final IconData subIcon;
  final String subText;
  final Color subColor;
  final double size;

  /// SPEC-329: subtítulo a 14 pt o más, sin recorte (varias líneas).
  final bool legibleSub;

  const _Layout({
    required this.label,
    required this.labelColor,
    required this.mainText,
    required this.mainColor,
    required this.subIcon,
    required this.subText,
    required this.subColor,
    required this.size,
    this.legibleSub = false,
  });

  @override
  Widget build(BuildContext context) {
    // Tamaños proporcionales al diámetro del reloj. Ajustados para que
    // todo el bloque quede dentro del área central segura (~55% del
    // diámetro) con respiración a cada lado.
    final labelFs = size * 0.030;
    final mainFs = size * 0.135;
    final subFs = legibleSub ? math.max(size * 0.028, 14.0) : size * 0.028;
    final iconSize = size * 0.034;
    final gapLabel = size * 0.012;
    final gapSub = size * 0.022;

    final contenido = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: labelColor,
            letterSpacing: 2.4,
            fontSize: labelFs,
            fontWeight: FontWeight.w600,
            height: 1.0,
          ),
        ),
        SizedBox(height: gapLabel),
        // FittedBox + SizedBox.width garantiza que el cronómetro se
        // escale para encajar siempre, sin importar la fuente del
        // sistema. Sin esto, "03:18:45" puede ser ligeramente más
        // ancho de lo previsto y chocar con los bordes del aro.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            mainText,
            style: TextStyle(
              color: mainColor,
              fontSize: mainFs,
              height: 1.0,
              fontWeight: FontWeight.w700,
              fontFeatures: const [
                FontFeature.tabularFigures(),
              ],
              letterSpacing: -0.5,
            ),
          ),
        ),
        SizedBox(height: gapSub),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(subIcon, color: subColor, size: iconSize),
            SizedBox(width: size * 0.010),
            Flexible(
              child: Text(
                subText,
                textAlign: legibleSub ? TextAlign.center : null,
                maxLines: legibleSub ? null : 1,
                overflow:
                    legibleSub ? TextOverflow.visible : TextOverflow.ellipsis,
                style: TextStyle(
                  color: subColor,
                  fontSize: subFs,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                  height: 1.0,
                ),
              ),
            ),
          ],
        ),
      ],
    );

    if (!legibleSub) return contenido;
    // SPEC-329 (ajuste de auditoría): con el texto más grande del sistema
    // (escala 3,1) el bloque no cabe en el alto del reloj. El subtítulo
    // conserva su tamaño de letra (14 pt o más, sin recorte) y es el bloque
    // completo el que se reduce, sin desbordar. A escala normal no cambia.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: size * 0.55),
        child: contenido,
      ),
    );
  }
}
