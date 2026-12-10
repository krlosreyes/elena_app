// SPEC-326 (V4) — Formato único de litros, con coma decimal. Dart puro: sin
// Flutter, sin plataforma, sin `intl`.
//
// Regla: 1 decimal si la cifra es exacta a 1 decimal ("1,6", "2,0", "0,0") y
// 2 decimales si no ("1,75", "2,45"). Nunca más de 2: el tercer decimal se
// corta (no se redondea), así una cifra de agua nunca parece mayor de lo que
// es y no puede igualar una meta que todavía no se alcanza.
//
// El widget del iPhone repite esta regla en Swift (`formatLiters` de
// `WidgetPresentation.swift`); los casos compartidos están en
// `ios/ElenaWidgetTests/Fixtures/liters_format_cases.json` y los prueban las dos lenguas.
// La SPEC del agua adopta esta función en Hoy sin duplicar la lógica.

/// Formatea [ml] mililitros como litros, con coma decimal y sin unidad.
/// Los valores negativos se tratan como 0.
String formatLitersFromMl(int ml) {
  final cl = (ml < 0 ? 0 : ml) ~/ 10; // centilitros, cortado
  final whole = cl ~/ 100;
  if (cl % 10 == 0) return '$whole,${(cl ~/ 10) % 10}';
  return '$whole,${(cl % 100).toString().padLeft(2, '0')}';
}

/// Igual que [formatLitersFromMl] para litros en `double` (como los guarda el
/// estado de hidratación). Pasa a mililitros con `.round()` antes de cortar,
/// para que el ruido de la coma flotante (1.2 = 1.19999…) no cambie la cifra.
String formatLiters(double liters) =>
    formatLitersFromMl((liters * 1000).round());
