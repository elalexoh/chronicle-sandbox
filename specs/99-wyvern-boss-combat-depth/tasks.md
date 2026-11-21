# Tareas: Profundidad de Combate del Wyvern (Repertorio, Enrage, Telegrafía, Stagger y HUD de Jugador)

- **Spec**: `specs/99-wyvern-boss-combat-depth/spec.md`
- **Plan**: `specs/99-wyvern-boss-combat-depth/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Núcleo de IA, Combate y Cámara (`src/core/`)
- [x] **T01**: Ampliar `EnemyAIConfig` y `EnemyAICore` con `AttackPattern` (`FRONT_BITE`, `TAIL_SWEEP`, `FIRE_BREATH`), estado `STAGGERED`, combo en `is_enraged` y emisión de `spawn_projectile`.
- [x] **T02**: Ampliar `CombatTargetCore`, `CombatResolverCore` y `MagicCasterCore` con `incoming_damage_multiplier` y `mark_heavy_hit()` / `consume_heavy_hit()` para Ataque Cargado y Magia.
- [x] **T03**: Actualizar `WyvernBossCore` para activar `is_enraged` al `< 50% HP`, entrar en `STAGGERED` (`1.5x` daño recibido) ante golpes pesados y limpiar ambos en `reset_boss()`.
- [x] **T04**: Añadir `trigger_shake()` y `step_shake()` en `FollowCameraCore` y aplicarlo en `GodotFollowCameraAdapter` (grupo `"follow_camera"`).

## Fase 2: Adaptadores 3D y HUD (`src/adapters/`)
- [x] **T05**: Crear `game/src/adapters/boss/godot_wyvern_projectile.gd` (`GodotWyvernProjectile`) para el proyectil de fuego a distancia.
- [x] **T06**: Crear `game/src/adapters/ui/godot_player_health_hud.gd` (`GodotPlayerHealthHud`) e integrarlo en `GodotPlayerController` junto con el disparo de *Camera Shake* en `receive_enemy_hit()`.
- [x] **T07**: Actualizar `GodotWyvernBoss` con `@export` de repertorio/enrage/stagger, `TelegraphDecal` en el suelo durante `WINDUP`, spawn de `GodotWyvernProjectile` y feedback visual `[ENRAGE]` / `[ATURDIDO!]`.

## Fase 3: Pruebas Unitarias y Cierre
- [x] **T08**: Ampliar `test_enemy_ai_core.gd` y `test_wyvern_boss.gd` cubriendo los 3 patrones, Enrage `< 50%`, Stagger `1.5x`, proyectil, HUD de jugador y Camera Shake.
- [x] **T09**: Ejecutar `.\test.cmd` y actualizar `docs/contexto_proyecto.md` y estado de `spec.md`.
