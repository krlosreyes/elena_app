# CLAUDE.md — Elena App (elena_app)

Archivo de reglas para cualquier agente que trabaje en este repo. Léelo primero.

## Qué es

App móvil de salud metabólica en Flutter, publicada en App Store (solo iPhone).
Comparte Firestore y Firebase Auth con el sitio metamorfosisvital.com.co (repo
`Web_Site`). Funciones en la nube en `~/Proyectos/elena-functions`.

## Stack

Flutter · Dart · Riverpod · Firebase (Auth, Firestore, Functions) · HealthKit.

## Estructura

`lib/src/features/<funcionalidad>/{domain,application,data,presentation}` ·
`lib/src/core` · `lib/src/shared` · `lib/src/router` · pruebas en `test/` ·
SPECs en `specs/`.

Arquitectura obligatoria: `../documentacion/arquitectura/CONSTITUTION.md`
(fuera de este repo). Si choca con algo de este archivo, manda la constitución.

Agentes del equipo: `.claude/agents/` (fuente versionada en `docs/agentes/`).

## Base de conocimiento de programación

- Antes de escribir, revisar o refactorizar código, escribir una SPEC o tomar
  una decisión técnica, lee `docs/base-senior/SKILL.md`
  (o carga la skill `base-senior` si está instalada en `.claude/skills/`).
- Fuente: curso "De cero a senior" (https://sebastian164.github.io/de-cero-a-senior/).
  Se aplican sus principios; nunca se copia su código (Java/TypeScript ilustrativo).
- Las reglas de este archivo mandan sobre la skill. Si chocan, se anota y decide Carlos.

## Reglas de trabajo

1. Nada se implementa sin SPEC aprobada por Carlos. Commit con prefijo
   `SPEC-NNN:` y mensaje en español. Una SPEC, una intención.
2. Antes de tocar código para corregir un bug, mapear y proteger lo que ya
   funciona (protocolo de no regresión).
3. Los cálculos de salud (IMR, % de grasa, día metabólico) deben coincidir con
   los del sitio `Web_Site`; si cambias uno, verifica el otro.
4. Texto visible: español neutro, sin voseo, cercano y no clínico. La audiencia
   es mayoritariamente de 55+: nada de texto gris pequeño.
5. Nunca uses credenciales de producción de Firebase ni datos reales de
   usuarios en pruebas.
6. Al terminar cada cambio, entrega a Carlos el bloque completo de comandos
   para aplicar, probar y compilar, incluido generar el .ipa.
7. Antes de declarar terminado: `dart format`, `flutter analyze` y
   `flutter test` en verde.
8. Las notas de .claude/agent-memory/ solo guardan aprendizajes sobre el código
   y el proceso. Nunca datos de usuarios, correos, claves ni cifras de salud de
   personas reales.
9. Ningún build se compila para App Store sin pasar docs/RELEASE_CHECKLIST.md.
