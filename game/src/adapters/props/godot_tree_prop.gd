@tool
extends Node3D
## Prefab aislado y reutilizable para árboles del bosque y otros mapas.

const TreeCanopyConfigScript := preload("res://src/core/props/tree_canopy_config.gd")

@export_group("Materiales")
@export var trunk_material: Material:
	set(value):
		trunk_material = value
		_apply_materials()

@export var leaves_material: Material:
	set(value):
		leaves_material = value
		_instance_leaves_material = null
		_apply_materials()

@export_group("Frondosidad (Copa)")
@export var override_canopy_density: bool = false:
	set(value):
		override_canopy_density = value
		_apply_materials()

@export_range(0.3, 2.5, 0.05) var canopy_leaves_scale: float = 1.0:
	set(value):
		canopy_leaves_scale = TreeCanopyConfigScript.clamp_leaves_scale(value)
		_apply_materials()

@export_range(0.1, 0.95, 0.01) var canopy_alpha_cutout: float = 0.5:
	set(value):
		canopy_alpha_cutout = TreeCanopyConfigScript.clamp_alpha_cutout(value)
		_apply_materials()

@export_group("Estilo de Follaje (Instancia)")
@export var override_foliage_style: bool = false:
	set(value):
		override_foliage_style = value
		_apply_materials()

@export var foliage_color: Color = Color(0.365, 0.659, 0.176, 1.0):
	set(value):
		foliage_color = value
		_apply_materials()

@export var foliage_alpha_texture: Texture2D = null:
	set(value):
		foliage_alpha_texture = value
		_apply_materials()

@export_range(1.0, 8.0, 1.0) var foliage_light_steps: float = 5.0:
	set(value):
		foliage_light_steps = TreeCanopyConfigScript.clamp_light_steps(value)
		_apply_materials()

@export_range(0.0, 2.0, 0.05) var foliage_leaf_bend_amount: float = 0.7:
	set(value):
		foliage_leaf_bend_amount = TreeCanopyConfigScript.clamp_leaf_bend(value)
		_apply_materials()

@export_group("Colisión")
@export var collision_enabled: bool = true:
	set(value):
		collision_enabled = value
		_apply_collision()

@export_range(0.1, 2.0, 0.05) var trunk_collision_radius: float = 0.75:
	set(value):
		trunk_collision_radius = value
		_apply_collision()

@export_range(1.0, 10.0, 0.5) var trunk_collision_height: float = 3.0:
	set(value):
		trunk_collision_height = value
		_apply_collision()

@export_group("Partículas")
@export var emit_leaf_particles: bool = false:
	set(value):
		emit_leaf_particles = value
		_apply_particles()

@export var sync_particle_color_with_leaves: bool = true:
	set(value):
		sync_particle_color_with_leaves = value
		sync_particle_color()

@export var custom_particle_color: Color = Color(0.365, 0.659, 0.176, 1.0):
	set(value):
		custom_particle_color = value
		sync_particle_color()


var _instance_leaves_material: Material = null


func _ready() -> void:
	set_notify_transform(true)
	_apply_materials()
	_apply_collision()
	_apply_particles()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_sync_static_body_transform()


func _apply_materials() -> void:
	var model: Node3D = get_node_or_null("Model") as Node3D
	if model == null:
		return
	var trunk_mesh: MeshInstance3D = _find_mesh_by_prefix(model, "trunk")
	if trunk_mesh != null and trunk_material != null:
		trunk_mesh.set_surface_override_material(0, trunk_material)
	var leaves_mesh: MeshInstance3D = _find_mesh_by_prefix(model, "leaves")
	if leaves_mesh != null and leaves_material != null:
		leaves_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leaves_mesh.set_surface_override_material(0, _resolve_effective_leaves_material())
	sync_particle_color()


func _resolve_effective_leaves_material() -> Material:
	if not override_canopy_density and not override_foliage_style:
		return leaves_material
	if _instance_leaves_material == null:
		_instance_leaves_material = leaves_material.duplicate()
	var mat := _instance_leaves_material as ShaderMaterial
	if mat != null:
		var base_mat := leaves_material as ShaderMaterial
		var base_scale := float(base_mat.get_shader_parameter("leaves_scale")) if base_mat != null and base_mat.get_shader_parameter("leaves_scale") != null else TreeCanopyConfigScript.DEFAULT_LEAVES_SCALE
		var base_cutout := float(base_mat.get_shader_parameter("alpha_cutout")) if base_mat != null and base_mat.get_shader_parameter("alpha_cutout") != null else TreeCanopyConfigScript.DEFAULT_ALPHA_CUTOUT
		var density := TreeCanopyConfigScript.resolve_params(override_canopy_density, canopy_leaves_scale, canopy_alpha_cutout, base_scale, base_cutout)
		mat.set_shader_parameter("leaves_scale", density["leaves_scale"])
		mat.set_shader_parameter("alpha_cutout", density["alpha_cutout"])

		var base_color_val: Variant = base_mat.get_shader_parameter("color") if base_mat != null else null
		var base_color: Color = base_color_val if base_color_val is Color else Color(0.365, 0.659, 0.176, 1.0)
		var base_steps := float(base_mat.get_shader_parameter("light_steps")) if base_mat != null and base_mat.get_shader_parameter("light_steps") != null else TreeCanopyConfigScript.DEFAULT_LIGHT_STEPS
		var base_bend := float(base_mat.get_shader_parameter("leaf_bend_amount")) if base_mat != null and base_mat.get_shader_parameter("leaf_bend_amount") != null else TreeCanopyConfigScript.DEFAULT_LEAF_BEND
		var style := TreeCanopyConfigScript.resolve_style_params(override_foliage_style, foliage_color, foliage_light_steps, foliage_leaf_bend_amount, base_color, base_steps, base_bend)
		mat.set_shader_parameter("color", style["color"])
		mat.set_shader_parameter("light_steps", style["light_steps"])
		mat.set_shader_parameter("leaf_bend_amount", style["leaf_bend_amount"])
		var base_alpha: Variant = base_mat.get_shader_parameter("alpha") if base_mat != null else null
		mat.set_shader_parameter("alpha", foliage_alpha_texture if (override_foliage_style and foliage_alpha_texture != null) else base_alpha)
	return _instance_leaves_material


func _apply_particles() -> void:
	var particles: GPUParticles3D = get_node_or_null("LeafParticles") as GPUParticles3D
	if particles == null:
		return
	particles.emitting = emit_leaf_particles
	particles.visible = emit_leaf_particles
	sync_particle_color()


func sync_particle_color() -> void:
	var particles: GPUParticles3D = get_node_or_null("LeafParticles") as GPUParticles3D
	if particles == null or particles.draw_pass_1 == null:
		return
	var target_color: Color = custom_particle_color
	var source_mat := _resolve_effective_leaves_material() as ShaderMaterial
	if sync_particle_color_with_leaves and source_mat != null:
		var leaf_color: Variant = source_mat.get_shader_parameter("color")
		if leaf_color is Color:
			target_color = leaf_color
	if not particles.has_meta("_unique_draw_pass"):
		var unique_mesh: Mesh = particles.draw_pass_1.duplicate()
		if unique_mesh is QuadMesh and (unique_mesh as QuadMesh).material != null:
			(unique_mesh as QuadMesh).material = (unique_mesh as QuadMesh).material.duplicate()
		particles.draw_pass_1 = unique_mesh
		particles.set_meta("_unique_draw_pass", true)
	var quad: QuadMesh = particles.draw_pass_1 as QuadMesh
	if quad != null and quad.material is ShaderMaterial:
		(quad.material as ShaderMaterial).set_shader_parameter("albedo", target_color)


func _find_mesh_by_prefix(root: Node, prefix: String) -> MeshInstance3D:
	for child in root.get_children():
		if child is MeshInstance3D and child.name.begins_with(prefix):
			return child as MeshInstance3D
	return null


func _apply_collision() -> void:
	_sync_static_body_transform()
	var col_shape: CollisionShape3D = get_node_or_null("TreeStaticBody/TreeCollisionShape") as CollisionShape3D
	if col_shape == null:
		return
	col_shape.disabled = not collision_enabled
	var cyl: CylinderShape3D = col_shape.shape as CylinderShape3D
	if cyl != null:
		cyl.radius = trunk_collision_radius
		cyl.height = trunk_collision_height
	col_shape.position = Vector3(0.0, trunk_collision_height * 0.5, 0.0)


func _sync_static_body_transform() -> void:
	var body: StaticBody3D = get_node_or_null("TreeStaticBody") as StaticBody3D
	if body == null:
		return
	body.top_level = true
	var t_pos: Vector3 = global_position if is_inside_tree() else position
	body.position = Vector3(t_pos.x, 0.0, t_pos.z)
	body.rotation = Vector3.ZERO
