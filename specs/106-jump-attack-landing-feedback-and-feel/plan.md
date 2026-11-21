# Plan 106: Mejora de Feedback, Aterrizaje y Ritmo del Jump Attack

## Archivos Afectados
1. `game/src/core/combat/melee_combat_config.gd`:
   - Añadir `jump_attack_landing_cancel_frame: int = 4` y `jump_attack_max_air_frames: int = 120`.
2. `game/src/core/combat/melee_combat_core.gd`:
   - En `STATE_JUMP_ATTACK`: sostener el estado aéreo hasta `is_on_floor` (o `jump_attack_max_air_frames`).
   - En `_is_landing_recovery`: permitir cancelación tras `jump_attack_landing_cancel_frame` hacia `STATE_ATTACK_1` (`just_pressed_a`) o `STATE_IDLE` (input direccional > deadzone).
3. `game/src/adapters/godot_player_controller.gd`:
   - Aceleración progresiva del *plunge* y frenado horizontal durante `is_jump_attack_landing()`.
   - Sincronizar `_visual_adapter.set_jump_attack_landing(_combat_core.is_jump_attack_landing(), _combat_core.get_landing_recovery_frame())`.
4. `game/src/adapters/godot_character_visual_adapter.gd`:
   - Sostener `Durazno_Jump_Attack` en su pose de descenso mientras está en el aire.
   - Al entrar en `_is_jump_attack_landing`: reproducir `Durazno_Land` con `landing_blend_time`, disparar `trigger_landing_squash`, `trigger_impact_shake`, `_ground_impact_mesh` y partículas de césped en el frame exacto de contacto con el suelo.
5. `game/tests/unit/test_jump_attack_landing_feedback.gd`:
   - Pruebas unitarias cubriendo: permanencia aérea desde altura, cancelación tras frame 4 por movimiento o combo, frenado en aterrizaje y disparo de onda de impacto en suelo (y nunca en el aire).

## Verificación
- Ejecutar `.\test.cmd` y confirmar 0 fallos.
