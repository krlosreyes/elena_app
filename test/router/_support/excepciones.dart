// SPEC-316: reglas de la lista de excepciones explícita.
//
// Cada entrada: clave "<estado> <ruta>" (sin comodines), número de SPEC que
// la arreglará, motivo en una línea y fecha de aprobación de Carlos. Solo
// Carlos aprueba entradas.
//
// Reglas:
//   - Un caso en la lista se sigue corriendo y DEBE seguir fallando. Si un
//     día pasa, la prueba falla con "La excepción <clave> ya no falla:
//     quítala de la lista".
//   - Una entrada sin número de SPEC, o con una clave que no es un caso
//     real, hace fallar la prueba.
//   - Se imprime cuántas excepciones activas hay y cuáles.

class Excepcion {
  const Excepcion({
    required this.clave,
    required this.spec,
    required this.motivo,
    required this.aprobada,
  });

  /// `"<estado> <ruta>"`, p. ej. `"C /analysis/pillar/sleepHours"`.
  final String clave;

  /// Número de SPEC que lo arreglará, p. ej. `SPEC-314`.
  final String spec;
  final String motivo;

  /// Fecha de aprobación de Carlos, p. ej. `28-nov-2026`.
  final String aprobada;
}

final RegExp _formatoSpec = RegExp(r'^SPEC-\d+$');

/// Problemas de la propia lista (vacía = la lista es válida).
List<String> validarLista(
  List<Excepcion> lista,
  Set<String> clavesReales,
) {
  final problemas = <String>[];
  final vistas = <String>{};
  for (final e in lista) {
    if (!_formatoSpec.hasMatch(e.spec)) {
      problemas.add('Excepción sin número de SPEC: ${e.clave}');
    }
    if (e.motivo.trim().isEmpty) {
      problemas.add('Excepción sin motivo: ${e.clave}');
    }
    if (e.aprobada.trim().isEmpty) {
      problemas.add('Excepción sin fecha de aprobación: ${e.clave}');
    }
    if (!clavesReales.contains(e.clave)) {
      problemas.add('La excepción ${e.clave} no es un caso real');
    }
    if (!vistas.add(e.clave)) {
      problemas.add('Excepción repetida: ${e.clave}');
    }
  }
  return problemas;
}

/// Veredicto de un caso: `null` si está bien, o el mensaje de fallo.
///
/// - Caso fuera de la lista: falla si tiene fallos.
/// - Caso en la lista: falla si YA NO tiene fallos.
String? veredicto({
  required String clave,
  required List<String> fallos,
  required Map<String, Excepcion> excepciones,
}) {
  final enLista = excepciones.containsKey(clave);
  if (enLista) {
    return fallos.isEmpty
        ? 'La excepción $clave ya no falla: quítala de la lista'
        : null;
  }
  return fallos.isEmpty ? null : '$clave — ${fallos.first}';
}
