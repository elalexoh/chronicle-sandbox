# Especificación: Presets `.tres` de Colorimetría para Follaje y Terreno (`TerrainColorPreset`)

- **ID**: `181-terrain-color-presets`
- **Estado**: Borrador
- **Fecha**: 2026-12-06

## 1. Objetivo y Resumen
Permitir guardar, cargar e intercambiar configuraciones completas de colorimetría de `TerrainFoliageManager` (modo `cozy_toon_enabled`, paleta `Variación Voronoi`, `Bioma Maestro`, `Cozy Toon`, `global_saturation`/`global_hue_shift` y `dry_grass`) mediante recursos reutilizables `TerrainColorPreset` (`.tres`), sincronizando automáticamente el terreno (`TerrainSplatManager`) y ofreciendo guardado directo desde el Inspector.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Recurso `TerrainColorPreset`)**: Los presets se almacenan como archivos `.tres` en `res://assets/resources/terrain/presets/` mediante el recurso `@tool` `TerrainColorPreset`.
- **RN-02 (Aplicación Reactiva `@tool`)**: Al asignar un `TerrainColorPreset` en `TerrainFoliageManager.color_preset` (o pulsar el botón de reaplicar), todas las propiedades de colorimetría del manager se actualizan en vivo y se propagan tanto a los materiales de follaje como a `TerrainSplatManager`.
- **RN-03 (Guardado desde el Inspector)**: `TerrainFoliageManager` expone `preset_save_name` y un botón de herramienta (`@export_tool_button`) que serializa la configuración actual en un `.tres` dentro de `res://assets/resources/terrain/presets/` (o actualiza el `.tres` actualmente asignado si ya tiene ruta válida) sin perder el estado actual.
- **RN-04 (Sin Sobreescritura Accidental de Bioma Maestro)**: Al aplicar un preset donde `biome_master_enabled == false`, deben conservarse exactamente los valores de `grass_base_color`, `grass_tip_color`, `voronoi_tint_a` y `voronoi_tint_b` del preset sin recalcularlos.
- **RN-05 (Presets Iniciales)**: Se incluyen 3 presets `.tres` listos para probar: `voronoi_yellow_green.tres`, `cozy_toon_vibrant.tres` y `autumn_warm.tres`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Aplicar un preset `.tres` actualiza el follaje y el terreno
- **Dado** un `TerrainFoliageManager` con `cozy_toon_enabled = true`.
- **Cuando** se asigna `voronoi_yellow_green.tres` a `color_preset`.
- **Entonces** `cozy_toon_enabled` pasa a `false`, `grass_base_color`, `grass_tip_color`, `voronoi_tint_a` y `voronoi_tint_b` toman los valores exactos del preset y `get_ground_parity_params()` refleja esos colores para `TerrainSplatManager`.

### Escenario 2: Exportar y guardar la configuración actual como preset
- **Dado** un `TerrainFoliageManager` con ajustes personalizados en el Inspector y `preset_save_name = "Mi Preset Bosque"`.
- **Cuando** se invoca `save_current_color_preset()`.
- **Entonces** `TerrainColorPresetCore` normaliza el nombre a `mi_preset_bosque.tres`, guarda el archivo en `res://assets/resources/terrain/presets/mi_preset_bosque.tres` y el recurso cargado reproduce exactamente los mismos colores y flags.

### Escenario 3: Presets iniciales cargan correctamente
- **Dado** los 3 archivos `.tres` en `res://assets/resources/terrain/presets/`.
- **Cuando** se cargan con `ResourceLoader.load(...)`.
- **Entonces** los 3 son instancias válidas de `TerrainColorPreset`.

## 4. Casos Borde y Manejo de Errores
- Si `color_preset` es `null`, no debe lanzar errores ni borrar la configuración actual del `TerrainFoliageManager`.
- Si `preset_save_name` está vacío o contiene caracteres inválidos (`..`, `/`, espacios), `TerrainColorPresetCore.sanitize_preset_filename()` lo normaliza a un identificador seguro con fallback `"custom_preset"`.

## 5. Fuera de Alcance (Out of Scope)
- Guardar tintas de capas de terreno de `TerrainSplatManager` (`layer_1_tint`, `layer_2_tint`, etc.) o configuración de iluminación solar (`DirectionalLight3D`).
- UI en runtime para cambiar presets durante la partida.
