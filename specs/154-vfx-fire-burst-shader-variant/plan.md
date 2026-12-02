# Plan Técnico: Variación de Shader VFX — Ráfaga de Fuego con Desvanecimiento Breve

- **Spec Asociada**: `specs/154-vfx-fire-burst-shader-variant/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño de Solución
Se mantiene la arquitectura desacoplada del proyecto: los recursos visuales (`VisualShader`, `ShaderMaterial`) viven en `game/src/scenes/showroom/` sin tocar `game/src/core/`.

1. **Rama Gitflow**: Trabajar en `feature/154-vfx-fire-burst-shader-variant` creada desde `development`.
2. **`s_fire_burst.tres` (`VisualShader`)**:
   - **Vertex**: Replica el desplazamiento por `displacement_texture` + `displacement_Speed2` + `displacement_Scale2` + `displacement_intensity` a lo largo de `NORMAL`.
   - **Fragment**:
     - Muestrea `Texture_base` con `Speed` rápido (`Vector2(0, 2.8)`) y `Scale`, combina con `Texture_add` y `Texture_substract`, y mapea contra `Color_Palette`.
     - Calcula el progreso efectivo `p`: si `AutoLoop` (`BooleanParameter`) es `true`, usa `fract(TIME / max(BurstDuration, 0.05))`; si es `false`, usa `clamp(BurstProgress, 0.0, 1.0)`.
     - Evalúa la erosión con `dissapear_texture` (`r`):
       - Máscara principal: `smoothstep(p - EdgeSoftness, p + EdgeSoftness, dissapear_texture.r)` multiplicada por un breve fade-in inicial (`smoothstep(0.0, 0.12, p)`) y apagado total al llegar a `p = 1.0` (`1.0 - smoothstep(0.88, 1.0, p)`).
       - Borde brillante: banda angosta en la frontera `dissapear_texture.r ≈ p` sumada a `ALBEDO` (`EdgeColor * EdgeIntensity * band`).
3. **`m_fire_burst.tres` (`ShaderMaterial`)**:
   - Referencia `s_fire_burst.tres` y asigna `T_Noise_HU85k.png`, `T_VFX_exp_dissapear.png` y los `GradientTexture1D/2D` de fuego.
4. **Escena `animation_showroom_level.tscn`**:
   - Añade `SmCylinderFireBurst` (`MeshInstance3D`) con `mesh = ExtResource("10_qd31o")` (`sm_cylinder.obj`) y `material_override = ExtResource(...)` (`m_fire_burst.tres`) posicionado junto a `SmCylinder`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/scenes/showroom/s_fire_burst.tres` | Crear | `VisualShader` de ráfaga de fuego con auto-loop / progreso manual y borde brillante |
| `game/src/scenes/showroom/m_fire_burst.tres` | Crear | `ShaderMaterial` preconfigurado con texturas de `LeLu's Noise Pack` y paleta HDR |
| `game/src/scenes/showroom/animation_showroom_level.tscn` | Modificar | Añadir nodo de ejemplo `SmCylinderFireBurst` |
| `game/tests/unit/test_vfx_fire_burst_shader.gd` | Crear | Validar carga de shader, material y nodo en el showroom |
| `docs/contexto_proyecto.md` | Modificar | Registrar la variante en la Matriz Canónica |

## 3. Contratos, Modelos e Interfaces
Parámetros públicos expuestos en `s_fire_burst.tres`:
- `AutoLoop` (`bool`, default `true`)
- `BurstDuration` (`float`, default `0.75`)
- `BurstProgress` (`float`, default `0.0`)
- `EdgeColor` (`Color`, default naranja-amarillo brillante)
- `EdgeIntensity` (`float`, default `3.0`)
- `EdgeWidth` (`float`, default `0.08`)
- `Speed`, `Scale`, `Texture_base`, `Texture_add`, `Texture_substract`, `Color_Palette`, `dissapear_texture`, `displacement_*` (compatibles con `s_firestatick.tres`).

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Casos de prueba unitarios** (`test_vfx_fire_burst_shader.gd`):
  1. `test_fire_burst_visual_shader_loads_with_expected_parameters`: valida `s_fire_burst.tres` como `VisualShader`, `modes/cull == 2`, `flags/unshaded == true` y presencia de los uniformes clave en `get_shader_uniform_list()`.
  2. `test_fire_burst_material_loads_with_shader_and_textures`: valida `m_fire_burst.tres` como `ShaderMaterial` con `shader == s_fire_burst.tres` y texturas asignadas.
  3. `test_showroom_contains_fire_burst_example_node`: instancia `animation_showroom_level.tscn` y verifica `SmCylinderFireBurst` con `mesh` y `material_override` configurados (liberando la instancia al finalizar).

## 5. Riesgos y Consideraciones Técnicas
- **Sintaxis exacta de `VisualShader` en Godot 4.7.2**: Verificar que cada nodo y `connections` (`PackedInt32Array`) sea válido cargándolo y ejecutando `.\test.cmd` en headless sin `Parse Error` ni `SCRIPT ERROR`.
- **Working tree previo**: Actualmente el usuario tiene cambios sin commitear en `animation_showroom_level.tscn`, `s_firestatick.tres` y `.import` re-importados por el editor. Se debe trabajar con cuidado sin perder sus cambios locales.
