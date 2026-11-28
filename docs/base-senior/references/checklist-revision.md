# Checklist de revisión de código

Orden de prioridad. El estilo no se discute: lo resuelve el formateador.

1. **Correctitud.** ¿Hace lo que pide la SPEC? ¿Casos borde, errores, datos
   vacíos, sin red, cambio de cuenta, zona horaria y concurrencia?
2. **Diseño.** ¿Está en la capa correcta? ¿`domain/` sigue sin importar
   Flutter, Firebase ni Riverpod? ¿Responsabilidades claras? ¿Hay
   sobrearquitectura sin necesidad?
3. **Pruebas.** ¿Verifican comportamiento? ¿Fallarían si el código estuviera
   mal? ¿Son deterministas (sin reloj real, sin red)?
4. **Seguridad.** ¿Se validan las entradas? ¿Las reglas de Firestore o RLS de
   Supabase cubren el cambio? ¿Datos de salud, teléfonos o tokens protegidos y
   fuera de los registros?
5. **Legibilidad.** ¿Alguien nuevo lo entiende? ¿Nombres claros? ¿El texto
   visible cumple el tono del repo (español neutro, sin voseo)?
6. **Operación.** ¿Hay forma de revertir? ¿Migraciones o cambios de esquema
   compatibles con los datos existentes? ¿Registros útiles sin datos personales?

## Cómo comentar

- Prefijo obligatorio: `bloqueante:`, `sugerencia:`, `pregunta:` o `detalle:`.
- Decir qué pasa y por qué importa, y proponer una alternativa.
- Preguntar antes de afirmar que algo está mal.
- Reconocer lo que está bien hecho.
- Veredicto final: APROBADO o RECHAZADO con la lista de bloqueantes.

## Errores del revisor

- Aprobar sin leer.
- Bloquear por preferencias de estilo.
- Revisar solo detalles y no ver problemas de diseño.
- Rediseñar la solución en la revisión en vez de antes de codificar.

## Tamaño del cambio

Un cambio revisable ronda 300-400 líneas y tiene una sola intención. Si es más
grande, se parte antes de revisar.
