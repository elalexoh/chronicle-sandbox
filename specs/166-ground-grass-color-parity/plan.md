# Plan 166: Paridad Exacta de Color y Variaciones entre Suelo y Pasto

## 1. Arquitectura y Diseño Técnico
Se mantiene la arquitectura Clean Core (`RefCounted` en `game/src/core/terrain/` + adaptadores `@tool` en `game/src/adapters/terrain/`):

### 1.1 Lógica Core Pura (`game/src/core/terrain/terrain_color_parity_core.gd`)
Crear una clase `RefCounted` pura (`TerrainColorParityCore`) que encapsule:
- La fórmula matemática de paridad entre pasto y suelo (cálculo de `noise` cuantizado `ceil(((r + 2.5) / 3.5) * 5.0) / 5.0`, mezcla `base_color * noise` -> `voronoi` -> `dry_grass_color * noise`, y cálculo de `dryness` con `dry_edge_softness` y `dry_influence_strength`) para poder verificarla en pruebas headless sin GPU.
- Construcción del diccionario de parámetros sincronizados desde los datos de follaje/preset hacia `TerrainSplatManager`.

### 1.2 Shader del Suelo (`game/src/shaders/terrain/cyclops_terrain_splat.gdshader`)
- Agregar `global uniform sampler2D wind_noise : filter_linear_mipmap;` (ya declarado globalmente en el proyecto y usado por `grass_foliage_nds.gdshader`).
- Agregar uniforms de paridad para pasto seco y muestreo de ruido del follaje:
  - `uniform vec2 foliage_noise_origin_xz = vec2(0.0, 0.0);` (para replicar exactamente `v_node_pos_world.xz` del `MultiMeshInstance3D` de follaje).
  - `uniform float dry_influence_strength : hint_range(0.0, 1.0, 0.05) = 1.0;`
  - `uniform float dry_edge_softness : hint_range(0.05, 1.0, 0.05) = 0.45;`
- En `fragment()`:
  - Calcular `noise` idéntico al de `grass_foliage_nds.gdshader`:
    ```glsl
    float grass_noise = texture(wind_noise, foliage_noise_origin_xz * 0.04).r;
    grass_noise = (grass_noise + 2.5) / 3.5;
    grass_noise = ceil(grass_noise * 5.0) / 5.0;
    ```
  - Multiplicar `c_base` por `grass_noise` antes de aplicar la mezcla Voronoi (igual que `grass_foliage_nds.gdshader`: `mix(base_color * noise, v_tint, voronoi_strength)`).
  - En `sample_chunk_splat`, calcular `dry_blend` (canal B) con la misma curva de `grass_foliage_nds.gdshader` cuando `nds_pixel_steps < 2.0`:
    `smoothstep(0.04, clamp(0.15 + dry_edge_softness * 0.85, 0.15, 1.0), raw_b)`
    y en `fragment()` multiplicar `c_3` por `grass_noise` y modular la mezcla con `clamp(splat.b * dry_influence_strength, 0.0, 1.0)`.

### 1.3 Adaptadores `@tool` (`TerrainFoliageManager` y `TerrainSplatManager`)
- **`TerrainFoliageManager`** (`game/src/adapters/terrain/terrain_foliage_manager.gd`):
  - Exponer `@export var active_ground_sync_preset: String = "green_grass"` (con setter que resincroniza) para elegir qué preset provee el `base_color` de referencia al suelo.
  - Al cambiar cualquier propiedad de `Variación Voronoi` o `Influencia de Pasto Seco` (`_sync_voronoi_to_materials()`), notificar al grupo `TerrainSplatManager.GROUP_NAME` llamando `sync_from_foliage_manager(self)`.
  - Proveer un método `get_ground_parity_params() -> Dictionary` con `base_color`, `voronoi_*`, `dry_grass_color`, `dry_influence_strength`, `dry_edge_softness`, y `foliage_noise_origin_xz` (`Vector2(global_position.x, global_position.z)`).
- **`TerrainSplatManager`** (`game/src/adapters/terrain/terrain_splat_manager.gd`):
  - Agregar `@export_group("Paridad con Pasto")` con:
    - `@export var sync_colors_from_foliage: bool = true` (setter que re-sincroniza y aplica al material).
    - `@export var sync_from_foliage_now: bool = false` (botón en Inspector para forzar sincronización manual).
  - Implementar `sync_from_foliage_manager(foliage_mgr: Node) -> void`: cuando `sync_colors_from_foliage` es `true`, copia `base_tint`, `layer_3_tint`, `voronoi_*`, `dry_influence_strength`, `dry_edge_softness` y `foliage_noise_origin_xz` sin bucle infinito de señales, y actualiza `master_material`.
  - En `_ready()`, buscar el grupo `TerrainFoliageManager.GROUP_NAME` y sincronizar si `sync_colors_from_foliage` está activo.

## 2. Estrategia de Pruebas
- `game/tests/unit/test_ground_grass_color_parity.gd`:
  - Validar `TerrainColorParityCore`: paridad exacta de `ALBEDO` simulado (base, Voronoi y pasto seco) frente a la fórmula de `grass_foliage_nds.gdshader`.
  - Validar `TerrainSplatManager` + `TerrainFoliageManager` en árbol headless:
    - `sync_colors_from_foliage = true` sincroniza `base_tint`, `layer_3_tint`, `voronoi_*`, `dry_influence_strength`, `dry_edge_softness` y `foliage_noise_origin_xz` desde `TerrainFoliageManager` hacia `master_material`.
    - Modificar un color o parámetro Voronoi en `TerrainFoliageManager` propaga automáticamente al `ShaderMaterial` de `TerrainSplatManager`.
    - `sync_colors_from_foliage = false` preserva el override manual en `TerrainSplatManager`.
    - Verificar que `cyclops_terrain_splat.gdshader` contiene `wind_noise`, `foliage_noise_origin_xz`, `dry_influence_strength`, `dry_edge_softness` y la fórmula cuantizada `ceil`.
