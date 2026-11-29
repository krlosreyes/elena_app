---
name: worktrees-numeracion-spec
description: Numeración de SPEC repartida entre worktrees de Elena y reglas de escritura durante el congelamiento de la 1.0.2 (nov-2026)
metadata:
  type: project
---

Al 28-nov-2026 las SPEC se reparten por worktree (la numeración es global, la siguiente es el máximo de TODOS + 1):
- `elena_app` (rama `fix/apple-1-4-1-fuentes`, hotfix del build 1.0.1+92): 314, 316. Carlos compila desde ahí: no escribir en ese árbol.
- `elena_app-spec313` (`spec-313-primer-ayuno`): 313, 315, 317 (reservado).
- `elena_app-spec310` (`spec-310-coherencia-grasa`, la rama de la 1.0.2): 310–312, 318–320.
Congelamiento hasta la 1.0.2: solo 314, 313, 310; lo demás son excepciones que Carlos pide explícitamente.

**Why:** varios agentes trabajan en paralelo en ramas distintas; un número repetido o un archivo escrito en el worktree equivocado rompe el build de Carlos o choca al fusionar.
**How to apply:** antes de numerar, listar `specs/` de los tres worktrees; escribir solo en el worktree que indique la tarea; los arreglos que van en el hotfix llegan a la 1.0.2 por merge (no rebase). Ver [[feedback-aprobacion-spec]].
