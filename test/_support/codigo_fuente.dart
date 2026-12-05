// Utilidades para pruebas que leen el código fuente (como
// `notification_copy_spec323_test.dart`, `no_voseo_test.dart`).

/// Quita comentarios (`//`, `///` y `/* */`) respetando comillas.
String sinComentarios(String codigo) {
  final out = StringBuffer();
  String? comilla;
  var i = 0;
  while (i < codigo.length) {
    final c = codigo[i];
    if (comilla != null) {
      out.write(c);
      if (c == r'\' && i + 1 < codigo.length) {
        out.write(codigo[i + 1]);
        i += 2;
        continue;
      }
      if (c == comilla) comilla = null;
      i++;
      continue;
    }
    if (c == "'" || c == '"') {
      comilla = c;
      out.write(c);
      i++;
    } else if (codigo.startsWith('//', i)) {
      while (i < codigo.length && codigo[i] != '\n') {
        i++;
      }
    } else if (codigo.startsWith('/*', i)) {
      final fin = codigo.indexOf('*/', i + 2);
      i = fin == -1 ? codigo.length : fin + 2;
    } else {
      out.write(c);
      i++;
    }
  }
  return out.toString();
}

/// Texto de los literales de cadena de [codigoSinComentarios]: lo que la
/// persona podría leer. Se ignora el código fuera de comillas (nombres de
/// variables) y las interpolaciones (`$x`, `${...}`). Los literales adyacentes se unen
/// y todo va en minúsculas.
String literalesEnMinusculas(String codigoSinComentarios) {
  final out = StringBuffer();
  final s = codigoSinComentarios;
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c != "'" && c != '"') {
      // Un salto entre literales separa textos distintos.
      i++;
      continue;
    }
    final comilla = c;
    i++;
    while (i < s.length && s[i] != comilla) {
      if (s[i] == r'\' && i + 1 < s.length) {
        out.write(s[i + 1]);
        i += 2;
      } else if (s.startsWith(r'${', i)) {
        var depth = 1;
        i += 2;
        while (i < s.length && depth > 0) {
          if (s[i] == '{') depth++;
          if (s[i] == '}') depth--;
          i++;
        }
      } else if (s[i] == r'$' &&
          i + 1 < s.length &&
          RegExp(r'[A-Za-z_]').hasMatch(s[i + 1])) {
        i++;
        while (i < s.length && RegExp(r'\w').hasMatch(s[i])) {
          i++;
        }
      } else {
        out.write(s[i]);
        i++;
      }
    }
    i++; // comilla de cierre
    var j = i;
    while (j < s.length && ' \n\t\r'.contains(s[j])) {
      j++;
    }
    final adyacente = j < s.length && (s[j] == "'" || s[j] == '"');
    if (!adyacente) out.write('\n');
  }
  return out.toString().toLowerCase();
}
