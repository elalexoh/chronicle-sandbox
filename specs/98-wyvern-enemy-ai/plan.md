# Plan Técnico: Comportamiento e IA Genérica de Enemigos y Ciclo de Combate del Wyvern

- **Spec Asociada**: `specs/98-wyvern-enemy-ai/spec.md`
- **Fecha**: 2026-11-19

## 1. Arquitectura y Diseño de Solución

Siguiendo la arquitectura hexagonal (`src/core/` `RefCounted` puro vs `src/adapters/` nodos Godot 4), la solución se divide en cuatro capas desacopladas:

1. **Núcleo Genérico de IA (`EnemyAIConfig` + `EnemyAICore`)**:
   - Ubicado en `game/src/core/enemy/`, libre de `SceneTree`.
   - Implementa la máquina de estados determinista a `60 Hz`: `IDLE`, `CHASE`, `WINDUP`, `ATTACK`, `RECOVER`, `RETURNING`, `DEAD`.
   - Calcula la orientación (`facing_rad`), la velocidad horizontal deseada (`desired_velocity_xz`), la ventana activa de hitbox frontal (`is_attack_hitbox_active()`, `get_attack_hitbox_center()`) y el identificador único por embestida (`attack_swing_id`) para garantizar como máximo 1 impacto por ataque.

2. **Composición en `WyvernBossCore`**:
   - `WyvernBossCore` compone `EnemyAICore` junto con `CombatTargetCore` (con `knockback_multiplier = 0.0` para super-armadura de jefe).
   - Mantiene `tick(delta_sec, step_combat_target)` 100% retrocompatible con Spec 97 y añade `tick_ai(delta_sec, player_pos, player_alive, step_combat_target)` + `consume_pending_death_drops()`.
   - Garantiza que la muerte (`HP == 0`) aborte instantáneamente `WINDUP`/`ATTACK` y pase a `DEAD`.

3. **Daño Real, Knockback e Invulnerabilidad en el Jugador**:
   - `ClavatStatsCore.take_damage(raw_damage, allow_lethal)` permite daño letal hasta `0 HP` cuando `allow_lethal = true` (conservando el clamp a `1` por defecto para no romper tests existentes).
   - `GodotPlayerController` se registra en el grupo `"player"` (para descubrimiento agnóstico a la escena), gestiona `i-frames` (`_invuln_timer_sec`), recibe daño/empuje vía `receive_enemy_hit(...)`, emite feedback visual de impacto y maneja la derrota (`0 HP`) de forma segura (respawn / restauración de HP sin colapsar la escena).

4. **Adaptador Universal `GodotWyvernBoss` e Integración de Recompensas/Retos**:
   - `GodotWyvernBoss` expone `@export_group("IA y Comportamiento")` en el Inspector y protege su ciclo de IA con `if not Engine.is_editor_hint():`.
   - Detecta automáticamente al jugador en cualquier escena (`get_tree().get_first_node_in_group("player")`), sincroniza animaciones (`Idle`, `Walk`, `Run`, `Death`), proyecta telegrafía visual durante `WINDUP` y aplica daño al jugador durante `ATTACK`.
   - Al morir, emite la señal `defeated` que `GodotCombatArenaAdapter` / niveles conectan con `LootSystemCore` (drops físicos de Guiles y Magicite) y con el contador de enemigos derrotados del Stage (`DEFEAT_ENEMIES`).

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/enemy/enemy_ai_config.gd` | Crear | Configuración tipada de radios, velocidades, tiempos de windup/ataque/cooldown y daño. |
| `game/src/core/enemy/enemy_ai_core.gd` | Crear | Máquina de estados pura de IA melee a 60 Hz (`IDLE/CHASE/WINDUP/ATTACK/RECOVER/RETURNING/DEAD`). |
| `game/src/core/boss/wyvern_boss_core.gd` | Modificar | Componer `EnemyAICore`, exponer `tick_ai(...)`, hitbox ofensivo y flag único de drops al morir. |
| `game/src/core/rpg/clavat_stats_core.gd` | Modificar | Añadir soporte `allow_lethal: bool = false` en `take_damage()`, `is_alive()` y `reset_full_hp()`. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Añadir grupo `"player"`, `receive_enemy_hit(...)` con i-frames/knockback, vínculo opcional a `ClavatStatsCore` y respawn seguro en `0 HP`. |
| `game/src/adapters/boss/godot_wyvern_boss.gd` | Modificar | Exponer `@export_group("IA y Comportamiento")`, ejecutar `tick_ai`, mover/rotar, telegrafiar `WINDUP`, golpear jugador, sincronizar barra de vida FFCC y emitir señal `defeated`. |
| `game/src/adapters/ui/godot_boss_health_bar.gd` | Crear | Barra de vida HUD estilo FFCC (top-center, marco oscuro con gemas laterales ámbar, fondo gris, relleno rojo carmesí) instanciable y agnóstica a la escena. |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Conectar `GodotWyvernBoss.defeated` con `LootSystemCore` (drops físicos) y conteo de bajas para `DEFEAT_ENEMIES`. |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Asegurar conexión de `ClavatStatsCore` / callback de respawn seguro con `GodotPlayerController` y conteo de Wyvern en `DEFEAT_ENEMIES`. |
| `game/tests/unit/test_enemy_ai_core.gd` | Crear | Pruebas unitarias puras de `EnemyAICore` (estados, aggro, windup, attack, recover, leash, muerte). |
| `game/tests/unit/test_wyvern_boss.gd` | Modificar | Ampliar pruebas de IA del Wyvern, super-armadura, daño real al jugador con i-frames y drops únicos al morir. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica (`EnemyAICore`, `EnemyAIConfig`) e historial de Spec 98 al finalizar. |

---

## 3. Contratos, Modelos e Interfaces

### `EnemyAIConfig` (`game/src/core/enemy/enemy_ai_config.gd`)
```gdscript
class_name EnemyAIConfig
extends RefCounted

var aggro_radius: float = 8.0
var leash_radius: float = 14.0
var attack_range: float = 2.4
var move_speed_mps: float = 2.8
var turn_speed_rad: float = 8.0
var windup_sec: float = 0.55
var attack_duration_sec: float = 0.30
var attack_lunge_speed_mps: float = 5.5
var attack_cooldown_sec: float = 1.10
var attack_reach: float = 1.8
var attack_hitbox_radius: float = 1.5
var attack_damage: int = 12
var knockback_speed_mps: float = 6.0
var spawn_return_tolerance: float = 0.35
```

### `EnemyAICore` (`game/src/core/enemy/enemy_ai_core.gd`)
- `enum AIState { IDLE, CHASE, WINDUP, ATTACK, RECOVER, RETURNING, DEAD }`
- `tick(delta_sec: float, player_pos: Vector3, player_alive: bool, is_alive: bool) -> Dictionary`
  - Retorna:
    - `"state": AIState`
    - `"state_changed": bool`
    - `"desired_velocity": Vector3` (XZ)
    - `"facing_rad": float`
    - `"hitbox_active": bool`
    - `"hitbox_center": Vector3`
    - `"hitbox_radius": float`
    - `"attack_swing_id": int`
    - `"attack_damage": int`
    - `"knockback_speed": float`

### `WyvernBossCore` (`game/src/core/boss/wyvern_boss_core.gd`)
- `tick_ai(delta_sec: float, player_pos: Vector3, player_alive: bool, step_combat_target: bool = false) -> Dictionary`
- `get_ai_core() -> EnemyAICore`
- `get_ai_state() -> EnemyAICore.AIState`
- `consume_pending_death_drops() -> bool`

### `GodotPlayerController` (`game/src/adapters/godot_player_controller.gd`)
- `bind_stats_core(stats: ClavatStatsCore) -> void`
- `receive_enemy_hit(raw_damage: int, knockback_dir: Vector3, knockback_speed: float, swing_id: int = -1, invuln_sec: float = 0.8) -> int`
- `is_invulnerable() -> bool`
- `is_player_alive() -> bool`

### `GodotWyvernBoss` (`game/src/adapters/boss/godot_wyvern_boss.gd`)
- Señal: `signal defeated(boss_node: GodotWyvernBoss, world_pos: Vector3, gil_amount: int, magicite_count: int)`
- `@export_group("IA y Comportamiento")`: `enable_ai`, `aggro_radius`, `leash_radius`, `attack_range`, `move_speed`, `attack_damage`, `windup_sec`, `attack_duration_sec`, `attack_cooldown_sec`, `drop_gil_amount`, `drop_magicite_count`.

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Mocks / Fakes requeridos**:
  - Se reutilizan `FakeCombatFeedback`, `FakeLootFeedback` y `FakePlayerInput` existentes en `game/tests/fakes/`.
  - `EnemyAICore` y `WyvernBossCore` se prueban de forma 100% determinista sin `SceneTree` inyectando posiciones de jugador y pasos `delta = 1.0 / 60.0`.
- **Casos de prueba unitarios (`test_enemy_ai_core.gd` y `test_wyvern_boss.gd`)**:
  1. **Detección y Persecución**: `IDLE -> CHASE` al entrar en `aggro_radius`, desplazamiento hacia el jugador y orientación.
  2. **Ciclo de Ataque Completo**: `CHASE -> WINDUP` (sin hitbox) -> `ATTACK` (hitbox activo con `attack_swing_id` único) -> `RECOVER` (hitbox inactivo) -> reevaluación.
  3. **Retorno por Leash**: Al superar `leash_radius`, transición a `RETURNING` hasta volver al spawn (`IDLE`).
  4. **Super-armadura del Wyvern**: Al recibir impacto del jugador durante `WINDUP` o `ATTACK`, `knockback` es `0` y el ataque no se cancela.
  5. **Daño Real al Jugador + i-frames**: `ClavatStatsCore.take_damage(dmg, true)` reduce HP hasta `0`; `GodotPlayerController.receive_enemy_hit(...)` ignora hits repetidos mientras dura la ventana de invulnerabilidad.
  6. **Muerte, Drops Únicos y Cancelación Post-Mortem**: Si muere durante `WINDUP`/`ATTACK`, pasa inmediatamente a `DEAD`, desactiva hitbox y `consume_pending_death_drops()` devuelve `true` exactamente una vez.
  7. **Toggle Editor-First (`enable_ai = false`)**: El Wyvern permanece estático en `IDLE` sin desplazamiento ni ataque.
- **Verificación en suite completa**:
  - Ejecución limpia mediante `.\test.cmd` tras cada bloque de implementación.

---

## 5. Riesgos y Consideraciones Técnicas

- **Retrocompatibilidad de `ClavatStatsCore.take_damage`**: Tests existentes podrían asumir que `take_damage` deja el HP mínimo en `1`. Se mantendrá `allow_lethal: bool = false` por defecto y se pasará `true` desde el combate enemigo para no romper pruebas previas.
- **Desplazamiento del `GodotWyvernBoss` sin atravesar muros**: Aunque la spec excluye `NavigationServer3D` complejo, el adaptador aplicará movimiento XZ respetando colisión física (o clamping al área válida cuando esté disponible) para evitar que atraviese paredes sólidas.
- **Muerte del Jugador en Escenas Libres**: Si un nivel no instancia explícitamente `ClavatStatsCore`, `GodotPlayerController` creará/mantendrá un `ClavatStatsCore` interno por defecto para que el daño real e invulnerabilidad funcionen siempre de forma agnóstica a la escena.
