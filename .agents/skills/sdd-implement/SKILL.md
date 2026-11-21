---
name: sdd-implement
description: >-
  Fase 4 de Spec-Driven Development (SDD): ejecuta secuencialmente las tareas definidas en
  `specs/<NN-feature>/tasks.md`, incluyendo mocks y pruebas unitarias, actualizando el progreso.
---

# SDD Fase 4: Implementación Guiada por Especificación (`sdd-implement`)

Esta skill ejecuta las tareas planificadas en `specs/<NN-feature>/tasks.md` siguiendo estrictamente el diseño de `plan.md` y los criterios de `spec.md`.

## Prerrequisitos
- Existencia de `spec.md`, `plan.md` y `tasks.md` dentro de `specs/<NN-feature>/`.
- Lectura previa de `docs/contexto_proyecto.md`.

## Procedimiento Paso a Paso

### 1. Ejecución Secuencial y Trazable
Por cada tarea pendiente (`[ ]`) en `specs/<NN-feature>/tasks.md`:
1. Marca la tarea como en progreso (`[/]`) en `tasks.md`.
2. Implementa los cambios de código cumpliendo las convenciones de `docs/contexto_proyecto.md`.
3. Implementa los mocks/fakes y pruebas unitarias correspondientes sin omitirlos.
4. Verifica que el código compila y las pruebas pasan.
5. Marca la tarea como completada (`[x]`) en `tasks.md`.

### 2. Cierre de Funcionalidad
Al completar todas las tareas de `tasks.md`:
1. Ejecuta el comando de compilación y la suite completa de pruebas del proyecto.
2. Actualiza `docs/contexto_proyecto.md` registrando la feature completada, incorporando cualquier nuevo subsistema a la **Matriz Canónica de Navegación Rápida** y documentando decisiones arquitectónicas clave.
3. Cambia el estado de `specs/<NN-feature>/spec.md` a `Completado`.
4. Entrega un resumen conciso de los cambios realizados y el resultado de las pruebas.
