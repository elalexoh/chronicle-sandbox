# Plan Técnico: Precisión del 3er Golpe y Pasos Dinámicos del Combo

- **Spec Asociada**: `specs/103-combo-step-precision-and-footwork/spec.md`
- **Fecha**: 2026-11-20

## 1. Arquitectura y Diseño de Solución
La solución separa estrictamente la matemática determinista del avance/frenado en el Core (`RefCounted`), la consulta de objetivos vivos en el adaptador (`GodotPlayerController` / `GodotCombatArenaAdapter`) y el movimiento visual de las piernas en Blender (`durazno_animations.fbx`):

1. **Progresión Compacta (`MeleeCombatConfig`)**:
   - `Attack 1`: `attack_1_step_frames = 6`, `attack_1_step_fx32 = 170` (`~0.25 m`).
   - `Attack 2`: `attack_2_step_frames = 8`, `attack_2_step_fx32 = 230` (`~0.45 m`).
   - `Attack 3`: `attack_3_step_frames = 10`, `attack_3_step_fx32 = 307` (`~0.75 m`).
   - `anti_overshoot_stop_range: float = 1.35` y `anti_overshoot_cone_dot: float = 0.45`.
2. **Frenado Anti-Overshoot (`MeleeCombatCore` + `GodotPlayerController`)**:
   - `MeleeCombatCore.should_brake_step_for_targets(player_pos, facing_rad, target_positions)` evalúa en plano XZ si existe algún objetivo vivo dentro de `anti_overshoot_stop_range` y dentro del cono frontal (`dot >= 0.45` o muy cerca `dist <= 0.65 m`).
   - `MeleeCombatCore.get_step_forward_velocity(facing_rad, brake_for_target = false)` devuelve `Vector3.ZERO` si `brake_for_target` es `true`.
   - `GodotPlayerController` consulta las posiciones de objetivos vivos a `_combat_arena` (si existe) y expone `anti_overshoot_stop_range` en el Inspector (`@export`).
3. **Pasos Dinámicos en Blender (`durazno_animations.fbx`)**:
   - `Durazno_Attack_1`: paso corto del pie izquierdo hacia adelante (`frames 1–10`) acompañando el impulso de `~0.25 m`.
   - `Durazno_Attack_2`: paso cruzado hacia adelante de la pierna derecha trasera (*step-through*, `frames 1–10`) acompañando los `~0.45 m`.
   - `Durazno_Attack_3`: zancada frontal firme (`frames 5–14`) acompañando los `~0.75 m` hasta el remate vertical, manteniendo ambos pies en `Z ≈ 0.058 m` en contacto.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/combat/melee_combat_config.gd` | Modificar | Ajustar pasos compactos (`~0.25 / 0.45 / 0.75 m`) y parámetros `anti_overshoot_*` |
| `game/src/core/combat/melee_combat_core.gd` | Modificar | Implementar `should_brake_step_for_targets()` y parámetro `brake_for_target` en `get_step_forward_velocity()` |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Exponer `get_living_target_positions() -> Array[Vector3]` |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Pasar posiciones vivas al check anti-overshoot y exponer `@export` de ajuste |
| `game/assets/models/characters/durazno/durazno_animations.fbx` | Modificar | Re-exportar desde Blender con pasos dinámicos en `Durazno_Attack_1/2/3` |
| `game/tests/unit/test_combo_step_precision.gd` | Crear | Pruebas unitarias de distancias del combo y frenado anti-overshoot (con Fake arena/targets) |
| `docs/contexto_proyecto.md` | Modificar | Registrar spec `103` en la matriz canónica e historial |

## 3. Contratos, Modelos e Interfaces
```gdscript
# En MeleeCombatCore:
func should_brake_step_for_targets(
	player_pos: Vector3,
	facing_rad: float,
	target_positions: Array[Vector3]
) -> bool

func get_step_forward_velocity(
	facing_rad: float,
	brake_for_target: bool = false
) -> Vector3
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - Array simulado de posiciones `Array[Vector3]` para probar `MeleeCombatCore.should_brake_step_for_targets()` en aislamiento puro sin `Node3D` ni `CombatArenaAdapter`.
- **Casos de prueba unitarios (`test_combo_step_precision.gd`)**:
  - Verificar que el desplazamiento acumulado de `Attack 1`, `Attack 2` y `Attack 3` coincide con `~0.25 m`, `~0.45 m` y `~0.75 m` (`< 1.0 m` en `Attack 3`).
  - Verificar que con un objetivo al frente dentro de `1.35 m`, `should_brake_step_for_targets()` retorna `true` y `get_step_forward_velocity(..., true)` retorna `Vector3.ZERO`.
  - Verificar que con un objetivo detrás o fuera de rango (`> 1.35 m`), `should_brake_step_for_targets()` retorna `false` y el avance se aplica normalmente.
- **Verificación en Blender + Godot**:
  - Inspección visual con `look` de `Durazno_Attack_1/2/3` en Blender y ejecución completa de `.\test.cmd`.

## 5. Riesgos y Consideraciones Técnicas
- Verificar que ningún test existente de `melee_combat_core` rompa por el parámetro opcional `brake_for_target: bool = false` ni por los nuevos valores de `attack_1/2/3_step_fx32`.
