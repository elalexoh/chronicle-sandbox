# Especificación: Stage 5 Básico de Mazmorra PoC (`16×10` con Combate)

- **ID**: `194-poc-dungeon-stage-05`
- **Estado**: Completado
- **Fecha**: 2026-12-08

## 1. Objetivo y Resumen
Añadir una quinta sala (`stage_05.tscn`) a la secuencia `poc_dungeon.tres` de `PocDungeonLevel`, con dimensiones `16×10`, combate habilitado, suelo real `CyclopsBlock`, un cubo `CyclopsBlock` de `1×1×1` editable en escena y conexión `SouthGate` de regreso al Stage 4.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Dimensiones `16×10` y Geometría Cyclops Real)**:
  - `stage_floor_main` (`FloorAreaMarker`) con `size_xz = Vector2(16, 10)` y `Block_Floor_Main` (`CyclopsBlock`) cubriendo de `-8..8` en X, `-5..5` en Z y `-1..0` en Y.
  - Incluye un cubo `CyclopsBlock` (`Block_Cube_Ref`, `1×1×1` sobre el suelo en `y = 0..1`) para que el diseñador lo mueva, duplique o amplíe en el editor 3D.
- **RN-02 (Conexión de Secuencia)**:
  - Registrado como 5º stage en `game/levels/poc_dungeon/poc_dungeon.tres`.
  - Tiene `SouthGate` en `(0, 0, 4.9)` (regreso al Stage 4) y `PlayerSpawn_Entry` en `(0, 0, 3.6)`.
  - Es sala terminal (`has_north_gate == false`) e incluye `ReturnCrystalPortal` (`Decor/HubReturnPortal`) en estilo baldosa/cristal para regresar al Hub si el jugador lo desea.
- **RN-03 (Combate Habilitado)**:
  - El jugador mantiene `combat_enabled = true` y postura de combate en Stage 5.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Carga y Geometría en Editor y Runtime
- **Dado** `poc_dungeon.tres` con 5 stages
- **Cuando** `GodotStageMapReader` lee `poc_dungeon.tres`
- **Entonces** devuelve 5 `StageDefinition` válidos, y `defs[4]` tiene `floor_size == Vector2(16, 10)`, `has_south_gate == true` y `has_north_gate == false`.

### Escenario 2: Transición desde Stage 4 y Regreso
- **Dado** el jugador en `PocDungeonLevel` cruzando `NorthGate` de Stage 4
- **Cuando** entra a Stage 5
- **Entonces** aparece en `PlayerSpawn_Entry` sobre el suelo `16×10`, con el cubo de referencia y combate habilitado, pudiendo regresar por `SouthGate`.

## 4. Casos Borde y Manejo de Errores
- Los muros perimetrales de `PocDungeonLevel` se adaptan automáticamente al `16×10` de `def.floors[0].size` dejando el hueco de `SouthGate`.

## 5. Fuera de Alcance (Out of Scope)
- Enemigos específicos o puzzles complejos en Stage 5 (el usuario añadirá el resto manualmente en el editor).
