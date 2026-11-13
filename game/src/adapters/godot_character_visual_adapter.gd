class_name GodotCharacterVisualAdapter
extends CharacterVisualPort
## Adaptador visual 3D que carga el modelo CC0 real de Kenney (`kenney_character.glb`)
## (o `kaykit_knight.glb`), aplica el shader retro NDS (`retro_nds.gdshader` con `colormap.png`,
## `vertex_lighting` + `filter_nearest`), reproduce sus animaciones reales cuantizadas a 15 FPS
## y proyecta la sombra circular en el suelo (`BlobShadow`).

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
var _retro_shader: Shader
var _using_fallback_rig: bool = false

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
	_load_retro_shader()
	_build_character_rig()
	_build_blob_shadow_and_raycast(parent_body)


func is_using_fallback_rig() -> bool:
	return _using_fallback_rig


func get_model_instance() -> Node3D:
	return _model_instance


func get_animation_player() -> AnimationPlayer:
	return _anim_player


func get_retro_shader() -> Shader:
	return _retro_shader


func get_right_hand_socket() -> Node3D:
	return _right_hand_socket


func get_left_hand_socket() -> Node3D:
	return _left_hand_socket


func get_blob_shadow_mesh() -> MeshInstance3D:
	return _blob_shadow_mesh


func set_show_debug_hitbox(enabled: bool) -> void:
	if _config != null:
		_config.show_debug_hitbox = enabled
	if not enabled and _slash_effect_mesh != null:
		_slash_effect_mesh.visible = false


func is_showing_debug_hitbox() -> bool:
	return _config != null and _config.show_debug_hitbox


func detect_ground_y(default_ground_y: float = 0.0) -> float:
	if _ground_raycast != null and _ground_raycast.is_inside_tree():
		_ground_raycast.force_raycast_update()
		if _ground_raycast.is_colliding():
			return _ground_raycast.get_collision_point().y
	return default_ground_y


func apply_animation_state(state_name: String, stepped_time: float) -> void:
	_apply_combat_weapon_and_slash_pose(state_name, stepped_time)

	if _anim_player != null:
		_apply_gltf_animation(state_name, stepped_time)
		return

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
		CharacterVisualConfig.STATE_ATTACK_1:
			_right_arm_pivot.rotation.x = -1.35
			_right_arm_pivot.rotation.y = lerpf(-0.9, 0.9, clampf(stepped_time * 5.0, 0.0, 1.0))
		CharacterVisualConfig.STATE_ATTACK_2:
			_right_arm_pivot.rotation.x = -1.35
			_right_arm_pivot.rotation.y = lerpf(0.9, -0.9, clampf(stepped_time * 5.0, 0.0, 1.0))
		CharacterVisualConfig.STATE_ATTACK_3, CharacterVisualConfig.STATE_JUMP_ATTACK:
			_right_arm_pivot.rotation.x = lerpf(-2.2, -0.3, clampf(stepped_time * 4.5, 0.0, 1.0))
			_right_arm_pivot.rotation.y = 0.0
		CharacterVisualConfig.STATE_CHARGING, CharacterVisualConfig.STATE_CHARGE_READY:
			_right_arm_pivot.rotation.x = -0.95
			_right_arm_pivot.rotation.y = -0.75
		CharacterVisualConfig.STATE_CHARGE_ATTACK:
			_right_arm_pivot.rotation.x = -1.55
			_right_arm_pivot.rotation.y = 0.0
		_:
			_right_arm_pivot.rotation = Vector3.ZERO
			_left_arm_pivot.rotation = Vector3.ZERO


func apply_blob_shadow(world_y: float, scale_factor: float, alpha: float) -> void:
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


func _apply_gltf_animation(state_name: String, stepped_time: float) -> void:
	var clip_name := _resolve_clip_name(state_name)
	if clip_name == "":
		return

	if _anim_player.current_animation != clip_name:
		_anim_player.play(clip_name)
		_anim_player.speed_scale = 0.0

	var anim := _anim_player.get_animation(clip_name)
	if anim != null and anim.length > 0.0:
		var seek_pos: float = fmod(stepped_time, anim.length)
		_anim_player.seek(seek_pos, true)


func _resolve_clip_name(state_name: String) -> String:
	if _anim_player == null:
		return ""
	var list := _anim_player.get_animation_list()
	if list.is_empty():
		return ""

	var candidates: Array[String] = []
	match state_name:
		CharacterVisualConfig.STATE_RUN:
			candidates = ["Running_A", "Walking_A", "walk", "Walk", "run", "Run"]
		CharacterVisualConfig.STATE_JUMP_FALL:
			candidates = ["Jump_Idle", "jump", "Jump", "fall", "Fall"]
		CharacterVisualConfig.STATE_JUMP_ATTACK:
			candidates = ["1H_Melee_Attack_Chop", "Jump_Idle", "jump"]
		CharacterVisualConfig.STATE_CASTING_STANCE:
			candidates = ["Spellcast_Long", "Spellcasting", "crouch", "Crouch", "idle", "Idle"]
		CharacterVisualConfig.STATE_CHARGING, CharacterVisualConfig.STATE_CHARGE_READY:
			candidates = ["Block", "2H_Melee_Idle", "crouch", "Idle"]
		CharacterVisualConfig.STATE_ATTACK_1:
			candidates = ["1H_Melee_Attack_Slice_Horizontal", "attack-melee-right", "Idle"]
		CharacterVisualConfig.STATE_ATTACK_2:
			candidates = ["1H_Melee_Attack_Slice_Diagonal", "attack-melee-left", "Idle"]
		CharacterVisualConfig.STATE_ATTACK_3:
			candidates = ["1H_Melee_Attack_Chop", "attack-melee-right", "Idle"]
		CharacterVisualConfig.STATE_CHARGE_ATTACK:
			candidates = ["2H_Melee_Attack_Spin", "2H_Melee_Attack_Spinning", "1H_Melee_Attack_Slice_Horizontal", "Idle"]
		_:
			candidates = ["Idle", "idle", "Idle_A"]

	for candidate in candidates:
		if list.has(candidate):
			return candidate
	return list[0]


func _load_retro_shader() -> void:
	if ResourceLoader.exists(_config.retro_shader_path):
		_retro_shader = load(_config.retro_shader_path) as Shader


func _build_character_rig() -> void:
	if _visual_pivot == null:
		return

	_character_root = Node3D.new()
	_character_root.name = "ClavatCharacterModel"
	_visual_pivot.add_child(_character_root)

	if ResourceLoader.exists(_config.model_resource_path):
		var packed := load(_config.model_resource_path) as PackedScene
		if packed != null:
			_model_instance = packed.instantiate() as Node3D
			if _model_instance != null:
				var is_kaykit: bool = _config.model_resource_path.contains("kaykit")
				_model_instance.name = "KayKitClavatKnightGLB" if is_kaykit else "KenneyCharacterGLB"
				_model_instance.scale = Vector3(0.85, 0.85, 0.85) if is_kaykit else Vector3(1.15, 1.15, 1.15)
				_character_root.add_child(_model_instance)
				_using_fallback_rig = false
				_anim_player = _find_animation_player(_model_instance)
				_apply_retro_shader_to_hierarchy(_model_instance)
				_attach_equipment_sockets(_model_instance)
				return

	_using_fallback_rig = true
	_build_fallback_mesh()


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
				if assigned_tex == null and is_kaykit_model and ResourceLoader.exists(_config.knight_texture_path):
					assigned_tex = load(_config.knight_texture_path) as Texture2D
				elif assigned_tex == null and ResourceLoader.exists(_config.colormap_texture_path):
					assigned_tex = load(_config.colormap_texture_path) as Texture2D

				shader_mat.set_shader_parameter("albedo_color", assigned_color)
				if assigned_tex != null:
					shader_mat.set_shader_parameter("albedo_texture", assigned_tex)
					shader_mat.set_shader_parameter("use_albedo_texture", true)
				mesh_inst.set_surface_override_material(idx, shader_mat)

	for child in node.get_children():
		_apply_retro_shader_to_hierarchy(child)


func _attach_equipment_sockets(target_root: Node3D) -> void:
	## 1. Soporte prioritario para el rig oficial de KayKit Adventurers (handslot_r / handslot_l)
	var handslot_r := target_root.find_child("handslot_r", true, false) as Node3D
	var handslot_l := target_root.find_child("handslot_l", true, false) as Node3D

	if handslot_r != null and handslot_l != null:
		_right_hand_socket = handslot_r
		_left_hand_socket = handslot_l

		## Dejar visible únicamente la espada de 1 mano (1H_Sword) en la mano derecha
		for child in handslot_r.get_children():
			if child is Node3D:
				(child as Node3D).visible = (child.name == "1H_Sword")
				if child.name == "1H_Sword":
					_sword_pivot = child as Node3D

		## Dejar visible únicamente el escudo redondo Clavat (Round_Shield) en la mano izquierda
		for child in handslot_l.get_children():
			if child is Node3D:
				(child as Node3D).visible = (child.name == "Round_Shield")

		_build_slash_effect_arc()
		return

	## 2. Soporte para el rig de Kenney (arm-right / arm-left)
	var r_arm := target_root.find_child("arm-right", true, false) as Node3D
	var l_arm := target_root.find_child("arm-left", true, false) as Node3D

	_right_hand_socket = Node3D.new()
	_right_hand_socket.name = "RightHandSocket"
	if r_arm != null:
		_right_hand_socket.position = Vector3(-0.26, -0.02, 0.06)
		_right_hand_socket.rotation_degrees = Vector3(0.0, 0.0, -45.0)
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
	_torso_node = Node3D.new()
	_torso_node.name = "TorsoPivot"
	_torso_node.position = Vector3(0.0, 0.72, 0.0)
	_character_root.add_child(_torso_node)

	_right_arm_pivot = Node3D.new()
	_right_arm_pivot.name = "RightArmPivot"
	_torso_node.add_child(_right_arm_pivot)

	_right_hand_socket = Node3D.new()
	_right_hand_socket.name = "RightHandSocket"
	_right_arm_pivot.add_child(_right_hand_socket)

	_left_arm_pivot = Node3D.new()
	_left_arm_pivot.name = "LeftArmPivot"
	_torso_node.add_child(_left_arm_pivot)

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

		## Empuñadura (Hilt)
		var hilt_inst := MeshInstance3D.new()
		hilt_inst.name = "SwordHiltMesh"
		var hilt_box := BoxMesh.new()
		hilt_box.size = Vector3(0.045, 0.14, 0.045)
		hilt_inst.mesh = hilt_box
		hilt_inst.position = Vector3(-0.04, 0.0, 0.04)
		hilt_inst.rotation_degrees = Vector3(65.0, 0.0, 0.0)
		var hilt_mat := StandardMaterial3D.new()
		hilt_mat.albedo_color = Color(0.45, 0.26, 0.14)
		hilt_inst.material_override = hilt_mat
		_sword_pivot.add_child(hilt_inst)

		## Guarda (Crossguard)
		var guard_inst := MeshInstance3D.new()
		guard_inst.name = "SwordGuardMesh"
		var guard_box := BoxMesh.new()
		guard_box.size = Vector3(0.16, 0.035, 0.06)
		guard_inst.mesh = guard_box
		guard_inst.position = Vector3(-0.04, 0.03, 0.11)
		guard_inst.rotation_degrees = Vector3(65.0, 0.0, 0.0)
		_sword_guard_mat = StandardMaterial3D.new()
		_sword_guard_mat.albedo_color = Color(0.85, 0.72, 0.24)
		guard_inst.material_override = _sword_guard_mat
		_sword_pivot.add_child(guard_inst)

		## Hoja (Blade) proyectada hacia adelante (+Z) y arriba (+Y), fuera del cuerpo
		_sword_blade_mesh = MeshInstance3D.new()
		_sword_blade_mesh.name = "SwordBladeMesh"
		var blade_box := BoxMesh.new()
		blade_box.size = Vector3(0.04, 0.52, 0.09)
		_sword_blade_mesh.mesh = blade_box
		_sword_blade_mesh.position = Vector3(-0.04, 0.15, 0.35)
		_sword_blade_mesh.rotation_degrees = Vector3(65.0, 0.0, 0.0)
		_sword_blade_mat = StandardMaterial3D.new()
		_sword_blade_mat.albedo_color = Color(0.84, 0.68, 0.45)
		_sword_blade_mesh.material_override = _sword_blade_mat
		_sword_pivot.add_child(_sword_blade_mesh)

	if _left_hand_socket != null:
		_shield_mesh = MeshInstance3D.new()
		_shield_mesh.name = "ClavatShieldMesh"
		var shield_cyl := CylinderMesh.new()
		shield_cyl.top_radius = 0.20
		shield_cyl.bottom_radius = 0.20
		shield_cyl.height = 0.04
		shield_cyl.radial_segments = 10
		_shield_mesh.mesh = shield_cyl
		_shield_mesh.position = Vector3(0.08, 0.02, 0.10)
		_shield_mesh.rotation_degrees = Vector3(0.0, 25.0, 90.0)
		_shield_mat = StandardMaterial3D.new()
		_shield_mat.albedo_color = Color(0.28, 0.45, 0.78)
		_shield_mesh.material_override = _shield_mat
		_left_hand_socket.add_child(_shield_mesh)

	if _character_root != null:
		_helm_crest_mesh = MeshInstance3D.new()
		_helm_crest_mesh.name = "ClavatHelmCrestMesh"
		var crest_cyl := CylinderMesh.new()
		crest_cyl.top_radius = 0.22
		crest_cyl.bottom_radius = 0.20
		crest_cyl.height = 0.08
		crest_cyl.radial_segments = 12
		_helm_crest_mat = StandardMaterial3D.new()
		_helm_crest_mat.albedo_color = Color(0.95, 0.82, 0.28)
		crest_cyl.material = _helm_crest_mat
		_helm_crest_mesh.mesh = crest_cyl
		_helm_crest_mesh.position = Vector3(0.0, 0.88, 0.0)
		_helm_crest_mesh.visible = false
		_character_root.add_child(_helm_crest_mesh)

	_build_slash_effect_arc()


func _build_slash_effect_arc() -> void:
	if _character_root != null:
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


func _apply_combat_weapon_and_slash_pose(state_name: String, stepped_time: float) -> void:
	if _character_root == null:
		return

	var has_native_anim: bool = (_anim_player != null)
	_character_root.rotation.y = 0.0
	if not has_native_anim and _sword_pivot != null:
		_sword_pivot.rotation = Vector3.ZERO
	if _slash_effect_mesh != null:
		_slash_effect_mesh.visible = false
		_slash_effect_mesh.position = Vector3(0.0, 0.04, 0.35)
		_slash_effect_mesh.scale = Vector3.ONE

	var show_hitbox: bool = (_config != null and _config.show_debug_hitbox)

	match state_name:
		CharacterVisualConfig.STATE_ATTACK_1:
			var t1: float = clampf(stepped_time * 5.0, 0.0, 1.0)
			if not has_native_anim:
				_character_root.rotation.y = lerpf(-0.45, 0.55, t1)
				if _sword_pivot != null:
					_sword_pivot.rotation.y = lerpf(-0.8, 0.8, t1)
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_material.albedo_color = Color(0.95, 0.95, 0.70, 0.22)
		CharacterVisualConfig.STATE_ATTACK_2:
			var t2: float = clampf(stepped_time * 5.0, 0.0, 1.0)
			if not has_native_anim:
				_character_root.rotation.y = lerpf(0.55, -0.45, t2)
				if _sword_pivot != null:
					_sword_pivot.rotation.y = lerpf(0.8, -0.8, t2)
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_material.albedo_color = Color(0.75, 0.95, 1.0, 0.22)
		CharacterVisualConfig.STATE_ATTACK_3, CharacterVisualConfig.STATE_JUMP_ATTACK:
			var t3: float = clampf(stepped_time * 4.5, 0.0, 1.0)
			if not has_native_anim and _sword_pivot != null:
				_sword_pivot.rotation.x = lerpf(-1.1, 0.65, t3)
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_mesh.scale = Vector3(1.15, 1.0, 1.25)
				_slash_effect_material.albedo_color = Color(1.0, 0.68, 0.25, 0.25)
		CharacterVisualConfig.STATE_CHARGING:
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_mesh.position = Vector3(0.0, 0.04, 0.0)
				_slash_effect_mesh.scale = Vector3(0.65, 1.0, 0.65)
				_slash_effect_material.albedo_color = Color(0.45, 0.80, 1.0, 0.20)
		CharacterVisualConfig.STATE_CHARGE_READY:
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_mesh.position = Vector3(0.0, 0.04, 0.0)
				_slash_effect_mesh.scale = Vector3(0.85, 1.0, 0.85)
				_slash_effect_material.albedo_color = Color(1.0, 0.88, 0.25, 0.28)
		CharacterVisualConfig.STATE_CHARGE_ATTACK:
			_character_root.rotation.y = stepped_time * TAU * 3.0
			if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_mesh.position = Vector3(0.0, 0.04, 0.0)
				_slash_effect_mesh.scale = Vector3(1.55, 1.0, 1.55)
				_slash_effect_material.albedo_color = Color(1.0, 0.78, 0.20, 0.28)
		CharacterVisualConfig.STATE_CASTING_STANCE:
			if _slash_effect_mesh != null and _slash_effect_material != null:
				_slash_effect_mesh.visible = true
				_slash_effect_mesh.position = Vector3(0.0, 0.04, 0.0)
				var pulse: float = 0.72 + (sin(stepped_time * 8.0) * 0.08)
				_slash_effect_mesh.scale = Vector3(pulse, 1.0, pulse)
				_slash_effect_material.albedo_color = Color(0.55, 0.38, 1.0, 0.36)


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
