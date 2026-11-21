# Plan Técnico: Corrección de Comportamiento de Puerta y Reto en Stage 1

- **Spec Asociada**: `specs/80-stage-01-challenge-and-gate-fix/spec.md`
- **Fecha**: 2026-11-16

## 1. Arquitectura y Diseño de Solución

1. **Aislamiento de Puzzle en `GodotCombatArenaAdapter`**:
   - En `game/src/adapters/godot_combat_arena_adapter.gd`:
     Actualmente la línea 939 instancia:
     `_puzzle_core = DungeonPuzzleCore.new(sw_pos, ped_pos, gate_pos)`
     Debe pasar explícitamente:
     ```gdscript
     var has_sw: bool = (layout_config != null and layout_config.has_weight_switch())
     var has_ped: bool = (layout_config != null and layout_config.has_crystal_pedestal())
     _puzzle_core = DungeonPuzzleCore.new(sw_pos, ped_pos, gate_pos, null, has_sw, has_ped)
     ```
     Con esto, si el mapa no define baldosa de peso (`has_weight_switch == false`), `_has_switch` es `false` y el jugador no activará ningún interruptor fantasma en `(0, 0, 0)`.

2. **Sincronización en Tiempo Real en `TutorialLevel`**:
   - En `game/levels/tutorial/tutorial_level.gd`:
     En el bucle `_step_tutorial_stage_progression()`, después de llamar a `_tutorial_director.evaluate_stage_progress()`:
     Detectar si `_tutorial_director.is_north_gate_open()` está activo y sincronizarlo con:
     ```gdscript
     var gate_is_open: bool = _tutorial_director.is_north_gate_open()
     if _layout_config.is_north_gate_open() != gate_is_open:
         _layout_config.set_north_gate_open(gate_is_open)
         _combat_arena_adapter.set_tutorial_stage_state(_tutorial_director.get_current_stage(), gate_is_open)
     ```
     Esto garantiza que en el instante en que el reto se cumple, la reja visual baja (`bars_pivot.position.y = -1.95`), el colisionador bloqueador se apaga y el popup/label `"¡PUERTA NORTE ABIERTA! ▲"` se activa sin requerir un reinicio de nivel.

3. **Reto de Stage 1 (`stage_01_movement.tscn` y `StageChallengeEvaluatorCore`)**:
   - En `stage_01_movement.tscn`:
     - Retirar `north_door_beacon` (que tenía `require_jump = false` y permitía bypass del salto).
     - Configurar `jump_advance_zone` para abarcar toda el área caminable de la arena (`size_xz = Vector2(4.0, 4.0)`).
   - En `StageChallengeEvaluatorCore`:
     - Cuando el reto es `TYPE_REACH_ZONE`, si alguna zona requiere salto (`require_jump == true`), al registrar el salto (`_has_jumped == true`), si el jugador está dentro de la zona de suelo, el reto queda completado permanentemente (`_is_completed = true`).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Pasar `has_weight_switch` y `has_crystal_pedestal` a `DungeonPuzzleCore`. |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Sincronizar reactivamente el estado de `is_north_gate_open()` en `_step_tutorial_stage_progression`. |
| `game/levels/tutorial/stage_01_movement.tscn` | Modificar | Ajustar zona de salto a 4x4m y remover beacon sin salto. |
| `game/tests/unit/test_tutorial_stages.gd` | Modificar | Añadir pruebas unitarias verificando que pisar (0,0) sin switch no abre la puerta y que saltar la abre permanentemente. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar registro de la spec 80. |

## 3. Contratos, Modelos e Interfaces
- `DungeonPuzzleCore._init(switch_position, pedestal_position, gate_position, config, has_switch_element, has_pedestal_element)`
- `TutorialStageDirectorCore.is_north_gate_open() -> bool`
- `GodotCombatArenaAdapter.set_tutorial_stage_state(stage_idx: int, north_gate_open: bool)`
- `ArenaLayoutConfig.set_north_gate_open(open_state: bool)`

## 4. Estrategia de Pruebas y Mocks
- **Unit Tests en `test_tutorial_stages.gd`**:
  - `test_stage_01_no_phantom_switch_at_origin`: Simular jugador en `(0, 0, 0)` sin saltar; verificar que el puzzle no abre la puerta.
  - `test_stage_01_jump_permanently_unlocks_gate`: Simular salto; verificar que la puerta se abre permanentemente y no se cierra al volver al suelo ni al moverse.
- **Ejecución Clean CLI**: `.\test.cmd`

## 5. Riesgos y Consideraciones Técnicas
- Ninguno: la corrección utiliza las APIs existentes de `DungeonPuzzleCore`, `GodotCombatArenaAdapter` y `ArenaLayoutConfig`.
