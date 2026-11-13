class_name GodotPaintedPostProcessAdapter
extends Node3D
## Adaptador visual de Post-Proceso Pictórico para Painted Valley.
## Instancia un MeshInstance3D con QuadMesh (espacio de pantalla) y painted_post_process.gdshader.

var _quad_mesh_instance: MeshInstance3D
var _shader_material: ShaderMaterial
var _is_effect_enabled: bool = true


func _init() -> void:
	_build_components()


func _build_components() -> void:
	_quad_mesh_instance = MeshInstance3D.new()
	_quad_mesh_instance.name = "PaintedPostProcessQuad"

	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	quad.flip_faces = true
	_quad_mesh_instance.mesh = quad
	_quad_mesh_instance.extra_cull_margin = 16384.0

	var shader := load("res://assets/shaders/painted_valley/painted_post_process.gdshader") as Shader
	if shader != null:
		_shader_material = ShaderMaterial.new()
		_shader_material.shader = shader
		_quad_mesh_instance.material_override = _shader_material

	add_child(_quad_mesh_instance)


func set_effect_enabled(enabled: bool) -> void:
	_is_effect_enabled = enabled
	if _shader_material != null:
		_shader_material.set_shader_parameter("u_enabled", enabled)
	if _quad_mesh_instance != null:
		_quad_mesh_instance.visible = enabled


func is_effect_enabled() -> bool:
	return _is_effect_enabled


func toggle_effect() -> bool:
	set_effect_enabled(not _is_effect_enabled)
	return _is_effect_enabled


func set_paint_strength(strength: float) -> void:
	if _shader_material != null:
		_shader_material.set_shader_parameter("u_paint_strength", clampf(strength, 0.0, 3.0))


func set_ink_strength(strength: float) -> void:
	if _shader_material != null:
		_shader_material.set_shader_parameter("u_ink_strength", clampf(strength, 0.0, 1.0))


func set_exposure(exposure: float) -> void:
	if _shader_material != null:
		_shader_material.set_shader_parameter("u_exposure", maxf(exposure, 0.1))


func get_shader_material() -> ShaderMaterial:
	return _shader_material


func get_quad_mesh_instance() -> MeshInstance3D:
	return _quad_mesh_instance
