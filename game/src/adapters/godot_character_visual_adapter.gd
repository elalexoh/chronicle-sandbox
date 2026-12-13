class_name GodotCharacterVisualAdapter
extends CharacterVisualPort
## Adaptador visual 3D que carga el modelo CC0 real de Kenney (`kenney_character.glb`)
## (o `kaykit_knight.glb`), aplica el shader retro NDS (`retro_nds.gdshader` con `colormap.png`,
## `vertex_lighting` + `filter_nearest`), reproduce sus animaciones reales cuantizadas a 15 FPS
## y proyecta la sombra circular en el suelo (`BlobShadow`).

signal ground_impact_wind_triggered(global_pos: Vector3, radius: float, strength: float, duration: float)

var _config: CharacterVisualConfig
var _visual_pivot: Node3D
var _character_root: Node3D
var _model_instance: Node3D
var _anim_player: AnimationPlayer
var _blob_shadow_mesh: MeshInstance3D
var _blob_shadow_material: StandardMaterial3D
var _ground_raycast: RayCast3D

var _right_hand_socket: Node3D
var _left_hand_socket: Node3D
var _sword_pivot: Node3D
var _offhand_pivot: Node3D
var _sword_blade_mesh: MeshInstance3D
var _sword_blade_mat: StandardMaterial3D
var _sword_guard_mat: StandardMaterial3D
var _shield_mesh: MeshInstance3D
var _shield_mat: StandardMaterial3D
var _helm_crest_mesh: MeshInstance3D
var _helm_crest_mat: StandardMaterial3D
var _slash_effect_mesh: MeshInstance3D
var _slash_effect_material: StandardMaterial3D
var _slash_arc_mesh: MeshInstance3D
var _slash_arc_material: StandardMaterial3D
var _spin_disc_mesh: MeshInstance3D
var _spin_disc_material: StandardMaterial3D
var _charge_vfx_root: Node3D
var _charge_sphere_mesh: MeshInstance3D
var _charge_sphere_material: StandardMaterial3D
var _charge_kinetic_lines: Array[MeshInstance3D] = []
var _charge_kinetic_materials: Array[StandardMaterial3D] = []
var _charge_progress: float = 0.0
var _sparks_particles: CPUParticles3D
var _sparks_material: StandardMaterial3D
var _grass_blades_particles: CPUParticles3D
var _grass_blades_mat: StandardMaterial3D
var _grass_turf_particles: CPUParticles3D
var _grass_turf_mat: StandardMaterial3D
var _grass_swirl_particles: CPUParticles3D
var _grass_swirl_mat: StandardMaterial3D
var _ground_impact_mesh: MeshInstance3D
var _ground_impact_mat: StandardMaterial3D
var _wind_gust_ring_mesh: MeshInstance3D
var _wind_gust_mat: StandardMaterial3D
var _grass_wind_puff_particles: CPUParticles3D
var _grass_wind_puff_mat: StandardMaterial3D
var _retro_shader: Shader
var _painterly_shader: Shader
var _painterly_brush_normal: Texture2D
var _painterly_materials: Array[Dictionary] = []
var _silhouette_shader: Shader
var _silhouette_material: ShaderMaterial

@export_group("Shader Painterly (Durazno)")
@export var enable_painterly_shader: bool = false:
	set(v):
		enable_painterly_shader = v
		if _model_instance != null and _config != null and _config.model_resource_path.to_lower().contains("durazno"):
			_painterly_materials.clear()
			_apply_retro_shader_to_hierarchy(_model_instance)
@export_range(0.5, 10.0, 0.1) var painterly_brush_scale: float = 2.4:
	set(v):
		painterly_brush_scale = v
		_apply_painterly_uniforms_to_materials()
@export_range(0.0, 5.0, 0.05) var painterly_normal_strength: float = 2.4:
	set(v):
		painterly_normal_strength = v
		_apply_painterly_uniforms_to_materials()
@export_range(0.0, 1.0, 0.02) var painterly_paint_variation: float = 0.25:
	set(v):
		painterly_paint_variation = v
		_apply_painterly_uniforms_to_materials()
@export var painterly_shadow_tint: Color = Color(0.58, 0.48, 0.70, 1.0):
	set(v):
		painterly_shadow_tint = v
		_apply_painterly_uniforms_to_materials()
@export var painterly_lit_tint: Color = Color(1.06, 1.02, 0.95, 1.0):
	set(v):
		painterly_lit_tint = v
		_apply_painterly_uniforms_to_materials()
var _using_fallback_rig: bool = false
var _right_arm_node: Node3D
var _left_arm_node: Node3D

var _last_combat_state: String = ""
var _last_gltf_state: String = ""
var _last_root_rot: Vector3 = Vector3.ZERO
var _last_r_arm_rot: Vector3 = Vector3.ZERO
var _last_l_arm_rot: Vector3 = Vector3.ZERO
var _last_sword_rot: Vector3 = Vector3.ZERO
var _is_recovering: bool = false
var _shake_triggered_in_current_swing: bool = false
var _sparks_triggered_in_current_swing: bool = false
var _grass_reaction_triggered_in_current_swing: bool = false
var _forced_surface_type_for_testing: String = ""
var _landing_squash_offset: float = 0.0
var _charge_move_speed: float = 0.0

## Spec 91: Perfiles de pose del combo de 3 golpes, perfil de empuñadura por rig,
## articulación de brazos en Skeleton3D Mixamo y cinta de estela que sigue la punta de la espada.
var _attack_1_profile: AttackPoseProfile
var _attack_2_profile: AttackPoseProfile
var _attack_3_profile: AttackPoseProfile
var _weapon_grip_profile: WeaponGripProfile
var _rig_family: String = WeaponGripProfile.RIG_FALLBACK
var _mixamo_skeleton: Skeleton3D
var _mixamo_right_arm_bone_idx: int = -1
var _mixamo_left_arm_bone_idx: int = -1
var _mixamo_right_hand_bone_idx: int = -1
var _mixamo_left_hand_bone_idx: int = -1
var _mixamo_spine_bone_idx: int = -1
var _mixamo_spine1_bone_idx: int = -1
var _mixamo_right_forearm_bone_idx: int = -1
var _mixamo_left_forearm_bone_idx: int = -1
var _mixamo_r_arm_idle_quat: Quaternion = Quaternion.IDENTITY
var _mixamo_l_arm_idle_quat: Quaternion = Quaternion.IDENTITY
var _mixamo_r_forearm_idle_quat: Quaternion = Quaternion.IDENTITY
var _mixamo_l_forearm_idle_quat: Quaternion = Quaternion.IDENTITY
var _mixamo_spine_idle_quat: Quaternion = Quaternion.IDENTITY
var _mixamo_spine1_idle_quat: Quaternion = Quaternion.IDENTITY
var _mixamo_has_idle_quats: bool = false
var _mixamo_arm_override_active: bool = false
var _combat_squash_tween: Tween = null
var _hitstop_shake_phase: float = 0.0
var _sfx_player: AudioStreamPlayer3D = null
var _combat_sfx_streams: Dictionary = {}
var _sfx_pitch_min: float = 0.92
var _sfx_pitch_max: float = 1.08
var _sfx_triggered_in_current_swing: bool = false
var _combat_stance_enabled: bool = true
var _combat_idle_right_arm_deg: Vector3 = Vector3(-34.0, 14.0, 12.0)
var _combat_idle_left_arm_deg: Vector3 = Vector3(-22.0, -18.0, -14.0)
var _combat_idle_spine_deg: Vector3 = Vector3(10.0, -14.0, 0.0)
var _combat_walk_right_arm_deg: Vector3 = Vector3(-28.0, 10.0, 8.0)
var _combat_idle_breath_amp: float = 0.04
var _trail_buffer: SwordTrailBufferCore
var _sword_ribbon_trail_mesh: MeshInstance3D
var _sword_ribbon_trail_material: StandardMaterial3D
var _editor_top_anim_player: AnimationPlayer
var _weapon_visual_profile: WeaponVisualProfile = null
var _right_hand_bone_attachment: BoneAttachment3D = null
var _left_hand_bone_attachment: BoneAttachment3D = null
var _active_weapon_node: Node3D = null
var _active_offhand_weapon_node: Node3D = null
var _has_explicit_weapon_profile: bool = false
var _is_jump_attack_landing: bool = false
var _jump_attack_landing_frame: int = 0

## Nodos usados solo cuando no hay archivo .glb importado
var _torso_node: Node3D
var _right_arm_pivot: Node3D
var _left_arm_pivot: Node3D
var _right_leg_pivot: Node3D
var _left_leg_pivot: Node3D


func _init(
	visual_pivot: Node3D,
	parent_body: Node3D,
	config: CharacterVisualConfig = null
) -> void:
	_visual_pivot = visual_pivot
	_config = config if config != null else CharacterVisualConfig.new()
	_init_combo_pose_profiles_and_trail_buffer()
	_load_retro_shader()
	_load_silhouette_shader()
	_build_character_rig()
	_build_blob_shadow_and_raycast(parent_body)


func is_using_fallback_rig() -> bool:
	return _using_fallback_rig


func get_character_root() -> Node3D:
	return _character_root


func get_model_instance() -> Node3D:
	return _model_instance


func get_animation_player() -> AnimationPlayer:
	return _anim_player


func get_retro_shader() -> Shader:
	return _retro_shader


func get_silhouette_material() -> ShaderMaterial:
	return _silhouette_material


func get_weapon_visual_profile() -> WeaponVisualProfile:
	return _weapon_visual_profile


func set_weapon_visual_profile(profile: WeaponVisualProfile) -> void:
	_has_explicit_weapon_profile = (profile != null)
	if profile != null:
		_weapon_visual_profile = profile
	else:
		var model_path: String = _config.model_resource_path if _config != null else ""
		_weapon_visual_profile = WeaponVisualProfile.create_default_for_model(model_path)
	_rebuild_weapon_in_socket()


func get_right_hand_bone_attachment() -> BoneAttachment3D:
	return _right_hand_bone_attachment


func get_left_hand_bone_attachment() -> BoneAttachment3D:
	return _left_hand_bone_attachment


func set_jump_attack_landing(active: bool, recovery_frame: int = 0) -> void:
	if active and not _is_jump_attack_landing:
		trigger_landing_squash(-12.0)
	_is_jump_attack_landing = active
	_jump_attack_landing_frame = recovery_frame


func set_silhouette_enabled(enabled: bool) -> void:
	if _config != null:
		_config.silhouette_enabled = enabled
	if _silhouette_material != null:
		_silhouette_material.set_shader_parameter("silhouette_enabled", enabled)


func is_silhouette_enabled() -> bool:
	return _config != null and _config.silhouette_enabled


func set_silhouette_color(color: Color) -> void:
	if _config != null:
		_config.silhouette_color = color
	if _silhouette_material != null:
		_silhouette_material.set_shader_parameter("silhouette_color", color)


func get_silhouette_color() -> Color:
	if _config != null:
		return _config.silhouette_color
	return Color(1.0, 1.0, 1.0, 1.0)


func set_silhouette_occlusion_bias(bias: float) -> void:
	if _config != null:
		_config.silhouette_occlusion_bias = bias
	if _silhouette_material != null:
		_silhouette_material.set_shader_parameter("occlusion_bias", bias)


func get_silhouette_occlusion_bias() -> float:
	if _config != null:
		return _config.silhouette_occlusion_bias
	return 0.85


func set_silhouette_min_height(height: float) -> void:
	if _config != null:
		_config.silhouette_min_height = height
	if _silhouette_material != null:
		_silhouette_material.set_shader_parameter("min_silhouette_height", height)


func get_silhouette_min_height() -> float:
	if _config != null:
		return _config.silhouette_min_height
	return 0.35


func set_walk_animation_speed(speed: float) -> void:
	if _config != null:
		_config.walk_animation_speed = speed


func get_walk_animation_speed() -> float:
	return _config.walk_animation_speed if _config != null else 0.75


func get_right_hand_socket() -> Node3D:
	return _right_hand_socket


func get_left_hand_socket() -> Node3D:
	return _left_hand_socket


func get_blob_shadow_mesh() -> MeshInstance3D:
	return _blob_shadow_mesh


func get_slash_arc_mesh() -> MeshInstance3D:
	return _slash_arc_mesh


func get_spin_disc_mesh() -> MeshInstance3D:
	return _spin_disc_mesh


func set_charge_progress(progress: float) -> void:
	_charge_progress = clampf(progress, 0.0, 1.0)


func get_charge_progress() -> float:
	return _charge_progress


func get_charge_vfx_root() -> Node3D:
	return _charge_vfx_root


func get_charge_sphere_mesh() -> MeshInstance3D:
	return _charge_sphere_mesh


func get_charge_kinetic_lines() -> Array[MeshInstance3D]:
	return _charge_kinetic_lines


func get_slash_effect_mesh() -> MeshInstance3D:
	return _slash_effect_mesh


func get_right_arm_node() -> Node3D:
	return _right_arm_node


func get_left_arm_node() -> Node3D:
	return _left_arm_node


func get_sword_pivot() -> Node3D:
	return _sword_pivot


func get_offhand_pivot() -> Node3D:
	return _offhand_pivot


func get_sword_model_instance() -> Node3D:
	if _active_weapon_node != null and is_instance_valid(_active_weapon_node):
		return _active_weapon_node
	if _sword_pivot != null:
		return _sword_pivot.get_node_or_null("ExecutionerPSXWeapon") as Node3D
	return null


func get_offhand_model_instance() -> Node3D:
	if _active_offhand_weapon_node != null and is_instance_valid(_active_offhand_weapon_node):
		return _active_offhand_weapon_node
	return null


func _init_combo_pose_profiles_and_trail_buffer() -> void:
	var max_s: int = _config.trail_max_samples if _config != null else 14
	_trail_buffer = SwordTrailBufferCore.new(max_s)

	if _config != null and _config.attack_1_pose_profile != null:
		_attack_1_profile = _config.attack_1_pose_profile
	elif ResourceLoader.exists("res://assets/resources/combat/attack_1_pose.tres"):
		_attack_1_profile = load("res://assets/resources/combat/attack_1_pose.tres") as AttackPoseProfile
	if _attack_1_profile == null:
		_attack_1_profile = AttackPoseProfile.create_default_attack_1()

	if _config != null and _config.attack_2_pose_profile != null:
		_attack_2_profile = _config.attack_2_pose_profile
	elif ResourceLoader.exists("res://assets/resources/combat/attack_2_pose.tres"):
		_attack_2_profile = load("res://assets/resources/combat/attack_2_pose.tres") as AttackPoseProfile
	if _attack_2_profile == null:
		_attack_2_profile = AttackPoseProfile.create_default_attack_2()

	if _config != null and _config.attack_3_pose_profile != null:
		_attack_3_profile = _config.attack_3_pose_profile
	elif ResourceLoader.exists("res://assets/resources/combat/attack_3_pose.tres"):
		_attack_3_profile = load("res://assets/resources/combat/attack_3_pose.tres") as AttackPoseProfile
	if _attack_3_profile == null:
		_attack_3_profile = AttackPoseProfile.create_default_attack_3()

	if _config != null:
		_config.attack_1_pose_profile = _attack_1_profile
		_config.attack_2_pose_profile = _attack_2_profile
		_config.attack_3_pose_profile = _attack_3_profile


func get_attack_pose_profile(state_name: String) -> AttackPoseProfile:
	match state_name:
		CharacterVisualConfig.STATE_ATTACK_1:
			if _config != null and _config.attack_1_pose_profile != null:
				_attack_1_profile = _config.attack_1_pose_profile
			if _attack_1_profile == null:
				_attack_1_profile = AttackPoseProfile.create_default_attack_1()
			return _attack_1_profile
		CharacterVisualConfig.STATE_ATTACK_2:
			if _config != null and _config.attack_2_pose_profile != null:
				_attack_2_profile = _config.attack_2_pose_profile
			if _attack_2_profile == null:
				_attack_2_profile = AttackPoseProfile.create_default_attack_2()
			return _attack_2_profile
		CharacterVisualConfig.STATE_ATTACK_3:
			if _config != null and _config.attack_3_pose_profile != null:
				_attack_3_profile = _config.attack_3_pose_profile
			if _attack_3_profile == null:
				_attack_3_profile = AttackPoseProfile.create_default_attack_3()
			return _attack_3_profile
		_:
			return null


func set_attack_pose_profile(state_name: String, profile: AttackPoseProfile) -> void:
	match state_name:
		CharacterVisualConfig.STATE_ATTACK_1:
			_attack_1_profile = profile if profile != null else AttackPoseProfile.create_default_attack_1()
			if _config != null:
				_config.attack_1_pose_profile = _attack_1_profile
		CharacterVisualConfig.STATE_ATTACK_2:
			_attack_2_profile = profile if profile != null else AttackPoseProfile.create_default_attack_2()
			if _config != null:
				_config.attack_2_pose_profile = _attack_2_profile
		CharacterVisualConfig.STATE_ATTACK_3:
			_attack_3_profile = profile if profile != null else AttackPoseProfile.create_default_attack_3()
			if _config != null:
				_config.attack_3_pose_profile = _attack_3_profile
	_inject_native_combo_attack_animations()


func get_weapon_grip_profile() -> WeaponGripProfile:
	return _weapon_grip_profile


func get_rig_family() -> String:
	return _rig_family


func get_sword_ribbon_trail_mesh() -> MeshInstance3D:
	return _sword_ribbon_trail_mesh


func get_trail_buffer() -> SwordTrailBufferCore:
	return _trail_buffer


func get_mixamo_skeleton() -> Skeleton3D:
	return _mixamo_skeleton


func get_mixamo_right_arm_bone_idx() -> int:
	return _mixamo_right_arm_bone_idx


## Calcula la posición de la base de la hoja en el espacio local de _visual_pivot.
func get_sword_blade_base_in_visual_pivot() -> Vector3:
	return _transform_sword_point_to_visual_pivot(Vector3(0.0, 0.04, 0.08))


## Calcula la posición de la punta real de la espada en el espacio local de _visual_pivot.
func get_sword_blade_tip_in_visual_pivot() -> Vector3:
	var wep := get_sword_model_instance()
	var tip_len: float = _config.blade_tip_length if _config != null else 0.72
	if wep != null:
		var sx: float = maxf(0.0001, wep.scale.x)
		var local_tip_x: float = (tip_len / sx)
		var pt_in_pivot: Vector3 = wep.transform * Vector3(local_tip_x, 0.0, 0.0)
		return _transform_sword_point_to_visual_pivot(pt_in_pivot)
	return _transform_sword_point_to_visual_pivot(Vector3(0.0, 0.28, tip_len))


func _transform_sword_point_to_visual_pivot(point_in_sword_pivot: Vector3) -> Vector3:
	if _sword_pivot == null:
		return point_in_sword_pivot
	var xform := Transform3D.IDENTITY
	var curr: Node = _sword_pivot
	while curr != null and curr != _visual_pivot:
		if curr is BoneAttachment3D and _mixamo_skeleton != null:
			var ba := curr as BoneAttachment3D
			var b_idx: int = _mixamo_skeleton.find_bone(ba.bone_name)
			if b_idx != -1:
				_mixamo_skeleton.force_update_all_bone_transforms()
				xform = _mixamo_skeleton.get_bone_global_pose(b_idx) * xform
			else:
				xform = ba.transform * xform
		elif curr is Node3D:
			xform = (curr as Node3D).transform * xform
		curr = curr.get_parent()
	return xform * point_in_sword_pivot


## Evalúa un golpe en tiempo normalizado [0.0, 1.0] (ideal para previsualización @tool en Editor y tests).
## Si rebuild_full_trail es true, reconstruye determinísticamente la cinta de estela desde trail_start_t hasta normalized_t.
func preview_attack_at_normalized_time(
	state_name: String,
	normalized_t: float,
	rebuild_full_trail: bool = true
) -> void:
	var dur: float = _get_attack_duration_sec(state_name)
	if dur <= 0.0:
		apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.0)
		return

	var clamped_t: float = clampf(normalized_t, 0.0, 1.0)
	var profile := get_attack_pose_profile(state_name)
	if rebuild_full_trail and _trail_buffer != null and profile != null:
		_trail_buffer.clear()
		if profile.is_trail_active(clamped_t):
			var steps: int = maxi(2, _trail_buffer.get_max_samples())
			var t0: float = profile.trail_start_t
			for i in range(steps):
				var frac: float = float(i) / float(steps - 1)
				var sample_t: float = lerpf(t0, clamped_t, frac)
				apply_animation_state(state_name, sample_t * dur)
			return

	apply_animation_state(state_name, clamped_t * dur)


func cleanup_visual_materials() -> void:
	if _visual_pivot != null and is_instance_valid(_visual_pivot):
		_detach_materials_recursive(_visual_pivot)


func _detach_materials_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.material_override = null
		if mi.mesh != null:
			for idx in range(mi.mesh.get_surface_count()):
				mi.set_surface_override_material(idx, null)
	for child in node.get_children():
		_detach_materials_recursive(child)


func _clear_visual_rig_nodes() -> void:
	if _visual_pivot != null:
		var in_tree: bool = _visual_pivot.is_inside_tree()
		for child in _visual_pivot.get_children():
			_detach_materials_recursive(child)
			_visual_pivot.remove_child(child)
			if in_tree:
				child.queue_free()
			else:
				child.free()
	_character_root = null
	_ground_impact_mesh = null
	_wind_gust_ring_mesh = null
	_grass_wind_puff_particles = null
	_grass_turf_particles = null
	_model_instance = null
	_anim_player = null
	_right_hand_socket = null
	_left_hand_socket = null
	_right_arm_node = null
	_left_arm_node = null
	_sword_pivot = null
	_offhand_pivot = null
	_active_weapon_node = null
	_active_offhand_weapon_node = null
	_sword_blade_mesh = null
	_shield_mesh = null
	_helm_crest_mesh = null
	_slash_arc_mesh = null
	_sword_ribbon_trail_mesh = null
	_sword_ribbon_trail_material = null
	_spin_disc_mesh = null
	_charge_vfx_root = null
	_charge_sphere_mesh = null
	_charge_sphere_material = null
	_charge_kinetic_lines.clear()
	_charge_kinetic_materials.clear()
	_slash_effect_mesh = null
	_sparks_particles = null
	_grass_blades_particles = null
	_grass_turf_particles = null
	_grass_swirl_particles = null
	_ground_impact_mesh = null
	_mixamo_skeleton = null
	_mixamo_right_arm_bone_idx = -1
	_mixamo_left_arm_bone_idx = -1
	_mixamo_right_hand_bone_idx = -1
	_mixamo_left_hand_bone_idx = -1
	_mixamo_has_idle_quats = false
	_mixamo_arm_override_active = false
	if _trail_buffer != null:
		_trail_buffer.clear()


func switch_model(new_model_path: String) -> void:
	_clear_visual_rig_nodes()
	if not _has_explicit_weapon_profile:
		_weapon_visual_profile = null
	if _config != null:
		_config.model_resource_path = new_model_path
	_build_character_rig()
	if _character_tint != Color.WHITE:
		_apply_character_tint(_character_tint)


var _character_tint: Color = Color.WHITE


func set_character_tint(color: Color) -> void:
	_character_tint = color
	_apply_character_tint(color)


func get_character_tint() -> Color:
	return _character_tint


func _apply_character_tint(color: Color) -> void:
	if _model_instance == null:
		return
	var meshes: Array[Node] = _model_instance.find_children("*", "MeshInstance3D", true, false)
	for node in meshes:
		var mesh_inst: MeshInstance3D = node as MeshInstance3D
		if mesh_inst == null or mesh_inst.mesh == null:
			continue
		var surface_count: int = mesh_inst.mesh.get_surface_count()
		for idx in range(surface_count):
			var sm: ShaderMaterial = mesh_inst.get_surface_override_material(idx) as ShaderMaterial
			if sm != null and sm.get_shader() != null:
				sm.set_shader_parameter("albedo_color", color)


func setup_custom_model(model_instance: Node3D, anim_player: AnimationPlayer = null) -> void:
	_model_instance = model_instance
	_anim_player = anim_player if anim_player != null else _find_animation_player(model_instance)


func set_show_debug_hitbox(enabled: bool) -> void:
	if _config != null:
		_config.show_debug_hitbox = enabled
	if not enabled and _slash_effect_mesh != null:
		_slash_effect_mesh.visible = false


func is_showing_debug_hitbox() -> bool:
	return _config != null and _config.show_debug_hitbox


func trigger_landing_squash(impact_velocity: float) -> void:
	var max_depth: float = _config.landing_squash_depth if _config != null else 0.04
	var ratio: float = clampf(absf(impact_velocity) / 4.8, 0.25, 1.0)
	_landing_squash_offset = -max_depth * ratio


func get_landing_squash_offset() -> float:
	return _landing_squash_offset


func set_landing_squash_offset_for_testing(offset: float) -> void:
	_landing_squash_offset = offset


func set_animation_blend_time(time: float) -> void:
	if _config != null:
		_config.animation_blend_time = time


func get_animation_blend_time() -> float:
	return _config.animation_blend_time if _config != null else 0.10


func set_landing_squash_depth(depth: float) -> void:
	if _config != null:
		_config.landing_squash_depth = depth


func get_landing_squash_depth() -> float:
	return _config.landing_squash_depth if _config != null else 0.04


func set_landing_recovery_speed(speed: float) -> void:
	if _config != null:
		_config.landing_recovery_speed = speed


func get_landing_recovery_speed() -> float:
	return _config.landing_recovery_speed if _config != null else 24.0


func update_motion_frame(delta: float) -> void:
	if absf(_landing_squash_offset) > 0.0001 and delta > 0.0:
		var recovery_spd: float = _config.landing_recovery_speed if _config != null else 24.0
		_landing_squash_offset = lerpf(_landing_squash_offset, 0.0, clampf(delta * recovery_spd, 0.0, 1.0))
		if absf(_landing_squash_offset) < 0.0001:
			_landing_squash_offset = 0.0


func detect_ground_y(default_ground_y: float = 0.0) -> float:
	if _ground_raycast != null and _ground_raycast.is_inside_tree():
		_ground_raycast.force_raycast_update()
		if _ground_raycast.is_colliding():
			return _ground_raycast.get_collision_point().y
	return default_ground_y


func set_forced_surface_type_for_testing(surface: String) -> void:
	_forced_surface_type_for_testing = surface


func detect_ground_surface_type(default_surface: String = "air") -> String:
	if _forced_surface_type_for_testing != "":
		return _forced_surface_type_for_testing
	if _ground_raycast != null and _ground_raycast.is_inside_tree():
		_ground_raycast.force_raycast_update()
		if _ground_raycast.is_colliding():
			var col_pt := _ground_raycast.get_collision_point()
			var dist: float = absf(_ground_raycast.global_position.y - col_pt.y)
			# Si el personaje está en el aire a más de 1.2m del suelo
			if dist > 1.2:
				return "air"
			var collider := _ground_raycast.get_collider()
			if collider != null:
				if collider.has_meta("surface_type"):
					return str(collider.get_meta("surface_type"))
				var col_name: String = collider.name.to_lower()
				if col_name.contains("metal") or col_name.contains("iron") or col_name.contains("steel"):
					return "metal"
				if col_name.contains("stone") or col_name.contains("rock") or col_name.contains("tile"):
					return "stone"
				if col_name.contains("wood") or col_name.contains("plank"):
					return "wood"
				if col_name.contains("grass") or col_name.contains("ground") or col_name.contains("forest") or col_name.contains("floor"):
					return "grass"
			return "grass"
	return default_surface


func apply_animation_state(state_name: String, stepped_time: float) -> void:
	if _anim_player != null:
		_apply_gltf_animation(state_name, stepped_time)
		var is_durazno: bool = _config != null and _config.model_resource_path.to_lower().contains("durazno")
		if is_durazno and _model_instance != null:
			match state_name:
				CharacterVisualConfig.STATE_WALK, CharacterVisualConfig.STATE_RUN:
					var anim_len: float = maxf(0.01, _anim_player.current_animation_length)
					var use_stepped_bob: bool = (_config != null and _config.animation_fps <= 15.5)
					var cur_pos: float = fmod(stepped_time * get_walk_animation_speed(), anim_len) if use_stepped_bob else _anim_player.current_animation_position
					var norm_pos: float = cur_pos / anim_len
					var step_phase: float = norm_pos * TAU * 2.0
					var bob: float = absf(sin(step_phase)) * 0.025
					_model_instance.position.y = bob + _landing_squash_offset
				_:
					_model_instance.position.y = _landing_squash_offset

	_apply_combat_weapon_and_slash_pose(state_name, stepped_time)

	if _anim_player != null:
		return

	if _model_instance != null and not _using_fallback_rig:
		match state_name:
			CharacterVisualConfig.STATE_RUN:
				var bob: float = absf(sin(stepped_time * 12.0)) * 0.05
				_model_instance.position.y = bob + _landing_squash_offset
				_model_instance.rotation.z = sin(stepped_time * 12.0) * 0.04
			_:
				_model_instance.position.y = _landing_squash_offset
				_model_instance.rotation.z = 0.0

	if _right_arm_pivot == null or _left_arm_pivot == null:
		return

	match state_name:
		CharacterVisualConfig.STATE_RUN:
			var phase: float = stepped_time * 12.0
			var swing: float = sin(phase) * 0.65
			_right_arm_pivot.rotation.x = -swing
			_left_arm_pivot.rotation.x = swing * 0.75
			_right_leg_pivot.rotation.x = swing
			_left_leg_pivot.rotation.x = -swing
		CharacterVisualConfig.STATE_JUMP_FALL:
			_right_arm_pivot.rotation.x = -0.85
			_left_arm_pivot.rotation.x = -0.55
		CharacterVisualConfig.STATE_CASTING_STANCE:
			_right_arm_pivot.rotation.x = -1.15
			_left_arm_pivot.rotation.x = -0.95
		CharacterVisualConfig.STATE_ATTACK_1, \
		CharacterVisualConfig.STATE_ATTACK_2, \
		CharacterVisualConfig.STATE_ATTACK_3, \
		CharacterVisualConfig.STATE_CHARGE_ATTACK, \
		CharacterVisualConfig.STATE_JUMP_ATTACK:
			# Las rotaciones cinemáticas y estelas se manejan en _apply_combat_weapon_and_slash_pose
			pass
		CharacterVisualConfig.STATE_CHARGING, CharacterVisualConfig.STATE_CHARGE_READY:
			_right_arm_pivot.rotation.x = -0.95
			_right_arm_pivot.rotation.y = -0.75
		CharacterVisualConfig.STATE_PUSH, CharacterVisualConfig.STATE_PULL:
			var push_phase: float = stepped_time * 9.0
			var leg_swing: float = sin(push_phase) * 0.45
			_right_arm_pivot.rotation.x = -1.25
			_left_arm_pivot.rotation.x = -1.25
			_right_leg_pivot.rotation.x = leg_swing
			_left_leg_pivot.rotation.x = -leg_swing
		_:
			_right_arm_pivot.rotation = Vector3.ZERO
			_left_arm_pivot.rotation = Vector3.ZERO


func apply_blob_shadow(world_y: float, scale_factor: float, alpha: float) -> void:
	if _silhouette_material != null:
		var root_y: float = _character_root.global_position.y if (_character_root != null and _character_root.is_inside_tree()) else world_y
		_silhouette_material.set_shader_parameter("character_root_y", root_y)

	if _blob_shadow_mesh == null:
		return
	_blob_shadow_mesh.visible = (_config != null and _config.blob_shadow_enabled)
	if not _blob_shadow_mesh.visible:
		return
	if _blob_shadow_mesh.is_inside_tree():
		var current_global := _blob_shadow_mesh.global_position
		current_global.y = world_y
		_blob_shadow_mesh.global_position = current_global
	else:
		_blob_shadow_mesh.position.y = world_y

	_blob_shadow_mesh.scale = Vector3(scale_factor, 1.0, scale_factor)
	if _blob_shadow_material != null:
		_blob_shadow_material.albedo_color = Color(0.02, 0.02, 0.05, alpha)


func apply_combat_stance_mode(enabled: bool) -> void:
	_combat_stance_enabled = enabled
	_refresh_weapon_visibility()


func is_combat_stance_enabled() -> bool:
	return _combat_stance_enabled


func set_combat_stance_poses(
	idle_r_arm_deg: Vector3,
	idle_l_arm_deg: Vector3,
	idle_spine_deg: Vector3,
	walk_r_arm_deg: Vector3,
	breath_amp: float = 0.04
) -> void:
	_combat_idle_right_arm_deg = idle_r_arm_deg
	_combat_idle_left_arm_deg = idle_l_arm_deg
	_combat_idle_spine_deg = idle_spine_deg
	_combat_walk_right_arm_deg = walk_r_arm_deg
	_combat_idle_breath_amp = maxf(0.0, breath_amp)


func _refresh_weapon_visibility() -> void:
	var hide_for_hands: bool = (
		_last_combat_state == CharacterVisualConfig.STATE_PUSH
		or _last_combat_state == CharacterVisualConfig.STATE_PULL
		or _last_combat_state == CharacterVisualConfig.STATE_CARRY_IDLE
		or _last_combat_state == CharacterVisualConfig.STATE_CARRY_WALK
		or _last_combat_state == CharacterVisualConfig.STATE_LIFT_THROW
	)
	var show_weapons: bool = _combat_stance_enabled and not hide_for_hands
	if _sword_pivot != null and is_instance_valid(_sword_pivot):
		_sword_pivot.visible = show_weapons
	if _offhand_pivot != null and is_instance_valid(_offhand_pivot):
		_offhand_pivot.visible = show_weapons
	if _shield_mesh != null and is_instance_valid(_shield_mesh):
		_shield_mesh.visible = show_weapons
	if _active_weapon_node != null and is_instance_valid(_active_weapon_node):
		_active_weapon_node.visible = show_weapons
	if _active_offhand_weapon_node != null and is_instance_valid(_active_offhand_weapon_node):
		_active_offhand_weapon_node.visible = show_weapons


func apply_equipment_visuals(visual_profile: Dictionary) -> void:
	if _sword_blade_mat != null and visual_profile.has("blade_color"):
		_sword_blade_mat.albedo_color = visual_profile["blade_color"]
	if _sword_guard_mat != null and visual_profile.has("guard_color"):
		_sword_guard_mat.albedo_color = visual_profile["guard_color"]
	if _sword_blade_mesh != null and visual_profile.has("blade_scale"):
		_sword_blade_mesh.scale = visual_profile["blade_scale"]

	if _shield_mat != null and visual_profile.has("shield_color"):
		_shield_mat.albedo_color = visual_profile["shield_color"]
	if _shield_mesh != null and visual_profile.has("shield_scale"):
		_shield_mesh.scale = visual_profile["shield_scale"]

	if _helm_crest_mesh != null and visual_profile.has("show_helm"):
		_helm_crest_mesh.visible = bool(visual_profile["show_helm"])
	if _helm_crest_mat != null and visual_profile.has("helm_color"):
		_helm_crest_mat.albedo_color = visual_profile["helm_color"]


func _has_native_attack_anim(state_name: String) -> bool:
	if _anim_player == null:
		return false
	var clip := _resolve_clip_name(state_name)
	if clip == "":
		return false
	if _weapon_visual_profile != null:
		var weapon_candidates: PackedStringArray = _weapon_visual_profile.get_clip_candidates(state_name)
		if not weapon_candidates.is_empty() and clip in weapon_candidates:
			if CharacterVisualCore.is_combat_state(state_name) or state_name == CharacterVisualConfig.STATE_CHARGING or state_name == CharacterVisualConfig.STATE_CHARGE_READY:
				return true
	return (
		clip.begins_with("Durazno_Attack_")
		or clip == "Durazno_Jump_Attack"
		or clip == "Durazno_Charge_Attack"
		or clip == "Durazno_Charge_Stance"
		or clip == "Durazno_Charge_Walk"
		or clip == "Durazno_Dash"
		or (_is_jump_attack_landing and state_name == CharacterVisualConfig.STATE_JUMP_ATTACK and (clip == "Durazno_Land" or clip == "Annia_Land" or clip == "Land"))
	)


func _apply_gltf_animation(state_name: String, stepped_time: float) -> void:
	var clip_name := _resolve_clip_name(state_name)
	if clip_name == "":
		if _anim_player.is_playing() or _anim_player.current_animation != "":
			_anim_player.seek(0.0, true)
			_anim_player.stop()
		return

	# Si es un estado de ataque pero el modelo no tiene animación de ataque nativa (ej. Durazno o Kenney),
	# no sobreescribir con ningún clip para permitir el movimiento procedural de corte y espada
	var is_attack_state := (
		state_name == CharacterVisualConfig.STATE_ATTACK_1
		or state_name == CharacterVisualConfig.STATE_ATTACK_2
		or state_name == CharacterVisualConfig.STATE_ATTACK_3
		or state_name == CharacterVisualConfig.STATE_CHARGE_ATTACK
		or state_name == CharacterVisualConfig.STATE_JUMP_ATTACK
		or state_name == CharacterVisualConfig.STATE_DASH
	)
	var blend_time: float = _config.animation_blend_time if _config != null else 0.10
	var is_exiting_jump_or_land: bool = (_last_gltf_state == CharacterVisualConfig.STATE_LANDING or _last_gltf_state == CharacterVisualConfig.STATE_JUMP_FALL)
	var is_grounded_locomotion: bool = (state_name == CharacterVisualConfig.STATE_IDLE or state_name == CharacterVisualConfig.STATE_WALK or state_name == CharacterVisualConfig.STATE_RUN)
	if is_grounded_locomotion and is_exiting_jump_or_land:
		if _config != null:
			blend_time = _config.landing_blend_time
	elif state_name == CharacterVisualConfig.STATE_LANDING:
		blend_time = minf(0.06, blend_time)
	_last_gltf_state = state_name
	if is_attack_state and not _has_native_attack_anim(state_name):
		if state_name == CharacterVisualConfig.STATE_JUMP_ATTACK:
			# Para Jump Attack sin clip nativo: no detener de golpe AnimationPlayer;
			# mantener la animación de salto reproduciéndose con suavidad para evitar el corte abrupto
			var jump_clip := _resolve_clip_name(CharacterVisualConfig.STATE_JUMP_FALL)
			if jump_clip != "" and _anim_player.has_animation(jump_clip):
				if not _anim_player.is_playing() or _anim_player.current_animation != jump_clip:
					_anim_player.play(jump_clip, blend_time)
		else:
			# Para ataques terrestres sin clip nativo: fijar pose base de Idle en t=0 y pausar
			# AnimationPlayer para que _process() no sobreescriba los huesos del brazo/columna.
			var idle_clip := _resolve_clip_name(CharacterVisualConfig.STATE_IDLE)
			if idle_clip != "" and _anim_player.has_animation(idle_clip):
				if _anim_player.current_animation != idle_clip:
					_anim_player.play(idle_clip, 0.0)
					_anim_player.seek(0.0, true)
				_anim_player.pause()
			else:
				if _anim_player.is_playing() or _anim_player.current_animation != "":
					_anim_player.stop()
		return

	if _anim_player.current_animation != clip_name or not _anim_player.is_playing():
		var is_transient: bool = CharacterVisualCore.is_transient_action_state(state_name)
		var eff_blend: float = 0.0 if (is_attack_state or is_transient) else (blend_time if (_visual_pivot != null and _visual_pivot.is_inside_tree() and not Engine.is_editor_hint()) else 0.0)
		_anim_player.play(clip_name, eff_blend)

	var target_speed: float = 1.0
	match state_name:
		CharacterVisualConfig.STATE_WALK, CharacterVisualConfig.STATE_CARRY_WALK:
			target_speed = get_walk_animation_speed()
		CharacterVisualConfig.STATE_RUN:
			target_speed = _config.run_animation_speed if _config != null else 1.25
		CharacterVisualConfig.STATE_JUMP_FALL:
			target_speed = 1.0
		CharacterVisualConfig.STATE_LANDING:
			var l_dur: float = _config.landing_duration_sec if (_config != null and _config.landing_duration_sec > 0.05) else 0.24
			var l_anim := _anim_player.get_animation(clip_name)
			if l_anim != null and l_anim.length > 0.05:
				target_speed = clampf(l_anim.length / l_dur, 0.5, 4.0)
			else:
				target_speed = 1.0
		_:
			if clip_name == "Durazno_Charge_Walk":
				target_speed = get_walk_animation_speed() * 0.65
			else:
				target_speed = 1.0
	_anim_player.speed_scale = target_speed

	var anim := _anim_player.get_animation(clip_name)
	if anim != null and anim.length > 0.0:
		var attack_duration: float = _get_attack_duration_sec(state_name)
		var transient_duration: float = _get_transient_state_duration_sec(state_name, anim.length)
		if attack_duration > 0.0 and _has_native_attack_anim(state_name):
			if state_name == CharacterVisualConfig.STATE_JUMP_ATTACK and _is_jump_attack_landing:
				var land_prog: float = clampf(float(_jump_attack_landing_frame) / 8.0, 0.0, 1.0)
				_anim_player.seek(land_prog * anim.length, true)
			else:
				var max_prog: float = 0.92 if state_name == CharacterVisualConfig.STATE_JUMP_ATTACK else 1.0
				var progress: float = clampf(stepped_time / attack_duration, 0.0, max_prog)
				_anim_player.seek(progress * anim.length, true)
			if _visual_pivot == null or not _visual_pivot.is_inside_tree():
				_anim_player.advance(0.0)
		elif transient_duration > 0.0 and CharacterVisualCore.is_transient_action_state(state_name):
			var t_prog: float = clampf(stepped_time / transient_duration, 0.0, 1.0)
			_anim_player.seek(t_prog * anim.length, true)
			if _visual_pivot == null or not _visual_pivot.is_inside_tree():
				_anim_player.advance(0.0)
		elif state_name == CharacterVisualConfig.STATE_WALK or state_name == CharacterVisualConfig.STATE_RUN or clip_name == "Durazno_Charge_Walk":
			var use_stepped_loco: bool = (_config != null and _config.animation_fps <= 15.5) or _visual_pivot == null or not _visual_pivot.is_inside_tree() or Engine.is_editor_hint()
			if use_stepped_loco:
				var seek_pos: float = fmod(stepped_time * target_speed, anim.length)
				_anim_player.seek(seek_pos, true)
				if _visual_pivot == null or not _visual_pivot.is_inside_tree():
					_anim_player.advance(0.0)
		elif state_name == CharacterVisualConfig.STATE_LANDING:
			var use_stepped_land: bool = (_config != null and _config.animation_fps <= 15.5) or _visual_pivot == null or not _visual_pivot.is_inside_tree() or Engine.is_editor_hint()
			if use_stepped_land:
				_anim_player.seek(clampf(stepped_time * target_speed, 0.0, anim.length), true)
				if _visual_pivot == null or not _visual_pivot.is_inside_tree():
					_anim_player.advance(0.0)


func _get_attack_duration_sec(state_name: String) -> float:
	var c_cfg: MeleeCombatConfig = _config.combat_config if _config != null else null
	var tick_rate: float = MeleeCombatConfig.NDS_TICK_RATE
	match state_name:
		CharacterVisualConfig.STATE_ATTACK_1:
			var f1: int = c_cfg.attack_1_total_frames if c_cfg != null else 26
			return float(maxi(1, f1)) / tick_rate
		CharacterVisualConfig.STATE_ATTACK_2:
			var f2: int = c_cfg.attack_2_total_frames if c_cfg != null else 28
			return float(maxi(1, f2)) / tick_rate
		CharacterVisualConfig.STATE_ATTACK_3:
			var f3: int = c_cfg.attack_3_total_frames if c_cfg != null else 38
			return float(maxi(1, f3)) / tick_rate
		CharacterVisualConfig.STATE_CHARGE_ATTACK:
			var fc: int = c_cfg.charge_attack_total_frames if c_cfg != null else 24
			return float(maxi(1, fc)) / tick_rate
		CharacterVisualConfig.STATE_DASH:
			var fd: int = c_cfg.dash_total_frames if c_cfg != null else 16
			return float(maxi(1, fd)) / tick_rate
		CharacterVisualConfig.STATE_JUMP_ATTACK:
			return 24.0 / tick_rate
		_:
			return -1.0


func _get_transient_state_duration_sec(state_name: String, anim_length: float) -> float:
	match state_name:
		CharacterVisualConfig.STATE_CAST_RELEASE:
			return maxf(0.05, _config.cast_release_duration_sec) if _config != null else 0.35
		CharacterVisualConfig.STATE_LIFT_THROW:
			return maxf(0.05, _config.lift_throw_duration_sec) if _config != null else 0.40
		CharacterVisualConfig.STATE_HURT:
			return 0.22
		CharacterVisualConfig.STATE_DEATH:
			if _config != null and _config.death_solo_sequence_sec > 0.05:
				return _config.death_solo_sequence_sec
			return maxf(0.20, anim_length)
		_:
			return -1.0


func _resolve_clip_name(state_name: String) -> String:
	if _anim_player == null:
		return ""
	var list := _anim_player.get_animation_list()
	if list.is_empty():
		return ""

	if _weapon_visual_profile != null:
		var custom_candidates := _weapon_visual_profile.get_clip_candidates(state_name)
		for custom_clip in custom_candidates:
			if list.has(custom_clip):
				return custom_clip

	var candidates: Array[String] = []
	match state_name:
		CharacterVisualConfig.STATE_WALK, CharacterVisualConfig.STATE_PUSH, CharacterVisualConfig.STATE_PULL:
			if _combat_stance_enabled:
				candidates = ["Durazno_Combat_Walk", "Durazno_Walking", "Dwarf_Walk", "Walking_A", "walk", "Walk", "Running_A", "run", "Run"]
			else:
				candidates = ["Durazno_Walking", "Dwarf_Walk", "Walking_A", "walk", "Walk", "Running_A", "run", "Run"]
		CharacterVisualConfig.STATE_RUN:
			if _combat_stance_enabled:
				candidates = ["Durazno_Combat_Run", "Durazno_Combat_Walk", "Durazno_Walking", "Durazno_Run", "Dwarf_Walk", "Running_A", "Walking_A", "walk", "Walk", "run", "Run", "sprint"]
			else:
				candidates = ["Durazno_Walking", "Durazno_Run", "Dwarf_Walk", "Running_A", "Walking_A", "walk", "Walk", "run", "Run", "sprint"]
		CharacterVisualConfig.STATE_JUMP_FALL:
			candidates = ["Durazno_Jump", "Annia_Jump", "Jump", "Jumping", "Jump_Idle", "jump", "fall", "Fall"]
		CharacterVisualConfig.STATE_LANDING:
			candidates = ["Durazno_Land", "Annia_Land", "Land", "land", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_JUMP_ATTACK:
			if _is_jump_attack_landing:
				candidates = ["Durazno_Land", "Annia_Land", "Land", "land", "Durazno_Jump_Attack", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
			else:
				candidates = ["Durazno_Jump_Attack", "Durazno_Jump", "Annia_Jump", "Jump", "Jumping", "Jump_Idle", "jump", "fall", "Fall"]
		CharacterVisualConfig.STATE_CASTING_STANCE:
			candidates = ["Durazno_Casting_Stance", "Spellcast_Long", "Spellcasting", "crouch", "Crouch", "Durazno_Idle", "Dwarf_Idle", "idle", "Idle", "Idle_A"]
		CharacterVisualConfig.STATE_CAST_RELEASE:
			candidates = ["Durazno_Cast_Release", "Spellcast_Long", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_CARRY_IDLE:
			candidates = ["Durazno_Lift_Carry_Idle", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_CARRY_WALK:
			candidates = ["Durazno_Lift_Carry_Walk", "Durazno_Lift_Carry_Idle", "Durazno_Walking", "Walk", "walk", "Idle", "idle"]
		CharacterVisualConfig.STATE_LIFT_THROW:
			candidates = ["Durazno_Lift_Throw", "Durazno_Attack_1", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_HURT:
			candidates = ["Durazno_Hurt", "Hit_A", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_DEATH:
			candidates = ["Durazno_Death", "Death_A", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_CHARGING, CharacterVisualConfig.STATE_CHARGE_READY:
			if _charge_move_speed > 0.25:
				candidates = ["Durazno_Charge_Walk", "Durazno_Charge_Stance", "Block", "2H_Melee_Idle", "crouch", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
			else:
				candidates = ["Durazno_Charge_Stance", "Block", "2H_Melee_Idle", "crouch", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_ATTACK_1:
			candidates = ["Durazno_Attack_1", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_ATTACK_2:
			candidates = ["Durazno_Attack_2", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_ATTACK_3:
			candidates = ["Durazno_Attack_3", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_CHARGE_ATTACK:
			candidates = ["Durazno_Charge_Attack", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_DASH:
			candidates = ["Durazno_Dash", "Durazno_Run", "Durazno_Walking", "Running_A", "run", "Run", "Durazno_Idle", "Idle", "idle", "Idle_A"]
		_:
			if _combat_stance_enabled:
				candidates = ["Durazno_Combat_Idle", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
			else:
				candidates = ["Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]

	for candidate in candidates:
		if list.has(candidate):
			return candidate

	# BLINDAJE: Si el estado NO es caminar/correr, JAMÁS debe caer en clips de marcha
	if state_name != CharacterVisualConfig.STATE_WALK and state_name != CharacterVisualConfig.STATE_RUN:
		var idle_fallbacks := ["Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		for idle_cand in idle_fallbacks:
			if list.has(idle_cand):
				return idle_cand
		return ""

	if state_name == CharacterVisualConfig.STATE_IDLE or state_name == "":
		return ""

	return list[0]


func _load_retro_shader() -> void:
	if ResourceLoader.exists(_config.retro_shader_path):
		_retro_shader = load(_config.retro_shader_path) as Shader
	var painterly_path := "res://assets/shaders/painterly_character.gdshader"
	if ResourceLoader.exists(painterly_path):
		_painterly_shader = load(painterly_path) as Shader
	var brush_normal_path := "res://assets/models/characters/durazno/tex_painterly_brush_normal.png"
	if ResourceLoader.exists(brush_normal_path):
		_painterly_brush_normal = load(brush_normal_path) as Texture2D


func _apply_painterly_uniforms_to_materials() -> void:
	for entry in _painterly_materials:
		var sm: ShaderMaterial = entry.get("mat") as ShaderMaterial
		if sm != null:
			var is_body: bool = bool(entry.get("is_body", false))
			_apply_painterly_uniforms_to_single_material(sm, is_body)


func _apply_painterly_uniforms_to_single_material(sm: ShaderMaterial, is_body_surface: bool) -> void:
	var n_mult: float = 0.72 if is_body_surface else 1.0
	var v_mult: float = 0.65 if is_body_surface else 1.0
	sm.set_shader_parameter("brush_scale", painterly_brush_scale)
	sm.set_shader_parameter("normal_strength", painterly_normal_strength * n_mult)
	sm.set_shader_parameter("paint_variation", painterly_paint_variation * v_mult)
	sm.set_shader_parameter("shadow_tint", painterly_shadow_tint)
	sm.set_shader_parameter("lit_tint", painterly_lit_tint)


func _load_silhouette_shader() -> void:
	var path: String = "res://assets/shaders/occlusion_silhouette.gdshader"
	if _config != null and _config.silhouette_shader_path != "":
		path = _config.silhouette_shader_path
	if ResourceLoader.exists(path):
		_silhouette_shader = load(path) as Shader
	if _silhouette_shader != null:
		_silhouette_material = ShaderMaterial.new()
		_silhouette_material.shader = _silhouette_shader
		var col: Color = _config.silhouette_color if _config != null else Color(1.0, 1.0, 1.0, 1.0)
		var bias: float = _config.silhouette_occlusion_bias if _config != null else 0.85
		var min_h: float = _config.silhouette_min_height if _config != null else 0.35
		var enabled: bool = _config.silhouette_enabled if _config != null else false
		_silhouette_material.set_shader_parameter("silhouette_color", col)
		_silhouette_material.set_shader_parameter("occlusion_bias", bias)
		_silhouette_material.set_shader_parameter("min_silhouette_height", min_h)
		_silhouette_material.set_shader_parameter("character_root_y", 0.0)
		_silhouette_material.set_shader_parameter("silhouette_enabled", enabled)


func set_durazno_model_scale(scale_val: float) -> void:
	var clamped: float = clampf(scale_val, 0.3, 1.5)
	if _config != null:
		_config.durazno_model_scale = clamped
	if _model_instance != null and _model_instance.name == "DuraznoCharacter":
		_model_instance.scale = Vector3.ONE * clamped


func _build_character_rig() -> void:
	if _visual_pivot == null:
		return
	_painterly_materials.clear()

	# Idempotencia absoluta: eliminar cualquier rig o espada residual previa en _visual_pivot
	_clear_visual_rig_nodes()

	_character_root = Node3D.new()
	_character_root.name = "ClavatCharacterModel"
	_visual_pivot.add_child(_character_root)

	var model_path: String = _config.model_resource_path
	var is_durazno_cfg: bool = model_path.to_lower().contains("durazno")
	if is_durazno_cfg and ResourceLoader.exists(_config.durazno_model_resource_path):
		model_path = _config.durazno_model_resource_path

	if ResourceLoader.exists(model_path):
		var packed := load(model_path) as PackedScene
		if packed != null:
			_model_instance = packed.instantiate() as Node3D
			if _model_instance != null:
				var is_kaykit: bool = model_path.contains("kaykit")
				var is_mixamo: bool = model_path.to_lower().contains("annia") or model_path.to_lower().contains("mixamo")
				var is_durazno: bool = is_durazno_cfg
				if is_durazno:
					_model_instance.name = "DuraznoCharacter"
					_model_instance.scale = Vector3.ONE * _config.durazno_model_scale
				elif is_mixamo:
					_model_instance.name = "AnniaCharacterFBX"
					_model_instance.scale = Vector3(0.58, 0.58, 0.58)
				elif is_kaykit:
					_model_instance.name = "KayKitModelGLB"
					_model_instance.scale = Vector3(0.85, 0.85, 0.85)
				elif _config.model_resource_path.contains("orc"):
					_model_instance.name = "KenneyOrcGLB"
					_model_instance.scale = Vector3(1.15, 1.15, 1.15)
				else:
					_model_instance.name = "KenneyCharacterGLB"
					_model_instance.scale = Vector3(1.15, 1.15, 1.15)
				_character_root.add_child(_model_instance)
				_using_fallback_rig = false
				_anim_player = _find_animation_player(_model_instance)
				_load_external_animations_if_present()
				_apply_retro_shader_to_hierarchy(_model_instance)
				_attach_equipment_sockets(_model_instance)
				_inject_native_combo_attack_animations()
				return

	_using_fallback_rig = true
	_build_fallback_mesh()


func _load_external_animations_if_present() -> void:
	if _config == null:
		return
	if _anim_player == null and _model_instance != null and _config.model_resource_path.to_lower().contains("durazno"):
		_anim_player = AnimationPlayer.new()
		_anim_player.name = "AnimationPlayer"
		_model_instance.add_child(_anim_player)
	if _anim_player == null:
		return

	# AISLAMIENTO CRÍTICO DE BIBLIOTECA DE ANIMACIÓN:
	# En Godot 4, los PackedScene importados (.fbx / .glb) comparten por referencia la misma instancia de
	# AnimationLibrary("") en memoria entre todas las escenas y mapas.
	# Jamás debemos mutar (add_animation / remove_animation) la AnimationLibrary importada original in-place,
	# porque corrompería las siguientes cargas de Durazno_Walking.fbx haciendo que anim_list[0] sea "Attack_1".
	var isolated_lib := AnimationLibrary.new()
	var orig_mixamo_clip: Animation = null
	if _anim_player.has_animation_library(""):
		var imported_lib := _anim_player.get_animation_library("")
		if imported_lib != null:
			if imported_lib.has_animation("mixamo_com"):
				orig_mixamo_clip = imported_lib.get_animation("mixamo_com")
			elif imported_lib.has_animation("mixamo.com"):
				orig_mixamo_clip = imported_lib.get_animation("mixamo.com")
			for existing_name in imported_lib.get_animation_list():
				var ex_str := String(existing_name)
				if ex_str == "mixamo_com" or ex_str == "mixamo.com" or ex_str.begins_with("Attack_") or ex_str == "RESET":
					continue
				var ex_anim := imported_lib.get_animation(existing_name)
				if _is_valid_skeletal_locomotion_clip(ex_anim):
					isolated_lib.add_animation(existing_name, ex_anim.duplicate() as Animation)
		_anim_player.remove_animation_library("")
	_anim_player.add_animation_library("", isolated_lib)

	var is_mixamo: bool = _config.model_resource_path.to_lower().contains("annia") or _config.model_resource_path.to_lower().contains("mixamo")
	var is_durazno: bool = _config.model_resource_path.to_lower().contains("durazno")

	if is_durazno:
		if _anim_player.has_animation("Durazno_Attack_1") and _anim_player.has_animation("Durazno_Idle"):
			# Modelo unificado Model-First (durazno_lowpoly.glb): clips nativos embebidos sin remapeo de escala/FBX
			var native_idle := _anim_player.get_animation("Durazno_Idle")
			if native_idle != null:
				native_idle.loop_mode = Animation.LOOP_LINEAR
				_inject_cloned_animation(_anim_player, "Idle", native_idle, Animation.LOOP_LINEAR)
			if _anim_player.has_animation("Durazno_Walk"):
				var native_walk := _anim_player.get_animation("Durazno_Walk")
				if native_walk != null:
					native_walk.loop_mode = Animation.LOOP_LINEAR
					_inject_cloned_animation(_anim_player, "Durazno_Walking", native_walk, Animation.LOOP_LINEAR)
					_inject_cloned_animation(_anim_player, "Walk", native_walk, Animation.LOOP_LINEAR)
			if _anim_player.has_animation("Durazno_Run"):
				var native_run := _anim_player.get_animation("Durazno_Run")
				if native_run != null:
					native_run.loop_mode = Animation.LOOP_LINEAR
					_inject_cloned_animation(_anim_player, "Run", native_run, Animation.LOOP_LINEAR)
			if _anim_player.has_animation("Durazno_Jump_Full"):
				var raw_jump := _anim_player.get_animation("Durazno_Jump_Full")
				if raw_jump != null:
					var trimmed_jump := _trim_animation(raw_jump, 0.50, 1.10, Animation.LOOP_NONE)
					_ground_animation_hips_to_idle_feet(trimmed_jump, native_idle, false)
					_inject_cloned_animation(_anim_player, "Durazno_Jump", trimmed_jump, Animation.LOOP_NONE)
					_inject_cloned_animation(_anim_player, "Jump", trimmed_jump, Animation.LOOP_NONE)
					if raw_jump.length > _config.landing_clip_start_t + 0.04:
						var land_end: float = minf(raw_jump.length, _config.landing_clip_end_t)
						var trimmed_land := _trim_animation(raw_jump, _config.landing_clip_start_t, land_end, Animation.LOOP_NONE, true, false)
						_ground_animation_hips_to_idle_feet(trimmed_land, native_idle, true)
						_inject_cloned_animation(_anim_player, "Durazno_Land", trimmed_land, Animation.LOOP_NONE)
						_inject_cloned_animation(_anim_player, "Land", trimmed_land, Animation.LOOP_NONE)
			for loop_clip_name in ["Durazno_Charge_Stance", "Durazno_Casting_Stance", "Durazno_Lift_Carry_Idle", "Durazno_Lift_Carry_Walk"]:
				if _anim_player.has_animation(loop_clip_name):
					var l_clip := _anim_player.get_animation(loop_clip_name)
					if l_clip != null:
						l_clip.loop_mode = Animation.LOOP_LINEAR
			var combo_v2_path: String = _config.get_durazno_combo_v2_path()
			if combo_v2_path != "" and ResourceLoader.exists(combo_v2_path):
				_load_durazno_blender_animations_pack(combo_v2_path)
			_build_durazno_charge_walk_clip()
			return

		if orig_mixamo_clip == null:
			for candidate_name in isolated_lib.get_animation_list():
				var cand_anim := isolated_lib.get_animation(candidate_name)
				if _is_valid_skeletal_locomotion_clip(cand_anim):
					orig_mixamo_clip = cand_anim
					break
		if orig_mixamo_clip != null and _is_valid_skeletal_locomotion_clip(orig_mixamo_clip):
			_inject_cloned_animation(_anim_player, "Durazno_Walking", orig_mixamo_clip, Animation.LOOP_LINEAR)
			_inject_cloned_animation(_anim_player, "Walk", orig_mixamo_clip, Animation.LOOP_LINEAR)
		elif _config.durazno_walk_animation_path != "" and ResourceLoader.exists(_config.durazno_walk_animation_path):
			var walk_path: String = _config.durazno_walk_animation_path
			_load_mixamo_file_animation(walk_path, "Durazno_Walking", Animation.LOOP_LINEAR)
			if _anim_player.has_animation("Durazno_Walking"):
				var orig_anim := _anim_player.get_animation("Durazno_Walking")
				if orig_anim != null:
					_inject_cloned_animation(_anim_player, "Walk", orig_anim, Animation.LOOP_LINEAR)

		var idle_path: String = _config.get_durazno_idle_path()
		if idle_path != "" and ResourceLoader.exists(idle_path):
			_load_mixamo_file_animation(idle_path, "Durazno_Idle", Animation.LOOP_LINEAR)
			if _anim_player.has_animation("Durazno_Idle"):
				var orig_idle := _anim_player.get_animation("Durazno_Idle")
				if orig_idle != null:
					_inject_cloned_animation(_anim_player, "Idle", orig_idle, Animation.LOOP_LINEAR)

		var jump_path: String = _config.get_durazno_jump_path()
		if jump_path != "" and ResourceLoader.exists(jump_path):
			_load_mixamo_file_animation(jump_path, "Durazno_Jump_Raw", Animation.LOOP_NONE)
			if _anim_player.has_animation("Durazno_Jump_Raw"):
				var raw_jump := _anim_player.get_animation("Durazno_Jump_Raw")
				if raw_jump != null:
					# Recortar la anticipación de agacharse en el suelo (0.0s a 0.50s) hasta el contacto de pies (1.10s -> 0.60s)
					# para que el salto coincida 1:1 con el tiempo aéreo (2 * 0.30s = 0.60s) sin cortarse en el aire
					var trimmed_jump := _trim_animation(raw_jump, 0.50, 1.10, Animation.LOOP_NONE)
					var durazno_idle := _anim_player.get_animation("Durazno_Idle") if _anim_player.has_animation("Durazno_Idle") else null
					_ground_animation_hips_to_idle_feet(trimmed_jump, durazno_idle, false)
					_inject_cloned_animation(_anim_player, "Durazno_Jump", trimmed_jump, Animation.LOOP_NONE)
					_inject_cloned_animation(_anim_player, "Jump", trimmed_jump, Animation.LOOP_NONE)
					if raw_jump.length > _config.landing_clip_start_t + 0.04:
						var land_end: float = minf(raw_jump.length, _config.landing_clip_end_t)
						# lock_hips_y = false para conservar la flexión real en Y (agacharse y volver a erguirse a pie)
						var trimmed_land := _trim_animation(raw_jump, _config.landing_clip_start_t, land_end, Animation.LOOP_NONE, true, false)
						_ground_animation_hips_to_idle_feet(trimmed_land, durazno_idle, true)
						_inject_cloned_animation(_anim_player, "Durazno_Land", trimmed_land, Animation.LOOP_NONE)
						_inject_cloned_animation(_anim_player, "Land", trimmed_land, Animation.LOOP_NONE)
					if isolated_lib.has_animation("Durazno_Jump_Raw"):
						isolated_lib.remove_animation("Durazno_Jump_Raw")

		var pack_path: String = _config.get_durazno_animations_path()
		if pack_path != "" and ResourceLoader.exists(pack_path):
			_load_durazno_blender_animations_pack(pack_path)
		var combo_v2_fb_path: String = _config.get_durazno_combo_v2_path()
		if combo_v2_fb_path != "" and ResourceLoader.exists(combo_v2_fb_path):
			_load_durazno_blender_animations_pack(combo_v2_fb_path)

		_apply_gltf_animation(CharacterVisualConfig.STATE_IDLE, 0.0)
		return

	if not is_mixamo:
		return

	var anim_sources: Dictionary = {
		"Dwarf_Idle": "res://assets/models/characters/deeply/Dwarf Idle.fbx",
		"Dwarf_Walk": "res://assets/models/characters/deeply/Dwarf Walk.fbx",
		"Great_Sword_Slash": "res://assets/models/characters/deeply/Great Sword Slash.fbx",
		"Annia_Jump_Raw": "res://assets/models/characters/deeply/Jumping.fbx"
	}

	for anim_name: String in anim_sources:
		var path: String = anim_sources[anim_name]
		var loop := Animation.LOOP_LINEAR if (anim_name.contains("Idle") or anim_name.contains("Walk")) else Animation.LOOP_NONE
		_load_mixamo_file_animation(path, anim_name, loop)

	if _anim_player.has_animation("Annia_Jump_Raw"):
		var raw_jump := _anim_player.get_animation("Annia_Jump_Raw")
		if raw_jump != null:
			var trimmed_jump := _trim_animation(raw_jump, 0.50, 1.04, Animation.LOOP_NONE)
			var annia_idle := _anim_player.get_animation("Dwarf_Idle") if _anim_player.has_animation("Dwarf_Idle") else null
			_ground_animation_hips_to_idle_feet(trimmed_jump, annia_idle, false)
			_inject_cloned_animation(_anim_player, "Annia_Jump", trimmed_jump, Animation.LOOP_NONE)
			_inject_cloned_animation(_anim_player, "Jump", trimmed_jump, Animation.LOOP_NONE)
			_inject_cloned_animation(_anim_player, "Jumping", trimmed_jump, Animation.LOOP_NONE)
			if raw_jump.length > _config.landing_clip_start_t + 0.04:
				var land_end: float = minf(raw_jump.length, _config.landing_clip_end_t)
				var trimmed_land := _trim_animation(raw_jump, _config.landing_clip_start_t, land_end, Animation.LOOP_NONE, true, false)
				_ground_animation_hips_to_idle_feet(trimmed_land, annia_idle, true)
				_inject_cloned_animation(_anim_player, "Annia_Land", trimmed_land, Animation.LOOP_NONE)
				_inject_cloned_animation(_anim_player, "Land", trimmed_land, Animation.LOOP_NONE)
			if isolated_lib.has_animation("Annia_Jump_Raw"):
				isolated_lib.remove_animation("Annia_Jump_Raw")

	if _anim_player.has_animation("Dwarf_Idle"):
		var orig_idle := _anim_player.get_animation("Dwarf_Idle")
		if orig_idle != null:
			_inject_cloned_animation(_anim_player, "Idle", orig_idle, Animation.LOOP_LINEAR)
			_inject_cloned_animation(_anim_player, "idle", orig_idle, Animation.LOOP_LINEAR)

	if _anim_player.has_animation("Dwarf_Walk"):
		var orig_walk := _anim_player.get_animation("Dwarf_Walk")
		if orig_walk != null:
			_inject_cloned_animation(_anim_player, "Walk", orig_walk, Animation.LOOP_LINEAR)
			_inject_cloned_animation(_anim_player, "walk", orig_walk, Animation.LOOP_LINEAR)


func _is_valid_skeletal_locomotion_clip(anim: Animation) -> bool:
	if anim == null:
		return false
	for t in range(anim.get_track_count()):
		var p_str := String(anim.track_get_path(t))
		if p_str.contains("ClavatSwordPivot") or p_str.contains("MixamoRightArmDriver") or p_str.contains("SwordRibbonTrailMesh"):
			return false
	return true


func _load_durazno_blender_animations_pack(pack_path: String) -> void:
	if _anim_player == null or not ResourceLoader.exists(pack_path):
		return
	var packed := load(pack_path) as PackedScene
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return
	var src_ap := _find_animation_player(inst)
	if src_ap != null:
		var anim_root_node: Node = _anim_player.get_node_or_null(_anim_player.root_node)
		if anim_root_node == null:
			anim_root_node = _model_instance if _model_instance != null else _character_root
		var target_skel: Skeleton3D = _mixamo_skeleton
		if target_skel == null and _character_root != null:
			target_skel = _character_root.find_child("Skeleton3D", true, false) as Skeleton3D
		var src_skel := inst.find_child("Skeleton3D", true, false) as Skeleton3D
		var has_hips_remap: bool = false
		var t_hips_orig := Vector3.ZERO
		var s_hips_orig := Vector3.ZERO
		var uniform_pos_scale: float = 1.0
		var flip_y_delta: bool = false
		if target_skel != null and src_skel != null:
			var t_hips: int = target_skel.find_bone("mixamorig_Hips")
			if t_hips == -1:
				t_hips = target_skel.find_bone("mixamorig:Hips")
			var s_hips: int = src_skel.find_bone("mixamorig_Hips")
			if s_hips == -1:
				s_hips = src_skel.find_bone("mixamorig:Hips")
			if t_hips != -1 and s_hips != -1:
				t_hips_orig = target_skel.get_bone_rest(t_hips).origin
				s_hips_orig = src_skel.get_bone_rest(s_hips).origin
				var t_len: float = t_hips_orig.length()
				var s_len: float = s_hips_orig.length()
				if t_len > 0.0001 and s_len > 0.0001:
					uniform_pos_scale = t_len / s_len
				flip_y_delta = (t_hips_orig.y * s_hips_orig.y < 0.0)
				has_hips_remap = true

		var skel_rel_path: String = ""
		if anim_root_node != null and target_skel != null:
			skel_rel_path = String(anim_root_node.get_path_to(target_skel))

		var loop_clips: Array[String] = [
			"Durazno_Run",
			"Durazno_Charge_Stance",
			"Durazno_Casting_Stance",
			"Durazno_Lift_Carry_Idle",
			"Durazno_Lift_Carry_Walk",
		]
		for anim_name_sn in src_ap.get_animation_list():
			var raw_name := String(anim_name_sn)
			var anim_name := raw_name.get_slice("|", raw_name.get_slice_count("|") - 1) if raw_name.contains("|") else raw_name
			if anim_name == "RESET" or anim_name == "Durazno_Idle":
				continue
			var src_anim := src_ap.get_animation(anim_name_sn)
			if src_anim == null:
				continue
			var loop_mode: Animation.LoopMode = Animation.LOOP_LINEAR if loop_clips.has(anim_name) else Animation.LOOP_NONE
			_inject_cloned_animation(_anim_player, anim_name, src_anim, loop_mode)
			if skel_rel_path != "" and _anim_player.has_animation(anim_name):
				var injected := _anim_player.get_animation(anim_name)
				if injected != null:
					for t_idx in range(injected.get_track_count() - 1, -1, -1):
						var tp := injected.track_get_path(t_idx)
						var sub := tp.get_concatenated_subnames()
						if sub == "":
							injected.remove_track(t_idx)
							continue
						var bone_name := String(sub)
						if target_skel.find_bone(bone_name) == -1 and target_skel.find_bone(bone_name.replace(":", "_")) != -1:
							bone_name = bone_name.replace(":", "_")
						injected.track_set_path(t_idx, NodePath("%s:%s" % [skel_rel_path, bone_name]))
						if has_hips_remap and injected.track_get_type(t_idx) == Animation.TYPE_POSITION_3D and bone_name.ends_with("Hips"):
							for k_idx in range(injected.track_get_key_count(t_idx)):
								var raw_pos: Vector3 = injected.track_get_key_value(t_idx, k_idx) as Vector3
								var delta_pos: Vector3 = (raw_pos - s_hips_orig) * uniform_pos_scale
								if flip_y_delta:
									delta_pos.y = -delta_pos.y
								injected.track_set_key_value(t_idx, k_idx, t_hips_orig + delta_pos)
	inst.free()
	_build_durazno_charge_walk_clip()


func _build_durazno_charge_walk_clip() -> void:
	if _anim_player == null:
		return
	if not _anim_player.has_animation("Durazno_Charge_Stance") or not _anim_player.has_animation("Durazno_Walking"):
		return
	var stance_anim: Animation = _anim_player.get_animation("Durazno_Charge_Stance")
	var walk_anim: Animation = _anim_player.get_animation("Durazno_Walking")
	if stance_anim == null or walk_anim == null or walk_anim.length <= 0.0:
		return

	var combined := stance_anim.duplicate(true) as Animation
	combined.length = walk_anim.length
	combined.loop_mode = Animation.LOOP_LINEAR

	var leg_suffixes: Array[String] = [
		"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase",
		"RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"
	]
	# Remove static leg tracks from Charge_Stance copy
	for t_idx in range(combined.get_track_count() - 1, -1, -1):
		var sub: String = String(combined.track_get_path(t_idx).get_concatenated_subnames())
		for sfx in leg_suffixes:
			if sub.ends_with(sfx):
				combined.remove_track(t_idx)
				break

	# Copy walking leg tracks from Durazno_Walking
	for w_idx in range(walk_anim.get_track_count()):
		var sub: String = String(walk_anim.track_get_path(w_idx).get_concatenated_subnames())
		var is_leg: bool = false
		for sfx in leg_suffixes:
			if sub.ends_with(sfx):
				is_leg = true
				break
		if not is_leg:
			continue
		var new_t: int = combined.add_track(walk_anim.track_get_type(w_idx))
		combined.track_set_path(new_t, walk_anim.track_get_path(w_idx))
		combined.track_set_interpolation_type(new_t, walk_anim.track_get_interpolation_type(w_idx))
		for k_idx in range(walk_anim.track_get_key_count(w_idx)):
			combined.track_insert_key(
				new_t,
				walk_anim.track_get_key_time(w_idx, k_idx),
				walk_anim.track_get_key_value(w_idx, k_idx),
				walk_anim.track_get_key_transition(w_idx, k_idx)
			)

	var lib := _anim_player.get_animation_library("")
	if lib != null:
		if lib.has_animation("Durazno_Charge_Walk"):
			lib.remove_animation("Durazno_Charge_Walk")
		lib.add_animation("Durazno_Charge_Walk", combined)


func _load_mixamo_file_animation(path: String, anim_name: String, loop_mode: Animation.LoopMode) -> void:
	if not ResourceLoader.exists(path):
		return
	var packed := load(path) as PackedScene
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return
	var src_ap := _find_animation_player(inst)
	if src_ap != null:
		var clip_to_clone: Animation = null
		if src_ap.has_animation("mixamo_com") and _is_valid_skeletal_locomotion_clip(src_ap.get_animation("mixamo_com")):
			clip_to_clone = src_ap.get_animation("mixamo_com")
		elif src_ap.has_animation("mixamo.com") and _is_valid_skeletal_locomotion_clip(src_ap.get_animation("mixamo.com")):
			clip_to_clone = src_ap.get_animation("mixamo.com")
		elif src_ap.has_animation(anim_name) and _is_valid_skeletal_locomotion_clip(src_ap.get_animation(anim_name)):
			clip_to_clone = src_ap.get_animation(anim_name)
		else:
			var anim_list := src_ap.get_animation_list()
			for candidate_name in anim_list:
				var c_str := String(candidate_name)
				if c_str.begins_with("Attack_") or c_str == "RESET":
					continue
				var cand_anim := src_ap.get_animation(candidate_name)
				if _is_valid_skeletal_locomotion_clip(cand_anim):
					clip_to_clone = cand_anim
					break

		# Si un test anterior en la misma sesión de Godot había eliminado mixamo_com de la librería cacheada,
		# recargar ignorando la caché para recuperar el clip Mixamo original intacto desde el disco.
		if clip_to_clone == null:
			var fresh_packed := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
			if fresh_packed != null:
				var fresh_inst := fresh_packed.instantiate() as Node3D
				if fresh_inst != null:
					var fresh_ap := _find_animation_player(fresh_inst)
					if fresh_ap != null:
						if fresh_ap.has_animation("mixamo_com"):
							clip_to_clone = fresh_ap.get_animation("mixamo_com")
						elif fresh_ap.has_animation("mixamo.com"):
							clip_to_clone = fresh_ap.get_animation("mixamo.com")
						else:
							var f_list := fresh_ap.get_animation_list()
							if not f_list.is_empty():
								clip_to_clone = fresh_ap.get_animation(f_list[0])
					fresh_inst.free()

		if clip_to_clone != null:
			_inject_cloned_animation(_anim_player, anim_name, clip_to_clone, loop_mode)
	inst.free()


func _inject_cloned_animation(
	target_ap: AnimationPlayer,
	anim_name: String,
	src_anim: Animation,
	loop_mode: Animation.LoopMode
) -> void:
	if target_ap == null or src_anim == null:
		return
	var cloned := src_anim.duplicate() as Animation
	if cloned == null:
		return
	cloned.loop_mode = loop_mode

	var is_durazno_model: bool = _config != null and _config.model_resource_path.to_lower().contains("durazno")
	if is_durazno_model:
		_remap_durazno_animation_tracks(target_ap, cloned)

	var lib: AnimationLibrary = null
	if target_ap.has_animation_library(""):
		lib = target_ap.get_animation_library("")
	else:
		lib = AnimationLibrary.new()
		target_ap.add_animation_library("", lib)

	if lib.has_animation(anim_name):
		lib.remove_animation(anim_name)
	lib.add_animation(anim_name, cloned)


## Remapea las pistas de un clip clonado para Durazno hacia el Skeleton3D real del modelo cargado
## (ej. `Skeleton3D:mixamorig_Hips` -> `Armature/Skeleton3D:mixamorig_Hips`).
func _remap_durazno_animation_tracks(target_ap: AnimationPlayer, anim: Animation) -> void:
	if target_ap == null or anim == null or _model_instance == null:
		return
	var target_skel: Skeleton3D = _mixamo_skeleton
	if target_skel == null:
		target_skel = _find_skeleton_recursive(_model_instance)
	if target_skel == null:
		return

	var anim_root: Node = target_ap.get_node_or_null(target_ap.root_node)
	if anim_root == null:
		anim_root = _model_instance
	var skeleton_rel_path: String = String(anim_root.get_path_to(target_skel))
	if skeleton_rel_path.is_empty():
		return

	var available_bones := PackedStringArray()
	for b_idx in range(target_skel.get_bone_count()):
		available_bones.append(target_skel.get_bone_name(b_idx))

	for t in range(anim.get_track_count()):
		var orig_path := String(anim.track_get_path(t))
		var remapped := SkeletonTrackRemapCore.build_remapped_track_path(
			orig_path,
			skeleton_rel_path,
			available_bones
		)
		if remapped != orig_path:
			anim.track_set_path(t, NodePath(remapped))


## Genera e inyecta los 3 clips de ataque ("Attack_1", "Attack_2", "Attack_3") como recursos Animation
## nativos dentro del AnimationPlayer del modelo para que puedan seleccionarse, reproducirse y editarse
## directamente en el panel inferior "Animation" del Editor de Godot.
func _inject_native_combo_attack_animations() -> void:
	if _anim_player == null:
		return

	var lib: AnimationLibrary = null
	if _anim_player.has_animation_library(""):
		lib = _anim_player.get_animation_library("")
	else:
		lib = AnimationLibrary.new()
		_anim_player.add_animation_library("", lib)

	var anim_root_node: Node = _anim_player.get_node_or_null(_anim_player.root_node)
	if anim_root_node == null:
		anim_root_node = _model_instance if _model_instance != null else _character_root
	if anim_root_node == null:
		return

	var combo_defs: Array[Dictionary] = [
		{
			"clip": "Procedural_Attack_1",
			"state": CharacterVisualConfig.STATE_ATTACK_1,
			"profile": get_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_1)
		},
		{
			"clip": "Procedural_Attack_2",
			"state": CharacterVisualConfig.STATE_ATTACK_2,
			"profile": get_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_2)
		},
		{
			"clip": "Procedural_Attack_3",
			"state": CharacterVisualConfig.STATE_ATTACK_3,
			"profile": get_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_3)
		}
	]

	for def in combo_defs:
		var clip_name: String = str(def["clip"])
		var st_name: String = str(def["state"])
		var prof: AttackPoseProfile = def["profile"] as AttackPoseProfile
		if prof == null:
			continue
		var dur: float = maxf(0.10, _get_attack_duration_sec(st_name))
		var anim := _build_native_attack_animation_clip(anim_root_node, prof, dur)
		if lib.has_animation(clip_name):
			lib.remove_animation(clip_name)
		lib.add_animation(clip_name, anim)

	var reset_anim := _build_native_reset_animation_clip(anim_root_node)
	if lib.has_animation("RESET"):
		lib.remove_animation("RESET")
	lib.add_animation("RESET", reset_anim)

	if _editor_top_anim_player != null:
		_sync_editor_top_animation_player()


func _build_native_reset_animation_clip(anim_root_node: Node) -> Animation:
	var anim := Animation.new()
	anim.loop_mode = Animation.LOOP_NONE
	anim.length = 0.001

	if _character_root != null:
		var p_torso := anim_root_node.get_path_to(_character_root)
		if not p_torso.is_empty():
			var tr_root := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr_root, NodePath(str(p_torso)))
			anim.rotation_track_insert_key(tr_root, 0.0, Quaternion.IDENTITY)

	if _right_arm_node != null:
		var p_r := anim_root_node.get_path_to(_right_arm_node)
		if not p_r.is_empty():
			var tr_r := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr_r, NodePath(str(p_r)))
			anim.rotation_track_insert_key(tr_r, 0.0, Quaternion.IDENTITY)

	if _left_arm_node != null:
		var p_l := anim_root_node.get_path_to(_left_arm_node)
		if not p_l.is_empty():
			var tr_l := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr_l, NodePath(str(p_l)))
			anim.rotation_track_insert_key(tr_l, 0.0, Quaternion.IDENTITY)

	if _sword_pivot != null:
		var p_sw := anim_root_node.get_path_to(_sword_pivot)
		if not p_sw.is_empty():
			var tr_sw := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr_sw, NodePath(str(p_sw)))
			anim.rotation_track_insert_key(tr_sw, 0.0, Quaternion.IDENTITY)

	if _sword_ribbon_trail_mesh != null:
		var p_trail := anim_root_node.get_path_to(_sword_ribbon_trail_mesh)
		if not p_trail.is_empty():
			var tr_vis := anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(tr_vis, NodePath(str(p_trail) + ":visible"))
			anim.track_insert_key(tr_vis, 0.0, false)

	return anim


func set_editor_top_animation_player(top_ap: AnimationPlayer) -> void:
	_editor_top_anim_player = top_ap
	_sync_editor_top_animation_player()


func get_editor_top_animation_player() -> AnimationPlayer:
	return _editor_top_anim_player


func _sync_editor_top_animation_player() -> void:
	if _editor_top_anim_player == null or _anim_player == null:
		return
	var target_root: Node = _anim_player.get_node_or_null(_anim_player.root_node)
	if target_root == null and _anim_player.get_parent() != null:
		target_root = _anim_player.get_parent().get_node_or_null(_anim_player.root_node)
	if target_root == null:
		target_root = _model_instance if _model_instance != null else _character_root
	if target_root != null:
		if _editor_top_anim_player.is_inside_tree() and target_root.is_inside_tree():
			_editor_top_anim_player.root_node = _editor_top_anim_player.get_path_to(target_root)
		elif _model_instance != null:
			var rel_subpath: String = String(_model_instance.get_path_to(target_root))
			if rel_subpath == "." or rel_subpath == "":
				_editor_top_anim_player.root_node = NodePath("../VisualPivot/ClavatCharacterModel/" + String(_model_instance.name))
			else:
				_editor_top_anim_player.root_node = NodePath("../VisualPivot/ClavatCharacterModel/" + String(_model_instance.name) + "/" + rel_subpath)

	if _anim_player.has_animation_library(""):
		var src_lib := _anim_player.get_animation_library("")
		if _editor_top_anim_player.has_animation_library(""):
			_editor_top_anim_player.remove_animation_library("")
		_editor_top_anim_player.add_animation_library("", src_lib)


## Sincroniza de forma universal y descentralizada la reproducción del panel inferior "Animation"
## del Editor de Godot con las poses de combate, la estela de punta de espada y la locomoción original
## en cualquier escena o mapa donde esté instanciado PlayerCharacter.
func sync_editor_animation_player_dock_preview(show_trail: bool = true) -> void:
	var active_ap: AnimationPlayer = null
	if _editor_top_anim_player != null and _editor_top_anim_player.current_animation != "":
		active_ap = _editor_top_anim_player
	elif _anim_player != null and _anim_player.current_animation != "":
		active_ap = _anim_player
	if active_ap == null:
		return

	var cur_anim: String = active_ap.current_animation
	if cur_anim == "Procedural_Attack_1" or cur_anim == "Procedural_Attack_2" or cur_anim == "Procedural_Attack_3":
		var anim_len: float = maxf(0.01, active_ap.current_animation_length)
		var norm_t: float = clampf(active_ap.current_animation_position / anim_len, 0.0, 1.0)
		var st_name: String = CharacterVisualConfig.STATE_ATTACK_1
		if cur_anim == "Procedural_Attack_2":
			st_name = CharacterVisualConfig.STATE_ATTACK_2
		elif cur_anim == "Procedural_Attack_3":
			st_name = CharacterVisualConfig.STATE_ATTACK_3
		preview_attack_at_normalized_time(st_name, norm_t, show_trail)
		return

	# Para el resto de animaciones listadas (Durazno_Walking, Walk, Durazno_Idle, Idle, Durazno_Jump, Jump, etc.):
	# 1. Limpiar cualquier rotación residual de combate / estela sin forzar cambio de clip a Idle.
	if _character_root != null:
		_character_root.rotation = Vector3.ZERO
	if _sword_pivot != null:
		_sword_pivot.rotation = Vector3.ZERO
	if _right_arm_node != null:
		_right_arm_node.rotation = Vector3.ZERO
	if _left_arm_node != null:
		_left_arm_node.rotation = Vector3.ZERO
	_reset_mixamo_arm_bone_overrides()
	if _slash_arc_mesh != null:
		_slash_arc_mesh.visible = false
	if _sword_ribbon_trail_mesh != null:
		_sword_ribbon_trail_mesh.visible = false
	if _spin_disc_mesh != null:
		_spin_disc_mesh.visible = false
	if _ground_impact_mesh != null:
		_ground_impact_mesh.visible = false
	if _trail_buffer != null:
		_trail_buffer.clear()

	# 2. Sincronizar el AnimationPlayer interno del modelo en el instante exacto del clip seleccionado
	#    y hacer que la espada siga la mano real (mixamorig_RightHand) de la animación original.
	var seek_t: float = active_ap.current_animation_position
	if _anim_player != null and _anim_player.has_animation(cur_anim):
		if _anim_player.current_animation != cur_anim:
			_anim_player.play(cur_anim, 0.0)
		_anim_player.seek(seek_t, true)
	_sync_mixamo_hand_socket_to_skeleton(false)

	var lower_anim: String = cur_anim.to_lower()
	var is_walk_clip: bool = lower_anim.contains("walk") or lower_anim.contains("run")
	if _model_instance != null:
		if is_walk_clip:
			var anim_len_w: float = maxf(0.01, active_ap.current_animation_length)
			var norm_pos: float = seek_t / anim_len_w
			_model_instance.position.y = absf(sin(norm_pos * TAU * 2.0)) * 0.025
		else:
			_model_instance.position.y = 0.0


func _build_native_attack_animation_clip(
	anim_root_node: Node,
	profile: AttackPoseProfile,
	duration_sec: float
) -> Animation:
	var anim := Animation.new()
	anim.loop_mode = Animation.LOOP_NONE
	anim.length = duration_sec
	anim.step = 1.0 / 60.0

	var tr_torso: int = -1
	var tr_r_arm: int = -1
	var tr_r_arm_pos: int = -1
	var tr_r_socket_pos: int = -1
	var tr_l_arm: int = -1
	var tr_sword: int = -1
	var tr_skel_r_arm: int = -1
	var tr_skel_l_arm: int = -1

	if _character_root != null:
		var p_torso := anim_root_node.get_path_to(_character_root)
		if not p_torso.is_empty():
			tr_torso = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr_torso, NodePath(str(p_torso)))

	if _right_arm_node != null:
		var p_r := anim_root_node.get_path_to(_right_arm_node)
		if not p_r.is_empty():
			tr_r_arm = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr_r_arm, NodePath(str(p_r)))
			if _rig_family == WeaponGripProfile.RIG_MIXAMO:
				tr_r_arm_pos = anim.add_track(Animation.TYPE_POSITION_3D)
				anim.track_set_path(tr_r_arm_pos, NodePath(str(p_r)))
				anim.position_track_insert_key(tr_r_arm_pos, 0.0, Vector3(-0.18, 0.56, 0.04))

	if _right_hand_socket != null and _rig_family == WeaponGripProfile.RIG_MIXAMO and _weapon_grip_profile != null:
		var p_rs := anim_root_node.get_path_to(_right_hand_socket)
		if not p_rs.is_empty():
			tr_r_socket_pos = anim.add_track(Animation.TYPE_POSITION_3D)
			anim.track_set_path(tr_r_socket_pos, NodePath(str(p_rs)))
			anim.position_track_insert_key(tr_r_socket_pos, 0.0, _weapon_grip_profile.socket_local_position)

	if _left_arm_node != null:
		var p_l := anim_root_node.get_path_to(_left_arm_node)
		if not p_l.is_empty():
			tr_l_arm = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr_l_arm, NodePath(str(p_l)))

	if _sword_pivot != null:
		var p_sw := anim_root_node.get_path_to(_sword_pivot)
		if not p_sw.is_empty():
			tr_sword = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr_sword, NodePath(str(p_sw)))

	if _mixamo_skeleton != null:
		var p_sk := anim_root_node.get_path_to(_mixamo_skeleton)
		if not p_sk.is_empty():
			if _mixamo_right_arm_bone_idx != -1:
				var r_bone_name: String = _mixamo_skeleton.get_bone_name(_mixamo_right_arm_bone_idx)
				tr_skel_r_arm = anim.add_track(Animation.TYPE_ROTATION_3D)
				anim.track_set_path(tr_skel_r_arm, NodePath(str(p_sk) + ":" + r_bone_name))
			if _mixamo_left_arm_bone_idx != -1:
				var l_bone_name: String = _mixamo_skeleton.get_bone_name(_mixamo_left_arm_bone_idx)
				tr_skel_l_arm = anim.add_track(Animation.TYPE_ROTATION_3D)
				anim.track_set_path(tr_skel_l_arm, NodePath(str(p_sk) + ":" + l_bone_name))

	var sample_steps: int = 12
	for i in range(sample_steps + 1):
		var norm_t: float = float(i) / float(sample_steps)
		var key_time: float = norm_t * duration_sec
		var pose: Dictionary = profile.evaluate_pose_radians(norm_t)
		var torso_rad: Vector3 = pose["torso_rad"] as Vector3
		var r_arm_rad: Vector3 = pose["right_arm_rad"] as Vector3
		var l_arm_rad: Vector3 = pose["left_arm_rad"] as Vector3
		var sword_rad: Vector3 = pose["sword_rad"] as Vector3

		if tr_torso != -1:
			anim.rotation_track_insert_key(tr_torso, key_time, Quaternion.from_euler(torso_rad))
		if tr_r_arm != -1:
			anim.rotation_track_insert_key(tr_r_arm, key_time, Quaternion.from_euler(r_arm_rad))
		if tr_l_arm != -1:
			anim.rotation_track_insert_key(tr_l_arm, key_time, Quaternion.from_euler(l_arm_rad))
		if tr_sword != -1:
			anim.rotation_track_insert_key(tr_sword, key_time, Quaternion.from_euler(sword_rad))
		if tr_skel_r_arm != -1:
			var q_r: Quaternion = _mixamo_r_arm_idle_quat * Quaternion.from_euler(r_arm_rad)
			anim.rotation_track_insert_key(tr_skel_r_arm, key_time, q_r)
		if tr_skel_l_arm != -1:
			var q_l: Quaternion = _mixamo_l_arm_idle_quat * Quaternion.from_euler(l_arm_rad)
			anim.rotation_track_insert_key(tr_skel_l_arm, key_time, q_l)

	if _sword_ribbon_trail_mesh != null:
		var p_trail := anim_root_node.get_path_to(_sword_ribbon_trail_mesh)
		if not p_trail.is_empty():
			var tr_vis := anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(tr_vis, NodePath(str(p_trail) + ":visible"))
			anim.track_set_interpolation_type(tr_vis, Animation.INTERPOLATION_NEAREST)
			anim.track_insert_key(tr_vis, 0.0, false)
			anim.track_insert_key(tr_vis, profile.trail_start_t * duration_sec, true)
			anim.track_insert_key(tr_vis, profile.trail_end_t * duration_sec, false)

	return anim


func _trim_animation(
	orig_anim: Animation,
	start_t: float,
	end_t: float,
	loop_mode: Animation.LoopMode,
	lock_hips_in_place: bool = true,
	lock_hips_y: bool = true
) -> Animation:
	var trimmed := Animation.new()
	trimmed.loop_mode = loop_mode
	trimmed.length = maxf(0.05, end_t - start_t)
	for t in range(orig_anim.get_track_count()):
		var track_path := orig_anim.track_get_path(t)
		var track_type := orig_anim.track_get_type(t)
		var new_t := trimmed.add_track(track_type)
		trimmed.track_set_path(new_t, track_path)
		trimmed.track_set_interpolation_type(new_t, orig_anim.track_get_interpolation_type(t))

		var is_hips_pos: bool = (
			lock_hips_in_place
			and track_type == Animation.TYPE_POSITION_3D
			and String(track_path).to_lower().contains("hips")
		)
		var has_base_pos: bool = false
		var base_pos := Vector3.ZERO

		for k in range(orig_anim.track_get_key_count(t)):
			var kt := orig_anim.track_get_key_time(t, k)
			if kt >= start_t and kt <= end_t:
				var val: Variant = orig_anim.track_get_key_value(t, k)
				if is_hips_pos and val is Vector3:
					var v3 := val as Vector3
					if not has_base_pos:
						base_pos = v3
						has_base_pos = true
					val = Vector3(base_pos.x, base_pos.y if lock_hips_y else v3.y, base_pos.z)
				trimmed.track_insert_key(new_t, kt - start_t, val)
	return trimmed


func _ground_animation_hips_to_idle_feet(
	clip: Animation,
	idle_anim: Animation,
	sample_min_across_clip: bool
) -> void:
	if clip == null or idle_anim == null or _model_instance == null:
		return
	var skel := _find_skeleton_recursive(_model_instance)
	if skel == null:
		return
	var skel_to_pivot := _compute_transform_to_pivot(skel)
	var skel_scale_y: float = skel_to_pivot.basis.y.length()
	if skel_scale_y <= 0.0001:
		return

	var idle_foot_y: float = _compute_animation_min_foot_y(skel, idle_anim, 0.0, skel_to_pivot)
	if idle_foot_y > 9000.0:
		return

	var ref_foot_y: float = 9999.0
	if sample_min_across_clip:
		var samples: int = 8
		for i in range(samples + 1):
			var t: float = (clip.length * float(i)) / float(samples)
			ref_foot_y = minf(ref_foot_y, _compute_animation_min_foot_y(skel, clip, t, skel_to_pivot))
	else:
		ref_foot_y = minf(
			_compute_animation_min_foot_y(skel, clip, 0.0, skel_to_pivot),
			_compute_animation_min_foot_y(skel, clip, clip.length, skel_to_pivot)
		)

	if ref_foot_y > 9000.0:
		return

	var delta_skel: Vector3 = skel_to_pivot.basis.inverse() * Vector3(0.0, idle_foot_y - ref_foot_y, 0.0)
	for t in range(clip.get_track_count()):
		if clip.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		if not String(clip.track_get_path(t)).to_lower().contains("hips"):
			continue
		for k in range(clip.track_get_key_count(t)):
			var v := clip.track_get_key_value(t, k) as Vector3
			clip.track_set_key_value(t, k, v + delta_skel)


func _find_skeleton_recursive(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton_recursive(child)
		if found != null:
			return found
	return null


func _compute_transform_to_pivot(node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != _visual_pivot:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


func _compute_animation_min_foot_y(
	skel: Skeleton3D,
	anim: Animation,
	time_sec: float,
	skel_to_pivot: Transform3D
) -> float:
	if skel == null or anim == null:
		return 9999.0
	var foot_bones: Array[int] = []
	for b in range(skel.get_bone_count()):
		var b_name: String = skel.get_bone_name(b).to_lower()
		if b_name.ends_with("foot") or b_name.ends_with("toebase"):
			foot_bones.append(b)
	if foot_bones.is_empty():
		return 9999.0

	var pos_tracks: Dictionary = {}
	var rot_tracks: Dictionary = {}
	var scale_tracks: Dictionary = {}
	for t in range(anim.get_track_count()):
		var path_str: String = String(anim.track_get_path(t))
		var colon_idx: int = path_str.find(":")
		if colon_idx < 0:
			continue
		var bone_name: String = path_str.substr(colon_idx + 1)
		var bone_idx: int = skel.find_bone(bone_name)
		if bone_idx < 0:
			continue
		if anim.track_get_key_count(t) <= 0:
			continue
		match anim.track_get_type(t):
			Animation.TYPE_POSITION_3D:
				pos_tracks[bone_idx] = t
			Animation.TYPE_ROTATION_3D:
				rot_tracks[bone_idx] = t
			Animation.TYPE_SCALE_3D:
				scale_tracks[bone_idx] = t

	var min_y: float = 9999.0
	for foot_idx in foot_bones:
		var chain: Array[int] = []
		var cur: int = foot_idx
		while cur >= 0:
			chain.append(cur)
			cur = skel.get_bone_parent(cur)
		var global_bone_xf := Transform3D.IDENTITY
		for i in range(chain.size() - 1, -1, -1):
			var b: int = chain[i]
			var rest: Transform3D = skel.get_bone_rest(b)
			var pos: Vector3 = anim.position_track_interpolate(pos_tracks[b], time_sec) if pos_tracks.has(b) else rest.origin
			var rot: Quaternion = anim.rotation_track_interpolate(rot_tracks[b], time_sec) if rot_tracks.has(b) else rest.basis.get_rotation_quaternion()
			var scl: Vector3 = anim.scale_track_interpolate(scale_tracks[b], time_sec) if scale_tracks.has(b) else rest.basis.get_scale()
			var local_xf := Transform3D(Basis(rot).scaled(scl), pos)
			global_bone_xf = global_bone_xf * local_xf
		var pivot_pos: Vector3 = (skel_to_pivot * global_bone_xf).origin
		min_y = minf(min_y, pivot_pos.y)
	return min_y



func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


func _apply_retro_shader_to_hierarchy(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_inst := node as MeshInstance3D
		if mesh_inst.mesh != null and _retro_shader != null:
			var surface_count := mesh_inst.mesh.get_surface_count()
			for idx in range(surface_count):
				var orig_mat := mesh_inst.get_active_material(idx)
				var is_durazno_model: bool = (_config != null and _config.model_resource_path.to_lower().contains("durazno"))
				var use_painterly: bool = is_durazno_model and enable_painterly_shader and _painterly_shader != null
				var shader_mat := ShaderMaterial.new()
				if use_painterly:
					shader_mat.shader = _painterly_shader
				else:
					shader_mat.shader = _retro_shader
					shader_mat.set_shader_parameter("color_steps", 32.0)

				var assigned_tex: Texture2D = null
				var assigned_color := Color.WHITE
				if orig_mat is BaseMaterial3D:
					var base_mat := orig_mat as BaseMaterial3D
					assigned_tex = base_mat.albedo_texture
					assigned_color = base_mat.albedo_color
				elif orig_mat is ShaderMaterial:
					var prev_shader := orig_mat as ShaderMaterial
					assigned_tex = prev_shader.get_shader_parameter("albedo_texture") as Texture2D
					var prev_col: Variant = prev_shader.get_shader_parameter("albedo_color")
					if prev_col is Color:
						assigned_color = prev_col
				if orig_mat != null and not orig_mat.resource_name.is_empty():
					shader_mat.resource_name = orig_mat.resource_name

				var is_kaykit_model: bool = (_config != null and _config.model_resource_path.contains("kaykit"))
				var is_mixamo_model: bool = (_config != null and (_config.model_resource_path.to_lower().contains("annia") or _config.model_resource_path.to_lower().contains("mixamo")))
				var m_name: String = (orig_mat.resource_name if orig_mat != null else "").to_lower()
				var node_name: String = node.name.to_lower()
				if assigned_tex == null and is_durazno_model:
					if m_name.contains("dress") or node_name.contains("dress"):
						if ResourceLoader.exists("res://assets/models/characters/durazno/tex_doll_dress.png"):
							assigned_tex = load("res://assets/models/characters/durazno/tex_doll_dress.png") as Texture2D
					else:
						if ResourceLoader.exists("res://assets/models/characters/durazno/tex_doll_character_atlas.png"):
							assigned_tex = load("res://assets/models/characters/durazno/tex_doll_character_atlas.png") as Texture2D
				elif assigned_tex == null and is_kaykit_model and ResourceLoader.exists(_config.knight_texture_path):
					assigned_tex = load(_config.knight_texture_path) as Texture2D
				elif assigned_tex == null and not is_mixamo_model and not is_durazno_model and ResourceLoader.exists(_config.colormap_texture_path):
					assigned_tex = load(_config.colormap_texture_path) as Texture2D

				shader_mat.set_shader_parameter("albedo_color", assigned_color)
				if assigned_tex != null:
					shader_mat.set_shader_parameter("albedo_texture", assigned_tex)
					shader_mat.set_shader_parameter("use_albedo_texture", true)
				if use_painterly:
					var is_body_surface: bool = m_name.contains("body") or node_name.contains("body")
					if _painterly_brush_normal != null:
						shader_mat.set_shader_parameter("brush_normal_map", _painterly_brush_normal)
						shader_mat.set_shader_parameter("use_brush_normal", true)
					else:
						shader_mat.set_shader_parameter("use_brush_normal", false)
					_apply_painterly_uniforms_to_single_material(shader_mat, is_body_surface)
					_painterly_materials.append({"mat": shader_mat, "is_body": is_body_surface})
				if _silhouette_material != null:
					shader_mat.next_pass = _silhouette_material
				mesh_inst.set_surface_override_material(idx, shader_mat)

	for child in node.get_children():
		_apply_retro_shader_to_hierarchy(child)


func _attach_equipment_sockets(target_root: Node3D) -> void:
	## 1. Soporte prioritario para el rig oficial de KayKit Adventurers (handslot_r / handslot_l)
	var handslot_r := target_root.find_child("handslot_r", true, false) as Node3D
	var handslot_l := target_root.find_child("handslot_l", true, false) as Node3D

	if handslot_r != null and handslot_l != null:
		_rig_family = WeaponGripProfile.RIG_KAYKIT
		_weapon_grip_profile = WeaponGripProfile.for_rig(_rig_family)
		_right_hand_socket = handslot_r
		_right_hand_socket.name = "RightHandSocket"
		_left_hand_socket = handslot_l
		_left_hand_socket.name = "LeftHandSocket"

		## Ocultar el arma y escudo por defecto de KayKit para equipar Executioner
		for child in handslot_r.get_children():
			if child is Node3D:
				(child as Node3D).visible = false
		for child in handslot_l.get_children():
			if child is Node3D:
				(child as Node3D).visible = false

		var arm_r := target_root.find_child("arm_r", true, false) as Node3D
		if arm_r == null:
			arm_r = target_root.find_child("Arm_R", true, false) as Node3D
		_right_arm_node = arm_r
		var arm_l := target_root.find_child("arm_l", true, false) as Node3D
		if arm_l == null:
			arm_l = target_root.find_child("Arm_L", true, false) as Node3D
		_left_arm_node = arm_l

		_build_sword_and_shield_meshes()
		return

	## 2. Soporte para rig de Mixamo / FBX (Skeleton3D con mixamorig_RightHand / mixamorig_LeftHand)
	_right_hand_bone_attachment = null
	_left_hand_bone_attachment = null
	var skeleton := target_root.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton != null:
		# Purgar cualquier BoneAttachment3D o espada vieja residual que pudiera existir dentro del Skeleton3D
		for skel_child in skeleton.get_children():
			if skel_child is BoneAttachment3D or String(skel_child.name).contains("HandSocket") or String(skel_child.name).contains("Sword"):
				skeleton.remove_child(skel_child)
				if skel_child.is_inside_tree() or skeleton.is_inside_tree():
					skel_child.queue_free()
				else:
					skel_child.free()
		# Ocultar cualquier malla de arma embebida en el FBX para evitar espadas duplicadas
		for desc in target_root.find_children("*", "MeshInstance3D", true, false):
			var d_lower := String(desc.name).to_lower()
			if d_lower.contains("sword") or d_lower.contains("weapon") or d_lower.contains("1c.wep"):
				(desc as MeshInstance3D).visible = false

		var r_idx := skeleton.find_bone("mixamorig_RightHand")
		var l_idx := skeleton.find_bone("mixamorig_LeftHand")
		if r_idx != -1 and l_idx != -1:
			_rig_family = WeaponGripProfile.RIG_MIXAMO
			_weapon_grip_profile = WeaponGripProfile.for_rig(_rig_family)
			_mixamo_skeleton = skeleton
			_mixamo_right_hand_bone_idx = r_idx
			_mixamo_left_hand_bone_idx = l_idx
			_mixamo_right_arm_bone_idx = skeleton.find_bone("mixamorig_RightArm")
			if _mixamo_right_arm_bone_idx == -1:
				_mixamo_right_arm_bone_idx = skeleton.find_bone("RightArm")
			_mixamo_left_arm_bone_idx = skeleton.find_bone("mixamorig_LeftArm")
			if _mixamo_left_arm_bone_idx == -1:
				_mixamo_left_arm_bone_idx = skeleton.find_bone("LeftArm")
			_mixamo_spine_bone_idx = skeleton.find_bone("mixamorig_Spine")
			if _mixamo_spine_bone_idx == -1:
				_mixamo_spine_bone_idx = skeleton.find_bone("Spine")
			_mixamo_spine1_bone_idx = skeleton.find_bone("mixamorig_Spine1")
			if _mixamo_spine1_bone_idx == -1:
				_mixamo_spine1_bone_idx = skeleton.find_bone("Spine1")
			_mixamo_right_forearm_bone_idx = skeleton.find_bone("mixamorig_RightForeArm")
			if _mixamo_right_forearm_bone_idx == -1:
				_mixamo_right_forearm_bone_idx = skeleton.find_bone("RightForeArm")
			_mixamo_left_forearm_bone_idx = skeleton.find_bone("mixamorig_LeftForeArm")
			if _mixamo_left_forearm_bone_idx == -1:
				_mixamo_left_forearm_bone_idx = skeleton.find_bone("LeftForeArm")

			# CRÍTICO: Forzar evaluación inmediata del primer frame (t=0.0) de Durazno_Idle para que
			# _mixamo_r_arm_idle_quat capture la rotación de reposo real y jamás capture un clip corrupto.
			if _anim_player != null:
				var idle_clip_name := _resolve_clip_name(CharacterVisualConfig.STATE_IDLE)
				if idle_clip_name != "" and _anim_player.has_animation(idle_clip_name):
					_anim_player.play(idle_clip_name, 0.0)
					_anim_player.seek(0.0, true)

			if _mixamo_right_arm_bone_idx != -1:
				_mixamo_r_arm_idle_quat = skeleton.get_bone_pose_rotation(_mixamo_right_arm_bone_idx)
			if _mixamo_left_arm_bone_idx != -1:
				_mixamo_l_arm_idle_quat = skeleton.get_bone_pose_rotation(_mixamo_left_arm_bone_idx)
			if _mixamo_spine_bone_idx != -1:
				_mixamo_spine_idle_quat = skeleton.get_bone_pose_rotation(_mixamo_spine_bone_idx)
			if _mixamo_spine1_bone_idx != -1:
				_mixamo_spine1_idle_quat = skeleton.get_bone_pose_rotation(_mixamo_spine1_bone_idx)
			if _mixamo_right_forearm_bone_idx != -1:
				_mixamo_r_forearm_idle_quat = skeleton.get_bone_pose_rotation(_mixamo_right_forearm_bone_idx)
			if _mixamo_left_forearm_bone_idx != -1:
				_mixamo_l_forearm_idle_quat = skeleton.get_bone_pose_rotation(_mixamo_left_forearm_bone_idx)
			_mixamo_has_idle_quats = true
			_mixamo_arm_override_active = false

			var mixamo_r_arm := Node3D.new()
			mixamo_r_arm.name = "MixamoRightArmDriver"
			mixamo_r_arm.position = Vector3(-0.18, 0.56, 0.04)
			_character_root.add_child(mixamo_r_arm)
			_right_arm_node = mixamo_r_arm

			var mixamo_l_arm := Node3D.new()
			mixamo_l_arm.name = "MixamoLeftArmDriver"
			mixamo_l_arm.position = Vector3(0.18, 0.56, 0.04)
			_character_root.add_child(mixamo_l_arm)
			_left_arm_node = mixamo_l_arm

			var use_native_bone_sockets: bool = _has_native_attack_anim(CharacterVisualConfig.STATE_ATTACK_1)
			if use_native_bone_sockets:
				_right_hand_bone_attachment = BoneAttachment3D.new()
				_right_hand_bone_attachment.name = "RightHandBoneAttachment"
				_right_hand_bone_attachment.bone_name = &"mixamorig_RightHand"
				skeleton.add_child(_right_hand_bone_attachment)

				_left_hand_bone_attachment = BoneAttachment3D.new()
				_left_hand_bone_attachment.name = "LeftHandBoneAttachment"
				_left_hand_bone_attachment.bone_name = &"mixamorig_LeftHand"
				skeleton.add_child(_left_hand_bone_attachment)

				_right_hand_socket = Node3D.new()
				_right_hand_socket.name = "RightHandSocket"
				_right_hand_socket.position = Vector3.ZERO
				_right_hand_socket.rotation_degrees = Vector3.ZERO
				_right_hand_bone_attachment.add_child(_right_hand_socket)

				_left_hand_socket = Node3D.new()
				_left_hand_socket.name = "LeftHandSocket"
				_left_hand_socket.position = Vector3.ZERO
				_left_hand_socket.rotation_degrees = Vector3.ZERO
				_left_hand_bone_attachment.add_child(_left_hand_socket)
			else:
				_right_hand_socket = Node3D.new()
				_right_hand_socket.name = "RightHandSocket"
				_right_hand_socket.position = _weapon_grip_profile.socket_local_position
				_right_hand_socket.rotation_degrees = _weapon_grip_profile.socket_local_rotation_deg
				mixamo_r_arm.add_child(_right_hand_socket)

				_left_hand_socket = Node3D.new()
				_left_hand_socket.name = "LeftHandSocket"
				_left_hand_socket.position = Vector3(0.22, -0.02, 0.08)
				_left_hand_socket.rotation_degrees = Vector3(0.0, 0.0, 45.0)
				mixamo_l_arm.add_child(_left_hand_socket)

			_build_sword_and_shield_meshes()
			if not use_native_bone_sockets:
				_sync_mixamo_hand_socket_to_skeleton(false)
			return

	## 3. Soporte para el rig de Kenney (arm-right / arm-left)
	_rig_family = WeaponGripProfile.RIG_KENNEY
	_weapon_grip_profile = WeaponGripProfile.for_rig(_rig_family)
	var r_arm := target_root.find_child("arm-right", true, false) as Node3D
	var l_arm := target_root.find_child("arm-left", true, false) as Node3D
	_right_arm_node = r_arm
	_left_arm_node = l_arm

	_right_hand_socket = Node3D.new()
	_right_hand_socket.name = "RightHandSocket"
	if r_arm != null:
		_right_hand_socket.position = _weapon_grip_profile.socket_local_position
		_right_hand_socket.rotation_degrees = _weapon_grip_profile.socket_local_rotation_deg
		r_arm.add_child(_right_hand_socket)
	else:
		_right_hand_socket.position = Vector3(-0.38, 0.45, 0.12)
		target_root.add_child(_right_hand_socket)

	_left_hand_socket = Node3D.new()
	_left_hand_socket.name = "LeftHandSocket"
	if l_arm != null:
		_left_hand_socket.position = Vector3(0.26, -0.02, 0.06)
		_left_hand_socket.rotation_degrees = Vector3(0.0, 0.0, 45.0)
		l_arm.add_child(_left_hand_socket)
	else:
		_left_hand_socket.position = Vector3(0.38, 0.45, 0.12)
		target_root.add_child(_left_hand_socket)

	_build_sword_and_shield_meshes()


func _build_fallback_mesh() -> void:
	_rig_family = WeaponGripProfile.RIG_FALLBACK
	_weapon_grip_profile = WeaponGripProfile.for_rig(_rig_family)
	_torso_node = Node3D.new()
	_torso_node.name = "TorsoPivot"
	_torso_node.position = Vector3(0.0, 0.72, 0.0)
	_character_root.add_child(_torso_node)

	_right_arm_pivot = Node3D.new()
	_right_arm_pivot.name = "RightArmPivot"
	_torso_node.add_child(_right_arm_pivot)
	_right_arm_node = _right_arm_pivot

	_right_hand_socket = Node3D.new()
	_right_hand_socket.name = "RightHandSocket"
	_right_arm_pivot.add_child(_right_hand_socket)

	_left_arm_pivot = Node3D.new()
	_left_arm_pivot.name = "LeftArmPivot"
	_torso_node.add_child(_left_arm_pivot)
	_left_arm_node = _left_arm_pivot

	_left_hand_socket = Node3D.new()
	_left_hand_socket.name = "LeftHandSocket"
	_left_arm_pivot.add_child(_left_hand_socket)

	_right_leg_pivot = Node3D.new()
	_right_leg_pivot.name = "RightLegPivot"
	_character_root.add_child(_right_leg_pivot)

	_left_leg_pivot = Node3D.new()
	_left_leg_pivot.name = "LeftLegPivot"
	_character_root.add_child(_left_leg_pivot)

	_build_sword_and_shield_meshes()


func _get_target_hand_socket() -> Node3D:
	if _weapon_visual_profile != null and _weapon_visual_profile.attach_bone_name == String(WeaponVisualProfile.BONE_LEFT_HAND) and _left_hand_socket != null:
		return _left_hand_socket
	return _right_hand_socket


func _get_offhand_socket() -> Node3D:
	if _weapon_visual_profile != null and _weapon_visual_profile.offhand_attach_bone_name == String(WeaponVisualProfile.BONE_RIGHT_HAND) and _right_hand_socket != null:
		return _right_hand_socket
	return _left_hand_socket


func _clear_pivot_children(pivot: Node3D) -> void:
	if pivot == null or not is_instance_valid(pivot):
		return
	for child in pivot.get_children():
		pivot.remove_child(child)
		child.free()


func _rebuild_weapon_in_socket() -> void:
	if _sword_pivot == null or not is_instance_valid(_sword_pivot):
		return
	var target_socket := _get_target_hand_socket()
	if target_socket != null and _sword_pivot.get_parent() != target_socket:
		if _sword_pivot.get_parent() != null:
			_sword_pivot.get_parent().remove_child(_sword_pivot)
		target_socket.add_child(_sword_pivot)
	_sword_pivot.rotation = Vector3.ZERO
	_clear_pivot_children(_sword_pivot)
	_active_weapon_node = null

	_clear_pivot_children(_offhand_pivot)
	if _offhand_pivot != null and is_instance_valid(_offhand_pivot):
		if _offhand_pivot.get_parent() != null:
			_offhand_pivot.get_parent().remove_child(_offhand_pivot)
		_offhand_pivot.free()
	_offhand_pivot = null
	_active_offhand_weapon_node = null

	_spawn_weapon_from_profile()
	_refresh_weapon_visibility()


func _spawn_weapon_from_profile() -> void:
	if _sword_pivot == null:
		return
	if _weapon_visual_profile == null:
		var model_path: String = _config.model_resource_path if _config != null else ""
		_weapon_visual_profile = WeaponVisualProfile.create_default_for_model(model_path)

	var packed_weapon: PackedScene = _weapon_visual_profile.weapon_scene
	if packed_weapon == null and ResourceLoader.exists(WeaponVisualProfile.DEFAULT_SWORD_SCENE_PATH):
		packed_weapon = load(WeaponVisualProfile.DEFAULT_SWORD_SCENE_PATH) as PackedScene

	if packed_weapon != null:
		var weapon_inst := packed_weapon.instantiate() as Node3D
		if weapon_inst != null:
			weapon_inst.name = "ExecutionerPSXWeapon" if _weapon_visual_profile.weapon_id == "executioner_sword" else _weapon_visual_profile.weapon_id
			if _right_hand_bone_attachment != null or _weapon_grip_profile == null:
				weapon_inst.scale = _weapon_visual_profile.grip_local_scale
				weapon_inst.position = _weapon_visual_profile.grip_local_position
				weapon_inst.rotation_degrees = _weapon_visual_profile.grip_local_rotation_deg
			else:
				weapon_inst.scale = _weapon_grip_profile.weapon_local_scale
				weapon_inst.position = _weapon_grip_profile.weapon_local_position
				weapon_inst.rotation_degrees = _weapon_grip_profile.weapon_local_rotation_deg
			_apply_pixel_filter_to_materials(weapon_inst)
			_sword_pivot.add_child(weapon_inst)
			_active_weapon_node = weapon_inst
			_sword_blade_mesh = null
			_spawn_offhand_weapon_from_profile(packed_weapon)
			return

	_build_fallback_procedural_sword()


func _spawn_offhand_weapon_from_profile(main_packed_weapon: PackedScene) -> void:
	if _weapon_visual_profile == null or not _weapon_visual_profile.dual_wield:
		return
	var offhand_socket := _get_offhand_socket()
	if offhand_socket == null:
		return
	var offhand_scene: PackedScene = _weapon_visual_profile.offhand_weapon_scene
	if offhand_scene == null:
		offhand_scene = main_packed_weapon
	if offhand_scene == null:
		return
	var offhand_inst := offhand_scene.instantiate() as Node3D
	if offhand_inst == null:
		return
	_offhand_pivot = Node3D.new()
	_offhand_pivot.name = "ClavatOffhandPivot"
	offhand_socket.add_child(_offhand_pivot)
	offhand_inst.name = "%s_Offhand" % _weapon_visual_profile.weapon_id
	offhand_inst.position = _weapon_visual_profile.offhand_grip_local_position
	offhand_inst.rotation_degrees = _weapon_visual_profile.offhand_grip_local_rotation_deg
	offhand_inst.scale = _weapon_visual_profile.offhand_grip_local_scale
	_apply_pixel_filter_to_materials(offhand_inst)
	_offhand_pivot.add_child(offhand_inst)
	_active_offhand_weapon_node = offhand_inst


func _build_sword_and_shield_meshes() -> void:
	var target_socket := _get_target_hand_socket()
	if target_socket != null:
		_sword_pivot = Node3D.new()
		_sword_pivot.name = "ClavatSwordPivot"
		target_socket.add_child(_sword_pivot)
		_spawn_weapon_from_profile()

	## Escudo retirado a petición de diseño para estilo libre de espadachín
	_shield_mesh = null

	_build_helm_crest_mesh()
	_build_slash_effect_arc()
	_build_sword_trail_meshes()
	_build_sparks_particles()
	_build_grass_particles()
	_build_ground_impact_mesh()
	_build_wind_gust_components()
	_build_charge_hand_vfx()


func _build_fallback_procedural_sword() -> void:
	var hilt_inst := MeshInstance3D.new()
	hilt_inst.name = "SwordHiltMesh"
	var hilt_box := BoxMesh.new()
	hilt_box.size = Vector3(0.045, 0.14, 0.045)
	hilt_inst.mesh = hilt_box
	hilt_inst.position = Vector3(-0.04, 0.0, 0.04)
	hilt_inst.rotation_degrees = Vector3(65.0, 0.0, 0.0)
	var hilt_mat := StandardMaterial3D.new()
	hilt_mat.albedo_color = Color(0.45, 0.26, 0.14)
	if _silhouette_material != null:
		hilt_mat.next_pass = _silhouette_material
	hilt_inst.material_override = hilt_mat
	_sword_pivot.add_child(hilt_inst)

	var guard_inst := MeshInstance3D.new()
	guard_inst.name = "SwordGuardMesh"
	var guard_box := BoxMesh.new()
	guard_box.size = Vector3(0.16, 0.035, 0.06)
	guard_inst.mesh = guard_box
	guard_inst.position = Vector3(-0.04, 0.03, 0.11)
	guard_inst.rotation_degrees = Vector3(65.0, 0.0, 0.0)
	_sword_guard_mat = StandardMaterial3D.new()
	_sword_guard_mat.albedo_color = Color(0.85, 0.72, 0.24)
	if _silhouette_material != null:
		_sword_guard_mat.next_pass = _silhouette_material
	guard_inst.material_override = _sword_guard_mat
	_sword_pivot.add_child(guard_inst)

	_sword_blade_mesh = MeshInstance3D.new()
	_sword_blade_mesh.name = "SwordBladeMesh"
	var blade_box := BoxMesh.new()
	blade_box.size = Vector3(0.04, 0.52, 0.09)
	_sword_blade_mesh.mesh = blade_box
	_sword_blade_mesh.position = Vector3(-0.04, 0.15, 0.35)
	_sword_blade_mesh.rotation_degrees = Vector3(65.0, 0.0, 0.0)
	_sword_blade_mat = StandardMaterial3D.new()
	_sword_blade_mat.albedo_color = Color(0.84, 0.68, 0.45)
	if _silhouette_material != null:
		_sword_blade_mat.next_pass = _silhouette_material
	_sword_blade_mesh.material_override = _sword_blade_mat
	_sword_pivot.add_child(_sword_blade_mesh)


func _build_charge_hand_vfx() -> void:
	var host_socket: Node3D = _right_hand_socket if _right_hand_socket != null else _character_root
	if host_socket == null:
		return

	if _charge_vfx_root == null:
		_charge_vfx_root = Node3D.new()
		_charge_vfx_root.name = "ChargeHandEnergyVFX"
		_charge_vfx_root.visible = false
		host_socket.add_child(_charge_vfx_root)

	if _charge_sphere_mesh == null:
		_charge_sphere_mesh = MeshInstance3D.new()
		_charge_sphere_mesh.name = "ChargeEnergySphere"
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 12
		sphere.rings = 8
		_charge_sphere_mesh.mesh = sphere
		_charge_sphere_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		_charge_sphere_material = StandardMaterial3D.new()
		_charge_sphere_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_charge_sphere_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_charge_sphere_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_charge_sphere_material.albedo_color = _config.charge_vfx_color if _config != null else Color.WHITE
		_charge_sphere_mesh.material_override = _charge_sphere_material
		_charge_vfx_root.add_child(_charge_sphere_mesh)

	var target_count: int = _config.charge_kinetic_line_count if _config != null else 12
	_rebuild_charge_kinetic_lines(target_count)


func _rebuild_charge_kinetic_lines(target_count: int) -> void:
	if _charge_vfx_root == null:
		return
	var clamped_count: int = clampi(target_count, 0, 32)
	if _charge_kinetic_lines.size() == clamped_count:
		return

	for old_line in _charge_kinetic_lines:
		if is_instance_valid(old_line):
			old_line.queue_free()
	_charge_kinetic_lines.clear()
	_charge_kinetic_materials.clear()

	var line_box := BoxMesh.new()
	line_box.size = Vector3(0.018, 0.018, 1.0)
	var base_col: Color = _config.charge_vfx_color if _config != null else Color.WHITE

	for i in range(clamped_count):
		var line_mesh := MeshInstance3D.new()
		line_mesh.name = "ChargeKineticLine_%d" % i
		line_mesh.mesh = line_box
		line_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var line_mat := StandardMaterial3D.new()
		line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		line_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		line_mat.albedo_color = base_col
		line_mesh.material_override = line_mat
		_charge_vfx_root.add_child(line_mesh)
		_charge_kinetic_lines.append(line_mesh)
		_charge_kinetic_materials.append(line_mat)


func _apply_pixel_filter_to_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(i)
				if mat is BaseMaterial3D:
					var bm := mat as BaseMaterial3D
					bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					if _silhouette_material != null:
						bm.next_pass = _silhouette_material
				elif mat is ShaderMaterial:
					var sm := mat as ShaderMaterial
					if _silhouette_material != null:
						sm.next_pass = _silhouette_material
	for child in node.get_children():
		_apply_pixel_filter_to_materials(child)


func _build_helm_crest_mesh() -> void:
	if _character_root != null and _helm_crest_mesh == null:
		_helm_crest_mesh = MeshInstance3D.new()
		_helm_crest_mesh.name = "ClavatHelmCrestMesh"
		var crest_cyl := CylinderMesh.new()
		crest_cyl.top_radius = 0.22
		crest_cyl.bottom_radius = 0.20
		crest_cyl.height = 0.08
		crest_cyl.radial_segments = 12
		_helm_crest_mat = StandardMaterial3D.new()
		_helm_crest_mat.albedo_color = Color(0.95, 0.82, 0.28)
		if _silhouette_material != null:
			_helm_crest_mat.next_pass = _silhouette_material
		crest_cyl.material = _helm_crest_mat
		_helm_crest_mesh.mesh = crest_cyl
		_helm_crest_mesh.position = Vector3(0.0, 0.88, 0.0)
		_helm_crest_mesh.visible = false
		_character_root.add_child(_helm_crest_mesh)


func _build_slash_effect_arc() -> void:
	if _character_root != null and _slash_effect_mesh == null:
		_slash_effect_mesh = MeshInstance3D.new()
		_slash_effect_mesh.name = "SlashEffectArc"
		var arc_cyl := CylinderMesh.new()
		arc_cyl.top_radius = 1.45
		arc_cyl.bottom_radius = 1.45
		arc_cyl.height = 0.04
		arc_cyl.radial_segments = 12
		_slash_effect_material = StandardMaterial3D.new()
		_slash_effect_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_slash_effect_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_slash_effect_material.albedo_color = Color(0.95, 0.92, 0.55, 0.0)
		arc_cyl.material = _slash_effect_material
		_slash_effect_mesh.mesh = arc_cyl
		_slash_effect_mesh.position = Vector3(0.0, 0.75, 0.35)
		_slash_effect_mesh.visible = false
		_character_root.add_child(_slash_effect_mesh)


func _build_sword_trail_meshes() -> void:
	if _character_root == null:
		return

	if _slash_arc_mesh == null:
		_slash_arc_mesh = MeshInstance3D.new()
		_slash_arc_mesh.name = "SlashArcMesh"
		_slash_arc_mesh.mesh = _generate_slash_arc_mesh(16, deg_to_rad(135.0), 0.35, 1.30)
		_slash_arc_material = StandardMaterial3D.new()
		_slash_arc_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_slash_arc_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_slash_arc_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_slash_arc_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_slash_arc_material.vertex_color_use_as_albedo = true
		var base_col: Color = _config.slash_trail_color if _config != null else Color.WHITE
		_slash_arc_material.albedo_color = base_col
		_slash_arc_mesh.material_override = _slash_arc_material
		_slash_arc_mesh.visible = false
		_character_root.add_child(_slash_arc_mesh)

	if _spin_disc_mesh == null:
		_spin_disc_mesh = MeshInstance3D.new()
		_spin_disc_mesh.name = "SpinAttackDiscMesh"
		var radius: float = _config.spin_disc_radius if _config != null else 1.85
		_spin_disc_mesh.mesh = _generate_spin_disc_mesh(36, 0.40, radius)
		_spin_disc_material = StandardMaterial3D.new()
		_spin_disc_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_spin_disc_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_spin_disc_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spin_disc_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_spin_disc_material.vertex_color_use_as_albedo = true
		var disc_col: Color = _config.spin_disc_color if _config != null else Color.WHITE
		_spin_disc_material.albedo_color = disc_col
		_spin_disc_mesh.material_override = _spin_disc_material
		_spin_disc_mesh.visible = false
		_character_root.add_child(_spin_disc_mesh)

	if _visual_pivot != null and _sword_ribbon_trail_mesh == null:
		_sword_ribbon_trail_mesh = MeshInstance3D.new()
		_sword_ribbon_trail_mesh.name = "SwordRibbonTrailMesh"
		_sword_ribbon_trail_mesh.mesh = ArrayMesh.new()
		_sword_ribbon_trail_material = StandardMaterial3D.new()
		_sword_ribbon_trail_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_sword_ribbon_trail_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_sword_ribbon_trail_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sword_ribbon_trail_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_sword_ribbon_trail_material.vertex_color_use_as_albedo = true
		var trail_col: Color = _config.slash_trail_color if _config != null else Color.WHITE
		_sword_ribbon_trail_material.albedo_color = trail_col
		_sword_ribbon_trail_mesh.material_override = _sword_ribbon_trail_material
		_sword_ribbon_trail_mesh.visible = false
		# Hijo directo de _visual_pivot (NO de _character_root) para no girar con el torso (RN-05)
		_visual_pivot.add_child(_sword_ribbon_trail_mesh)


func _generate_slash_arc_mesh(segments: int, arc_angle: float, inner_r: float, outer_r: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	var half_arc: float = arc_angle * 0.5
	for i in range(segments + 1):
		var fraction: float = float(i) / float(segments)
		var angle: float = lerpf(-half_arc, half_arc, fraction)
		var dir := Vector3(sin(angle), 0.0, cos(angle))

		verts.append(dir * inner_r)
		verts.append(dir * outer_r)

		uvs.append(Vector2(fraction, 0.0))
		uvs.append(Vector2(fraction, 1.0))

		var alpha_head: float = pow(fraction, 1.8)
		colors.append(Color(1.0, 1.0, 1.0, alpha_head * 0.95))
		colors.append(Color(1.0, 1.0, 1.0, alpha_head * 0.50))

	for i in range(segments):
		var v0: int = i * 2
		var v1: int = v0 + 1
		var v2: int = v0 + 2
		var v3: int = v0 + 3

		indices.append(v0)
		indices.append(v1)
		indices.append(v2)

		indices.append(v1)
		indices.append(v3)
		indices.append(v2)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_sparks_particles() -> void:
	if _character_root == null or _sparks_particles != null:
		return
	_sparks_particles = CPUParticles3D.new()
	_sparks_particles.name = "RetroSparksParticles"
	_sparks_particles.emitting = false
	_sparks_particles.one_shot = true
	_sparks_particles.explosiveness = 0.95
	_sparks_particles.lifetime = 0.18
	_sparks_particles.amount = 14

	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.04, 0.04, 0.16)
	_sparks_material = StandardMaterial3D.new()
	_sparks_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sparks_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_sparks_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sparks_material.albedo_color = Color(1.0, 0.95, 0.45, 0.95)
	spark_mesh.material = _sparks_material
	_sparks_particles.mesh = spark_mesh

	_sparks_particles.direction = Vector3(0.0, 0.0, 1.0)
	_sparks_particles.spread = 45.0
	_sparks_particles.initial_velocity_min = 3.5
	_sparks_particles.initial_velocity_max = 6.0
	_sparks_particles.gravity = Vector3(0.0, -9.8, 0.0)
	_sparks_particles.scale_amount_min = 0.6
	_sparks_particles.scale_amount_max = 1.3

	_sparks_particles.position = Vector3(0.0, 0.55, 0.45)
	_character_root.add_child(_sparks_particles)


func emit_slash_sparks(pos: Vector3, dir: Vector3, tint: Color = Color(1.0, 0.95, 0.45)) -> void:
	if _sparks_particles == null:
		return
	_sparks_particles.position = pos
	_sparks_particles.direction = dir
	if _sparks_material != null:
		_sparks_material.albedo_color = tint
	if _sparks_particles.is_inside_tree():
		_sparks_particles.restart()
	_sparks_particles.emitting = true


func emit_metal_sparks(pos: Vector3, dir: Vector3, tint: Color = Color(1.0, 0.95, 0.45)) -> void:
	emit_slash_sparks(pos, dir, tint)


func get_sparks_particles() -> CPUParticles3D:
	return _sparks_particles


func _build_grass_particles() -> void:
	if _character_root == null:
		return

	if _grass_blades_particles == null:
		_grass_blades_particles = CPUParticles3D.new()
		_grass_blades_particles.name = "GrassBladesParticles"
		_grass_blades_particles.emitting = false
		_grass_blades_particles.one_shot = true
		_grass_blades_particles.explosiveness = 0.90
		_grass_blades_particles.lifetime = 0.32
		_grass_blades_particles.amount = 14
		var blade_mesh := BoxMesh.new()
		blade_mesh.size = Vector3(0.04, 0.12, 0.02)
		_grass_blades_mat = StandardMaterial3D.new()
		_grass_blades_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_grass_blades_mat.albedo_color = Color(0.24, 0.78, 0.18)
		blade_mesh.material = _grass_blades_mat
		_grass_blades_particles.mesh = blade_mesh
		_grass_blades_particles.direction = Vector3(0.0, 0.4, 1.0)
		_grass_blades_particles.spread = 35.0
		_grass_blades_particles.initial_velocity_min = 3.5
		_grass_blades_particles.initial_velocity_max = 5.5
		_grass_blades_particles.gravity = Vector3(0.0, -9.0, 0.0)
		_grass_blades_particles.position = Vector3(0.0, 0.20, 0.45)
		_character_root.add_child(_grass_blades_particles)

	if _grass_turf_particles == null:
		_grass_turf_particles = CPUParticles3D.new()
		_grass_turf_particles.name = "GrassTurfParticles"
		_grass_turf_particles.emitting = false
		_grass_turf_particles.one_shot = true
		_grass_turf_particles.explosiveness = 0.95
		_grass_turf_particles.lifetime = 0.38
		_grass_turf_particles.amount = 18
		var turf_mesh := BoxMesh.new()
		turf_mesh.size = Vector3(0.05, 0.05, 0.05)
		_grass_turf_mat = StandardMaterial3D.new()
		_grass_turf_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_grass_turf_mat.albedo_color = Color(0.42, 0.30, 0.15)
		turf_mesh.material = _grass_turf_mat
		_grass_turf_particles.mesh = turf_mesh
		_grass_turf_particles.direction = Vector3(0.0, 1.0, 0.1)
		_grass_turf_particles.spread = 50.0
		_grass_turf_particles.initial_velocity_min = 3.0
		_grass_turf_particles.initial_velocity_max = 5.5
		_grass_turf_particles.gravity = Vector3(0.0, -11.0, 0.0)
		_grass_turf_particles.position = Vector3(0.0, 0.02, 0.65)
		_grass_turf_particles.rotation = Vector3.ZERO
		if _visual_pivot != null:
			_visual_pivot.add_child(_grass_turf_particles)
		elif _character_root != null:
			_character_root.add_child(_grass_turf_particles)

	if _grass_swirl_particles == null:
		_grass_swirl_particles = CPUParticles3D.new()
		_grass_swirl_particles.name = "GrassSwirlParticles"
		_grass_swirl_particles.emitting = false
		_grass_swirl_particles.one_shot = true
		_grass_swirl_particles.explosiveness = 0.88
		_grass_swirl_particles.lifetime = 0.42
		_grass_swirl_particles.amount = 24
		var swirl_mesh := BoxMesh.new()
		swirl_mesh.size = Vector3(0.08, 0.08, 0.02)
		_grass_swirl_mat = StandardMaterial3D.new()
		_grass_swirl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_grass_swirl_mat.albedo_color = Color(0.32, 0.85, 0.25)
		swirl_mesh.material = _grass_swirl_mat
		_grass_swirl_particles.mesh = swirl_mesh
		_grass_swirl_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_grass_swirl_particles.emission_ring_radius = 1.35
		_grass_swirl_particles.emission_ring_inner_radius = 0.50
		_grass_swirl_particles.direction = Vector3(0.0, 0.6, 0.0)
		_grass_swirl_particles.spread = 70.0
		_grass_swirl_particles.initial_velocity_min = 2.5
		_grass_swirl_particles.initial_velocity_max = 4.5
		_grass_swirl_particles.gravity = Vector3(0.0, -6.0, 0.0)
		_grass_swirl_particles.position = Vector3(0.0, 0.15, 0.0)
		_character_root.add_child(_grass_swirl_particles)


func emit_grass_slash(pos: Vector3, dir: Vector3) -> void:
	if _grass_blades_particles == null:
		return
	_grass_blades_particles.position = pos
	_grass_blades_particles.direction = dir
	if _grass_blades_particles.is_inside_tree():
		_grass_blades_particles.restart()
	_grass_blades_particles.emitting = true


func emit_grass_turf_gouge(pos: Vector3) -> void:
	if _grass_turf_particles == null:
		return
	_grass_turf_particles.position = pos
	if _grass_turf_particles.is_inside_tree():
		_grass_turf_particles.restart()
	_grass_turf_particles.emitting = true


func emit_grass_spin_swirl(pos: Vector3) -> void:
	if _grass_swirl_particles == null:
		return
	_grass_swirl_particles.position = pos
	if _grass_swirl_particles.is_inside_tree():
		_grass_swirl_particles.restart()
	_grass_swirl_particles.emitting = true


func get_grass_blades_particles() -> CPUParticles3D:
	return _grass_blades_particles


func get_grass_turf_particles() -> CPUParticles3D:
	return _grass_turf_particles


func get_grass_swirl_particles() -> CPUParticles3D:
	return _grass_swirl_particles


func trigger_impact_shake(amplitude: float = 0.12, duration: float = 0.12) -> void:
	if _character_root == null or not _character_root.is_inside_tree():
		return
	var tree: SceneTree = _character_root.get_tree()
	if tree != null:
		var dispatched: bool = false
		for cam_node in tree.get_nodes_in_group("follow_camera"):
			if cam_node != null and cam_node.has_method("trigger_shake"):
				cam_node.trigger_shake(amplitude, duration)
				dispatched = true
		if dispatched:
			return
	var cam := GodotFollowCameraAdapter.resolve_active_camera_for_node(_character_root)
	if cam != null:
		var tween := cam.create_tween()
		var orig_h: float = cam.h_offset
		var orig_v: float = cam.v_offset
		tween.tween_property(cam, "h_offset", orig_h + amplitude * 0.35, duration * 0.3)
		tween.tween_property(cam, "v_offset", orig_v - amplitude * 0.5, duration * 0.3)
		tween.tween_property(cam, "h_offset", orig_h, duration * 0.4)
		tween.tween_property(cam, "v_offset", orig_v, duration * 0.4)


func trigger_combat_squash(target_scale: Vector3, duration: float = 0.14) -> void:
	if _visual_pivot == null or not _visual_pivot.is_inside_tree():
		return
	if _combat_squash_tween != null and _combat_squash_tween.is_valid():
		_combat_squash_tween.kill()
	_visual_pivot.scale = target_scale
	_combat_squash_tween = _visual_pivot.create_tween()
	_combat_squash_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_combat_squash_tween.tween_property(_visual_pivot, "scale", Vector3.ONE, maxf(0.04, duration))


func apply_hitstop_micro_shake(active: bool, delta: float = 1.0 / 60.0, amplitude: float = 0.025) -> void:
	if _character_root == null:
		return
	if active:
		_hitstop_shake_phase += maxf(0.001, delta) * 75.0
		_character_root.position.x = sin(_hitstop_shake_phase * 1.7) * amplitude
		_character_root.position.z = cos(_hitstop_shake_phase * 2.3) * amplitude
	elif _last_combat_state != CharacterVisualConfig.STATE_CHARGE_READY:
		_character_root.position.x = 0.0
		_character_root.position.z = 0.0


func trigger_damage_flash(duration: float = 0.06) -> void:
	if _model_instance == null:
		return
	var mats: Array[ShaderMaterial] = []
	_collect_shader_materials(_model_instance, mats)
	for sm in mats:
		sm.set_shader_parameter("damage_flash", 1.0)
	if _visual_pivot != null and _visual_pivot.is_inside_tree():
		var tw := _visual_pivot.create_tween()
		tw.tween_interval(maxf(0.02, duration))
		tw.tween_callback(func() -> void:
			for sm in mats:
				if sm != null:
					sm.set_shader_parameter("damage_flash", 0.0)
		)


func _collect_shader_materials(node: Node, out_mats: Array[ShaderMaterial]) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override is ShaderMaterial:
			out_mats.append(mi.material_override as ShaderMaterial)
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_active_material(s_idx)
				if mat is ShaderMaterial and not out_mats.has(mat):
					out_mats.append(mat as ShaderMaterial)
	for child in node.get_children():
		_collect_shader_materials(child, out_mats)


func set_combat_sfx_streams(streams: Dictionary, pitch_min: float = 0.92, pitch_max: float = 1.08) -> void:
	_combat_sfx_streams = streams.duplicate()
	_sfx_pitch_min = minf(pitch_min, pitch_max)
	_sfx_pitch_max = maxf(pitch_min, pitch_max)


func play_combat_sfx(event_name: String) -> void:
	var stream := _combat_sfx_streams.get(event_name, null) as AudioStream
	if stream == null or _character_root == null or not _character_root.is_inside_tree():
		return
	if _sfx_player == null:
		_sfx_player = AudioStreamPlayer3D.new()
		_sfx_player.name = "CombatSfxPlayer"
		_character_root.add_child(_sfx_player)
	_sfx_player.stream = stream
	_sfx_player.pitch_scale = randf_range(_sfx_pitch_min, _sfx_pitch_max)
	_sfx_player.play()


func _build_ground_impact_mesh() -> void:
	if _visual_pivot == null or _ground_impact_mesh != null:
		return
	_ground_impact_mesh = MeshInstance3D.new()
	_ground_impact_mesh.name = "GroundImpactShockwaveMesh"
	_ground_impact_mesh.mesh = _generate_spin_disc_mesh(24, 0.15, 1.25)
	_ground_impact_mat = StandardMaterial3D.new()
	_ground_impact_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ground_impact_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ground_impact_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ground_impact_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ground_impact_mat.vertex_color_use_as_albedo = true
	_ground_impact_mat.albedo_color = Color(1.0, 0.85, 0.45, 0.0)
	_ground_impact_mesh.material_override = _ground_impact_mat
	# RF-03: Desacoplado de _character_root y anclado a _visual_pivot para mantener rotación plana (X=0, Z=0)
	_ground_impact_mesh.position = Vector3(0.0, 0.02, 0.70)
	_ground_impact_mesh.rotation = Vector3.ZERO
	_ground_impact_mesh.visible = false
	_visual_pivot.add_child(_ground_impact_mesh)


func get_ground_impact_mesh() -> MeshInstance3D:
	return _ground_impact_mesh


func _build_wind_gust_components() -> void:
	if _visual_pivot == null or _wind_gust_ring_mesh != null:
		return

	_wind_gust_ring_mesh = MeshInstance3D.new()
	_wind_gust_ring_mesh.name = "WindGustRingMesh"
	_wind_gust_ring_mesh.mesh = _generate_spin_disc_mesh(24, 0.05, 1.0)
	_wind_gust_mat = StandardMaterial3D.new()
	_wind_gust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wind_gust_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_wind_gust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wind_gust_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wind_gust_mat.vertex_color_use_as_albedo = true
	_wind_gust_mat.albedo_color = Color(0.85, 1.0, 0.92, 0.0)
	_wind_gust_ring_mesh.material_override = _wind_gust_mat
	_wind_gust_ring_mesh.position = Vector3(0.0, 0.02, 0.0)
	_wind_gust_ring_mesh.rotation = Vector3.ZERO
	_wind_gust_ring_mesh.visible = false
	_visual_pivot.add_child(_wind_gust_ring_mesh)

	_grass_wind_puff_particles = CPUParticles3D.new()
	_grass_wind_puff_particles.name = "GrassWindPuffParticles"
	_grass_wind_puff_particles.emitting = false
	_grass_wind_puff_particles.one_shot = true
	_grass_wind_puff_particles.explosiveness = 0.90
	_grass_wind_puff_particles.lifetime = 0.35
	_grass_wind_puff_particles.amount = 12
	_grass_wind_puff_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_grass_wind_puff_particles.emission_ring_axis = Vector3.UP
	_grass_wind_puff_particles.emission_ring_height = 0.02
	_grass_wind_puff_particles.emission_ring_radius = 0.35
	_grass_wind_puff_particles.direction = Vector3(0.0, 0.08, 1.0)
	_grass_wind_puff_particles.spread = 180.0
	_grass_wind_puff_particles.gravity = Vector3(0.0, 0.3, 0.0)
	_grass_wind_puff_particles.initial_velocity_min = 1.8
	_grass_wind_puff_particles.initial_velocity_max = 3.6
	_grass_wind_puff_particles.linear_accel_min = -2.5
	_grass_wind_puff_particles.linear_accel_max = -1.2
	_grass_wind_puff_particles.scale_amount_min = 0.06
	_grass_wind_puff_particles.scale_amount_max = 0.12

	var puff_quad := QuadMesh.new()
	puff_quad.size = Vector2(0.12, 0.08)
	_grass_wind_puff_mat = StandardMaterial3D.new()
	_grass_wind_puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_grass_wind_puff_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_grass_wind_puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_grass_wind_puff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_grass_wind_puff_mat.albedo_color = Color(0.90, 1.0, 0.95, 0.65)
	puff_quad.material = _grass_wind_puff_mat
	_grass_wind_puff_particles.mesh = puff_quad
	_grass_wind_puff_particles.position = Vector3(0.0, 0.03, 0.0)
	_visual_pivot.add_child(_grass_wind_puff_particles)


func get_wind_gust_ring_mesh() -> MeshInstance3D:
	return _wind_gust_ring_mesh


func get_grass_wind_puff_particles() -> CPUParticles3D:
	return _grass_wind_puff_particles


func trigger_grass_wind_gust(local_pos: Vector3, max_radius: float, duration: float, strength: float) -> void:
	if _wind_gust_ring_mesh != null and _wind_gust_mat != null:
		_wind_gust_ring_mesh.visible = true
		_wind_gust_ring_mesh.position = local_pos
		_wind_gust_ring_mesh.scale = Vector3(0.2, 1.0, 0.2)
		_wind_gust_mat.albedo_color = Color(0.85, 1.0, 0.92, 0.65)
		if _wind_gust_ring_mesh.is_inside_tree():
			var tween := _wind_gust_ring_mesh.create_tween()
			if tween != null:
				tween.tween_property(_wind_gust_ring_mesh, "scale", Vector3(max_radius, 1.0, max_radius), duration)
				tween.parallel().tween_property(_wind_gust_mat, "albedo_color", Color(0.85, 1.0, 0.92, 0.0), duration)
				tween.tween_callback(func():
					if _wind_gust_ring_mesh != null:
						_wind_gust_ring_mesh.visible = false
				)

	if _grass_wind_puff_particles != null:
		_grass_wind_puff_particles.position = local_pos
		if _grass_wind_puff_particles.is_inside_tree():
			_grass_wind_puff_particles.restart()

	var global_pos: Vector3 = local_pos
	if _visual_pivot != null and _visual_pivot.is_inside_tree():
		global_pos = _visual_pivot.to_global(local_pos)

	ground_impact_wind_triggered.emit(global_pos, max_radius, strength, duration)


func _generate_spin_disc_mesh(segments: int, inner_r: float, outer_r: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	# Disco concéntrico de 3 anillos contiguos (4 círculos de vértices) para emular
	# el giro luminoso nítido de espada estilo Link/Kirby:
	# r0: radio interno junto al cuerpo (alpha = 0.0)
	# r1: vórtice de viento intermedio (alpha = 0.40)
	# r2: filo cortante luminoso de la hoja (alpha = 0.95)
	# r3: caída exterior nítida (alpha = 0.0)
	var r0: float = inner_r
	var r1: float = inner_r + (outer_r - inner_r) * 0.48
	var r2: float = inner_r + (outer_r - inner_r) * 0.88
	var r3: float = outer_r

	for i in range(segments + 1):
		var fraction: float = float(i) / float(segments)
		var angle: float = fraction * TAU
		var dir := Vector3(sin(angle), 0.0, cos(angle))

		verts.append(dir * r0)
		verts.append(dir * r1)
		verts.append(dir * r2)
		verts.append(dir * r3)

		uvs.append(Vector2(fraction, 0.0))
		uvs.append(Vector2(fraction, 0.35))
		uvs.append(Vector2(fraction, 0.88))
		uvs.append(Vector2(fraction, 1.0))

		var swirl: float = 0.80 + 0.20 * sin(angle * 2.0)
		colors.append(Color(1.0, 1.0, 1.0, 0.0))
		colors.append(Color(0.85, 0.95, 1.0, swirl * 0.40))
		colors.append(Color(1.0, 1.0, 1.0, swirl * 0.95))
		colors.append(Color(0.70, 0.90, 1.0, 0.0))

	for i in range(segments):
		var b0: int = i * 4
		var b1: int = (i + 1) * 4

		# Anillo 0 -> 1
		indices.append(b0 + 0)
		indices.append(b0 + 1)
		indices.append(b1 + 0)

		indices.append(b1 + 0)
		indices.append(b0 + 1)
		indices.append(b1 + 1)

		# Anillo 1 -> 2
		indices.append(b0 + 1)
		indices.append(b0 + 2)
		indices.append(b1 + 1)

		indices.append(b1 + 1)
		indices.append(b0 + 2)
		indices.append(b1 + 2)

		# Anillo 2 -> 3
		indices.append(b0 + 2)
		indices.append(b0 + 3)
		indices.append(b1 + 2)

		indices.append(b1 + 2)
		indices.append(b0 + 3)
		indices.append(b1 + 3)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _apply_combat_weapon_and_slash_pose(state_name: String, stepped_time: float) -> void:
	if _character_root == null:
		return

	# Detección de cambio de estado hacia IDLE para amortiguación inercial (RN-02)
	if state_name != _last_combat_state:
		_shake_triggered_in_current_swing = false
		_sparks_triggered_in_current_swing = false
		_grass_reaction_triggered_in_current_swing = false
		_sfx_triggered_in_current_swing = false
		if CharacterVisualCore.is_combat_state(_last_combat_state) and state_name == CharacterVisualConfig.STATE_IDLE:
			_is_recovering = true
		else:
			_is_recovering = false
		if _trail_buffer != null:
			_trail_buffer.clear()
		_last_combat_state = state_name
		_refresh_weapon_visibility()

	var has_native_anim: bool = (_anim_player != null and _has_native_attack_anim(state_name))
	_character_root.rotation.y = 0.0
	_character_root.rotation.x = 0.0
	_character_root.rotation.z = 0.0
	_character_root.position.x = 0.0
	_character_root.position.y = 0.0
	_character_root.position.z = 0.0

	if state_name == CharacterVisualConfig.STATE_PUSH or state_name == CharacterVisualConfig.STATE_PULL:
		var is_push: bool = (state_name == CharacterVisualConfig.STATE_PUSH)
		_character_root.rotation.x = 0.22 if is_push else -0.16
		_character_root.position.y = absf(sin(stepped_time * 8.0)) * 0.025
		if _mixamo_skeleton != null:
			_apply_mixamo_arm_bone_overrides(
				Vector3(deg_to_rad(-65.0), 0.0, deg_to_rad(-25.0)),
				Vector3(deg_to_rad(-65.0), 0.0, deg_to_rad(25.0)),
				Vector3(deg_to_rad(18.0 if is_push else -14.0), 0.0, 0.0),
				Vector3(deg_to_rad(-20.0), 0.0, 0.0),
				Vector3(deg_to_rad(-20.0), 0.0, 0.0)
			)
		return

	if _charge_vfx_root != null:
		_charge_vfx_root.visible = false

	if not has_native_anim:
		if _sword_pivot != null:
			_sword_pivot.rotation = Vector3.ZERO
		if _right_arm_node != null:
			_right_arm_node.rotation = Vector3.ZERO
		if _left_arm_node != null:
			_left_arm_node.rotation = Vector3.ZERO
		_reset_mixamo_arm_bone_overrides()

	if _slash_effect_mesh != null:
		_slash_effect_mesh.visible = false
		_slash_effect_mesh.position = Vector3(0.0, 0.04, 0.35)
		_slash_effect_mesh.scale = Vector3.ONE

	if _slash_arc_mesh != null:
		_slash_arc_mesh.visible = false
	if _sword_ribbon_trail_mesh != null:
		_sword_ribbon_trail_mesh.visible = false
	if _spin_disc_mesh != null:
		_spin_disc_mesh.visible = false
	if _ground_impact_mesh != null:
		_ground_impact_mesh.visible = false

	var show_hitbox: bool = (_config != null and _config.show_debug_hitbox)
	var trails_enabled: bool = (_config == null or _config.slash_trail_enabled)
	var is_charging_state: bool = (state_name == CharacterVisualConfig.STATE_CHARGING or state_name == CharacterVisualConfig.STATE_CHARGE_READY)
	var is_combat_or_recovering: bool = CharacterVisualCore.is_combat_state(state_name) or is_charging_state or (_is_recovering and state_name == CharacterVisualConfig.STATE_IDLE and stepped_time < 0.0833)
	_sync_mixamo_hand_socket_to_skeleton(is_combat_or_recovering and not has_native_anim)

	match state_name:
		CharacterVisualConfig.STATE_IDLE:
			if has_native_anim:
				_is_recovering = false
				if _sword_pivot != null:
					_sword_pivot.rotation = Vector3.ZERO
			elif _is_recovering and stepped_time < 0.0833:
				var blend: float = clampf(stepped_time / 0.0833, 0.0, 1.0)
				var ease_w: float = (1.0 - blend) * (1.0 - blend)
				_character_root.rotation = _last_root_rot * ease_w
				if _right_arm_node != null:
					_right_arm_node.rotation = _last_r_arm_rot * ease_w
				if _left_arm_node != null:
					_left_arm_node.rotation = _last_l_arm_rot * ease_w
				if _sword_pivot != null:
					_sword_pivot.rotation = _last_sword_rot * ease_w
				_apply_mixamo_arm_bone_overrides(_last_r_arm_rot * ease_w, _last_l_arm_rot * ease_w, _last_root_rot * ease_w)
			else:
				_is_recovering = false
				if _combat_stance_enabled and _resolve_clip_name(state_name) != "Durazno_Combat_Idle":
					var breath: float = sin(stepped_time * 3.8)
					var r_alert := Vector3(
						deg_to_rad(_combat_idle_right_arm_deg.x) + breath * _combat_idle_breath_amp,
						deg_to_rad(_combat_idle_right_arm_deg.y),
						deg_to_rad(_combat_idle_right_arm_deg.z)
					)
					var l_alert := Vector3(
						deg_to_rad(_combat_idle_left_arm_deg.x) - breath * (_combat_idle_breath_amp * 0.75),
						deg_to_rad(_combat_idle_left_arm_deg.y),
						deg_to_rad(_combat_idle_left_arm_deg.z)
					)
					var spine_alert := Vector3(
						deg_to_rad(_combat_idle_spine_deg.x) + breath * (_combat_idle_breath_amp * 0.6),
						deg_to_rad(_combat_idle_spine_deg.y),
						deg_to_rad(_combat_idle_spine_deg.z)
					)
					_apply_mixamo_arm_bone_overrides(r_alert, l_alert, spine_alert)
					if _using_fallback_rig and _right_arm_pivot != null and _left_arm_pivot != null:
						_right_arm_pivot.rotation = r_alert
						_left_arm_pivot.rotation = l_alert

		CharacterVisualConfig.STATE_WALK, CharacterVisualConfig.STATE_RUN:
			if _combat_stance_enabled:
				var walk_clip: String = _resolve_clip_name(state_name)
				if walk_clip != "Durazno_Combat_Walk" and walk_clip != "Durazno_Combat_Run":
					var r_walk_guard := Vector3(
						deg_to_rad(_combat_walk_right_arm_deg.x),
						deg_to_rad(_combat_walk_right_arm_deg.y),
						deg_to_rad(_combat_walk_right_arm_deg.z)
					)
					if _mixamo_skeleton != null and _mixamo_right_arm_bone_idx != -1:
						if not _mixamo_has_idle_quats:
							_mixamo_r_arm_idle_quat = _mixamo_skeleton.get_bone_pose_rotation(_mixamo_right_arm_bone_idx)
							_mixamo_has_idle_quats = true
						_mixamo_arm_override_active = true
						_mixamo_skeleton.set_bone_pose_rotation(_mixamo_right_arm_bone_idx, _mixamo_r_arm_idle_quat * Quaternion.from_euler(r_walk_guard))

		CharacterVisualConfig.STATE_ATTACK_1:
			var dur1: float = _get_attack_duration_sec(state_name)
			var t1: float = clampf(stepped_time / dur1, 0.0, 1.0)
			var prof1 := get_attack_pose_profile(state_name)
			var pose1: Dictionary = prof1.evaluate_pose_radians(t1)
			if not has_native_anim:
				if _right_arm_node != null:
					_right_arm_node.rotation = pose1["right_arm_rad"] as Vector3
				if _sword_pivot != null:
					_sword_pivot.rotation = pose1["sword_rad"] as Vector3
				_character_root.rotation = pose1["torso_rad"] as Vector3
				if _left_arm_node != null:
					_left_arm_node.rotation = pose1["left_arm_rad"] as Vector3
				var elbow_flex1: float = lerpf(-0.55, -0.08, clampf(CombatMotionCurves.calculate_whip_curve(t1), 0.0, 1.0))
				var torso_e1: Vector3 = CombatMotionCurves.evaluate_torso_target_euler(state_name, t1)
				_character_root.rotation = torso_e1
				_apply_mixamo_arm_bone_overrides(pose1["right_arm_rad"] as Vector3, pose1["left_arm_rad"] as Vector3, torso_e1, Vector3(elbow_flex1, 0.0, 0.0))
				if _right_hand_bone_attachment != null:
					_aim_mixamo_right_arm_in_character_space(CombatMotionCurves.evaluate_arm_target_direction(state_name, t1))
					_align_sword_pivot_to_character_basis(CombatMotionCurves.evaluate_sword_target_basis(state_name, t1))
			elif _sword_pivot != null:
				_sword_pivot.rotation = Vector3.ZERO
			if t1 >= 0.16 and not _sfx_triggered_in_current_swing:
				_sfx_triggered_in_current_swing = true
				trigger_combat_squash(Vector3(0.94, 1.08, 0.94), 0.12)
				play_combat_sfx("swing_light")
			if trails_enabled:
				var alpha1: float = CombatMotionCurves.calculate_slash_alpha(t1)
				var base_col1: Color = _config.slash_trail_color if _config != null else Color.WHITE
				_update_combo_sword_trail_and_arc(prof1, t1, alpha1, base_col1, Vector3(0.0, 0.45, 0.42), Vector3(deg_to_rad(5.0), 0.0, deg_to_rad(-5.0)), Vector3(1.0, 1.0, 1.0))
			if t1 >= 0.18 and not _grass_reaction_triggered_in_current_swing:
				_grass_reaction_triggered_in_current_swing = true
				if _is_ground_impact_vfx_enabled() and detect_ground_surface_type() == "grass":
					emit_grass_slash(Vector3(0.15, 0.25, 0.45), Vector3(-0.6, 0.3, 0.8))
					trigger_grass_wind_gust(Vector3(0.15, 0.02, 0.45), 1.2, 0.18, 0.45)
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_material.albedo_color = Color(0.95, 0.95, 0.70, 0.22)

		CharacterVisualConfig.STATE_ATTACK_2:
			var dur2: float = _get_attack_duration_sec(state_name)
			var t2: float = clampf(stepped_time / dur2, 0.0, 1.0)
			var prof2 := get_attack_pose_profile(state_name)
			var pose2: Dictionary = prof2.evaluate_pose_radians(t2)
			if not has_native_anim:
				if _right_arm_node != null:
					_right_arm_node.rotation = pose2["right_arm_rad"] as Vector3
				if _sword_pivot != null:
					_sword_pivot.rotation = pose2["sword_rad"] as Vector3
				_character_root.rotation = pose2["torso_rad"] as Vector3
				if _left_arm_node != null:
					_left_arm_node.rotation = pose2["left_arm_rad"] as Vector3
				var elbow_flex2: float = lerpf(-0.55, -0.08, clampf(CombatMotionCurves.calculate_whip_curve(t2), 0.0, 1.0))
				var torso_e2: Vector3 = CombatMotionCurves.evaluate_torso_target_euler(state_name, t2)
				_character_root.rotation = torso_e2
				_apply_mixamo_arm_bone_overrides(pose2["right_arm_rad"] as Vector3, pose2["left_arm_rad"] as Vector3, torso_e2, Vector3(elbow_flex2, 0.0, 0.0))
				if _right_hand_bone_attachment != null:
					_aim_mixamo_right_arm_in_character_space(CombatMotionCurves.evaluate_arm_target_direction(state_name, t2))
					_align_sword_pivot_to_character_basis(CombatMotionCurves.evaluate_sword_target_basis(state_name, t2))
			elif _sword_pivot != null:
				_sword_pivot.rotation = Vector3.ZERO
			if t2 >= 0.16 and not _sfx_triggered_in_current_swing:
				_sfx_triggered_in_current_swing = true
				trigger_combat_squash(Vector3(0.93, 1.09, 0.93), 0.13)
				play_combat_sfx("swing_light")
			if trails_enabled:
				var alpha2: float = CombatMotionCurves.calculate_slash_alpha(t2)
				var raw_col2: Color = _config.slash_trail_color if _config != null else Color.WHITE
				var base_col2 := Color(raw_col2.r * 0.95, raw_col2.g * 0.98, raw_col2.b, raw_col2.a)
				var rot2 := Vector3(deg_to_rad(-5.0), 0.0, PI) if _uses_directional_arc_trail() else Vector3(deg_to_rad(-5.0), PI, 0.0)
				_update_combo_sword_trail_and_arc(prof2, t2, alpha2, base_col2, Vector3(0.0, 0.48, 0.38), rot2, Vector3(1.15, 1.0, 1.15))
			if t2 >= 0.18 and not _grass_reaction_triggered_in_current_swing:
				_grass_reaction_triggered_in_current_swing = true
				if _is_ground_impact_vfx_enabled() and detect_ground_surface_type() == "grass":
					emit_grass_slash(Vector3(-0.15, 0.25, 0.45), Vector3(0.8, 0.2, 0.6))
					trigger_grass_wind_gust(Vector3(-0.15, 0.02, 0.45), 1.2, 0.18, 0.45)
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_material.albedo_color = Color(0.75, 0.95, 1.0, 0.22)

		CharacterVisualConfig.STATE_ATTACK_3:
			var dur3: float = _get_attack_duration_sec(state_name)
			var t3: float = clampf(stepped_time / dur3, 0.0, 1.0)
			var prof3 := get_attack_pose_profile(state_name)
			var pose3: Dictionary = prof3.evaluate_pose_radians(t3)
			if not has_native_anim:
				var r_arm3: Vector3 = pose3["right_arm_rad"] as Vector3
				r_arm3.x = clampf(r_arm3.x, -1.40, 0.22)
				if _right_arm_node != null:
					_right_arm_node.rotation = r_arm3
				var sw3: Vector3 = pose3["sword_rad"] as Vector3
				sw3.x = clampf(sw3.x, -0.10, 0.25)
				if _sword_pivot != null:
					_sword_pivot.rotation = sw3
				var torso3: Vector3 = pose3["torso_rad"] as Vector3
				torso3.x = clampf(torso3.x, -0.18, 0.10)
				_character_root.rotation = torso3
				var l_arm3: Vector3 = pose3["left_arm_rad"] as Vector3
				if _left_arm_node != null:
					_left_arm_node.rotation = l_arm3
				var elbow_flex3: float = lerpf(-0.65, -0.05, clampf(CombatMotionCurves.calculate_whip_curve(t3), 0.0, 1.0))
				var torso_e3: Vector3 = CombatMotionCurves.evaluate_torso_target_euler(state_name, t3)
				_apply_mixamo_arm_bone_overrides(r_arm3, l_arm3, torso_e3, Vector3(elbow_flex3, 0.0, 0.0))
				if _right_hand_bone_attachment != null:
					_aim_mixamo_right_arm_in_character_space(CombatMotionCurves.evaluate_arm_target_direction(state_name, t3))
					_align_sword_pivot_to_character_basis(CombatMotionCurves.evaluate_sword_target_basis(state_name, t3))
			elif _sword_pivot != null:
				_sword_pivot.rotation = Vector3.ZERO
			if t3 >= 0.18 and not _sfx_triggered_in_current_swing:
				_sfx_triggered_in_current_swing = true
				trigger_combat_squash(Vector3(0.90, 1.12, 0.90), 0.14)
				play_combat_sfx("swing_heavy")
			if trails_enabled:
				var alpha3: float = CombatMotionCurves.calculate_slash_alpha(t3)
				var raw_col3: Color = _config.slash_trail_color if _config != null else Color.WHITE
				var base_col3 := Color(raw_col3.r, raw_col3.g * 0.95, raw_col3.b * 0.85, raw_col3.a)
				_update_combo_sword_trail_and_arc(prof3, t3, alpha3, base_col3, Vector3(0.0, 0.65, 0.42), Vector3(0.0, 0.0, deg_to_rad(-90.0)), Vector3(1.2, 1.0, 1.35))
			# RN-03: Onda de impacto en suelo, screen shake y polvo/hierba al impactar el césped
			if t3 >= 0.32 and t3 <= 0.65:
				if _is_ground_impact_vfx_enabled() and _ground_impact_mesh != null and _ground_impact_mat != null:
					_ground_impact_mesh.visible = true
					_ground_impact_mesh.position = Vector3(0.0, 0.02, 0.70)
					_ground_impact_mesh.rotation = Vector3.ZERO
					var imp_t3: float = (t3 - 0.32) / 0.33
					var imp_scale3: float = lerpf(0.65, 1.45, imp_t3)
					_ground_impact_mesh.scale = Vector3(imp_scale3, 1.0, imp_scale3)
					_ground_impact_mat.albedo_color = Color(1.0, 0.88, 0.45, (1.0 - imp_t3) * 0.85)
				if not _shake_triggered_in_current_swing:
					_shake_triggered_in_current_swing = true
					trigger_combat_squash(Vector3(1.16, 0.84, 1.16), 0.16)
					trigger_impact_shake(0.14, 0.14)
					if _is_ground_impact_vfx_enabled() and detect_ground_surface_type() == "grass":
						emit_grass_turf_gouge(Vector3(0.0, 0.02, 0.70))
						trigger_grass_wind_gust(Vector3(0.0, 0.02, 0.70), 2.2, 0.28, 0.85)
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_mesh.scale = Vector3(1.15, 1.0, 1.25)
				_slash_effect_material.albedo_color = Color(1.0, 0.68, 0.25, 0.25)

		CharacterVisualConfig.STATE_JUMP_ATTACK:
			# RN-02: Ataque aéreo con hangtime opcional (0 por defecto) y descenso
			var dur_j: float = _get_attack_duration_sec(state_name)
			var tj: float = clampf(stepped_time / dur_j, 0.0, 1.0)
			var hang_frames: int = _config.combat_config.jump_attack_hangtime_frames if (_config != null and _config.combat_config != null) else 0
			var hangtime_ratio: float = clampf(float(hang_frames) / 28.0, 0.0, 0.5)
			if tj < hangtime_ratio:
				# 1. Fase de Hangtime: Espada en alto sobre el hombro derecho, cuerpo suspendido
				if not has_native_anim:
					var j_r_hang := Vector3(-1.85, -0.25, -0.30)
					var j_l_hang := Vector3(-1.65, 0.20, 0.30)
					if _right_arm_node != null:
						_right_arm_node.rotation = j_r_hang
					if _sword_pivot != null:
						_sword_pivot.rotation = Vector3(-1.60, 0.0, 0.0)
					_character_root.rotation.x = -0.15
					if _left_arm_node != null:
						_left_arm_node.rotation = j_l_hang
					_apply_mixamo_arm_bone_overrides(j_r_hang, j_l_hang, Vector3(-0.15, 0.0, 0.0))
				elif _sword_pivot != null:
					_sword_pivot.rotation = Vector3.ZERO
			else:
				# 2. Fase de Descenso Parabólico: Espada apuntando al suelo y cuerpo inclinado
				if not has_native_anim:
					var j_r_dive := Vector3(-1.45, 0.0, -0.12)
					var j_l_dive := Vector3(-1.45, 0.0, 0.12)
					if _right_arm_node != null:
						_right_arm_node.rotation = j_r_dive
					if _sword_pivot != null:
						_sword_pivot.rotation = Vector3(-1.55, 0.0, 0.0)
					var dive_t: float = (tj - hangtime_ratio) / (1.0 - hangtime_ratio)
					var torso_x: float = lerpf(-0.15, 0.30, clampf(dive_t * 2.0, 0.0, 1.0))
					_character_root.rotation.x = torso_x
					if _left_arm_node != null:
						_left_arm_node.rotation = j_l_dive
					_apply_mixamo_arm_bone_overrides(j_r_dive, j_l_dive, Vector3(torso_x, 0.0, 0.0))
					if _right_hand_bone_attachment != null:
						_aim_mixamo_right_arm_in_character_space(CombatMotionCurves.evaluate_arm_target_direction(state_name, tj))
						_align_sword_pivot_to_character_basis(CombatMotionCurves.evaluate_sword_target_basis(state_name, tj))
				elif _sword_pivot != null:
					_sword_pivot.rotation = Vector3.ZERO
				if not _sfx_triggered_in_current_swing and not _is_jump_attack_landing:
					_sfx_triggered_in_current_swing = true
					trigger_combat_squash(Vector3(0.88, 1.16, 0.88), 0.14)
					play_combat_sfx("swing_heavy")

			if trails_enabled and _slash_arc_mesh != null and _slash_arc_material != null:
				if not _is_jump_attack_landing and tj >= hangtime_ratio:
					var dive_progress: float = (tj - hangtime_ratio) / (1.0 - hangtime_ratio)
					var alpha_j: float = clampf(sin(dive_progress * PI), 0.0, 1.0) * 0.92
					var base_col_j: Color = _config.slash_trail_color if _config != null else Color.WHITE
					_update_combo_sword_trail_and_arc(_attack_3_profile, dive_progress, alpha_j, base_col_j, Vector3(0.0, 0.65, 0.45), Vector3(0.0, 0.0, deg_to_rad(-90.0)), Vector3(1.15, 1.0, 1.30))
				else:
					# RF-03: Invisible durante la fase de anticipación/hangtime y al aterrizar
					_slash_arc_mesh.visible = false
					if _sword_ribbon_trail_mesh != null:
						_sword_ribbon_trail_mesh.visible = false

			if _is_ground_impact_vfx_enabled() and _ground_impact_mesh != null and _ground_impact_mat != null and _is_jump_attack_landing:
				_ground_impact_mesh.visible = true
				_ground_impact_mesh.position = Vector3(0.0, 0.02, 0.45)
				_ground_impact_mesh.rotation = Vector3.ZERO
				var imp_tj: float = clampf(float(_jump_attack_landing_frame) / 8.0, 0.0, 1.0)
				var imp_scale_j: float = lerpf(0.8, 1.75, imp_tj)
				_ground_impact_mesh.scale = Vector3(imp_scale_j, 1.0, imp_scale_j)
				_ground_impact_mat.albedo_color = Color(1.0, 0.90, 0.50, (1.0 - imp_tj) * 0.85)
				if not _shake_triggered_in_current_swing:
					_shake_triggered_in_current_swing = true
					trigger_impact_shake(0.055, 0.08)
					if detect_ground_surface_type() == "grass":
						emit_grass_turf_gouge(Vector3(0.0, 0.02, 0.45))
						trigger_grass_wind_gust(Vector3(0.0, 0.02, 0.45), 2.5, 0.30, 0.95)

		CharacterVisualConfig.STATE_CHARGE_ATTACK:
			var dur_spin: float = _get_attack_duration_sec(state_name)
			var t_spin: float = clampf(stepped_time / dur_spin, 0.0, 1.0)
			var is_spin_charge: bool = (_config != null and _config.combat_config != null and _config.combat_config.charge_attack_is_spin)
			if not has_native_anim:
				if is_spin_charge:
					var spin_r_arm := Vector3(-1.55, deg_to_rad(20.0), deg_to_rad(-75.0))
					if _right_arm_node != null:
						_right_arm_node.rotation = spin_r_arm
					if _sword_pivot != null:
						_sword_pivot.rotation = Vector3(deg_to_rad(20.0), 0.0, deg_to_rad(-85.0))
					_character_root.rotation.y = stepped_time * TAU * 4.0
					var spin_l_arm := Vector3(-1.55, deg_to_rad(-20.0), deg_to_rad(75.0))
					if _left_arm_node != null:
						_left_arm_node.rotation = spin_l_arm
					_apply_mixamo_arm_bone_overrides(spin_r_arm, spin_l_arm)
					if _right_hand_bone_attachment != null:
						_aim_mixamo_right_arm_in_character_space(CombatMotionCurves.evaluate_arm_target_direction(state_name, t_spin))
						_align_sword_pivot_to_character_basis(CombatMotionCurves.evaluate_sword_target_basis(state_name, t_spin))
				else:
					var thrust_r := Vector3(-1.45, 0.0, 0.0)
					var thrust_l := Vector3(-1.45, 0.0, 0.0)
					if _right_arm_node != null:
						_right_arm_node.rotation = thrust_r
					if _left_arm_node != null:
						_left_arm_node.rotation = thrust_l
					_character_root.rotation.x = lerpf(0.24, 0.06, t_spin)
					_apply_mixamo_arm_bone_overrides(thrust_r, thrust_l, Vector3(_character_root.rotation.x, 0.0, 0.0))
			elif _sword_pivot != null:
				_sword_pivot.rotation = Vector3.ZERO
			if not _sfx_triggered_in_current_swing and t_spin >= 0.12:
				_sfx_triggered_in_current_swing = true
				trigger_combat_squash(Vector3(0.90, 1.08, 1.06), 0.14)
				play_combat_sfx("swing_heavy")
			if is_spin_charge and trails_enabled and _spin_disc_mesh != null and _spin_disc_material != null:
				var spin_alpha: float = CombatMotionCurves.calculate_slash_alpha(t_spin)
				if spin_alpha > 0.01:
					_spin_disc_mesh.visible = true
					_spin_disc_mesh.position = Vector3(0.0, 0.45, 0.0)
					_spin_disc_mesh.rotation.y = stepped_time * TAU * 5.0
					var spin_col: Color = _config.spin_disc_color if _config != null else Color.WHITE
					_spin_disc_material.albedo_color = Color(spin_col.r, spin_col.g, spin_col.b, spin_col.a * spin_alpha)
				else:
					_spin_disc_mesh.visible = false
			elif not is_spin_charge and trails_enabled:
				var thrust_alpha: float = CombatMotionCurves.calculate_slash_alpha(t_spin)
				var thrust_col: Color = _config.slash_trail_color if _config != null else Color.WHITE
				_update_combo_sword_trail_and_arc(_attack_3_profile, t_spin, thrust_alpha, thrust_col, Vector3(0.0, 0.55, 0.55), Vector3.ZERO, Vector3(0.95, 1.0, 1.45))
			if not _grass_reaction_triggered_in_current_swing and t_spin >= 0.15:
				_grass_reaction_triggered_in_current_swing = true
				if _is_ground_impact_vfx_enabled() and detect_ground_surface_type() == "grass":
					if is_spin_charge:
						emit_grass_spin_swirl(Vector3(0.0, 0.15, 0.0))
						trigger_grass_wind_gust(Vector3(0.0, 0.02, 0.0), 3.0, 0.32, 0.80)
					else:
						emit_grass_slash(Vector3(0.0, 0.22, 0.55), Vector3(0.0, 0.25, 1.0))
						trigger_grass_wind_gust(Vector3(0.0, 0.02, 0.55), 1.8, 0.24, 0.65)
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				if is_spin_charge:
					_slash_effect_mesh.position = Vector3(0.0, 0.04, 0.0)
					_slash_effect_mesh.scale = Vector3(1.55, 1.0, 1.55)
				else:
					_slash_effect_mesh.position = Vector3(0.0, 0.04, 0.70)
					_slash_effect_mesh.scale = Vector3(0.95, 1.0, 1.45)
				_slash_effect_material.albedo_color = Color(1.0, 0.78, 0.20, 0.28)

		CharacterVisualConfig.STATE_DASH:
			if not has_native_anim:
				_character_root.rotation.x = 0.20
			elif _sword_pivot != null:
				_sword_pivot.rotation = Vector3.ZERO
			if not _sfx_triggered_in_current_swing:
				_sfx_triggered_in_current_swing = true
				trigger_combat_squash(Vector3(0.92, 0.96, 1.12), 0.12)
				play_combat_sfx("swing_light")
			if not _grass_reaction_triggered_in_current_swing:
				_grass_reaction_triggered_in_current_swing = true
				if _is_ground_impact_vfx_enabled() and detect_ground_surface_type() == "grass":
					trigger_grass_wind_gust(Vector3.ZERO, 1.1, 0.18, 0.40)

		CharacterVisualConfig.STATE_CHARGING:
			_apply_charge_stance_and_vfx(stepped_time, false, has_native_anim)
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_mesh.position = Vector3(0.0, 0.04, 0.0)
				var pulse: float = 0.72 + (sin(stepped_time * 8.0) * 0.08)
				_slash_effect_mesh.scale = Vector3(pulse, 1.0, pulse)
				_slash_effect_material.albedo_color = Color(0.55, 0.38, 1.0, 0.36)

		CharacterVisualConfig.STATE_CHARGE_READY:
			_apply_charge_stance_and_vfx(stepped_time, true, has_native_anim)
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_mesh.position = Vector3(0.0, 0.04, 0.0)
				_slash_effect_mesh.scale = Vector3(1.10, 1.0, 1.10)
				_slash_effect_material.albedo_color = Color(1.0, 0.92, 0.45, 0.40)

	# Almacenar última pose para amortiguación inercial hacia IDLE
	if CharacterVisualCore.is_combat_state(state_name):
		_last_root_rot = _character_root.rotation
		if _right_arm_node != null:
			_last_r_arm_rot = _right_arm_node.rotation
		if _left_arm_node != null:
			_last_l_arm_rot = _left_arm_node.rotation
		if _sword_pivot != null:
			_last_sword_rot = _sword_pivot.rotation


func set_charge_move_speed(speed_mps: float) -> void:
	_charge_move_speed = maxf(0.0, speed_mps)


func get_charge_move_speed() -> float:
	return _charge_move_speed


func _apply_charge_stance_and_vfx(stepped_time: float, is_ready: bool, has_native_anim: bool) -> void:
	if _character_root == null:
		return

	if not has_native_anim:
		var back_deg: float = _config.charge_pose_arm_back_deg if _config != null else 55.0
		var back_rad: float = deg_to_rad(back_deg)
		var r_arm_rot := Vector3(deg_to_rad(-35.0), -back_rad, deg_to_rad(18.0))
		var l_arm_rot := Vector3(deg_to_rad(-45.0), deg_to_rad(25.0), deg_to_rad(-15.0))
		_character_root.rotation.y = deg_to_rad(-28.0)
		_character_root.rotation.x = deg_to_rad(8.0)
		if _right_arm_node != null:
			_right_arm_node.rotation = r_arm_rot
		if _left_arm_node != null:
			_left_arm_node.rotation = l_arm_rot
		if _sword_pivot != null:
			_sword_pivot.rotation = Vector3(deg_to_rad(15.0), 0.0, deg_to_rad(-25.0))
		_apply_mixamo_arm_bone_overrides(r_arm_rot, l_arm_rot)

	if is_ready:
		var shake_amp: float = _config.charge_ready_shake_amp if _config != null else 0.025
		_character_root.position.x = sin(stepped_time * 42.0) * shake_amp
		_character_root.position.z = cos(stepped_time * 37.0) * shake_amp

	if _charge_vfx_root == null:
		return
	var vfx_enabled: bool = (_config == null or _config.charge_vfx_enabled)
	if not vfx_enabled:
		_charge_vfx_root.visible = false
		return

	_charge_vfx_root.visible = true
	var base_col: Color = _config.charge_vfx_color if _config != null else Color.WHITE
	var max_r: float = _config.charge_sphere_max_radius if _config != null else 0.22
	var progress_val: float = 1.0 if is_ready else _charge_progress
	var sphere_r: float = CombatMotionCurves.calculate_charge_sphere_radius(progress_val, stepped_time, max_r, is_ready)

	if _charge_sphere_mesh != null:
		_charge_sphere_mesh.scale = Vector3.ONE * sphere_r
	if _charge_sphere_material != null:
		var sphere_alpha: float = base_col.a * (1.0 if is_ready else lerpf(0.45, 0.95, progress_val))
		_charge_sphere_material.albedo_color = Color(base_col.r, base_col.g, base_col.b, sphere_alpha)

	var line_count: int = _config.charge_kinetic_line_count if _config != null else 12
	_rebuild_charge_kinetic_lines(line_count)
	var outer_r: float = _config.charge_kinetic_outer_radius if _config != null else 0.85
	var k_speed: float = _config.charge_kinetic_speed if _config != null else 2.6

	for i in range(_charge_kinetic_lines.size()):
		var line_mesh: MeshInstance3D = _charge_kinetic_lines[i]
		var line_mat: StandardMaterial3D = _charge_kinetic_materials[i]
		var sample: Dictionary = CombatMotionCurves.calculate_kinetic_line_sample(i, _charge_kinetic_lines.size(), stepped_time, k_speed, outer_r)
		var dir: Vector3 = sample["direction"] as Vector3
		var dist: float = float(sample["distance"])
		var l_alpha: float = float(sample["alpha"])
		var l_len: float = float(sample["length"])
		line_mesh.position = dir * dist
		var up_ref: Vector3 = Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT
		line_mesh.basis = Basis.looking_at(-dir, up_ref)
		line_mesh.scale = Vector3(1.0, 1.0, l_len)
		line_mat.albedo_color = Color(base_col.r, base_col.g, base_col.b, base_col.a * l_alpha)


func _sync_mixamo_hand_socket_to_skeleton(in_combat_pose: bool) -> void:
	if _right_hand_bone_attachment != null:
		return
	if _rig_family != WeaponGripProfile.RIG_MIXAMO or _right_arm_node == null:
		return
	if in_combat_pose:
		# En ataques: anclar el driver al hombro (-0.18, 0.56, 0.04) para ejecutar las trayectorias
		# calibradas de AttackPoseProfile con precisión frontal 1:1.
		_right_arm_node.position = Vector3(-0.18, 0.56, 0.04)
		if _right_hand_socket != null and _weapon_grip_profile != null:
			_right_hand_socket.position = _weapon_grip_profile.socket_local_position
			_right_hand_socket.rotation_degrees = _weapon_grip_profile.socket_local_rotation_deg
		return

	# En locomoción (Walk, Run, Idle, Jump): la espada sigue directamente la posición y balanceo reales
	# del hueso mixamorig_RightHand del Skeleton3D para que al caminar/saltar se mueva de forma natural
	# con la mano de la animación original sin quedar flotando ni hacer ataques en el aire.
	if _mixamo_skeleton != null and _mixamo_right_hand_bone_idx != -1 and _character_root != null:
		var bone_pose_in_skel: Transform3D = _mixamo_skeleton.get_bone_global_pose(_mixamo_right_hand_bone_idx)
		var skel_to_char := Transform3D.IDENTITY
		var curr: Node = _mixamo_skeleton
		while curr != null and curr != _character_root:
			if curr is Node3D:
				skel_to_char = (curr as Node3D).transform * skel_to_char
			curr = curr.get_parent()
		var hand_in_char: Transform3D = skel_to_char * bone_pose_in_skel
		_right_arm_node.position = hand_in_char.origin
		# Si en Durazno_Walking los brazos están en postura relajada pero las piernas oscilan,
		# añadir el ligero balanceo natural de contramarcha para acompañar la mano:
		if _last_combat_state == CharacterVisualConfig.STATE_WALK or _last_combat_state == CharacterVisualConfig.STATE_RUN:
			var r_leg_idx: int = _mixamo_skeleton.find_bone("mixamorig_RightUpLeg")
			if r_leg_idx != -1:
				var leg_euler: Vector3 = _mixamo_skeleton.get_bone_pose_rotation(r_leg_idx).get_euler()
				_right_arm_node.position.z += sin(leg_euler.x) * 0.06
				_right_arm_node.position.y += absf(cos(leg_euler.x)) * 0.015
		if _right_hand_socket != null and _weapon_grip_profile != null:
			_right_hand_socket.position = Vector3(0.0, -0.02, 0.04)
			_right_hand_socket.rotation_degrees = _weapon_grip_profile.socket_local_rotation_deg


func _reset_mixamo_arm_bone_overrides() -> void:
	if _mixamo_skeleton == null or not _mixamo_has_idle_quats:
		return
	# CRÍTICO: Solo restaurar la rotación de los huesos del brazo una única vez al salir de un estado de combate.
	# Si se sobreescribiera en cada frame de WALK / RUN / JUMP_FALL, bloquearía los brazos del clip original Mixamo.
	if not _mixamo_arm_override_active:
		return
	_mixamo_arm_override_active = false
	if _mixamo_right_arm_bone_idx != -1:
		_mixamo_skeleton.set_bone_pose_rotation(_mixamo_right_arm_bone_idx, _mixamo_r_arm_idle_quat)
	if _mixamo_left_arm_bone_idx != -1:
		_mixamo_skeleton.set_bone_pose_rotation(_mixamo_left_arm_bone_idx, _mixamo_l_arm_idle_quat)
	if _mixamo_spine_bone_idx != -1:
		_mixamo_skeleton.set_bone_pose_rotation(_mixamo_spine_bone_idx, _mixamo_spine_idle_quat)
	if _mixamo_spine1_bone_idx != -1:
		_mixamo_skeleton.set_bone_pose_rotation(_mixamo_spine1_bone_idx, _mixamo_spine1_idle_quat)
	if _mixamo_right_forearm_bone_idx != -1:
		_mixamo_skeleton.set_bone_pose_rotation(_mixamo_right_forearm_bone_idx, _mixamo_r_forearm_idle_quat)
	if _mixamo_left_forearm_bone_idx != -1:
		_mixamo_skeleton.set_bone_pose_rotation(_mixamo_left_forearm_bone_idx, _mixamo_l_forearm_idle_quat)


func _apply_mixamo_arm_bone_overrides(
	r_arm_rad: Vector3,
	l_arm_rad: Vector3,
	torso_rad: Vector3 = Vector3.ZERO,
	r_forearm_rad: Vector3 = Vector3.ZERO,
	l_forearm_rad: Vector3 = Vector3.ZERO
) -> void:
	if _mixamo_skeleton == null:
		return
	if not _mixamo_has_idle_quats:
		if _mixamo_right_arm_bone_idx != -1:
			_mixamo_r_arm_idle_quat = _mixamo_skeleton.get_bone_pose_rotation(_mixamo_right_arm_bone_idx)
		if _mixamo_left_arm_bone_idx != -1:
			_mixamo_l_arm_idle_quat = _mixamo_skeleton.get_bone_pose_rotation(_mixamo_left_arm_bone_idx)
		if _mixamo_spine_bone_idx != -1:
			_mixamo_spine_idle_quat = _mixamo_skeleton.get_bone_pose_rotation(_mixamo_spine_bone_idx)
		if _mixamo_spine1_bone_idx != -1:
			_mixamo_spine1_idle_quat = _mixamo_skeleton.get_bone_pose_rotation(_mixamo_spine1_bone_idx)
		if _mixamo_right_forearm_bone_idx != -1:
			_mixamo_r_forearm_idle_quat = _mixamo_skeleton.get_bone_pose_rotation(_mixamo_right_forearm_bone_idx)
		if _mixamo_left_forearm_bone_idx != -1:
			_mixamo_l_forearm_idle_quat = _mixamo_skeleton.get_bone_pose_rotation(_mixamo_left_forearm_bone_idx)
		_mixamo_has_idle_quats = true

	_mixamo_arm_override_active = true
	if _mixamo_right_arm_bone_idx != -1:
		var delta_r := Quaternion.from_euler(r_arm_rad)
		_mixamo_skeleton.set_bone_pose_rotation(_mixamo_right_arm_bone_idx, _mixamo_r_arm_idle_quat * delta_r)
	if _mixamo_left_arm_bone_idx != -1:
		var delta_l := Quaternion.from_euler(l_arm_rad)
		_mixamo_skeleton.set_bone_pose_rotation(_mixamo_left_arm_bone_idx, _mixamo_l_arm_idle_quat * delta_l)
	if _mixamo_right_forearm_bone_idx != -1 and r_forearm_rad.length_squared() > 0.00001:
		_mixamo_skeleton.set_bone_pose_rotation(_mixamo_right_forearm_bone_idx, _mixamo_r_forearm_idle_quat * Quaternion.from_euler(r_forearm_rad))
	if _mixamo_left_forearm_bone_idx != -1 and l_forearm_rad.length_squared() > 0.00001:
		_mixamo_skeleton.set_bone_pose_rotation(_mixamo_left_forearm_bone_idx, _mixamo_l_forearm_idle_quat * Quaternion.from_euler(l_forearm_rad))
	if torso_rad.length_squared() > 0.00001:
		var half_torso := Quaternion.from_euler(torso_rad * 0.5)
		if _mixamo_spine_bone_idx != -1:
			_mixamo_skeleton.set_bone_pose_rotation(_mixamo_spine_bone_idx, _mixamo_spine_idle_quat * half_torso)
		if _mixamo_spine1_bone_idx != -1:
			_mixamo_skeleton.set_bone_pose_rotation(_mixamo_spine1_bone_idx, _mixamo_spine1_idle_quat * half_torso)


func _align_sword_pivot_to_character_basis(target_basis_in_char: Basis) -> void:
	if _sword_pivot == null or _character_root == null:
		return
	var parent_basis := Basis.IDENTITY
	if _right_hand_bone_attachment != null and _sword_pivot.get_parent() == _right_hand_bone_attachment and _mixamo_skeleton != null and _mixamo_right_hand_bone_idx != -1:
		var skel_to_char := Basis.IDENTITY
		var curr: Node = _mixamo_skeleton
		while curr != null and curr != _character_root:
			if curr is Node3D:
				skel_to_char = (curr as Node3D).transform.basis * skel_to_char
			curr = curr.get_parent()
		var hand_bone_basis: Basis = _mixamo_skeleton.get_bone_global_pose(_mixamo_right_hand_bone_idx).basis
		parent_basis = (skel_to_char * hand_bone_basis * _right_hand_bone_attachment.transform.basis).orthonormalized()
	else:
		var curr_p: Node = _sword_pivot.get_parent()
		while curr_p != null and curr_p != _character_root:
			if curr_p is Node3D:
				parent_basis = (curr_p as Node3D).transform.basis * parent_basis
			curr_p = curr_p.get_parent()
		parent_basis = parent_basis.orthonormalized()

	_sword_pivot.basis = (parent_basis.inverse() * target_basis_in_char.orthonormalized()).orthonormalized()


func _aim_mixamo_right_arm_in_character_space(desired_dir_in_char: Vector3) -> void:
	if _mixamo_skeleton == null or _mixamo_right_arm_bone_idx == -1 or _character_root == null:
		return
	if desired_dir_in_char.length_squared() < 0.0001:
		return
	var skel_to_char := Basis.IDENTITY
	var curr: Node = _mixamo_skeleton
	while curr != null and curr != _character_root:
		if curr is Node3D:
			skel_to_char = (curr as Node3D).transform.basis * skel_to_char
		curr = curr.get_parent()

	var parent_idx: int = _mixamo_skeleton.get_bone_parent(_mixamo_right_arm_bone_idx)
	var parent_basis_in_skel := Basis.IDENTITY
	if parent_idx != -1:
		parent_basis_in_skel = _mixamo_skeleton.get_bone_global_pose(parent_idx).basis
	var parent_basis_in_char: Basis = (skel_to_char * parent_basis_in_skel).orthonormalized()

	var arm_rest_axis := Vector3(0.0, 1.0, 0.0)
	if _mixamo_right_forearm_bone_idx != -1:
		var forearm_orig: Vector3 = _mixamo_skeleton.get_bone_rest(_mixamo_right_forearm_bone_idx).origin
		if forearm_orig.length_squared() > 0.0001:
			arm_rest_axis = forearm_orig.normalized()

	var arm_rest_basis: Basis = _mixamo_skeleton.get_bone_rest(_mixamo_right_arm_bone_idx).basis.orthonormalized()
	var cur_dir_in_parent: Vector3 = (arm_rest_basis * arm_rest_axis).normalized()
	var desired_dir_in_parent: Vector3 = (parent_basis_in_char.inverse() * desired_dir_in_char.normalized()).normalized()
	var aim_quat := Quaternion(cur_dir_in_parent, desired_dir_in_parent)
	var rest_quat: Quaternion = arm_rest_basis.get_rotation_quaternion()
	_mixamo_skeleton.set_bone_pose_rotation(_mixamo_right_arm_bone_idx, (aim_quat * rest_quat).normalized())


func _uses_directional_arc_trail() -> bool:
	return _weapon_visual_profile != null and _weapon_visual_profile.use_directional_arc_trail


func _is_ground_impact_vfx_enabled() -> bool:
	return _weapon_visual_profile == null or _weapon_visual_profile.enable_ground_impact_vfx


func _update_combo_sword_trail_and_arc(
	profile: AttackPoseProfile,
	normalized_t: float,
	slash_alpha: float,
	trail_color: Color,
	arc_pos: Vector3,
	arc_rot: Vector3,
	arc_scale: Vector3
) -> void:
	var use_arc: bool = _uses_directional_arc_trail()
	var active_window: bool = profile != null and profile.is_trail_active(normalized_t)
	if _slash_arc_mesh != null and _slash_arc_material != null and slash_alpha > 0.01:
		_slash_arc_mesh.visible = true
		_slash_arc_mesh.position = arc_pos
		_slash_arc_mesh.rotation = arc_rot
		_slash_arc_mesh.scale = arc_scale * (0.80 if use_arc else 1.0)
		var arc_vis_alpha: float = (trail_color.a * slash_alpha) if (use_arc or _sword_ribbon_trail_mesh == null) else 0.0
		var arc_col := Color.WHITE if use_arc else trail_color
		_slash_arc_material.albedo_color = Color(arc_col.r, arc_col.g, arc_col.b, arc_vis_alpha)

	if use_arc:
		if _sword_ribbon_trail_mesh != null:
			_sword_ribbon_trail_mesh.visible = false
		return

	if _trail_buffer == null or _sword_ribbon_trail_mesh == null or _sword_ribbon_trail_material == null:
		return

	if active_window:
		var base_pos := get_sword_blade_base_in_visual_pivot()
		var tip_pos := get_sword_blade_tip_in_visual_pivot()
		# Si es la primera muestra de la ventana activa, sembrar una muestra inicial ligeramente desplazada
		# para que la cinta sea renderizable desde el primer frame activo.
		if _trail_buffer.get_sample_count() == 0:
			var seed_dir: Vector3 = (tip_pos - base_pos) * 0.05
			_trail_buffer.push_sample(base_pos - seed_dir, tip_pos - seed_dir, maxf(0.0, normalized_t - 0.01))
		_trail_buffer.push_sample(base_pos, tip_pos, normalized_t)
	else:
		_trail_buffer.step_fast_fade(0.35)

	if _trail_buffer.has_renderable_ribbon() and slash_alpha > 0.01:
		var ribbon_data: Dictionary = _trail_buffer.build_ribbon_arrays(trail_color, slash_alpha)
		var verts := ribbon_data["vertices"] as PackedVector3Array
		if verts.size() >= 4:
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = verts
			arr[Mesh.ARRAY_TEX_UV] = ribbon_data["uvs"]
			arr[Mesh.ARRAY_COLOR] = ribbon_data["colors"]
			arr[Mesh.ARRAY_INDEX] = ribbon_data["indices"]
			var arr_mesh := ArrayMesh.new()
			arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			_sword_ribbon_trail_mesh.mesh = arr_mesh
			_sword_ribbon_trail_material.albedo_color = Color.WHITE
			_sword_ribbon_trail_mesh.visible = true
	else:
		_sword_ribbon_trail_mesh.visible = false


func _build_blob_shadow_and_raycast(parent_body: Node3D) -> void:
	if parent_body == null:
		return

	_ground_raycast = RayCast3D.new()
	_ground_raycast.name = "GroundShadowRayCast"
	_ground_raycast.position = Vector3(0.0, 0.5, 0.0)
	_ground_raycast.target_position = Vector3(0.0, -10.0, 0.0)
	_ground_raycast.enabled = true
	parent_body.add_child(_ground_raycast)

	_blob_shadow_mesh = MeshInstance3D.new()
	_blob_shadow_mesh.name = "BlobShadow"
	_blob_shadow_mesh.position = Vector3(0.0, _config.shadow_ground_offset, 0.0)

	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.42
	cylinder.bottom_radius = 0.42
	cylinder.height = 0.01
	cylinder.radial_segments = 12

	_blob_shadow_material = StandardMaterial3D.new()
	_blob_shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_blob_shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blob_shadow_material.render_priority = 1
	_blob_shadow_material.albedo_color = Color(0.02, 0.02, 0.05, _config.max_shadow_alpha)
	cylinder.material = _blob_shadow_material

	_blob_shadow_mesh.mesh = cylinder
	_blob_shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blob_shadow_mesh.visible = (_config != null and _config.blob_shadow_enabled)
	parent_body.add_child(_blob_shadow_mesh)
