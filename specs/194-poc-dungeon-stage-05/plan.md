# Plan Técnico: Stage 5 Básico de Mazmorra PoC (`16×10` con Combate)

- **Spec Asociada**: `specs/194-poc-dungeon-stage-05/spec.md`
- **Fecha**: 2026-12-08

## 1. Arquitectura y Diseño de Solución
1. **`game/levels/poc_dungeon/stages/stage_05.tscn`**:
   - Basada en el formato de `stage_01.tscn`..`stage_04.tscn` (`StageMapRoot`).
   - `stage_floor_main` (`FloorAreaMarker`): `size_xz = Vector2(16, 10)`.
   - `SouthGate` (`GateMarker`, `side = "SOUTH"`, `(0, 0, 4.9)`), `PlayerSpawn_Entry` (`(0, 0, 3.6)`).
   - `Decor/CyclopsBlocks/Block_Floor_Main` (`CyclopsBlock` `16×1×10` en `(-8, -1, -5)`) y `Decor/CyclopsBlocks/Block_Cube_1u` (`CyclopsBlock` `1×1×1` en `(0, 0, -1)`).
   - `Decor/HubReturnPortal` (`return_crystal_portal.tscn` con `portal_style = 1`).
2. **`game/levels/poc_dungeon/poc_dungeon.tres`**:
   - Añadir `stage_05.tscn` al array `stages`.
3. **Pruebas (`game/tests/unit/test_poc_dungeon_stages.gd`)**:
   - Actualizar conteo de 4 a 5 stages y verificar dimensiones `16×10`, `has_south_gate == true`, `has_north_gate == false` y transición a Stage 5.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/levels/poc_dungeon/stages/stage_05.tscn` | Crear | Escena editable Cyclops `16×10` con cubo `1×1×1`, `SouthGate` y portal de salida. |
| `game/levels/poc_dungeon/poc_dungeon.tres` | Modificar | Registrar `stage_05.tscn` en la secuencia. |
| `game/tests/unit/test_poc_dungeon_stages.gd` | Modificar | Validar 5 stages y Stage 5 `16×10`. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar referencia `stage_01..05.tscn` en `poc_dungeon` dentro de la Matriz Canónica. |
