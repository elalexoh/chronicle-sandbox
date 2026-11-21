# Tareas: Comportamiento e IA Genérica de Enemigos y Ciclo de Combate del Wyvern

- **Spec**: `specs/98-wyvern-enemy-ai/spec.md`
- **Plan**: `specs/98-wyvern-enemy-ai/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Contratos y Núcleo Genérico de IA (`src/core/enemy/`)
- [x] **T01**: Crear `game/src/core/enemy/enemy_ai_config.gd` (`EnemyAIConfig`) con parámetros tipados de detección (`aggro_radius`, `leash_radius`, `attack_range`), velocidades (`move_speed_mps`, `turn_speed_rad`, `attack_lunge_speed_mps`), tiempos (`windup_sec`, `attack_duration_sec`, `attack_cooldown_sec`) y combate (`attack_reach`, `attack_hitbox_radius`, `attack_damage`, `knockback_speed_mps`).
- [x] **T02**: Crear `game/src/core/enemy/enemy_ai_core.gd` (`EnemyAICore`) con máquina de estados determinista a 60 Hz (`IDLE`, `CHASE`, `WINDUP`, `ATTACK`, `RECOVER`, `RETURNING`, `DEAD`), cálculo de orientación/velocidad XZ, hitbox frontal único por `attack_swing_id` y cancelación inmediata al morir.

## Fase 2: Integración en `WyvernBossCore` y Salud Letal del Jugador
- [x] **T03**: Actualizar `game/src/core/boss/wyvern_boss_core.gd` (`WyvernBossCore`) para componer `EnemyAICore`, exponer `tick_ai(...)`, `get_ai_core()`, `get_ai_state()` y `consume_pending_death_drops()`, conservando retrocompatibilidad con `tick(...)` y super-armadura (`knockback_multiplier = 0.0`).
- [x] **T04**: Actualizar `game/src/core/rpg/clavat_stats_core.gd` (`ClavatStatsCore`) añadiendo `allow_lethal: bool = false` a `take_damage()`, `is_alive()` y `reset_full_hp()` sin romper tests existentes.

## Fase 3: Adaptadores Godot 4 (`GodotPlayerController`, `GodotWyvernBoss`, Arena y Tutorial)
- [x] **T05**: Actualizar `game/src/adapters/godot_player_controller.gd` para registrar al jugador en el grupo `"player"`, vincular `ClavatStatsCore` (propio o inyectado), implementar `receive_enemy_hit(...)` con *i-frames*, *knockback* y parpadeo visual, y recuperación/respawn seguro al llegar a `0 HP`.
- [x] **T06**: Actualizar `game/src/adapters/boss/godot_wyvern_boss.gd` exponiendo `@export_group("IA y Comportamiento")` (`enable_ai`, radios, tiempos, daño y drops), ejecutando `tick_ai` en runtime (`not Engine.is_editor_hint()`), moviendo/rotando al Wyvern, aplicando telegrafía en `WINDUP`, impactando al jugador en `ATTACK` y emitiendo `defeated` al morir.
- [x] **T06b**: Crear `game/src/adapters/ui/godot_boss_health_bar.gd` (`GodotBossHealthBar`) con barra de vida estilo FFCC (top-center, marco oscuro con remates/gemas ámbar laterales, pista gris y relleno rojo carmesí) e integrarla automáticamente en `GodotWyvernBoss` (con `@export var show_boss_hp_bar: bool = true`) actualizando `current_hp / max_hp` y ocultándose al morir.
- [x] **T07**: Actualizar `game/src/adapters/godot_combat_arena_adapter.gd` y `game/levels/tutorial/tutorial_level.gd` para conectar `GodotWyvernBoss.defeated` con `LootSystemCore` (drops físicos) y el conteo de bajas en `DEFEAT_ENEMIES` (`StageChallengeEvaluatorCore`), además de vincular `ClavatStatsCore` en el nivel.

## Fase 4: Pruebas Unitarias, Verificación y Documentación
- [x] **T08**: Crear `game/tests/unit/test_enemy_ai_core.gd` cubriendo `IDLE -> CHASE -> WINDUP -> ATTACK -> RECOVER`, retorno por `leash_radius`, `attack_swing_id` único y cancelación inmediata en `DEAD`.
- [x] **T09**: Ampliar `game/tests/unit/test_wyvern_boss.gd` cubriendo IA del Wyvern, super-armadura, daño real al jugador con *i-frames*, barra de vida FFCC, `enable_ai = false` y emisión única de drops al morir (reutilizando `FakeCombatFeedback` y `FakeLootFeedback`).
- [x] **T10**: Ejecutar `.\test.cmd` verificando 100% de tests en verde sin fugas y actualizar `docs/contexto_proyecto.md` (Matriz Canónica e historial de Spec 98).
