# Plan Técnico: Parches de Color de Pasto Seco en el Bosque

- **Spec Asociada**: `specs/101-dry-grass-patches/spec.md`
- **Fecha**: 2026-11-19

## 1. Arquitectura y Diseño de Solución

La solución sigue la arquitectura hexagonal del proyecto (**Core Puro `RefCounted`** + **Adaptadores `@tool` Editor-First** + **Shader Include Compartido**):

1. **Cálculo Unificado en GPU (`dry_grass_common.gdshaderinc`)**:
   - Para garantizar paridad exacta entre el suelo y las briznas de pasto sin duplicar lógica GLSL, se extrae la función `compute_dryness(vec2 world_xz)` a un archivo `.gdshaderinc` incluido por `ground_shader.gdshader` y `grass_billboard.gdshader`.
   - El suelo evalúa `world_pos.xz` y el pasto evalúa `v_world_pos.xz` (ambos en espacio mundial), garantizando alineación 1:1.
   - **Capa Procedural**: Ruido 2D hash-based (2 octavas) en `world_xz` con escala, umbral, suavidad e intensidad configurables.
   - **Capa Explícita**: Hasta `16` zonas circulares (`u_dry_patches[16]` con `vec4(x, z, radius, intensity)` y `u_dry_patch_softness[16]`), combinadas mediante `max(noise_dryness, patch_dryness)`.
   - **Cuantización Retro NDS**: Si `u_dry_quantize_steps >= 2.0`, el factor resultante se escalona discretamente antes de mezclar colores.

2. **Núcleo Puro (`DryGrassPatchesCore` en `src/core/forest/`)**:
   - Clase `RefCounted` sin dependencias de `SceneTree` que valida, normaliza y empaqueta la lista de parches explícitos (`Array[Dictionary]` -> `PackedVector4Array` + `PackedFloat32Array` con límite seguro `MAX_PATCHES = 16`), además de exponer evaluación determinista de zonas y cuantización para pruebas unitarias en modo headless.
   - `ForestColorimetryCore` se amplía con `dry_ground_color` y `dry_grass_color` en los 4 presets (`noon`, `afternoon`, `golden_hour`, `sunset`).

3. **Marcadores Editor-First (`GodotDryGrassPatchMarker` en `src/adapters/props/`)**:
   - Nodo `@tool` (`Node3D`) colocable libremente en `forest_level.tscn` con `@export` para `radius`, `intensity`, `edge_softness` y `show_editor_gizmo`.
   - Genera un aro/disco translúcido visible **solo en el editor** (`Engine.is_editor_hint()`) y notifica cambios de posición o propiedades al `ForestLevel` para Live Preview instantáneo.

4. **Orquestación en `ForestLevel` (`levels/forest/forest_level.gd`)**:
   - Expone `@export_group("Parches de Pasto Seco")` con setters reactivos en modo `@tool`.
   - Sincroniza `dry_grass_color` y `dry_ground_color` con `ForestColorimetryCore` (respetando `override_preset_colors`).
   - Recopila los marcadores `GodotDryGrassPatchMarker` del árbol de escena, los procesa con `DryGrassPatchesCore` y actualiza los parámetros de shader en el material del suelo (`_ground`), `_grass_mat` y `_grass_tall_mat`.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/forest/dry_grass_patches_core.gd` | Crear | Lógica pura `RefCounted`: validación, truncado seguro (`MAX_PATCHES = 16`), empaquetado de uniforms y cálculo de fallback/cuantización. |
| `game/src/core/forest/forest_colorimetry_core.gd` | Modificar | Añadir `dry_ground_color` y `dry_grass_color` a los presets (`noon`, `afternoon`, `golden_hour`, `sunset`). |
| `game/src/shaders/forest/dry_grass_common.gdshaderinc` | Crear | Uniforms compartidos y función `compute_dryness(vec2 world_xz)` (ruido procedural + parches + cuantización). |
| `game/src/shaders/forest/ground_shader.gdshader` | Modificar | Incluir `dry_grass_common.gdshaderinc`, añadir `dry_ground_color` y mezclar antes de los *Target Rings*. |
| `game/src/shaders/forest/grass_billboard.gdshader` | Modificar | Incluir `dry_grass_common.gdshaderinc`, añadir `dry_grass_color` y mezclar con `grass_color` conservando `wind_noise` y *Target Rings*. |
| `game/src/adapters/props/godot_dry_grass_patch_marker.gd` | Crear | Marcador `@tool` colocable en 3D con gizmo solo de editor y notificación reactiva al nivel. |
| `game/levels/forest/forest_level.gd` | Modificar | Exponer `@export_group("Parches de Pasto Seco")`, sincronizar presets y aplicar uniforms de ruido y marcadores a suelo y pasto. |
| `game/tests/unit/test_dry_grass_patches.gd` | Crear | Suite de pruebas unitarias headless para `DryGrassPatchesCore`, presets de `ForestColorimetryCore` y contratos de `ForestLevel`. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica y estado de `101-dry-grass-patches` al finalizar. |

## 3. Contratos, Modelos e Interfaces

### `DryGrassPatchesCore` (`class_name DryGrassPatchesCore extends RefCounted`)
- `const MAX_PATCHES: int = 16`
- `static func pack_patches(patches: Array[Dictionary]) -> Dictionary`
  - Entrada: cada diccionario contiene `{ "position_xz": Vector2, "radius": float, "intensity": float, "softness": float }`.
  - Salida: `{ "count": int, "patches": PackedVector4Array, "softness": PackedFloat32Array }` (arrays de tamaño fijo `16` rellenados con ceros para envío directo a `set_shader_parameter`, truncando de forma segura si `patches.size() > 16` e ignorando radios `<= 0.0`).
- `static func quantize_dryness(value: float, steps: float) -> float`
  - Si `steps < 2.0`, retorna `clampf(value, 0.0, 1.0)`.
  - Si `steps >= 2.0`, cuantiza en `steps` niveles dentro de `[0.0, 1.0]`.
- `static func evaluate_patch_dryness(world_xz: Vector2, center_xz: Vector2, radius: float, intensity: float, softness: float) -> float`
  - Replica la fórmula exacta del shader para validación determinista en tests.

### Uniforms Compartidos (`dry_grass_common.gdshaderinc`)
- `u_dry_enabled` (`bool`), `u_dry_noise_scale` (`float`), `u_dry_noise_threshold` (`float`), `u_dry_noise_softness` (`float`), `u_dry_noise_strength` (`float`), `u_dry_quantize_steps` (`float`).
- `u_dry_patches_count` (`int`), `u_dry_patches[16]` (`vec4`: `x, z, radius, intensity`), `u_dry_patch_softness[16]` (`float`).

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `DryGrassPatchesCore` es 100% puro (`RefCounted`) y no requiere mocks de GPU.
  - Para probar la integración en `ForestLevel` sin depender de renderizado GPU en headless, se instancian `ForestLevel` y `GodotDryGrassPatchMarker` en memoria (o se usa un diccionario/stub de materiales si fuera necesario) verificando que los uniforms y propiedades de `ForestColorimetryCore` se propaguen sin errores.
- **Casos de prueba unitarios (`game/tests/unit/test_dry_grass_patches.gd`)**:
  1. Empaquetado con `0` marcadores devuelve `count = 0` y arrays de tamaño `16` válidos.
  2. Empaquetado con `> 16` marcadores trunca de forma segura a `16` sin desbordar.
  3. Marcadores con `radius <= 0.0` son filtrados/ignorados sin división por cero.
  4. `evaluate_patch_dryness` devuelve `intensity` en el centro, decae suavemente en el borde según `softness` y retorna `0.0` fuera de `radius`.
  5. `quantize_dryness` respeta modo continuo (`steps < 2`) y escalonado (`steps >= 2`).
  6. Todos los presets de `ForestColorimetryCore` incluyen `dry_ground_color` y `dry_grass_color` válidos.
  7. `ForestLevel` + `GodotDryGrassPatchMarker` recopilan marcadores y actualizan parámetros de shader en `_ground`, `_grass_mat` y `_grass_tall_mat` sin errores en headless.
- **Verificación manual / integración**:
  - Ejecutar `.\test.cmd` tras la implementación y verificar 100% de tests en verde.
  - Abrir `forest_level.tscn` en el editor Godot para confirmar Live Preview (`@tool`), gizmo de marcador y coherencia visual entre suelo, pasto y *Target Rings*.

## 5. Riesgos y Consideraciones Técnicas
- **Uniform Arrays en Shaders Godot 4**: `set_shader_parameter("u_dry_patches", packed_vec4_array)` requiere que el `PackedVector4Array` tenga exactamente la longitud declarada (`16`) o menor; rellenar siempre a `16` elementos evita advertencias de tamaño en tiempo de ejecución.
- **Sincronización de `Node3D` en `@tool`**: Mover un `GodotDryGrassPatchMarker` en el editor dispara `NOTIFICATION_TRANSFORM_CHANGED` solo si `set_notify_transform(true)` está activo; debemos habilitarlo en `_enter_tree()` / `_ready()` y buscar al ancestro `ForestLevel` de forma segura sin asumir jerarquía rígida.
- **Rendimiento GPU**: El ruido 2D hash-based en fragment shader (2 octavas) + bucle acotado por `u_dry_patches_count` (`<= 16`, `0` iteraciones si no hay marcadores) tiene costo mínimo, especialmente con `pixel_scale = 2` en el `SubViewport`.
