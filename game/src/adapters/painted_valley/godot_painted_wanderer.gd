class_name GodotPaintedWanderer
extends CharacterBody3D
## El Caminante de Painted Valley ("The Wanderer").
## Carga starter-man.glb con su sombrero de paja de ala ancha, capa azul,
## paleta cel-shading exacta (CLOTHES) y salida de Ink IDs para el pase de post-proceso.

const SPEED: float = 4.5
const ROTATION_SPEED: float = 10.0

var _model_root: Node3D
var _anim_player: AnimationPlayer
var _hat_mesh: MeshInstance3D
var _cloak_mesh: MeshInstance3D


func _ready() -> void:
	_build_character_visuals()


func _build_character_visuals() -> void:
	_model_root = Node3D.new()
	_model_root.name = "ModelPivot"
	add_child(_model_root)

	var man_scene := load("res://assets/models/painted_valley/starter-man.glb") as PackedScene
	if man_scene != null:
		var man_instance := man_scene.instantiate()
		_model_root.add_child(man_instance)
		_apply_cel_materials_to_man(man_instance)

	_build_straw_hat()
	_build_blue_cloak()
	_build_collision()


func _apply_cel_materials_to_man(node: Node) -> void:
	var cel_shader := load("res://assets/shaders/painted_valley/painted_cel.gdshader") as Shader
	if cel_shader == null:
		return

	# Paleta exacta de Painted Valley (CLOTHES & INK)
	var mat_shirt := _create_cel_mat(cel_shader, Color(0.92, 0.86, 0.72), Color(0.52, 0.52, 0.66), 0.18)
	var mat_boots := _create_cel_mat(cel_shader, Color(0.30, 0.19, 0.12), Color(0.15, 0.09, 0.08), 0.12)
	var mat_skin := _create_cel_mat(cel_shader, Color(0.95, 0.68, 0.50), Color(0.62, 0.36, 0.30), 0.21)
	var mat_hair := _create_cel_mat(cel_shader, Color(0.24, 0.15, 0.09), Color(0.11, 0.07, 0.07), 0.09)

	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_inst := child as MeshInstance3D
		var m_name := mesh_inst.name.to_lower()

		if "eyebrow" in m_name or "eyelash" in m_name:
			mesh_inst.visible = false
			continue

		if "casualsuit" in m_name or "shirt" in m_name:
			mesh_inst.material_override = mat_shirt
		elif "shoes" in m_name or "boot" in m_name:
			mesh_inst.material_override = mat_boots
		elif "short" in m_name or "hair" in m_name:
			mesh_inst.material_override = mat_hair
		elif "high-poly" in m_name or "eye" in m_name:
			mesh_inst.material_override = mat_hair
		else:
			mesh_inst.material_override = mat_skin


func _create_cel_mat(shader: Shader, lit: Color, shade: Color, ink_id: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("u_lit_color", Vector3(lit.r, lit.g, lit.b))
	mat.set_shader_parameter("u_shade_color", Vector3(shade.r, shade.g, shade.b))
	mat.set_shader_parameter("u_ink_id", ink_id)
	return mat


func _build_straw_hat() -> void:
	# Sombrero de paja cónico de ala ancha
	_hat_mesh = MeshInstance3D.new()
	_hat_mesh.name = "StrawHat"

	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.48
	cyl.height = 0.22
	cyl.radial_segments = 24
	_hat_mesh.mesh = cyl
	_hat_mesh.position = Vector3(0.0, 1.82, -0.02)
	_hat_mesh.rotation.x = -0.08

	var cel_shader := load("res://assets/shaders/painted_valley/painted_cel.gdshader") as Shader
	if cel_shader != null:
		# Color HAT: lit [0.95, 0.74, 0.34], shade [0.66, 0.46, 0.26], ink 0.06
		_hat_mesh.material_override = _create_cel_mat(cel_shader, Color(0.95, 0.74, 0.34), Color(0.66, 0.46, 0.26), 0.06)

	_model_root.add_child(_hat_mesh)


func _build_blue_cloak() -> void:
	# Capa azul ondeante estilo anime tradicional
	_cloak_mesh = MeshInstance3D.new()
	_cloak_mesh.name = "BlueCloak"

	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.26
	cyl.bottom_radius = 0.54
	cyl.height = 1.35
	cyl.radial_segments = 20
	_cloak_mesh.mesh = cyl
	_cloak_mesh.position = Vector3(0.0, 0.98, -0.04)

	var cel_shader := load("res://assets/shaders/painted_valley/painted_cel.gdshader") as Shader
	if cel_shader != null:
		# Color CLOAK: lit [0.14, 0.32, 0.64], shade [0.07, 0.13, 0.40], ink 0.03
		_cloak_mesh.material_override = _create_cel_mat(cel_shader, Color(0.14, 0.32, 0.64), Color(0.07, 0.13, 0.40), 0.03)

	_model_root.add_child(_cloak_mesh)


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	col.name = "CapsuleCollision"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	col.shape = capsule
	col.position = Vector3(0.0, 0.9, 0.0)
	add_child(col)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta

	# Movimiento en base a inputs de teclado o cruceta
	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1.0

	if input_dir.length_squared() > 0.01:
		input_dir = input_dir.normalized()
		var move_vec := Vector3(input_dir.x, 0.0, input_dir.y)
		velocity.x = move_vec.x * SPEED
		velocity.z = move_vec.z * SPEED

		var target_angle := atan2(-move_vec.x, -move_vec.z)
		_model_root.rotation.y = lerp_angle(_model_root.rotation.y, target_angle, ROTATION_SPEED * delta)

		# Ondulación suave de la capa al caminar
		if _cloak_mesh != null:
			_cloak_mesh.rotation.x = sin(Time.get_ticks_msec() * 0.012) * 0.12
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, SPEED * 8.0 * delta)
		if _cloak_mesh != null:
			_cloak_mesh.rotation.x = move_toward(_cloak_mesh.rotation.x, 0.0, delta * 2.0)

	move_and_slide()
