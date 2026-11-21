# Tareas: Alineación Dinámica de Pies al Suelo por Rig en Salto y Aterrizaje

- **Spec**: `specs/95-dynamic-rig-foot-grounding-jump-land/spec.md`
- **Plan**: `specs/95-dynamic-rig-foot-grounding-jump-land/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Evaluador de Pies y Re-anclaje Dinámico
- [x] **T01**: Implementar `_compute_animation_min_foot_y(...)` y `_ground_animation_hips_to_idle_feet(...)` en `game/src/adapters/godot_character_visual_adapter.gd`, aplicándolo a `Durazno_Jump`, `Durazno_Land`, `Annia_Jump` y `Annia_Land`.

## Fase 2: Pruebas Unitarias y Verificación
- [x] **T02**: Añadir pruebas unitarias en `game/tests/unit/test_jump_collider_and_landing_sync.gd` validando RN-01 a RN-03.
- [x] **T03**: Ejecutar `.\test.cmd`, verificar medición de pies y actualizar `docs/contexto_proyecto.md`.
