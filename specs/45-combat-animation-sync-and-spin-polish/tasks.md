# Tareas: Sincronización de Animaciones de Combate, Giro 360° Fluido y Ajuste de Suelo

- **Spec**: `specs/45-combat-animation-sync-and-spin-polish/spec.md`
- **Plan**: `specs/45-combat-animation-sync-and-spin-polish/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Actualización Continua de Combate a 60 Hz
- [x] **T01**: Modificar `game/src/core/character_visual_core.gd` para que los estados de combate emitan `apply_animation_state` con el tiempo continuo acumulado a 60 Hz, preservando los 15 FPS para locomoción.

## Fase 2: Articulación Procedural de Brazo y Espada
- [x] **T02**: Cachear `_right_arm_node` y `_left_arm_node` en `game/src/adapters/godot_character_visual_adapter.gd` y detener el `AnimationPlayer` cuando no hay clips horneados de ataque.
- [x] **T03**: Implementar la cinemática de barrido amplio para `_right_arm_node` y `_sword_pivot` en `ATTACK_1`, `ATTACK_2`, `ATTACK_3` y `CHARGE_ATTACK`, y sincronizar con la estela de corte.
- [x] **T04**: Pulir la malla y orientación del disco de corte 360° (`SpinAttackDiscMesh`) con borde luminoso nítido y radio de $1.8\text{m}$.

## Fase 3: Corrección de Suelo y Verificación
- [x] **T05**: Corregir la forma y posición de la colisión de suelo en `game/src/scenes/showroom/animation_showroom_level.gd` para que coincida exactamente con $Y = 0.0$.
- [x] **T06**: Crear la batería de pruebas unitarias en `game/tests/unit/test_combat_animation_sync.gd`.
- [x] **T07**: Ejecutar `.\test.cmd` garantizando que toda la suite de pruebas pase con 0 fallos.
- [x] **T08**: Actualizar la base de conocimiento y la Matriz Canónica en `docs/contexto_proyecto.md`.
