# Tareas: Orquestador Universal de Nivel (Scene-Agnostic + Editor-First)

- **Spec**: `specs/122-universal-level-gameplay-orchestrator/spec.md`
- **Plan**: `specs/122-universal-level-gameplay-orchestrator/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Encapsulación Core y SSOT
- [x] **T01**: Añadir setters públicos en `game/src/core/ui/start_menu_core.gd` y actualizar `PlayerSessionCore.apply_to_start_menu()` en `game/src/core/player/player_session_core.gd`.
- [x] **T02**: Centralizar constantes `SCENE_*` en `game/src/core/player/player_session_core.gd` como SSOT.

## Fase 2: Orquestadores Universales (`GodotPauseMenuHost` y `GodotLevelGameplayBootstrap`)
- [x] **T03**: Crear `game/src/adapters/ui/godot_pause_menu_host.gd` con panel uniforme `680×420`, integración FF/Config y aplicación real de escala de pixelado.
- [x] **T04**: Crear `game/src/adapters/level/godot_level_gameplay_bootstrap.gd` orquestando Party (`PartyRosterCore` + `rebind_active_player`), Magia, Menú de Pausa, Transición y `_unhandled_input()`.

## Fase 3: Migración de Niveles, `boot_selector.gd` y Guardas `@tool`
- [x] **T05**: Migrar `tutorial_level.gd`, `hub_level.gd` y `hub_town_prototype.gd` (añadir `@tool`, quitar `_player.setup(...)`, añadir guardas `Engine.is_editor_hint()`).
- [x] **T06**: Migrar `forest_level.gd` (retirar catálogo obsoleto, guarda `@tool`), `poc_sandbox.gd` (quitar `_player.setup(...)`, usar `PartyRosterCore`) y `main.gd` (quitar doble `poll_frame()`, guarda `@tool`).
- [x] **T07**: Actualizar `animation_showroom_level.gd` (retirar modelos obsoletos), `boot_selector.gd` (Tutorial → `tutorial_level.tscn`, foco completo) y `godot_chronicle_prop.gd` (guarda `@tool`).

## Fase 4: Pruebas Unitarias, Regresión y Documentación
- [x] **T08**: Crear `game/tests/unit/test_universal_level_bootstrap.gd` validando setters, `680×420`, pixelado real, `rebind_active_player` y `boot_selector`.
- [x] **T09**: Ejecutar `.\test.cmd` completo en verde (`517/517` exitosos, `0` fallidos, `0` `Parse Error`, `0` `SCRIPT ERROR`) y actualizar `docs/contexto_proyecto.md`.
