# Tareas: Calibración Frontal del Combo de 3 Golpes, Espada por Rig y After Image Sincronizado (Editor-First)

- **Spec**: `specs/91-combo-attack-pose-editor-tuning/spec.md`
- **Plan**: `specs/91-combo-attack-pose-editor-tuning/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Modelos Core y Recursos Editables (`.tres`)
- [x] **T01**: Crear `AttackPoseProfile` en `game/src/core/combat/attack_pose_profile.gd` (`@tool`, `extends Resource`) con las 3 poses clave en grados (Anticipación, Impacto, Seguimiento), ventana activa de estela (`trail_start_t`, `trail_end_t`), evaluación determinista `evaluate_pose_radians(normalized_t: float)` y constructores por defecto para Golpes 1, 2 y 3 centrados hacia `+Z`.
- [x] **T02**: Crear `WeaponGripProfile` en `game/src/core/combat/weapon_grip_profile.gd` (`@tool`, `extends Resource`) con perfiles de empuñadura y orientación de hoja para `MIXAMO` (Durazno/Annia), `KENNEY` (Cubito/Orco), `KAYKIT` y `FALLBACK`, más `SwordTrailBufferCore` en `game/src/core/combat/sword_trail_buffer_core.gd` (`extends RefCounted`) para muestreo de base/punta de espada y generación de geometría ribbon.
- [x] **T03**: Crear los 3 recursos canónicos `.tres` en `game/assets/resources/combat/attack_1_pose.tres`, `attack_2_pose.tres` y `attack_3_pose.tres`, y ampliar `CharacterVisualConfig` (`game/src/core/character_visual_config.gd`) con los perfiles de pose, `combat_config: MeleeCombatConfig`, `trail_max_samples` y `blade_tip_length`.

## Fase 2: Adaptador Visual, Articulación Mixamo, Estela de Punta y Previsualizador `@tool`
- [x] **T04**: Actualizar `GodotCharacterVisualAdapter` (`game/src/adapters/godot_character_visual_adapter.gd`) para:
  - Articular el brazo derecho/izquierdo en rigs Mixamo (`Skeleton3D` override sobre Idle en Durazno y Annia) y exponer `_right_arm_node` / `_left_arm_node`.
  - Aplicar `WeaponGripProfile` por familia de rig y evaluar `AttackPoseProfile` leyendo duraciones de `MeleeCombatConfig`.
  - Construir `_sword_ribbon_trail_mesh` como hijo de `_visual_pivot` (desacoplado de `_character_root`), muestreando la base y la punta real de la espada cuadro a cuadro con `SwordTrailBufferCore`, e implementar `preview_attack_at_normalized_time()`.
- [x] **T05**: Exponer `@export_group("Combo Attack Poses (3-Hit)")` en `GodotPlayerController` (`game/src/adapters/godot_player_controller.gd`) y `@export_group("Combo Attack Editor Preview (@tool)")` en `AnimationShowroomLevel` (`game/src/scenes/showroom/animation_showroom_level.gd`) con selector de golpe, deslizador `preview_normalized_time`, autoplay y gizmo frontal/punta de espada.

## Fase 3: Pruebas Unitarias, Auditoría y Documentación
- [x] **T06**: Crear la suite de pruebas `game/tests/unit/test_combo_attack_pose_and_trail_sync.gd` validando los Escenarios 1 a 7 de `spec.md` (centrado frontal ±10° en impacto, direcciones de corte 1/2/3, orientación de espada en los 4 personajes, movimiento de brazo ≥20° en Durazno, sincronización de estela con la punta a ≤1cm fuera de `_character_root`, y previsualizador `@tool` en Showroom).
- [x] **T07**: Ejecutar `.\test.cmd` verificando que toda la suite pase en verde sin regresiones, actualizar `docs/contexto_proyecto.md` (Matriz Canónica e Historial) y marcar `specs/91-combo-attack-pose-editor-tuning/spec.md` como `Completado`.
