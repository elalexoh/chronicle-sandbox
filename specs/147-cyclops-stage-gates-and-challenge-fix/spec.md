# Especificación: Corrección de Puertas/Criterios en Stages y Puerta Cyclops (Muro Bloqueado / Marco Abierto)

- **ID**: `147-cyclops-stage-gates-and-challenge-fix`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Corregir la desincronización e inversión parcial entre los criterios de reto de cada Stage y la apertura visual/física de la Puerta Norte, y eliminar el modelo `gate.glb` tanto de la vista previa en editor (`GateMarker`) como de la representación en runtime (`GodotCombatArenaAdapter`), reemplazándolo por geometría **Cyclops**:
- **Puerta cerrada/bloqueada**: **Muro sólido Cyclops** (con colisión activa).
- **Puerta abierta**: **Marco abierto Cyclops** (dos pilares laterales y dintel superior, sin muro central y con colisión desactivada).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Estado Inicial Determinista en `TutorialStageDirectorCore`)**:
  - Al inicializar los evaluadores (`_setup_evaluators()`), `_completed_stages[i]` debe inicializarse con el estado real de `StageChallengeEvaluatorCore.is_completed()` (`true` si `TYPE_NONE`, `false` si tiene reto activo).
  - Ningún Stage con reto activo (`REACH_ZONE`, `DEFEAT_ENEMIES`, `OPEN_CHEST_AND_LOOT`, `SOLVE_PUZZLES`, `CAST_ON_ALTAR`) puede iniciar con la puerta Norte abierta.
- **RN-02 (Aislamiento de Autoridad de Puerta en `GodotCombatArenaAdapter`)**:
  - Cuando el nivel opera bajo `TutorialStageDirectorCore` (`set_tutorial_stage_state()`), la puerta Norte debe obedecer **exclusivamente** a `_north_gate_open_override` (el estado del reto del Stage), sin mezclarse con `DungeonPuzzleCore.is_gate_open()` mediante `OR` (evitando que en Stage 4 activar solo 1 de los 2 requisitos abra visualmente la puerta mientras el reto sigue incompleto).
  - Al reconstruir targets/arena en `setup_targets_from_config()`, `_north_gate_open_override` debe sincronizarse con `layout_config.is_north_gate_open()`.
- **RN-03 (Eliminación de `gate.glb` y Geometría Cyclops en Puerta)**:
  - **En Editor (`GateMarker`)**: eliminar `instantiate_preview_scene("res://assets/models/kenney_dungeon/gate.glb")` y construir un **marco abierto Cyclops** (2 pilares + dintel superior con dimensiones basadas en `gap_width`) visible en la vista previa `@tool`.
  - **En Runtime (`GodotCombatArenaAdapter`)**: eliminar el uso de `PATH_KENNEY_GATE_GLB` (`gate.glb`) en `_build_puzzle_views()` y construir la puerta con bloques Cyclops:
    - `OpenFrame` (2 pilares laterales + dintel superior, siempre visible).
    - `ClosedWall` (muro central sólido Cyclops + `StaticBody3D`/`CollisionShape3D` bloqueador, visible y sólido cuando la puerta está cerrada; oculto y con colisión desactivada cuando está abierta).
- **RN-04 (Auditoría de Stages 1..5)**:
  - Verificar que `stage_01_movement.tscn`..`stage_05_magic.tscn` mantienen `NorthGate` (`z < 0`, `side = "NORTH"`) y `SouthGate` (`z > 0`, `side = "SOUTH"`) correctamente orientados y con retos consistentes.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Stage con reto activo inicia con Muro Cyclops cerrado
- **Dado** un Stage con reto activo (ej. Stage 4 `SOLVE_PUZZLES` que requiere interruptor y pedestal),
- **Cuando** el jugador inicia el Stage o activa únicamente el interruptor sin colocar la llave en el pedestal,
- **Entonces** `is_north_gate_open()` es `false`, el `ClosedWall` Cyclops permanece visible y sólido bloqueando el paso, y la puerta NO se abre hasta completar ambos requisitos.

### Escenario 2: Al completar el reto, el Muro Cyclops desaparece dejando el Marco Abierto Cyclops
- **Dado** que el jugador completa el reto del Stage actual,
- **Cuando** `set_tutorial_stage_state(..., true)` y `_sync_carryable_and_puzzle_views()` se ejecutan,
- **Entonces** `ClosedWall` se oculta, la colisión del bloqueador se desactiva y queda únicamente el `OpenFrame` Cyclops permitiendo cruzar al siguiente Stage.

### Escenario 3: Stage con `TYPE_NONE` inicia abierto desde el frame 0
- **Dado** un Stage configurado con `StageChallengeConfig.TYPE_NONE`,
- **Cuando** `TutorialStageDirectorCore` se inicializa,
- **Entonces** `is_stage_completed()` e `is_north_gate_open()` devuelven `true` de inmediato.

## 4. Casos Borde y Manejo de Errores
- **Cambio de Stage**: Al pasar de un Stage completado a un Stage siguiente sin completar, `_north_gate_open_override` debe volver a `false` y el `ClosedWall` debe reaparecer y reactivar su colisión inmediatamente.

## 5. Fuera de Alcance (Out of Scope)
- Rediseño del layout de habitaciones en `stage_01..05.tscn`.
