# ADR-001: `imr.current.metabolicAge` y `ffmi` pueden ser `null` (contrato app–sitio)

- Estado: aceptada · 28-nov-2026 · SPEC-310 (segunda corrección, D4)

## Contexto
`imr.current` en Firestore es un contrato compartido entre la app y el sitio
metamorfosisvital.com.co (`src/lib/types/user.ts`). Hasta ahora `metabolicAge`
y `ffmi` eran siempre números. Con un % de grasa no confiable (no finito o
mayor de 60,0 ya redondeado, "repetir medidas") el motor del IMR no puede
estimar la masa magra: usar el relleno poblacional 15 % H / 25 % M (sin
fuente) daba un IMR mejor con peores medidas y un FFMI imposible (35,89).

## Decisión
Con "repetir medidas" el motor no calcula el FFMI ni la edad metabólica, y la
app escribe en `imr.current` las claves `metabolicAge: null` y `ffmi: null`
(claves presentes con valor nulo). El sitio aplica la misma regla en su motor
y el tipo `ImrResult` pasa a `number | null` en esos dos campos.

## Alternativas consideradas
- Clave ausente: descartada porque no se distingue de un documento viejo al
  que le falta la clave, y el mapa dejaría de tener siempre las mismas claves.
- Un valor centinela (0, -1): descartada porque un lector que no lo conozca lo
  mostraría como dato real ("0 años").
- Mantener el relleno 15/25: descartada por ciencia-coherencia (IMR mejor con
  peores medidas, sin fuente).
- No hacer nada: descartada por lo mismo.

## Consecuencias
- Positivas: el IMR nunca sube por una medida peor; no se muestran números sin
  base; app y sitio dan la misma Estructura y la misma edad metabólica ("—").
- Negativas: todo lector nuevo de `imr.current` (web, funciones en la nube,
  informes) debe tratar `null` en `metabolicAge` y `ffmi`. Un documento viejo
  conserva el número anterior hasta la siguiente escritura de `imr.current`; por
  eso el panel del sitio no se fía de él cuando la lectura del % es "repetir".
- Pendiente o en riesgo: las entradas ya guardadas en `imr_history` no se
  recalculan (SPEC-310, decisión 2). `engineVersion` no cambia, así que las
  entradas con "repetir medidas" se reconocen por `metabolicAge: null`.

## Revisar si
Se define una meta o una estimación de edad metabólica sin % de grasa
confiable (SPEC-312), o si otro lector del contrato no puede tratar nulos.
