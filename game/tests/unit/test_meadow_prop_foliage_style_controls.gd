extends GutTestLite

## Pruebas unitarias para controles de color y shader por instancia en GodotMeadowProp (Spec 180).

const MeadowPropFoliageConfigScript := preload("res://src/core/props/meadow_prop_foliage_config.gd")
const BUSH_GREEN_SCENE_PATH: String = "res://src/scenes/props/meadow/bush_green.tscn"
const BUSH_MAT_PATH: String = "res://assets/materials/terrain_meadow_props/leaves_bush_mat.tres"


func _find_first_leaf_override_material(root: Node) -> ShaderMaterial:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				for i: int in range(mi.mesh.get_surface_count()):
					var surf_mat: Material = mi.mesh.surface_get_material(i)
					if surf_mat != null and surf_mat.resource_name.begins_with("M_Leaves_Bush"):
						return mi.get_surface_override_material(i) as ShaderMaterial
		for ch: Node in cur.get_children():
			stack.append(ch)
	return null


func test_core_config_clamps_and_resolves_parameters() -> void:
	assert_true(absf(MeadowPropFoliageConfigScript.clamp_leaves_scale(-1.0) - 0.05) < 0.001)
	assert_true(absf(MeadowPropFoliageConfigScript.clamp_leaves_scale(5.0) - 2.5) < 0.001)
	assert_true(absf(MeadowPropFoliageConfigScript.clamp_alpha_cutout(0.01) - 0.1) < 0.001)
	assert_true(absf(MeadowPropFoliageConfigScript.clamp_alpha_cutout(1.5) - 0.95) < 0.001)
	assert_true(absf(MeadowPropFoliageConfigScript.clamp_leaf_bend(-0.5) - 0.0) < 0.001)
	assert_true(absf(MeadowPropFoliageConfigScript.clamp_leaf_bend(4.0) - 2.0) < 0.001)
	assert_true(absf(MeadowPropFoliageConfigScript.clamp_light_steps(0.0) - 1.0) < 0.001)
	assert_true(absf(MeadowPropFoliageConfigScript.clamp_light_steps(20.0) - 8.0) < 0.001)

	var custom_col := Color(0.365, 0.659, 0.176, 1.0)
	var resolved_off: Dictionary = MeadowPropFoliageConfigScript.resolve_params(
		false, custom_col, 0.5, 0.3, 1.0, 6.0
	)
	assert_eq(resolved_off["color"], MeadowPropFoliageConfigScript.DEFAULT_COLOR)
	assert_true(absf(float(resolved_off["leaves_scale"]) - 0.22) < 0.001)

	var resolved_on: Dictionary = MeadowPropFoliageConfigScript.resolve_params(
		true, custom_col, 0.5, 0.3, 1.0, 6.0
	)
	assert_eq(resolved_on["color"], custom_col)
	assert_true(absf(float(resolved_on["leaves_scale"]) - 0.5) < 0.001)
	assert_true(absf(float(resolved_on["alpha_cutout"]) - 0.3) < 0.001)
	assert_true(absf(float(resolved_on["leaf_bend_amount"]) - 1.0) < 0.001)
	assert_true(absf(float(resolved_on["light_steps"]) - 6.0) < 0.001)


func test_bush_green_instance_override_does_not_mutate_shared_material_or_other_instances() -> void:
	var shared_mat := ResourceLoader.load(BUSH_MAT_PATH) as ShaderMaterial
	assert_not_null(shared_mat)
	var original_color: Color = shared_mat.get_shader_parameter("color")
	var original_scale: float = float(shared_mat.get_shader_parameter("leaves_scale"))

	var ps := ResourceLoader.load(BUSH_GREEN_SCENE_PATH) as PackedScene
	assert_not_null(ps)
	var bush_a := ps.instantiate() as GodotMeadowProp
	var bush_b := ps.instantiate() as GodotMeadowProp
	bush_a.apply_leaf_materials()
	bush_b.apply_leaf_materials()

	var custom_col := Color(0.365, 0.659, 0.176, 1.0)
	bush_a.override_foliage_style = true
	bush_a.foliage_color = custom_col
	bush_a.foliage_leaves_scale = 0.45
	bush_a.foliage_alpha_cutout = 0.35
	bush_a.foliage_leaf_bend_amount = 0.85
	bush_a.foliage_light_steps = 6.0

	var mat_a: ShaderMaterial = _find_first_leaf_override_material(bush_a)
	var mat_b: ShaderMaterial = _find_first_leaf_override_material(bush_b)

	assert_not_null(mat_a)
	assert_not_null(mat_b)
	assert_true(mat_a != shared_mat, "Instancia con override debe usar copia duplicada, no el recurso compartido")
	assert_eq(mat_b, shared_mat, "Segunda instancia sin override debe seguir usando el recurso compartido")
	assert_eq(mat_a.get_shader_parameter("color"), custom_col)
	assert_true(absf(float(mat_a.get_shader_parameter("leaves_scale")) - 0.45) < 0.001)
	assert_true(absf(float(mat_a.get_shader_parameter("alpha_cutout")) - 0.35) < 0.001)
	assert_true(absf(float(mat_a.get_shader_parameter("leaf_bend_amount")) - 0.85) < 0.001)
	assert_true(absf(float(mat_a.get_shader_parameter("light_steps")) - 6.0) < 0.001)

	assert_eq(shared_mat.get_shader_parameter("color"), original_color, "El recurso compartido no debe mutar")
	assert_true(absf(float(shared_mat.get_shader_parameter("leaves_scale")) - original_scale) < 0.001)

	bush_a.override_foliage_style = false
	var restored_mat_a: ShaderMaterial = _find_first_leaf_override_material(bush_a)
	assert_eq(restored_mat_a, shared_mat, "Al desactivar override debe restaurar el material compartido")

	bush_a.free()
	bush_b.free()
