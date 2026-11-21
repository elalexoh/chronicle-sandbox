# Plan de Implementación: Tutorial Stages 3, 4 y 5 Cyclops 8x8 y Marcadores Editor-Friendly

- **ID**: `83-tutorial-stages-cyclops-8x8-and-editor-previews`
- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/83-tutorial-stages-cyclops-8x8-and-editor-previews/spec.md)
- **Fecha**: 2026-11-16

## 1. Arquitectura Técnica y Diseño

### 1.1 Marcadores Editor-Friendly (`StageMarkerBase` y Derivados)
- **Patrón `@tool` con Previews No Invasivos**:
  - `StageMarkerBase`:
    - En `Engine.is_editor_hint()`: Implementar `_refresh_editor_visual()` que instancie un nodo hijo `MeshInstance3D` con nombre `__EditorPreview`, `top_level = false`, capa visual asignada y material translúcido sin colisión.
    - Si no es editor (`not Engine.is_editor_hint()`): en `_ready()` invocar `_cleanup_editor_helpers()` inmediatamente.
    - Los helpers de editor deben tener `m.name == "__EditorPreview"` y excluirse de la serialización en disco cuando no sea necesario o ser reconocidos como helpers en los tests de auditoría de escena.
  - Implementación visual en derivados:
    - `CombatTargetMarker`: Malla representativa según `model_kind` (Cofre: BoxMesh dorado; Dummy: Cilindro gris/madera; Orc: Cilindro rojo con indicador frontal).
    - `CarryableMarker`: Barril (Cilindro marrón) y Llave de Cristal (Prisma cian luminoso).
    - `WeightSwitchMarker`: Placa de presión (BoxMesh amarillo 1.2x0.08x1.2).
    - `CrystalPedestalMarker`: Pedestal mágico (Cilindro azul zafiro 0.6x1.0x0.6).
    - `MagicAltarMarker`: Altar ritual (Cilindro púrpura 1.4x0.6x1.4).
    - `GateMarker`: Arco/barrera translúcida (BoxMesh turquesa 1.6x2.4x0.1).
    - `PlayerSpawnMarker`: Flecha / cilindro indicador de dirección de entrada/retorno.
    - `FloorAreaMarker`: Borde o plano translúcido representativo del área.

### 1.2 Reconstrucción de Escenas a Cyclops 8x8m Puro
1. **`stage_03_loot.tscn`**:
   - `Block_Floor_Main` 8x8m con transform `(-4, -1, -4)`.
   - `Block_South_Bridge` en `(-1, -1.4, 3.9)`.
   - Marco norte en Cyclops: `Block_Door_Pillar_Left`, `Block_Door_Pillar_Right`, `Block_Door_Beam_Top`.
   - Eliminados `NorthDoorFrame` nativo y todos los muros perimetrales `Block_Wall_*` / curbs.
   - `NorthGate` en `(0, 0, -3.9)`, `SouthGate` en `(0, 0, 3.9)`.
   - Spawns en $\pm 3.2$.
   - `treasure_chest_center` centrado en `(0, 0, 0.0)`.
2. **`stage_04_puzzles.tscn`**:
   - Misma arquitectura Cyclops 8x8m pura sin muros perimetrales.
   - `weight_switch_right` en `(2.0, 0, -1.0)`.
   - `crystal_pedestal_left` en `(-2.0, 0, -1.0)`.
   - `barrel_1` en `(2.0, 0, 1.2)`, `barrel_2` en `(3.0, 0, 1.2)`.
   - `crystal_key_orb` en `(-2.0, 0, 1.2)`.
3. **`stage_05_magic.tscn`**:
   - Misma arquitectura Cyclops 8x8m pura sin muros perimetrales.
   - `magic_altar` centrado en `(0, 0, 0.0)`.
   - Objetivos de magia `target_dummy_left` en `(-2.0, 0, -1.0)` y `target_dummy_right` en `(2.0, 0, -1.0)`.

### 1.3 Adaptación de Fakes y Pruebas Unitarias
- `StageDefinitionBuilder.tutorial_stage(idx)` para `idx = 2, 3, 4`:
  - Desacoplar las definiciones para usar suelo 8x8m, sin muros perimetrales, puertas en $\pm 3.9$ y spawns en $\pm 3.2$.
- `test_cyclops_geometry_editor_friendly.gd`:
  - Actualizar la verificación para que reconozca los previews de editor `__EditorPreview` y compruebe que no existen mallas nativas persistidas en `Decor`.
- Ejecución completa con `.\test.cmd`.

## 2. Archivos Modificados / Creados
- `game/src/adapters/stage_map/markers/stage_marker_base.gd`
- `game/src/adapters/stage_map/markers/combat_target_marker.gd`
- `game/src/adapters/stage_map/markers/carryable_marker.gd`
- `game/src/adapters/stage_map/markers/weight_switch_marker.gd`
- `game/src/adapters/stage_map/markers/crystal_pedestal_marker.gd`
- `game/src/adapters/stage_map/markers/magic_altar_marker.gd`
- `game/src/adapters/stage_map/markers/gate_marker.gd`
- `game/src/adapters/stage_map/markers/player_spawn_marker.gd`
- `game/levels/tutorial/stage_03_loot.tscn`
- `game/levels/tutorial/stage_04_puzzles.tscn`
- `game/levels/tutorial/stage_05_magic.tscn`
- `game/tests/fakes/stage_definition_builder.gd`
- `game/tests/unit/test_cyclops_geometry_editor_friendly.gd`
- `game/tests/integration/test_stage_map_reader.gd`
