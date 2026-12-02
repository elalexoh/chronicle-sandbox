# Plan Técnico: Corrección de Puertas/Criterios en Stages y Puerta Cyclops (Muro Bloqueado / Marco Abierto)

- **Spec Asociada**: `specs/147-cyclops-stage-gates-and-challenge-fix/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño de Solución

1. **Core (`TutorialStageDirectorCore`)**:
   - En `_setup_evaluators()`, inicializar `_completed_stages.append(ev.is_completed())` para que un Stage `TYPE_NONE` nazca abierto desde el frame 0 y cualquier Stage con reto activo nazca cerrado.
2. **Preview en Editor (`GateMarker`)**:
   - Eliminar `instantiate_preview_scene("res://assets/models/kenney_dungeon/gate.glb")`.
   - Construir un `Node3D` con dos pilares laterales (`LeftPillar`, `RightPillar`) y un dintel superior (`TopLintel`) con bloques/mallas estilo Cyclops usando `gap_width` y el color del marcador (`NORTH` vs `SOUTH`).
3. **Runtime (`GodotCombatArenaAdapter`)**:
   - Añadir `_tutorial_gate_controlled: bool = false`.
   - En `setup_targets_from_config(layout_config)`: resetear `_tutorial_gate_controlled = false` y `_north_gate_open_override = layout_config.is_north_gate_open()`.
   - En `set_tutorial_stage_state(_stage_idx, north_gate_open)`: activar `_tutorial_gate_controlled = true` y actualizar `_north_gate_open_override = north_gate_open`, sincronizando inmediatamente el bloqueador y la vista Cyclops.
   - En `_build_puzzle_views()`: eliminar la carga de `PATH_KENNEY_GATE_GLB` (`gate.glb`) y construir la puerta con Cyclops:
     - `OpenFrame`: 2 pilares + 1 dintel superior (siempre visible).
     - `ClosedWall`: muro central Cyclops (dentro de `bars_pivot` o nodo dedicado) visible cuando la puerta está cerrada y oculto cuando está abierta.
   - En `_sync_carryable_and_puzzle_views()`:
     - `var effective_gate_open: bool = _north_gate_open_override if _tutorial_gate_controlled else (_north_gate_open_override or gate_open)`
     - `ClosedWall.visible = not effective_gate_open` (sin `gate.glb`, dejando solo el `OpenFrame` visible cuando está abierta).
   - En `_sync_north_gate_blocker_body(north_gate_open)`: mantener `CollisionShape3D.disabled = north_gate_open` en `stage_north_gate_blocker` y ocultar/mostrar `ClosedWall` si existe.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/arena/tutorial_stage_director_core.gd` | Modificar | Inicializar `_completed_stages` desde `ev.is_completed()`. |
| `game/src/adapters/stage_map/markers/gate_marker.gd` | Modificar | Reemplazar `gate.glb` por marco abierto Cyclops en `_create_editor_preview_node()`. |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Eliminar `gate.glb`, construir `OpenFrame` + `ClosedWall` Cyclops y aislar `_tutorial_gate_controlled`. |
| `game/tests/unit/test_cyclops_stage_gates_and_challenges.gd` | Crear | Validar RN-01..RN-04 (Stage 4 parcial no abre puerta, `TYPE_NONE` abre en frame 0, ausencia de `gate.glb`, `ClosedWall` vs `OpenFrame`). |
| `docs/contexto_proyecto.md` | Modificar | Registrar la spec `147` en la Matriz Canónica e historial. |

## 3. Estrategia de Pruebas
- Ejecutar `.\test.cmd` completo y verificar que `test_cyclops_stage_gates_and_challenges.gd`, `test_tutorial_stages.gd`, `test_editor_first_scenes_audit.gd` y toda la suite (590+ tests) pasan en verde.
