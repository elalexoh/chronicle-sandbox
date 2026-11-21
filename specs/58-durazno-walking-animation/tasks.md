# Tareas: Animación de Caminar de Durazno y Soporte de Locomoción

- **Spec**: `specs/58-durazno-walking-animation/spec.md`
- **Plan**: `specs/58-durazno-walking-animation/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Contratos y Configuración Core
- [x] **T01**: Extender `CharacterVisualConfig` en `game/src/core/character_visual_config.gd` incorporando la constante `STATE_WALK: String = "WALK"` y las rutas canónicas del modelo y animación de Durazno (`durazno_model_resource_path`, `durazno_walk_animation_path`).
- [x] **T02**: Crear la suite de pruebas unitarias en `game/tests/unit/test_durazno_walking_animation.gd` validando contratos de `STATE_WALK`, candidatos de `_resolve_clip_name` y resiliencia ante clips nulos.

## Fase 2: Adaptador Visual y Extracción Mixamo
- [x] **T03**: Implementar en `GodotCharacterVisualAdapter` (`game/src/adapters/godot_character_visual_adapter.gd`) la función de extracción e inyección de la animación Mixamo desde `Durazno_Walking.fbx` en `_load_external_animations_if_present()`, configurando `loop_mode = LOOP_LINEAR` y registrando `"Durazno_Walking"` / `"Walk"`.
- [x] **T04**: Actualizar `_resolve_clip_name()` en `GodotCharacterVisualAdapter` para soportar `STATE_WALK` y resolver prioritariamente `"Durazno_Walking"` cuando esté disponible.

## Fase 3: Showroom e Integración Jugable
- [x] **T05**: Integrar el botón `🚶 Caminar (Walk)` y acción en `AnimationShowroomLevel` (`game/src/scenes/showroom/animation_showroom_level.gd`), permitiendo probar la animación en el sitio con rotación orbital 360°, zoom y slow-motion.
- [x] **T06**: Habilitar en `GodotPlayerController` (`game/src/adapters/godot_player_controller.gd`) la selección o cambio al avatar de Durazno para probar la locomoción y caminata directamente en las escenas de nivel (`forest_level.tscn` / `inicio_level.tscn`).

## Fase 4: Verificación Automatizada y Documentación
- [x] **T07**: Ejecutar la suite completa de pruebas unitarias headless con `.\test.cmd`, garantizando 100% de tests en verde con cero fugas de memoria.
- [x] **T08**: Actualizar `docs/contexto_proyecto.md` registrando la especificación 58 en el historial y la Matriz Canónica de Navegación Rápida.
