# Tasks 106: Mejora de Feedback, Aterrizaje y Ritmo del Jump Attack

- [x] 1. Añadir `jump_attack_landing_cancel_frame` y `jump_attack_max_air_frames` en `melee_combat_config.gd` y actualizar la máquina de estados `STATE_JUMP_ATTACK` en `melee_combat_core.gd`.
- [x] 2. Actualizar física de *plunge* / aterrizaje y sincronizar `set_jump_attack_landing` en `godot_player_controller.gd`.
- [x] 3. Sincronizar animación aérea, transición a `Durazno_Land`, *squash* y efectos de impacto en suelo en `godot_character_visual_adapter.gd`.
- [x] 4. Crear `game/tests/unit/test_jump_attack_landing_feedback.gd` y verificar toda la suite con `.\test.cmd`.
