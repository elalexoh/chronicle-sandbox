extends GutTestLite
## Pruebas unitarias de paridad Model-First para Durazno (Spec 137).


func test_durazno_uses_unified_glb_and_scale_one() -> void:
	PlayerSessionCore.reset_to_defaults()
	assert_eq(PlayerSessionCore.DEFAULT_MODEL_PATH, "res://assets/models/characters/durazno/durazno_lowpoly.glb", "Default debe apuntar a durazno_lowpoly.glb")

	var player := GodotPlayerController.new()
	player._ready()
	assert_almost_eq(player.durazno_model_scale, 1.0, 0.001, "Escala Model-First debe ser 1.0")

	var vis := player.get_visual_adapter()
	assert_not_null(vis, "Debe existir visual adapter")
	var ap := vis.get_animation_player()
	assert_not_null(ap, "Debe existir AnimationPlayer en durazno_lowpoly.glb")
	assert_true(ap.has_animation("Durazno_Idle"), "Debe contener Durazno_Idle embebido")
	assert_true(ap.has_animation("Durazno_Attack_1"), "Debe contener Durazno_Attack_1 embebido")
	assert_true(ap.has_animation("Durazno_Walk"), "Debe contener Durazno_Walk embebido")
	assert_true(ap.has_animation("Durazno_Run"), "Debe contener Durazno_Run embebido")

	player.free()
