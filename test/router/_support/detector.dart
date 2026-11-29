// SPEC-316: detector de fallos de una pantalla abierta.
//
// Cuenta como fallo, por caso (estado × ruta):
//   1. excepción en build, layout o paint (`takeException`);
//   2. `ErrorWidget` en el árbol;
//   3. desborde (overflow) con texto normal (flutter_test lo reporta como
//      excepción; aquí se rotula aparte);
//   4. un indicador de carga que no termina;
//   5. un provider que falló mientras la pantalla estaba abierta;
//   6. la ubicación final no es la esperada;
//   7. un temporizador vivo al desmontar (lo reporta flutter_test).
//
// Los mensajes dicen estado, ruta y primer error; nunca imprimen datos de
// los perfiles.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Observador extends ProviderObserver {
  _Observador(this._errores);
  final List<String> _errores;
  final Set<Object> _vistos = {};

  void _registrar(Object? provider, Object error) {
    // Riverpod avisa por dos vías (fallo y actualización con error): se
    // cuenta una sola vez por error.
    if (!_vistos.add(error)) return;
    final nombre = provider is ProviderBase
        ? (provider.name ?? provider.runtimeType.toString())
        : provider.runtimeType.toString();
    _errores.add('$nombre: ${_resumen(error)}');
  }

  @override
  void providerDidFail(
    ProviderBase<Object?> provider,
    Object error,
    StackTrace stackTrace,
    ProviderContainer container,
  ) =>
      _registrar(provider, error);

  @override
  void didUpdateProvider(
    ProviderBase<Object?> provider,
    Object? previousValue,
    Object? newValue,
    ProviderContainer container,
  ) {
    if (newValue is AsyncError) _registrar(provider, newValue.error);
  }

  @override
  void didAddProvider(
    ProviderBase<Object?> provider,
    Object? value,
    ProviderContainer container,
  ) {
    if (value is AsyncError) _registrar(provider, value.error);
  }
}

String _resumen(Object e) {
  final linea = e.toString().split('\n').first.trim();
  return linea.length > 160 ? '${linea.substring(0, 160)}…' : linea;
}

class DetectorDeFallos {
  DetectorDeFallos() {
    observador = _Observador(_erroresDeProviders);
  }

  final List<String> _erroresDeProviders = [];
  late final ProviderObserver observador;

  /// Pasos de espera con duración fija (no `pumpAndSettle`, que no termina
  /// con animaciones infinitas).
  static const int kPasosDeEspera = 15;
  static const Duration kPaso = Duration(milliseconds: 200);

  static final Finder _carga = find.byWidgetPredicate(
    (w) =>
        w is CircularProgressIndicator && w.value == null ||
        w is LinearProgressIndicator && w.value == null ||
        w is CupertinoActivityIndicator,
    description: 'indicador de carga',
  );

  /// Abre, espera, recorre el contenido y devuelve la lista de fallos.
  ///
  /// [ubicacionEsperada]: ruta donde debe terminar (null = no se comprueba).
  /// [permiteCarga]: `/splash` con la sesión cargando (P10).
  /// [recorrer]: desplazar hasta el final (P2).
  Future<List<String>> inspeccionar(
    WidgetTester tester, {
    GoRouter? router,
    String? ubicacionEsperada,
    bool permiteCarga = false,
    bool recorrer = true,
  }) async {
    final fallos = <String>[];
    void recoger(String fase) {
      Object? e;
      while ((e = tester.takeException()) != null) {
        final texto = e.toString();
        final etiqueta =
            texto.contains('overflowed') ? 'desborde' : 'excepción';
        fallos.add('$etiqueta ($fase): ${_resumen(e!)}');
      }
    }

    // Espera a que cargue.
    for (var i = 0; i < kPasosDeEspera; i++) {
      await tester.pump(kPaso);
      if (!permiteCarga && _carga.evaluate().isEmpty && i >= 2) break;
    }
    recoger('al abrir');

    if (recorrer) {
      await _recorrerHastaElFinal(tester);
      recoger('al recorrer');
    }

    if (find.byType(ErrorWidget).evaluate().isNotEmpty) {
      fallos.add('ErrorWidget en el árbol');
    }
    if (!permiteCarga && _carga.evaluate().isNotEmpty) {
      fallos.add('un indicador de carga no terminó');
    }
    for (final e in _erroresDeProviders) {
      fallos.add('provider falló — $e');
    }
    if (router != null && ubicacionEsperada != null) {
      final actual = router.routerDelegate.currentConfiguration.uri.path;
      if (actual != ubicacionEsperada) {
        fallos.add('terminó en $actual en vez de $ubicacionEsperada');
      }
    }
    return fallos;
  }

  /// Desplaza hasta el final las listas verticales para que se construyan
  /// los elementos fuera de la vista.
  Future<void> _recorrerHastaElFinal(WidgetTester tester) async {
    for (var vuelta = 0; vuelta < 6; vuelta++) {
      var movido = false;
      final scrollables = find.byType(Scrollable).evaluate().toList();
      for (final el in scrollables) {
        if (!el.mounted) continue;
        final state = (el as StatefulElement).state as ScrollableState;
        final pos = state.position;
        if (pos.axis != Axis.vertical) continue;
        if (pos.pixels < pos.maxScrollExtent - 0.5) {
          pos.jumpTo(pos.maxScrollExtent);
          movido = true;
        }
      }
      await tester.pump(const Duration(milliseconds: 100));
      if (!movido) break;
    }
  }
}
