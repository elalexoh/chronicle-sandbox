# Plan Técnico: Zona de Referencia de Escalas Cyclops y Casa de 2 Pisos en Stage 1

- **Spec Asociada**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/88-stage-01-scale-and-house-reference-blocks/spec.md)
- **Fecha**: 2026-11-16

## 1. Arquitectura y Diseño de Solución
Se construirán los sub-recursos `MeshVectorData` de Cyclops en `game/levels/tutorial/stage_01_movement.tscn` bajo `Decor/CyclopsBlocks`:
- **Suelo del Patio Este (`Block_Floor_East_Patio`)**: `13 × 1 × 8 u` en `(-2 + 4 = 2, -1, -4)` cubriendo `X = [2, 15], Y = [-1, 0], Z = [-4, 4]`.
- **Escalones de Calle (`1u -> 2u -> 3u`)**:
  - `Block_Crate_1u`: `2 × 1 × 2 u` en `(3, 0, 0)` (tope en `Y = 1.0`).
  - `Block_Awning_2u`: `2 × 2 × 2 u` en `(5, 0, 0)` (tope en `Y = 2.0`).
  - `Block_Balcony_3u`: `2 × 3 × 3 u` en `(7, 0, -1)` (tope en `Y = 3.0`).
- **Casa de 2 Pisos (`6 × 6 u` en `X = [9, 15], Z = [-3, 3]`)**:
  - **1er Piso (`Y = 0..3`, 3 unidades)**:
    - `Block_House_Wall_Front_Left`: `1 × 3 × 2 u` en `(9, 0, 1)`.
    - `Block_House_Wall_Front_Right`: `1 × 3 × 2 u` en `(9, 0, -3)`.
    - `Block_House_Door_Lintel_2u`: `1 × 1 × 2 u` en `(9, 2, -1)` (deja vano de puerta de `2u ancho × 2u alto` en `Y = 0..2, Z = -1..1`).
    - `Block_House_Wall_North_1F`: `5 × 3 × 1 u` en `(10, 0, -3)`.
    - `Block_House_Wall_South_1F`: `5 × 3 × 1 u` en `(10, 0, 2)`.
    - `Block_House_Wall_Back_1F`: `1 × 3 × 4 u` en `(14, 0, -2)`.
  - **Forjado y 2do Piso (`Y = 3..6`, +3 unidades = 6u)**:
    - `Block_House_Floor_2F`: `6 × 0.5 × 6 u` en `(9, 2.5, -3)` (deja techo interior de `2.5u` en planta baja y terraza superior exacta en `Y = 3.0`).
    - `Block_House_Wall_2F_Back`: `2 × 3 × 6 u` en `(13, 3, -3)` (tope en `Y = 6.0`).
    - `Block_Step_To_Roof_4u`: `2 × 1 × 2 u` en `(11, 3, -3)` (tope en `Y = 4.0`).
    - `Block_Step_To_Roof_5u`: `2 × 2 × 2 u` en `(11, 3, -1)` (tope en `Y = 5.0`).
  - **Tejado (`Y = 6..8`, +2 unidades = 8u total)**:
    - `Block_House_Roof_Base_7u`: `2 × 1 × 6 u` en `(13, 6, -3)` (tope en `Y = 7.0`).
    - `Block_House_Roof_Ridge_8u`: `1 × 1 × 6 u` en `(14, 7, -3)` (tope en `Y = 8.0`).
- **Marcador `stage_floor_main`**:
  - `position = Vector3(6.5, 0, 0)` y `size_xz = Vector2(17, 8)` (cubre `X = [-2, 15], Z = [-4, 4]`).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| [stage_01_movement.tscn](file:///e:/www/Deeply/clone-ffcc/game/levels/tutorial/stage_01_movement.tscn) | Modificar | Añadir los bloques Cyclops de la zona de referencia de escalas y ampliar `stage_floor_main`. |
| [test_cyclops_geometry_editor_friendly.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_cyclops_geometry_editor_friendly.gd) | Modificar | Verificar la existencia de los nuevos bloques de escala (`1u`, `2u`, `3u`, puerta `2u`, casa `1F`/`2F`/`Roof 8u`) y la ausencia de muro invisible en el Este. |

## 3. Estrategia de Pruebas
- Ejecutar `.\test.cmd` validando `test_cyclops_geometry_editor_friendly.gd` y `test_stage_map_reader.gd`.
