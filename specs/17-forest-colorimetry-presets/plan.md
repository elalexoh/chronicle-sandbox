# Plan Técnico: Presets de Colorimetría e Iluminación Cinemática para el Bosque

- **Spec Asociada**: `specs/17-forest-colorimetry-presets/spec.md`
- **Fecha**: 2026-11-12

---

## 1. Arquitectura y Diseño de Solución

Siguiendo la arquitectura limpia y desacoplada del proyecto:
1. **Capa Core (`game/src/core/forest/forest_colorimetry_core.gd`)**:
   - Clase pura `RefCounted` independiente de nodos 3D y del SceneTree.
   - Almacena las tablas de colores cinemáticos de *Painted Valley* (`KEYS` en `src/valley/sky.js`) convertidos a objetos nativos `Color` y valores de energía.
   - Provee la función pura `blend_presets(elevation_degrees: float) -> Dictionary` que interpola linealmente (`lerp`) entre los presets adyacentes. Esto garantiza que las bases para el futuro ciclo día/noche continuo queden completamente listas y testeadas.
2. **Capa de Adaptador / Escena (`game/levels/forest/forest_level.gd`)**:
   - Administra el estado visual del nivel.
   - Mantiene referencias seguras a `DirectionalLight3D`, `WorldEnvironment`, y a los materiales `.tres` / `ShaderMaterial` de la vegetación (suelo, hojas, hierba y partículas).
   - Al recibir la selección de un preset (mediante teclas `7`, `8`, `9`, `0` o `G`), consulta al Core y aplica:
     - Rotación del sol (inclinación basada en $e$) y su color/energía.
     - Colores de cielo en `ProceduralSkyMaterial` (zenith, horizon, ground).
     - Color de luz ambiental y color de niebla volumétrica/distancia en `Environment`.
     - Parámetros de shader: `ground_color` en el suelo, `color` en las hojas de los árboles, `grass_color` en los multimesh de hierba y `albedo_color` en las partículas.
     - Actualización del HUD en pantalla (`[TAB]`).

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/forest/forest_colorimetry_core.gd` | **Crear** | Lógica pura `RefCounted`, tabla de presets de Painted Valley, consultas y función `blend_presets`. |
| `game/tests/unit/test_forest_colorimetry.gd` | **Crear** | Pruebas unitarias headless del Core (presets, clamping, interpolación matemática determinista). |
| `game/levels/forest/forest_level.gd` | **Modificar** | Atajos de teclado (`7`-`0`, `G`), aplicación de parámetros lumínicos y de shader a la escena, actualización de HUD. |
| `game/levels/forest/forest_level.tscn` | **Modificar** | Configurar `WorldEnvironment` con cielo procedural y niebla activa listos para modularse dinámicamente. |

---

## 3. Contratos, Modelos e Interfaces

### Estructura de Diccionario de Preset (`ColorimetryPreset`)
```gdscript
{
    "id": "golden_hour",
    "name": "Golden Hour",
    "elevation": 11.0, # Grados de elevación del sol
    "sun_color": Color(1.0, 0.633, 0.3, 1.0),
    "sun_energy": 2.2,
    "sun_yaw_degrees": 135.0, # Orientación azimutal
    "ambient_color": Color(0.3, 0.36, 0.62, 1.0),
    "ambient_energy": 0.5,
    "sky_zenith_color": Color(0.08, 0.22, 0.55, 1.0),
    "sky_horizon_color": Color(0.95, 0.72, 0.42, 1.0),
    "fog_color": Color(0.66, 0.6, 0.58, 1.0),
    "fog_density": 0.008,
    "ground_color": Color(0.18, 0.58, 0.22, 1.0),
    "leaves_color": Color(0.48, 0.68, 0.22, 1.0),
    "grass_color": Color(0.24, 0.72, 0.20, 1.0)
}
```

### Métodos del Core (`ForestColorimetryCore`)
- `get_preset_count() -> int`
- `get_preset_by_index(index: int) -> Dictionary`
- `get_preset_by_id(id: String) -> Dictionary`
- `blend_presets(elevation: float) -> Dictionary`
- `get_all_presets() -> Array[Dictionary]`

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Aislamiento**: `test_forest_colorimetry.gd` prueba `ForestColorimetryCore` de manera autónoma sin instanciar la escena completa ni requerir ventana gráfica (`.\test.cmd` en headless).
- **Casos de prueba**:
  1. `test_preset_definitions_and_count`: Verifica que existan exactamente los 4 presets requeridos (Noon, Afternoon, Golden Hour, Sunset) con valores cromáticos válidos en canal alpha 1.0.
  2. `test_index_clamping_and_fallback`: Verifica que solicitar índices negativos o superiores al tamaño retorne presets acotados válidos sin fallos.
  3. `test_interpolation_between_afternoon_and_golden_hour`: Evalúa $e = 19°$ (intermedio entre $11°$ y $27°$) y comprueba que los colores resultantes sean la media ponderada exacta.
  4. `test_interpolation_clamping_out_of_bounds`: Evalúa $e < 2°$ y $e > 50°$, verificando límites exactos.
  5. `test_forest_level_applies_colorimetry_presets_safely`: Verifica que `forest_level.gd` pueda invocar `apply_preset` sin errores en headless.

---

## 5. Riesgos y Consideraciones Técnicas
- **Duplicación de Materiales**: En Godot, si los materiales `.tres` no están marcados con `local_to_scene = true` o se modifican directamente, pueden alterar el asset en disco o compartir estado. En `forest_level.gd`, se instanciarán o duplicarán los materiales en `_ready()` si es necesario, o se actualizarán los parámetros en tiempo de ejecución de manera limpia.
- **Rendimiento**: Cambiar parámetros `shader_parameter` de materiales no genera re-compilación de shaders (`shader compilation stutter`), solo actualiza uniforms de GPU, por lo que el cambio entre presets es a 60 FPS instantáneo.
