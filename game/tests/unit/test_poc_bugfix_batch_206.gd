extends GutTestLite
## Pruebas unitarias para Spec 206: lote de bugfixes de PoC Dungeon e interacciones.

var _tick_60hz: float = 1.0 / 60.0


func test_carry_walk_state_maintains_carry_animation_while_moving() -> void:
	var cfg := CharacterVisualConfig.new()
	var visual := CharacterVisualCore.new(cfg, null)

	visual.update_visuals(true, 0.0, false, 0.0, 0.0, _tick_60hz, CharacterVisualConfig.STATE_IDLE, false, false, false, true)
	assert_eq(visual.get_current_state(), CharacterVisualConfig.STATE_CARRY_IDLE, "En reposo cargando debe usar STATE_CARRY_IDLE")

	visual.update_visuals(true, 2.5, false, 0.0, 0.0, _tick_60hz, CharacterVisualConfig.STATE_IDLE, false, false, false, true)
	assert_eq(visual.get_current_state(), CharacterVisualConfig.STATE_CARRY_WALK, "Caminando cargando debe usar STATE_CARRY_WALK")

	visual.update_visuals(true, 5.0, false, 0.0, 0.0, _tick_60hz, CharacterVisualConfig.STATE_IDLE, false, false, false, true)
	assert_eq(visual.get_current_state(), CharacterVisualConfig.STATE_CARRY_WALK, "Corriendo cargando debe mantener STATE_CARRY_WALK")


func test_stacked_pushable_boxes_block_bottom_until_top_moved() -> void:
	var bottom_box := PushableBoxCore.new("box_bottom", "Caja Base", Vector3(0.0, 0.0, 0.0), 0.45, 128)
	var top_box := PushableBoxCore.new("box_top", "Caja Tope", Vector3(0.0, 0.90, 0.0), 0.45, 128)
	var boxes: Array[PushableBoxCore] = [bottom_box, top_box]

	assert_true(bottom_box.has_box_on_top(boxes), "La caja inferior debe detectar la caja apilada encima")
	assert_false(top_box.has_box_on_top(boxes), "La caja superior no tiene peso encima")

	var bottom_move_res: Dictionary = bottom_box.move_along_axis(Vector3(0.0, 0.0, -1.0), _tick_60hz, null, boxes)
	assert_false(bool(bottom_move_res.get("moved", true)), "La caja inferior no debe moverse mientras tenga otra encima")
	assert_true(bool(bottom_move_res.get("blocked", false)), "La caja inferior debe reportarse bloqueada")

	var top_move_res: Dictionary = top_box.move_along_axis(Vector3(1.0, 0.0, 0.0), 0.5, null, boxes)
	assert_true(bool(top_move_res.get("moved", false)), "La caja superior debe poder empujarse para separarlas")

	for _i in range(40):
		top_box.move_along_axis(Vector3(1.0, 0.0, 0.0), _tick_60hz, null, boxes)
	assert_false(bottom_box.has_box_on_top(boxes), "Tras separar la superior, la caja inferior queda libre")
	var bottom_after_res: Dictionary = bottom_box.move_along_axis(Vector3(0.0, 0.0, -1.0), _tick_60hz, null, boxes)
	assert_true(bool(bottom_after_res.get("moved", false)), "La caja inferior vuelve a moverse tras separar la superior")


func test_dynamic_jump_collider_does_not_untuck_on_high_edge_graze() -> void:
	var loco := PlayerLocomotionCore.new(PlayerLocomotionConfig.new(), null)
	var step_res: Dictionary = loco.compute_dynamic_collider_step(
		true,
		0.35,
		1.4,
		0.35,
		true,
		1.85,
		0.0,
		true,
		true,
		true
	)
	assert_almost_eq(float(step_res.get("target_tuck", 0.0)), 0.35, 0.001, "No debe restaurar el tuck al rozar un borde a ~2u sobre el piso")
	assert_almost_eq(float(step_res.get("y_compensation", 1.0)), 0.0, 0.001, "No debe aplicar y_compensation en roce de borde alto")


func test_carryable_non_key_bounces_out_from_pedestal() -> void:
	var block := CarryableEntityCore.new("stack_block", "Bloque", LiftCarryConfig.KIND_BARREL, Vector3(2.0, 0.0, 2.0))
	var ped_pos := Vector3(2.0, 0.0, 2.0)
	block.bounce_out_from(ped_pos, ped_pos.y)
	assert_eq(block.get_state(), LiftCarryConfig.STATE_THROWN, "El bloque rechazado debe pasar a STATE_THROWN para rebotar fuera")
	assert_true(Vector2(block.get_position().x - ped_pos.x, block.get_position().z - ped_pos.z).length() >= 0.85, "Debe desplazarse fuera del centro del pedestal")
	assert_true(block.get_velocity().y > 0.5, "Debe tener impulso vertical de rebote")


func test_player_session_demo_mode_override_prod_and_dev() -> void:
	PlayerSessionCore.reset_to_defaults()
	PlayerSessionCore.set_demo_mode_override(1)
	assert_true(PlayerSessionCore.is_demo_mode(), "Override 1 debe forzar modo Prod/Demo")
	PlayerSessionCore.set_demo_mode_override(0)
	assert_false(PlayerSessionCore.is_demo_mode(), "Override 0 debe forzar modo Dev")
	PlayerSessionCore.set_demo_mode_override(-1)
	PlayerSessionCore.reset_to_defaults()


func test_lift_throw_and_cast_release_do_not_slide_when_moving() -> void:
	var cfg := CharacterVisualConfig.new()
	var visual := CharacterVisualCore.new(cfg, null)

	visual.trigger_lift_throw()
	visual.update_visuals(true, 2.5, false, 0.0, 0.0, _tick_60hz, CharacterVisualConfig.STATE_IDLE, false, false, false, false)
	assert_eq(visual.get_current_state(), CharacterVisualConfig.STATE_WALK, "Al caminar tras lanzar caja debe dar pasos en STATE_WALK y no deslizarse")

	visual.trigger_cast_release()
	visual.update_visuals(true, 4.5, false, 0.0, 0.0, _tick_60hz, CharacterVisualConfig.STATE_IDLE, false, false, false, false)
	assert_eq(visual.get_current_state(), CharacterVisualConfig.STATE_RUN, "Al correr tras lanzar magia debe dar pasos en STATE_RUN y no deslizarse")
