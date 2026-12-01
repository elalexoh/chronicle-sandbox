# Tareas: Estabilización de Runner Headless y Limpieza de Errores de Runtime

- **Spec**: `specs/121-headless-test-runner-and-error-cleanup/spec.md`
- **Plan**: `specs/121-headless-test-runner-and-error-cleanup/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Endurecimiento del Runner y Limpieza de Script
- [x] **T01**: Endurecer `game/tests/run_tests.gd` para fallar ante scripts no compilables (`not script.can_instantiate()`) y suites con `0` métodos `test_*` ejecutados.
- [x] **T02**: Actualizar `test.cmd` para usar log temporal único (`%RANDOM%`), mostrar fugas `ObjectDB`/`RID` sin censura y fallar el exit code si detecta `Parse Error` o `SCRIPT ERROR`.
- [x] **T03**: Eliminar el archivo huérfano `game/tests/unit/test_demo_forest_scene.gd.uid`.

## Fase 2: Corrección de `Parse Error` y `SCRIPT ERROR` Existentes
- [x] **T04**: Corregir el sombreado de variable `player_ctrl` en `game/src/scenes/main.gd` (`Parse Error`).
- [x] **T05**: Corregir las llamadas a `apply_animation_state()` y configuración de Durazno en `game/tests/unit/test_modular_weapon_attachment.gd` para que toda su suite compile y pase.
- [x] **T06**: Corregir los `SCRIPT ERROR` y fallos ocultos en `test_jump_attack_arc_and_flat_impacts.gd`, `test_jump_attack_landing_feedback.gd`, `test_jump_attack_slash_arc.gd`, `test_magic_grass_interaction.gd`, `test_surface_impact_reactions.gd`, `test_universal_magic_orchestrator.gd` y `test_poc_sandbox.gd` (además de preservar inercia horizontal durante *hangtime* en `godot_player_controller.gd`).

## Fase 3: Guardas `is_inside_tree()` y Material Nulo en Adaptadores y Niveles
- [x] **T07**: Añadir guardas `is_inside_tree()` en `game/src/adapters/godot_character_visual_adapter.gd` (`trigger_grass_wind_gust`, `emit_slash_sparks`).
- [x] **T08**: Añadir guardas `is_inside_tree()` en `godot_combat_arena_adapter.gd`, `godot_party_orchestrator.gd`, `godot_player_controller.gd`, `godot_follow_camera_adapter.gd` y `hub_town_prototype.gd`.

## Fase 4: Verificación Integral y Documentación Viva
- [x] **T09**: Ejecutar `.\test.cmd` (`513/513` exitosos, `0` fallidos, `0` `Parse Error`, `0` `SCRIPT ERROR`) y actualizar `docs/contexto_proyecto.md`.
