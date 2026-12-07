// SPEC-326: los cuatro tamaños de widget de Elena y cuándo mostrar la fila
// "Pon a Elena en tu pantalla" en Perfil (CA-20). Dart puro.

/// Tamaño de widget. [analytics] es el valor del parámetro `widget_kind`
/// (lista cerrada de la sección "Medición").
enum WidgetKind {
  lockRect('lock_rect'),
  lockCircular('lock_circular'),
  homeSmall('home_small'),
  homeMedium('home_medium');

  const WidgetKind(this.analytics);
  final String analytics;

  /// Del valor de Analytics (`lock_rect`, …) al tipo. Null si no está en la
  /// lista cerrada.
  static WidgetKind? fromAnalytics(Object? value) {
    for (final k in values) {
      if (k.analytics == value) return k;
    }
    return null;
  }

  /// Traduce la familia de WidgetKit (`accessoryRectangular`, …) que informa
  /// iOS. Null si no es una de las cuatro de Elena.
  static WidgetKind? fromFamily(Object? family) => switch (family) {
        'accessoryRectangular' => WidgetKind.lockRect,
        'accessoryCircular' => WidgetKind.lockCircular,
        'systemSmall' => WidgetKind.homeSmall,
        'systemMedium' => WidgetKind.homeMedium,
        _ => null,
      };
}

/// Respuesta de iOS a "¿qué widgets de Elena hay puestos?".
class InstalledWidgets {
  const InstalledWidgets({
    this.kinds = const {},
    this.queryFailed = false,
    this.supported = false,
  });

  /// El teléfono no admite widgets (iOS 15, Android, pruebas).
  static const unsupported = InstalledWidgets();

  final Set<WidgetKind> kinds;

  /// iOS no respondió o dio error.
  final bool queryFailed;

  /// iOS 16 o posterior.
  final bool supported;

  @override
  bool operator ==(Object other) =>
      other is InstalledWidgets &&
      other.queryFailed == queryFailed &&
      other.supported == supported &&
      other.kinds.length == kinds.length &&
      other.kinds.containsAll(kinds);

  @override
  int get hashCode =>
      Object.hash(queryFailed, supported, Object.hashAllUnordered(kinds));
}

/// CA-20. La fila se ve en iOS 16 o posterior si no hay ningún widget de
/// Elena puesto, o si la consulta a iOS falla (mejor una fila de más que
/// esconder la guía a quien la necesita).
///
/// PN-1 (por defecto): CUALQUIER widget de Elena oculta la fila. Para exigir
/// uno de bloqueo y uno de inicio, cambiar solo la condición de la derecha.
bool shouldShowWidgetRow({
  required bool supportsWidgets,
  required Set<WidgetKind> installedKinds,
  required bool queryFailed,
}) =>
    supportsWidgets && (queryFailed || installedKinds.isEmpty);
