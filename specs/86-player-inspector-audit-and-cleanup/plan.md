# Plan de Implementación: Auditoría, Limpieza de Bugs Legacy y Exposición Completa del Inspector de Player

- **ID**: `86-player-inspector-audit-and-cleanup`
- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/86-player-inspector-audit-and-cleanup/spec.md)
- **Fecha**: 2026-11-16

## 1. Diseño Técnico

### 1.1 Refactorización de `GodotPlayerController` (`game/src/adapters/godot_player_controller.gd`)
1. **Enum `CharacterPreset` Estandarizado**:
   - `enum CharacterPreset { DURAZNO = 0, KENNEY_CUBITO = 1, ANNIA = 2, ORC_WARRIOR = 3, CUSTOM_FILE = 4 }` mapeado a las rutas de `PlayerSessionCore.MODEL_CATALOG`.
2. **Grupos `@export_group` Completos y Reactivos**:
   - `@export_group("Character Model & Collider")`: `character_preset`, `character_model_path`, `capsule_height`, `capsule_radius`.
   - `@export_group("Jump & Locomotion Tuning")`: `move_speed`, `jump_velocity`, `gravity`, `max_fall_speed`, `dpad_deadzone`, `quantize_8_directions`, `camera_relative_axes`, `smooth_character_turn`, `turn_speed_rad_per_sec`.
   - `@export_group("Combat, Damage & Knockback Tuning")`:
     - Daños: `attack_1_damage`, `attack_2_damage`, `attack_3_damage`, `charge_attack_damage`, `jump_attack_damage`.
     - Alcance y Avance: `melee_reach`, `charge_attack_radius`, `attack_2_step_fx32`, `attack_3_step_fx32`.
     - Hitstop: `attack_1_hitstop_frames`, `attack_2_hitstop_frames`, `attack_3_hitstop_frames`.
     - Knockback: `attack_1_knockback_fx32`, `attack_2_knockback_fx32`, `attack_3_knockback_fx32`, `charge_attack_knockback_fx32`, `jump_attack_knockback_fx32`, `knockback_damping_per_frame`.
   - `@export_group("Animation, Slash Trails & Blob Shadow")`:
     - Velocidades y Stepped FPS: `walk_animation_speed`, `run_animation_speed`, `walk_speed_threshold`, `run_speed_threshold`, `animation_fps`.
     - Transiciones y Aterrizaje: `animation_blend_time`, `landing_squash_depth`, `landing_recovery_speed`.
     - Slash Trails & Hitbox: `show_debug_hitbox`, `slash_trail_enabled`, `slash_trail_color`, `spin_disc_radius`, `spin_disc_color`.
     - Blob Shadow: `max_shadow_scale`, `min_shadow_scale`, `max_shadow_alpha`, `min_shadow_alpha`.
   - `@export_group("Occlusion Silhouette")`: `silhouette_enabled`, `silhouette_color`, `silhouette_occlusion_bias`, `silhouette_min_height`.
3. **Método No-Destructivo `setup(arena_config, height, radius)` y `_sync_configs_from_exports()`**:
   - Reutiliza `_locomotion_config`, `_combat_config` y `_visual_config` si ya fueron instanciados, sincronizando todos los `@export` sin pisarlos con constantes hardcodeadas.
   - Si `_visual_adapter` ya existe, no recrea los nodos hijos innecesariamente, preservando el modelo y estado actual.

### 1.2 Limpieza de Código Legacy en `ForestLevel` (`game/levels/forest/forest_level.gd`)
- Actualizar `enum PlayerModelChoice` para eliminar `KAYKIT_KNIGHT` y `SKELETON_WARRIOR` (no jugables según Spec 71) o mantener alias compatibles sin sobrescribir las propiedades de `PlayerCharacter` en `_setup_player()` a menos que se modifiquen explícitamente desde los setters de `ForestLevel`.

### 1.3 Pruebas Automatizadas
- Crear `game/tests/unit/test_player_inspector_audit.gd` verificando:
  - Presencia y propagación reactiva de todos los grupos `@export` (`Locomotion`, `Combat`, `Animation/Slash/Shadow`, `Model/Collider`, `Silhouette`).
  - No-destrucción de `_combat_config` y `_locomotion_config` al re-invocar `setup()`.
  - Sincronización del enum `character_preset` con `character_model_path`.
