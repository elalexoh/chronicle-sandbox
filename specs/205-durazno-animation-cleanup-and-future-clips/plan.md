# Plan Técnico: Limpieza de Animaciones de Durazno e Integración de Clips Futuros

- **Spec Asociada**: `specs/205-durazno-animation-cleanup-and-future-clips/spec.md`
- **Fecha**: 2026-12-12

## 1. Arquitectura y Diseño de Solución

1. **Limpieza Model-First en Blender (`blender/` → `durazno_lowpoly.glb`):**
   - **Maestro (`blender/durazno_master.blend`):** mediante script Python en Blender 5.2, eliminar la acción y track NLA duplicado `Durazno_Idle_Pack`, guardar `durazno_master.blend` y re-exportar `game/assets/models/characters/durazno/durazno_lowpoly.glb` conservando los 16 clips útiles, escala `1.0` y pies en `Y=0`.
   - **Workspace unificado (`blender/durazno_animations.blend`):** crear/guardar este archivo dentro del repositorio a partir del `.blend` fuente actual, eliminando `Armature_PropA_Ref`, las 9 mallas `*_PropA_Ref`, todas las acciones `PropA_*`, `DD_*` y `Durazno_Idle_Pack`, y purgar bloques huérfanos. Eliminar los `.blend` duplicados `blender/durazno_daggers_combo_proposals.blend*` y `blender/durazno_daggers_DD_actual.blend*`.
   - **Limpieza en Godot (`game/assets/models/characters/durazno/`):** actualizar `forest_level.gd`, `animation_showroom_level.gd` y `animation_showroom_level.tscn` a `durazno_lowpoly.glb` y eliminar los archivos obsoletos (`durazno_animations.glb`, `durazno_lowpoly.fbx` + `_0/_1/_2.png`, `durazno_lowpoly_nohair.*` + sus PNG, `Durazno_Walking.fbx` + `_0/_1.png`, `Durazno_Breathing_Idle.fbx` + `_0/_1.png`, y sus `.import`). Mantener intactos `archive/backup_durazno/`, `durazno_lowpoly.glb`, `durazno_animations.fbx` y `durazno_combo_v2.glb`.

2. **Núcleo Puro (`game/src/core/`):**
   - `CharacterVisualConfig`: declarar `STATE_CAST_RELEASE`, `STATE_CARRY_IDLE`, `STATE_LIFT_THROW`, `STATE_HURT`, `STATE_DEATH` y las duraciones configurables (`cast_release_duration_sec`, `lift_throw_duration_sec`, `death_solo_sequence_sec`). Limpiar `durazno_walk_animation_path` y `durazno_idle_animation_path` para no referenciar FBX eliminados.
   - `CharacterVisualCore`: añadir temporizadores y métodos puros `trigger_cast_release()`, `trigger_lift_throw()`, `trigger_death_sequence(persistent: bool)`, `clear_death_sequence()` y parámetros `is_hurt: bool = false`, `is_defeated: bool = false`, `is_carrying: bool = false` en `update_visuals(...)` (manteniendo valores por defecto retrocompatibles para no romper llamadas/tests existentes).
   - `MagicCasterCore`: añadir `_cast_release_triggered: bool` en `_release_and_cast_spell(...)` y `consume_cast_release_trigger() -> bool`.

3. **Adaptadores y Escenas (`game/src/adapters/` & `game/levels/`):**
   - `GodotCharacterVisualAdapter`: ampliar `_resolve_clip_name(...)` para los 5 nuevos estados (`Durazno_Cast_Release`, `Durazno_Lift_Carry_Idle`, `Durazno_Lift_Throw`, `Durazno_Hurt`, `Durazno_Death`) con `LOOP_NONE` en one-shots y reproducción continua a 60 Hz en `_apply_gltf_animation(...)`.
   - `GodotPlayerController`:
     - Consumir `_magic_caster_core.consume_cast_release_trigger()` en `step_physics(...)` → `_visual_core.trigger_cast_release()`.
     - En `receive_enemy_hit(...)`, al derrotar (`defeated == true`), invocar `_visual_core.trigger_death_sequence(not bool(res.get("auto_revived", false)))`.
     - Exponer `trigger_lift_throw_animation()` (invocado desde `GodotPuzzleOrchestrator` al soltar/lanzar objeto cargado) y pasar `is_player_stunned()`, `not is_player_alive()` y `_is_carrying_object` a `_visual_core.update_visuals(...)`.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `blender/durazno_master.blend` + `game/assets/models/characters/durazno/durazno_lowpoly.glb` | Modificar | Purgar `Durazno_Idle_Pack` y re-exportar el `.glb` limpio (16 clips). |
| `blender/durazno_animations.blend` | Crear | Workspace unificado sin Propuesta A ni `DD_*` para Spec 204. |
| `blender/durazno_daggers_*.blend*` y assets obsoletos en `game/assets/models/characters/durazno/` | Eliminar | Limpiar duplicados y FBX/GLB viejos sin tocar `archive/backup_durazno/` ni `durazno_animations.fbx`. |
| `game/levels/forest/forest_level.gd`, `game/src/scenes/showroom/animation_showroom_level.gd`, `.tscn` | Modificar | Redirigir rutas residuales de `Durazno_Walking.fbx` a `durazno_lowpoly.glb`. |
| `game/src/core/character_visual_config.gd` | Modificar | Constantes de los 5 nuevos estados, duraciones configurables y limpieza de rutas FBX obsoletas. |
| `game/src/core/character_visual_core.gd` | Modificar | Lógica pura de prioridad, temporizadores one-shot (`CAST_RELEASE`, `LIFT_THROW`, `DEATH`) y estados `HURT`/`CARRY_IDLE`. |
| `game/src/core/magic/magic_caster_core.gd` | Modificar | Exponer `consume_cast_release_trigger()` al liberar hechizos. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Resolver y reproducir los 5 clips (`Durazno_Cast_Release`, `Durazno_Lift_Carry_Idle`, `Durazno_Lift_Throw`, `Durazno_Hurt`, `Durazno_Death`). |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Conectar triggers de magia, lanzamiento, stun y derrota con `_visual_core`. |
| `game/src/adapters/interaction/godot_puzzle_orchestrator.gd` | Modificar | Invocar `trigger_lift_throw_animation()` al lanzar un carryable. |
| `game/tests/unit/test_durazno_animations_integration.gd` | Crear | Tests unitarios con Fakes para limpieza, `CharacterVisualCore`, `MagicCasterCore` y carga/resolución en `GodotCharacterVisualAdapter`. |
| `docs/contexto_proyecto.md` | Modificar | Registrar `test_durazno_animations_integration.gd` y actualizar nota de `durazno_animations.blend` si aplica. |

## 3. Contratos, Modelos e Interfaces

```gdscript
# CharacterVisualConfig:
const STATE_CAST_RELEASE: String = "CAST_RELEASE"
const STATE_CARRY_IDLE: String = "CARRY_IDLE"
const STATE_LIFT_THROW: String = "LIFT_THROW"
const STATE_HURT: String = "HURT"
const STATE_DEATH: String = "DEATH"
var cast_release_duration_sec: float = 0.35
var lift_throw_duration_sec: float = 0.40
var death_solo_sequence_sec: float = 0.85

# CharacterVisualCore:
func trigger_cast_release() -> void
func trigger_lift_throw() -> void
func trigger_death_sequence(persistent: bool = false) -> void
func clear_death_sequence() -> void
func update_visuals(
	is_on_floor: bool,
	horizontal_speed: float,
	is_holding_stance: bool,
	player_y: float,
	ground_y: float,
	delta: float,
	combat_state: String = STATE_IDLE,
	is_hitstopped: bool = false,
	is_hurt: bool = false,
	is_defeated: bool = false,
	is_carrying: bool = false
) -> void

# MagicCasterCore:
func consume_cast_release_trigger() -> bool
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Fakes / Dobles de prueba:** reutilizar `FakeCharacterVisual` (o mock implementando `CharacterVisualPort`) y `FakePlayerInput` en `game/tests/fakes/` para aislar `CharacterVisualCore` y `MagicCasterCore` sin `SceneTree`.
- **Pruebas unitarias (`test_durazno_animations_integration.gd`):**
  1. Verificación de backups intactos (`archive/backup_durazno/`, `durazno_lowpoly.glb`, `durazno_animations.fbx`) y eliminación de archivos obsoletos/duplicados.
  2. Verificación de que `durazno_lowpoly.glb` contiene `Durazno_Cast_Release`, `Durazno_Lift_Carry_Idle`, `Durazno_Lift_Throw`, `Durazno_Hurt`, `Durazno_Death` y NO contiene `Durazno_Idle_Pack`.
  3. Prioridad y temporizadores en `CharacterVisualCore` (`DEATH > HURT > CAST_RELEASE / LIFT_THROW > CARRY_IDLE > LOCOMOTION`, persistente vs secuencia breve solo).
  4. `MagicCasterCore.consume_cast_release_trigger()` se activa al soltar hechizo y se limpia tras consumirse.
  5. `GodotCharacterVisualAdapter` resuelve y reproduce los 5 clips nuevos sin errores ni regresiones en `Kenney` / `Annia`.
- **Suite completa:** ejecutar `.\test.cmd` con 0 fallidos.

## 5. Riesgos y Consideraciones Técnicas
- **Working tree previo en `development`:** antes de ejecutar `.\gitflow.cmd feature start`, preservar/manejar limpiamente los archivos ya modificados en el workspace (`player_character.tscn` y `.import` previos) sin contaminar esta feature.
- **Re-exportación de `durazno_lowpoly.glb`:** verificar en Blender y Godot headless que las rutas de huesos, escala `1.0` y materiales/texturas de `durazno_lowpoly.glb` se mantienen idénticos tras purgar `Durazno_Idle_Pack`.
- **Retrocompatibilidad de firma en `update_visuals`:** los 3 parámetros nuevos (`is_hurt`, `is_defeated`, `is_carrying`) llevan valores por defecto `false` para no romper ninguna llamada o test existente.
