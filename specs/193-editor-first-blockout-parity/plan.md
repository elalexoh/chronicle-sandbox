# Plan Técnico: Paridad 1:1 de Maqueta Editor-First en Elementos Interactivos

- **Spec Asociada**: `specs/193-editor-first-blockout-parity/spec.md`
- **Fecha**: 2026-12-08

## 1. Arquitectura y Diseño de Solución
1. **`StageMarkerBase` (`game/src/adapters/stage_map/markers/stage_marker_base.gd`)**:
   - Llamar `_refresh_editor_visual()` también en `_enter_tree()` cuando `Engine.is_editor_hint()` es `true` para que al abrir o recargar escenas en el editor se genere `__EditorPreview` de inmediato.
2. **Helper compartido de bloque sólido + Label3D**:
   - Añadir en `StageMarkerBase` un helper `build_blockout_preview_node(size: Vector3, color: Color, label_text: String, show_label: bool, emission_color: Color = Color.BLACK) -> Node3D` que construya un `Node3D` con `MeshInstance3D` (`BoxMesh`, `SHADING_MODE_PER_VERTEX`, `position.y = size.y * 0.5`) y `Label3D` (`position.y = size.y + 0.35`).
   - Esto evita duplicar lógica entre `CarryableMarker`, `WeightSwitchMarker` y `CrystalPedestalMarker`.
3. **Actualización de los 3 marcadores**:
   - `CarryableMarker`: Eliminar `barrel.glb` / `kaykit_key.glb` y usar `build_blockout_preview_node(...)` con `BARREL` (`0.7x0.75x0.7`, ámbar) o `CRYSTAL_KEY` (`0.45x0.7x0.45`, cian + emisión).
   - `WeightSwitchMarker`: Eliminar `trap.glb` y usar `build_blockout_preview_node(Vector3(1.35, 0.14, 1.35), Color(0.75, 0.52, 0.22, 1.0), "Placa de Peso", show_label)`.
   - `CrystalPedestalMarker`: Eliminar `column.glb` y usar `build_blockout_preview_node(Vector3(0.95, 0.65, 0.95), Color(0.32, 0.48, 0.68, 1.0), "Pedestal Cristal", show_label)`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/stage_map/markers/stage_marker_base.gd` | Modificar | `_enter_tree()` en editor y helper `build_blockout_preview_node`. |
| `game/src/adapters/stage_map/markers/carryable_marker.gd` | Modificar | Preview de maqueta sólida 1:1 para `BARREL` y `CRYSTAL_KEY` sin Kenney `.glb`. |
| `game/src/adapters/stage_map/markers/weight_switch_marker.gd` | Modificar | Preview de maqueta sólida 1:1 para `WeightSwitchMarker` sin `trap.glb`. |
| `game/src/adapters/stage_map/markers/crystal_pedestal_marker.gd` | Modificar | Preview de maqueta sólida 1:1 para `CrystalPedestalMarker` sin `column.glb`. |
| `game/tests/unit/test_editor_first_scenes_audit.gd` | Modificar | Test de paridad de maqueta sólida (color, `BoxMesh`, altura al suelo) en `CarryableMarker`, `WeightSwitchMarker` y `CrystalPedestalMarker`. |

## 3. Estrategia de Pruebas y Mocks (Obligatorio)
- Verificar en `test_editor_first_scenes_audit.gd` que `build_blockout_preview_node` y los tres marcadores generan `BoxMesh` con `SHADING_MODE_PER_VERTEX`, `position.y == size.y * 0.5` y sus colores distintos.
- Ejecutar `.\test.cmd` completo.
