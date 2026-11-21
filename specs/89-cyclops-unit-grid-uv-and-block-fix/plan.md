# Plan Técnico: Corrección de UVs Triplanares 1:1 y Bloques en Unidades Enteras de Cyclops (Stages 1 a 5)

- **Spec Asociada**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/89-cyclops-unit-grid-uv-and-block-fix/spec.md)
- **Fecha**: 2026-11-16

## 1. Arquitectura y Diseño de Solución
1. **Fórmula Canónica de `uv0` para Caja `(sx, sy, sz)` en Cyclops**:
   Con vértices `v0(0,sy,0), v1(0,sy,sz), v2(0,0,sz), v3(0,0,0), v4(sx,sy,0), v5(sx,sy,sz), v6(sx,0,sz), v7(sx,0,0)` y `face_vertex_indices = [0,1,2,3, 7,6,5,4, 1,0,4,5, 2,1,5,6, 3,2,6,7, 0,3,7,4]`:
   ```text
   Face 0 (-X): (0, -sy), (-sz, -sy), (-sz, 0), (0, 0)
   Face 1 (+X): (0, 0), (-sz, 0), (-sz, -sy), (0, -sy)
   Face 2 (+Y): (0, -sz), (0, 0), (-sx, 0), (-sx, -sz)
   Face 3 (+Z): (0, 0), (0, -sy), (-sx, -sy), (-sx, 0)
   Face 4 (-Y): (0, 0), (0, -sz), (-sx, -sz), (-sx, 0)
   Face 5 (-Z): (0, -sy), (0, 0), (-sx, 0), (-sx, -sy)
   ```
2. **Estandarización a Unidades Enteras (`1u`)**:
   - **Puente Sur (`Block_South_Bridge`)**: `2 × 1 × 2 u` en `(-1, -1, 2)` (Stage 1) y `(-1, -1, 4)` (Stages 2–5).
   - **Marco de Puerta Norte**:
     - `Block_Door_Pillar_Left`: `1 × 3 × 1 u` en `(-2, 0, -3)` (Stage 1) y `(-2, 0, -5)` (Stages 2–5).
     - `Block_Door_Pillar_Right`: `1 × 3 × 1 u` en `(1, 0, -3)` (Stage 1) y `(1, 0, -5)` (Stages 2–5).
     - `Block_Door_Beam_Top`: `4 × 1 × 1 u` en `(-2, 3, -3)` (Stage 1) y `(-2, 3, -5)` (Stages 2–5).
   - **Casa de 2 Pisos y Escalones en Stage 1**:
     - `Block_Floor_Main`: `4 × 1 × 4 u` en `(-2, -1, -2)`.
     - `Block_Floor_East_Patio`: `14 × 1 × 8 u` en `(2, -1, -4)`.
     - `Block_Crate_1u`: `2 × 1 × 2 u` en `(3, 0, 0)`.
     - `Block_Awning_2u`: `2 × 2 × 2 u` en `(5, 0, 0)`.
     - `Block_Balcony_3u`: `2 × 3 × 3 u` en `(7, 0, -1)`.
     - `Block_House_Wall_Front_Left`: `1 × 3 × 2 u` en `(9, 0, 1)`.
     - `Block_House_Wall_Front_Right`: `1 × 3 × 2 u` en `(9, 0, -3)`.
     - `Block_House_Door_Lintel_2u`: `1 × 1 × 2 u` en `(9, 2, -1)`.
     - `Block_House_Wall_North_1F`: `5 × 3 × 1 u` en `(10, 0, -3)`.
     - `Block_House_Wall_South_1F`: `5 × 3 × 1 u` en `(10, 0, 2)`.
     - `Block_House_Wall_Back_1F`: `1 × 3 × 4 u` en `(14, 0, -2)`.
     - `Block_House_Floor_2F`: `5 × 1 × 6 u` en `(10, 2, -3)` (grosor entero `1u`, superficie superior en `Y = 3`).
     - `Block_House_Wall_2F_Back`: `2 × 3 × 6 u` en `(13, 3, -3)` (`Y = 3..6`).
     - `Block_Step_To_Roof_4u`: `2 × 1 × 2 u` en `(11, 3, -3)` (`Y = 3..4`).
     - `Block_Step_To_Roof_5u`: `2 × 2 × 2 u` en `(11, 3, -1)` (`Y = 3..5`).
     - `Block_House_Roof_Base_7u`: `2 × 1 × 6 u` en `(13, 6, -3)` (`Y = 6..7`).
     - `Block_House_Roof_Ridge_8u`: `1 × 1 × 6 u` en `(14, 7, -3)` (`Y = 7..8`).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/levels/tutorial/stage_01_movement.tscn` | Modificar | Aplicar UVs 1:1 por tamaño de bloque y coordenadas 100% enteras. |
| `game/levels/tutorial/stage_02_combat.tscn` | Modificar | Aplicar UVs 1:1 en suelo `8×1×8`, puente `2×1×2` y marco Norte en unidades enteras. |
| `game/levels/tutorial/stage_03_loot.tscn` | Modificar | Aplicar UVs 1:1 en suelo `8×1×8`, puente `2×1×2` y marco Norte en unidades enteras. |
| `game/levels/tutorial/stage_04_puzzles.tscn` | Modificar | Aplicar UVs 1:1 en suelo `8×1×8`, puente `2×1×2` y marco Norte en unidades enteras. |
| `game/levels/tutorial/stage_05_magic.tscn` | Modificar | Aplicar UVs 1:1 en suelo `8×1×8`, puente `2×1×2` y marco Norte en unidades enteras. |
| `game/tests/unit/test_cyclops_geometry_editor_friendly.gd` | Modificar | Añadir test que audita que todos los `CyclopsBlock` de los 5 stages tengan coordenadas enteras y densidad UV 1:1 exacta sin estiramiento. |
