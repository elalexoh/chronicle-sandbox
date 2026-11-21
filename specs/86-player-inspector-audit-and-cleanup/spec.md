# Especificación: Auditoría, Limpieza de Bugs Legacy y Exposición Completa del Inspector de Player

- **ID**: `86-player-inspector-audit-and-cleanup`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Corregir los bugs de código legacy detectados en `GodotPlayerController` y `ForestLevel`, y exponer de forma estructurada y 100% reactiva todos los parámetros de **Modelo, Colisión, Locomoción/Giro, Combate/Knockback, Animación/Slash Trails y Blob Shadow** en el Inspector de Godot.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Eliminación de Bugs Legacy y Sobrescrituras en `setup()`)**:
  - `GodotPlayerController.setup()` ya no debe sobrescribir con valores hardcodeados `quantize_8_directions`, `camera_relative_axes` ni `smooth_character_turn`, sino leer siempre las propiedades `@export` del propio nodo `PlayerCharacter`.
  - Cuando `setup()` se invoca sobre un `GodotPlayerController` ya inicializado (por ejemplo al cambiar de stage en `GodotArenaBuilderAdapter.build_spawn_placeholder`), debe reutilizar las instancias `_locomotion_config`, `_combat_config` y `_visual_config` existentes en lugar de destruirlas y perder referencias o configuraciones en vivo.
  - En `ForestLevel._setup_player()`, eliminar la sobrescritura que machacaba los valores del nodo `PlayerCharacter` si el usuario los había editado directamente en el `PlayerCharacter`, y alinear `PlayerModelChoice` con los 4 personajes jugables oficiales (`Durazno`, `Kenney Cubito`, `Annia`, `Orco Guerrero`, `Custom File`).
- **RN-02 (Grupo 1 — Character Model & Collider)**:
  - `character_preset: CharacterPreset` (`DURAZNO`, `KENNEY_CUBITO`, `ANNIA`, `ORC_WARRIOR`, `CUSTOM_FILE`).
  - `character_model_path: String` (`@export_file("*.glb", "*.fbx")`).
  - `capsule_height: float = 1.4` y `capsule_radius: float = 0.35`, sincronizados reactivamente con el `CapsuleShape3D`.
- **RN-03 (Grupo 2 — Jump & Locomotion Tuning)**:
  - `move_speed: float = 6.0`
  - `jump_velocity: float = 4.8`
  - `gravity: float = 18.0`
  - `max_fall_speed: float = 25.0`
  - `dpad_deadzone: float = 0.20`
  - `quantize_8_directions: bool = false`
  - `camera_relative_axes: bool = true`
  - `smooth_character_turn: bool = true`
  - `turn_speed_rad_per_sec: float = 18.0`
- **RN-04 (Grupo 3 — Combat, Damage & Knockback Tuning)**:
  - Daños por ataque: `attack_1_damage` (`15`), `attack_2_damage` (`18`), `attack_3_damage` (`30`), `charge_attack_damage` (`42`), `jump_attack_damage` (`24`).
  - Alcance y pasos de avance: `melee_reach` (`1.95`), `charge_attack_radius` (`2.4`), `attack_2_step_fx32` (`450`), `attack_3_step_fx32` (`950`).
  - Hitstop: `attack_1_hitstop_frames` (`3`), `attack_2_hitstop_frames` (`3`), `attack_3_hitstop_frames` (`5`).
  - Knockback: `attack_1_knockback_fx32` (`1228`), `attack_2_knockback_fx32` (`1433`), `attack_3_knockback_fx32` (`2457`), `charge_attack_knockback_fx32` (`2867`), `jump_attack_knockback_fx32` (`1800`), `knockback_damping_per_frame` (`0.80`).
- **RN-05 (Grupo 4 — Animation, Slash Trails & Blob Shadow)**:
  - Velocidades y umbrales: `walk_animation_speed` (`0.85`), `run_animation_speed` (`1.25`), `walk_speed_threshold` (`0.1`), `run_speed_threshold` (`3.5`), `animation_fps` (`15.0`).
  - Transiciones y aterrizaje: `animation_blend_time` (`0.10`), `landing_squash_depth` (`0.04`), `landing_recovery_speed` (`24.0`).
  - Slash Trails y Debug Hitbox: `show_debug_hitbox` (`false`), `slash_trail_enabled` (`true`), `slash_trail_color` (`Color(1,1,1,0.95)`), `spin_disc_radius` (`1.8`), `spin_disc_color` (`Color(1,1,1,0.90)`).
  - Blob Shadow: `max_shadow_scale` (`1.0`), `min_shadow_scale` (`0.45`), `max_shadow_alpha` (`0.65`), `min_shadow_alpha` (`0.18`).
- **RN-06 (Grupo 5 — Occlusion Silhouette)**:
  - `silhouette_enabled`, `silhouette_color`, `silhouette_occlusion_bias`, `silhouette_min_height`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Sincronización de Locomoción y Giro sin sobrescrituras
- **Dado** un `GodotPlayerController` donde el diseñador cambia `quantize_8_directions = true`, `smooth_character_turn = false`, `turn_speed_rad_per_sec = 25.0` y `max_fall_speed = 30.0`.
- **Cuando** se inicializa o reconstruye el nivel (`setup()`).
- **Entonces** `_locomotion_config` preserva exactamente los valores exportados sin ser pisado por constantes hardcodeadas.

### Escenario 2: Sincronización de Daño, Alcance, Pasos y Knockback
- **Dado** un `GodotPlayerController` con ajustes personalizados de daño (`attack_1_damage = 25`), alcance (`melee_reach = 2.5`) y paso de combo (`attack_2_step_fx32 = 600`).
- **Cuando** se consulta `get_combat_config()`.
- **Entonces** todos los parámetros coinciden 1:1 con los valores del Inspector y la instancia de `MeleeCombatConfig` se preserva tras múltiples llamadas a `setup()`.

### Escenario 3: Sincronización de Animación, Slash Trails y Blob Shadow
- **Dado** un `GodotPlayerController` con cambios en `run_animation_speed`, `animation_fps`, `slash_trail_enabled`, `slash_trail_color` y `max_shadow_scale`.
- **Cuando** se consulta `get_visual_config()`.
- **Entonces** todos los parámetros se reflejan de inmediato en `CharacterVisualConfig` y `GodotCharacterVisualAdapter`.
