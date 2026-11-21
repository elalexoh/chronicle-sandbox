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
var _silhouette_shader: Shader
var _silhouette_material: ShaderMaterial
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
var _mixamo_r_arm_idle_quat: Quaternion = Quaternion.IDENTITY
var _mixamo_l_arm_idle_quat: Quaternion = Quaternion.IDENTITY
var _mixamo_has_idle_quats: bool = false
var _mixamo_arm_override_active: bool = false
var _trail_buffer: SwordTrailBufferCore
var _sword_ribbon_trail_mesh: MeshInstance3D
var _sword_ribbon_trail_material: StandardMaterial3D
var _editor_top_anim_player: AnimationPlayer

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


func get_slash_effect_mesh() -> MeshInstance3D:
	return _slash_effect_mesh


func get_right_arm_node() -> Node3D:
	return _right_arm_node


func get_left_arm_node() -> Node3D:
	return _left_arm_node


func get_sword_pivot() -> Node3D:
	return _sword_pivot


func get_sword_model_instance() -> Node3D:
	if _sword_pivot != null:
		return _sword_pivot.get_node_or_null("ExecutionerPSXWeapon") as Node3D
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
		# En ExecutionerPSXWeapon (scale 0.0022, rot (65, -90, 0)), la hoja se extiende a lo largo de +X local (300 unidades * 0.0022 ≈ 0.66m)
		var local_tip_x: float = (tip_len / 0.0022)
		var pt_in_pivot: Vector3 = wep.transform * Vector3(local_tip_x, 0.0, 0.0)
		return _transform_sword_point_to_visual_pivot(pt_in_pivot)
	return _transform_sword_point_to_visual_pivot(Vector3(0.0, 0.28, tip_len))


func _transform_sword_point_to_visual_pivot(point_in_sword_pivot: Vector3) -> Vector3:
	if _sword_pivot == null:
		return point_in_sword_pivot
	var xform := Transform3D.IDENTITY
	var curr: Node = _sword_pivot
	while curr != null and curr != _visual_pivot:
		if curr is Node3D:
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


func _clear_visual_rig_nodes() -> void:
	if _visual_pivot != null:
		for child in _visual_pivot.get_children():
			_visual_pivot.remove_child(child)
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
	_sword_blade_mesh = null
	_shield_mesh = null
	_helm_crest_mesh = null
	_slash_arc_mesh = null
	_sword_ribbon_trail_mesh = null
	_sword_ribbon_trail_material = null
	_spin_disc_mesh = null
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
	if _config != null:
		_config.model_resource_path = new_model_path
	_build_character_rig()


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
					var cur_pos: float = _anim_player.current_animation_position
					var anim_len: float = maxf(0.01, _anim_player.current_animation_length)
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
		_:
			_right_arm_pivot.rotation = Vector3.ZERO
			_left_arm_pivot.rotation = Vector3.ZERO


func apply_blob_shadow(world_y: float, scale_factor: float, alpha: float) -> void:
	if _silhouette_material != null:
		var root_y: float = _character_root.global_position.y if (_character_root != null and _character_root.is_inside_tree()) else world_y
		_silhouette_material.set_shader_parameter("character_root_y", root_y)

	if _blob_shadow_mesh == null:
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


func _has_native_attack_anim(_state_name: String) -> bool:
	# Estandarización 1:1: Todos los personajes jugables utilizan el sistema procedural
	# de combo de 3 golpes y Jump Attack de espada con curvas whip y estelas de corte
	return false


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
			# Para ataques terrestres: mantener la pose de reposo suavemente sin congelar en carrera
			var idle_clip := _resolve_clip_name(CharacterVisualConfig.STATE_IDLE)
			if idle_clip != "" and _anim_player.has_animation(idle_clip):
				if _anim_player.current_animation != idle_clip:
					_anim_player.play(idle_clip, blend_time)
			else:
				if _anim_player.is_playing() or _anim_player.current_animation != "":
					_anim_player.stop()
		return

	if _anim_player.current_animation != clip_name or not _anim_player.is_playing():
		var eff_blend: float = blend_time if (_visual_pivot != null and _visual_pivot.is_inside_tree() and not Engine.is_editor_hint()) else 0.0
		_anim_player.play(clip_name, eff_blend)

	var target_speed: float = 1.0
	var is_durazno_model: bool = _config != null and _config.model_resource_path.to_lower().contains("durazno")
	match state_name:
		CharacterVisualConfig.STATE_WALK:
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
			target_speed = 1.0
	_anim_player.speed_scale = target_speed

	var anim := _anim_player.get_animation(clip_name)
	if anim != null and anim.length > 0.0:
		var attack_duration: float = _get_attack_duration_sec(state_name)
		if attack_duration > 0.0 and _has_native_attack_anim(state_name):
			var progress: float = clampf(stepped_time / attack_duration, 0.0, 1.0)
			_anim_player.seek(progress * anim.length, true)
		elif state_name == CharacterVisualConfig.STATE_WALK or state_name == CharacterVisualConfig.STATE_RUN:
			if _visual_pivot == null or not _visual_pivot.is_inside_tree() or Engine.is_editor_hint():
				var seek_pos: float = fmod(stepped_time * target_speed, anim.length)
				_anim_player.seek(seek_pos, true)
		elif state_name == CharacterVisualConfig.STATE_LANDING:
			if _visual_pivot == null or not _visual_pivot.is_inside_tree() or Engine.is_editor_hint():
				_anim_player.seek(clampf(stepped_time * target_speed, 0.0, anim.length), true)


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
			var fc: int = c_cfg.charge_attack_total_frames if c_cfg != null else 36
			return float(maxi(1, fc)) / tick_rate
		CharacterVisualConfig.STATE_JUMP_ATTACK:
			return 24.0 / tick_rate
		_:
			return -1.0


func _resolve_clip_name(state_name: String) -> String:
	if _anim_player == null:
		return ""
	var list := _anim_player.get_animation_list()
	if list.is_empty():
		return ""

	var candidates: Array[String] = []
	match state_name:
		CharacterVisualConfig.STATE_WALK:
			candidates = ["Durazno_Walking", "Dwarf_Walk", "Walking_A", "walk", "Walk", "Running_A", "run", "Run"]
		CharacterVisualConfig.STATE_RUN:
			candidates = ["Durazno_Walking", "Dwarf_Walk", "Running_A", "Walking_A", "walk", "Walk", "run", "Run", "sprint"]
		CharacterVisualConfig.STATE_JUMP_FALL:
			candidates = ["Durazno_Jump", "Annia_Jump", "Jump", "Jumping", "Jump_Idle", "jump", "fall", "Fall"]
		CharacterVisualConfig.STATE_LANDING:
			candidates = ["Durazno_Land", "Annia_Land", "Land", "land", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_JUMP_ATTACK:
			candidates = ["Durazno_Jump", "Annia_Jump", "Jump", "Jumping", "Jump_Idle", "jump", "fall", "Fall"]
		CharacterVisualConfig.STATE_CASTING_STANCE:
			candidates = ["Spellcast_Long", "Spellcasting", "crouch", "Crouch", "Durazno_Idle", "Dwarf_Idle", "idle", "Idle", "Idle_A"]
		CharacterVisualConfig.STATE_CHARGING, CharacterVisualConfig.STATE_CHARGE_READY:
			candidates = ["Block", "2H_Melee_Idle", "crouch", "Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_ATTACK_1:
			candidates = ["Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_ATTACK_2:
			candidates = ["Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_ATTACK_3:
			candidates = ["Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		CharacterVisualConfig.STATE_CHARGE_ATTACK:
			candidates = ["Durazno_Idle", "Dwarf_Idle", "Idle", "idle", "Idle_A"]
		_:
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


func _build_character_rig() -> void:
	if _visual_pivot == null:
		return

	# Idempotencia absoluta: eliminar cualquier rig o espada residual previa en _visual_pivot
	_clear_visual_rig_nodes()

	_character_root = Node3D.new()
	_character_root.name = "ClavatCharacterModel"
	_visual_pivot.add_child(_character_root)

	var model_path: String = _config.model_resource_path
	var is_durazno_cfg: bool = model_path.to_lower().contains("durazno")
	if is_durazno_cfg and ResourceLoader.exists(_config.durazno_walk_animation_path):
		model_path = _config.durazno_walk_animation_path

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
					_model_instance.scale = Vector3(0.55, 0.55, 0.55)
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
	if _anim_player == null or _config == null:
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
		if orig_mixamo_clip != null and _is_valid_skeletal_locomotion_clip(orig_mixamo_clip):
			_inject_cloned_animation(_anim_player, "Durazno_Walking", orig_mixamo_clip, Animation.LOOP_LINEAR)
			_inject_cloned_animation(_anim_player, "Walk", orig_mixamo_clip, Animation.LOOP_LINEAR)
		elif ResourceLoader.exists(_config.durazno_walk_animation_path):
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

	var lib: AnimationLibrary = null
	if target_ap.has_animation_library(""):
		lib = target_ap.get_animation_library("")
	else:
		lib = AnimationLibrary.new()
		target_ap.add_animation_library("", lib)

	if lib.has_animation(anim_name):
		lib.remove_animation(anim_name)
	lib.add_animation(anim_name, cloned)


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
			"clip": "Attack_1",
			"state": CharacterVisualConfig.STATE_ATTACK_1,
			"profile": get_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_1)
		},
		{
			"clip": "Attack_2",
			"state": CharacterVisualConfig.STATE_ATTACK_2,
			"profile": get_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_2)
		},
		{
			"clip": "Attack_3",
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
			var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr, NodePath(str(p_torso)))
			anim.rotation_track_insert_key(tr, 0.0, Quaternion.IDENTITY)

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
	if cur_anim == "Attack_1" or cur_anim == "Attack_2" or cur_anim == "Attack_3":
		var anim_len: float = maxf(0.01, active_ap.current_animation_length)
		var norm_t: float = clampf(active_ap.current_animation_position / anim_len, 0.0, 1.0)
		var st_name: String = CharacterVisualConfig.STATE_ATTACK_1
		if cur_anim == "Attack_2":
			st_name = CharacterVisualConfig.STATE_ATTACK_2
		elif cur_anim == "Attack_3":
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

	var delta_local_y: float = (idle_foot_y - ref_foot_y) / skel_scale_y
	for t in range(clip.get_track_count()):
		if clip.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		if not String(clip.track_get_path(t)).to_lower().contains("hips"):
			continue
		for k in range(clip.track_get_key_count(t)):
			var v := clip.track_get_key_value(t, k) as Vector3
			clip.track_set_key_value(t, k, Vector3(v.x, v.y + delta_local_y, v.z))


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
				var shader_mat := ShaderMaterial.new()
				shader_mat.shader = _retro_shader
				shader_mat.set_shader_parameter("color_steps", 32.0)

				var assigned_tex: Texture2D = null
				var assigned_color := Color.WHITE
				if orig_mat is BaseMaterial3D:
					var base_mat := orig_mat as BaseMaterial3D
					assigned_tex = base_mat.albedo_texture
					assigned_color = base_mat.albedo_color

				var is_kaykit_model: bool = (_config != null and _config.model_resource_path.contains("kaykit"))
				var is_mixamo_model: bool = (_config != null and (_config.model_resource_path.to_lower().contains("annia") or _config.model_resource_path.to_lower().contains("mixamo")))
				var is_durazno_model: bool = (_config != null and _config.model_resource_path.to_lower().contains("durazno"))
				if assigned_tex == null and is_durazno_model:
					var m_name: String = (orig_mat.resource_name if orig_mat != null else "").to_lower()
					var node_name: String = node.name.to_lower()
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
	var skeleton := target_root.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton != null:
		# Purgar cualquier BoneAttachment3D o espada vieja residual que pudiera existir dentro del Skeleton3D
		for skel_child in skeleton.get_children():
			if skel_child is BoneAttachment3D or String(skel_child.name).contains("HandSocket") or String(skel_child.name).contains("Sword"):
				skeleton.remove_child(skel_child)
				skel_child.free()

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


func _build_sword_and_shield_meshes() -> void:
	if _right_hand_socket != null:
		_sword_pivot = Node3D.new()
		_sword_pivot.name = "ClavatSwordPivot"
		_right_hand_socket.add_child(_sword_pivot)

		var psx_weapon_path := "res://assets/models/weapon/Executioner/1C.WEP.gltf"
		if ResourceLoader.exists(psx_weapon_path):
			var packed_weapon := load(psx_weapon_path) as PackedScene
			if packed_weapon != null:
				var weapon_inst := packed_weapon.instantiate() as Node3D
				weapon_inst.name = "ExecutionerPSXWeapon"
				weapon_inst.scale = Vector3.ONE * 0.0022
				weapon_inst.position = Vector3(0.0, 0.04, 0.08)
				weapon_inst.rotation_degrees = Vector3(65.0, -90.0, 0.0)
				_apply_pixel_filter_to_materials(weapon_inst)
				_sword_pivot.add_child(weapon_inst)
				_sword_blade_mesh = null

		if _sword_pivot.get_child_count() == 0:
			_build_fallback_procedural_sword()

	## Escudo retirado a petición de diseño para estilo libre de espadachín
	_shield_mesh = null

	_build_helm_crest_mesh()
	_build_slash_effect_arc()
	_build_sword_trail_meshes()
	_build_sparks_particles()
	_build_grass_particles()
	_build_ground_impact_mesh()
	_build_wind_gust_components()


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


func trigger_impact_shake(amplitude: float = 0.04, duration: float = 0.06) -> void:
	if _character_root != null and _character_root.is_inside_tree():
		var vp := _character_root.get_viewport()
		if vp != null:
			var cam := vp.get_camera_3d()
			if cam != null:
				var tween := cam.create_tween()
				var orig_h: float = cam.h_offset
				var orig_v: float = cam.v_offset
				tween.tween_property(cam, "h_offset", orig_h + amplitude * 0.5, duration * 0.3)
				tween.tween_property(cam, "v_offset", orig_v - amplitude, duration * 0.3)
				tween.tween_property(cam, "h_offset", orig_h, duration * 0.4)
				tween.tween_property(cam, "v_offset", orig_v, duration * 0.4)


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
		if CharacterVisualCore.is_combat_state(_last_combat_state) and state_name == CharacterVisualConfig.STATE_IDLE:
			_is_recovering = true
		else:
			_is_recovering = false
		if _trail_buffer != null:
			_trail_buffer.clear()
		_last_combat_state = state_name

	var has_native_anim: bool = (_anim_player != null and _has_native_attack_anim(state_name))
	_character_root.rotation.y = 0.0
	_character_root.rotation.x = 0.0
	_character_root.rotation.z = 0.0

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
	var is_combat_or_recovering: bool = CharacterVisualCore.is_combat_state(state_name) or (_is_recovering and state_name == CharacterVisualConfig.STATE_IDLE and stepped_time < 0.0833)
	_sync_mixamo_hand_socket_to_skeleton(is_combat_or_recovering)

	match state_name:
		CharacterVisualConfig.STATE_IDLE:
			if _is_recovering and stepped_time < 0.0833:
				var blend: float = clampf(stepped_time / 0.0833, 0.0, 1.0)
				var ease_w: float = (1.0 - blend) * (1.0 - blend)
				_character_root.rotation = _last_root_rot * ease_w
				if _right_arm_node != null:
					_right_arm_node.rotation = _last_r_arm_rot * ease_w
				if _left_arm_node != null:
					_left_arm_node.rotation = _last_l_arm_rot * ease_w
				if _sword_pivot != null:
					_sword_pivot.rotation = _last_sword_rot * ease_w
				_apply_mixamo_arm_bone_overrides(_last_r_arm_rot * ease_w, _last_l_arm_rot * ease_w)
			else:
				_is_recovering = false

		CharacterVisualConfig.STATE_ATTACK_1:
			var dur1: float = _get_attack_duration_sec(state_name)
			var t1: float = clampf(stepped_time / dur1, 0.0, 1.0)
			var prof1 := get_attack_pose_profile(state_name)
			var pose1: Dictionary = prof1.evaluate_pose_radians(t1)
			if not has_native_anim:
				_character_root.rotation = pose1["torso_rad"] as Vector3
				if _right_arm_node != null:
					_right_arm_node.rotation = pose1["right_arm_rad"] as Vector3
				if _left_arm_node != null:
					_left_arm_node.rotation = pose1["left_arm_rad"] as Vector3
				if _sword_pivot != null:
					_sword_pivot.rotation = pose1["sword_rad"] as Vector3
				_apply_mixamo_arm_bone_overrides(pose1["right_arm_rad"] as Vector3, pose1["left_arm_rad"] as Vector3)
			if trails_enabled:
				var alpha1: float = CombatMotionCurves.calculate_slash_alpha(t1)
				var base_col1: Color = _config.slash_trail_color if _config != null else Color.WHITE
				_update_combo_sword_trail_and_arc(prof1, t1, alpha1, base_col1, Vector3(0.0, 0.45, 0.42), Vector3(deg_to_rad(5.0), 0.0, deg_to_rad(-5.0)), Vector3(1.0, 1.0, 1.0))
			if t1 >= 0.18 and not _grass_reaction_triggered_in_current_swing:
				_grass_reaction_triggered_in_current_swing = true
				if detect_ground_surface_type() == "grass":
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
				_character_root.rotation = pose2["torso_rad"] as Vector3
				if _right_arm_node != null:
					_right_arm_node.rotation = pose2["right_arm_rad"] as Vector3
				if _left_arm_node != null:
					_left_arm_node.rotation = pose2["left_arm_rad"] as Vector3
				if _sword_pivot != null:
					_sword_pivot.rotation = pose2["sword_rad"] as Vector3
				_apply_mixamo_arm_bone_overrides(pose2["right_arm_rad"] as Vector3, pose2["left_arm_rad"] as Vector3)
			if trails_enabled:
				var alpha2: float = CombatMotionCurves.calculate_slash_alpha(t2)
				var raw_col2: Color = _config.slash_trail_color if _config != null else Color.WHITE
				var base_col2 := Color(raw_col2.r * 0.95, raw_col2.g * 0.98, raw_col2.b, raw_col2.a)
				_update_combo_sword_trail_and_arc(prof2, t2, alpha2, base_col2, Vector3(0.0, 0.48, 0.38), Vector3(deg_to_rad(-5.0), PI, 0.0), Vector3(1.15, 1.0, 1.15))
			if t2 >= 0.18 and not _grass_reaction_triggered_in_current_swing:
				_grass_reaction_triggered_in_current_swing = true
				if detect_ground_surface_type() == "grass":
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
				var torso3: Vector3 = pose3["torso_rad"] as Vector3
				torso3.x = clampf(torso3.x, -0.18, 0.10)
				_character_root.rotation = torso3
				var r_arm3: Vector3 = pose3["right_arm_rad"] as Vector3
				r_arm3.x = clampf(r_arm3.x, -1.40, 0.22)
				if _right_arm_node != null:
					_right_arm_node.rotation = r_arm3
				var l_arm3: Vector3 = pose3["left_arm_rad"] as Vector3
				if _left_arm_node != null:
					_left_arm_node.rotation = l_arm3
				var sw3: Vector3 = pose3["sword_rad"] as Vector3
				sw3.x = clampf(sw3.x, -0.10, 0.25)
				if _sword_pivot != null:
					_sword_pivot.rotation = sw3
				_apply_mixamo_arm_bone_overrides(r_arm3, l_arm3)
			if trails_enabled:
				var alpha3: float = CombatMotionCurves.calculate_slash_alpha(t3)
				var raw_col3: Color = _config.slash_trail_color if _config != null else Color.WHITE
				var base_col3 := Color(raw_col3.r, raw_col3.g * 0.95, raw_col3.b * 0.85, raw_col3.a)
				_update_combo_sword_trail_and_arc(prof3, t3, alpha3, base_col3, Vector3(0.0, 0.65, 0.42), Vector3(0.0, 0.0, deg_to_rad(-90.0)), Vector3(1.2, 1.0, 1.35))
			# RN-03: Onda de impacto en suelo, screen shake y polvo/hierba al impactar el césped
			if _ground_impact_mesh != null and _ground_impact_mat != null and t3 >= 0.32 and t3 <= 0.65:
				_ground_impact_mesh.visible = true
				_ground_impact_mesh.position = Vector3(0.0, 0.02, 0.70)
				_ground_impact_mesh.rotation = Vector3.ZERO
				var imp_t3: float = (t3 - 0.32) / 0.33
				var imp_scale3: float = lerpf(0.65, 1.45, imp_t3)
				_ground_impact_mesh.scale = Vector3(imp_scale3, 1.0, imp_scale3)
				_ground_impact_mat.albedo_color = Color(1.0, 0.88, 0.45, (1.0 - imp_t3) * 0.85)
				if not _shake_triggered_in_current_swing:
					_shake_triggered_in_current_swing = true
					trigger_impact_shake(0.035, 0.05)
					if detect_ground_surface_type() == "grass":
						emit_grass_turf_gouge(Vector3(0.0, 0.02, 0.70))
						trigger_grass_wind_gust(Vector3(0.0, 0.02, 0.70), 2.2, 0.28, 0.85)
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_mesh.scale = Vector3(1.15, 1.0, 1.25)
				_slash_effect_material.albedo_color = Color(1.0, 0.68, 0.25, 0.25)

		CharacterVisualConfig.STATE_JUMP_ATTACK:
			# RN-02: Ataque aéreo con anticipación/suspensión (Hangtime) y descenso suave
			var dur_j: float = _get_attack_duration_sec(state_name)
			var tj: float = clampf(stepped_time / dur_j, 0.0, 1.0)
			var hangtime_ratio: float = 5.0 / 28.0 # ~0.18
			if not has_native_anim:
				if tj < hangtime_ratio:
					# 1. Fase de Hangtime: Espada en alto sobre el hombro derecho, cuerpo suspendido
					_character_root.rotation.x = -0.15
					if _right_arm_node != null:
						_right_arm_node.rotation.x = -1.85
						_right_arm_node.rotation.y = -0.25
						_right_arm_node.rotation.z = -0.30
					if _left_arm_node != null:
						_left_arm_node.rotation.x = -1.65
						_left_arm_node.rotation.y = 0.20
						_left_arm_node.rotation.z = 0.30
					if _sword_pivot != null:
						_sword_pivot.rotation.x = -1.60
						_sword_pivot.rotation.y = 0.0
						_sword_pivot.rotation.z = 0.0
				else:
					# 2. Fase de Descenso Parabólico: Espada apuntando al suelo y cuerpo inclinado
					var dive_t: float = (tj - hangtime_ratio) / (1.0 - hangtime_ratio)
					_character_root.rotation.x = lerpf(-0.15, 0.30, clampf(dive_t * 2.0, 0.0, 1.0))
					if _right_arm_node != null:
						_right_arm_node.rotation.x = -1.45
						_right_arm_node.rotation.y = 0.0
						_right_arm_node.rotation.z = -0.12
					if _left_arm_node != null:
						_left_arm_node.rotation.x = -1.45
						_left_arm_node.rotation.y = 0.0
						_left_arm_node.rotation.z = 0.12
					if _sword_pivot != null:
						_sword_pivot.rotation.x = -1.55
						_sword_pivot.rotation.y = 0.0
						_sword_pivot.rotation.z = 0.0

			if trails_enabled and _slash_arc_mesh != null and _slash_arc_material != null:
				if tj >= hangtime_ratio:
					var dive_progress: float = (tj - hangtime_ratio) / (1.0 - hangtime_ratio)
					var alpha_j: float = clampf(sin(dive_progress * PI), 0.0, 1.0) * 0.92
					if alpha_j > 0.02:
						_slash_arc_mesh.visible = true
						# RF-01 / RF-02: Plano sagital vertical (Z = -90 deg) de arriba hacia abajo
						_slash_arc_mesh.position = Vector3(0.0, 0.65, 0.45)
						_slash_arc_mesh.rotation = Vector3(0.0, 0.0, deg_to_rad(-90.0))
						_slash_arc_mesh.scale = Vector3(1.15, 1.0, 1.30)
						var base_col: Color = _config.slash_trail_color if _config != null else Color.WHITE
						_slash_arc_material.albedo_color = Color(base_col.r, base_col.g * 0.96, base_col.b, base_col.a * alpha_j)
					else:
						_slash_arc_mesh.visible = false
				else:
					# RF-03: Invisible durante la fase de anticipación/hangtime
					_slash_arc_mesh.visible = false

			if _ground_impact_mesh != null and _ground_impact_mat != null and tj >= 0.70:
				_ground_impact_mesh.visible = true
				_ground_impact_mesh.position = Vector3(0.0, 0.02, 0.45)
				_ground_impact_mesh.rotation = Vector3.ZERO
				var imp_tj: float = (tj - 0.70) / 0.30
				var imp_scale_j: float = lerpf(0.8, 1.6, imp_tj)
				_ground_impact_mesh.scale = Vector3(imp_scale_j, 1.0, imp_scale_j)
				_ground_impact_mat.albedo_color = Color(1.0, 0.90, 0.50, (1.0 - imp_tj) * 0.85)
				if not _shake_triggered_in_current_swing:
					_shake_triggered_in_current_swing = true
					trigger_impact_shake(0.045, 0.06)
					if detect_ground_surface_type() == "grass":
						emit_grass_turf_gouge(Vector3(0.0, 0.02, 0.45))
						trigger_grass_wind_gust(Vector3(0.0, 0.02, 0.45), 2.5, 0.30, 0.95)

		CharacterVisualConfig.STATE_CHARGE_ATTACK:
			var dur_spin: float = _get_attack_duration_sec(state_name)
			var t_spin: float = clampf(stepped_time / dur_spin, 0.0, 1.0)
			# Giro suave continuo a 60 Hz sin saltos discretos
			_character_root.rotation.y = stepped_time * TAU * 4.0
			if not has_native_anim:
				if _right_arm_node != null:
					_right_arm_node.rotation.x = -1.55
					_right_arm_node.rotation.y = deg_to_rad(20.0)
					_right_arm_node.rotation.z = deg_to_rad(-75.0)
				if _left_arm_node != null:
					_left_arm_node.rotation.x = -1.55
					_left_arm_node.rotation.y = deg_to_rad(-20.0)
					_left_arm_node.rotation.z = deg_to_rad(75.0)
				if _sword_pivot != null:
					_sword_pivot.rotation = Vector3(deg_to_rad(20.0), 0.0, deg_to_rad(-85.0))
			if trails_enabled and _spin_disc_mesh != null and _spin_disc_material != null:
				var spin_alpha: float = CombatMotionCurves.calculate_slash_alpha(t_spin)
				if spin_alpha > 0.01:
					_spin_disc_mesh.visible = true
					_spin_disc_mesh.position = Vector3(0.0, 0.45, 0.0)
					_spin_disc_mesh.rotation.y = stepped_time * TAU * 5.0
					var spin_col: Color = _config.spin_disc_color if _config != null else Color.WHITE
					_spin_disc_material.albedo_color = Color(spin_col.r, spin_col.g, spin_col.b, spin_col.a * spin_alpha)
				else:
					_spin_disc_mesh.visible = false
			if not _grass_reaction_triggered_in_current_swing and t_spin >= 0.15:
				_grass_reaction_triggered_in_current_swing = true
				if detect_ground_surface_type() == "grass":
					emit_grass_spin_swirl(Vector3(0.0, 0.15, 0.0))
					trigger_grass_wind_gust(Vector3(0.0, 0.02, 0.0), 3.0, 0.32, 0.80)
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_mesh.position = Vector3(0.0, 0.04, 0.0)
				_slash_effect_mesh.scale = Vector3(1.55, 1.0, 1.55)
				_slash_effect_material.albedo_color = Color(1.0, 0.78, 0.20, 0.28)

		CharacterVisualConfig.STATE_CHARGING:
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_mesh.position = Vector3(0.0, 0.04, 0.0)
				var pulse: float = 0.72 + (sin(stepped_time * 8.0) * 0.08)
				_slash_effect_mesh.scale = Vector3(pulse, 1.0, pulse)
				_slash_effect_material.albedo_color = Color(0.55, 0.38, 1.0, 0.36)

	# Almacenar última pose para amortiguación inercial hacia IDLE
	if CharacterVisualCore.is_combat_state(state_name):
		_last_root_rot = _character_root.rotation
		if _right_arm_node != null:
			_last_r_arm_rot = _right_arm_node.rotation
		if _left_arm_node != null:
			_last_l_arm_rot = _left_arm_node.rotation
		if _sword_pivot != null:
			_last_sword_rot = _sword_pivot.rotation


func _sync_mixamo_hand_socket_to_skeleton(in_combat_pose: bool) -> void:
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


func _apply_mixamo_arm_bone_overrides(r_arm_rad: Vector3, l_arm_rad: Vector3) -> void:
	if _mixamo_skeleton == null:
		return
	if not _mixamo_has_idle_quats:
		if _mixamo_right_arm_bone_idx != -1:
			_mixamo_r_arm_idle_quat = _mixamo_skeleton.get_bone_pose_rotation(_mixamo_right_arm_bone_idx)
		if _mixamo_left_arm_bone_idx != -1:
			_mixamo_l_arm_idle_quat = _mixamo_skeleton.get_bone_pose_rotation(_mixamo_left_arm_bone_idx)
		_mixamo_has_idle_quats = true

	_mixamo_arm_override_active = true
	if _mixamo_right_arm_bone_idx != -1:
		var delta_r := Quaternion.from_euler(r_arm_rad)
		_mixamo_skeleton.set_bone_pose_rotation(_mixamo_right_arm_bone_idx, _mixamo_r_arm_idle_quat * delta_r)
	if _mixamo_left_arm_bone_idx != -1:
		var delta_l := Quaternion.from_euler(l_arm_rad)
		_mixamo_skeleton.set_bone_pose_rotation(_mixamo_left_arm_bone_idx, _mixamo_l_arm_idle_quat * delta_l)


func _update_combo_sword_trail_and_arc(
	profile: AttackPoseProfile,
	normalized_t: float,
	slash_alpha: float,
	trail_color: Color,
	arc_pos: Vector3,
	arc_rot: Vector3,
	arc_scale: Vector3
) -> void:
	var active_window: bool = profile != null and profile.is_trail_active(normalized_t)
	if _slash_arc_mesh != null and _slash_arc_material != null and slash_alpha > 0.01:
		_slash_arc_mesh.visible = true
		_slash_arc_mesh.position = arc_pos
		_slash_arc_mesh.rotation = arc_rot
		_slash_arc_mesh.scale = arc_scale
		# El arco estático legacy mantiene visible=true para compatibilidad de nodo, pero con opacidad nula
		# cuando la cinta dinámica SwordRibbonTrailMesh está activa, evitando doble estela estática en pantalla.
		var arc_vis_alpha: float = 0.0 if _sword_ribbon_trail_mesh != null else (trail_color.a * slash_alpha)
		_slash_arc_material.albedo_color = Color(trail_color.r, trail_color.g, trail_color.b, arc_vis_alpha)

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
	_blob_shadow_material.albedo_color = Color(0.02, 0.02, 0.05, _config.max_shadow_alpha)
	cylinder.material = _blob_shadow_material

	_blob_shadow_mesh.mesh = cylinder
	parent_body.add_child(_blob_shadow_mesh)
