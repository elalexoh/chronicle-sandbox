# Tareas: Transición de Aterrizaje Cancelable (`STATE_LANDING`)

- **Spec**: `specs/92-jump-landing-animation-transition/spec.md`
- **Plan**: `specs/92-jump-landing-animation-transition/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Configuración y Lógica Core (`CharacterVisualConfig` & `CharacterVisualCore`)
- [x] **T01**: Añadir `STATE_LANDING` y los parámetros configurables (`landing_duration_sec`, `landing_blend_time`, `landing_clip_start_t`, `landing_clip_end_t`) en `game/src/core/character_visual_config.gd`.
- [x] **T02**: Implementar el estado transitorio cancelable `STATE_LANDING` en `game/src/core/character_visual_core.gd` (`JUMP_FALL -> LANDING -> IDLE`, cancelación inmediata ante movimiento/salto/magia/combate, y exclusión de `JUMP_ATTACK`).

## Fase 2: Adaptador Visual y Controlador Universal (`Editor-First`)
- [x] **T03**: Actualizar `game/src/adapters/godot_character_visual_adapter.gd` para extraer `Durazno_Land` / `Annia_Land` / `Land` desde `Jumping.fbx`, resolver `STATE_LANDING` en `_resolve_clip_name()`, y aplicar `landing_blend_time` al salir hacia `STATE_IDLE`.
- [x] **T04**: Exponer `landing_duration_sec` y `landing_blend_time` como `@export` en `game/src/adapters/godot_player_controller.gd` y propagarlos a `_visual_config`.

## Fase 3: Pruebas Unitarias, Verificación y Documentación
- [x] **T05**: Añadir pruebas unitarias en `game/tests/unit/test_durazno_transitions_and_landing.gd` usando `FakeCharacterVisual` y `GodotPlayerController` cubriendo RN-01 a RN-05.
- [x] **T06**: Ejecutar `.\test.cmd` verificando todas las suites y actualizar `docs/contexto_proyecto.md` y el estado de `specs/92-jump-landing-animation-transition/`.
