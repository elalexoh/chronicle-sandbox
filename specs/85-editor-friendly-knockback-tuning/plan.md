# Plan de Implementación: Ajuste de Knockback de Combate en el Inspector

- **ID**: `85-editor-friendly-knockback-tuning`
- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/85-editor-friendly-knockback-tuning/spec.md)
- **Fecha**: 2026-11-16

## 1. Diseño Técnico

### 1.1 `CombatTargetCore` (`game/src/core/combat/combat_target_core.gd`)
- Añadir propiedades `_knockback_multiplier: float = 1.0` y `_knockback_damping: float = -1.0` (cuando es `< 0.0` usa el `damping_per_frame` global provisto por `step_target`; cuando es `>= 0.0` usa el damping específico del enemigo).
- Añadir métodos `set_knockback_multiplier(val: float)`, `get_knockback_multiplier() -> float`, `set_knockback_damping(val: float)` y `get_knockback_damping() -> float`.
- En `apply_hit(...)`, multiplicar `MeleeCombatConfig.fx32_per_frame_to_mps(knockback_fx32)` por `_knockback_multiplier`.
- En `step_target(delta, damping_per_frame = 0.80, arena_config = null)`, usar `var effective_damping: float = _knockback_damping if _knockback_damping >= 0.0 else damping_per_frame`.

### 1.2 `CombatTargetMarker` y `GodotCombatArenaAdapter`
- En `game/src/adapters/stage_map/markers/combat_target_marker.gd`:
  - Añadir `@export_group("Knockback & Physics")`:
    - `@export_range(0.0, 3.0, 0.05) var knockback_multiplier: float = 1.0`
    - `@export_range(0.10, 0.98, 0.02) var knockback_damping: float = 0.80`
  - Incluir `"knockback_multiplier": knockback_multiplier` y `"knockback_damping": knockback_damping` en `to_dict()`.
- En `game/src/adapters/godot_combat_arena_adapter.gd`:
  - En `setup_targets_from_config()`, leer `knockback_multiplier` y `knockback_damping` del diccionario y asignarlos al `CombatTargetCore`.

### 1.3 `GodotPlayerController`, `TutorialLevel` y `Main`
- En `game/src/adapters/godot_player_controller.gd`:
  - Añadir `@export_group("Combat & Knockback Tuning")` con:
    - `attack_1_knockback_fx32: int = 1228`
    - `attack_2_knockback_fx32: int = 1433`
    - `attack_3_knockback_fx32: int = 2457`
    - `charge_attack_knockback_fx32: int = 2867`
    - `jump_attack_knockback_fx32: int = 1800`
    - `knockback_damping_per_frame: float = 0.80`
  - Añadir `get_combat_config() -> MeleeCombatConfig` y sincronizar los `@export` en `setup()`.
- En `game/levels/tutorial/tutorial_level.gd` y `game/src/scenes/main.gd`:
  - Pasar `player.get_combat_config()` (si `player != null`) al constructor `CombatResolverCore.new(...)`.

## 2. Estrategia de Pruebas
- Añadir pruebas unitarias en `game/tests/unit/test_melee_combat.gd` validando:
  - Escalamiento de velocidad de knockback según `knockback_multiplier` en `CombatTargetCore`.
  - Damping personalizado en `CombatTargetCore` y serialización desde `CombatTargetMarker`.
  - Propagación de los `@export` de knockback en `GodotPlayerController` hacia `MeleeCombatConfig`.
