# Plan Técnico: Shader y Pase de Oclusión / Silueta X-Ray del Personaje

- **Spec Asociada**: `specs/56-character-occlusion-silhouette-overlay/spec.md`
- **Fecha**: 2026-11-13

## 1. Arquitectura y Diseño de Solución

### 1.1 Principio de Oclusión por Z-Buffer / Depth Test Universal
En Godot 4 (pipeline Forward Plus), los objetos opacos de la escena (árboles, follaje opaco, rocas, muros y el propio pase base del personaje) se dibujan en la etapa opaca inicial, registrando su distancia exacta en el buffer de profundidad (`depth_texture`).

Para proyectar la silueta únicamente cuando el personaje o su arma están detrás de obstáculos opacos:
1. Se crea un shader espacial de silueta: `res://assets/shaders/occlusion_silhouette.gdshader`.
2. Se configura con:
   ```glsl
   shader_type spatial;
   render_mode unshaded, depth_test_disabled, blend_mix, cull_back;

   uniform vec4 silhouette_color : source_color = vec4(0.35, 0.70, 1.0, 0.65);
   uniform float occlusion_bias : hint_range(0.0, 1.0, 0.01) = 0.15;
   uniform bool silhouette_enabled = true;
   uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;

   void fragment() {
       if (!silhouette_enabled) {
           discard;
       }

       float raw_depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
       vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw_depth);
       vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
       view.xyz /= view.w;
       float linear_scene_depth = -view.z;
       float linear_frag_depth = -VERTEX.z;

       // Si el fragmento actual está por delante de la geometría de escena
       // (o a la misma distancia que el pase base del personaje con margen de bias),
       // el fragmento NO está ocluido y se descarta.
       if (linear_frag_depth <= linear_scene_depth + occlusion_bias) {
           discard;
       }

       ALBEDO = silhouette_color.rgb;
       ALPHA = silhouette_color.a;
   }
   ```
3. El material de silueta (`ShaderMaterial`) se asigna como `next_pass` en todos los materiales de superficie de las mallas del personaje y de las armas equipadas (`ExecutionerPSXWeapon` o procedural sword).
4. Gracias a `next_pass`, Godot 4 renderiza el pase de silueta utilizando automáticamente la misma transformación espacial, esqueleto y skinning que la malla base.
5. El descarte (`discard;`) cuando el fragmento es visible garantiza que la textura normal retro NDS (`retro_nds.gdshader`) se vea sin alteraciones, y que la silueta solo aparezca con corte píxel-perfect exactamente donde haya obstáculos interponiéndose.

### 1.2 Integración en el Flujo de Rig y Cambio de Modelo
- En `GodotCharacterVisualAdapter`:
  - `_load_silhouette_material()` inicializa el `_silhouette_material` compartido.
  - En `_apply_retro_shader_to_hierarchy(node: Node)`, cada `ShaderMaterial` creado asigna `shader_mat.next_pass = _silhouette_material`.
  - En `_build_sword_and_shield_meshes()`, se recorren las mallas del arma (Executioner o fallback) asignando `_silhouette_material` en el `next_pass` de sus materiales activos.
  - Al cambiar de modelo con `switch_model(...)`, el nuevo rig y sus mallas reciben automáticamente el pase sin necesidad de recarga manual.
  - Métodos de acceso y control:
    - `set_silhouette_enabled(enabled: bool) -> void`
    - `is_silhouette_enabled() -> bool`
    - `set_silhouette_color(color: Color) -> void`
    - `get_silhouette_color() -> Color`
    - `get_silhouette_material() -> ShaderMaterial`
- En `GodotPlayerController`:
  - Propiedades `@export_group("Occlusion Silhouette")`:
    - `@export var silhouette_enabled: bool = true`
    - `@export var silhouette_color: Color = Color(0.35, 0.70, 1.0, 0.65)`

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/assets/shaders/occlusion_silhouette.gdshader` | Crear | Shader espacial para el pase secundario de silueta con lectura de `depth_texture`, reconstrucción de profundidad lineal y descarte condicional. |
| `game/src/core/character_visual_config.gd` | Modificar | Agregar parámetros de configuración predeterminados de silueta (`silhouette_enabled`, `silhouette_color`, `silhouette_occlusion_bias`). |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Cargar `occlusion_silhouette.gdshader`, vincular `next_pass` en mallas de cuerpo y arma, y exponer setters reactivos. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Exponer `@export_group("Occlusion Silhouette")` y sincronizar con el adaptador visual. |
| `game/tests/unit/test_character_occlusion_silhouette.gd` | Crear | Suite de pruebas unitarias headless para validar configuración, carga de shader, asignación de `next_pass` en mallas y armas, y reactividad de propiedades. |
| `docs/contexto_proyecto.md` | Modificar | Registrar la nueva spec 56 y actualizar la Matriz Canónica con el nuevo shader y test. |

## 3. Contratos, Modelos e Interfaces

### 3.1 `CharacterVisualConfig`
```gdscript
var silhouette_enabled: bool = true
var silhouette_color: Color = Color(0.35, 0.70, 1.0, 0.65)
var silhouette_occlusion_bias: float = 0.15
var silhouette_shader_path: String = "res://assets/shaders/occlusion_silhouette.gdshader"
```

### 3.2 `GodotCharacterVisualAdapter`
```gdscript
func get_silhouette_material() -> ShaderMaterial
func set_silhouette_enabled(enabled: bool) -> void
func is_silhouette_enabled() -> bool
func set_silhouette_color(color: Color) -> void
func get_silhouette_color() -> Color
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

### 4.1 Pruebas Unitarias (`test_character_occlusion_silhouette.gd`)
- `test_config_defaults_and_validation`: Comprobar que `CharacterVisualConfig` inicializa con silueta habilitada, color cian pastel y bias adecuado.
- `test_adapter_initializes_silhouette_material`: Comprobar que `GodotCharacterVisualAdapter` crea un `ShaderMaterial` con el shader correcto.
- `test_character_meshes_have_silhouette_next_pass`: Comprobar que todas las superficies de malla del rig activo poseen `next_pass` apuntando a `_silhouette_material`.
- `test_weapon_meshes_have_silhouette_next_pass`: Comprobar que las mallas del arma (`ExecutionerPSXWeapon` o procedural) tienen asignado `next_pass`.
- `test_switch_model_preserves_silhouette_next_pass`: Comprobar que al alternar entre modelos (`switch_model`), el nuevo modelo conserva el pase de silueta.
- `test_toggle_and_color_updates_shader_parameters`: Comprobar que `set_silhouette_enabled(false)` y `set_silhouette_color(...)` actualizan los parámetros del shader inmediatamente.
- `test_player_controller_exports_propagate`: Comprobar que los `@export` de `GodotPlayerController` propagan sus valores al adaptador visual.

### 4.2 Verificación Manual / Escenas
- Ejecutar el juego con `ForestLevel` (opción 2 del BootSelector) y caminar detrás de los árboles grandes del claro para verificar visualmente que la silueta cian translúcida aparece nítidamente a través de los troncos y follaje, tanto para el cuerpo como para la espada *Executioner*.

## 5. Riesgos y Consideraciones Técnicas
- **Falso positivo de oclusión con el propio cuerpo**: Si `occlusion_bias` es demasiado bajo ($< 0.02\text{m}$), fragmentos de la propia malla del personaje podrían detectarse a sí mismos como ocluidos debido a imprecisión de punto flotante en el depth buffer. Con un sesgo de $0.15\text{m}$ ($15\text{cm}$), se previene cualquier artefacto mientras se asegura que obstáculos reales (árboles $\ge 0.5\text{m}$ de grosor) activen la silueta perfectamente.
- **Rendimiento**: El shader utiliza `render_mode unshaded`, por lo que el pase secundario no calcula luces, sombras ni reflexiones; además, en fragmentos no ocluidos ejecuta un temprano `discard;`, minimizando el impacto en GPU.
