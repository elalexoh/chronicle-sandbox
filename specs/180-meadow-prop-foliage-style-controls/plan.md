# Plan Técnico: Controles de Estilo y Color por Instancia en Props de Prado (`GodotMeadowProp`)

- **Spec Asociada**: `specs/180-meadow-prop-foliage-style-controls/spec.md`
- **Fecha**: 2026-12-06

## 1. Arquitectura y Diseño de Solución
Se replica la arquitectura Clean Core + `@tool` Adapter utilizada en `TreeCanopyConfig` / `GodotTreeProp`, adaptada a las escalas y valores por defecto de los props de prado (`leaves_bush_mat.tres`):

1. **Core Puro (`MeadowPropFoliageConfig`, `RefCounted`)**:
   - Define constantes de rango (`MIN_LEAVES_SCALE = 0.05`, `MAX_LEAVES_SCALE = 2.5`, etc.) y valores por defecto (`DEFAULT_LEAVES_SCALE = 0.22`, `DEFAULT_ALPHA_CUTOUT = 0.5`, `DEFAULT_LEAF_BEND = 0.45`, `DEFAULT_LIGHT_STEPS = 4.0`, `DEFAULT_COLOR = Color(0.24, 0.36, 0.22, 1.0)`).
   - Provee funciones puras `clamp_*` y `resolve_params(...) -> Dictionary`.
2. **Adaptador `@tool` (`GodotMeadowProp`, `Node3D`)**:
   - Expone `@export_group("Estilo de Follaje (Instancia)")` con `override_foliage_style`, `foliage_color`, `foliage_alpha_texture`, `foliage_leaves_scale`, `foliage_alpha_cutout`, `foliage_leaf_bend_amount` y `foliage_light_steps`.
   - Mantiene caché privada `_instance_leaves_material: ShaderMaterial = null` (no serializada como recurso externo) que se crea vía `base_mat.duplicate() as ShaderMaterial` únicamente cuando `override_foliage_style == true`, garantizando cero mutación del `.tres` compartido ni del `.glb`.
   - Aplica los parámetros mediante `set_shader_parameter(...)` sobre `_instance_leaves_material` y lo asigna con `mi.set_surface_override_material(s_idx, target_mat)`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/props/meadow_prop_foliage_config.gd` | Crear | Validación y resolución pura (`RefCounted`) de parámetros de estilo/shader para props de prado |
| `game/src/adapters/props/godot_meadow_prop.gd` | Modificar | Exponer `@export` de estilo/color por instancia y duplicar material de forma aislada |
| `game/tests/unit/test_meadow_prop_foliage_style_controls.gd` | Crear | Pruebas unitarias de Core y aislamiento por instancia en `bush_green.tscn` |
| `docs/contexto_proyecto.md` | Modificar | Registrar `meadow_prop_foliage_config.gd` y `test_meadow_prop_foliage_style_controls.gd` en la Matriz Canónica |

## 3. Contratos, Modelos e Interfaces
```gdscript
class_name MeadowPropFoliageConfig
extends RefCounted

static func clamp_leaves_scale(value: float) -> float
static func clamp_alpha_cutout(value: float) -> float
static func clamp_light_steps(value: float) -> float
static func clamp_leaf_bend(value: float) -> float
static func resolve_params(
	override_enabled: bool,
	custom_color: Color,
	custom_leaves_scale: float,
	custom_alpha_cutout: float,
	custom_leaf_bend: float,
	custom_light_steps: float,
	base_color: Color = DEFAULT_COLOR,
	base_leaves_scale: float = DEFAULT_LEAVES_SCALE,
	base_alpha_cutout: float = DEFAULT_ALPHA_CUTOUT,
	base_leaf_bend: float = DEFAULT_LEAF_BEND,
	base_light_steps: float = DEFAULT_LIGHT_STEPS
) -> Dictionary
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Aislamiento de pruebas**: `MeadowPropFoliageConfig` es 100% `RefCounted` puro; las pruebas de adaptador instancian `bush_green.tscn` en memoria sin acoplarse a escenas de nivel.
- **Casos de prueba unitarios** (`test_meadow_prop_foliage_style_controls.gd`):
  1. Clamping de rangos (`leaves_scale`, `alpha_cutout`, `leaf_bend_amount`, `light_steps`) y `resolve_params`.
  2. Instanciar dos `bush_green.tscn`: activar `override_foliage_style = true` en una con color y parámetros distintos y verificar que:
     - El `ShaderMaterial` aplicado en la instancia modificada es distinto (`!=`) al recurso `leaves_bush_mat.tres`.
     - `leaves_bush_mat.tres` conserva sus valores originales.
     - La segunda instancia conserva los valores originales.
  3. Desactivar `override_foliage_style = false` restaura el material base compartido.
- **Verificación CLI**: ejecutar `.\test.cmd` tras la implementación.

## 5. Riesgos y Consideraciones Técnicas
- Cada instancia con `override_foliage_style = true` crea un `ShaderMaterial` duplicado en memoria (mínimo impacto para props decorativos puntuales; las instancias con `override_foliage_style = false` siguen compartiendo el mismo recurso).
