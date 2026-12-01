# Tareas: Mejora de Animaciones de Combate y Game Feel (Juice) de Durazno

- **Spec**: `specs/126-durazno-combat-animation-and-juice/spec.md`
- **Plan**: `specs/126-durazno-combat-animation-and-juice/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Core de Combate y Shader
- [x] **T01**: Añadir `attack_3_jump_cancel_frame` y `jump_buffer_frames` en `game/src/core/combat/melee_combat_config.gd` e implementar `notify_jump_pressed_during_combat()` / `consume_jump_cancel_request()` en `game/src/core/combat/melee_combat_core.gd` (RN-03).
- [x] **T02**: Añadir `uniform float damage_flash` en `game/assets/shaders/retro_nds.gdshader` manteniendo `vertex_lighting` y `filter_nearest` (RN-04).

## Fase 2: Adaptador Visual de Durazno y Controlador
- [x] **T03**: Corregir `STATE_JUMP_ATTACK` en `game/src/adapters/godot_character_visual_adapter.gd` para aplicar `_apply_mixamo_arm_bone_overrides` y activar `SwordRibbonTrailMesh` en descenso; corregir `_is_recovering` en `STATE_IDLE` para permitir interpolación suave con `BoneAttachment3D` (RN-01).
- [x] **T04**: Añadir detección e interpolación de huesos de columna (`Spine`/`Spine1`) en `_mixamo_skeleton`, micro-shake lateral durante `is_hitstopped` y `trigger_combat_squash()` seguro con `Tween` (RN-02, RN-04).
- [x] **T05**: Unificar `trigger_impact_shake()` con el grupo `"follow_camera"`, añadir `trigger_damage_flash()` y hooks de SFX con variación de pitch (`0.92 - 1.08`) en `godot_character_visual_adapter.gd` y `@export`s en `godot_player_controller.gd` (RN-04, RN-05).

## Fase 3: Pruebas Unitarias, Auditoría y Documentación
- [x] **T06**: Crear `game/tests/unit/test_durazno_combat_juice_and_animations.gd` cubriendo RN-01..RN-05 y registrarlo en `game/tests/run_tests.gd`.
- [x] **T07**: Ejecutar `.\test.cmd` verificando 100% de tests en verde (incluyendo regresión de combos y Durazno) y actualizar `docs/contexto_proyecto.md`.
