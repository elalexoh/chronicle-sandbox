# Plan Técnico: Jump Attack sin Resistencia Aérea (Gravedad Natural y Tuning en Inspector)

- **Spec Asociada**: `specs/107-jump-attack-natural-gravity/spec.md`
- **Fecha**: 2026-11-20

## 1. Arquitectura y Diseño de Solución
Se mantiene la separación Core (`MeleeCombatConfig` / `MeleeCombatCore`) vs Adaptadores (`GodotPlayerController` / `GodotCharacterVisualAdapter`):
1. **`MeleeCombatConfig` (`src/core/combat/melee_combat_config.gd`)**:
   - Cambiar el valor por defecto `jump_attack_hangtime_frames: int = 0` (antes `5`).
   - Añadir `jump_attack_use_natural_gravity: bool = true`.
   - Mantener `jump_attack_plunge_speed_fx32` para cuando `jump_attack_use_natural_gravity == false`.
2. **`GodotPlayerController` (`src/adapters/godot_player_controller.gd`)**:
   - Exponer bajo `@export_group("Combat & Hitstop")`:
     - `jump_attack_hangtime_frames: int = 0`
     - `jump_attack_use_natural_gravity: bool = true`
     - `jump_attack_plunge_speed_mps: float` (convertido a `fx32` en `_combat_config`)
   - En `_physics_process`, solo aplicar freno de `hangtime` si `_combat_core.is_jump_attack_hangtime()` es `true` (cuando `hangtime_frames > 0`), y solo forzar caída vertical si `not jump_attack_use_natural_gravity` (por defecto respeta la gravedad natural de `PlayerLocomotionCore` sin resistencia ni frenado horizontal en el aire).
3. **`GodotCharacterVisualAdapter` (`src/adapters/godot_character_visual_adapter.gd`)**:
   - Usar `_config.combat_config.jump_attack_hangtime_frames` para calcular `hangtime_ratio` dinámicamente (si es `0`, `hangtime_ratio = 0.0` para que el arco visual arranque limpio sin esperar 5 frames).

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/combat/melee_combat_config.gd` | Modificar | Cambiar `jump_attack_hangtime_frames = 0` y añadir `jump_attack_use_natural_gravity = true`. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Exponer `@export` de hangtime, gravedad natural y plunge speed; respetar gravedad natural en el aire. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Calcular `hangtime_ratio` desde `combat_config` en `STATE_JUMP_ATTACK`. |
| `game/tests/unit/test_jump_attack_landing_feedback.gd` | Modificar | Añadir pruebas de `hangtime = 0` y caída con gravedad natural sin resistencia. |
| `game/tests/unit/test_combat_balance_and_hangtime.gd` | Modificar | Configurar `cfg.jump_attack_hangtime_frames = 5` al probar el modo con hangtime opcional. |
| `game/tests/unit/test_combat_polish_and_aerial_slam.gd` | Modificar | Configurar `cfg.jump_attack_hangtime_frames = 5` al probar el modo con hangtime opcional. |
| `game/tests/unit/test_jump_attack_arc_and_flat_impacts.gd` | Modificar | Configurar `jump_attack_hangtime_frames = 5` al probar flujo en hangtime opcional. |

## 3. Contratos, Modelos e Interfaces
- `MeleeCombatConfig.jump_attack_hangtime_frames: int = 0`
- `MeleeCombatConfig.jump_attack_use_natural_gravity: bool = true`
- `GodotPlayerController`:
  - `@export_range(0, 20, 1) var jump_attack_hangtime_frames: int = 0`
  - `@export var jump_attack_use_natural_gravity: bool = true`
  - `@export_range(1.0, 25.0, 0.5) var jump_attack_plunge_speed_mps: float = 12.0`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**: `FakeJumpInput` (`PlayerInputPort`) para simular pulsación `[A]` en el aire sin escena ni hardware real.
- **Casos de prueba unitarios**:
  - Por defecto `is_jump_attack_hangtime()` es `false` desde el frame 1 (`hangtime = 0`).
  - Con `jump_attack_use_natural_gravity = true`, `GodotPlayerController` mantiene la gravedad natural sin frenar la velocidad vertical ni horizontal en el aire.
  - Con `jump_attack_hangtime_frames = 5` y `jump_attack_use_natural_gravity = false`, el modo opcional de hangtime/plunge sigue funcionando.
- **Verificación**: Ejecutar primero suites unitarias puntuales y al cierre `.\test.cmd`.

## 5. Riesgos y Consideraciones Técnicas
- `test_jump_attack_slash_arc.gd` usa `GodotCharacterVisualAdapter` directamente para verificar la invisibilidad del arco en `tj < 0.18`: con `hangtime_frames = 0` por defecto, si `test_jump_attack_slash_arc.gd` prueba `tj < 0.18`, habrá que asegurar que configure `hangtime_frames = 5` o ajuste el test si aplica.
