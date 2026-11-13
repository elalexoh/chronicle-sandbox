# Plan Técnico: Sistema de Magia con `[Y]` (*Target Ring*), Fijación con `[L]` (*Ring Lock*) y Combinación de Hechizos (*Spell Stacking*) (`08-magic-target-ring-and-stacking`)

- **Spec Asociada**: `specs/08-magic-target-ring-and-stacking/spec.md`
- **Fecha**: 2026-11-07

## 1. Arquitectura y Diseño de Solución
Siguiendo `action-rpg-combat-and-physics`, `godot-headless-and-gdscript` y `nds-retro-3d-and-shaders`, toda la lógica de selección de *Magicite*, movimiento cuantizado del *Target Ring*, fijación de anillos con `[L]`, tabla de fusión (*Spell Stacking*) y daño en área se implementa en `game/src/core/magic/` usando clases `RefCounted` puras a `60 Hz` / `FX32`.

### 1.1 Módulos de Dominio Puro (`game/src/core/magic/`)
1. **`MagicSpellConfig` (`RefCounted`)**:
   - Define constantes de elementos/ítems de *Magicite*, nombres de hechizos simples y compuestos (`SPELL_FIRE`, `SPELL_FIRA`, `SPELL_FIRAGA`, `SPELL_BLIZZARD`, `SPELL_BLIZZARA`, `SPELL_BLIZZAGA`, `SPELL_THUNDER`, `SPELL_THUNDARA`, `SPELL_THUNDAGA`, `SPELL_CURE`, `SPELL_CURA`, `SPELL_CURAGA`, `SPELL_CLEAR`, `SPELL_GRAVITY`, `SPELL_HOLY`).
   - Parámetros `FX32` a `60 Hz`:
     - `ring_spawn_forward_offset = 1.60` m, `max_ring_distance = 5.50` m, `ring_move_speed_fx32 = 410` (`~6.0 m/s`), `stack_snap_radius = 1.35` m, `max_locked_rings = 2`.
     - Tabla pura `resolve_stacked_spell(item_ids: Array[String]) -> Dictionary` que retorna `{ "spell_id", "display_name", "element", "damage", "heal_amount", "radius", "knockback_fx32", "hitstop_frames", "is_heavy" }`.

2. **`MagicFeedbackPort` (`RefCounted`)**:
   - Contrato hacia la capa visual 3D:
     - `on_magicite_selected(item_id: String, display_name: String, remaining_count: int) -> void`
     - `on_ring_locked(item_id: String, position: Vector3, locked_index: int) -> void`
     - `on_spell_cast(spell_data: Dictionary, position: Vector3, stacked_count: int) -> void`

3. **`MagicCasterCore` (`RefCounted`)**:
   - Gestiona el ciclo completo de `[R]`, `[Y]` y `[L]`:
     - Mantiene la lista ordenada de tipos de *Magicite* ciclables con `[R]` (`is_button_r_just_pressed()`).
     - Al mantener `[Y]` (`is_button_y_held()`) en suelo y sin bloqueo de ataque/carga:
       - Si no hay anillo activo y `InventoryCore.get_magicite_count(selected_id) > 0`, activa `_is_channeling = true` y posiciona `_active_ring_pos` a `1.6m` frente al Clavat.
       - En cada tick de `60 Hz`, lee `get_dpad_vector()`, lo cuantiza a 8 direcciones (`PlayerLocomotionConfig.quantize_to_8_directions`) y desplaza `_active_ring_pos`, aplicando clamp radial a `max_ring_distance` desde `player_pos` y `arena_config.resolve_wall_collisions`.
       - Si presiona `[L]` (`is_button_l_just_pressed()`) y `_locked_rings.size() < max_locked_rings`:
         - Consume `1` esfera del elemento activo en `InventoryCore` (`consume_magicite(selected_id, 1)`), guarda `{ "item_id": selected_id, "position": _active_ring_pos }` en `_locked_rings`, y emite `on_ring_locked`.
         - Si ya no quedan esferas del elemento actual, intenta seleccionar automáticamente el siguiente elemento disponible o cierra el anillo activo dejando los fijados listos para disparar al soltar `[Y]`.
     - Al soltar `[Y]` mientras `_is_channeling == true`:
       - Reúne los anillos participantes (los `_locked_rings` cercanos `<= stack_snap_radius` más el anillo activo si `InventoryCore.consume_magicite(selected_id, 1)` es exitoso), resuelve el hechizo en `MagicSpellConfig.resolve_stacked_spell`, aplica daño en área sobre `CombatTargetCore` (emitiendo números de daño flotantes en `CombatFeedbackPort`), actualiza el **Altar/Cristal Elemental** de la Plaza Central y emite `on_spell_cast`.

### 1.2 Extensiones a Contratos Existentes
1. **`PlayerInputPort`, `GodotPlayerInputAdapter` y `FakePlayerInput`**:
   - Añadir `is_button_l_just_pressed() -> bool` (`Q` / `Tab` / `LB`) e `is_button_r_just_pressed() -> bool` (`E` / `RB`).
2. **`InventoryCore`**:
   - Añadir `consume_magicite(item_id: String, amount: int = 1) -> bool` y `ensure_minimum_magicite_for_testing(min_per_type: int = 2) -> void`.
3. **`GodotCombatArenaAdapter` y `main.gd`**:
   - Renderizar en tiempo real el **`ActiveTargetRing`** (anillo luminoso con color elemental y etiqueta del hechizo resultante, ej. `[FIRE -> FIRA (2x)]`), los **`LockedRings`** anclados en el suelo, el destello/pilar mágico al lanzar un hechizo y el **Altar/Cristal Elemental** en el centro de la Plaza Central `(0.0, 0.0, 0.0)` que recarga *Magicite* al acercarse y reacciona al hechizo lanzado.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/magic/magic_spell_config.gd` | Crear | Parámetros `FX32` del *Target Ring* y tabla de fusión *Spell Stacking* (`Fire`, `Fira`, `Firaga`, `Gravity`, `Holy`, etc.). |
| `game/src/core/magic/magic_feedback_port.gd` | Crear | Puerto abstracto para eventos de selección de *Magicite*, *Ring Lock* y explosión de hechizos. |
| `game/src/core/magic/magic_caster_core.gd` | Crear | Motor puro de canalización `[Y]`, movimiento del anillo en 8 direcciones, fijación `[L]`, cambio `[R]` e impacto AoE. |
| `game/src/core/ports/player_input_port.gd` | Modificar | Añadir `is_button_l_just_pressed()` e `is_button_r_just_pressed()`. |
| `game/src/core/loot/inventory_core.gd` | Modificar | Añadir `consume_magicite()` y recarga inicial/en altar para pruebas. |
| `game/src/adapters/godot_player_input_adapter.gd` | Modificar | Detectar flanco de subida (`just_pressed`) de `[L]` (`Q`/`Tab`) y `[R]` (`E`). |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Renderizar *Target Ring* activo, anillos fijados, explosión mágica 3D y Altar Elemental en la Plaza Central. |
| `game/src/scenes/main.gd` | Modificar | Conectar `MagicCasterCore` en el loop de `60 Hz` y mostrar la *Magicite* equipada / combinación en el HUD. |
| `game/tests/fakes/fake_player_input.gd` | Modificar | Añadir `button_l_just_pressed` y `button_r_just_pressed`. |
| `game/tests/fakes/fake_magic_feedback.gd` | Crear | Doble de prueba (`FakeMagicFeedback`) para tests unitarios headless. |
| `game/tests/unit/test_magic_target_ring.gd` | Crear | Suite de pruebas unitarias para `RN-01` a `RN-05` y casos borde. |
| `game/tests/run_tests.gd` | Modificar | Registrar `res://tests/unit/test_magic_target_ring.gd`. |

## 3. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `FakeMagicFeedback` (`extends MagicFeedbackPort`).
- **Casos de prueba unitarios (`game/tests/unit/test_magic_target_ring.gd`)**:
  1. `test_holding_button_y_spawns_target_ring_moves_in_8_directions_and_casts_fire_on_release`
  2. `test_locking_ring_with_button_l_and_stacking_second_fire_casts_fira_with_double_damage`
  3. `test_cross_element_stacking_fire_and_blizzard_casts_gravity_and_fire_plus_cure_casts_holy`
  4. `test_button_r_cycles_selected_magicite_and_blocks_channeling_when_out_of_spheres`
  5. `test_target_ring_clamps_to_max_distance_and_activates_elemental_altar_crystal`
  6. `test_combat_arena_adapter_renders_target_ring_and_spell_burst_safely_in_headless`
