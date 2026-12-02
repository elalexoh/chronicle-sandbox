# Plan Técnico: Postura Pacífica vs Stance de Combate Alerta y Visibilidad de Arma

- **Spec Asociada**: `specs/127-friendly-vs-combat-stance/spec.md`
- **Fecha**: 2026-11-29

## 1. Arquitectura y Diseño de Solución
1. **Capa Core (`game/src/core/`)**:
   - `CharacterVisualPort`: Añadir método virtual `apply_combat_stance_mode(enabled: bool) -> void`.
   - `CharacterVisualCore`: Añadir `_combat_stance_enabled: bool = true` y parámetro opcional `combat_stance_enabled: bool = true` en `update_visuals(...)` (o setter `set_combat_stance_enabled(enabled: bool)`). Al cambiar, notifica a `_visual_port.apply_combat_stance_mode(enabled)`.
2. **Capa Adaptadores (`game/src/adapters/`)**:
   - `GodotCharacterVisualAdapter`:
     - Almacenar `_combat_stance_enabled: bool = true` y parámetros configurables de guardia alerta (`combat_idle_right_arm_deg`, `combat_idle_left_arm_deg`, `combat_idle_spine_deg`, `combat_idle_breath_amp_deg`, `combat_walk_right_arm_deg`).
     - Implementar `apply_combat_stance_mode(enabled: bool) -> void`: actualiza visibilidad de `_right_hand_socket`, `_left_hand_socket`, `_right_hand_bone_attachment`, `_left_hand_bone_attachment`, `_sword_pivot` y `_shield_mesh`. Al re-reconstruir arma (`_rebuild_weapon_in_socket`), respetar `_combat_stance_enabled`.
     - En `_resolve_clip_name(state_name)`: si `_combat_stance_enabled` es `true`, priorizar `"Durazno_Combat_Idle"`, `"Durazno_Combat_Walk"`, `"Durazno_Combat_Run"` si existen en `_anim_player` antes del fallback estándar.
     - En `_apply_combat_weapon_and_slash_pose(state_name, stepped_time)`: cuando `_combat_stance_enabled` es `true` y `state_name == STATE_IDLE` (y no hay clip nativo `Durazno_Combat_Idle`) o `STATE_WALK`/`STATE_RUN` (sin clip `Durazno_Combat_Walk/Run`), aplicar la postura procedural de guardia alerta sobre `_apply_mixamo_arm_bone_overrides` (y `_right_arm_pivot` en fallback rig) + respiración sutil. Cuando es `false`, limpiar overrides para que `Durazno_Idle`/`Durazno_Walking` se reproduzcan relajados.
   - `GodotPlayerController`:
     - Propagar `combat_enabled` al `_visual_core` y `_visual_adapter` tanto en el setter `combat_enabled` / `set_combat_enabled()` como en `_step_physics` / `_sync_config_from_exports()`.
     - Exponer `@export_group("Combat Stance (Hostile)")` con ajuste en tiempo real en el Inspector.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ports/character_visual_port.gd` | Modificar | Añadir `apply_combat_stance_mode(enabled: bool)` |
| `game/src/core/character_visual_core.gd` | Modificar | Gestionar `combat_stance_enabled` y propagar al puerto |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Visibilidad de armas/escudo, clips `Durazno_Combat_*` opcionales y *stance* alerta procedural |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Propagar `combat_enabled` a visual core/adapter y exponer `@export`s |
| `game/tests/fakes/fake_character_visual.gd` | Modificar | Implementar `apply_combat_stance_mode` en el Fake |
| `game/tests/unit/test_friendly_vs_combat_stance.gd` | Crear | Pruebas unitarias de RN-01..RN-04 |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica y Roadmap con Spec 127 |

## 3. Estrategia de Pruebas y Mocks
- **Fakes**: `FakeCharacterVisual` registra `last_combat_stance_enabled` y conteo de llamadas.
- **Tests unitarios**:
  1. `CharacterVisualCore` propaga `combat_stance_enabled` al cambiar de `true` a `false` y viceversa.
  2. `GodotCharacterVisualAdapter` oculta espada y escudo con `apply_combat_stance_mode(false)` y los muestra con `true`, preservando el equipo en `_weapon_visual_profile`.
  3. En `STATE_IDLE`, `combat_stance_enabled = true` aplica rotación de guardia alerta y `Spine` en Mixamo distinta a `combat_stance_enabled = false`.
  4. `GodotPlayerController.set_combat_enabled(false/true)` propaga el estado al adaptador visual inmediatamente.
