# Plan Técnico: Modos de Visibilidad y Anti-Oclusión del Glifo Mágico

- **Spec Asociada**: `specs/32-magic-glyph-visibility-modes/spec.md`
- **Fecha**: 2026-11-13

## 1. Arquitectura y Diseño de Solución

1. **`RetroVFXSprite3D`**:
   - Exponer propiedad `no_depth_test: bool` (o setter que actualice la propiedad nativa de `SpriteBase3D`).
2. **`GodotMagicVisualAdapter`**:
   - Enum `GlyphVisibilityMode { OVERLAY, LEVITATING, LIGHT_BEAM, GRASS_FLATTEN, ALL_COMBINED }`.
   - Variable `visibility_mode: GlyphVisibilityMode`.
   - En `sync_visuals(delta)`:
     - Acumular tiempo para pulsación senoidal (`_levitate_timer += delta`).
     - Si `mode == OVERLAY` o `ALL_COMBINED`: aplicar `no_depth_test = true` y `render_priority = 10`. De lo contrario: `no_depth_test = false` y `render_priority = 1`.
     - Si `mode == LEVITATING` o `ALL_COMBINED`: elevar Y del Target Ring a `0.35 + sin(_levitate_timer * 3.5) * 0.04`.
     - Si `mode == LIGHT_BEAM` o `ALL_COMBINED`: mantener visible el haz cilíndrico de luz vertical (`_active_beam_inst.visible = true`). Si no, `_active_beam_inst.visible = false`.
3. **`grass_billboard.gdshader`**:
   - Agregar uniformes `u_flatten_ring_pos`, `u_flatten_ring_radius`, `u_flatten_strength`.
   - En `vertex()`: aplastar vértices de la hierba hacia abajo (`VERTEX.y -= ...`) y empujar radialmente hacia afuera dentro del radio de influencia.
4. **`ForestLevel`**:
   - Añadir opción personalizada en `_populate_options_tab()` y `_on_custom_option_activated()` / `_on_custom_option_adjusted()`.
   - Actualizar `_start_menu_core.set_custom_options_count(5)`.
   - En `_physics_process(delta)`: sincronizar `u_flatten_ring_pos` y `u_flatten_strength` en `_grass_mat` y `_grass_tall_mat` cuando `visibility_mode` sea `GRASS_FLATTEN` o `ALL_COMBINED`.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/shaders/forest/grass_billboard.gdshader` | Modificar | Agregar vertex displacement para aplastamiento radial de hierba. |
| `game/src/adapters/vfx/retro_vfx_sprite_3d.gd` | Modificar | Exponer control directo de `no_depth_test` y `render_priority`. |
| `game/src/adapters/godot_magic_visual_adapter.gd` | Modificar | Implementar enum `GlyphVisibilityMode`, pulsación levitante, control de haz de luz y no_depth_test. |
| `game/levels/forest/forest_level.gd` | Modificar | Exponer opción en Menú START [Opciones] y transmitir posición del anillo a los materiales de hierba. |
| `game/tests/unit/test_magic_glyph_visibility.gd` | Crear | Pruebas unitarias para los 5 modos de visibilidad y conmutación en menú. |

---

## 3. Contratos, Modelos e Interfaces

```gdscript
enum GlyphVisibilityMode {
	OVERLAY = 0,
	LEVITATING = 1,
	LIGHT_BEAM = 2,
	GRASS_FLATTEN = 3,
	ALL_COMBINED = 4
}
```

---

## 4. Estrategia de Pruebas y Mocks

- **Pruebas unitarias (`test_magic_glyph_visibility.gd`)**:
  - Verificar que cambiar `visibility_mode` aplica correctamente `no_depth_test` en `RetroVFXSprite3D`.
  - Verificar que el modo `LEVITATING` eleva Y por encima de `0.30m`.
  - Verificar que el modo `LIGHT_BEAM` activa la visibilidad del haz vertical.
  - Verificar que ciclar la opción en `ForestLevel` actualiza el adaptador y el texto del menú.
- **Suite completa**: `.\test.cmd`.
