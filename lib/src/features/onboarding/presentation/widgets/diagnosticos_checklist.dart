import 'package:elena_app/src/features/auth/domain/health_disclaimer.dart';
import 'package:flutter/material.dart';

/// SPEC-327: lista de casillas del diálogo "Diagnósticos" del onboarding,
/// extraída de `_showMultiSelectPathologies` para poder probarla. No decide
/// nada: avisa cada toque con `onChanged` y la pantalla aplica la regla.
class DiagnosticosChecklist extends StatelessWidget {
  const DiagnosticosChecklist({
    super.key,
    required this.options,
    required this.selected,
    required this.isDark,
    required this.onChanged,
  });

  final List<String> options;
  final List<String> selected;
  final bool isDark;
  final void Function(String opcion, bool marcada) onChanged;

  @override
  Widget build(BuildContext context) {
    final colorTexto = isDark ? Colors.white : const Color(0xFF0F172A);
    final avisoNinguna = textoNingunaConservaPaso0(selected);
    return ListView(
      shrinkWrap: true,
      children: options
          .map((p) => CheckboxListTile(
              title: Text(p,
                  style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF0F172A))),
              // SPEC-327: bajo "Ninguna", aviso de que lo del paso 0 se
              // mantiene. Tamaño y color fijados a mano (≥ 14 pt, sin gris).
              subtitle: p == kSinPatologias && avisoNinguna != null
                  ? Text(avisoNinguna,
                      style: TextStyle(fontSize: 15, color: colorTexto))
                  : null,
              value: selected.contains(p),
              activeColor: const Color(0xFF10B981),
              onChanged: (val) => onChanged(p, val!)))
          .toList(),
    );
  }
}
