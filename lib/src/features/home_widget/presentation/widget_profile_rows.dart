// SPEC-326: las dos filas de Perfil › Ajustes del widget del iPhone:
//   - "Pon a Elena en tu pantalla" (única entrada a la guía, CA-27), visible
//     solo en iOS 16 o posterior y mientras no haya un widget puesto (CA-20).
//   - "Ocultar mis datos en la pantalla de bloqueo", visible en iOS 16 o
//     posterior, haya o no un widget puesto (CA-21).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:elena_app/src/features/auth/presentation/widgets/profile_settings_group.dart';
import 'package:elena_app/src/features/home_widget/application/widget_install_providers.dart';
import 'package:elena_app/src/features/home_widget/presentation/widget_guide_screen.dart';

/// Textos aprobados del ajuste (SPEC-326 §7).
class HideOnLockCopy {
  HideOnLockCopy._();

  static const String title = 'Ocultar mis datos en la pantalla de bloqueo';
  // Redacción aprobada por Carlos el 3-dic-2026 (Ley 1581).
  static const String description =
      'Si está apagado, quien mire tu iPhone bloqueado puede ver tu ayuno y '
      'tus metas. Si lo enciendes, solo se verán cuando desbloquees tu iPhone.';
}

/// Fila de Perfil que abre la guía. No ocupa espacio cuando no corresponde.
class WidgetGuideRow extends ConsumerWidget {
  const WidgetGuideRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(showWidgetRowProvider)) return const SizedBox.shrink();
    return ProfileRow(
      key: const ValueKey('profile-row-widget-guia'),
      icon: Icons.widgets_outlined,
      title: WidgetGuideCopy.title,
      // CA-27: esta es la ÚNICA llamada a la ruta de la guía.
      onTap: () => context.push(kWidgetGuideRoute),
    );
  }
}

/// Ajuste con interruptor. No ocupa espacio en iOS 15.
class HideOnLockTile extends ConsumerWidget {
  const HideOnLockTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(supportsWidgetsProvider)) return const SizedBox.shrink();
    final hide = ref.watch(hideOnLockProvider);
    // MergeSemantics: VoiceOver anuncia el título y la descripción como
    // nombre del interruptor, en un solo elemento que se activa con doble
    // toque (el Switch por sí solo no tiene nombre).
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline_rounded,
                size: 20, color: Colors.white.withValues(alpha: 0.85)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      HideOnLockCopy.title,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    HideOnLockCopy.description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 14,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              key: const ValueKey('hide-on-lock-switch'),
              value: hide,
              onChanged: (v) => ref.read(hideOnLockProvider.notifier).set(v),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sin dibujo: al montarse pregunta a iOS qué widgets de Elena hay puestos.
/// Va dentro de Perfil para que la fila aparezca o desaparezca "a más
/// tardar al abrir Perfil" (CA-20).
class WidgetRefreshOnOpen extends ConsumerStatefulWidget {
  const WidgetRefreshOnOpen({super.key});

  @override
  ConsumerState<WidgetRefreshOnOpen> createState() =>
      _WidgetRefreshOnOpenState();
}

class _WidgetRefreshOnOpenState extends ConsumerState<WidgetRefreshOnOpen> {
  @override
  void initState() {
    super.initState();
    // Fuera del build: no modifica estado mientras se construye el árbol.
    Future.microtask(() {
      if (mounted) ref.read(installedWidgetsProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
