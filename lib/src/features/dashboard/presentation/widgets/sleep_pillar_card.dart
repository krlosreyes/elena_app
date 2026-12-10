// SPEC-119 (refactor god widget) — card del pilar Sueño extraída de
// dashboard_screen.dart, junto con sus handlers (_onTapUpdateSleep,
// _confirmDeleteSleepLog). ConsumerWidget autocontenido.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:elena_app/src/features/sleep/application/sleep_notifier.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_night_priority.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_profile_estimate.dart';
import 'package:elena_app/src/features/dashboard/presentation/sleep_input_sheet.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/pillar_card_ui.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/sleep_existing_log_dialog.dart';
import 'package:elena_app/src/features/health_sync/application/health_sync_providers.dart';
import 'package:elena_app/src/features/health_sync/domain/health_permission_status.dart';
import 'package:elena_app/src/features/sleep/presentation/widgets/sleep_stages_view.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';

class SleepPillarCard extends ConsumerWidget {
  const SleepPillarCard({super.key, required this.state});

  final SleepState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const accent = Color(0xFF818CF8);

    // Coherencia con el satélite (2026-06-11): el sueño se ancla al CICLO
    // metabólico, no al reloj. `currentCycleSleepProvider` (SPEC-188 v2) es la
    // regla canónica: devuelve el SleepLog del ciclo abierto, o null si el log
    // pertenece al ciclo anterior (ya cerrado). Cuando es null mostramos un
    // estado evocativo "esperando el descanso" en vez de arrastrar el dato de
    // anoche — igual que el satélite, que ya quedó en 0%.
    final log = ref.watch(currentCycleSleepProvider);
    final showLog = log != null;

    // SPEC-231: chip "entrada manual" cuando HealthKit no está activo.
    final healthPerm = ref.watch(healthPermissionStatusProvider);
    final isManual = healthPerm is! HealthPermissionGranted;

    // SPEC-331: el estimado del perfil que la persona no confirmó no se
    // presenta como dormido ni como cumplido.
    final sinConfirmar = showLog &&
        state.isEstimateUnconfirmed &&
        fuenteDeSueno(log) == FuenteSueno.estimado;

    final hours = showLog ? log.duration.inHours : 0;
    final minutes = showLog ? log.duration.inMinutes.remainder(60) : 0;
    final progress =
        showLog ? (log.duration.inMinutes / (8 * 60)).clamp(0.0, 1.0) : 0.0;
    final pct = (progress * 100).round();

    String fmt(DateTime? dt) {
      if (dt == null) return '—';
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    }

    return PillarCardUi.shell(
      title: 'Soporte Metabólico',
      badge: 'Sueño',
      accent: accent,
      children: showLog
          ? _loggedChildren(
              context: context,
              ref: ref,
              accent: accent,
              log: log,
              hours: hours,
              minutes: minutes,
              progress: progress,
              pct: pct,
              fmt: fmt,
              isManual: isManual,
              sinConfirmar: sinConfirmar,
            )
          : _waitingChildren(
              context: context,
              accent: accent,
              isManual: isManual,
              // SPEC-331: noche en curso — se muestra el horario del perfil
              // (el estimado aparece cuando pasa la hora de despertar).
              horario: _horarioDelPerfil(ref),
            ),
    );
  }

  static HorarioDeSueno? _horarioDelPerfil(WidgetRef ref) {
    final user = ref.watch(currentUserStreamProvider).valueOrNull;
    if (user == null) return null;
    return HorarioDeSueno(
      dormirHora: user.profile.sleepTime.hour,
      dormirMinuto: user.profile.sleepTime.minute,
      despertarHora: user.profile.wakeUpTime.hour,
      despertarMinuto: user.profile.wakeUpTime.minute,
    );
  }

  /// Estado normal: hay un sueño registrado dentro del ciclo actual.
  List<Widget> _loggedChildren({
    required BuildContext context,
    required WidgetRef ref,
    required Color accent,
    required SleepLog log,
    required int hours,
    required int minutes,
    required double progress,
    required int pct,
    required String Function(DateTime?) fmt,
    required bool isManual,
    required bool sinConfirmar,
  }) {
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // SPEC-331: un estimado sin confirmar dice "Horas estimadas" (no
          // "Dormiste"), a 14 pt y en un tono opaco que no es gris.
          if (sinConfirmar)
            PillarCardUi.miniStat(
                'Horas estimadas', '${hours}h ${minutes}m', accent,
                big: true, labelSize: 14, labelColor: _SleepSourceBlock._indigo)
          else
            PillarCardUi.miniStat('Dormiste', '${hours}h ${minutes}m', accent,
                big: true),
          PillarCardUi.miniStat(sinConfirmar ? 'Hora de dormir' : 'Acostado',
              fmt(log.fellAsleep), Colors.white),
          PillarCardUi.miniStat(sinConfirmar ? 'Despertar' : 'Despertaste',
              fmt(log.wokeUp), Colors.white),
        ],
      ),
      const SizedBox(height: 12),
      // SPEC-331 (CA-13): de dónde viene este dato, a 14 pt o más.
      _SleepSourceBlock(log: log),
      const SizedBox(height: 12),
      Row(
        children: [
          const Text('🚩', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(
            'Meta: 7-9 horas',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      // SPEC-331: sin avance, "completado" ni mensaje de sueño reparador
      // mientras las horas sean solo un estimado sin confirmar.
      if (!sinConfirmar) ...[
        const SizedBox(height: 10),
        PillarCardUi.progressBar(progress, accent),
        const SizedBox(height: 6),
        PillarCardUi.completionLabel(pct),
        const SizedBox(height: 16),
        // Solo lo que tiene fuente en el registro: 7 horas o más (AASM, Watson
        // 2015) y que el sueño profundo protege la sensibilidad a la insulina
        // (Tasali 2008). La hormona de crecimiento, "repara músculo" y "reduce
        // inflamación" no tienen fuente ahí y no se dicen. 14 pt (55+).
        PillarCardUi.benefitChip(
          accent: accent,
          fontSize: 14,
          text: hours >= 7
              ? '✓ Dormiste 7 horas o más, lo que recomiendan los expertos. El sueño profundo protege tu sensibilidad a la insulina.'
              : 'La meta son 7 horas o más. El sueño profundo protege tu sensibilidad a la insulina.',
        ),
      ],
      // SPEC-304: si el dispositivo midió etapas, mostramos el desglose +
      // impacto metabólico. Se autooculta cuando no hay etapas (iPhone solo,
      // registro manual, estimado).
      if (log.stages != null && log.stages!.hasData) ...[
        const SizedBox(height: 12),
        SleepStagesView(stages: log.stages!),
      ],
      const SizedBox(height: 18),
      // SPEC-231: chip "entrada manual" cuando HealthKit no está activo. Con un
      // estimado no aplica: el dato no lo escribió la persona (SPEC-331).
      if (isManual && fuenteDeSueno(log) != FuenteSueno.estimado)
        PillarCardUi.manualDataChip(),
      // SPEC-331 (CA-14, CA-15): qué se puede hacer depende de la fuente.
      //  - Apple Health ("En cama" incluido): no se corrige aquí; manda el
      //    dato del reloj y una corrección manual no se vería.
      //  - Estimado: "Corregir mis horas" (queda como manual). Sin "Eliminar":
      //    un estimado borrado volvería a aparecer.
      //  - Manual: como siempre (SPEC-106 / SPEC-108).
      ..._acciones(context, ref, accent, log),
    ];
  }

  List<Widget> _acciones(
    BuildContext context,
    WidgetRef ref,
    Color accent,
    SleepLog log,
  ) {
    switch (fuenteDeSueno(log)) {
      case FuenteSueno.appleHealth:
      case FuenteSueno.enCama:
        return const [
          Text(
            'Para corregir esta noche, edítala en la app Salud.',
            style: TextStyle(
              color: Color(0xFFE2E8F0),
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ];
      case FuenteSueno.estimado:
        return [
          PillarCardUi.primaryButton(
            label: 'Corregir mis horas',
            icon: Icons.edit_rounded,
            color: accent,
            onPressed:
                state.isSaving ? null : () => _abrirHoja(context, initial: log),
          ),
        ];
      case FuenteSueno.manual:
        return [
          // SPEC-106 / SPEC-108: el sheet precarga el último log si existe. Si
          // ya hay registro de HOY, primero pasa por un diálogo donde el
          // usuario elige editar o eliminar y recrear.
          PillarCardUi.primaryButton(
            label: 'Actualizar Registro',
            icon: Icons.nightlight_round,
            color: accent,
            onPressed: () => _onTapUpdateSleep(context, ref, state),
          ),
          const SizedBox(height: 10),
          PillarCardUi.secondaryButton(
            label: 'Eliminar registro y volver a registrar',
            icon: Icons.delete_outline_rounded,
            onPressed: state.isSaving
                ? null
                : () => _confirmDeleteSleepLog(context, ref),
          ),
        ];
    }
  }

  Future<void> _abrirHoja(BuildContext context, {SleepLog? initial}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => SleepInputSheet(initial: initial),
      );

  /// Estado evocativo: el ciclo se reinició y aún no hay sueño de HOY. En
  /// vez de arrastrar el dato de la noche anterior, acompañamos al usuario
  /// hacia su descanso con un mensaje cálido sobre las fases del sueño.
  List<Widget> _waitingChildren({
    required BuildContext context,
    required Color accent,
    required bool isManual,
    required HorarioDeSueno? horario,
  }) {
    return [
      Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.bedtime_rounded, color: accent, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tu descanso aún no empieza',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Nuevo día metabólico. El de anoche ya cerró.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      // SPEC-331 (CA-15): noche en curso. Ya no se muestra la meta como si
      // fuera un estimado ("~Xh según tu perfil"): se muestra el horario que la
      // persona dio al empezar. El estimado aparece al pasar su hora de
      // despertar.
      if (horario != null)
        Text(
          horario.esDegenerado
              ? 'Revisa tu horario de sueño en Perfil.'
              : 'Tu horario: ${horario.dormirTexto} a ${horario.despertarTexto}',
          style: const TextStyle(
            color: Color(0xFFFDE68A),
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
        ),
      const SizedBox(height: 16),
      PillarCardUi.benefitChip(
        accent: accent,
        text: 'Mientras descansas, tu cuerpo recorre sus fases: sueño ligero, '
            'profundo y REM. En el profundo repara músculo; en REM ordena '
            'memoria y hormonas.',
      ),
      const SizedBox(height: 18),
      // SPEC-231: chip "entrada manual" cuando HealthKit no está activo.
      if (isManual) PillarCardUi.manualDataChip(),
      PillarCardUi.primaryButton(
        label: 'Registrar Sueño',
        icon: Icons.nightlight_round,
        color: accent,
        onPressed: () => _onTapRegisterFresh(context),
      ),
    ];
  }

  /// Abre el sheet de sueño en limpio (sin precargar la noche anterior, que
  /// pertenece a un ciclo ya cerrado).
  Future<void> _onTapRegisterFresh(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SleepInputSheet(),
    );
  }

  /// SPEC-108: handler unificado del botón "Actualizar Registro".
  Future<void> _onTapUpdateSleep(
      BuildContext context, WidgetRef ref, SleepState state) async {
    final log = state.lastLog;
    final now = DateTime.now();

    final bool hasTodayLog = log != null &&
        log.wokeUp.year == now.year &&
        log.wokeUp.month == now.month &&
        log.wokeUp.day == now.day;

    if (!hasTodayLog) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => SleepInputSheet(initial: log),
      );
      return;
    }

    final choice = await SleepExistingLogDialog.show(context, log: log);
    if (!context.mounted) return;

    switch (choice) {
      case SleepExistingLogChoice.edit:
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => SleepInputSheet(initial: log),
        );
        break;
      case SleepExistingLogChoice.replace:
        await _confirmDeleteSleepLog(context, ref);
        break;
      case SleepExistingLogChoice.cancel:
        break;
    }
  }

  /// SPEC-106: confirmación previa a eliminar el registro de sueño.
  Future<void> _confirmDeleteSleepLog(
      BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          '¿Eliminar registro de sueño?',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 17,
          ),
        ),
        content: const Text(
          'Esta acción borra el registro actual de Firestore. '
          'Después podrás capturar uno nuevo desde cero.',
          style: TextStyle(
            color: Color(0xFFB6C3D1),
            fontSize: 13,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancelar',
              style: TextStyle(
                color: Color(0xFF94A3B8),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Sí, eliminar',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(sleepProvider.notifier).deleteLastLog();
      if (!context.mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const SleepInputSheet(),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo eliminar: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }
}

/// SPEC-331 (CA-13): de dónde viene el dato de la noche. Texto de 14 pt o más,
/// en color opaco sobre un tono que no es gris, y puede ocupar dos líneas con
/// el texto más grande del sistema.
class _SleepSourceBlock extends StatelessWidget {
  const _SleepSourceBlock({required this.log});
  final SleepLog log;

  static const _verde = Color(0xFF34D399);
  static const _indigo = Color(0xFFA5B4FC);
  static const _ambar = Color(0xFFFBBF24);

  static String _hora(DateTime t) => horaSinRelleno(t.hour, t.minute);

  @override
  Widget build(BuildContext context) {
    final fuente = fuenteDeSueno(log);
    final (icon, color, label) = switch (fuente) {
      FuenteSueno.appleHealth => (
          Icons.watch_rounded,
          _verde,
          'De Apple Health',
        ),
      FuenteSueno.enCama => (
          Icons.watch_rounded,
          _verde,
          'De Apple Health (tiempo en cama)',
        ),
      FuenteSueno.manual => (
          Icons.edit_rounded,
          _indigo,
          'Lo registraste tú',
        ),
      FuenteSueno.estimado => (
          Icons.auto_awesome_rounded,
          _ambar,
          'Estimado con tu horario (${_hora(log.fellAsleep)} a ${_hora(log.wokeUp)})',
        ),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          if (fuente == FuenteSueno.estimado) ...[
            const SizedBox(height: 6),
            const Text(
              'Aún no hay datos de Apple Health de esta noche. Si llegan, '
              'reemplazan este estimado.',
              style: TextStyle(
                color: Color(0xFFFDE68A),
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
