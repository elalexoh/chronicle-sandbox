# Plan Técnico: Paquete Unificado de Juice en Puzzles e Interacción con Objetos

- **Spec Asociada**: `specs/200-puzzle-and-object-interaction-juice/spec.md`
- **Fecha**: 2026-12-09

## 1. Arquitectura y Diseño de Solución
Se mantiene estrictamente la separación **Clean Core (`src/core/`) vs Adaptadores (`src/adapters/`)**:
- **Core (`AudioCatalogCore`)**: únicamente declara los nuevos IDs de eventos SFX y sus parámetros (`path` fallback a `.wav` existentes, `cooldown_ms`, `pitch_min`, `pitch_max`, `volume_db`).
- **Adaptadores Universales**:
  - `GodotElementalReceptor`: añade estado de *reject shake*, `CPUParticles3D` de burst elemental/neutro, y tweens de *pop* / colapso protegidos con `is_inside_tree()`, además de parámetros `@export_group("Game Feel & VFX")` y `trigger_shake` vía grupo `"follow_camera"`.
  - `GodotPushableBox` y `GodotPushBoxOrchestrator`: añaden *squash* al enganchar (`trigger_grab_feedback`), *squash & stretch* en `trigger_snap_feedback()` y `trigger_land_feedback()`, tween de reaparición + SFX en `reset_all_boxes()`, y evento `sfx_box_snap` / `sfx_box_reset`.
  - `GodotPuzzleOrchestrator`: añade animación de hundimiento de `WeightSwitchMarker`, encaje/rotación suave de `KIND_CRYSTAL_KEY` en `CrystalPedestalMarker` con `sfx_pedestal_unlock` y partículas, y *squash & stretch* + polvo en `CarryableEntityCore` al levantar/aterrizar.
  - `GodotNacarFountain`: añade pulso de escala/brillo y `CPUParticles3D` al recargar.
- **Nivel `poc_dungeon_level.gd`**:
  - Anima apertura/cierre de `PocNorthGateVisual` (`Tween` + flash + `trigger_shake`), pop de `OptionalChest` + partículas, pop de `MagicHudPanel` al recargar en fuente, y fade corto (`~0.18s`) en `_transition_to_stage()` bloqueando input brevemente con `acquire_ui_block(&"stage_transition")`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/audio/audio_catalog_core.gd` | Modificar | Agregar `sfx_pedestal_unlock`, `sfx_obstacle_shatter`, `sfx_box_snap`, `sfx_box_reset`, `sfx_receptor_reject` y variar pitch en `sfx_plate_press` / `sfx_gate_open` |
| `game/src/adapters/interaction/godot_elemental_receptor.gd` | Modificar | Tweens de activación/colapso, partículas de burst, feedback de elemento incorrecto (`try_reject_spell`) y camera shake |
| `game/src/adapters/interaction/godot_pushable_box.gd` | Modificar | Squash & stretch en grab, snap y aterrizaje; tween de pop en reset; parámetros `@export` |
| `game/src/adapters/interaction/godot_push_box_orchestrator.gd` | Modificar | Disparar `trigger_grab_feedback`, `sfx_box_snap` y `sfx_box_reset` con `AudioDirectorCore` |
| `game/src/adapters/interaction/godot_puzzle_orchestrator.gd` | Modificar | Hundimiento de placas, encaje/rotación de cristal en pedestal, squash/polvo en cargables, rechazo elemental |
| `game/src/adapters/interaction/godot_nacar_fountain.gd` | Modificar | Pulso visual y partículas ascendentes al recargar |
| `game/levels/poc_dungeon/poc_dungeon_level.gd` | Modificar | Animación de puerta norte + camera shake, cofre opcional, pop de HUD mágico y fade en `_transition_to_stage` |
| `game/tests/unit/test_puzzle_interaction_juice.gd` | Crear | Pruebas unitarias headless para catálogo de audio, rechazo elemental y seguridad sin `SceneTree` de adaptadores |
| `docs/contexto_proyecto.md` | Modificar | Registrar `test_puzzle_interaction_juice.gd` en la Matriz Canónica |

## 3. Contratos, Modelos e Interfaces
- `AudioCatalogCore.SFX_DEFINITIONS`:
  - `sfx_pedestal_unlock` -> `sfx_receptor_activate.wav` (`pitch: 1.18 - 1.26`)
  - `sfx_obstacle_shatter` -> `sfx_gate_open.wav` (`pitch: 1.15 - 1.25`)
  - `sfx_box_snap` -> `sfx_plate_press.wav` (`pitch: 1.12 - 1.20`)
  - `sfx_box_reset` -> `sfx_portal_enter.wav` (`pitch: 1.10 - 1.20`)
  - `sfx_receptor_reject` -> `sfx_plate_release.wav` (`pitch: 0.72 - 0.80`)
- `GodotElementalReceptor.try_activate_by_spell(spell_pos, element, spell_radius)`: si está dentro del radio y `not is_activated()` pero el elemento no coincide, dispara `trigger_reject_feedback()` sin cambiar el estado lógico de `ElementalReceptorCore`.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes**: Uso de `AudioPort` fake o `AudioDirectorCore` headless y llamadas directas a adaptadores fuera de `SceneTree` para validar que ningún `Tween` o partícula rompe ejecución headless.
- **Pruebas unitarias (`test_puzzle_interaction_juice.gd`)**:
  1. Verificar que `AudioCatalogCore` contiene todos los nuevos SFX con rutas válidas existentes.
  2. Verificar `GodotElementalReceptor.try_activate_by_spell()` con elemento incorrecto (no activa, dispara estado de rechazo) y correcto (activa sin error headless).
  3. Verificar `GodotPushableBox` (`trigger_grab_feedback`, `trigger_snap_feedback`, `trigger_land_feedback`, `trigger_reset_feedback`) fuera de árbol sin errores.
  4. Verificar `GodotNacarFountain.try_refill_player()` fuera de árbol sin errores.
- **Suite completa**: Ejecutar `.\test.cmd` y verificar 0 fallos.

## 5. Riesgos y Consideraciones Técnicas
- En `GodotFollowCameraAdapter`, usar `get_tree().get_first_node_in_group("follow_camera")` de forma segura (solo si `is_inside_tree()`) para evitar acoplamiento directo entre adaptadores de puzzle y nivel.
- En `_transition_to_stage()` de `poc_dungeon_level.gd`, proteger el `await` del fade con `is_inside_tree()` y liberar siempre `release_ui_block(&"stage_transition")` para evitar softlocks de input.
