extends GutTestLite

## Pruebas unitarias para ForestColorimetryCore.
## Valida los 4 presets de Painted Valley, acotamiento y matemática de interpolación continua.

func test_core_presets_count_and_keys() -> void:
	var core := ForestColorimetryCore.new()
	assert_eq(core.get_preset_count(), 4, "Debe tener exactamente 4 presets canónicos")

	var names := core.get_preset_names()
	assert_eq(names.size(), 4, "Debe retornar 4 nombres de preset")

	for i in range(core.get_preset_count()):
		var p: Dictionary = core.get_preset_by_index(i)
		assert_true(p.has("id"), "Preset %d debe tener 'id'" % i)
		assert_true(p.has("name"), "Preset %d debe tener 'name'" % i)
		assert_true(p.has("elevation"), "Preset %d debe tener 'elevation'" % i)
		assert_true(p.has("sun_color"), "Preset %d debe tener 'sun_color'" % i)
		assert_true(p.has("sun_energy"), "Preset %d debe tener 'sun_energy'" % i)
		assert_true(p.has("ambient_color"), "Preset %d debe tener 'ambient_color'" % i)
		assert_true(p.has("ambient_energy"), "Preset %d debe tener 'ambient_energy'" % i)
		assert_true(p.has("ground_color"), "Preset %d debe tener 'ground_color'" % i)
		assert_true(p.has("leaves_color"), "Preset %d debe tener 'leaves_color'" % i)
		assert_true(p.has("araguaney_leaves_color"), "Preset %d debe tener 'araguaney_leaves_color'" % i)
		assert_true(p.has("grass_color"), "Preset %d debe tener 'grass_color'" % i)
		assert_true(p.has("fog_color"), "Preset %d debe tener 'fog_color'" % i)
		assert_true(p.has("fog_density"), "Preset %d debe tener 'fog_density'" % i)


func test_preset_clamping_and_retrieval() -> void:
	var core := ForestColorimetryCore.new()
	var p_first := core.get_preset_by_index(0)
	assert_eq(p_first["id"], "noon", "El preset 0 debe ser Noon")

	var p_last := core.get_preset_by_index(3)
	assert_eq(p_last["id"], "sunset", "El preset 3 debe ser Sunset")

	# Clamping seguro ante índices fuera de rango
	var p_neg := core.get_preset_by_index(-99)
	assert_eq(p_neg["id"], "noon", "Índice negativo debe acotarse a 0 (Noon)")

	var p_overflow := core.get_preset_by_index(999)
	assert_eq(p_overflow["id"], "sunset", "Índice excesivo debe acotarse al último (Sunset)")


func test_preset_lookup_by_id() -> void:
	var core := ForestColorimetryCore.new()
	var p_golden := core.get_preset_by_id("golden_hour")
	assert_eq(p_golden["id"], "golden_hour", "Debe encontrar el preset por id 'golden_hour'")
	assert_almost_eq(float(p_golden["elevation"]), 11.0, 0.01, "La elevación de golden_hour debe ser 11°")

	var p_invalid := core.get_preset_by_id("inexistente")
	assert_eq(p_invalid["id"], "noon", "Id inexistente debe hacer fallback a Noon")


func test_blend_presets_linear_interpolation() -> void:
	var core := ForestColorimetryCore.new()

	# Elevación 19° es el punto medio exacto entre Golden Hour (11°) y Afternoon (27°)
	# 19 - 11 = 8; 27 - 11 = 16 => t = 0.5
	var blended: Dictionary = core.blend_presets(19.0)
	assert_not_null(blended, "El resultado de blend_presets no debe ser nulo")
	assert_almost_eq(float(blended["elevation"]), 19.0, 0.01, "Debe preservar la elevación solicitada")

	var p_golden := core.get_preset_by_id("golden_hour")
	var p_afternoon := core.get_preset_by_id("afternoon")

	# sun_energy: golden=2.6, afternoon=2.2 => medio=2.4
	var expected_energy: float = lerpf(float(p_golden["sun_energy"]), float(p_afternoon["sun_energy"]), 0.5)
	assert_almost_eq(float(blended["sun_energy"]), expected_energy, 0.001, "sun_energy debe interpolarse al 50%")

	# ground_color debe ser el lerp exacto al 50%
	var c_golden: Color = p_golden["ground_color"]
	var c_afternoon: Color = p_afternoon["ground_color"]
	var expected_color: Color = c_golden.lerp(c_afternoon, 0.5)
	var actual_color: Color = blended["ground_color"]
	assert_almost_eq(actual_color.r, expected_color.r, 0.001, "Canal R de ground_color interpolado correctamente")
	assert_almost_eq(actual_color.g, expected_color.g, 0.001, "Canal G de ground_color interpolado correctamente")
	assert_almost_eq(actual_color.b, expected_color.b, 0.001, "Canal B de ground_color interpolado correctamente")

	# araguaney_leaves_color también debe interpolarse al 50%
	var c_ara_golden: Color = p_golden["araguaney_leaves_color"]
	var c_ara_afternoon: Color = p_afternoon["araguaney_leaves_color"]
	var exp_ara_color: Color = c_ara_golden.lerp(c_ara_afternoon, 0.5)
	var act_ara_color: Color = blended["araguaney_leaves_color"]
	assert_almost_eq(act_ara_color.r, exp_ara_color.r, 0.001, "Canal R de araguaney_leaves_color interpolado")
	assert_almost_eq(act_ara_color.g, exp_ara_color.g, 0.001, "Canal G de araguaney_leaves_color interpolado")
	assert_almost_eq(act_ara_color.b, exp_ara_color.b, 0.001, "Canal B de araguaney_leaves_color interpolado")


func test_blend_presets_out_of_bounds_clamping() -> void:
	var core := ForestColorimetryCore.new()

	# Menor a 2° debe retornar Sunset exacto
	var below_min: Dictionary = core.blend_presets(-10.0)
	var p_sunset := core.get_preset_by_id("sunset")
	assert_almost_eq(float(below_min["sun_energy"]), float(p_sunset["sun_energy"]), 0.001, "Valores inferiores a 2° deben acotarse a Sunset")

	# Mayor a 50° debe retornar Noon exacto
	var above_max: Dictionary = core.blend_presets(90.0)
	var p_noon := core.get_preset_by_id("noon")
	assert_almost_eq(float(above_max["sun_energy"]), float(p_noon["sun_energy"]), 0.001, "Valores superiores a 50° deben acotarse a Noon")
