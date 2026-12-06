# Especificación: Pulido Visual *Cozy Toon* del Pasto en Sistema Reutilizable de Terreno (`179-cozy-toon-grass-polish`)

## 1. Propósito y Scope
Mejorar el impacto visual ("pop") del pasto y su integración con el terreno en el **sistema reutilizable de pincel/splatmap** (`terrain_splat_brush`), manteniéndolo **aislado** del shader clásico `grass_billboard.gdshader` (`ForestLevel`).  
La entrega se diseña de forma **incremental en 3 fases** para que cada mejora sea visible y evaluable por separado en `ForestSplatSandbox` y en el editor de Godot (`@tool` + `@export`).

---

## 2. Requerimientos Funcionales (Incrementos)

### Incremento 1 — Color *Cozy*, Oclusión en Raíz y Luz Cálida (`grass_foliage_nds.gdshader`)
1. **Switch de Comparación `Legacy ↔ Cozy Toon`:**
   - Exponer `cozy_toon_enabled` en `grass_foliage_nds.gdshader` y `TerrainFoliageManager`, y un botón/switch en el dock del plugin `terrain_splat_brush` (`Estilo: Cozy Toon` / `Legacy`) para alternar en vivo sin perder los ajustes del Inspector.
2. **Diagnóstico y Restauración de Capas Suelo/Arena en `ForestSplatSandbox`:**
   - Verificar y corregir la carga/renderizado de las capas de tierra (`layer_1`) y arena (`layer_4`) en [forest_splat_sandbox.tscn](file:///e:/www/Deeply/clone-ffcc/game/levels/forest_splat/forest_splat_sandbox.tscn) tanto en editor (`@tool`) como in-game.
3. **Gradiente Raíz → Punta con *Hue Shifting*:**
   - Exponer tintado diferenciado/desplazamiento de tono entre la base (más profundo/frío o integrado al suelo) y las puntas (más cálido/luminoso), preservando compatibilidad con `base_color`, `tip_color`, `voronoi_*` y `dry_grass_color`.
2. **Oclusión Ambiental Falsa en Raíz (*Fake Root AO*):**
   - Oscurecer suavemente la parte inferior de la brizna (`root_ao_strength`, `root_ao_height`, `root_ao_color`) para anclar el pasto al terreno.
3. **Normal Blending Configurable + `BACKLIGHT` Solar Cálido:**
   - Exponer `normal_blend_up` (`0.0..1.0`, por defecto alto ~`0.85`) para homogeneizar la iluminación sin parches negros.
   - Exponer `backlight_color` y `backlight_strength` en `fragment()` para simular translucidez solar cálida en las puntas.

### Incremento 2 — *Toon Banding*, Olas de Viento y Micro-Variación del Suelo
4. **Cuantización *Toon* Real en `light()` (`grass_foliage_nds.gdshader`):**
   - Reemplazar la iluminación lineal por bandas *toon* configurables (`toon_light_steps`, `toon_smoothness`, `toon_shadow_tint`).
5. **Olas / Brillo de Ráfaga de Viento (*Wind Gust Highlights*):**
   - Segunda capa de ruido sincronizada con `wind_direction` y `wind_speed` que resalta las puntas donde pasa la ráfaga (`gust_highlight_color`, `gust_highlight_strength`, `gust_scale`, `gust_threshold`).
6. **Micro-variación Cuantizada en Suelo (`cyclops_terrain_splat.gdshader`):**
   - Añadir variación sutil multi-escala cuantizada (`micro_variation_strength`, `micro_variation_scale`, `micro_variation_steps`) sobre la capa base y tierra para integrar las briznas con el terreno.
7. **Ruido Orgánico Multi-Escala (FBM 2 Octavas + Modulación de Tono) como Alternativa a Voronoi:**
   - Reemplazar las celdas poligonales de Voronoi cuando `organic_fbm_enabled = true` (y `cozy_toon_enabled = true`) por ruido continuo de 2 octavas con interpolación quintica y modulación multiplicativa/hue-shift que preserve el gradiente raíz→punta en pasto y suelo.
8. **Bioma Maestro con Compensación de Luminancia Perceptual en Legacy (`Opción C`):**
   - Exponer un solo `Color` maestro (`biome_color`) + *sliders* relativos de valor, saturación y *hue-shift* para derivar automáticamente `base`, `tip`, `voronoi_tint_a` (oscura) y `voronoi_tint_b` (brillante) preservando la jerarquía de luminancia perceptual (`0.299R + 0.587G + 0.114B`) en pasto y suelo Legacy.

### Incremento 3 — Interacción Física del Jugador al Caminar
7. **Apartado Radial de Briznas (`grass_foliage_nds.gdshader` + Adaptador):**
   - Exponer parámetros para empujar suavemente las puntas fuera de la posición del jugador (`player_interaction_enabled`, `player_interaction_radius`, `player_interaction_strength`) usando un uniforme global o parámetro compartido actualizado por el controlador/escena.

---

## 3. Requerimientos Transversales (Editor-First & Clean Core)
- **Todo parámetro visual expuesto en Inspector (`@export`)** dentro de `TerrainFoliageManager` (y `TerrainSplatManager` para el suelo) con grupos claros y *live preview* `@tool` inmediato.
- **Preservación de contratos previos:** paridad de pasto seco (`163`), borrado en caminos de tierra (`164`), paleta atenuada (`165`), paridad suelo-pasto (`166`) y flores (`167`).
- **Cero dependencias de `SceneTree` en `src/core/`:** cualquier lógica o preset puro vive en `TerrainColorParityCore` / `TerrainBrushConfig` (`RefCounted`) y se verifica con `.\test.cmd`.

---

## 4. Criterios de Aceptación
1. Cada incremento actualiza visualmente `ForestSplatSandbox` en tiempo real desde el Inspector (`@tool`).
2. `grass_billboard.gdshader` (`ForestLevel`) no se modifica.
3. Todas las pruebas existentes + nuevas pruebas unitarias de configuración/uniforms pasan 100% en verde con `.\test.cmd`.
