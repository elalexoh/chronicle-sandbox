# Plan Técnico: Pincel de Splatting y Follaje sobre Cyclops Level Builder

- **Spec Asociada**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/124-cyclops-terrain-splat-brush/spec.md)
- **Fecha**: 2026-11-26

## 1. Arquitectura y Diseño de Solución

La solución extiende `terrain_splat_brush` manteniendo la arquitectura hexagonal del proyecto (**Core Puro `RefCounted`** en `game/src/core/terrain/` + **Adaptadores `@tool`** en `game/src/adapters/terrain/` + **Plugin de Editor** en `game/addons/terrain_splat_brush/`).

### Flujo de Datos Principal
1. **Entrada y Raycasting (`TerrainSplatBrushPlugin`)**:
   - `_forward_3d_gui_input` captura movimiento y clics izquierdos cuando el Modo Pincel está activo.
   - `_raycast_cyclops()` lanza un rayo físico y valida que `result["collider"].get_parent() is CyclopsBlock`. Si golpea otro collider (personajes, props), lo excluye y continúa o descarta el impacto.
   - El gizmo `_cursor_ring` orienta su eje `Y` a la `hit_normal` para adaptarse a rampas y caras inclinadas.
2. **Modo Textura (`TerrainSplatManager` + `TerrainBrushCore` + `cyclops_terrain_splat.gdshader`)**:
   - Los splatmaps se almacenan en una grilla de **chunks XZ** (`32x32 m`, `256x256 px` RGBA8 por chunk).
   - Al pintar, `TerrainBrushCore` calcula los píxeles afectados en cada chunk solapado por el radio de la brocha (permitiendo trazos continuos sin costuras entre chunks).
   - Los chunks activos se empaquetan en un `Texture2DArray` enviado al `ShaderMaterial` maestro, el cual muestrea el chunk correspondiente en `fragment()` y mezcla las 5 texturas configurables (Base + 4 canales RGBA) usando **World-Space Triplanar Mapping** con filtro `Nearest`.
   - `TerrainSplatManager` se suscribe a `CyclopsBlock.mesh_changed` para mantener el material maestro asignado de forma no destructiva tras extrusiones o ediciones.
3. **Modo Follaje (`TerrainFoliageManager` + `FoliageBrushCore` + `grass_foliage_nds.gdshader`)**:
   - Las instancias de pasto se agrupan en chunks espaciales XZ (`16x16 m`) mediante nodos `MultiMeshInstance3D` hijos de `TerrainFoliageManager` (desacoplados del `CyclopsBlock` para no perder instancias al editar geometría).
   - `FoliageBrushCore` genera candidatos deterministas dentro del radio, filtra por distancia mínima y pendiente (`normal.dot(Vector3.UP) >= min_up_dot`), y calcula el `Transform3D` alineado a la normal.
   - El botón **"Re-proyectar Follaje"** relanza raycasts verticales sobre los puntos guardados para ajustar `Y` y normal tras editar bloques Cyclops.
4. **Undo/Redo (`EditorUndoRedoManager`)**:
   - En Modo Textura, registra snapshots `Image` antes/después únicamente de los chunks modificados en el trazo.
   - En Modo Follaje, registra snapshots de los `Array[Transform3D]` por `(chunk_coord, preset_id)` modificados en el trazo.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/terrain/terrain_brush_config.gd` | Modificar | Añadir `PaintMode`, `FoliageMeshMode`, catálogo de presets de follaje y constantes de chunks. |
| `game/src/core/terrain/terrain_brush_core.gd` | Modificar | Añadir utilidades puras de grilla de chunks XZ (`world_to_chunk_coord`, `chunk_coord_to_bounds`, `get_overlapping_chunk_coords`). |
| `game/src/core/terrain/foliage_brush_core.gd` | Crear | Lógica pura `RefCounted`: generación de candidatos, filtro de pendiente, cálculo de `Transform3D` alineado a normal y borrado por radio. |
| `game/src/shaders/terrain/cyclops_terrain_splat.gdshader` | Crear | Shader maestro **World-Space Triplanar** con `Texture2DArray` de splat-chunks, 5 texturas `Nearest` NDS, bordes orgánicos y rango de altura `min_y..max_y`. |
| `game/src/shaders/terrain/grass_foliage_nds.gdshader` | Crear | Shader de follaje para `MultiMeshInstance3D` (soporta *Cross-Quad* y *Billboard*), viento global, `base_color`/`tip_color` y distance fade. |
| `game/src/adapters/terrain/foliage_chunk_data.gd` | Crear | Recurso `.tres` (`Resource`) para persistir instancias de follaje por chunk y preset. |
| `game/src/adapters/terrain/terrain_splat_manager.gd` | Crear | Adaptador `@tool`: gestiona chunks splatmap `.png`, `Texture2DArray`, parámetros del shader maestro y suscripción a `CyclopsBlock.mesh_changed`. |
| `game/src/adapters/terrain/terrain_foliage_manager.gd` | Crear | Adaptador `@tool`: gestiona `MultiMeshInstance3D` por chunks, pintado/borrado, persistencia `.tres` y re-proyección sobre `CyclopsBlock`. |
| `game/addons/terrain_splat_brush/terrain_splat_brush_dock.gd` | Modificar | UI con selector de modo (`Textura` / `Follaje`), capas/presets, modo borrador, densidad, alineación a normal y botón *Re-proyectar Follaje*. |
| `game/addons/terrain_splat_brush/terrain_splat_brush_plugin.gd` | Modificar | Raycasting filtrado a `CyclopsBlock`, gizmo orientado a normal, despacho dual Textura/Follaje y `EditorUndoRedoManager`. |
| `game/tests/unit/test_terrain_brush_core.gd` | Modificar | Añadir tests de chunks XZ y cálculo multi-chunk sin costuras. |
| `game/tests/unit/test_foliage_brush_core.gd` | Crear | Suite unitaria headless para `FoliageBrushCore` y `TerrainFoliageManager` (con doble de raycast). |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica con los nuevos módulos de `terrain/` y `shaders/terrain/`. |

---

## 3. Contratos, Modelos e Interfaces

### `TerrainBrushConfig` (`game/src/core/terrain/terrain_brush_config.gd`)
```gdscript
enum PaintMode { TEXTURE = 0, FOLIAGE = 1 }
enum FoliageMeshMode { CROSS_QUAD = 0, BILLBOARD = 1 }

const DEFAULT_SPLAT_CHUNK_SIZE: float = 32.0
const DEFAULT_FOLIAGE_CHUNK_SIZE: float = 16.0
const MAX_INSTANCES_PER_CHUNK: int = 4096
```

### `TerrainBrushCore` (extensiones de chunks)
- `static func world_to_chunk_coord(world_xz: Vector2, chunk_size: float) -> Vector2i`
- `static func chunk_coord_to_bounds(coord: Vector2i, chunk_size: float) -> Rect2`
- `static func get_overlapping_chunk_coords(world_xz: Vector2, radius_world: float, chunk_size: float) -> Array[Vector2i]`

### `FoliageBrushCore` (`game/src/core/terrain/foliage_brush_core.gd`)
- `static func is_slope_valid(normal: Vector3, min_up_dot: float) -> bool`
- `static func compute_instance_transform(pos: Vector3, normal: Vector3, align_strength: float, yaw_rad: float, scale_factor: float) -> Transform3D`
- `static func generate_candidate_offsets(center_xz: Vector2, radius: float, min_spacing: float, seed_val: int) -> Array[Vector2]`
- `static func filter_non_overlapping_points(candidates_xz: Array[Vector2], existing_positions: PackedVector3Array, min_spacing: float) -> Array[Vector2]`
- `static func filter_erase_indices(existing_transforms: Array[Transform3D], center: Vector3, radius: float) -> PackedInt32Array`

### Contrato de Raycast de Superficie (para testabilidad y re-proyección)
- `TerrainFoliageManager` expone `reproject_with_sampler(sampler: Callable) -> int`, donde `sampler.call(world_xz: Vector2, reference_y: float) -> Dictionary` (`{ "hit": bool, "position": Vector3, "normal": Vector3 }`). En el editor usa `PhysicsDirectSpaceState3D` filtrado a `CyclopsBlock`; en pruebas unitarias headless usa un `FakeSurfaceSampler`.

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `FakeSurfaceSampler` (Callable/clase interna en tests) que simula planos horizontales, rampas a 30° y muros verticales a 90° sin depender de `World3D` ni `CyclopsBlock` instanciado.
- **Casos de prueba unitarios (`.\test.cmd` headless)**:
  1. `test_chunk_coord_mapping_and_overlap`: verifica que un trazo en el borde entre dos chunks XZ retorna ambos `Vector2i` y pinta sin costuras.
  2. `test_foliage_slope_and_transform_alignment`: valida que normales verticales (`dot == 0.0`) sean rechazadas y normales de rampa orienten `Basis.y` según `align_strength`.
  3. `test_foliage_candidate_spacing_and_erase`: valida distancia mínima entre instancias generadas y borrado selectivo dentro del radio.
  4. `test_foliage_reprojection_with_fake_sampler`: valida que `reproject_with_sampler` actualiza `Y` y normal al cambiar la altura simulada de un bloque.
  5. `test_dock_and_managers_headless_instantiation`: verifica instanciación y limpieza sin fugas de memoria de `TerrainSplatManager`, `TerrainFoliageManager` y `TerrainSplatBrushDock`.
- **Verificación manual en Editor Godot**:
  - Abrir escena con múltiples `CyclopsBlock` (plano + rampa + puente), activar el plugin, pintar Arena/Piedra y Pasto Cross-Quad/Billboard, extruir un bloque con Cyclops y validar que la textura no se deforma y **"Re-proyectar Follaje"** reajusta el pasto.

---

## 5. Riesgos y Consideraciones Técnicas
- **Límite de capas en `Texture2DArray`**: Para mantener simplicidad y compatibilidad en Godot 4, `TerrainSplatManager` usará una grilla fija configurable (ej. `4x4` chunks alrededor de `grid_origin`, cubriendo `128x128 m` con `32 m` por chunk a `256 px` = ~4 MB VRAM), ampliable por inspector.
- **No modificar `addons/cyclops_level_builder`**: Todo enlace con `CyclopsBlock` se realiza vía inspección de tipo (`is CyclopsBlock`), propiedad `materials` y señal `mesh_changed`.
- **Renderizado de pasto en `MultiMeshInstance3D`**: Uso estricto de `ALPHA_SCISSOR_THRESHOLD` y `visibility_range_end` para mantener el rendimiento estable estilo NDS.
