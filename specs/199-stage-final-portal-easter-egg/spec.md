# Especificación: Stage Final con Easter Egg de Portal y Conexión desde Stage 5

- **ID**: `199-stage-final-portal-easter-egg`
- **Estado**: Aprobado
- **Fecha**: 2026-12-09

## 1. Objetivo y Resumen
Conectar `stage_05.tscn` (mediante una nueva `NorthGate` en `Room_1` controlada por `CrystalPedestal`) con una nueva escena terminal `stage_final.tscn` en `poc_dungeon.tres`. `stage_final` contendrá una habitación sencilla con un bloque Cyclops de pedestal, una torta low-poly texturizada estilo *Portal* interactuable con nuestro sistema de diálogo (`"The cake is real!"`) y un `ReturnCrystalPortal` para regresar al Hub.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Puerta Norte en Stage 5)**: `stage_05.tscn` incorpora `NorthGate` en `Room_1` (`(0, 0, -4.9)`), `PlayerSpawn_Return` (`(0, 0, -3.6)`), y activa `challenge_type = "SOLVE_PUZZLES"` (`challenge_require_switch = false`, `challenge_require_pedestal = true`) para que la puerta Norte se abra al activar el `CrystalPedestal`.
- **RN-02 (Escena `stage_final.tscn` en `poc_dungeon.tres`)**: Se añade `res://levels/poc_dungeon/stages/stage_final.tscn` como sexto stage (`índice 5`) de `poc_dungeon.tres`, con:
  - Suelo `10×10` (`FloorAreaMarker` + `CyclopsBlock`), `SouthGate` (`(0, 0, 4.9)`), `PlayerSpawn_Entry` (`(0, 0, 3.6)`), `PerimeterWalls` vía `PerimeterWallCore` y `ReturnCrystalPortal` para volver al Hub.
  - Un bloque `CyclopsBlock` central como mesa/pedestal (`(0, 0, -1.0)`).
- **RN-03 (Torta Low-Poly Portal + Diálogo)**:
  - Encima del bloque central se ubica la torta low-poly con textura retro (`portal_cake_albedo.png`, `filter_nearest`, `vertex_lighting`) asociada a un `GodotNpcInteractable` (`npc_id = "portal_cake"`, `dialogue_lines = ["The cake is real!"]`).
  - `PocDungeonLevel` integra `DialogueCore` + `GodotDialogueFloatingUI` (registrado en `GodotLevelGameplayBootstrap.register_dialogue_ui`) y conecta automáticamente los `GodotNpcInteractable` de cada stage para mostrar el diálogo al interactuar (`E` / `(Y)`).

## 3. Escenarios y Criterios de Aceptación
- **Escenario 1**: `poc_dungeon.tres` carga 6 stages; Stage 5 tiene `NorthGate` y `SOLVE_PUZZLES` (`require_pedestal = true`), y Stage Final (`indice 5`) tiene `SouthGate`, `PerimeterWalls` y `ReturnCrystalPortal`.
- **Escenario 2**: Al interactuar con `portal_cake` en `stage_final` mediante `GodotDialogueFloatingUI`, el diálogo inicia con la línea `"The cake is real!"`.
