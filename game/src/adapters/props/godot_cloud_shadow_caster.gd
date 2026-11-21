@tool
class_name GodotCloudShadowCaster
extends Node3D

## Proyector 3D invisible (SHADOWS_ONLY) que simula sombras de nubes desplazándose sobre el bosque.
## Muestra un gizmo translúcido únicamente en el editor y no genera colisiones físicas.

enum CloudShape {
	LOBED = 0,
	ELLIPSE = 1,
	DISC = 2,
	TEXTURE = 3,
}

# Offsets y escalas relativas para componer una silueta orgánica de nube lobulada
const LOBED_PARTS: Array[Dictionary] = [
	{"offset": Vector2(0.0, 0.0), "scale": Vector2(0.55, 0.50)},
	{"offset": Vector2(-0.34, 0.06), "scale": Vector2(0.36, 0.34)},
	{"offset": Vector2(0.35, -0.05), "scale": Vector2(0.38, 0.32)},
	{"offset": Vector2(-0.10, -0.28), "scale": Vector2(0.34, 0.28)},
	{"offset": Vector2(0.14, 0.27), "scale": Vector2(0.32, 0.28)},
]

@export_group("Sombra de Nube")
@export var enabled: bool = true:
	set(value):
		enabled = value
		_refresh_visuals()

@export var cloud_shape: CloudShape = CloudShape.LOBED:
	set(value):
		cloud_shape = value
		_rebuild_meshes()

@export var cloud_texture: Texture2D = null:
	set(value):
		cloud_texture = value
		if cloud_shape == CloudShape.TEXTURE:
			_rebuild_meshes()

@export_range(0.05, 0.95, 0.05) var alpha_scissor_threshold: float = 0.5:
	set(value):
		alpha_scissor_threshold = clampf(value, 0.05, 0.95)
		if cloud_shape == CloudShape.TEXTURE:
			_rebuild_meshes()

@export_range(0.0, 0.15, 0.005) var morph_strength: float = 0.035:
	set(value):
		morph_strength = clampf(value, 0.0, 0.15)
		if cloud_shape == CloudShape.TEXTURE:
			_rebuild_meshes()

@export_range(0.0, 2.0, 0.05) var morph_speed: float = 0.35:
	set(value):
		morph_speed = maxf(value, 0.0)
		if cloud_shape == CloudShape.TEXTURE:
			_rebuild_meshes()

@export var size_xz: Vector2 = Vector2(12.0, 8.5):
	set(value):
		size_xz = Vector2(maxf(value.x, 1.0), maxf(value.y, 1.0))
		_refresh_visuals()

@export_range(0.1, 3.0, 0.05) var speed_multiplier: float = 1.0:
	set(value):
		speed_multiplier = maxf(value, 0.0)

@export var show_editor_gizmo: bool = true:
	set(value):
		show_editor_gizmo = value
		_refresh_visuals()

var _shadow_root: Node3D = null
var _gizmo_root: Node3D = null
var _global_enabled: bool = true
var _global_scale: float = 1.0


func _enter_tree() -> void:
	_rebuild_meshes()


## Aplica parámetros globales desde ForestLevel manteniendo limpia la escala/visibilidad local.
func apply_global_settings(global_enabled: bool, altitude_y: float, global_scale: float) -> void:
	_global_enabled = global_enabled
	_global_scale = maxf(global_scale, 0.1)
	position.y = altitude_y
	_refresh_visuals()


## Devuelve todas las mallas proyectoras internas (útil para tests de contrato).
func get_shadow_meshes() -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if _shadow_root == null or not is_instance_valid(_shadow_root):
		return result
	for child in _shadow_root.get_children():
		var mesh_inst := child as MeshInstance3D
		if mesh_inst != null:
			result.append(mesh_inst)
	return result


func _rebuild_meshes() -> void:
	_clear_internal_roots()

	_shadow_root = Node3D.new()
	_shadow_root.name = "_CloudShadowMeshes"
	add_child(_shadow_root)

	if Engine.is_editor_hint():
		_gizmo_root = Node3D.new()
		_gizmo_root.name = "_CloudEditorGizmo"
		add_child(_gizmo_root)

	var disc_mesh := CylinderMesh.new()
	disc_mesh.top_radius = 1.0
	disc_mesh.bottom_radius = 1.0
	disc_mesh.height = 0.2
	disc_mesh.radial_segments = 20

	var gizmo_mat: StandardMaterial3D = null
	if _gizmo_root != null:
		gizmo_mat = StandardMaterial3D.new()
		gizmo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gizmo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gizmo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		gizmo_mat.albedo_color = Color(0.75, 0.85, 1.0, 0.18)

	if cloud_shape == CloudShape.TEXTURE:
		_build_textured_plane(gizmo_mat)
	elif cloud_shape == CloudShape.LOBED:
		for part in LOBED_PARTS:
			var offset: Vector2 = part["offset"]
			var part_scale: Vector2 = part["scale"]
			_add_part_mesh(disc_mesh, offset, part_scale, gizmo_mat)
	elif cloud_shape == CloudShape.ELLIPSE:
		_add_part_mesh(disc_mesh, Vector2.ZERO, Vector2(0.5, 0.5), gizmo_mat)
	else:
		_add_part_mesh(disc_mesh, Vector2.ZERO, Vector2(0.5, 0.5), gizmo_mat)

	_refresh_visuals()


func _build_textured_plane(gizmo_mat: StandardMaterial3D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.0, 1.0)

	var shadow_shader := Shader.new()
	shadow_shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cloud_mask : source_color, filter_nearest;
uniform float alpha_scissor_threshold : hint_range(0.05, 0.95, 0.05) = 0.5;
uniform float morph_strength = 0.035;
uniform float morph_speed = 0.35;
void fragment() {
	float t = TIME * morph_speed;
	vec2 warp = vec2(
		sin(UV.y * 6.2831 + t) * 0.6 + cos(UV.x * 4.5 - t * 0.7) * 0.4,
		cos(UV.x * 6.2831 + t * 0.85) * 0.6 + sin(UV.y * 4.5 + t * 0.6) * 0.4
	) * morph_strength;
	vec2 warped_uv = clamp(UV + warp, vec2(0.0), vec2(1.0));
	vec4 tex = texture(cloud_mask, warped_uv);
	float mask = tex.r * tex.a;
	ALBEDO = vec3(1.0);
	ALPHA = mask;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor_threshold;
}
"""

	var shadow_mat := ShaderMaterial.new()
	shadow_mat.shader = shadow_shader
	shadow_mat.set_shader_parameter("alpha_scissor_threshold", alpha_scissor_threshold)
	shadow_mat.set_shader_parameter("morph_strength", morph_strength)
	shadow_mat.set_shader_parameter("morph_speed", morph_speed)
	if cloud_texture != null:
		shadow_mat.set_shader_parameter("cloud_mask", cloud_texture)

	var shadow_mesh := MeshInstance3D.new()
	shadow_mesh.mesh = plane
	shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow_mesh.material_override = shadow_mat
	_shadow_root.add_child(shadow_mesh)

	if _gizmo_root != null and gizmo_mat != null:
		var gizmo_shader := Shader.new()
		gizmo_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D cloud_mask : source_color, filter_nearest;
uniform float alpha_scissor_threshold : hint_range(0.05, 0.95, 0.05) = 0.5;
void fragment() {
	vec4 tex = texture(cloud_mask, UV);
	float mask = tex.r * tex.a;
	if (mask < alpha_scissor_threshold) {
		discard;
	}
	ALBEDO = vec3(0.75, 0.85, 1.0);
	ALPHA = 0.22;
}
"""
		var gizmo_shader_mat := ShaderMaterial.new()
		gizmo_shader_mat.shader = gizmo_shader
		gizmo_shader_mat.set_shader_parameter("alpha_scissor_threshold", alpha_scissor_threshold)
		if cloud_texture != null:
			gizmo_shader_mat.set_shader_parameter("cloud_mask", cloud_texture)
		var gizmo_mesh := MeshInstance3D.new()
		gizmo_mesh.mesh = plane
		gizmo_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gizmo_mesh.material_override = gizmo_shader_mat
		gizmo_mesh.position = Vector3(0.0, -0.05, 0.0)
		_gizmo_root.add_child(gizmo_mesh)


func _add_part_mesh(
	shared_mesh: Mesh,
	offset_norm: Vector2,
	scale_norm: Vector2,
	gizmo_mat: StandardMaterial3D
) -> void:
	var shadow_mesh := MeshInstance3D.new()
	shadow_mesh.mesh = shared_mesh
	shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow_mesh.position = Vector3(offset_norm.x, 0.0, offset_norm.y)
	shadow_mesh.scale = Vector3(scale_norm.x * 2.0, 1.0, scale_norm.y * 2.0)
	_shadow_root.add_child(shadow_mesh)

	if _gizmo_root != null and gizmo_mat != null:
		var gizmo_mesh := MeshInstance3D.new()
		gizmo_mesh.mesh = shared_mesh
		gizmo_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gizmo_mesh.material_override = gizmo_mat
		gizmo_mesh.position = Vector3(offset_norm.x, -0.05, offset_norm.y)
		gizmo_mesh.scale = Vector3(scale_norm.x * 2.0, 0.25, scale_norm.y * 2.0)
		_gizmo_root.add_child(gizmo_mesh)


func _refresh_visuals() -> void:
	var active: bool = enabled and _global_enabled
	var eff_x: float = size_xz.x * _global_scale
	var eff_z: float = (size_xz.x if cloud_shape == CloudShape.DISC else size_xz.y) * _global_scale
	var target_scale := Vector3(eff_x, 1.0, eff_z)

	if _shadow_root != null and is_instance_valid(_shadow_root):
		_shadow_root.visible = active
		_shadow_root.scale = target_scale

	if _gizmo_root != null and is_instance_valid(_gizmo_root):
		_gizmo_root.visible = Engine.is_editor_hint() and show_editor_gizmo and active
		_gizmo_root.scale = target_scale


func _clear_internal_roots() -> void:
	if _shadow_root != null and is_instance_valid(_shadow_root):
		_shadow_root.queue_free()
		_shadow_root = null
	if _gizmo_root != null and is_instance_valid(_gizmo_root):
		_gizmo_root.queue_free()
		_gizmo_root = null
