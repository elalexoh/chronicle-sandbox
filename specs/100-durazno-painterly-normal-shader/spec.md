# Spec 100: Shader Painterly con Normal Map de Pinceladas para Durazno

## Objetivo
Integrar en Godot 4.x el shader *painterly* validado en Blender sobre el modelo 3D de **Durazno**, utilizando el mapa de normales de pinceladas (`tex_painterly_brush_normal.png`), sombreado cel-shaded con *hue shifting* cálido y controles `@export` con Live Preview en el Inspector.

## Requerimientos Funcionales
- **RF-01 (Asset Normal Map)**: Copiar `tex_painterly_brush_normal.png` a `game/assets/models/characters/durazno/tex_painterly_brush_normal.png`.
- **RF-02 (Shader Dedicado)**: Crear `game/assets/shaders/painterly_character.gdshader` con soporte para `albedo_texture`, `brush_normal_map`, `brush_scale`, `normal_strength`, `paint_variation`, `shadow_tint`, `lit_tint`, `tint_color` y `damage_flash`.
- **RF-03 (Integración Universal en Durazno)**: `GodotCharacterVisualAdapter` debe aplicar `painterly_character.gdshader` automáticamente cuando el modelo cargado sea Durazno (`enable_painterly_shader == true`), conservando `next_pass = _silhouette_material` (silueta X-Ray) y compatibilidad con `damage_flash` y `set_character_tint`.
- **RF-04 (Editor-First / Live Preview)**: Exponer `enable_painterly_shader`, `painterly_brush_scale`, `painterly_normal_strength`, `painterly_paint_variation`, `painterly_shadow_tint` y `painterly_lit_tint` bajo `@export_group("Shader Painterly (Durazno)")` en `GodotCharacterVisualAdapter` con actualización reactiva en vivo.
- **RF-05 (No Regresión)**: El resto de personajes (Clavat, KayKit, etc.) continúan usando `retro_nds.gdshader` sin cambios.

## Criterios de Aceptación
- El shader `painterly_character.gdshader` compila sin errores en Godot 4.x.
- Durazno usa `painterly_character.gdshader` con `tex_painterly_brush_normal.png` y `next_pass` de silueta en todas las escenas (Showroom, Bosque, Tutorial, Hub).
- Modificar los `@export` painterly en `GodotCharacterVisualAdapter` actualiza los `ShaderMaterial` en vivo.
- Suite `.\test.cmd` pasando al 100% sin regresiones.
