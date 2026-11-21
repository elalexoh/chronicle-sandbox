# Plan Técnico: Herramienta de Pincel Splatmap para Diseño de Mapas (Estilo Tiny Glade)

- **Spec Asociada**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/103-terrain-splatmap-brush-tool/spec.md)
- **Fecha**: 2026-11-19

## 1. Arquitectura y Diseño de Solución

La solución separa estrictamente la **matemática pura de pintura/splatmap** (`Core`), el **adaptador de superficie en escena** (`@tool Node3D` que persiste la textura y sincroniza los *shader globals* tanto en editor como en *runtime*), los **shaders compartidos** (suelo + pasto acoplados) y el **plugin exclusivo de editor** (`EditorPlugin` que captura el ratón en el viewport 3D y registra `UndoRedo`).

```mermaid
flowchart LR
    EP["EditorPlugin: TerrainSplatBrushPlugin\n(addons/terrain_splat_brush/)"] -->|"Clic / Arrastre + UndoRedo"| TBC["TerrainBrushCore\n(game/src/core/terrain/)"]
    EP -->|"Actualiza ImageTexture"| TSS["GodotTerrainSplatSurface (@tool)\n(game/src/adapters/terrain/)"]
    TSS -->|"Guarda/Carga PNG + Sincroniza Shader Globals"| SG["RenderingServer Global Uniforms\n(terrain_splatmap, bounds, edge)"]
    SG -->|"Lee RGBA"| GS["ground_shader.gdshader\n(Suelo: Tierra/Piedra/Seco/Arena)"]
    SG -->|"Lee RGBA"| GB["grass_billboard.gdshader\n(Pasto: Escala/Oculta/Tiñe)"]
```

### Flujo de Datos
1. **En Diseño (Editor)**:
   - El diseñador coloca o selecciona un nodo `GodotTerrainSplatSurface` en la escena (por ejemplo en `forest_level.tscn` o futuras aldeas). Este nodo define los límites `world_bounds` (`Rect2` en `XZ`), la resolución del splatmap (ej. `256x256` o `512x512`), la ruta del archivo `.png` donde se guarda la máscara, y todos los parámetros visuales (`@export`) en el Inspector.
   - Al activar el pincel en la barra superior/dock del plugin (`addons/terrain_splat_brush/`), el plugin intercepta clics izquierdos en el viewport 3D (`_forward_3d_gui_input`), proyecta un rayo sobre el plano del suelo (o collider), muestra un **anillo cursor 3D** en el punto de impacto y delega el cálculo de píxeles modificados a `TerrainBrushCore`.
   - Al soltar el ratón (`mouse_up`), el plugin registra el snapshot antes/después del `Image` en `EditorUndoRedoManager` (`Ctrl+Z` / `Ctrl+Y`) y persiste la textura `.png` al guardar o al finalizar el trazo.
2. **En Runtime (Juego)**:
   - El `EditorPlugin` **no existe** en *runtime*.
   - `GodotTerrainSplatSurface._ready()` simplemente asigna la textura `.png` guardada y los parámetros `@export` a los `shader_globals` del proyecto (`terrain_splatmap`, `terrain_splat_bounds`, `terrain_splat_enabled`, etc.) para que `ground_shader.gdshader` y `grass_billboard.gdshader` rendericen el mapa exactamente igual que en el editor.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/terrain/terrain_brush_core.gd` | Crear | Lógica pura (`RefCounted`) de Splatmap: conversión mundo `XZ` ↔ píxel, falloff radial (dureza), aplicación de las 5 brochas (`GRASS`, `DIRT_ROAD`, `STONE_PATH`, `DRY_GRASS`, `SAND_SHORE`) sobre `PackedByteArray`/`Image`, comparación de cambios para UndoRedo. |
| `game/src/core/terrain/terrain_brush_config.gd` | Crear | Enum de brochas (`BrushType`), constantes de canales RGBA y parámetros por defecto de pincel y superficie. |
| `game/src/adapters/terrain/godot_terrain_splat_surface.gd` | Crear | Nodo `@tool Node3D` *Editor-First* con `@export` organizados (textura splatmap, `world_bounds`, resolución, colores de suelo, ruido orgánico, suavizado de borde, modo pixel/dither NDS). Sincroniza `RenderingServer.global_shader_parameter_set`. |
| `game/src/shaders/forest/terrain_splat_common.gdshaderinc` | Crear | Funciones GLSL compartidas: muestreo de `terrain_splatmap` por `world_pos.xz`, ruido orgánico con `wind_noise`, cuantización/dithering NDS opcional, cálculo de pesos de superficie y factor de supresión/altura de pasto. |
| `game/src/shaders/forest/ground_shader.gdshader` | Modificar | Incluir `terrain_splat_common.gdshaderinc` y mezclar `ground_color`, `dry_ground_color`, `dirt_road_color`, `stone_path_color` y `sand_shore_color` respetando el brillo de anillos mágicos existente. |
| `game/src/shaders/forest/grass_billboard.gdshader` | Modificar | Incluir `terrain_splat_common.gdshaderinc`: reducir altura y colapsar briznas en zonas de supresión (`R + G + A`) en `vertex()`, y teñir hacia `dry_grass_color` con `splat.b` en `fragment()`. |
| `game/addons/terrain_splat_brush/plugin.cfg` | Crear | Manifiesto del plugin de editor `Terrain Splat Brush`. |
| `game/addons/terrain_splat_brush/terrain_splat_brush_plugin.gd` | Crear | `EditorPlugin`: raycast en viewport 3D, cursor de anillo 3D, dibujo por clic/arrastre, gestión de `EditorUndoRedoManager` y guardado de `.png`. |
| `game/addons/terrain_splat_brush/terrain_splat_brush_dock.gd` | Crear | Panel/barra UI en el editor para elegir brocha (5 botones con color), Radio, Intensidad, Dureza, botón "Crear/Limpiar Splatmap" y toggle de modo pincel. |
| `game/project.godot` | Modificar | Registrar los `shader_globals` (`terrain_splat_*`) y habilitar `addons/terrain_splat_brush/plugin.cfg` en `[editor_plugins]`. |
| `game/tests/unit/test_terrain_brush_core.gd` | Crear | Suite de pruebas unitarias headless para `TerrainBrushCore` y `TerrainBrushConfig`. |
| `docs/contexto_proyecto.md` | Modificar | Registrar el nuevo subsistema en la Matriz Canónica (Sección 4.2). |

## 3. Contratos, Modelos e Interfaces

### 3.1 `TerrainBrushConfig` (`game/src/core/terrain/terrain_brush_config.gd`)
```gdscript
class_name TerrainBrushConfig
extends RefCounted

enum BrushType {
	GRASS = 0,       # Base: limpia R, G, B, A -> 0.0 (restaura suelo y pasto verde)
	DIRT_ROAD = 1,   # Canal R: Camino de tierra (suprime pasto)
	STONE_PATH = 2,  # Canal G: Empedrado / piedra (suprime pasto)
	DRY_GRASS = 3,   # Canal B: Pasto seco / otoñal (tiñe pasto sin suprimirlo)
	SAND_SHORE = 4,  # Canal A: Arena / orilla (suprime pasto)
}
```

### 3.2 `TerrainBrushCore` (`game/src/core/terrain/terrain_brush_core.gd`)
- `world_to_pixel(world_xz: Vector2, bounds: Rect2, tex_size: Vector2i) -> Vector2`
- `compute_falloff(dist_norm: float, hardness: float) -> float`
- `paint_dab_on_image(image: Image, world_xz: Vector2, bounds: Rect2, brush_type: int, radius_world: float, strength: float, hardness: float) -> bool`:
  - Recorre únicamente el bounding box de píxeles afectados (con *clamp* a `[0, width-1] x [0, height-1]`).
  - Para `BrushType.GRASS`: interpola `r, g, b, a` hacia `0.0` según `weight`.
  - Para canales `R/G/B/A`: incrementa el canal objetivo hacia `1.0` y reduce proporcionalmente los otros canales conflictivos para mantener pesos limpios y transiciones predecibles.
  - Retorna `true` si al menos un píxel cambió (evita entradas vacías en `UndoRedo`).
- `paint_stroke_segment(image: Image, from_xz: Vector2, to_xz: Vector2, bounds: Rect2, brush_type: int, radius_world: float, strength: float, hardness: float) -> bool`:
  - Interpola dabs espaciados cada `radius_world * 0.25` para trazos continuos sin huecos al mover rápido el ratón.

### 3.3 `GodotTerrainSplatSurface` (`game/src/adapters/terrain/godot_terrain_splat_surface.gd`)
- `@tool extends Node3D`
- `@export_group("Splatmap")`:
  - `splatmap_texture: Texture2D` (o `ImageTexture` cargada desde `splatmap_save_path`)
  - `splatmap_save_path: String = "res://assets/textures/maps/default_splatmap.png"`
  - `splatmap_resolution: int = 256`
  - `world_bounds: Rect2 = Rect2(-60.0, -60.0, 120.0, 120.0)`
  - `splat_enabled: bool = true`
- `@export_group("Acabado de Bordes (Tiny Glade / NDS)")`:
  - `edge_noise_scale: float = 0.08`
  - `edge_noise_strength: float = 0.22`
  - `edge_softness: float = 0.18`
  - `nds_quantize_steps: float = 0.0` (0 = orgánico suave estilo *Tiny Glade*; >= 2 = escalonado/pixelado estilo NDS)
- `@export_group("Colores de Superficie")`:
  - `dirt_road_color: Color`
  - `stone_path_color: Color`
  - `sand_shore_color: Color`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Aislamiento sin Mocks complejos**: `TerrainBrushCore` opera directamente sobre `Image` en memoria (`Image.create_empty(w, h, false, Image.FORMAT_RGBA8)`), clase nativa disponible en Godot headless sin necesidad de `SceneTree` ni `EditorPlugin`.
- **Casos de prueba unitarios (`game/tests/unit/test_terrain_brush_core.gd`)**:
  1. Conversión `world_to_pixel` en centro, esquinas y fuera de `world_bounds`.
  2. Pintado de `DIRT_ROAD` (`R`), `STONE_PATH` (`G`), `DRY_GRASS` (`B`) y `SAND_SHORE` (`A`) incrementa el canal correcto y reduce canales opuestos.
  3. Pintado de `GRASS` sobre un camino previamente pintado reduce `R/G/B/A` hacia `0.0`.
  4. `paint_stroke_segment` cubre puntos intermedios sin huecos.
  5. `paint_dab_on_image` fuera de `world_bounds` no falla y retorna `false` (sin ensuciar `UndoRedo`).
  6. Prueba de carga/instanciación segura de `GodotTerrainSplatSurface` en headless (verificando que no crashea sin viewport 3D).
- **Verificación manual en Editor**:
  - Activar plugin, pintar camino/piedra/pasto seco/arena/pasto verde sobre `forest_level.tscn` (o escena de prueba), verificar que el pasto se achica y desaparece en caminos, que `Ctrl+Z` revierte el trazo, y que al dar `Play` el resultado persiste sin UI de editor.

## 5. Riesgos y Consideraciones Técnicas
- **Coherencia con `dry_grass_patches_core.gd`**: El proyecto ya tiene parches explícitos de pasto seco (`u_dry_patches`). Combinando `max(compute_dryness(...), splat.b)`, ambos sistemas conviven sin romper niveles existentes.
- **Guardado de `.png` en Editor**: Al modificar un `Image` en memoria y guardarlo como `.png`, se debe llamar a `EditorInterface.get_resource_filesystem().scan()` o actualizar la `ImageTexture` en memoria para que el viewport refleje los cambios al instante sin esperar reimportación de disco en cada frame del trazo.
- **Compatibilidad de cámara en Viewport 3D**: El plugin solo debe consumir `MOUSE_BUTTON_LEFT` cuando el modo pincel esté activo y no haya teclas modificadoras de cámara (`Alt`, botón derecho/medio).
