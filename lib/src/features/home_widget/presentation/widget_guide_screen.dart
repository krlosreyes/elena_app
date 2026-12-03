// SPEC-326: guía "Pon a Elena en tu pantalla". Se abre SOLO desde la fila de
// Perfil › Ajustes (CA-27): ningún otro punto de la app la ofrece.
//
// Legibilidad 55+ (CA-18): ningún texto menor de 16 pt ni con opacidad
// menor al 85 %, botones de al menos 44 pt de alto, y todo se desplaza para
// que "Tu privacidad" se vea completa a texto doble.
//
// Los textos salen tal cual de la sección 7 de la SPEC. Los marcados
// [REVISAR] (Tu privacidad) los confirma Carlos antes de publicar.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:elena_app/src/features/home_widget/application/home_widget_analytics.dart';
import 'package:elena_app/src/features/home_widget/application/widget_install_providers.dart';

/// Ruta de la guía. Solo la usa `WidgetGuideRow` (CA-27).
const String kWidgetGuideRoute = '/profile/widget-guia';

/// Textos aprobados (SPEC-326 §7).
class WidgetGuideCopy {
  WidgetGuideCopy._();

  static const String title = 'Pon a Elena en tu pantalla';
  static const String intro = 'Así ves tu ayuno y tus metas sin abrir la app.';
  static const String homeTitle = 'En tu pantalla de inicio';
  static const List<String> homeSteps = [
    'Mantén presionado un espacio vacío de tu pantalla de inicio.',
    'Toca Editar y luego Agregar widget.',
    'Busca Elena y elige el tamaño pequeño.',
    'Toca Agregar widget.',
  ];
  static const String lockTitle = 'En tu pantalla de bloqueo';
  static const List<String> lockSteps = [
    'Con el iPhone desbloqueado, mantén presionada la pantalla de bloqueo.',
    'Toca Personalizar y luego Pantalla de bloqueo.',
    'Toca el espacio debajo de la hora.',
    'Elige Elena.',
  ];
  static const String privacyTitle = 'Tu privacidad';
  // [REVISAR] Carlos confirma la redacción (Ley 1581: dato sensible visible
  // a terceros). Si cambia, se actualiza la tabla de la SPEC.
  static const List<String> privacyParagraphs = [
    'Lo que muestra Elena en la pantalla de bloqueo se ve aunque tu iPhone '
        'esté bloqueado. También cuando lo cargas de lado (StandBy).',
    'Si prefieres que no se vea, enciende Ocultar mis datos en la pantalla '
        'de bloqueo, en Perfil › Ajustes.',
    'Tus datos se quedan en tu iPhone. Elena no los envía a ningún lado para '
        'mostrarlos.',
  ];
  static const String done = 'Ya lo puse';
  static const String later = 'Ahora no';
}

const Color _bg = Color(0xFF0F172A);
const Color _card = Color(0xFF1E293B);

class WidgetGuideScreen extends ConsumerStatefulWidget {
  const WidgetGuideScreen({super.key});

  @override
  ConsumerState<WidgetGuideScreen> createState() => _WidgetGuideScreenState();
}

class _WidgetGuideScreenState extends ConsumerState<WidgetGuideScreen> {
  /// Cómo se cierra la guía. Si la persona vuelve con el gesto o la flecha,
  /// cuenta como "Ahora no" (`later`).
  WidgetGuideOutcome _outcome = WidgetGuideOutcome.later;

  @override
  void initState() {
    super.initState();
    ref.read(homeWidgetAnalyticsProvider).guideShown();
  }

  Future<void> _done() async {
    _outcome = WidgetGuideOutcome.done;
    // Consulta de inmediato si hay un widget puesto; si lo hay, la fila de
    // Perfil desaparece. Sin widget no se muestra ningún error.
    await ref.read(installedWidgetsProvider.notifier).refresh();
    if (mounted) context.pop();
  }

  void _later() {
    _outcome = WidgetGuideOutcome.later;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          ref.read(homeWidgetAnalyticsProvider).guideClosed(_outcome);
        }
      },
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          WidgetGuideCopy.title,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: ListView(
          key: const PageStorageKey<String>('widget_guide_scroll'),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const Text(
              WidgetGuideCopy.intro,
              style: TextStyle(fontSize: 18, color: Colors.white, height: 1.35),
            ),
            const SizedBox(height: 24),
            const _StepsSection(
              title: WidgetGuideCopy.homeTitle,
              steps: WidgetGuideCopy.homeSteps,
              icons: [
                Icons.touch_app_rounded,
                Icons.edit_rounded,
                Icons.search_rounded,
                Icons.add_circle_rounded,
              ],
              keyPrefix: 'guide-home',
            ),
            const SizedBox(height: 24),
            const _StepsSection(
              title: WidgetGuideCopy.lockTitle,
              steps: WidgetGuideCopy.lockSteps,
              icons: [
                Icons.lock_open_rounded,
                Icons.tune_rounded,
                Icons.touch_app_rounded,
                Icons.check_circle_rounded,
              ],
              keyPrefix: 'guide-lock',
            ),
            const SizedBox(height: 24),
            const _PrivacySection(),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const ValueKey('guide-done'),
                onPressed: _done,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text(WidgetGuideCopy.done),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: const ValueKey('guide-later'),
                onPressed: _later,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text(WidgetGuideCopy.later),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepsSection extends StatelessWidget {
  const _StepsSection({
    required this.title,
    required this.steps,
    required this.icons,
    required this.keyPrefix,
  });

  final String title;
  final List<String> steps;
  final List<IconData> icons;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < steps.length; i++) ...[
          _StepCard(
            key: ValueKey('$keyPrefix-${i + 1}'),
            number: i + 1,
            text: steps[i],
            icon: icons[i],
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Un paso: número, ilustración y frase corta.
///
/// La ilustración es un esquema del gesto con un ícono. Las capturas reales
/// del iPhone en español (CA-19) las reemplazan cuando Carlos las apruebe:
/// solo cambia [_StepArt].
class _StepCard extends StatelessWidget {
  const _StepCard({
    super.key,
    required this.number,
    required this.text,
    required this.icon,
  });

  final int number;
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StepArt(icon: icon),
          const SizedBox(height: 10),
          Text(
            '$number. $text',
            style: const TextStyle(
              fontSize: 17,
              color: Colors.white,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepArt extends StatelessWidget {
  const _StepArt({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        height: 72,
        width: double.infinity,
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Icon(icon, size: 36, color: Colors.white),
      ),
    );
  }
}

class _PrivacySection extends StatelessWidget {
  const _PrivacySection();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('guide-privacy'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lock_outline_rounded,
                  size: 22, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  WidgetGuideCopy.privacyTitle,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final p in WidgetGuideCopy.privacyParagraphs) ...[
            Text(
              p,
              style: const TextStyle(
                fontSize: 17,
                color: Colors.white,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
