# Especificación: Editor-First (@tool/@export), Tests Faltantes y Matriz Canónica

- **ID**: `135-editor-first-tests-and-canonical-matrix`
- **Estado**: Completado
- **Fecha**: 2026-12-01

## 1. Objetivo y Resumen
Cerrar el Bloque 4 de la auditoría técnica:
1. Exponer los parámetros de `Shader Painterly (Durazno)` en `GodotPlayerController` (ya que hoy residen en `GodotCharacterVisualAdapter`, que es `RefCounted` e invisible en el Inspector) y añadir `@tool` + `@export_group` en `GodotMagicSystemOrchestrator`, `RetroVFXSprite3D`, `GodotPartyOrchestrator` y `GodotWyvernProjectile`.
2. Cubrir con pruebas unitarias los 5 módulos principales sin cobertura directa detectados en la auditoría: `GodotWyvernProjectile`, `GodotClockAdapter`, `GodotDialogueFloatingUI`, `GodotStageLoader` y `FoliageChunkData` (`save/load`).
3. Sincronizar al 100% la Matriz Canónica de `docs/contexto_proyecto.md` (añadir los 16 archivos de `core/` faltantes, corregir las 3 rutas desincronizadas y retirar la referencia inexistente a `test_editable_stage_maps.gd`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Shader Painterly en Inspector)**: `GodotPlayerController` expone `@export_group("Shader Painterly (Durazno)")` con `enable_painterly_shader`, `painterly_brush_scale`, `painterly_normal_strength`, `painterly_paint_variation`, `painterly_shadow_tint` y `painterly_lit_tint`, propagándolos reactivamente a `_visual_adapter` en editor y runtime.
- **RN-02 (`@tool` / `@export_group` en adaptadores)**: `GodotMagicSystemOrchestrator`, `RetroVFXSprite3D`, `GodotPartyOrchestrator` y `GodotWyvernProjectile` implementan `@tool` (con guardas `if Engine.is_editor_hint(): return` en `_process`/`_physics_process`) y `@export_group` organizados.
- **RN-03 (Cobertura de Tests Unitarios)**: Nueva suite `game/tests/unit/test_adapter_coverage_and_editor_exports.gd` cubriendo:
  - `GodotWyvernProjectile` (setup, movimiento, colisión con grupo `"player"` e integración).
  - `GodotClockAdapter` (lectura de tiempo real no negativo y cumplimiento de `ClockPort`).
  - `GodotDialogueFloatingUI` (`start_npc_dialogue`, manejo de input `KEY_DOWN`/`KEY_ENTER`, actualización por señales y cierre).
  - `GodotStageLoader` (`load_decor`, limpieza previa al recargar).
  - `FoliageChunkData` (serialización y deserialización / `save_foliage_data` y `load_foliage_data` en `TerrainFoliageManager`).
  - Propagación de `Shader Painterly` desde `GodotPlayerController` a `GodotCharacterVisualAdapter`.
- **RN-04 (Matriz Canónica Zero-Search)**: `docs/contexto_proyecto.md` incluye todos los módulos de `game/src/core/` (16 faltantes, incluyendo `global_camera_profile.gd` y los puertos `*_port.gd`), corrige `core/character_visual_*.gd`, `core/arena/tutorial_stage_director_core.gd` y elimina `test_editable_stage_maps.gd`.

## 3. Escenarios y Criterios de Aceptación
- **Escenario 1**: Al cambiar `enable_painterly_shader` o `painterly_brush_scale` en `GodotPlayerController`, `get_visual_adapter()` refleja exactamente los mismos valores.
- **Escenario 2**: Todos los tests nuevos y existentes pasan en `.\test.cmd` sin `Parse Error` ni `SCRIPT ERROR`.
- **Escenario 3**: La Matriz Canónica de `docs/contexto_proyecto.md` no contiene rutas inexistentes y mapea todos los archivos de `game/src/core/`.
