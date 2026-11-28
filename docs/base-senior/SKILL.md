---
name: base-senior
description: Base de conocimiento de ingeniería de software (curso "De cero a senior") adaptada a Flutter/Dart/Riverpod, Astro y Firebase/Supabase. Úsala siempre que vayas a escribir, revisar, refactorizar o diseñar código, escribir una SPEC o tomar una decisión técnica en este repo.
---

# Base senior de programación

Fuente: curso "De cero a senior" de Juan Sebastián Charry Rodríguez,
https://sebastian164.github.io/de-cero-a-senior/ . Esta skill resume sus
principios con palabras propias y los traduce a nuestro stack.

## Cómo usar esta base

1. **Las reglas del repo mandan.** Si `CLAUDE.md`, una SPEC o un archivo de
   metodología del repo dice otra cosa, se sigue el repo y se anota la
   diferencia para que Carlos decida. Esta base agrega criterio, no reemplaza
   reglas existentes.
2. **Principios, no código.** El curso está escrito en Java/Spring, Angular y
   React, y gran parte de su código es ilustrativo (no se ejecutó). Nunca se
   copia código del curso: se aplica la idea en Dart o TypeScript.
3. **Cada principio tiene un "cuándo no".** Aplicar un patrón donde no hay
   problema que resolver también es un error de diseño.
4. **Toda decisión técnica se justifica.** En el reporte de cada cambio se dice
   qué se decidió, qué alternativa se descartó y por qué.

## Qué aplica a nuestros repos

| Tema del curso | Aplica | Cómo se traduce |
| --- | --- | --- |
| OO, SOLID, patrones, clean code | Sí | Dart (app) y TypeScript (sitios) |
| Código testeable, TDD, refactor | Sí | `flutter test`, tests de dominio puros |
| Clean architecture / hexagonal | Sí, con medida | `features/<x>/domain · application · data` en Elena |
| SDD (especificar antes de construir) | Sí | Ya lo usamos; ver `references/plantilla-spec.md` |
| Revisión de código, ADR, deuda técnica | Sí | Agente `qa-auditor`; `docs/adr/` |
| Calidad, entrega y observabilidad frontend | Sí | Crashlytics/Analytics, Lighthouse en sitios |
| Seguridad y accesibilidad frontend | Sí | Datos de salud, usuarios de 55+ |
| Spring, JPA, Kafka, sagas, Kubernetes, WebFlux, HikariCP | No | Fuera de nuestro stack; no usarlos como referencia |

## Las 12 reglas

1. **Especificar antes de construir.** Una SPEC dice qué debe pasar, no cómo.
   Cada criterio de aceptación se puede convertir en prueba sin interpretar.
   Incluye casos borde, lo que queda fuera de alcance y preguntas abiertas con
   respuesta por defecto. Plantilla: `references/plantilla-spec.md`.
2. **Separar decisiones de efectos.** El cálculo (IMR, % de grasa, día
   metabólico, precios, estados de una orden) es código puro: recibe datos y
   devuelve datos. Guardar, notificar, leer la hora o la red queda en el borde.
3. **Nada oculto.** `DateTime.now()`, `Random`, generación de IDs, singletons y
   estado global se pasan explícitos: las funciones de dominio reciben `now`
   como parámetro y el borde (provider o notifier) lo lee. Si algo cuesta
   probar, el diseño está acoplado. Checklist: `references/checklist-testeable.md`.
4. **Las dependencias apuntan hacia adentro.** `domain/` no importa Flutter,
   Firebase ni Riverpod. `application/` coordina. `data/` implementa los
   repositorios que `domain/` declara. En Astro: la lógica vive en `src/lib/`
   y las páginas solo presentan.
5. **Sin sobrearquitectura.** Un CRUD simple o una pantalla estática no
   necesita capas, mappers ni interfaces extra. Las capas se justifican donde
   hay reglas de negocio reales o un error sale caro (cálculos de salud,
   pagos, datos de clientes).
6. **Red de seguridad antes de refactorizar.** Sin pruebas que fijen el
   comportamiento, refactorizar es editar con esperanza. En código sin pruebas,
   primero pruebas de caracterización (documentan lo que hace hoy).
7. **Un commit, una intención.** O se agrega comportamiento o se reestructura;
   nunca ambos en el mismo commit. Pasos pequeños, pruebas en verde en cada uno.
8. **Lo que una máquina revisa no depende de la memoria.** Antes de declarar
   terminado: formateo, análisis estático, pruebas y build. Si algo falla, no
   se hace commit.
   - Elena: `dart format` · `flutter analyze` · `flutter test`
   - Sitios Astro: `npm run check` (si existe) · `npm run build`
9. **Revisión por prioridad.** Correctitud → diseño → pruebas → seguridad →
   legibilidad → operación. El estilo lo resuelve el formateador. Cada hallazgo
   lleva prefijo: `bloqueante:`, `sugerencia:`, `pregunta:` o `detalle:`.
   Checklist: `references/checklist-revision.md`.
10. **Datos sensibles fuera de los registros.** Nunca registrar datos de salud,
    tokens, contraseñas, teléfonos ni contenido de formularios. Un error
    esperado (validación, permiso) no se reporta como fallo. Al usuario se le
    dice qué pasó y qué puede hacer, nunca una traza.
11. **Cada dependencia cuesta.** Antes de agregar un paquete: tamaño,
    mantenimiento, superficie de ataque, y si la plataforma o unas pocas líneas
    propias bastan.
12. **Decisiones difíciles de revertir se registran.** Modelo de datos,
    contrato compartido app–web, proveedor, esquema de Firestore o Supabase:
    se decide despacio y se escribe un ADR en `docs/adr/` con alternativas
    descartadas y consecuencias negativas. Plantilla: `references/plantilla-adr.md`.
    Decisiones reversibles (nombres, una caché, un widget) se deciden rápido.

## Deuda existente: cómo aplicar las reglas

El código actual no cumple todas estas reglas (por ejemplo, en Elena al
28-nov-2026 hay 10 archivos de `domain/` que importan Flutter, Firebase o
Riverpod y 14 que leen `DateTime.now()` directo). Por eso:

- Las reglas se exigen al **código nuevo** y a las **líneas que el cambio
  toca**, no a todo el repo.
- Una violación existente fuera del cambio se reporta como `detalle:` o
  `sugerencia:`, nunca se corrige en el mismo commit.
- Pagar deuda en bloque requiere una SPEC propia aprobada por Carlos, con red
  de seguridad (pruebas) antes de mover nada.

## Para profundizar

Leer la lección solo cuando la tarea lo requiera (cada lectura gasta contexto):

- SDD: https://sebastian164.github.io/de-cero-a-senior/practicas/sdd/01-especificar-antes-de-construir/
- Código testeable: https://sebastian164.github.io/de-cero-a-senior/java/nivel-04-clean-code-testing/08-codigo-testeable/
- Refactoring: https://sebastian164.github.io/de-cero-a-senior/java/nivel-04-clean-code-testing/04-refactoring/
- Code smells: https://sebastian164.github.io/de-cero-a-senior/java/nivel-04-clean-code-testing/03-code-smells/
- Clean architecture: https://sebastian164.github.io/de-cero-a-senior/java/nivel-05-arquitectura/05-clean-architecture/
- SOLID (React/TS): https://sebastian164.github.io/de-cero-a-senior/react-next/nivel-02-solid/
- TDD: https://sebastian164.github.io/de-cero-a-senior/practicas/tdd/01-rojo-verde-refactor/
- Revisión de código: https://sebastian164.github.io/de-cero-a-senior/java/nivel-12-liderazgo-tecnico/03-revision-de-codigo/
- Decisiones y ADR: https://sebastian164.github.io/de-cero-a-senior/java/nivel-12-liderazgo-tecnico/02-decisiones-y-adr/
- Deuda técnica: https://sebastian164.github.io/de-cero-a-senior/java/nivel-12-liderazgo-tecnico/04-deuda-tecnica-y-estimacion/
- Calidad y observabilidad frontend: https://sebastian164.github.io/de-cero-a-senior/frontend-senior/02-calidad-entrega-y-observabilidad/
- Seguridad frontend: https://sebastian164.github.io/de-cero-a-senior/react-next/nivel-06-avanzado/02-seguridad-y-autenticacion/
- Accesibilidad: https://sebastian164.github.io/de-cero-a-senior/react-next/nivel-06-avanzado/03-accesibilidad-e-internacionalizacion/
