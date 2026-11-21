# Plan Técnico: Wyvern como Entidad Instanciable Universal y Base de Combate

- **Spec Asociada**: `specs/97-wyvern-instantiable-entity/spec.md`
- **Fecha**: 2026-11-19

## 1. Arquitectura y Diseño de Solución
La solución respeta estrictamente la arquitectura hexagonal (`Core` puro `RefCounted` vs `Adapters` Godot) y el principio **Editor-First & Scene-Agnostic**:

1. **Núcleo Puro (`WyvernBossCore` en `game/src/core/boss/wyvern_boss_core.gd`)**:
   - Clase `RefCounted` sin dependencias de `SceneTree`.
   - Compone un `CombatTargetCore` interno para reutilizar el sistema determinista de daño, defensa, `swing_id` deduplication, `hitstop`, parpadeo (`flash_frames`) y derrota (`is_defeated()`) de `CombatResolverCore`.
   - Implementa una máquina de estados base (`BossState.IDLE`, `BossState.DEAD`) y `tick(delta_sec: float)` a 60 Hz, dejando el contrato listo para incorporar estados futuros (`PATROL`, `CHASE`, `ATTACK`) sin romper los adaptadores.

2. **Adaptador Editor-Friendly (`GodotWyvernBoss` en `game/src/adapters/boss/godot_wyvern_boss.gd` y `wyvern_boss.tscn`)**:
   - Agrega `WyvernAnimation.IDLE` al enum y lo fija como valor por defecto (`0`).
   - Cuando `active_animation == WyvernAnimation.IDLE` y el `.glb` no posee un clip `"Idle"`, detiene el `AnimationPlayer` en su pose base de pie en lugar de reproducir `Walk` o `Death`. Cuando `active_animation == WyvernAnimation.DEATH`, reproduce `"Death"` sin bucle (`LOOP_NONE`).
   - Expone `@export_group("Combate y Jefe")` (`enable_combat`, `max_hp`, `defense`, `is_immortal`, `disable_collision_on_death`) para ajuste directo desde el Inspector.
   - En runtime (`if not Engine.is_editor_hint():`), instancia `WyvernBossCore`, actualiza `tick(delta)` en `_physics_process`, sincroniza el parpadeo de impacto y transiciona a `DEATH` + deshabilita el collider al morir.

3. **Preservación en `StageMapReader` y Registro en `GodotCombatArenaAdapter`**:
   - `GodotStageMapReader.read_stage()` recolectará cualquier nodo `GodotWyvernBoss` presente en un `StageMapRoot` (fuera de `Decor`/`LevelDecor`) y lo duplicará dentro de `decor_node` (mismo patrón usado actualmente para `CyclopsBlock` sueltos). De este modo, `GodotStageLoader.load_decor()` lo instancia automáticamente en el stage activo y `clear_decor()` lo limpia al cambiar de sala.
   - `GodotCombatArenaAdapter` incorporará `register_external_target(target: CombatTargetCore, host_node: Node3D = null)` para registrar entidades autónomas (como `GodotWyvernBoss`) en `_targets` sin generar un mesh genérico encima ni liberar el nodo externo al limpiar la arena.
   - `tutorial_level.gd` (y opcionalmente `forest_level.gd` si tiene arena de combate) descubrirá los `GodotWyvernBoss` activos tras cargar el stage y los registrará en `_combat_arena_adapter`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/boss/wyvern_boss_core.gd` | Crear | Lógica pura `RefCounted` del Wyvern: `BossState` (`IDLE`, `DEAD`), HP/combate vía `CombatTargetCore`, `tick(delta_sec)` extensible a futura IA. |
| `game/src/adapters/boss/godot_wyvern_boss.gd` | Modificar | Añadir `WyvernAnimation.IDLE` por defecto, pose de pie si falta `"Idle"`, `@export_group("Combate y Jefe")`, integración con `WyvernBossCore` y grupo `"wyvern_boss"`. |
| `game/src/scenes/bosses/wyvern_boss.tscn` | Modificar | Remover override `active_animation = 2` (`Death`) para usar `IDLE` (`0`) por defecto. |
| `game/src/adapters/stage_map/godot_stage_map_reader.gd` | Modificar | Detectar y preservar nodos `GodotWyvernBoss` sueltos dentro de `decor_node` al leer un `StageMapRoot`. |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Añadir `register_external_target(target, host_node)` para registrar jefes/entidades externas en combate y mostrar daño flotante sin duplicar mallas. |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Registrar los `GodotWyvernBoss` instanciados en el stage actual dentro de `_combat_arena_adapter` al iniciar y al cambiar de stage. |
| `game/tests/unit/test_wyvern_boss.gd` | Modificar | Ampliar tests unitarios: `IDLE` por defecto, pose de pie sin `"Idle"`, `WyvernBossCore`, daño/muerte, preservación en `GodotStageMapReader` y registro en `GodotCombatArenaAdapter`. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica (fila Wyvern) con `boss/wyvern_boss_core.gd` y registrar Spec 97. |

## 3. Contratos, Modelos e Interfaces

### `WyvernBossCore` (`game/src/core/boss/wyvern_boss_core.gd`)
```gdscript
class_name WyvernBossCore
extends RefCounted

enum BossState { IDLE, DEAD }

func _init(
	target_id: String = "wyvern_boss",
	display_name: String = "JEFE: WYVERN DRAGON",
	max_hp: int = 120,
	defense: int = 2,
	is_immortal: bool = false,
	spawn_position: Vector3 = Vector3.ZERO
) -> void

func get_state() -> BossState
func is_alive() -> bool
func get_combat_target() -> CombatTargetCore
func apply_damage(amount: int) -> int
func tick(delta_sec: float) -> bool ## Retorna true si cambió de estado en este tick
```

### `GodotWyvernBoss` (`game/src/adapters/boss/godot_wyvern_boss.gd`)
```gdscript
enum WyvernAnimation { IDLE, WALK, RUN, DEATH }
func get_boss_core() -> WyvernBossCore
func get_combat_target() -> CombatTargetCore
```

### `GodotCombatArenaAdapter` (`game/src/adapters/godot_combat_arena_adapter.gd`)
```gdscript
func register_external_target(target: CombatTargetCore, host_node: Node3D = null) -> void
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `FakeCombatFeedback` (ya existente en `game/tests/fakes/fake_combat_feedback.gd`) para probar `WyvernBossCore` + `CombatResolverCore` en modo headless sin `SceneTree`.
- **Casos de prueba unitarios** (en `game/tests/unit/test_wyvern_boss.gd` ejecutados vía `.\test.cmd`):
  1. `WyvernBossCore`: estado inicial `IDLE`, `is_alive() == true`, reducción de HP con `CombatResolverCore`, transición a `DEAD` al llegar a `0 HP` y retorno `true` en `tick()` al morir.
  2. `GodotWyvernBoss` animación `IDLE`: `active_animation` por defecto es `IDLE`, y si el `AnimationPlayer` no tiene `"Idle"`, no reproduce `Walk` ni `Death` (`is_playing() == false`).
  3. Preservación en `GodotStageMapReader`: al leer un `PackedScene` (`stage_01_movement.tscn` o escena sintética con `StageMapRoot` + `GodotWyvernBoss`), `take_decor(0)` contiene el nodo `GodotWyvernBoss` preservando posición y propiedades.
  4. Registro externo en `GodotCombatArenaAdapter`: `register_external_target` añade el `CombatTargetCore` a `get_targets()` y permite recibir daño sin crear un view duplicado ni fugas de memoria al liberar.
- **Verificación manual / integración**:
  - Ejecutar `.\test.cmd` verificando 100% de tests en verde y `0` fugas de memoria.
  - Verificar en `stage_01_movement.tscn` que el Wyvern aparece en el Stage 1 de la Mazmorra Tutorial en pose de pie y reacciona a los golpes.

## 5. Riesgos y Consideraciones Técnicas
- **Limpieza de memoria en `GodotStageMapReader`**: Al duplicar `GodotWyvernBoss` hacia `decor_node`, `GodotStageMapReader` debe asegurarse de no duplicar un nodo que ya sea hijo de `decor_node` y liberar correctamente `_decor_cache` al cambiar de stage.
- **Retrocompatibilidad con tests existentes**: En `test_wyvern_boss.gd`, la aserción previa esperaba `active_animation == WALK` por defecto; se actualizará para reflejar el nuevo estándar `WyvernAnimation.IDLE`.
