# Spec 120: Dedicated Cyclops Test Sandbox (`poc_sandbox`)

## 1. Objetivo
Crear un nivel sandbox unificado (`game/levels/poc_sandbox/poc_sandbox.tscn` y `poc_sandbox.gd`) construido exclusivamente con geometría **Cyclops Level Builder** y modelos 3D existentes (cero modelos Blender nuevos) para probar de forma integrada todas las mecánicas del PoC en un solo lugar, manteniendo paridad 1:1 con la arquitectura agnóstica a la escena.

## 2. Requerimientos Funcionales
1. **Arquitectura Universal y Agnóstica a la Escena**:
   - Usar el prefab universal `res://src/scenes/player/player_character.tscn` (`GodotPlayerController`).
   - Integrar `GodotPartyOrchestrator` con `spawn_ally_in_scene = true` (Durazno + El Cruzado).
   - Integrar `GodotFollowCameraAdapter` (cámara isométrica NDS), `GodotFFPauseMenuAdapter`, `GodotClassicConfigMenuAdapter` y `GodotMagicSystemOrchestrator`.
   - Soporte `@tool` y `@export` en `poc_sandbox.gd` para edición y previsualización en el editor de Godot, protegiendo la simulación con `if not Engine.is_editor_hint():`.
2. **Geometría Cyclops y `StageMapRoot` en 4 Zonas de Prueba**:
   - Suelo modular en cuadrícula 2x2 de bloques `CyclopsBlock` (`Block_NW`, `Block_NE`, `Block_SW`, `Block_SE`, cubriendo 40m x 40m) + `StaticBody3D` de colisión runtime.
   - **Zona 1 (Aldea / NPCs — NW)**:
     - Edificio existente `res://assets/models/buildings/house_a/house_a.glb`.
     - 3 NPCs `GodotNpcInteractable` conectados a `DialogueCore` y `GodotDialogueFloatingUI`:
       - `NpcQuestGiver` (Dador de Misión con elecciones y `accept_quest`).
       - `NpcShopkeeper` (Mercader con elección `open_shop`).
       - `NpcBlacksmith` (Herrero con elección `open_forge`).
   - **Zona 2 (Puzzles & Carryables — NE)**:
     - `WeightSwitchMarker` (interruptor de peso).
     - `CrystalPedestalMarker` (pedestal de llave de cristal).
     - `CarryableMarker` (barril y llave de cristal).
     - Punto designado `PushBoxSpot` (`Marker3D`) para cajas empujables.
   - **Zona 3 (Combate & Bestiario — SW)**:
     - `CombatTargetMarker`s (enemigos y cofre `CHEST` para drops físicos).
     - `MagicAltarMarker` para recarga de Magicite y pruebas de Spell Stacking.
   - **Zona 4 (Arena de Jefe — SE)**:
     - `GodotWyvernBoss` registrado en `GodotCombatArenaAdapter` mediante `register_external_target`.
     - `ReturnCrystalPortal` para regresar al HUB Central.
3. **Selector de Arranque (`boot_selector`)**:
   - Registrar `poc_sandbox` en `boot_selector.gd` sin romper los índices de foco ni las pruebas existentes de `test_boot_selector.gd`.
4. **Pruebas Unitarias**:
   - Crear `game/tests/unit/test_poc_sandbox.gd` validando instanciación, jugador universal, party dual, cámaras/menús/magia, bloques Cyclops, las 4 zonas y sus marcadores/entidades, y ejecución segura de `_physics_process` / `_unhandled_input`.

## 3. Criterios de Aceptación
- `poc_sandbox.tscn` carga e instancia sin errores en modo headless y editor.
- Las 4 zonas están presentes con todos sus nodos y marcadores requeridos.
- `.\test.cmd` ejecuta toda la suite incluyendo `test_poc_sandbox.gd` y `test_boot_selector.gd` en verde.
