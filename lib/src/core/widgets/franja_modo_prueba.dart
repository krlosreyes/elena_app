// SPEC-330: franja fija "Modo de prueba · datos locales".
//
// Se muestra arriba de TODAS las pantallas cuando la app corre contra los
// emuladores locales, para que nadie confunda lo que ve con su cuenta real.
// Regla 4 de CLAUDE.md: 16 pt en negrita, negro sobre ámbar (contraste
// mayor a 4,5:1), sin opacidad ni gris. Con el texto más grande del sistema
// ocupa dos líneas y empuja el contenido hacia abajo (no lo tapa).
//
// Sin modo local el widget devuelve el hijo tal cual: la franja no existe en
// el árbol (CA-9).

import 'package:flutter/material.dart';

import 'package:elena_app/src/core/config/modo_emulador.dart';

class ConFranjaModoPrueba extends StatelessWidget {
  const ConFranjaModoPrueba({
    super.key,
    required this.child,
    this.activo,
  });

  final Widget child;

  /// Solo para pruebas; por defecto lee [modoEmuladorActivo].
  final bool? activo;

  static const String texto = 'Modo de prueba · datos locales';
  static const String textoHablado =
      'Modo de prueba. Los datos son locales, no de tu cuenta real.';
  static const Color fondo = Color(0xFFFFC107);

  @override
  Widget build(BuildContext context) {
    if (!(activo ?? modoEmuladorActivo)) return child;
    return Column(
      children: [
        Material(
          color: fondo,
          child: SafeArea(
            bottom: false,
            child: Semantics(
              label: textoHablado,
              excludeSemantics: true,
              child: const SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    texto,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // La franja ya cubre la barra de estado: el contenido no la repite.
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}
