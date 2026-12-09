@tool
class_name GodotPushableBox
extends Node3D
## Adaptador 3D Editor-First para cajas empujables/jalables hacia WeightSwitchMarker.
## Reutiliza geometría procedural con polvo en base, micro-feedback de tope y snap magnético.

const GROUP_PUSHABLE_BOXES: String = "pushable_boxes"

@export_group("Pushable Box")
@export var box_id: String = "push_box_1"
@export var display_name: String = "Caja Pesada":
	set(value):
		display_name = value
		_refresh_visuals()
@export var box_color: Color = Color(0.58, 0.42, 0.24, 1.0):
	set(value):
		box_color = value
		_refresh_visuals()
@export_range(0.25, 1.2, 0.05) var half_extent: float = 0.45:
	set(value):
		half_extent = value
		_rebuild_box_geometry()
@export_range(32, 512, 8) var push_speed_fx32: int = 128
@export_range(0.05, 0.5, 0.01) var push_engage_delay_sec: float = 0.18
@export_range(0.2, 1.5, 0.05) var switch_snap_radius: float = 0.65
@export var show_label: bool = true:
	set(value):
		show_label = value
		_refresh_visuals()
@export var use_cyclops_visual: bool = false:
	set(value):
		use_cyclops_visual = value
		_rebuild_box_geometry()

@export_group("Game Feel & VFX")
@export var dust_particles_enabled: bool = true
@export_range(0.0, 0.12, 0.005) var wall_bump_shake_amp: float = 0.035
@export var switch_snap_tint: Color = Color(0.76, 0.92, 0.52, 1.0)

var _core: PushableBoxCore = null
var _mesh_inst: MeshInstance3D = null
var _cyclops_block: Node3D = null
var _box_body: StaticBody3D = null
var _collision_shape: CollisionShape3D = null
var _label: Label3D = null
var _material: StandardMaterial3D = null
var _dust_particles: CPUParticles3D = null
var _bump_timer_sec: float = 0.0
var _bump_dir: Vector3 = Vector3.ZERO
var _snap_flash_timer_sec: float = 0.0
var _land_dust_timer_sec: float = 0.0
var _player_in_range: bool = false
var _player_interacting: bool = false
var _scale_tween: Tween = null


func set_player_in_range(in_range: bool, interacting: bool = false) -> void:
	if _player_in_range == in_range and _player_interacting == interacting:
		return
	_player_in_range = in_range
	_player_interacting = interacting
	_refresh_visuals()


func _ready() -> void:
	if not Engine.is_editor_hint() and not is_in_group(GROUP_PUSHABLE_BOXES):
		add_to_group(GROUP_PUSHABLE_BOXES)
	_ensure_nodes()
	_rebuild_box_geometry()
	_refresh_visuals()
	if not Engine.is_editor_hint() and _core == null:
		_core = PushableBoxCore.new(
			box_id,
			display_name,
			global_position if is_inside_tree() else position,
			half_extent,
			push_speed_fx32
		)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var box_height: float = half_extent * 1.9
	if _mesh_inst != null:
		var base_mesh_pos := Vector3(0.0, box_height * 0.5, 0.0)
		if _bump_timer_sec > 0.0:
			_bump_timer_sec = maxf(0.0, _bump_timer_sec - delta)
			var wave: float = sin(_bump_timer_sec * 55.0) * (_bump_timer_sec / 0.16)
			_mesh_inst.position = base_mesh_pos + _bump_dir * (wall_bump_shake_amp * wave)
		else:
			_mesh_inst.position = base_mesh_pos

	if _snap_flash_timer_sec > 0.0:
		_snap_flash_timer_sec = maxf(0.0, _snap_flash_timer_sec - delta)
		_refresh_visuals()

	if _land_dust_timer_sec > 0.0:
		_land_dust_timer_sec = maxf(0.0, _land_dust_timer_sec - delta)
		if _dust_particles != null:
			var is_moving_now: bool = _core != null and _core.is_moving()
			_dust_particles.emitting = dust_particles_enabled and (is_moving_now or _land_dust_timer_sec > 0.0)


func bind_core(core: PushableBoxCore) -> void:
	_core = core
	if _core != null:
		box_id = _core.get_box_id()
		display_name = _core.get_display_name()
		half_extent = _core.get_half_extent()
		position = _core.get_position()
	_ensure_nodes()
	_rebuild_box_geometry()
	_refresh_visuals()


func get_core() -> PushableBoxCore:
	if _core == null:
		_core = PushableBoxCore.new(
			box_id,
			display_name,
			global_position if is_inside_tree() else position,
			half_extent,
			push_speed_fx32
		)
	return _core


func sync_from_core() -> void:
	if _core == null:
		return
	position = _core.get_position()
	if _dust_particles != null:
		_dust_particles.emitting = dust_particles_enabled and (_core.is_moving() or _land_dust_timer_sec > 0.0)


func trigger_bump_feedback(dir: Vector3) -> void:
	if _bump_timer_sec <= 0.02:
		_bump_timer_sec = 0.16
		_bump_dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD


func trigger_grab_feedback() -> void:
	_apply_squash_tween(Vector3(1.14, 0.86, 1.14), 0.18)


func trigger_snap_feedback() -> void:
	_snap_flash_timer_sec = 0.35
	_land_dust_timer_sec = 0.25
	if _dust_particles != null and dust_particles_enabled:
		_dust_particles.emitting = true
	_apply_squash_tween(Vector3(1.34, 0.66, 1.34), 0.26)
	_refresh_visuals()


func trigger_land_feedback() -> void:
	_bump_timer_sec = 0.14
	_bump_dir = Vector3.DOWN
	_land_dust_timer_sec = 0.25
	if _dust_particles != null and dust_particles_enabled:
		_dust_particles.emitting = true
	_apply_squash_tween(Vector3(1.34, 0.66, 1.34), 0.24)


func trigger_reset_feedback() -> void:
	_land_dust_timer_sec = 0.25
	if _dust_particles != null and dust_particles_enabled:
		_dust_particles.emitting = true
	if not is_inside_tree() or _mesh_inst == null:
		return
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	_mesh_inst.scale = Vector3(0.15, 0.15, 0.15)
	_scale_tween = create_tween()
	_scale_tween.tween_property(_mesh_inst, "scale", Vector3.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _apply_squash_tween(start_scale: Vector3, duration_sec: float) -> void:
	if not is_inside_tree() or _mesh_inst == null:
		return
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	_mesh_inst.scale = start_scale
	_scale_tween = create_tween()
	_scale_tween.tween_property(_mesh_inst, "scale", Vector3.ONE, duration_sec).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _get_ray_exclude_rids() -> Array[RID]:
	var exclude: Array[RID] = []
	if _box_body != null and is_instance_valid(_box_body):
		exclude.append(_box_body.get_rid())
	var tree: SceneTree = get_tree()
	if tree != null:
		for p in tree.get_nodes_in_group("player"):
			if p is CollisionObject3D:
				exclude.append((p as CollisionObject3D).get_rid())
	return exclude


func query_support_ground_y() -> float:
	if not is_inside_tree():
		return 0.0
	var world_3d: World3D = get_world_3d()
	if world_3d == null:
		return 0.0
	var space: PhysicsDirectSpaceState3D = world_3d.direct_space_state
	if space == null:
		return 0.0

	var pos: Vector3 = global_position
	var exclude: Array[RID] = _get_ray_exclude_rids()
	var e: float = half_extent * 0.98
	var offsets: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(e, e),
		Vector2(-e, e),
		Vector2(e, -e),
		Vector2(-e, -e),
	]

	var has_hit: bool = false
	var highest_y: float = -INF
	for off in offsets:
		var from_pt := Vector3(pos.x + off.x, pos.y + 0.30, pos.z + off.y)
		var to_pt := Vector3(pos.x + off.x, pos.y - 25.0, pos.z + off.y)
		var query := PhysicsRayQueryParameters3D.create(from_pt, to_pt)
		query.collision_mask = 1
		query.exclude = exclude
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			var hit_y: float = (hit.get("position", Vector3.ZERO) as Vector3).y
			if hit_y <= pos.y + 0.35:
				has_hit = true
				highest_y = maxf(highest_y, hit_y)

	return highest_y if has_hit else 0.0


func is_world_position_blocked(candidate_pos: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var world_3d: World3D = get_world_3d()
	if world_3d == null:
		return false
	var space: PhysicsDirectSpaceState3D = world_3d.direct_space_state
	if space == null:
		return false

	var box_height: float = half_extent * 1.9
	var check_shape := BoxShape3D.new()
	check_shape.size = Vector3(half_extent * 1.84, maxf(0.2, box_height - 0.18), half_extent * 1.84)
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = check_shape
	params.collision_mask = 1
	params.exclude = _get_ray_exclude_rids()
	params.transform = Transform3D(Basis.IDENTITY, candidate_pos + Vector3(0.0, box_height * 0.5 + 0.09, 0.0))
	var hits: Array[Dictionary] = space.intersect_shape(params, 1)
	if hits.is_empty():
		return false
	## Si la caja ya estaba rozando un muro en su posición actual, permitir moverse si se aleja del muro
	if _core != null:
		params.transform = Transform3D(Basis.IDENTITY, _core.get_position() + Vector3(0.0, box_height * 0.5 + 0.09, 0.0))
		var curr_hits: Array[Dictionary] = space.intersect_shape(params, 1)
		if not curr_hits.is_empty():
			var move_dir: Vector3 = candidate_pos - _core.get_position()
			var nudge_pos: Vector3 = candidate_pos + move_dir.normalized() * 0.08
			params.transform = Transform3D(Basis.IDENTITY, nudge_pos + Vector3(0.0, box_height * 0.5 + 0.09, 0.0))
			return not space.intersect_shape(params, 1).is_empty()
	return true


func is_player_position_blocked(candidate_player_pos: Vector3, player_radius: float = 0.35) -> bool:
	if not is_inside_tree():
		return false
	var world_3d: World3D = get_world_3d()
	if world_3d == null:
		return false
	var space: PhysicsDirectSpaceState3D = world_3d.direct_space_state
	if space == null:
		return false

	var check_shape := CapsuleShape3D.new()
	check_shape.radius = maxf(0.15, player_radius * 0.92)
	check_shape.height = 1.2
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = check_shape
	params.collision_mask = 1
	params.exclude = _get_ray_exclude_rids()
	params.transform = Transform3D(Basis.IDENTITY, candidate_player_pos + Vector3(0.0, 0.78, 0.0))
	return not space.intersect_shape(params, 1).is_empty()


func set_push_collision_disabled(disabled: bool) -> void:
	if _collision_shape != null:
		_collision_shape.disabled = disabled


func _ensure_nodes() -> void:
	if _mesh_inst == null:
		_mesh_inst = get_node_or_null("BoxMesh") as MeshInstance3D
		if _mesh_inst == null:
			_mesh_inst = MeshInstance3D.new()
			_mesh_inst.name = "BoxMesh"
			add_child(_mesh_inst)

	_box_body = get_node_or_null("BoxBody") as StaticBody3D
	if _box_body == null:
		_box_body = StaticBody3D.new()
		_box_body.name = "BoxBody"
		add_child(_box_body)
	if _collision_shape == null:
		_collision_shape = _box_body.get_node_or_null("BoxShape") as CollisionShape3D
		if _collision_shape == null:
			_collision_shape = CollisionShape3D.new()
			_collision_shape.name = "BoxShape"
			_box_body.add_child(_collision_shape)

	if _dust_particles == null:
		_dust_particles = get_node_or_null("DustParticles") as CPUParticles3D
		if _dust_particles == null:
			_dust_particles = CPUParticles3D.new()
			_dust_particles.name = "DustParticles"
			_dust_particles.emitting = false
			_dust_particles.amount = 20
			_dust_particles.lifetime = 0.45
			_dust_particles.explosiveness = 0.0
			_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			_dust_particles.direction = Vector3(0.0, 1.0, 0.0)
			_dust_particles.spread = 70.0
			_dust_particles.initial_velocity_min = 0.9
			_dust_particles.initial_velocity_max = 2.0
			_dust_particles.gravity = Vector3(0.0, -3.2, 0.0)
			_dust_particles.scale_amount_min = 0.14
			_dust_particles.scale_amount_max = 0.28
			var dust_mesh := BoxMesh.new()
			dust_mesh.size = Vector3(1.0, 1.0, 1.0)
			var dust_mat := StandardMaterial3D.new()
			dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			dust_mat.albedo_color = Color(0.92, 0.86, 0.74, 0.88)
			dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			dust_mesh.material = dust_mat
			_dust_particles.mesh = dust_mesh
			add_child(_dust_particles)

	if _label == null:
		_label = get_node_or_null("BoxLabel") as Label3D
		if _label == null:
			_label = Label3D.new()
			_label.name = "BoxLabel"
			_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			_label.no_depth_test = true
			_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			_label.font_size = 22
			_label.outline_size = 6
			add_child(_label)


func _rebuild_box_geometry() -> void:
	_ensure_nodes()
	var size_xz: float = half_extent * 2.0
	var box_height: float = half_extent * 1.9
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.roughness = 0.85

	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(size_xz, box_height, size_xz)
	box_mesh.material = _material
	_mesh_inst.mesh = box_mesh
	_mesh_inst.position = Vector3(0.0, box_height * 0.5, 0.0)
	_mesh_inst.visible = not use_cyclops_visual

	if use_cyclops_visual:
		if _cyclops_block != null and is_instance_valid(_cyclops_block):
			_cyclops_block.queue_free()
		var c_block := CyclopsBlock.new()
		c_block.name = "BoxCyclopsBlock"
		c_block.collision_layer = 0
		c_block.collision_mask = 0
		c_block.materials = [_material]
		var bounds := AABB(Vector3(-half_extent, 0.0, -half_extent), Vector3(size_xz, box_height, size_xz))
		var vol := ConvexVolume.new()
		vol.init_block(bounds, Transform2D.IDENTITY, 0)
		vol.translate(-bounds.position)
		c_block.mesh_vector_data = vol.to_mesh_vector_data()
		c_block.position = bounds.position
		add_child(c_block)
		_cyclops_block = c_block
	elif _cyclops_block != null and is_instance_valid(_cyclops_block):
		_cyclops_block.queue_free()
		_cyclops_block = null

	var shape := BoxShape3D.new()
	shape.size = Vector3(size_xz, box_height, size_xz)
	_collision_shape.shape = shape
	_collision_shape.position = Vector3(0.0, box_height * 0.5, 0.0)

	if _dust_particles != null:
		_dust_particles.position = Vector3(0.0, 0.06, 0.0)
		_dust_particles.emission_box_extents = Vector3(half_extent * 0.85, 0.03, half_extent * 0.85)

	if _label != null:
		_label.position = Vector3(0.0, box_height + 0.35, 0.0)


func _refresh_visuals() -> void:
	if _material != null:
		if _snap_flash_timer_sec > 0.0:
			_material.albedo_color = box_color.lerp(switch_snap_tint, 0.65)
		elif _core != null and _core.is_snapped_to_switch():
			_material.albedo_color = box_color.lerp(switch_snap_tint, 0.25)
		else:
			_material.albedo_color = box_color
	if _label != null:
		if Engine.is_editor_hint():
			_label.visible = show_label
			_label.text = display_name
			_label.modulate = Color(0.95, 0.85, 0.55, 1.0)
		else:
			_label.visible = show_label and (_player_in_range or _player_interacting)
			if _player_interacting:
				_label.text = "%s\n[Moviendo]" % display_name
				_label.modulate = Color(0.55, 1.0, 0.65, 1.0)
			else:
				_label.text = "%s\n%s" % [display_name, InputDeviceCore.get_shared().format_action_prompt("lift", "Empujar / Jalar")]
				_label.modulate = Color(1.0, 0.95, 0.55, 1.0)
