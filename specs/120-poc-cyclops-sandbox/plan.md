# Plan Técnico: Spec 120 (`poc_sandbox`)

## 1. Estructura de Archivos
- `game/levels/poc_sandbox/poc_sandbox.gd`: Controlador `@tool` (`class_name PocSandbox extends Node3D`).
- `game/levels/poc_sandbox/poc_sandbox.tscn`: Escena 3D con `WorldEnvironment`, `DirectionalLight3D`, `Camera3D`, `CyclopsGeometry` (bloques 2x2), `StageMapRoot` con marcadores de Zona 2 y Zona 3, `PlayerCharacter` (`player_character.tscn`), `HouseA` (`house_a.glb`), `WyvernBoss` (`GodotWyvernBoss`), y `DebugHud`.
- `game/src/scenes/boot_selector.gd`: Añadir constante `PATH_POC_SANDBOX`, botón `_btn_poc_sandbox` y getter `get_poc_sandbox_button()` al final de `_nav_buttons` para preservar índices `0..5`.
- `game/tests/unit/test_poc_sandbox.gd`: Suite unitaria headless (`class_name TestPocSandbox extends GutTestLite`).
- `docs/contexto_proyecto.md`: Añadir fila en la Matriz Canónica.

## 2. Diseño de Integración
- **Cyclops Geometry**: 4 bloques `CyclopsBlock` de `20m x 1m x 20m` cada uno (`Block_NW`, `Block_NE`, `Block_SW`, `Block_SE`) formando un área continua de `40m x 40m` (`[-20, 20]` en X y Z), más `RuntimeFloorCollision` (`StaticBody3D` con `BoxShape3D(40, 1, 40)`).
- **StageMapRoot & Arena**:
  - `StageMapRoot` contiene `FloorAreaMarker` (`40x40`), `PlayerSpawnMarker`, y los marcadores de Zona 2 (`WeightSwitchMarker`, `CrystalPedestalMarker`, `CarryableMarker`s) y Zona 3 (`CombatTargetMarker`s, `MagicAltarMarker`).
  - `GodotStageMapReader` o lectura directa de `StageMapRoot` construye `StageDefinition` -> `ArenaLayoutConfig` -> `GodotCombatArenaAdapter.setup_targets_from_config(_layout_config)` y `register_carryables_into(_lift_carry_core)`.
- **Boss & Portal (Zona 4)**:
  - `GodotWyvernBoss` en `(10, 0, 10)` registrado en `_combat_arena_adapter.register_external_target(boss.get_combat_target(), boss)`.
  - `ReturnCrystalPortal` en `(0, 0, 16)` conectado a `_return_to_hub`.
- **NPCs (Zona 1)**:
  - Instanciados cerca de `house_a.glb` en `(-10, 0, -10)` con `DialogueCore` y `GodotDialogueFloatingUI`.
- **Universal Orchestrators**:
  - `GodotPartyOrchestrator` (`spawn_ally_in_scene = true`), `GodotFollowCameraAdapter`, `GodotFFPauseMenuAdapter`, `GodotClassicConfigMenuAdapter`, `GodotMagicSystemOrchestrator`.

## 3. Estrategia de Verificación
- Ejecutar `.\test.cmd` tras completar la implementación para verificar `test_poc_sandbox.gd`, `test_boot_selector.gd` y cero regresiones.
