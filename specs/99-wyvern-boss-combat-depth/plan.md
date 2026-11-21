# Plan Técnico: Profundidad de Combate del Wyvern (Repertorio, Enrage, Telegrafía, Stagger y HUD de Jugador)

- **Spec Asociada**: `specs/99-wyvern-boss-combat-depth/spec.md`
- **Fecha**: 2026-11-19

## 1. Arquitectura y Diseño de Solución

Se amplía la arquitectura hexagonal existente (`src/core/` `RefCounted` puro + `src/adapters/` Godot 4) manteniendo 100% de compatibilidad con Specs 97 y 98:

1. **Repertorio, Enrage y Stagger en `EnemyAIConfig` / `EnemyAICore`**:
   - Se añade `enum AttackPattern { FRONT_BITE, TAIL_SWEEP, FIRE_BREATH }` y el estado `AIState.STAGGERED`.
   - `EnemyAICore` selecciona el patrón según la posición relativa del jugador:
     - `TAIL_SWEEP` (360°) si el jugador está dentro de `tail_sweep_radius` fuera del cono frontal (`dot < 0.35`).
     - `FRONT_BITE` si está dentro de `attack_range`.
     - `FIRE_BREATH` si está entre `attack_range` y `ranged_attack_max_dist` con `ranged_cooldown <= 0`.
   - El estado de *Enrage* (`set_enraged(true)`) escala velocidad, reduce `windup_sec` y `attack_cooldown_sec`, y habilita combos de 2 ataques antes de `RECOVER`.
   - `trigger_stagger(duration_sec)` cancela cualquier `WINDUP`/`ATTACK`, entra en `STAGGERED` y suprime el hitbox ofensivo.

2. **Detección de Golpe Pesado y Multiplicador de Daño en `CombatTargetCore` + `WyvernBossCore`**:
   - `CombatTargetCore` incorpora `incoming_damage_multiplier` (por defecto `1.0`, `1.5` en `STAGGERED`) y bandera `consume_heavy_hit_flag()` marcada por `CombatResolverCore` en `STATE_CHARGE_RELEASE` y por `MagicCasterCore` en impactos mágicos.
   - `WyvernBossCore.tick_ai(...)` evalúa `< 50% HP` para activar `is_enraged`, consume `heavy_hit` para disparar `STAGGERED`, y devuelve todos los datos de patrón/proyectil al adaptador.

3. **Telegrafía en Suelo, Proyectil de Fuego, HUD de Jugador y Camera Shake**:
   - **`GodotWyvernBoss`**: Proyecta un `TelegraphDecal` (`MeshInstance3D` plano rojo translúcido en `y = 0.04`) durante `WINDUP` acorde al patrón (`FRONT_BITE`, `TAIL_SWEEP`, `FIRE_BREATH`) y lo oculta al salir de `WINDUP` o morir/resetear. Instancia `GodotWyvernProjectile` cuando `spawn_projectile` es verdadero.
   - **`GodotPlayerHealthHud`**: Barra de vida compacta estilo FFCC en esquina superior izquierda gestionada por `GodotPlayerController` (`show_player_hp_hud = true`).
   - **`FollowCameraCore` + `GodotFollowCameraAdapter`**: Añade `trigger_shake(intensity, duration)` y `step_shake(delta)` para sacudir brevemente la cámara cuando el jugador recibe daño.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/enemy/enemy_ai_config.gd` | Modificar | Añadir parámetros de `TAIL_SWEEP`, `FIRE_BREATH`, `ENRAGE` y `STAGGER`. |
| `game/src/core/enemy/enemy_ai_core.gd` | Modificar | Selección de `AttackPattern`, combo enrage, `STAGGERED`, hitbox 360° y evento `spawn_projectile`. |
| `game/src/core/combat/combat_target_core.gd` | Modificar | Añadir `incoming_damage_multiplier` y `mark_heavy_hit()` / `consume_heavy_hit()`. |
| `game/src/core/combat/combat_resolver_core.gd` | Modificar | Marcar `mark_heavy_hit()` en el target cuando el impacto proviene de `STATE_CHARGE_RELEASE`. |
| `game/src/core/magic/magic_caster_core.gd` | Modificar | Marcar `mark_heavy_hit()` en targets impactados por hechizos. |
| `game/src/core/boss/wyvern_boss_core.gd` | Modificar | Activar `is_enraged` al `< 50% HP`, procesar `consume_heavy_hit()` -> `STAGGERED` y resetear ambos en `reset_boss()`. |
| `game/src/core/camera/follow_camera_core.gd` | Modificar | Añadir `trigger_shake(intensity, duration)` y `step_shake(delta)`. |
| `game/src/adapters/camera/godot_follow_camera_adapter.gd` | Modificar | Registrar grupo `"follow_camera"` y aplicar el offset de `step_shake(delta)` a `Camera3D`. |
| `game/src/adapters/boss/godot_wyvern_projectile.gd` | Crear | Proyectil de fuego 3D ligero con colisión por proximidad al jugador y autodestrucción. |
| `game/src/adapters/ui/godot_player_health_hud.gd` | Crear | HUD compacto de vida del jugador (esquina superior izquierda) sincronizado con `ClavatStatsCore`. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Instanciar `GodotPlayerHealthHud` y disparar *Camera Shake* al recibir impacto enemigo. |
| `game/src/adapters/boss/godot_wyvern_boss.gd` | Modificar | Exponer nuevos `@export`, proyectar `TelegraphDecal`, instanciar `GodotWyvernProjectile` y mostrar `[ENRAGE]` / `[ATURDIDO!]`. |
| `game/tests/unit/test_enemy_ai_core.gd` | Modificar | Tests de `TAIL_SWEEP`, `FIRE_BREATH`, `ENRAGE` combo y `STAGGERED`. |
| `game/tests/unit/test_wyvern_boss.gd` | Modificar | Tests de `< 50%` Enrage, Stagger `1.5x` por Charge/Magia, HUD de jugador y Camera Shake. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica e historial con Spec 99. |

---

## 3. Estrategia de Pruebas y Mocks (Obligatorio)
- Pruebas unitarias puras en `test_enemy_ai_core.gd` y `test_wyvern_boss.gd` validando todas las transiciones (`TAIL_SWEEP`, `FIRE_BREATH`, `ENRAGE`, `STAGGERED` con multiplicador `1.5x`, `FollowCameraCore.step_shake`, `GodotPlayerHealthHud` y `TelegraphDecal`).
- Ejecución completa de `.\test.cmd` tras la implementación.
