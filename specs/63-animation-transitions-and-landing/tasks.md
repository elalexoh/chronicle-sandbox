# Tareas: Transiciones Suaves de Animación, Amortiguación de Aterrizaje y Ataque Aéreo Fluido

- **Spec**: `specs/63-animation-transitions-and-landing/spec.md`
- **Plan**: `specs/63-animation-transitions-and-landing/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Configuración y Contratos Core
- [x] **T01**: Extender `CharacterVisualConfig` con `animation_blend_time`, `landing_squash_depth` y `landing_recovery_speed` (`game/src/core/character_visual_config.gd` y `game/src/core/visual/character_visual_config.gd`).

## Fase 2: Implementación en Adaptadores y Controladores
- [x] **T02**: Implementar en `GodotCharacterVisualAdapter` (`game/src/adapters/godot_character_visual_adapter.gd`):
  - Uso de `custom_blend` en `_anim_player.play()` para cross-fade suave entre estados.
  - Eliminación del corte destructivo `_anim_player.stop()` en `STATE_JUMP_ATTACK` y soporte de reanudación fluida de caída.
  - Método `trigger_landing_squash(impact_vel)` y actualización amortiguada exponencial en `_model_instance.position.y`.
- [x] **T03**: Modificar `GodotPlayerController` (`game/src/adapters/godot_player_controller.gd`) para detectar impacto de aterrizaje con la velocidad vertical previa de caída y exponer `@export_group("Animation Transitions & Landing")`.
- [x] **T04**: Exponer `@export_group("Player Animation Transitions")` en `AnimationShowroomLevel` y `ForestLevel` para ajuste en tiempo real en el Inspector.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T05**: Crear suite unitaria `game/tests/unit/test_durazno_transitions_and_landing.gd` validando:
  - Cross-fade suave entre estados de animación.
  - Activación y disipación de micro-amortiguación de aterrizaje.
  - Continuidad de pose sin corte en Jump Attack.
  - Propagación de propiedades del Inspector.
- [x] **T06**: Ejecutar suite completa con `.\test.cmd` (292+ tests en verde) y actualizar la base de conocimiento en `docs/contexto_proyecto.md`.
