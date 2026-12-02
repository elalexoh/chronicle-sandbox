# Tareas: 15 FPS Stepped Configurable, Toggle de Player 2 y Backup de Durazno

- **Spec**: `specs/136-configurable-15fps-player2-toggle-and-backup/spec.md`
- **Plan**: `specs/136-configurable-15fps-player2-toggle-and-backup/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Backup de Durazno
- [x] **T01**: Copiar `game/assets/models/characters/durazno/*` hacia `archive/backup_durazno/`.

## Fase 2: 15 FPS Stepped Configurable en Runtime
- [x] **T02**: Habilitar cuantización stepped en runtime dentro de `GodotCharacterVisualAdapter` cuando `_config.animation_fps <= 15.5`.

## Fase 3: Toggle Aliado IA (Player 2) Desactivado por Defecto
- [x] **T03**: Añadir estado `ally_enabled` (default `false`) en `PlayerSessionCore` y `StartMenuCore`.
- [x] **T04**: Añadir fila `"Aliado IA (Player 2)"` en `GodotPauseMenuHost`, implementar `set_ally_enabled()` en `GodotPartyOrchestrator` y conectarlo en `GodotLevelGameplayBootstrap`.

## Fase 4: Pruebas, Documentación y Cierre Gitflow
- [x] **T05**: Crear `game/tests/unit/test_15fps_and_player2_toggle.gd` y ejecutar `.\test.cmd`.
- [x] **T06**: Actualizar `docs/contexto_proyecto.md`, marcar `spec.md` como `Completado` y cerrar con `.\gitflow.cmd feature finish 136-configurable-15fps-player2-toggle-and-backup`.
