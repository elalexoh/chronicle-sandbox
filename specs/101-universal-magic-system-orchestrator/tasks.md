# Tareas: Orquestador Universal de Magia y VFX Prototipo Configurable

- **Spec**: `specs/101-universal-magic-system-orchestrator/spec.md`
- **Plan**: `specs/101-universal-magic-system-orchestrator/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Estilo de Explosión Configurable en Visual Adapter
- [x] **T01**: Añadir `MagicExplosionStyle` (`PROTOTYPE_WHITE_AURA`, `VOLUMETRIC_BURST`) y el VFX circular blanco animado en el piso en `game/src/adapters/godot_magic_visual_adapter.gd`, conservando `VOLUMETRIC_BURST`.

## Fase 2: Orquestador Universal de Magia
- [x] **T02**: Crear `game/src/adapters/magic/godot_magic_system_orchestrator.gd` encapsulando `MagicCasterCore`, `GodotMagicVisualAdapter`, `magic_enabled`, `explosion_style`, `sync_visuals(delta)`, atajo de visibilidad y hook `get_magic_rings_shader_data()`.

## Fase 3: Integración en Todos los Mapas
- [x] **T03**: Integrar `GodotMagicSystemOrchestrator` en `forest_level.gd` y `tutorial_level.gd` manteniendo sus getters públicos (`get_magic_caster_core`, `get_magic_visual_adapter`) y hook de pasto en `forest_level.gd`.
- [x] **T04**: Integrar `GodotMagicSystemOrchestrator` en `hub_town_prototype.gd`, `animation_showroom_level.gd` (`magic_enabled = true`) y `hub_level.gd` (`magic_enabled = false`).

## Fase 4: Pruebas Unitarias, Verificación y Documentación
- [x] **T05**: Crear `game/tests/unit/test_universal_magic_orchestrator.gd` con `FakePlayerInput` cubriendo RN-01, RN-02, RN-03 y RN-04.
- [x] **T06**: Ejecutar `.\test.cmd` completo en verde y actualizar la Matriz Canónica en `docs/contexto_proyecto.md`.
