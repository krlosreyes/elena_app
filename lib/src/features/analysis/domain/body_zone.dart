// SPEC-168.4.4 (2026-06-03): zona de composición corporal según
// rangos del American Council on Exercise (ACE), iguales al sitio. Misma escala que GoalSuggestionEngine._fatZoneLabel
// — extraída para reuso visual (silueta + badge).
//
// Pure Dart — sin Flutter ni Riverpod.

import 'package:elena_app/src/core/engine/body_fat_reading.dart';
import 'package:flutter/material.dart';

enum BodyZone {
  esencial,
  atletico,
  fitness,
  promedio,
  alto;

  String get label {
    switch (this) {
      case BodyZone.esencial:
        return 'Esencial';
      case BodyZone.atletico:
        return 'Atletas';
      case BodyZone.fitness:
        return 'Fitness';
      case BodyZone.promedio:
        return 'Promedio';
      case BodyZone.alto:
        return 'Obesidad';
    }
  }

  /// Color del badge y del tinte de silueta. Verde = saludable;
  /// ámbar = transición; naranja = riesgo.
  Color get color {
    switch (this) {
      case BodyZone.esencial:
        // Muy debajo del rango — atletas de élite o riesgo opuesto.
        return const Color(0xFF60A5FA); // azul informativo
      case BodyZone.atletico:
        return const Color(0xFF10B981); // verde
      case BodyZone.fitness:
        return const Color(0xFF34D399); // verde-lima
      case BodyZone.promedio:
        return const Color(0xFFF59E0B); // ámbar
      case BodyZone.alto:
        return const Color(0xFFFB923C); // naranja
    }
  }
}

/// Clasifica un % de grasa en una zona ACE según el género.
/// Devuelve null si no hay zona: sin medir, valor no finito o mayor de
/// 60,0 una vez redondeado (repetir medidas).
///
/// SPEC-310 (R1): clasifica con el valor redondeado a 1 decimal, el mismo
/// que ve la persona (24,95 → 25,0 → alto).
///
/// Rangos ACE (igual que el sitio y GoalSuggestionEngine):
///   Hombre: <6 esencial, <14 atlético, <18 fitness, <25 promedio, ≥25 alto
///   Mujer:  <14 esencial, <21 atlético, <25 fitness, <32 promedio, ≥32 alto
BodyZone? bodyZoneFor(double? bf, bool isMale) {
  final double? v = BodyFatReading.from(bf).roundedOrNull;
  if (v == null) return null;
  if (isMale) {
    if (v < 6) return BodyZone.esencial;
    if (v < 14) return BodyZone.atletico;
    if (v < 18) return BodyZone.fitness;
    if (v < 25) return BodyZone.promedio;
    return BodyZone.alto;
  } else {
    if (v < 14) return BodyZone.esencial;
    if (v < 21) return BodyZone.atletico;
    if (v < 25) return BodyZone.fitness;
    if (v < 32) return BodyZone.promedio;
    return BodyZone.alto;
  }
}
