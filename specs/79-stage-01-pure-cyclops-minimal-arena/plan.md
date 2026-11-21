# Plan Técnico: Stage 1 Pure Cyclops Minimal Arena

- **Spec Asociada**: `specs/79-stage-01-pure-cyclops-minimal-arena/spec.md`
- **Fecha**: 2026-11-16

## 1. Arquitectura y Diseño de Solución
El objetivo técnico es erradicar cualquier malla nativa de Godot (`BoxMesh`, `MeshInstance3D`) del Stage 1 y suprimir la instanciación de mallas de ayuda (`__EditorGizmoHelper`) en los marcadores.

1. **Adaptador de Marcadores (`StageMarkerBase`)**:
   - Modificar `StageMarkerBase` en `game/src/adapters/stage_map/markers/stage_marker_base.gd` para que no cree ni instancie ningún `MeshInstance3D` ni `BoxMesh` en el editor.
   - Los marcadores conservan sus propiedades puras de datos (`size_xz`, `thickness`, `size`, `position`, `rotation`) y transformaciones 3D para ser consumidos por `GodotStageMapReader` sin contaminar el viewport con cubos de Godot.

2. **Escena Stage 1 (`stage_01_movement.tscn`)**:
   - Eliminar el nodo `NorthDoorFrame` y sus 3 nodos hijos `LeftPillar`, `RightPillar`, `TopBeam` que usaban `BoxMesh`.
   - Modelar el marco de la puerta norte usando exclusivamente bloques `CyclopsBlock` dentro de `Decor/CyclopsBlocks`:
     - `Block_Door_Pillar_Left`
     - `Block_Door_Pillar_Right`
     - `Block_Door_Beam_Top`
   - Retirar los muros y bordillos perimetrales para cumplir con la solicitud de arena 100% minimalista de 4x4m abierta.
   - Conservar el piso principal `Block_Floor_Main` (4x4m Cyclops) y el acceso sur `Block_South_Bridge`.
   - Conservar los nodos de lógica de navegación y gameplay (`PlayerSpawn_Entry`, `PlayerSpawn_Return`, `NorthGate`, `SouthGate`, `jump_advance_zone`, `north_door_beacon`).

3. **Verificación y Pruebas Unitarias**:
   - Extender las pruebas unitarias para certificar programáticamente que en `stage_01_movement.tscn` no existe ningún `MeshInstance3D` con `BoxMesh` y que toda la geometría decorativa/estructural es `CyclopsBlock`.
   - Garantizar que la suite completa (`.\test.cmd`) permanezca en verde (360+ tests).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/stage_map/markers/stage_marker_base.gd` | Modificar | Suprimir creación de `MeshInstance3D` (`__EditorGizmoHelper`) en el editor. |
| `game/levels/tutorial/stage_01_movement.tscn` | Modificar | Retirar mallas nativas `BoxMesh` y muros perimetrales; agregar marco de puerta norte en `CyclopsBlock`. |
| `game/tests/unit/test_cyclops_geometry_editor_friendly.gd` | Modificar | Validar que Stage 1 no posee mallas primitivas de Godot y solo usa Cyclops. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar el estado de la especificación 79 en el roadmap. |

## 3. Contratos, Modelos e Interfaces
- `StageMarkerBase`:
  - `_refresh_editor_visual()`: no instancia `_editor_helper = MeshInstance3D.new()`. Si existiese una instancia previa, la libera.
- `CyclopsBlocks`:
  - Contenedor raíz bajo `Decor` que agrupa todos los bloques `CyclopsBlock`:
    - `Block_Floor_Main` (Suelo 4x4m)
    - `Block_South_Bridge` (Puente sur al portal)
    - `Block_Door_Pillar_Left` (Pilar izquierdo Cyclops)
    - `Block_Door_Pillar_Right` (Pilar derecho Cyclops)
    - `Block_Door_Beam_Top` (Dintel superior Cyclops)

## 4. Estrategia de Pruebas y Mocks
- **Pruebas Automatizadas**:
  - `test_cyclops_geometry_editor_friendly.gd`: Carga `stage_01_movement.tscn` y asegura que `find_children("*", "MeshInstance3D")` no contenga mallas con primitivas de Godot (`BoxMesh`), y que `CyclopsBlocks` contenga los bloques esperados.
  - `test_tutorial_stages.gd`: Asegura que el reto de salto y apertura de puerta en Stage 1 siga resolviéndose correctamente.
  - `test_all_tutorial_stages_cyclops.gd`: Asegura que toda la secuencia de stages tutoriales mantenga integridad.
- **Ejecución Clean CLI**:
  - `.\test.cmd`

## 5. Riesgos y Consideraciones Técnicas
- Si algún test histórico dependía de la existencia de `LeftPillar` o `stage_west_wall` en el árbol de Stage 1, debe adaptarse para verificar la estructura minimalista limpia.
