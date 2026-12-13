@tool
class_name GodotElementalReceptor
extends Node3D
## Adaptador @tool Editor-First para Receptores y Obstáculos Elementales en maqueta Cyclops.
## Se representa con un bloque identificado por color y Label3D; si `is_obstacle` es true,
## bloquea el paso con StaticBody3D hasta recibir el hechizo requerido.

signal activated_changed(receptor_id: String, active: bool)
signal spell_rejected(receptor_id: String, attempted_element: String)

@export_group("Receptor Elemental")
@export var receptor_id: String = "receptor_1":
	set(value):
		receptor_id = value
		_refresh_visuals()
@export_enum("PYRA", "CRIO", "FULGOR", "ANY") var required_element: String = "PYRA":
	set(value):
		required_element = value
		_refresh_visuals()
@export var is_obstacle: bool = false:
	set(value):
		is_obstacle = value
		_rebuild_geometry()
@export var output_target_id: String = "north_gate"
@export_range(0.5, 4.0, 0.1) var trigger_radius: float = 1.65
@export_range(0.4, 4.0, 0.05) var max_vertical_dist: float = 1.25
@export var allow_target_ring_snap_on_top: bool = false:
	set(value):
		allow_target_ring_snap_on_top = value
		if _body != null:
			_body.set_meta("allow_target_ring_snap_on_top", allow_target_ring_snap_on_top)

@export_group("Maqueta Visual (Cyclops)")
@export var block_size: Vector3 = Vector3(1.0, 1.0, 1.0):
	set(value):
		block_size = value
		_rebuild_geometry()
@export var inactive_color: Color = Color(0.28, 0.30, 0.36, 1.0):
	set(value):
		inactive_color = value
		_refresh_visuals()
@export var active_color: Color = Color(1.0, 0.52, 0.18, 1.0):
	set(value):
		active_color = value
		_refresh_visuals()
@export var show_label: bool = true:
	set(value):
		show_label = value
		_refresh_visuals()

@export_group("Game Feel & VFX")
@export var burst_particles_enabled: bool = true
@export_range(0.0, 0.5, 0.02) var obstacle_shake_intensity: float = 0.20
@export_range(0.05, 0.5, 0.02) var obstacle_shake_duration: float = 0.22
@export_range(0.01, 0.15, 0.01) var reject_shake_amp: float = 0.05

var _core: ElementalReceptorCore = null
var _mesh_inst: MeshInstance3D = null
var _body: StaticBody3D = null
var _col_shape: CollisionShape3D = null
var _label: Label3D = null
var _material: StandardMaterial3D = null
var _burst_particles: CPUParticles3D = null
var _anim_tween: Tween = null
var _reject_timer_sec: float = 0.0


func _ready() -> void:
	_ensure_nodes()
	_rebuild_geometry()
	_refresh_visuals()
	if not Engine.is_editor_hint():
		_core = ElementalReceptorCore.new(
			receptor_id,
			global_position if is_inside_tree() else position,
			required_element,
			trigger_radius,
			is_obstacle,
			max_vertical_dist
		)


func get_core() -> ElementalReceptorCore:
	if _core == null:
		_core = ElementalReceptorCore.new(
			receptor_id,
			global_position if is_inside_tree() else position,
			required_element,
			trigger_radius,
			is_obstacle,
			max_vertical_dist
		)
	return _core


func try_activate_by_spell(spell_pos: Vector3, element: String, spell_radius: float = 1.65) -> bool:
	var core: ElementalReceptorCore = get_core()
	core.position = global_position if is_inside_tree() else position
	core.max_vertical_dist = maxf(0.2, max_vertical_dist)
	var was_activated: bool = core.is_activated
	var changed: bool = core.try_activate_by_spell(spell_pos, element, spell_radius)
	if changed:
		_apply_activation_state(true)
		activated_changed.emit(receptor_id, true)
		return true
	if not was_activated:
		var horiz_dist: float = Vector2(spell_pos.x - core.position.x, spell_pos.z - core.position.z).length()
		var vert_dist: float = absf(spell_pos.y - core.position.y)
		if horiz_dist <= (trigger_radius + spell_radius) and vert_dist <= core.max_vertical_dist:
			trigger_reject_feedback()
			spell_rejected.emit(receptor_id, element)
	return false


func is_activated() -> bool:
	return _core != null and _core.is_activated


func force_activate() -> void:
	var core: ElementalReceptorCore = get_core()
	if not core.is_activated:
		core.is_activated = true
		_apply_activation_state(false)
		activated_changed.emit(receptor_id, true)


func reset_receptor() -> void:
	if _core != null:
		_core.reset()
	_apply_activation_state(false)
	activated_changed.emit(receptor_id, false)


func trigger_reject_feedback() -> void:
	_reject_timer_sec = 0.22
	_emit_burst(Color(0.75, 0.78, 0.82, 0.85))


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _mesh_inst == null:
		return
	if _reject_timer_sec > 0.0:
		_reject_timer_sec = maxf(0.0, _reject_timer_sec - delta)
		var wave: float = sin(_reject_timer_sec * 65.0) * (_reject_timer_sec / 0.22)
		_mesh_inst.position = Vector3(reject_shake_amp * wave, block_size.y * 0.5, 0.0)
	elif _anim_tween == null or not _anim_tween.is_running():
		_mesh_inst.position = Vector3(0.0, block_size.y * 0.5, 0.0)


func _apply_activation_state(animate: bool = false) -> void:
	var active: bool = is_activated()
	if _col_shape != null:
		_col_shape.disabled = not is_obstacle or active
	if animate and active and is_inside_tree() and _mesh_inst != null:
		if _anim_tween != null and _anim_tween.is_valid():
			_anim_tween.kill()
		_refresh_visuals()
		_emit_burst(active_color)
		if is_obstacle:
			_trigger_camera_shake(obstacle_shake_intensity, obstacle_shake_duration)
			_anim_tween = create_tween()
			_anim_tween.tween_property(_mesh_inst, "scale", Vector3(1.24, 0.72, 1.24), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_anim_tween.tween_property(_mesh_inst, "scale", Vector3.ZERO, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			_anim_tween.tween_callback(func() -> void:
				if is_instance_valid(_mesh_inst):
					_mesh_inst.visible = false
					_mesh_inst.scale = Vector3.ONE
			)
		else:
			_mesh_inst.visible = true
			_mesh_inst.scale = Vector3(1.24, 0.80, 1.24)
			_anim_tween = create_tween()
			_anim_tween.tween_property(_mesh_inst, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if _label != null:
			_label.visible = show_label and not (is_obstacle and active)
		return

	if _mesh_inst != null:
		_mesh_inst.visible = not (is_obstacle and active)
		_mesh_inst.scale = Vector3.ONE
	if _label != null:
		_label.visible = show_label and not (is_obstacle and active)
	_refresh_visuals()


func _emit_burst(burst_col: Color) -> void:
	if not burst_particles_enabled or not is_inside_tree() or _burst_particles == null:
		return
	var mat := (_burst_particles.mesh as BoxMesh).material as StandardMaterial3D if _burst_particles.mesh is BoxMesh else null
	if mat != null:
		mat.albedo_color = burst_col
		mat.emission = burst_col * 0.9
	_burst_particles.restart()
	_burst_particles.emitting = true


func _trigger_camera_shake(intensity: float, duration_sec: float) -> void:
	if not is_inside_tree() or intensity <= 0.0:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var cam: Node = tree.get_first_node_in_group("follow_camera")
	if cam != null and cam.has_method("trigger_shake"):
		cam.trigger_shake(intensity, duration_sec)


func _ensure_nodes() -> void:
	_mesh_inst = get_node_or_null("BlockMesh") as MeshInstance3D
	if _mesh_inst == null:
		_mesh_inst = MeshInstance3D.new()
		_mesh_inst.name = "BlockMesh"
		add_child(_mesh_inst)

	_body = get_node_or_null("ObstacleBody") as StaticBody3D
	if _body == null:
		_body = StaticBody3D.new()
		_body.name = "ObstacleBody"
		add_child(_body)
	_body.set_meta("allow_target_ring_snap_on_top", allow_target_ring_snap_on_top)

	_col_shape = _body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if _col_shape == null:
		_col_shape = CollisionShape3D.new()
		_col_shape.name = "CollisionShape3D"
		_body.add_child(_col_shape)

	_label = get_node_or_null("DebugLabel") as Label3D
	if _label == null:
		_label = Label3D.new()
		_label.name = "DebugLabel"
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_label.pixel_size = 0.005
		_label.font_size = 22
		_label.outline_size = 6
		add_child(_label)

	_burst_particles = get_node_or_null("BurstParticles") as CPUParticles3D
	if _burst_particles == null:
		_burst_particles = CPUParticles3D.new()
		_burst_particles.name = "BurstParticles"
		_burst_particles.emitting = false
		_burst_particles.one_shot = true
		_burst_particles.explosiveness = 0.92
		_burst_particles.amount = 14
		_burst_particles.lifetime = 0.42
		_burst_particles.direction = Vector3(0.0, 1.0, 0.0)
		_burst_particles.spread = 80.0
		_burst_particles.initial_velocity_min = 1.6
		_burst_particles.initial_velocity_max = 3.4
		_burst_particles.gravity = Vector3(0.0, -6.5, 0.0)
		_burst_particles.scale_amount_min = 0.09
		_burst_particles.scale_amount_max = 0.18
		var p_mesh := BoxMesh.new()
		p_mesh.size = Vector3.ONE
		var p_mat := StandardMaterial3D.new()
		p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		p_mat.emission_enabled = true
		p_mat.albedo_color = active_color
		p_mat.emission = active_color
		p_mesh.material = p_mat
		_burst_particles.mesh = p_mesh
		add_child(_burst_particles)


func _rebuild_geometry() -> void:
	_ensure_nodes()
	var box_mesh := BoxMesh.new()
	box_mesh.size = block_size
	_mesh_inst.mesh = box_mesh
	_mesh_inst.position = Vector3(0.0, block_size.y * 0.5, 0.0)

	var shape := BoxShape3D.new()
	shape.size = block_size
	_col_shape.shape = shape
	_col_shape.position = Vector3(0.0, block_size.y * 0.5, 0.0)
	_col_shape.disabled = not is_obstacle or is_activated()

	if _label != null:
		_label.position = Vector3(0.0, block_size.y + 0.45, 0.0)
	if _burst_particles != null:
		_burst_particles.position = Vector3(0.0, block_size.y * 0.55, 0.0)
	_refresh_visuals()


func _refresh_visuals() -> void:
	if _mesh_inst == null:
		return
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_material.roughness = 0.85
	var active: bool = is_activated()
	_material.albedo_color = active_color if active else inactive_color
	_material.emission_enabled = active
	if active:
		_material.emission = active_color * 0.45
	_mesh_inst.material_override = _material

	if _label != null:
		_label.visible = show_label and not (is_obstacle and active)
		var kind_tag: String = "Obstáculo" if is_obstacle else "Receptor"
		var state_tag: String = "ON" if active else "OFF"
		_label.text = "%s [%s]\n(%s: %s)" % [receptor_id, required_element, kind_tag, state_tag]
		_label.modulate = active_color if active else Color(0.95, 0.95, 0.95, 1.0)
