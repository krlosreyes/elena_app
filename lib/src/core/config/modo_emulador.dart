// SPEC-330: modo emulador local.
//
// Permite abrir la app en el simulador de iOS contra los emuladores de
// Firebase (Auth y Firestore) con el projectId de demostración `demo-elena`,
// sin tocar el proyecto real. Solo existe en Debug, con la bandera
// `--dart-define=USE_EMULATORS=true` y dentro del simulador.
//
// Producción intocable: `kModoEmuladorPosible` es una constante de
// compilación que depende de `kDebugMode` (falsa en Release y Profile), así
// que el compilador elimina el código y las cadenas de este modo del .ipa
// (se comprueba en `scripts/release_ios.sh`, CA-14).
//
// Los métodos `useAuthEmulator` y `useFirestoreEmulator` se llaman SOLO en
// [conectarFirebase]; una prueba lo vigila.

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Valor de `--dart-define=USE_EMULATORS=...`. Solo `true` activa el modo.
const String kBanderaEmuladores = String.fromEnvironment('USE_EMULATORS');

/// Verdadero solo en Debug con la bandera `true`. En Release y Profile es una
/// constante falsa. Todavía falta comprobar que corre en el simulador.
const bool kModoEmuladorPosible = kDebugMode && kBanderaEmuladores == 'true';

/// projectId de demostración: Firebase rechaza cualquier llamada de un
/// proyecto `demo-*` a servicios reales.
const String kProjectIdEmulador = 'demo-elena';

const String kHostEmulador = 'localhost';
const int kPuertoAuthEmulador = 9099;
const int kPuertoFirestoreEmulador = 8080;

/// Decisión del modo (CA-1). Activo solo con Debug, bandera exacta `true` y
/// simulador. Cualquier otro valor (`1`, `TRUE`, `si`, vacío) lo deja inactivo.
bool decidirModoEmulador({
  required bool esDebug,
  required String bandera,
  required bool esSimulador,
}) =>
    esDebug && bandera == 'true' && esSimulador;

/// CA-10: en modo local Google y Apple no abren el proveedor (traerían la
/// identidad real al emulador).
const String kMensajeEntradaEnModoPrueba =
    'En modo de prueba entra con la cuenta de prueba (correo y clave).';

/// Pura: ¿el entorno y la ruta del ejecutable son los de un simulador de iOS?
/// En el simulador la app vive bajo `CoreSimulator/Devices/…` y el entorno
/// trae variables `SIMULATOR_*` (no siempre llegan al proceso de la app, por
/// eso se miran las dos cosas). Un iPhone físico no tiene ninguna.
bool pareceSimuladorIos({
  required Map<String, String> entorno,
  required String ejecutable,
}) =>
    entorno.keys.any((k) => k.startsWith('SIMULATOR_')) ||
    ejecutable.contains('/CoreSimulator/');

/// Verdadero si el proceso corre dentro del simulador de iOS.
bool esSimuladorIos() =>
    !kIsWeb &&
    Platform.isIOS &&
    pareceSimuladorIos(
      entorno: Platform.environment,
      ejecutable: Platform.resolvedExecutable,
    );

bool _modoActivo = false;

/// Modo activo en esta ejecución. Lo fija el arranque tras conectar.
bool get modoEmuladorActivo => _modoActivo;

/// Lo llama el arranque (y las pruebas) para marcar el modo.
void fijarModoEmuladorActivo(bool activo) => _modoActivo = activo;

/// La bandera se pasó donde el modo no puede funcionar (iPhone físico).
class ModoPruebaNoDisponible implements Exception {
  const ModoPruebaNoDisponible();

  static const String mensaje =
      'El modo de prueba solo funciona en el simulador. '
      'Quita USE_EMULATORS para usar este iPhone.';

  @override
  String toString() => mensaje;
}

/// iOS ignoró el projectId de demostración (R4). El arranque se detiene en
/// vez de seguir con el proyecto real.
class ProjectIdEmuladorIgnorado implements Exception {
  const ProjectIdEmuladorIgnorado(this.projectIdReal);

  final String projectIdReal;

  @override
  String toString() =>
      'El modo de prueba no pudo usar el proyecto de demostración '
      '(la plataforma mantuvo "$projectIdReal"). No se conectó a nada.';
}

/// Conecta Firebase en el orden del arranque. Las dependencias llegan por
/// parámetro para poder probar el orden con dobles.
///
/// Sin modo: `inicializar(null)` y `fijarPersistencia()`, nada más (CA-7).
/// Con modo: `inicializar('demo-elena')`, comprueba el projectId, fija la
/// persistencia y apunta Auth y Firestore a `localhost` (CA-4, CA-5).
/// Devuelve si el modo local quedó activo.
Future<bool> conectarFirebase({
  required bool modoPosible,
  required bool esSimulador,
  required Future<void> Function(String? projectId) inicializar,
  required String Function() projectIdActual,
  required void Function() fijarPersistencia,
  required Future<void> Function(String host, int puerto) usarAuthEmulador,
  required void Function(String host, int puerto) usarFirestoreEmulador,
}) async {
  if (!modoPosible) {
    await inicializar(null);
    fijarPersistencia();
    return false;
  }
  if (!esSimulador) throw const ModoPruebaNoDisponible();

  await inicializar(kProjectIdEmulador);
  final real = projectIdActual();
  if (real != kProjectIdEmulador) throw ProjectIdEmuladorIgnorado(real);

  fijarPersistencia();
  usarFirestoreEmulador(kHostEmulador, kPuertoFirestoreEmulador);
  await usarAuthEmulador(kHostEmulador, kPuertoAuthEmulador);
  return true;
}

/// Clave de preferencias con el último modo con el que arrancó la app.
const String kClaveUltimoModoFirebase = 'ultimo_modo_firebase';

/// True si el modo cambió respecto del último arranque (R3): hay que cerrar la
/// sesión guardada en el llavero, que no distingue de qué proyecto viene.
/// [ultimo] es el valor guardado (`null` en la primera ejecución).
bool cambioElModoDeFirebase({required String? ultimo, required bool activo}) {
  final actual = activo ? 'emulador' : 'produccion';
  // Primera ejecución sin modo: no hay nada que limpiar.
  if (ultimo == null) return activo;
  return ultimo != actual;
}

String nombreDelModoDeFirebase(bool activo) =>
    activo ? 'emulador' : 'produccion';
