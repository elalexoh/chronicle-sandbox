class_name GodotPaintedGrassAdapter
extends Node3D
## Adaptador visual de Pasto basado en el método de:
## 3D Pixel Art Vegetation Tutorial (Godot 4.5 / 4.7).
## Utiliza quads con billboards orientados a la cámara, textura recortada por alpha
## (grass_round.png), tres anillos concéntricos y desplazamiento ondulatorio por ruido de viento.

var _ring_nodes: Array[MultiMeshInstance3D] = []
var _materials: Array[ShaderMaterial] = []
var _total_count: int = 0


func _init(density_scale: float = 1.0, height_func: Callable = Callable(), noise_texture: Texture2D = null) -> void:
	_build_vegetation_grass(density_scale, height_func, noise_texture)


func _build_vegetation_grass(density_scale: float, height_func: Callable, noise_texture: Texture2D) -> void:
	var shader := load("res://assets/shaders/painted_valley/painted_grass.gdshader") as Shader
	if shader == null:
		return

	var grass_alpha_tex := load("res://assets/textures/painted_valley/grass_round.png") as Texture2D

	# Creamos 3 anillos concéntricos (Near, Mid, Far) para optimización y cobertura de campo
	# 1. Anillo Near (0m a 8m, quads de tamaño estándar 1.1x1.1)
	var count_near := int(1800 * density_scale)
	var mesh_near := _create_grass_plane_mesh(1.1, 1.1)
	var mat_near := _create_material(shader, grass_alpha_tex, noise_texture, Color(0.12, 0.58, 0.18, 1.0), 1.0)
	_build_ring("GrassRing_Near", mesh_near, mat_near, count_near, 0.5, 8.5, 101, height_func, 0.85, 1.25)

	# 2. Anillo Mid (8m a 24m, quads ligeramente más grandes 1.4x1.3 para densidad visual)
	var count_mid := int(2200 * density_scale)
	var mesh_mid := _create_grass_plane_mesh(1.4, 1.3)
	var mat_mid := _create_material(shader, grass_alpha_tex, noise_texture, Color(0.14, 0.55, 0.17, 1.0), 1.1)
	_build_ring("GrassRing_Mid", mesh_mid, mat_mid, count_mid, 8.0, 24.0, 202, height_func, 1.0, 1.4)

	# 3. Anillo Far (22m a 55m, quads amplios 2.0x1.6 para el horizonte)
	var count_far := int(1800 * density_scale)
	var mesh_far := _create_grass_plane_mesh(2.0, 1.6)
	var mat_far := _create_material(shader, grass_alpha_tex, noise_texture, Color(0.16, 0.52, 0.19, 1.0), 1.2)
	_build_ring("GrassRing_Far", mesh_far, mat_far, count_far, 22.0, 52.0, 303, height_func, 1.2, 1.8)

	_total_count = count_near + count_mid + count_far


func _create_material(
	shader: Shader,
	alpha_tex: Texture2D,
	noise_tex: Texture2D,
	color: Color,
	bend_amount: float
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grass_color", color)
	mat.set_shader_parameter("grass_alpha", alpha_tex)
	mat.set_shader_parameter("grass_bend_amount", bend_amount)
	mat.set_shader_parameter("sway_back", 1.0)
	mat.set_shader_parameter("wind_speed", 0.08)
	mat.set_shader_parameter("wind_strength", 0.35)
	mat.set_shader_parameter("wind_scale", 0.03)

	if noise_tex != null:
		mat.set_shader_parameter("wind_noise", noise_tex)

	_materials.append(mat)
	return mat


func _create_grass_plane_mesh(width: float, height: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_w := width * 0.5
	var p_bl := Vector3(-half_w, 0.0, 0.0)
	var p_br := Vector3(half_w, 0.0, 0.0)
	var p_tl := Vector3(-half_w, height, 0.0)
	var p_tr := Vector3(half_w, height, 0.0)

	st.set_normal(Vector3(0, 0, 1))
	st.set_uv(Vector2(0, 1))
	st.add_vertex(p_bl)
	st.set_uv(Vector2(1, 1))
	st.add_vertex(p_br)
	st.set_uv(Vector2(1, 0))
	st.add_vertex(p_tr)

	st.set_normal(Vector3(0, 0, 1))
	st.set_uv(Vector2(0, 1))
	st.add_vertex(p_bl)
	st.set_uv(Vector2(1, 0))
	st.add_vertex(p_tr)
	st.set_uv(Vector2(0, 0))
	st.add_vertex(p_tl)

	return st.commit()


func _build_ring(
	ring_name: String,
	mesh: Mesh,
	material: Material,
	count: int,
	min_radius: float,
	max_radius: float,
	seed_val: int,
	height_func: Callable,
	min_scale: float,
	max_scale: float
) -> void:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = ring_name

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count

	var rng := PaintedStrokesGenerator.Mulberry32.new(seed_val)
	var delta_r := max_radius - min_radius

	for i in range(count):
		var r := min_radius + sqrt(rng.next_float()) * delta_r
		var angle := rng.next_float() * TAU
		var x := cos(angle) * r
		var z := sin(angle) * r
		var y := 0.0
		if height_func.is_valid():
			y = float(height_func.call(x, z))

		var s := min_scale + rng.next_float() * (max_scale - min_scale)
		var t := Transform3D()
		t = t.scaled(Vector3(s, s, s))
		t.origin = Vector3(x, y, z)
		mm.set_instance_transform(i, t)

	mmi.material_override = material
	mmi.multimesh = mm
	add_child(mmi)
	_ring_nodes.append(mmi)


func update_strokes_texture(tex: Texture2D) -> void:
	if tex != null:
		for mat in _materials:
			mat.set_shader_parameter("wind_noise", tex)


func get_instance_count() -> int:
	return _total_count


func get_ring_nodes() -> Array[MultiMeshInstance3D]:
	return _ring_nodes
