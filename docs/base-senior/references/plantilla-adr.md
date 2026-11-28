# Plantilla de ADR (registro de decisión)

Un ADR por decisión difícil de revertir, de una página, en `docs/adr/` dentro
del repo. Sirve para que meses después se sepa por qué se decidió algo, y no se
deshaga sin razón ni se conserve por miedo.

```markdown
# ADR-NNN: <título>

- Estado: aceptada · <fecha> · reemplaza a ADR-XXX (si aplica)

## Contexto
Problema, restricciones (tiempo, presupuesto, que lo mantiene una sola
persona) y fuerzas en juego.

## Decisión
Lo decidido, en una o dos frases afirmativas.

## Alternativas consideradas
- <alternativa>: descartada porque <motivo>.
- No hacer nada: descartada porque <motivo>.

## Consecuencias
- Positivas:
- Negativas:
- Pendiente o en riesgo:

## Revisar si
Condiciones que obligarían a reconsiderarla.
```

## Reglas

- Un ADR no se edita: si la decisión cambia, se escribe uno nuevo que
  reemplaza al anterior.
- Las alternativas descartadas son lo más valioso: evitan repetir la discusión.
- Un ADR sin consecuencias negativas no es honesto.
- Decisiones reversibles (nombre de una clase, una caché, un widget) no
  necesitan ADR: se deciden rápido.
- Antes de decidir algo incierto, un prototipo desechable con tiempo acotado
  sobre el punto de mayor riesgo.
