import 'package:flutter/material.dart';

import 'package:elena_app/src/core/theme/app_theme.dart';

/// SPEC-119: extraído de `_buildMetabolicAlertBanner` en
/// `dashboard_screen.dart` (ARCH-03).
///
/// SPEC-329 (B3): regla 4 de CLAUDE.md (audiencia de 55 años o más). Antes
/// el texto era de 9 pt, rojo y con un ícono de advertencia, para una
/// recomendación que no es una emergencia. Ahora: 14 pt, color opaco de alto
/// contraste, ícono informativo y sin rojo. Con la letra al máximo del
/// sistema el texto pasa a más líneas; nada se recorta ni desborda.
class MetabolicAlertBanner extends StatelessWidget {
  const MetabolicAlertBanner({super.key, required this.message});

  final String message;

  /// Tamaño mínimo del texto (regla 4: nada de letra pequeña).
  static const double fontSize = 14;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bgElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.pillarHidratacion.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.info_outline_rounded,
              color: AppColors.pillarHidratacion,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: fontSize,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
