extends GutTestLite

## Pruebas unitarias y de integración para Spec 111:
## Control transversal del sol (joystick derecho) y colorimetría (D-Pad Arriba/Abajo).


func before_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func after_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func test_sun_core_applies_deadzone_clamps_pitch_and_preserves_manual_override() -> void:
	var core := SunAndColorimetryControllerCore.new(0)
	assert_false(core.has_manual_sun_override())
	assert_false(core.step_right_stick(0.15, -0.1, 0.05), "Dentro de la zona muerta (0.2) no debe mover el sol")
	assert_false(core.has_manual_sun_override())

	assert_true(core.step_right_stick(1.0, -1.0, 0.5), "Fuera de la zona muerta debe actualizar el sol")
	assert_true(core.has_manual_sun_override())
	var manual_rot: Vector3 = core.get_sun_rotation_degrees()

	# Clamping de pitch en [-85, -5]
	for _i in range(20):
		core.step_right_stick(0.0, -1.0, 0.2)
	assert_true(core.get_sun_rotation_degrees().x >= -85.0, "Pitch mínimo debe clampearse a -85°")
	for _i in range(20):
		core.step_right_stick(0.0, 1.0, 0.2)
	assert_true(core.get_sun_rotation_degrees().x <= -5.0, "Pitch máximo debe clampearse a -5°")

	var rot_before_preset: Vector3 = core.get_sun_rotation_degrees()
	var next_preset: Dictionary = core.cycle_preset(1)
	assert_eq(str(next_preset.get("id", "")), "afternoon", "Debe avanzar al preset afternoon")
	assert_eq(core.get_sun_rotation_degrees(), rot_before_preset, "Cambiar colorimetría debe preservar la posición manual del sol")
	assert_true(manual_rot != Vector3.ZERO)


func test_bootstrap_disables_sun_and_colorimetry_by_default() -> void:
	var owner := Node3D.new()
	var hud := CanvasLayer.new()
	var inv := InventoryCore.new()
	var bootstrap := GodotLevelGameplayBootstrap.new()
	owner.add_child(hud)
	owner.add_child(bootstrap)

	bootstrap.setup(owner, null, null, null, inv, hud, {
		"allow_party": false,
		"allow_magic": false,
	})
	assert_null(bootstrap.get_sun_colorimetry_core(), "Por defecto los demás mapas no habilitan el controlador de sol/colorimetría")

	var dpad_up := InputEventJoypadButton.new()
	dpad_up.button_index = JOY_BUTTON_DPAD_UP
	dpad_up.pressed = true
	assert_false(bootstrap.handle_unhandled_input(dpad_up), "Sin allow_colorimetry_shortcuts no debe consumir D-Pad Arriba")

	owner.queue_free()


func test_village_diorama_cycles_colorimetry_via_dpad_and_preserves_sun_rotation() -> void:
	var scene := load(PlayerSessionCore.SCENE_VILLAGE_DIORAMA) as PackedScene
	assert_not_null(scene)
	var level := scene.instantiate() as VillageDioramaLevel
	assert_not_null(level)
	level._ready()

	var bootstrap := level.get_gameplay_bootstrap()
	assert_not_null(bootstrap)
	var sun_core := bootstrap.get_sun_colorimetry_core()
	assert_not_null(sun_core, "VillageDioramaLevel debe habilitar SunAndColorimetryControllerCore")

	# Mover el sol manualmente
	sun_core.step_right_stick(0.8, 0.5, 0.5)
	var sun_node := level.find_child("DirectionalLight3D", true, false) as DirectionalLight3D
	assert_not_null(sun_node)
	sun_node.rotation_degrees = sun_core.get_sun_rotation_degrees()
	var moved_rot: Vector3 = sun_node.rotation_degrees

	# Ciclar colorimetría hacia adelante con D-Pad Arriba
	var dpad_up := InputEventJoypadButton.new()
	dpad_up.button_index = JOY_BUTTON_DPAD_UP
	dpad_up.pressed = true
	level._unhandled_input(dpad_up)

	assert_eq(sun_core.get_current_preset_index(), 1, "D-Pad Arriba debe avanzar a Afternoon (1)")
	assert_eq(sun_node.rotation_degrees, moved_rot, "D-Pad Arriba no debe pisar la rotación manual del sol")
	assert_eq(level.grass_color, Color(0.15, 0.72, 0.16, 1.0), "grass_color debe actualizarse al preset Afternoon")

	# Ciclar hacia atrás con D-Pad Abajo
	var dpad_down := InputEventJoypadButton.new()
	dpad_down.button_index = JOY_BUTTON_DPAD_DOWN
	dpad_down.pressed = true
	level._unhandled_input(dpad_down)
	assert_eq(sun_core.get_current_preset_index(), 0, "D-Pad Abajo debe regresar a Noon (0)")

	level.queue_free()
