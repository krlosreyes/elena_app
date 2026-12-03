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
    return ListView(
      shrinkWrap: true,
      children: options
          .map((p) => CheckboxListTile(
              title: Text(p,
                  style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF0F172A))),
              value: selected.contains(p),
              activeColor: const Color(0xFF10B981),
              onChanged: (val) => onChanged(p, val!)))
          .toList(),
    );
  }
}
