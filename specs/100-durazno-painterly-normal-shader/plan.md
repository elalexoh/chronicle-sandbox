# Plan 100: Shader Painterly con Normal Map de Pinceladas para Durazno

## Arquitectura y Archivos Afectados
1. **Asset**:
   - `game/assets/models/characters/durazno/tex_painterly_brush_normal.png` (copiado desde `Durazno_Texturas/tex_painterly_brush_normal.png`).
2. **Shader**:
   - `game/assets/shaders/painterly_character.gdshader`:
     - `fragment()`: muestrea `albedo_texture`, aplica `NORMAL_MAP` desde `brush_normal_map` escalado por `brush_scale` y `normal_strength`, calcula variación de pincelada (`paint_variation`) y soporta `damage_flash` / `tint_color`.
     - `light()`: calcula `NdotL` usando el `NORMAL` perturbado por las pinceladas, aplica bandas cel-shaded suaves (`smoothstep`) y *hue shifting* entre `shadow_tint` y `lit_tint`.
3. **Adaptador (`game/src/adapters/godot_character_visual_adapter.gd`)**:
   - Precarga `painterly_character.gdshader` (`_painterly_shader`) y `tex_painterly_brush_normal.png` (`_painterly_brush_normal`).
   - Agrega `@export_group("Shader Painterly (Durazno)")` con setters reactivos que invocan `_apply_painterly_uniforms_to_materials()`.
   - En `_apply_retro_shader_to_hierarchy()`, si `is_durazno_model` y `enable_painterly_shader`, instancia `ShaderMaterial` con `_painterly_shader`, asigna `brush_normal_map` y diferencia suavemente la intensidad en cuerpo/piel (`0.7x`) vs ropa/cabello (`1.0x`), manteniendo `next_pass = _silhouette_material`.
4. **Pruebas y Documentación**:
   - `game/tests/unit/test_durazno_painterly_shader.gd`: valida existencia del shader, textura normal, creación de `ShaderMaterial` para Durazno en `GodotCharacterVisualAdapter`, conservación de `next_pass` de silueta y actualización reactiva de `@export` painterly.
   - Actualizar `docs/contexto_proyecto.md` (Matriz Canónica y estado de spec 100).

## Estrategia de Verificación
- Ejecutar `.\test.cmd` en modo headless tras implementar y verificar 100% de tests en verde.
