# Tareas: Sistema de Audio Retro NDS (Mazmorra e Interacciones)

- **Spec**: `specs/200-sfx-audio-system/spec.md`
- **Plan**: `specs/200-sfx-audio-system/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Mocks
- [x] **T01**: Crear `game/src/core/audio/audio_port.gd` (`AudioPort`) y `game/src/core/audio/audio_catalog_core.gd` (`AudioCatalogCore`) con los 11 SFX de interacción y `bgm_dungeon`.
- [x] **T02**: Crear `game/tests/fakes/fake_audio_port.gd` (`FakeAudioPort`) para registrar llamadas SFX, BGM y volúmenes de buses.

## Fase 2: Implementación Core y Persistencia
- [x] **T03**: Crear `game/src/core/audio/audio_director_core.gd` (`AudioDirectorCore`) con cooldown por ID, variación de pitch, estado de BGM continuo y conversión porcentaje ↔ dB.
- [x] **T04**: Extender `game/src/core/player/player_session_core.gd` con getters/setters de volumen (`Master`, `SFX`, `BGM`).

## Fase 3: Adaptador Godot, Buses, Assets y Menú
- [x] **T05**: Crear `game/default_bus_layout.tres` (buses `Master`, `SFX`, `BGM`), copiar `BGM12dungeon1.wav` a `game/assets/audio/bgm/BGM12dungeon1.wav` y crear `game/src/adapters/audio/godot_audio_adapter.gd` (pool 2D de 16 voces SFX + 1 BGM + *no-op* seguro ante archivos faltantes).
- [x] **T06**: Integrar `GodotAudioAdapter` y `AudioDirectorCore` en `game/src/adapters/level/godot_level_gameplay_bootstrap.gd` y añadir controles de volumen `Master`, `SFX` y `BGM` en `game/src/adapters/ui/godot_pause_menu_host.gd`.

## Fase 4: Cableado de Mazmorra e Interacciones
- [x] **T07**: Conectar `GodotPuzzleOrchestrator` (`game/src/adapters/interaction/godot_puzzle_orchestrator.gd`) para emitir SFX de Lift & Carry, cajas, placas, receptores elementales, fuente nácar y apertura de rejas.
- [x] **T08**: Conectar `PocDungeonLevel` (`game/levels/poc_dungeon/poc_dungeon_level.gd`) para reproducir `bgm_dungeon` y emitir SFX de portal, diálogo y loot.

## Fase 5: Pruebas Unitarias y Documentación
- [x] **T09**: Crear `game/tests/unit/test_audio_system_core.gd` cubriendo catálogo, pitch, cooldown, continuidad de BGM, conversión dB y persistencia en `PlayerSessionCore`.
- [x] **T10**: Ejecutar `.\test.cmd` completo (verificando todos los tests en verde) y actualizar la Matriz Canónica $O(1)$ en `docs/contexto_proyecto.md`.
