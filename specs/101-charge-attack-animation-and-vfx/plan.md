# Plan Técnico: Animación y Feedback Visual de Ataque Cargado

- **Spec Asociada**: `specs/101-charge-attack-animation-and-vfx/spec.md`
- **Fecha**: 2026-11-20

## 1. Arquitectura y Diseño de Solución
Se separa la matemática pura del estado de carga y cálculo de energía/líneas cinéticas en `game/src/core/`, manteniendo la construcción de mallas y poses de nodos 3D en `GodotCharacterVisualAdapter`:

1. **`MeleeCombatCore` (`src/core/combat/melee_combat_core.gd`)**:
   - Añadir `get_charge_progress() -> float` (determinista a 60 Hz, protegido contra división por cero).
2. **`CharacterVisualConfig` (`src/core/character_visual_config.gd`)**:
   - Añadir parámetros de configuración de animación y VFX de carga (`charge_vfx_enabled`, `charge_vfx_color` blanco por defecto, `charge_sphere_max_radius`, `charge_kinetic_line_count`, `charge_kinetic_outer_radius`, `charge_kinetic_speed`, `charge_pose_arm_back_deg`, `charge_ready_shake_amp`).
3. **`CombatMotionCurves` (`src/core/combat_motion_curves.gd`)**:
   - Añadir funciones puras compartidas para calcular:
     - `calculate_charge_sphere_scale(progress, time_sec, max_radius, is_ready) -> float`
     - `calculate_kinetic_line_sample(line_idx, line_count, time_sec, speed, outer_radius) -> Dictionary` (`direction: Vector3`, `distance: float`, `alpha: float`, `length: float`) determinista para distribuir las líneas en direcciones 3D esféricas (espiral de Fibonacci) viajando hacia `(0, 0, 0)`.
4. **`GodotCharacterVisualAdapter` (`src/adapters/godot_character_visual_adapter.gd`)**:
   - Añadir `set_charge_progress(progress: float)` y `get_charge_vfx_root() -> Node3D` / `get_charge_sphere_mesh() -> MeshInstance3D` / `get_charge_kinetic_lines() -> Array[MeshInstance3D]`.
   - En `_build_character_rig()` (tras crear `_right_hand_socket`), construir `_charge_vfx_root` como hijo de `_right_hand_socket` con una `SphereMesh` unshaded aditiva blanca y las líneas cinéticas (`BoxMesh` delgado orientado hacia el centro de la mano).
   - En `_apply_procedural_combat_pose()`:
     - Habilitar el brazo derecho en `STATE_CHARGING`, `STATE_CHARGE_READY` y `STATE_CHARGE_ATTACK` también para rigs Mixamo/KayKit (asegurando que `_sync_mixamo_hand_socket_to_skeleton(true)` actúe en estados de carga).
     - En `STATE_CHARGING` / `STATE_CHARGE_READY`: pose de preparación (brazo atrás según `charge_pose_arm_back_deg`, torsión de torso, vibración en `STATE_CHARGE_READY`) + actualización de esfera y líneas cinéticas convergentes.
     - En `STATE_CHARGE_ATTACK`: brazo extendido y giro 360° marcado para todos los rigs + ocultación inmediata de `_charge_vfx_root`.
5. **`GodotPlayerController` (`src/adapters/godot_player_controller.gd`)**:
   - Exponer `@export_group("Charge Attack Animation & VFX")` con setters reactivos sincronizados a `CharacterVisualConfig`.
   - En `step_physics`, pasar `_combat_core.get_charge_progress()` a `_visual_adapter.set_charge_progress(...)`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/combat/melee_combat_core.gd` | Modificar | Añadir `get_charge_progress() -> float` |
| `game/src/core/character_visual_config.gd` | Modificar | Añadir propiedades configurables de pose y VFX de carga |
| `game/src/core/combat_motion_curves.gd` | Modificar | Añadir cálculos puros de escala de esfera y trayectorias de líneas cinéticas convergentes |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Construir rig de esfera + líneas en `_right_hand_socket`, poses de `CHARGING`/`CHARGE_READY`/`CHARGE_ATTACK` |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Exponer `@export_group("Charge Attack Animation & VFX")` y sincronizar `charge_progress` |
| `game/tests/unit/test_charge_attack_animation_and_vfx.gd` | Crear | Pruebas unitarias de core + adaptador cubriendo RN-01..RN-05 |
| `docs/contexto_proyecto.md` | Modificar | Documentar `101-charge-attack-animation-and-vfx` y actualizar Matriz Canónica |

## 3. Estrategia de Pruebas y Mocks
- **Core puro**: Validar `MeleeCombatCore.get_charge_progress()` con `FakePlayerInput` y `CombatMotionCurves` (esfera y líneas cinéticas convergentes).
- **Adaptador**: Validar `GodotCharacterVisualAdapter` con rig construido (`_charge_vfx_root` hijo de `_right_hand_socket`, visibilidad en `CHARGING`/`CHARGE_READY`, ocultación en `CHARGE_ATTACK`/`IDLE`, pose de brazo recogido en carga y extendido en spin).
- **Suite completa**: Ejecutar `.\test.cmd`.
