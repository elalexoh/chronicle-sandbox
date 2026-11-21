# Hito 4: Jefe Gigante

- **Milestone**: `Hito 4: Jefe Gigante`
- **Objetivo**: Implementar el combate de cierre del Vertical Slice contra un Jefe Gigante (Golem/Coloso) con múltiples partes/puntos débiles y mecánicas que exijan combate físico, *Lift & Carry* y *Spell Stacking*.

## [H4-F00] Base Ya Implementada (Jefe Wyvern Dragon y HUD de Jefe/Jugador)
- **Labels**: `sdd:feature`, `area:adapters`
- **Descripción**: Primer jefe funcional (`WyvernBossCore` + `GodotWyvernBoss`), proyectiles, enrage, super armor y HUD de vida ya implementados como referencia técnica.
  - [x] `[H4-F00-T01]` `WyvernBossCore`, `GodotWyvernBoss`, `GodotBossHealthBar` y `GodotPlayerHealthHud` | `area:adapters` | Archivo: `game/src/core/boss/wyvern_boss_core.gd` | Verificar: `test_wyvern_boss.gd` en `.\test.cmd`

## [H4-F01] Arquitectura Multi-Parte y Fases del Jefe Gigante
- **Labels**: `sdd:feature`, `area:core`
- **Descripción**: Modelar el núcleo del Jefe Gigante con hitboxes independientes (armadura/núcleo/extremidades), fases de HP y estados de vulnerabilidad.
  - [ ] `[H4-F01-T01]` Implementar `GiantBossCore` con partes destruibles, umbrales de fase y ventana de aturdimiento (*stagger*) | `area:core` | Archivo: `game/src/core/boss/giant_boss_core.gd` | Verificar: Nuevo `test_giant_boss_core.gd` en `.\test.cmd`
  - [ ] `[H4-F01-T02]` Integrar vulnerabilidad especial a *Lift & Carry* (lanzar cristales/barriles explosivos) y *Spell Stacking* (Fira/Gravity) | `area:core` | Archivo: `game/src/core/boss/giant_boss_core.gd` | Verificar: Casos BDD de combinación en `test_giant_boss_core.gd`

## [H4-F02] Adaptador 3D, Arena de Jefe y Recompensa de Cierre
- **Labels**: `sdd:feature`, `area:adapters`
- **Descripción**: Conectar el modelo CC0 del Jefe Gigante con feedback retro NDS, cámara de jefe, barra de vida y portal de victoria.
  - [ ] `[H4-F02-T01]` Crear adaptador 3D `GodotGiantBoss` con shader retro NDS, telégrafos de ataque y hitstop/flash de daño | `area:adapters` | Archivo: `game/src/adapters/boss/godot_giant_boss.gd` | Verificar: Test de escena de jefe en `.\test.cmd`
  - [ ] `[H4-F02-T02]` Configurar arena del jefe, `GodotBossHealthBar`, drops épicos y `ReturnCrystalPortal` al completar el Vertical Slice | `area:scenes` | Archivo: `game/src/scenes/bosses/giant_boss_arena.tscn` | Verificar: `test_wyvern_boss.gd` (referencia) y nuevo test de arena jefe
