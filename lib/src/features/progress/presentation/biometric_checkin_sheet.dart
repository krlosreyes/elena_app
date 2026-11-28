// SPEC-15: Road Map de Avance Personal
// Bottom sheet para registrar un snapshot biométrico periódico.
// Campos: peso (obligatorio), %grasa (opcional), cintura (opcional), nota.
// Diseño consistente con IMRDetailSheet.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:elena_app/src/core/engine/body_fat_reading.dart';
import 'package:elena_app/src/core/services/app_logger.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:elena_app/src/core/engine/longitudinal_imr_provider.dart';
import 'package:elena_app/src/core/engine/metabolic_state_provider.dart';
import 'package:elena_app/src/core/theme/app_icons.dart';
import 'package:elena_app/src/core/engine/weekly_imr_snapshot_service.dart';
import 'package:elena_app/src/features/progress/application/biometric_history_service.dart';
import 'package:elena_app/src/features/progress/domain/biometric_checkin.dart';
import 'package:elena_app/src/features/progress/domain/manual_body_fat_validator.dart';
import 'package:elena_app/src/features/profile/domain/body_fat_calculator.dart';
import 'package:elena_app/src/core/providers/shared_preferences_provider.dart';
import 'package:elena_app/src/features/profile/application/biometric_lock_provider.dart';
import 'package:elena_app/src/features/health_sync/application/health_data_status.dart';
import 'package:elena_app/src/features/profile/domain/biometric_lock_service.dart';
import 'package:elena_app/src/features/science/presentation/widgets/sources_footer.dart';

// ─── Entry point ─────────────────────────────────────────────────────────────

void showBiometricCheckInSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const BiometricCheckInSheet(),
  );
}

// ─── Widget principal ─────────────────────────────────────────────────────────

class BiometricCheckInSheet extends ConsumerStatefulWidget {
  const BiometricCheckInSheet({super.key});

  @override
  ConsumerState<BiometricCheckInSheet> createState() =>
      _BiometricCheckInSheetState();
}

class _BiometricCheckInSheetState extends ConsumerState<BiometricCheckInSheet> {
  final _weightCtrl = TextEditingController();
  final _bfCtrl = TextEditingController();
  final _waistCtrl = TextEditingController();
  final _neckCtrl = TextEditingController();
  final _hipCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isSaving = false;

  /// 2026-11-04: peso que marcó la báscula (Apple Salud) y se usó para
  /// prellenar. Null = el prellenado vino del perfil.
  HealthLatestWeight? _scaleWeight;
  bool _isMale = true;

  @override
  void initState() {
    super.initState();
    // Pre-rellenar con los valores actuales del perfil
    final user = ref.read(currentUserStreamProvider).valueOrNull;
    if (user != null) {
      _weightCtrl.text = user.weight.toStringAsFixed(1);
      // SPEC-92: bodyFat nullable. Si no hay valor, dejar el campo
      // vacío para que el usuario tipee (o lo deje sin tocar si el
      // check-in es de peso/cintura solamente).
      // SPEC-310 (R1): se rellena con el % redondeado solo si es válido; con
      // una medida no confiable (no finita o > 60) el campo queda vacío.
      final double? prefill =
          BodyFatReading.from(user.bodyFatPercentage).roundedOrNull;
      _bfCtrl.text = prefill != null ? prefill.toStringAsFixed(0) : '';
      if (user.waistCircumference != null) {
        _waistCtrl.text = user.waistCircumference!.toStringAsFixed(0);
      }
      if (user.neckCircumference != null) {
        _neckCtrl.text = user.neckCircumference!.toStringAsFixed(0);
      }
      _isMale = user.gender.toUpperCase() == 'M';
      if (user.hipCircumference != null) {
        _hipCtrl.text = user.hipCircumference!.toStringAsFixed(0);
      }
    }
    // Si la báscula registró un peso en Apple Salud después de la última
    // medición (y en los últimos 3 días), se usa ese: es más fresco que el
    // del perfil y evita teclear.
    final scale = ref.read(healthDataStatusProvider).latestWeight;
    final lastMeasured = ref.read(biometricLockProvider).lastEditAt;
    if (scale != null &&
        DateTime.now().difference(scale.at).inDays < 3 &&
        (lastMeasured == null || scale.at.isAfter(lastMeasured))) {
      _weightCtrl.text = scale.kg.toStringAsFixed(1);
      _scaleWeight = scale;
    }
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _bfCtrl.dispose();
    _waistCtrl.dispose();
    _neckCtrl.dispose();
    _hipCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // 2026-11-04: una medición por semana — guardia por si el bloqueo se
    // activó con el sheet abierto (p. ej. otro dispositivo).
    if (ref.read(biometricLockProvider).isLocked) return;
    setState(() => _isSaving = true);

    final user = ref.read(currentUserStreamProvider).valueOrNull;
    if (user == null) return;

    // SPEC-52: snapshot del IMR central — sin recalcular con defaults locales.
    final imrResult = ref.read(imrProvider);

    final today = DateTime.now();
    final dateKey = '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';

    final double? enteredWaist = _waistCtrl.text.isNotEmpty
        ? double.tryParse(_waistCtrl.text.replaceAll(',', '.'))
        : null;
    final double? manualBodyFat = _bfCtrl.text.isNotEmpty
        ? double.tryParse(_bfCtrl.text.replaceAll(',', '.'))
        : null;

    // FIX composición corporal (2026-06-10): el % de grasa se RECALCULA con
    // la cintura que el usuario acaba de ingresar (fórmula US Navy:
    // cintura + cuello + altura del perfil). Antes se guardaba el valor
    // manual pre-rellenado del perfil, así que la serie de Análisis no se
    // movía aunque cambiaran las medidas → se veía "hardcodeada". El intent
    // documentado es "el usuario NUNCA ingresa % grasa, siempre se calcula"
    // (BodyFatCalculator §1). Fallback al valor manual si no hay cuello/altura.
    double? bodyFat = manualBodyFat;
    final double? enteredNeck = _neckCtrl.text.isNotEmpty
        ? double.tryParse(_neckCtrl.text.replaceAll(',', '.'))
        : null;
    final double? neck = enteredNeck ?? user.neckCircumference;
    final bool isMale = user.gender.toUpperCase() == 'M';
    final double? enteredHip = _hipCtrl.text.isNotEmpty
        ? double.tryParse(_hipCtrl.text.replaceAll(',', '.'))
        : null;
    final double? hip = isMale ? null : (enteredHip ?? user.hipCircumference);
    if (enteredWaist != null &&
        enteredWaist > 0 &&
        neck != null &&
        neck > 0 &&
        user.height > 0) {
      final computed = BodyFatCalculator.calculateBodyFatPercentage(
        waistCm: enteredWaist,
        neckCm: neck,
        heightCm: user.height,
        isMale: isMale,
        hipCm: hip,
      );
      if (computed > 0) bodyFat = computed;
    }

    final checkIn = BiometricCheckIn(
      date: dateKey,
      userId: user.id,
      weight: double.parse(_weightCtrl.text.replaceAll(',', '.')),
      bodyFatPercentage: bodyFat,
      waistCircumference: enteredWaist,
      neckCircumference: neck,
      hipCircumference: isMale ? null : enteredHip,
      imrScore: imrResult.totalScore,
      notes: _noteCtrl.text.isNotEmpty ? _noteCtrl.text.trim() : null,
      createdAt: today,
    );

    // SPEC-143: el sheet pasa por el servicio canónico, que garantiza
    // (a) escritura atómica de `users/{uid}` + `biometric_history` vía
    // WriteBatch (se mantiene intacta — solo cambia CUÁNDO se espera el
    // ack, no la atomicidad del batch en sí), y (b) versionado con
    // `source: 'checkin_sheet'` para auditoría. El stream de
    // progressProvider sigue captando el cambio porque escucha el
    // snapshot de biometric_history.
    //
    // FB-03 (auditoría 2026-07-11): antes esta función hacía `await`
    // directo sobre updateFromCheckInSheet + recomputeAndPersist. Si el
    // dispositivo estaba offline, el batch.commit() interno nunca
    // resolvía y el sheet quedaba en `_isSaving = true` indefinidamente
    // (mismo bug raíz que motivó SPEC-206 en Hidratación). El SDK de
    // Firestore ya aplica la mutación a la caché local en cuanto se
    // llama a `batch.commit()`, sin esperar el ack del servidor — por
    // eso es seguro no bloquear la UI en ese ack: el listener de
    // biometric_history (ProgressNotifier) refleja el cambio al toque.
    // Bloqueo semanal: respaldo local inmediato (el historial en Firestore
    // es la fuente principal, ver biometric_lock_provider.dart).
    ref.read(biometricLocalEditProvider.notifier).state = today;
    unawaited(ref
        .read(sharedPreferencesProvider)
        .setString(BiometricLockService.kLastEditKey, today.toIso8601String()));

    final longitudinal = ref.read(longitudinalImrProvider);
    final historyService = ref.read(biometricHistoryServiceProvider);
    final snapshotService = ref.read(weeklyImrSnapshotServiceProvider);
    unawaited(
      historyService
          .updateFromCheckInSheet(currentUser: user, checkInData: checkIn)
          .then((_) {
        // SPEC-141 §RF-141-12.A: recompute forzado del IMR longitudinal
        // tras confirmar el check-in — encadenado para no crear una
        // condición de carrera con el snapshot de biometría.
        return snapshotService.recomputeAndPersist(
          userId: user.id,
          longitudinal: longitudinal,
          trigger: WeeklyImrTrigger.biometricCheckin,
        );
      }).catchError((Object e) {
        AppLogger.error('BiometricCheckInSheet._save falló', e);
      }),
    );

    if (mounted) {
      setState(() => _isSaving = false);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Medidas registradas ✓'),
          backgroundColor: Color(0xFF1ABC9C),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lock = ref.watch(biometricLockProvider);
    if (lock.isLocked && !_isSaving) return _LockedSheet(lock: lock);
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.5,
      maxChildSize: 0.90,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF0F172A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Drag handle
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1ABC9C).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(AppIcons.cinturaEstatura,
                          size: 20, color: Color(0xFF1ABC9C)),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'REGISTRAR MEDIDAS',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Una vez por semana · peso y medidas juntos',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Campos
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Peso — obligatorio
                      _FieldLabel('Peso (kg)', required: true),
                      if (_scaleWeight != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'De tu báscula (${_scaleWeight!.source}). '
                          'Corrígelo si no es de hoy.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      _NumericField(
                        controller: _weightCtrl,
                        hint: 'Ej: 78.5',
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'El peso es obligatorio';
                          }
                          final n = double.tryParse(v.replaceAll(',', '.'));
                          if (n == null || n < 20 || n > 300) {
                            return 'Valor fuera de rango';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // % Grasa — opcional
                      _FieldLabel('% Grasa corporal', required: false),
                      const SizedBox(height: 6),
                      _NumericField(
                        controller: _bfCtrl,
                        hint: 'Ej: 22  (opcional)',
                        // SPEC-310 (CA-10): rechaza también NaN e infinito.
                        validator: validateManualBodyFat,
                      ),
                      const SizedBox(height: 18),

                      // Cintura — opcional
                      _FieldLabel('Cintura (cm)', required: false),
                      const SizedBox(height: 6),
                      _NumericField(
                        controller: _waistCtrl,
                        hint: 'Ej: 86  (opcional)',
                        validator: (v) {
                          if (v == null || v.isEmpty) return null;
                          final n = double.tryParse(v.replaceAll(',', '.'));
                          if (n == null || n < 40 || n > 200) {
                            return 'Valor fuera de rango';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // Cuello — para el % de grasa (US Navy)
                      _FieldLabel('Cuello (cm)', required: false),
                      const SizedBox(height: 6),
                      _NumericField(
                        controller: _neckCtrl,
                        hint: 'Ej: 38  (opcional)',
                        validator: (v) {
                          if (v == null || v.isEmpty) return null;
                          final n = double.tryParse(v.replaceAll(',', '.'));
                          if (n == null || n < 20 || n > 70) {
                            return 'Valor fuera de rango';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // SPEC-306: cadera — necesaria en mujeres para el
                      // % de grasa (US Navy), igual que en el sitio.
                      if (!_isMale) ...[
                        _FieldLabel('Cadera (cm)', required: false),
                        const SizedBox(height: 6),
                        _NumericField(
                          controller: _hipCtrl,
                          hint: 'Parte más ancha. Ej: 100',
                          validator: (v) {
                            if (v == null || v.isEmpty) return null;
                            final n = double.tryParse(v.replaceAll(',', '.'));
                            if (n == null || n < 50 || n > 200) {
                              return 'Valor fuera de rango';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),
                      ],

                      // Nota — opcional
                      _FieldLabel('Nota (opcional)', required: false),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _noteCtrl,
                        maxLines: 2,
                        style:
                            const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: _inputDecoration('¿Cómo te sentiste hoy?'),
                      ),

                      const SizedBox(height: 16),
                      // SPEC-305 (guía 1.4.1): al guardar, el % de grasa se
                      // recalcula con esta fórmula.
                      const CitationLink(
                        'Tu % de grasa se calcula con la fórmula US Navy '
                        '(Hodgdon, 1992)',
                        style: TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 20),

                      // CTA
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1ABC9C),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                )
                              : const Text(
                                  'Guardar medidas',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Helpers de UI ────────────────────────────────────────────────────────────

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {required this.required});
  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white.withValues(alpha: 0.7),
            letterSpacing: 0.5,
          ),
        ),
        if (required) ...[
          const SizedBox(width: 4),
          const Text(
            '*',
            style: TextStyle(
              fontSize: 11,
              color: Color(0xFF1ABC9C),
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ],
    );
  }
}

class _NumericField extends StatelessWidget {
  const _NumericField({
    required this.controller,
    required this.hint,
    this.validator,
  });
  final TextEditingController controller;
  final String hint;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
      ],
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: _inputDecoration(hint),
      validator: validator,
    );
  }
}

InputDecoration _inputDecoration(String hint) => InputDecoration(
      hintText: hint,
      hintStyle:
          TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13),
      filled: true,
      fillColor: const Color(0xFF1E293B),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF1ABC9C), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );

/// 2026-11-04: medidas ya registradas esta semana.
class _LockedSheet extends StatelessWidget {
  const _LockedSheet({required this.lock});

  final BiometricLockState lock;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 32),
      decoration: const BoxDecoration(
        color: Color(0xFF0C1422),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 22),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_outline_rounded,
                  color: Color(0xFF94A3B8), size: 26),
            ),
            const SizedBox(height: 14),
            const Text(
              'Ya registraste tus medidas esta semana',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${lock.unlockLabel}. Medir una vez por semana hace que tu '
              'IMR refleje cambios reales y no variaciones del día.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Entendido',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
