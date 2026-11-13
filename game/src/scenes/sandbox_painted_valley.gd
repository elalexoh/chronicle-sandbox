class_name SandboxPaintedValley
extends Node3D
## Escena de Pruebas Aislada (Sandbox) para el Pipeline Artístico "Painted Valley".
## Reúne: Terreno de colinas onduladas, El Caminante ("The Wanderer" con sombrero de paja y capa azul),
## hierba MultiMesh con viento, árboles pictóricos, cielo de atardecer y post-proceso Kuwahara + Inking.

@onready var _camera: Camera3D = $Camera3D
@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _sun_light: DirectionalLight3D = $DirectionalLight3D

var _strokes_texture: ImageTexture
var _ground_mesh: MeshInstance3D
var _grass_adapter: GodotPaintedGrassAdapter
var _post_process_adapter: GodotPaintedPostProcessAdapter
var _player: GodotPlayerController
var _hud_layer: CanvasLayer
var _hud_label: Label
var _tree_group: Node3D


func _ready() -> void:
	_camera = get_node_or_null("Camera3D") as Camera3D
	_world_env = get_node_or_null("WorldEnvironment") as WorldEnvironment
	_sun_light = get_node_or_null("DirectionalLight3D") as DirectionalLight3D

	_setup_strokes_and_ground()
	_setup_grass()
	_setup_trees()
	_setup_player()
	_setup_post_process()
	_setup_hud()


func _sample_hill_height(x: float, z: float) -> float:
	# Colina amplia y ondulada inspirada en land(x, z) de world.js
	var u := x * 0.6 + z * 0.8
	var v := -x * 0.8 + z * 0.6
	var h := 7.5 * exp(-((u + 8.0) * (u + 8.0)) / (2.0 * 35.0 * 35.0) - (v * v) / (2.0 * 50.0 * 50.0))
	h += (sin(x * 0.09) * cos(z * 0.09)) * 1.5
	return h


func _setup_strokes_and_ground() -> void:
	_strokes_texture = PaintedStrokesGenerator.generate_texture(512, 8128)

	var ground_shader := load("res://assets/shaders/painted_valley/painted_ground.gdshader") as Shader
	var ground_mat := ShaderMaterial.new()
	ground_mat.shader = ground_shader
	ground_mat.set_shader_parameter("t_strokes", _strokes_texture)
	ground_mat.set_shader_parameter("u_grass_lit", Vector3(0.58, 0.72, 0.28))
	ground_mat.set_shader_parameter("u_grass_shade", Vector3(0.22, 0.38, 0.17))

	# Generar terreno de colinas onduladas
	var terrain_mesh := _generate_hill_mesh(80.0, 48)

	_ground_mesh = MeshInstance3D.new()
	_ground_mesh.name = "PaintedGround"
	_ground_mesh.mesh = terrain_mesh
	_ground_mesh.material_override = ground_mat

	# Colisión de terreno
	var static_body := StaticBody3D.new()
	static_body.name = "GroundCollision"
	var col_shape := CollisionShape3D.new()
	col_shape.shape = terrain_mesh.create_trimesh_shape()
	static_body.add_child(col_shape)
	_ground_mesh.add_child(static_body)

	add_child(_ground_mesh)


func _generate_hill_mesh(extent: float, subdivisions: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step := extent / float(subdivisions)
	var half := extent * 0.5

	for j in range(subdivisions):
		for i in range(subdivisions):
			var x0 := -half + float(i) * step
			var z0 := -half + float(j) * step
			var x1 := x0 + step
			var z1 := z0 + step

			var y00 := _sample_hill_height(x0, z0)
			var y10 := _sample_hill_height(x1, z0)
			var y01 := _sample_hill_height(x0, z1)
			var y11 := _sample_hill_height(x1, z1)

			var p00 := Vector3(x0, y00, z0)
			var p10 := Vector3(x1, y10, z0)
			var p01 := Vector3(x0, y01, z1)
			var p11 := Vector3(x1, y11, z1)

			# Triángulo 1
			var n1 := (p10 - p00).cross(p01 - p00).normalized()
			st.set_normal(n1)
			st.set_uv(Vector2(float(i) / subdivisions, float(j) / subdivisions))
			st.add_vertex(p00)
			st.set_uv(Vector2(float(i + 1) / subdivisions, float(j) / subdivisions))
			st.add_vertex(p10)
			st.set_uv(Vector2(float(i) / subdivisions, float(j + 1) / subdivisions))
			st.add_vertex(p01)

			# Triángulo 2
			var n2 := (p11 - p10).cross(p01 - p10).normalized()
			st.set_normal(n2)
			st.set_uv(Vector2(float(i + 1) / subdivisions, float(j) / subdivisions))
			st.add_vertex(p10)
			st.set_uv(Vector2(float(i + 1) / subdivisions, float(j + 1) / subdivisions))
			st.add_vertex(p11)
			st.set_uv(Vector2(float(i) / subdivisions, float(j + 1) / subdivisions))
			st.add_vertex(p01)

	return st.commit()


func _setup_grass() -> void:
	_grass_adapter = GodotPaintedGrassAdapter.new(1.0, Callable(self, "_sample_hill_height"), _strokes_texture)
	_grass_adapter.name = "GrassSystem"
	add_child(_grass_adapter)


func _setup_trees() -> void:
	_tree_group = Node3D.new()
	_tree_group.name = "PaintedTrees"

	var crown_shader := load("res://assets/shaders/painted_valley/painted_tree_crown.gdshader") as Shader
	var crown_mat := ShaderMaterial.new()
	crown_mat.shader = crown_shader
	crown_mat.set_shader_parameter("u_spherical_strength", 0.92)

	# El Gran Roble de la colina (inspirado en TREE = fromValley(9, -13))
	var great_tree := _create_great_tree(crown_mat)
	var tree_x := 7.0
	var tree_z := -9.0
	great_tree.position = Vector3(tree_x, _sample_hill_height(tree_x, tree_z), tree_z)
	_tree_group.add_child(great_tree)

	# Árboles lejanos en la ladera
	var secondary_positions: Array[Vector2] = [
		Vector2(-14.0, -10.0),
		Vector2(18.0, 12.0),
		Vector2(-20.0, 15.0)
	]
	for sp in secondary_positions:
		var small_tree := _create_single_tree(crown_mat, 0.7)
		small_tree.position = Vector3(sp.x, _sample_hill_height(sp.x, sp.y), sp.y)
		_tree_group.add_child(small_tree)

	add_child(_tree_group)


func _create_great_tree(crown_material: Material) -> Node3D:
	var tree := Node3D.new()

	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.75
	cyl.height = 4.2
	trunk.mesh = cyl
	trunk.position = Vector3(0.0, 2.1, 0.0)
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.32, 0.22, 0.16)
	trunk.material_override = trunk_mat
	tree.add_child(trunk)

	# Copa masiva con tres esferas solapadas
	var crown_offsets: Array[Vector3] = [
		Vector3(0.0, 4.8, 0.0),
		Vector3(-1.2, 4.2, 0.8),
		Vector3(1.1, 4.4, -0.6)
	]
	for off in crown_offsets:
		var crown := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 2.4
		sphere.height = 4.0
		crown.mesh = sphere
		crown.position = off
		crown.material_override = crown_material
		tree.add_child(crown)

	return tree


func _create_single_tree(crown_material: Material, scale_factor: float = 1.0) -> Node3D:
	var tree := Node3D.new()
	tree.scale = Vector3.ONE * scale_factor

	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.2
	cyl.bottom_radius = 0.35
	cyl.height = 2.5
	trunk.mesh = cyl
	trunk.position = Vector3(0.0, 1.25, 0.0)
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.32, 0.22, 0.16)
	trunk.material_override = trunk_mat
	tree.add_child(trunk)

	var crown := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.6
	sphere.height = 2.8
	crown.mesh = sphere
	crown.position = Vector3(0.0, 3.2, 0.0)
	crown.material_override = crown_material
	tree.add_child(crown)

	return tree


func _setup_player() -> void:
	_player = GodotPlayerController.new()
	_player.name = "PlayerCharacter"
	var spawn_x := 0.0
	var spawn_z := 0.0
	_player.position = Vector3(spawn_x, _sample_hill_height(spawn_x, spawn_z) + 0.4, spawn_z)
	_player.setup(null, 1.4, 0.35)
	_player.enable_auto_physics_step(true)
	add_child(_player)


func _setup_post_process() -> void:
	_post_process_adapter = GodotPaintedPostProcessAdapter.new()
	_post_process_adapter.name = "PostProcessSystem"
	add_child(_post_process_adapter)


func _setup_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "SandboxHUD"

	var margin := MarginContainer.new()
	margin.offset_left = 20.0
	margin.offset_top = 20.0
	margin.offset_right = 740.0
	margin.offset_bottom = 120.0

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.12, 0.85)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14.0
	style.content_margin_top = 10.0
	style.content_margin_right = 14.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", style)

	_hud_label = Label.new()
	_update_hud_text()
	panel.add_child(_hud_label)
	margin.add_child(panel)
	_hud_layer.add_child(margin)
	add_child(_hud_layer)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			if _post_process_adapter != null:
				_post_process_adapter.toggle_effect()
				_update_hud_text()
		elif event.keycode == KEY_1:
			if _post_process_adapter != null:
				_post_process_adapter.set_paint_strength(1.0)
				_update_hud_text()
		elif event.keycode == KEY_2:
			if _post_process_adapter != null:
				_post_process_adapter.set_paint_strength(2.0)
				_update_hud_text()
		elif event.keycode == KEY_F1:
			get_tree().change_scene_to_file("res://src/scenes/boot_selector.tscn")


func _process(delta: float) -> void:
	# Cámara en 3ª persona siguiendo al Clavat Knight en el valle
	if _player != null and _camera != null:
		var target_pos := _player.global_position
		var desired_cam_pos := target_pos + Vector3(0.0, 3.2, 5.5)
		_camera.global_position = _camera.global_position.lerp(desired_cam_pos, 8.0 * delta)
		_camera.look_at(target_pos + Vector3(0.0, 1.0, 0.0), Vector3.UP)


func _update_hud_text() -> void:
	if _hud_label == null:
		return
	var active_str := "ACTIVO (Óleo + Inking)" if (_post_process_adapter != null and _post_process_adapter.is_effect_enabled()) else "DESACTIVADO (Render 3D Base)"
	_hud_label.text = "[PAINTED VALLEY SANDBOX - CLAVAT KNIGHT]\n" + \
		"Post-Proceso: %s\n" % active_str + \
		"[TAB]: Alternar Post-Proceso Kuwahara / Inking | [1/2]: Radio de Pincel\n" + \
		"[F1]: Volver al Selector de Escena | WASD: Mover | Espacio: Saltar | J/Z: Atacar"


func get_ground_mesh() -> MeshInstance3D:
	return _ground_mesh


func get_grass_adapter() -> GodotPaintedGrassAdapter:
	return _grass_adapter


func get_post_process_adapter() -> GodotPaintedPostProcessAdapter:
	return _post_process_adapter


func get_player() -> GodotPlayerController:
	return _player


func get_wanderer() -> CharacterBody3D:
	return _player

