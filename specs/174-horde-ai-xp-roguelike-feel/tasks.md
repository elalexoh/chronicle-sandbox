# Tareas: IA de Horda, Drops de XP/Fragmentos, Level-Up Roguelike y Game Feel

- **Spec**: `specs/102-horde-ai-xp-roguelike-feel/spec.md`
- **Plan**: `specs/102-horde-ai-xp-roguelike-feel/plan.md`

## Fase 1: Núcleo Puro
- [x] **T01**: Implementar `HordeSteeringCore` y `build_horde_ai_config()` en `EnemyBestiaryCatalog`.
- [x] **T02**: Ajustar densidad de horda (18–35 enemigos, lotes 2–4 cada 0.6s) en `MagicArenaWaveCore`.
- [x] **T03**: Implementar `SpellRoguelikeProgressionCore` (XP, niveles y 1 de 3 mejoras sobre `SpellDeckTuning`).

## Fase 2: Pruebas Unitarias
- [x] **T04**: Crear `game/tests/unit/test_horde_ai_and_xp_roguelike.gd`.

## Fase 3: Adaptadores, Drops XP, Level-Up UI y Game Feel
- [x] **T05**: Actualizar `GodotCombatArenaAdapter` (`suppress_standard_loot`, `spawn_horde_enemy`, steering y hitstop selectivo).
- [x] **T06**: Implementar `XpShardDrop3D`, `GodotRoguelikeLevelUpUI` e integrarlos en `test_arena.gd`.

## Fase 4: Verificación y Documentación
- [x] **T07**: Ejecutar `.\test.cmd` y actualizar `docs/contexto_proyecto.md`.
