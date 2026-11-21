# Plan de Implementación: Stage 2 Pure Cyclops 8x8 Arena

- **ID**: `82-stage-02-pure-cyclops-8x8-arena`
- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/82-stage-02-pure-cyclops-8x8-arena/spec.md)
- **Fecha**: 2026-11-16

## 1. Arquitectura Técnica y Diseño

### 1.1 Transformación de `game/levels/tutorial/stage_02_combat.tscn`
1. **Suelo y Espacio de Combate (8x8 metros)**:
   - Reemplazar el suelo legado de 13x11m por un bloque de 8.0 x 8.0 metros y 1.0m de espesor (`Block_Floor_Main`) con transform `(-4.0, -1.0, -4.0)`.
   - Vértices locales de Cyclops: `[0, 8]` en X y Z, `[0, 1]` en Y.
   - UVs proporcionales: `[-4.0, 4.0]` para mantener la densidad de textura idéntica a Stage 1.
   - Marcador `stage_floor_main` (`FloorAreaMarker`) actualizado a `size_xz = Vector2(8, 8)`.
2. **Marco de Puerta Norte en Cyclops Puro**:
   - Eliminar `Decor/NorthDoorFrame` y sus tres `MeshInstance3D` primitivos (`LeftPillar`, `RightPillar`, `TopBeam`).
   - Introducir en `Decor/CyclopsBlocks`:
     - `Block_Door_Pillar_Left` en `(-1.1, 0, -4.05)`
     - `Block_Door_Pillar_Right` en `(0.8, 0, -4.05)`
     - `Block_Door_Beam_Top` en `(-1.1, 2.4, -4.05)`
     - Geometrías basadas en los mismos `mesh_vector_data` reutilizables del pilar y dintel que en Stage 1.
3. **Puente Sur (`Block_South_Bridge`)**:
   - Ajustar posición del puente a `(-1.0, -1.4, 3.9)` para empatar perfectamente con el portal sur en Z = 3.9.
4. **Erradicación de Muros Perimetrales y Curbs**:
   - Eliminar los bloques `Block_Wall_West`, `Block_Wall_East`, `Block_Wall_North_Left`, `Block_Wall_North_Right`, `Block_Curb_South_Left`, `Block_Curb_South_Right`.
   - Eliminar los marcadores de pared `stage_west_wall`, `stage_east_wall`, `stage_north_left_wall`, `stage_north_right_wall`, `stage_south_left_curb`, `stage_south_right_curb`.
5. **Reubicación de Marcadores y Entidades**:
   - `NorthGate`: `(0, 0, -3.9)`, `gap_width = 1.6`, `trigger_margin = 0.35`.
   - `SouthGate`: `(0, 0, 3.9)`, `gap_width = 1.6`, `trigger_margin = 0.35`, side = "SOUTH".
   - `PlayerSpawn_Entry`: `(0, 0, 3.2)`
   - `PlayerSpawn_Return`: `(0, 0, -3.2)`
   - `dummy_immortal`: `(0, 0, 1.0)`
   - `goblin_left`: `(-2.0, 0, -1.0)`
   - `goblin_right`: `(2.0, 0, -1.0)`

### 1.2 Adaptación de Fakes y Builders
- `game/tests/fakes/stage_definition_builder.gd`:
  - Desacoplar el caso `idx == 1` del bloque por defecto de 13x11m.
  - Asignar a Stage 2 el suelo 8x8m, sin muros perimetrales, puertas en $\pm 3.9$, spawns en $\pm 3.2$ y posiciones centradas de los 3 objetivos de combate.

### 1.3 Estrategia de Pruebas Automatizadas
1. **Prueba unitaria de pureza Cyclops en Stage 2**:
   - Añadir en `game/tests/unit/test_cyclops_geometry_editor_friendly.gd` la función `test_tutorial_stage_02_contains_cyclops_blocks_8x8_and_no_native_meshes()`.
2. **Pruebas de Integración y Regresión**:
   - Actualizar `test_stage_map_reader.gd` si audita las cotas del suelo o puertas de Stage 2.
   - Actualizar `test_tutorial_stages.gd` para reflejar el nuevo spawn entry `(0, 0, 3.2)`.
   - Ejecutar la suite completa con `.\test.cmd`.

## 2. Archivos Modificados / Creados
- `game/levels/tutorial/stage_02_combat.tscn`: Reconstrucción completa a arena 8x8m Cyclops pura.
- `game/tests/fakes/stage_definition_builder.gd`: Actualización de preset para Stage 2.
- `game/tests/unit/test_cyclops_geometry_editor_friendly.gd`: Test de aserción para Stage 2.
- `game/tests/unit/test_tutorial_stages.gd`: Actualización de coordenadas esperadas de spawn.
