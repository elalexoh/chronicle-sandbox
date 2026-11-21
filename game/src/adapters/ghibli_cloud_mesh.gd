@tool
class_name GhibliCloudMesh
extends Node3D
## Generador de Cúmulo de Mallas 3D Estilo Ghibli / Anime (Opción B).
## Agrupa un racimo de esferas (SphereMesh) con normales radiales unificadas
## y sombreado cel-shaded de 3 tonos.

enum Preset { DAY, SUNSET }

@export var preset: Preset = Preset.DAY:
	set(val):
		preset = val
		_apply_preset_internal(val)

@export_range(5.0, 80.0, 2.0) var cluster_radius: float = 28.0:
	set(val):
		cluster_radius = val
		_rebuild_cluster()

@export_range(0.0, 1.0, 0.05) var unify_normals: float = 0.90:
	set(val):
		unify_normals = val
		_update_material_params()

var _material: ShaderMaterial
var _cloud_center: Vector3 = Vector3.ZERO


func _ready() -> void:
	_setup_material()
	_rebuild_cluster()
	apply_preset(preset)


func _setup_material() -> void:
	var shader := load("res://src/shaders/clouds/ghibli_cloud_mesh.gdshader") as Shader
	if shader == null:
		return
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = shader


func _get_spheres_data() -> Array[Vector4]:
	return [
		Vector4(0.0, 0.0, 0.0, 1.0),        # Núcleo base
		Vector4(-0.35, 0.25, 0.1, 0.82),    # Lóbulo izquierdo
		Vector4(0.38, 0.28, -0.1, 0.84),    # Lóbulo derecho
		Vector4(-0.15, 0.65, 0.05, 0.75),   # Torre media
		Vector4(0.18, 0.68, -0.05, 0.72),   # Torre media-derecha
		Vector4(0.0, 1.10, 0.0, 0.58),      # Corona superior
		Vector4(-0.08, 1.35, 0.0, 0.42),    # Penacho cumulus
		Vector4(-0.60, -0.10, 0.15, 0.65),  # Flanco bajo izquierdo
		Vector4(0.62, -0.08, -0.12, 0.68),  # Flanco bajo derecho
		Vector4(0.10, -0.25, 0.35, 0.60),   # Saliente frontal
	]


func _rebuild_cluster() -> void:
	for child in get_children():
		child.queue_free()

	_setup_material()

	var spheres := _get_spheres_data()
	var sum_pos := Vector3.ZERO
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radial_segments = 32
	sphere_mesh.rings = 20

	for s in spheres:
		var pos := Vector3(s.x, s.y, s.z) * cluster_radius
		var r: float = s.w * cluster_radius
		sum_pos += pos

		var mi := MeshInstance3D.new()
		mi.mesh = sphere_mesh
		mi.scale = Vector3(r, r, r)
		mi.position = pos
		if _material != null:
			mi.material_override = _material
		add_child(mi)

	var local_center := sum_pos / float(spheres.size())
	_cloud_center = (global_position + local_center) if is_inside_tree() else (position + local_center)
	_update_material_params()


func update_cloud_center() -> void:
	var spheres := _get_spheres_data()
	var sum_pos := Vector3.ZERO
	for s in spheres:
		sum_pos += Vector3(s.x, s.y, s.z) * cluster_radius
	var local_center := sum_pos / float(spheres.size())
	_cloud_center = (global_position + local_center) if is_inside_tree() else (position + local_center)
	_update_material_params()


func apply_preset(p: Preset) -> void:
	preset = p


func _apply_preset_internal(p: Preset) -> void:
	if _material == null:
		_setup_material()
	if _material == null:
		return

	match p:
		Preset.DAY:
			_material.set_shader_parameter("u_color_highlight", Color(1.0, 1.0, 1.0))
			_material.set_shader_parameter("u_color_mid", Color(0.90, 0.94, 0.98))
			_material.set_shader_parameter("u_color_shadow", Color(0.68, 0.74, 0.86))
			_material.set_shader_parameter("u_color_rim", Color(1.0, 1.0, 0.95))
			_material.set_shader_parameter("u_sun_dir", Vector3(-0.35, 0.80, 0.48))
		Preset.SUNSET:
			_material.set_shader_parameter("u_color_highlight", Color(1.0, 0.88, 0.68))
			_material.set_shader_parameter("u_color_mid", Color(0.92, 0.60, 0.48))
			_material.set_shader_parameter("u_color_shadow", Color(0.50, 0.32, 0.52))
			_material.set_shader_parameter("u_color_rim", Color(1.0, 0.94, 0.78))
			_material.set_shader_parameter("u_sun_dir", Vector3(-0.65, 0.35, 0.65))

	_update_material_params()


func _update_material_params() -> void:
	if _material != null:
		_material.set_shader_parameter("u_cloud_center", _cloud_center)
		_material.set_shader_parameter("u_unify_normals", unify_normals)
