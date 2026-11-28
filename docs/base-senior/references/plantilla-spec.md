# Plantilla de SPEC (qué, no cómo)

Basada en la lección SDD de "De cero a senior". Si el repo ya tiene su propia
estructura de SPEC, se usa la del repo y se verifican contra ella los
criterios de calidad de abajo.

```markdown
# SPEC-NNN: <título>

## Propósito
Qué problema resuelve y para quién, en 2-3 frases.

## Historias
- Como <usuario>, quiero <acción> para <beneficio>.

## Criterios de aceptación
- Cuando <evento>, el sistema debe <respuesta>.
- Mientras <estado>, el sistema debe <respuesta>.
- Si <condición no deseada>, entonces el sistema debe <respuesta>.
- Donde <función opcional> esté activa, el sistema debe <respuesta>.
- El sistema debe <respuesta> (siempre).

## Casos borde y errores
Vacío, muy grande, repetido, no permitido, sin red, cambio de cuenta, otra zona horaria.

## Fuera de alcance
Lista concreta de lo que no se hará.

## Restricciones
Compatibilidad, seguridad, rendimiento, legales (Ley 1581), dispositivos.

## Preguntas abiertas
- <pregunta> → respuesta por defecto: <default>.
```

El diseño técnico (archivos, clases, providers) va en un plan aparte, para
poder cambiarlo sin cambiar lo que recibe el usuario.

## Antes de construir, comprobar

- [ ] Cada criterio se convierte en prueba sin interpretar.
- [ ] No hay palabras vagas ("rápido", "fácil"): todo es medible.
- [ ] Hay casos borde y una sección de fuera de alcance concreta.
- [ ] No hay decisiones de implementación en la SPEC.
- [ ] Cada pregunta abierta tiene respuesta por defecto.
- [ ] Se dice qué pasa con los datos y usuarios existentes (compatibilidad).
- [ ] Carlos la leyó y la aprobó antes de implementar.

## Errores comunes

- Mezclar diseño técnico con la SPEC.
- Criterios imposibles de probar.
- Omitir "fuera de alcance", lo que invita a agregar cosas no pedidas.
- Esconder dudas en vez de listarlas.
- SPECs tan largas que nadie las lee.
- Aceptar una SPEC generada por IA desde un pedido de una línea sin leerla.
