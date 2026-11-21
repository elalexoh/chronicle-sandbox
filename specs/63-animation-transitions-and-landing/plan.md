# Plan Técnico: Transiciones Suaves de Animación, Amortiguación de Aterrizaje y Ataque Aéreo Fluido

- **Spec Asociada**: `specs/63-animation-transitions-and-landing/spec.md`
- **Fecha**: 2026-11-15

## 1. Arquitectura y Diseño de Solución

El sistema implementa tres pilares clave para eliminar la brusquedad y lograr el game feel pulido de *Ring of Fates*:

1. **Cross-Fade Universal en `AnimationPlayer`**:
   - `_apply_gltf_animation()` utilizará el parámetro `custom_blend` de Godot (`_anim_player.play(clip_name, custom_blend)`), donde `custom_blend = _config.animation_blend_time` (0.10s por defecto).
   - Esto interpola suavemente los huesos del esqueleto entre `Durazno_Idle`, `Durazno_Walking` y `Durazno_Jump` en 6 frames a 60 Hz sin saltos bruscos.

2. **Micro-Amortiguación de Aterrizaje (*Landing Squash & Recovery*)**:
   - El controlador `GodotPlayerController` detecta la transición de aire a tierra registrando la velocidad vertical previa de impacto (`prev_fall_speed`).
   - El adaptador `GodotCharacterVisualAdapter` activa un impulso de squash vertical:
     $$\text{squash} = -\text{landing\_squash\_depth} \times \text{clampf}\left(\frac{|\text{fall\_speed}|}{4.8}, 0.25, 1.0\right)$$
   - En cada tick, el desplazamiento vertical se recupera exponencialmente hacia `0.0m` mediante `lerpf` a una tasa de `landing_recovery_speed` (24.0 por defecto, disipándose en ~0.08s).
   - Se combina con el bobbing de caminata en `_model_instance.position.y` sin interferir con la colisión física (`CharacterBody3D`).

3. **Corte Aéreo Fluido (*Jump Attack Continuity*)**:
   - Se reemplaza el corte abrupto `_anim_player.stop()` en `STATE_JUMP_ATTACK`.
   - En su lugar, el adaptador mantiene la postura de salto o realiza un blend suave hacia la pose de ataque procedural (inclinación sagittal del torso + barrido de brazo y espada).
   - Al finalizar el tiempo del ataque antes de tocar el suelo, realiza un cross-fade suave hacia `Durazno_Jump`, logrando una caída continua y natural.

4. **Editor-First Architecture (`@export`)**:
   - Exposición estructurada de parámetros en el Inspector de Godot en `GodotPlayerController`, `AnimationShowroomLevel` y `ForestLevel`.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/character_visual_config.gd` | Modificar | Agregar propiedades core `animation_blend_time`, `landing_squash_depth` y `landing_recovery_speed`. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Implementar `custom_blend` en `play()`, suavizado de `STATE_JUMP_ATTACK`, y amortiguación vertical en aterrizaje. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Detectar impacto de aterrizaje con velocidad previa y exponer propiedades `@export_group("Animation Transitions & Landing")`. |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Modificar | Exponer `@export_group` de transiciones y aterrizaje forwarding a `_player`. |
| `game/levels/forest/forest_level.gd` | Modificar | Exponer `@export_group` de transiciones y aterrizaje forwarding a `_player`. |
| `game/tests/unit/test_durazno_transitions_and_landing.gd` | Crear | Suite unitaria para validar cross-fade, landing squash, jump attack continuity y reactividad del Inspector. |

## 3. Contratos, Modelos e Interfaces

En `CharacterVisualConfig`:
```gdscript
var animation_blend_time: float = 0.10
var landing_squash_depth: float = 0.04
var landing_recovery_speed: float = 24.0
```

En `GodotCharacterVisualAdapter`:
```gdscript
func trigger_landing_squash(impact_velocity: float) -> void
func set_animation_blend_time(blend_time: float) -> void
func set_landing_squash_depth(depth: float) -> void
func set_landing_recovery_speed(speed: float) -> void
```

## 4. Estrategia de Pruebas y Mocks

- **Pruebas Unitarias Automatizadas**:
  - `test_cross_fade_blend_applied_on_state_change`: Verifica que al cambiar entre IDLE, WALK, RUN y JUMP_FALL no se produzca salto a pose 0 y se use el blend time.
  - `test_landing_squash_activates_and_damps_exponentially`: Simula aterrizaje tras caída y valida que `_model_instance.position.y` baje y regrese suavemente a 0.
  - `test_jump_attack_preserves_animation_continuity`: Verifica que en `STATE_JUMP_ATTACK` no se llame `_anim_player.stop()` de forma destructiva y se retome la caída con blend.
  - `test_inspector_exports_propagate_to_visual_config`: Verifica que cambiar los valores en `GodotPlayerController` actualice la configuración visual.
- **Validación Headless**: Ejecutar `.\test.cmd` garantizando que los 292 tests actuales sigan en verde más los nuevos tests.

## 5. Riesgos y Consideraciones Técnicas
- **Independencia de SceneTree**: El cálculo de squash debe funcionar defensivamente tanto en el editor (`@tool`), en pruebas unitarias headless con mocks, como en runtime.
- **Cero interferencia con Hitboxes**: El squash solo afecta a `_model_instance.position.y`, no a los colliders físicos de `CharacterBody3D` ni a las áreas de ataque.
