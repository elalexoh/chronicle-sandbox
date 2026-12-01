# Plan 124: Escala de Durazno en Config, Adaptador y Controlador

## Archivos Afectados
1. `game/src/core/character_visual_config.gd`:
   - Añadir `var durazno_model_scale: float = 0.68`.
2. `game/src/adapters/godot_character_visual_adapter.gd`:
   - Reemplazar `Vector3(0.55, 0.55, 0.55)` por `Vector3.ONE * _config.durazno_model_scale` en `_build_character_rig()`.
   - Añadir `set_durazno_model_scale(scale_val: float)` para actualización reactiva en vivo.
3. `game/src/adapters/godot_player_controller.gd`:
   - Exponer `@export_range(0.3, 1.5, 0.01) var durazno_model_scale: float = 0.68` en `@export_group("Character Model & Collider")`.
   - Sincronizar en `_sync_all_configs_from_exports()`.
4. `game/tests/unit/test_player_inspector_audit.gd`:
   - Añadir prueba de `durazno_model_scale` (valor por defecto `0.68` y propagación reactiva al modelo).
