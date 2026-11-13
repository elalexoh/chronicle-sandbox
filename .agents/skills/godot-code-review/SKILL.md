---
name: godot-code-review
description: >-
  Checklist de auditoría de calidad y revisión de código para Godot 4.x bajo metodología SDD.
  Úsese durante y al finalizar `sdd-implement` para verificar aislamiento de `src/core/`, tipado
  estático, cobertura de Fakes/Mocks y cumplimiento de Clean CLI antes de cerrar una tarea.
---

# Skill: Auditoría de Código y Calidad SDD (`godot-code-review`)

Esta skill actúa como compuerta de calidad (*Quality Gate*) antes de marcar cualquier tarea como `[x]` en `specs/<NN-feature>/tasks.md`.

## Checklist de Verificación Obligatoria

### 1. Pureza Arquitectónica (`game/src/core/`)
- [ ] ¿Todos los scripts en `game/src/core/` extienden únicamente `RefCounted` o `Resource`?
- [ ] ¿Hay **cero** referencias a `Node`, `SceneTree`, `Input`, `Area3D`, `CharacterBody3D` o `get_tree()` dentro de `game/src/core/`?
- [ ] ¿Las dependencias externas (reloj, input, escena, colisiones) están abstraídas mediante un `*Port`?

### 2. Calidad GDScript 2.0 y Seguridad
- [ ] ¿Todas las funciones tienen tipos explícitos en sus argumentos y tipo de retorno (`-> void`, `-> float`, etc.)?
- [ ] ¿Se evitan divisiones por cero, `NaN` al normalizar vectores nulos (`Vector2.ZERO` / `Vector3.ZERO`) y accesos a nodos nulos?
- [ ] ¿Los adaptadores visuales tienen fallback seguro cuando se ejecutan en modo headless sin caché de importación del editor?

### 3. Pruebas Unitarias y Dobles de Prueba (`game/tests/`)
- [ ] ¿Existe al menos un doble de prueba (`Fake*` / `Mock*`) para los nuevos puertos o adaptadores?
- [ ] ¿Todos los criterios de aceptación y casos borde de `spec.md` están cubiertos por tests en `game/tests/` y registrados en `game/tests/run_tests.gd`?
- [ ] ¿El comando `.\test.cmd` finaliza con `0 failed` y sin errores ni advertencias de compilación GDScript?

### 4. Documentación Viva y SDD
- [ ] ¿Están actualizados los estados `[x]` en `specs/<NN-feature>/tasks.md`?
- [ ] ¿Está actualizado el historial y arquitectura en `docs/contexto_proyecto.md` al completar la especificación?
