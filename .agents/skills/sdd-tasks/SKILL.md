---
name: sdd-tasks
description: >-
  Fase 3 de Spec-Driven Development (SDD): genera la lista secuencial de tareas atómicas y
  verificables en `specs/<NN-feature>/tasks.md` a partir de `spec.md` y `plan.md`.
---

# SDD Fase 3: Desglose de Tareas (`sdd-tasks`)

Esta skill convierte el diseño técnico de `specs/<NN-feature>/plan.md` en una lista ordenada de tareas pequeñas, trazables y verificables en `specs/<NN-feature>/tasks.md`.

## Prerrequisitos
- Existencia de `specs/<NN-feature>/spec.md` y `specs/<NN-feature>/plan.md`.

## Reglas de Desglose
1. Cada tarea debe ser atómica y tener un resultado claro (archivos creados/modificados y criterio de verificación).
2. Incluye siempre tareas explícitas para:
   - Creación de modelos/interfaces y mocks/fakes de soporte.
   - Implementación de la lógica de dominio y adaptadores.
   - Creación y ejecución de pruebas unitarias cubriendo los criterios de aceptación de `spec.md`.
   - Actualización de `docs/contexto_proyecto.md` al finalizar la feature.

## Formato de `specs/<NN-feature>/tasks.md`

```markdown
# Tareas: <Título de la Funcionalidad>

- **Spec**: `specs/<NN-feature>/spec.md`
- **Plan**: `specs/<NN-feature>/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Mocks
- [ ] **T01**: <Descripción clara de la tarea y archivo objetivo>
- [ ] **T02**: <Creación de mocks/fakes o abstracciones de prueba>

## Fase 2: Implementación Core
- [ ] **T03**: <Implementación de lógica principal>
- [ ] **T04**: <Integración / puntos de entrada>

## Fase 3: Pruebas Unitarias y Verificación
- [ ] **T05**: <Implementación de tests unitarios para RN-01, RN-02...>
- [ ] **T06**: <Ejecución de suite de tests, compilación y actualización de `docs/contexto_proyecto.md`>
```

## Siguiente Paso
Presenta el desglose al usuario y solicita confirmación para iniciar la ejecución con `sdd-implement`.
