@tool
class_name GodotPlayerController
extends CharacterBody3D
## Controlador físico CharacterBody3D del jugador en Godot 4 (Editor-First).
## Ejecuta PlayerLocomotionCore, MeleeCombatCore y CharacterVisualCore, exponiendo
## todos los parámetros de locomoción, combate, knockback, animaciones, estelas y sombras en el Inspector.

signal player_hit(damage: int, remaining_hp: int, max_hp: int)
signal player_defeated()

enum CharacterPreset {
	DURAZNO = 0,
	KENNEY_CUBITO = 1,
	ANNIA = 2,
	ORC_WARRIOR = 3,
	CUSTOM_FILE = 4,
}

const PRESET_PATHS: Dictionary = {
	CharacterPreset.DURAZNO: "res://assets/models/characters/durazno/durazno_lowpoly.glb",
	CharacterPreset.KENNEY_CUBITO: "res://assets/models/characters/kenney_character.glb",
	CharacterPreset.ANNIA: "res://assets/models/characters/deeply/Annia.fbx",
	CharacterPreset.ORC_WARRIOR: "res://assets/models/characters/kenney_orc.glb",
}

var _locomotion_config: PlayerLocomotionConfig
var _input_adapter: GodotPlayerInputAdapter
var _locomotion_core: PlayerLocomotionCore
var _combat_config: MeleeCombatConfig
var _combat_core: MeleeCombatCore
var _arena_config: ArenaLayoutConfig
var _combat_arena_ref: Variant = null
var _visual_pivot: Node3D
var _visual_config: CharacterVisualConfig
var _visual_adapter: GodotCharacterVisualAdapter
var _visual_core: CharacterVisualCore
var _is_carrying_object: bool = false
var _carryable_near: bool = false
var _carry_speed_multiplier: float = 1.0
var _push_box_active: bool = false
var _push_box_near: bool = false
var _push_box_state: String = ""
var _push_box_aligned_pos: Vector3 = Vector3.ZERO
var _push_box_facing_dir: Vector3 = Vector3.ZERO
var _interaction_suppresses_combat: bool = false
var _force_floor_for_testing: bool = false
var _magic_caster_core: MagicCasterCore = null
var _manual_target_ring_pos: Vector3 = Vector3(INF, INF, INF)
var _was_airborne_prev: bool = false
var _prev_vertical_velocity: float = 0.0
var _updating_preset_internal: bool = false
var _current_collider_tuck: float = 0.0
var _editor_anim_is_jump_preview: bool = false
var lock_horizontal_movement: bool = false
var auto_physics_step: bool = false
var _stats_core: ClavatStatsCore = null
var _damage_receiver: PlayerDamageReceiverCore = PlayerDamageReceiverCore.new()
var _player_hp_hud: GodotPlayerHealthHud = null
var _player_debug_label: Label3D = null

@export var simulate_walk_in_place: bool = false
@export var combat_enabled: bool = true:
	set(value):
		combat_enabled = value
		if not combat_enabled and _combat_core != null:
			_combat_core.reset()
		_sync_combat_stance_to_visuals()
@export var show_player_hp_hud: bool = true
@export var show_debug_status: bool = true

@export_group("Camera Profile")
@export var camera_profile: GlobalCameraProfile = preload("res://assets/resources/camera/global_camera_profile.tres")

# ==============================================================================
# 1. MODELO 3D Y CÁPSULA DE COLISIÓN
# ==============================================================================
@export_group("Character Model & Collider")
@export var character_preset: CharacterPreset = CharacterPreset.DURAZNO:
	set(value):
		character_preset = value
		if _updating_preset_internal:
			return
		if PRESET_PATHS.has(value):
			var target_path: String = PRESET_PATHS[value]
			if character_model_path != target_path:
				character_model_path = target_path

@export_file("*.glb", "*.fbx") var character_model_path: String = "res://assets/models/characters/durazno/durazno_lowpoly.glb":
	set(value):
		if character_model_path != value:
			character_model_path = value
			_sync_preset_enum_from_path(value)
			_apply_model_switch(value)

@export_range(0.3, 1.5, 0.01) var durazno_model_scale: float = 1.0:
	set(value):
		durazno_model_scale = clampf(value, 0.3, 1.5)
		if _visual_config != null:
			_visual_config.durazno_model_scale = durazno_model_scale
		if _visual_adapter != null:
			_visual_adapter.set_durazno_model_scale(durazno_model_scale)

@export_range(0.5, 3.0, 0.05) var capsule_height: float = 1.4:
	set(value):
		capsule_height = maxf(0.5, value)
		_sync_collision_capsule()

@export_range(0.1, 1.5, 0.05) var capsule_radius: float = 0.35:
	set(value):
		capsule_radius = maxf(0.1, value)
		_sync_collision_capsule()

@export var dynamic_jump_collider: bool = true:
	set(value):
		dynamic_jump_collider = value
		if not dynamic_jump_collider:
			_current_collider_tuck = 0.0
		_sync_collision_capsule()

@export_range(0.0, 0.80, 0.02) var jump_collider_tuck: float = 0.22:
	set(value):
		jump_collider_tuck = clampf(value, 0.0, 0.80)
		_sync_collision_capsule()

@export_group("Weapon & Moveset")
@export var weapon_visual_profile: WeaponVisualProfile = null:
	set(value):
		if weapon_visual_profile != null and weapon_visual_profile.changed.is_connected(_on_weapon_visual_profile_changed):
			weapon_visual_profile.changed.disconnect(_on_weapon_visual_profile_changed)
		weapon_visual_profile = value
		if weapon_visual_profile != null and not weapon_visual_profile.changed.is_connected(_on_weapon_visual_profile_changed):
			weapon_visual_profile.changed.connect(_on_weapon_visual_profile_changed)
		if _visual_adapter != null:
			_visual_adapter.set_weapon_visual_profile(weapon_visual_profile)

@export var preview_jump_collider_in_editor: bool = false:
	set(value):
		preview_jump_collider_in_editor = value
		_sync_collision_capsule()

@export var snap_y_on_tuck_restore: bool = true

# ==============================================================================
# 2. LOCOMOCIÓN, SALTO Y GIRO
# ==============================================================================
@export_group("Jump & Locomotion Tuning")
@export_range(1.0, 14.0, 0.1) var move_speed: float = 4.5:
	set(value):
		move_speed = maxf(0.1, value)
		if _locomotion_config != null:
			_locomotion_config.move_speed = move_speed

@export var use_metric_jump: bool = true:
	set(value):
		use_metric_jump = value
		if _locomotion_config != null:
			_locomotion_config.use_metric_jump = use_metric_jump
		if use_metric_jump:
			_recalculate_metric_jump()

@export_range(0.3, 4.0, 0.05) var target_jump_height: float = 1.20:
	set(value):
		target_jump_height = maxf(0.2, value)
		if _locomotion_config != null:
			_locomotion_config.target_jump_height = target_jump_height
		if use_metric_jump:
			_recalculate_metric_jump()

@export_range(0.10, 1.0, 0.02) var jump_time_to_apex: float = 0.30:
	set(value):
		jump_time_to_apex = maxf(0.08, value)
		if _locomotion_config != null:
			_locomotion_config.jump_time_to_apex = jump_time_to_apex
		if use_metric_jump:
			_recalculate_metric_jump()

@export_range(1.0, 20.0, 0.1) var jump_velocity: float = 8.0:
	set(value):
		jump_velocity = maxf(0.0, value)
		if _locomotion_config != null:
			_locomotion_config.jump_velocity = jump_velocity

@export_range(1.0, 50.0, 0.5) var gravity: float = 26.666668:
	set(value):
		gravity = maxf(0.1, value)
		if _locomotion_config != null:
			_locomotion_config.gravity = gravity

@export_range(5.0, 50.0, 0.5) var max_fall_speed: float = 25.0:
	set(value):
		max_fall_speed = maxf(1.0, value)
		if _locomotion_config != null:
			_locomotion_config.max_fall_speed = max_fall_speed

@export_range(0.05, 0.60, 0.01) var dpad_deadzone: float = 0.20:
	set(value):
		dpad_deadzone = clampf(value, 0.05, 0.60)
		if _locomotion_config != null:
			_locomotion_config.dpad_deadzone = dpad_deadzone

@export var quantize_8_directions: bool = false:
	set(value):
		quantize_8_directions = value
		if _locomotion_config != null:
			_locomotion_config.quantize_8_directions = quantize_8_directions

@export var camera_relative_axes: bool = true:
	set(value):
		camera_relative_axes = value
		if _locomotion_config != null:
			_locomotion_config.camera_relative_axes = camera_relative_axes

@export var smooth_character_turn: bool = true:
	set(value):
		smooth_character_turn = value
		if _locomotion_config != null:
			_locomotion_config.smooth_character_turn = smooth_character_turn

@export_range(2.0, 45.0, 0.5) var turn_speed_rad_per_sec: float = 18.0:
	set(value):
		turn_speed_rad_per_sec = maxf(1.0, value)
		if _locomotion_config != null:
			_locomotion_config.turn_speed_rad_per_sec = turn_speed_rad_per_sec

# ==============================================================================
# 3. COMBATE, DAÑO, ALCANCE Y KNOCKBACK
# ==============================================================================
@export_group("Combat, Damage & Knockback Tuning")
@export_subgroup("Attack Damage")
@export_range(1, 200, 1) var attack_1_damage: int = 15:
	set(value):
		attack_1_damage = maxi(1, value)
		if _combat_config != null:
			_combat_config.attack_1_damage = attack_1_damage

@export_range(1, 200, 1) var attack_2_damage: int = 18:
	set(value):
		attack_2_damage = maxi(1, value)
		if _combat_config != null:
			_combat_config.attack_2_damage = attack_2_damage

@export_range(1, 250, 1) var attack_3_damage: int = 30:
	set(value):
		attack_3_damage = maxi(1, value)
		if _combat_config != null:
			_combat_config.attack_3_damage = attack_3_damage

@export_range(1, 300, 1) var charge_attack_damage: int = 42:
	set(value):
		charge_attack_damage = maxi(1, value)
		if _combat_config != null:
			_combat_config.charge_attack_damage = charge_attack_damage

@export_range(1, 250, 1) var jump_attack_damage: int = 24:
	set(value):
		jump_attack_damage = maxi(1, value)
		if _combat_config != null:
			_combat_config.jump_attack_damage = jump_attack_damage

@export_subgroup("Jump Attack Air Behavior")
@export_range(0, 20, 1) var jump_attack_hangtime_frames: int = 0:
	set(value):
		jump_attack_hangtime_frames = maxi(0, value)
		if _combat_config != null:
			_combat_config.jump_attack_hangtime_frames = jump_attack_hangtime_frames

@export var jump_attack_use_natural_gravity: bool = true:
	set(value):
		jump_attack_use_natural_gravity = value
		if _combat_config != null:
			_combat_config.jump_attack_use_natural_gravity = jump_attack_use_natural_gravity

@export_range(1.0, 25.0, 0.5) var jump_attack_plunge_speed_mps: float = 12.0:
	set(value):
		jump_attack_plunge_speed_mps = maxf(1.0, value)
		if _combat_config != null:
			_combat_config.jump_attack_plunge_speed_fx32 = MeleeCombatConfig.mps_to_fx32_per_frame(jump_attack_plunge_speed_mps)

@export_subgroup("Reach, Forward Step & Hitstop")
@export_range(0.5, 5.0, 0.05) var melee_reach: float = 1.95:
	set(value):
		melee_reach = maxf(0.2, value)
		if _combat_config != null:
			_combat_config.melee_reach = melee_reach

@export_range(0.5, 6.0, 0.05) var charge_attack_radius: float = 2.4:
	set(value):
		charge_attack_radius = maxf(0.2, value)
		if _combat_config != null:
			_combat_config.charge_attack_radius = charge_attack_radius

@export_range(0, 4096, 25) var attack_2_step_fx32: int = 450:
	set(value):
		attack_2_step_fx32 = maxi(0, value)
		if _combat_config != null:
			_combat_config.attack_2_step_fx32 = attack_2_step_fx32

@export_range(0, 4096, 25) var attack_3_step_fx32: int = 950:
	set(value):
		attack_3_step_fx32 = maxi(0, value)
		if _combat_config != null:
			_combat_config.attack_3_step_fx32 = attack_3_step_fx32

@export_range(0, 20, 1) var attack_1_hitstop_frames: int = 3:
	set(value):
		attack_1_hitstop_frames = maxi(0, value)
		if _combat_config != null:
			_combat_config.attack_1_hitstop_frames = attack_1_hitstop_frames

@export_range(0, 20, 1) var attack_2_hitstop_frames: int = 3:
	set(value):
		attack_2_hitstop_frames = maxi(0, value)
		if _combat_config != null:
			_combat_config.attack_2_hitstop_frames = attack_2_hitstop_frames

@export_range(0, 20, 1) var attack_3_hitstop_frames: int = 5:
	set(value):
		attack_3_hitstop_frames = maxi(0, value)
		if _combat_config != null:
			_combat_config.attack_3_hitstop_frames = attack_3_hitstop_frames

@export_subgroup("Knockback & Damping")
@export_range(0, 8192, 32) var attack_1_knockback_fx32: int = 1228:
	set(value):
		attack_1_knockback_fx32 = maxi(0, value)
		if _combat_config != null:
			_combat_config.attack_1_knockback_fx32 = attack_1_knockback_fx32

@export_range(0, 8192, 32) var attack_2_knockback_fx32: int = 1433:
	set(value):
		attack_2_knockback_fx32 = maxi(0, value)
		if _combat_config != null:
			_combat_config.attack_2_knockback_fx32 = attack_2_knockback_fx32

@export_range(0, 8192, 32) var attack_3_knockback_fx32: int = 2457:
	set(value):
		attack_3_knockback_fx32 = maxi(0, value)
		if _combat_config != null:
			_combat_config.attack_3_knockback_fx32 = attack_3_knockback_fx32

@export_range(0, 8192, 32) var charge_attack_knockback_fx32: int = 2867:
	set(value):
		charge_attack_knockback_fx32 = maxi(0, value)
		if _combat_config != null:
			_combat_config.charge_attack_knockback_fx32 = charge_attack_knockback_fx32

@export_range(0, 8192, 32) var jump_attack_knockback_fx32: int = 1800:
	set(value):
		jump_attack_knockback_fx32 = maxi(0, value)
		if _combat_config != null:
			_combat_config.jump_attack_knockback_fx32 = jump_attack_knockback_fx32

@export_range(0.10, 0.98, 0.02) var knockback_damping_per_frame: float = 0.80:
	set(value):
		knockback_damping_per_frame = clampf(value, 0.10, 0.98)
		if _combat_config != null:
			_combat_config.knockback_damping_per_frame = knockback_damping_per_frame

@export_group("Combat Game Feel & Audio")
@export_range(0.0, 0.08, 0.005) var hitstop_micro_shake_amp: float = 0.025
@export var sfx_swing_light: AudioStream = null:
	set(value):
		sfx_swing_light = value
		_sync_combat_sfx_to_visual_adapter()
@export var sfx_swing_heavy: AudioStream = null:
	set(value):
		sfx_swing_heavy = value
		_sync_combat_sfx_to_visual_adapter()
@export var sfx_hit_impact: AudioStream = null:
	set(value):
		sfx_hit_impact = value
		_sync_combat_sfx_to_visual_adapter()
@export_range(0.75, 1.0, 0.01) var sfx_pitch_min: float = 0.92:
	set(value):
		sfx_pitch_min = value
		_sync_combat_sfx_to_visual_adapter()
@export_range(1.0, 1.35, 0.01) var sfx_pitch_max: float = 1.08:
	set(value):
		sfx_pitch_max = value
		_sync_combat_sfx_to_visual_adapter()

@export_group("Combat Stance (Hostile)")
@export var combat_idle_right_arm_deg: Vector3 = Vector3(-34.0, 14.0, 12.0):
	set(value):
		combat_idle_right_arm_deg = value
		_sync_combat_stance_to_visuals()
@export var combat_idle_left_arm_deg: Vector3 = Vector3(-22.0, -18.0, -14.0):
	set(value):
		combat_idle_left_arm_deg = value
		_sync_combat_stance_to_visuals()
@export var combat_idle_spine_deg: Vector3 = Vector3(10.0, -14.0, 0.0):
	set(value):
		combat_idle_spine_deg = value
		_sync_combat_stance_to_visuals()
@export var combat_walk_right_arm_deg: Vector3 = Vector3(-28.0, 10.0, 8.0):
	set(value):
		combat_walk_right_arm_deg = value
		_sync_combat_stance_to_visuals()
@export_range(0.0, 0.12, 0.005) var combat_idle_breath_amp: float = 0.04:
	set(value):
		combat_idle_breath_amp = value
		_sync_combat_stance_to_visuals()

# ==============================================================================
# 4. ANIMACIÓN, ESTELAS DE ESPADA Y BLOB SHADOW
# ==============================================================================
@export_group("Animation, Slash Trails & Blob Shadow")
@export_subgroup("Animation Speeds & Stepped FPS")
@export_range(0.2, 2.5, 0.05) var walk_animation_speed: float = 0.85:
	set(value):
		walk_animation_speed = maxf(0.1, value)
		if _visual_config != null:
			_visual_config.walk_animation_speed = walk_animation_speed
		if _visual_adapter != null:
			_visual_adapter.set_walk_animation_speed(walk_animation_speed)

@export_range(0.2, 3.0, 0.05) var run_animation_speed: float = 1.25:
	set(value):
		run_animation_speed = maxf(0.1, value)
		if _visual_config != null:
			_visual_config.run_animation_speed = run_animation_speed

@export_range(0.05, 2.0, 0.05) var walk_speed_threshold: float = 0.1:
	set(value):
		walk_speed_threshold = maxf(0.01, value)
		if _visual_config != null:
			_visual_config.walk_speed_threshold = walk_speed_threshold

@export_range(1.0, 8.0, 0.1) var run_speed_threshold: float = 3.5:
	set(value):
		run_speed_threshold = maxf(0.2, value)
		if _visual_config != null:
			_visual_config.run_speed_threshold = run_speed_threshold

@export_range(5.0, 60.0, 1.0) var animation_fps: float = 15.0:
	set(value):
		animation_fps = clampf(value, 5.0, 60.0)
		if _visual_config != null:
			_visual_config.animation_fps = animation_fps

@export_subgroup("Transitions & Landing Squash")
@export_range(0.02, 0.30, 0.01) var animation_blend_time: float = 0.10:
	set(value):
		animation_blend_time = clampf(value, 0.02, 0.30)
		if _visual_adapter != null:
			_visual_adapter.set_animation_blend_time(animation_blend_time)
		if _visual_config != null:
			_visual_config.animation_blend_time = animation_blend_time

@export_range(0.0, 0.50, 0.01) var landing_duration_sec: float = 0.24:
	set(value):
		landing_duration_sec = clampf(value, 0.0, 0.50)
		if _visual_config != null:
			_visual_config.landing_duration_sec = landing_duration_sec

@export_range(0.02, 0.40, 0.01) var landing_blend_time: float = 0.16:
	set(value):
		landing_blend_time = clampf(value, 0.02, 0.40)
		if _visual_config != null:
			_visual_config.landing_blend_time = landing_blend_time

@export_range(0.0, 0.12, 0.005) var landing_squash_depth: float = 0.04:
	set(value):
		landing_squash_depth = clampf(value, 0.0, 0.12)
		if _visual_adapter != null:
			_visual_adapter.set_landing_squash_depth(landing_squash_depth)
		if _visual_config != null:
			_visual_config.landing_squash_depth = landing_squash_depth

@export_range(5.0, 50.0, 1.0) var landing_recovery_speed: float = 24.0:
	set(value):
		landing_recovery_speed = clampf(value, 5.0, 50.0)
		if _visual_adapter != null:
			_visual_adapter.set_landing_recovery_speed(landing_recovery_speed)
		if _visual_config != null:
			_visual_config.landing_recovery_speed = landing_recovery_speed

@export_subgroup("Slash Trails & Debug Hitbox")
@export var show_debug_hitbox: bool = false:
	set(value):
		show_debug_hitbox = value
		if _visual_config != null:
			_visual_config.show_debug_hitbox = show_debug_hitbox

@export var slash_trail_enabled: bool = true:
	set(value):
		slash_trail_enabled = value
		if _visual_config != null:
			_visual_config.slash_trail_enabled = slash_trail_enabled

@export var slash_trail_color: Color = Color(1.0, 1.0, 1.0, 0.95):
	set(value):
		slash_trail_color = value
		if _visual_config != null:
			_visual_config.slash_trail_color = slash_trail_color

@export_range(0.5, 4.0, 0.1) var spin_disc_radius: float = 1.8:
	set(value):
		spin_disc_radius = maxf(0.5, value)
		if _visual_config != null:
			_visual_config.spin_disc_radius = spin_disc_radius

@export var spin_disc_color: Color = Color(1.0, 1.0, 1.0, 0.90):
	set(value):
		spin_disc_color = value
		if _visual_config != null:
			_visual_config.spin_disc_color = spin_disc_color

@export_group("Charge Attack Animation & VFX")
@export var charge_vfx_enabled: bool = true:
	set(value):
		charge_vfx_enabled = value
		if _visual_config != null:
			_visual_config.charge_vfx_enabled = charge_vfx_enabled

@export var charge_vfx_color: Color = Color(1.0, 1.0, 1.0, 0.92):
	set(value):
		charge_vfx_color = value
		if _visual_config != null:
			_visual_config.charge_vfx_color = charge_vfx_color

@export_range(0.05, 0.60, 0.01) var charge_sphere_max_radius: float = 0.22:
	set(value):
		charge_sphere_max_radius = maxf(0.05, value)
		if _visual_config != null:
			_visual_config.charge_sphere_max_radius = charge_sphere_max_radius

@export_range(0, 32, 1) var charge_kinetic_line_count: int = 12:
	set(value):
		charge_kinetic_line_count = clampi(value, 0, 32)
		if _visual_config != null:
			_visual_config.charge_kinetic_line_count = charge_kinetic_line_count

@export_range(0.25, 2.0, 0.05) var charge_kinetic_outer_radius: float = 0.85:
	set(value):
		charge_kinetic_outer_radius = maxf(0.25, value)
		if _visual_config != null:
			_visual_config.charge_kinetic_outer_radius = charge_kinetic_outer_radius

@export_range(0.5, 8.0, 0.1) var charge_kinetic_speed: float = 2.6:
	set(value):
		charge_kinetic_speed = maxf(0.5, value)
		if _visual_config != null:
			_visual_config.charge_kinetic_speed = charge_kinetic_speed

@export_range(10.0, 110.0, 1.0) var charge_pose_arm_back_deg: float = 55.0:
	set(value):
		charge_pose_arm_back_deg = clampf(value, 10.0, 110.0)
		if _visual_config != null:
			_visual_config.charge_pose_arm_back_deg = charge_pose_arm_back_deg

@export_range(0.0, 0.08, 0.005) var charge_ready_shake_amp: float = 0.025:
	set(value):
		charge_ready_shake_amp = maxf(0.0, value)
		if _visual_config != null:
			_visual_config.charge_ready_shake_amp = charge_ready_shake_amp

@export_subgroup("Blob Shadow")
@export_range(0.2, 2.5, 0.05) var max_shadow_scale: float = 1.0:
	set(value):
		max_shadow_scale = maxf(0.1, value)
		if _visual_config != null:
			_visual_config.max_shadow_scale = max_shadow_scale

@export_range(0.1, 1.5, 0.05) var min_shadow_scale: float = 0.45:
	set(value):
		min_shadow_scale = maxf(0.05, value)
		if _visual_config != null:
			_visual_config.min_shadow_scale = min_shadow_scale

@export_range(0.0, 1.0, 0.05) var max_shadow_alpha: float = 0.65:
	set(value):
		max_shadow_alpha = clampf(value, 0.0, 1.0)
		if _visual_config != null:
			_visual_config.max_shadow_alpha = max_shadow_alpha

@export_range(0.0, 1.0, 0.05) var min_shadow_alpha: float = 0.18:
	set(value):
		min_shadow_alpha = clampf(value, 0.0, 1.0)
		if _visual_config != null:
			_visual_config.min_shadow_alpha = min_shadow_alpha

# ==============================================================================
# 5. SILUETA DE OCLUSIÓN (X-RAY)
# ==============================================================================
@export_group("Occlusion Silhouette")
@export var silhouette_enabled: bool = false:
	set(value):
		silhouette_enabled = value
		if _visual_config != null:
			_visual_config.silhouette_enabled = value
		if _visual_adapter != null:
			_visual_adapter.set_silhouette_enabled(value)

@export var silhouette_color: Color = Color(1.0, 1.0, 1.0, 1.0):
	set(value):
		silhouette_color = value
		if _visual_config != null:
			_visual_config.silhouette_color = value
		if _visual_adapter != null:
			_visual_adapter.set_silhouette_color(value)

@export_range(0.0, 2.0, 0.05) var silhouette_occlusion_bias: float = 0.85:
	set(value):
		silhouette_occlusion_bias = value
		if _visual_config != null:
			_visual_config.silhouette_occlusion_bias = value
		if _visual_adapter != null:
			_visual_adapter.set_silhouette_occlusion_bias(value)

@export_range(0.0, 2.0, 0.05) var silhouette_min_height: float = 0.35:
	set(value):
		silhouette_min_height = value
		if _visual_config != null:
			_visual_config.silhouette_min_height = value
		if _visual_adapter != null:
			_visual_adapter.set_silhouette_min_height(value)

# ==============================================================================
# 6. POSES DE COMBO DE 3 GOLPES Y ESTELA DE PUNTA DE ESPADA (SPEC 91)
# ==============================================================================
@export_group("Combo Attack Poses (3-Hit)")
@export var attack_1_pose_profile: AttackPoseProfile = null:
	set(value):
		attack_1_pose_profile = value
		if _visual_config != null:
			_visual_config.attack_1_pose_profile = value
		if _visual_adapter != null:
			_visual_adapter.set_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_1, value)

@export var attack_2_pose_profile: AttackPoseProfile = null:
	set(value):
		attack_2_pose_profile = value
		if _visual_config != null:
			_visual_config.attack_2_pose_profile = value
		if _visual_adapter != null:
			_visual_adapter.set_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_2, value)

@export var attack_3_pose_profile: AttackPoseProfile = null:
	set(value):
		attack_3_pose_profile = value
		if _visual_config != null:
			_visual_config.attack_3_pose_profile = value
		if _visual_adapter != null:
			_visual_adapter.set_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_3, value)

@export_range(2, 32, 1) var trail_max_samples: int = 14:
	set(value):
		trail_max_samples = maxi(2, value)
		if _visual_config != null:
			_visual_config.trail_max_samples = trail_max_samples
		if _visual_adapter != null and _visual_adapter.get_trail_buffer() != null:
			_visual_adapter.get_trail_buffer().set_max_samples(trail_max_samples)

@export_range(0.25, 1.50, 0.02) var blade_tip_length: float = 0.72:
	set(value):
		blade_tip_length = maxf(0.20, value)
		if _visual_config != null:
			_visual_config.blade_tip_length = blade_tip_length

@export_group("Shader Painterly (Durazno)")
@export var enable_painterly_shader: bool = false:
	set(value):
		enable_painterly_shader = value
		if _visual_adapter != null:
			_visual_adapter.enable_painterly_shader = value
@export_range(0.5, 10.0, 0.1) var painterly_brush_scale: float = 2.4:
	set(value):
		painterly_brush_scale = value
		if _visual_adapter != null:
			_visual_adapter.painterly_brush_scale = value
@export_range(0.0, 5.0, 0.05) var painterly_normal_strength: float = 2.4:
	set(value):
		painterly_normal_strength = value
		if _visual_adapter != null:
			_visual_adapter.painterly_normal_strength = value
@export_range(0.0, 1.0, 0.02) var painterly_paint_variation: float = 0.25:
	set(value):
		painterly_paint_variation = value
		if _visual_adapter != null:
			_visual_adapter.painterly_paint_variation = value
@export var painterly_shadow_tint: Color = Color(0.58, 0.48, 0.70, 1.0):
	set(value):
		painterly_shadow_tint = value
		if _visual_adapter != null:
			_visual_adapter.painterly_shadow_tint = value
@export var painterly_lit_tint: Color = Color(1.06, 1.02, 0.95, 1.0):
	set(value):
		painterly_lit_tint = value
		if _visual_adapter != null:
			_visual_adapter.painterly_lit_tint = value


func set_silhouette_enabled(enabled: bool) -> void:
	self.silhouette_enabled = enabled


func is_silhouette_enabled() -> bool:
	return silhouette_enabled


func set_silhouette_color(color: Color) -> void:
	self.silhouette_color = color


func get_silhouette_color() -> Color:
	return silhouette_color


func set_silhouette_occlusion_bias(bias: float) -> void:
	self.silhouette_occlusion_bias = bias


func get_silhouette_occlusion_bias() -> float:
	return silhouette_occlusion_bias


func set_silhouette_min_height(height: float) -> void:
	self.silhouette_min_height = height


func get_silhouette_min_height() -> float:
	return silhouette_min_height


func set_lock_horizontal_movement(locked: bool) -> void:
	lock_horizontal_movement = locked


func set_combat_enabled(enabled: bool) -> void:
	combat_enabled = enabled
	if not enabled and _combat_core != null:
		_combat_core.reset()
	_sync_combat_stance_to_visuals()


func _sync_combat_stance_to_visuals() -> void:
	if _visual_core != null:
		_visual_core.set_combat_stance_enabled(combat_enabled)
	if _visual_adapter != null:
		_visual_adapter.set_combat_stance_poses(
			combat_idle_right_arm_deg,
			combat_idle_left_arm_deg,
			combat_idle_spine_deg,
			combat_walk_right_arm_deg,
			combat_idle_breath_amp
		)
		_visual_adapter.apply_combat_stance_mode(combat_enabled)


func is_combat_enabled() -> bool:
	return combat_enabled


func switch_model(new_model_path: String) -> void:
	if character_model_path == new_model_path:
		_apply_model_switch(new_model_path)
	else:
		character_model_path = new_model_path


func _sync_preset_enum_from_path(path: String) -> void:
	_updating_preset_internal = true
	var matched := false
	for key in PRESET_PATHS:
		if str(PRESET_PATHS[key]) == path:
			character_preset = key as CharacterPreset
			matched = true
			break
	if not matched:
		character_preset = CharacterPreset.CUSTOM_FILE
	_updating_preset_internal = false


func _apply_model_switch(new_model_path: String) -> void:
	if _visual_config != null:
		_visual_config.model_resource_path = new_model_path
	if _visual_adapter != null:
		_visual_adapter.switch_model(new_model_path)
		_bind_editor_top_animation_player()
	if _combat_core != null:
		_combat_core.reset()
	if _visual_core != null:
		_visual_core.reset_state()
		var on_floor := is_on_floor() or _force_floor_for_testing or simulate_walk_in_place or (velocity.y <= 0.05 and absf(position.y) <= 0.3)
		_visual_core.update_visuals(on_floor, 0.0, false, position.y, 0.0, 0.0)


func _on_weapon_visual_profile_changed() -> void:
	if _visual_adapter != null:
		_visual_adapter.set_weapon_visual_profile(weapon_visual_profile)


func set_magic_caster(caster: MagicCasterCore) -> void:
	_magic_caster_core = caster


func get_magic_caster() -> MagicCasterCore:
	return _magic_caster_core


func set_target_ring_aim_position(ring_pos: Vector3) -> void:
	_manual_target_ring_pos = ring_pos


func set_force_floor_for_testing(force: bool) -> void:
	_force_floor_for_testing = force


func _ready() -> void:
	if not Engine.is_editor_hint() and not is_in_group("player"):
		add_to_group("player")
	if _locomotion_core == null:
		setup(null, capsule_height, capsule_radius)
	if not Engine.is_editor_hint():
		_ensure_player_hp_hud()
		_ensure_player_debug_label()


func _ensure_player_debug_label() -> void:
	if Engine.is_editor_hint() or _player_debug_label != null:
		return
	_player_debug_label = Label3D.new()
	_player_debug_label.name = "PlayerDebugStatusLabel"
	_player_debug_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_player_debug_label.no_depth_test = true
	_player_debug_label.font_size = 24
	_player_debug_label.outline_size = 6
	_player_debug_label.position = Vector3(0.0, 2.05, 0.0)
	_player_debug_label.visible = false
	add_child(_player_debug_label)


func get_debug_status_label() -> Label3D:
	return _player_debug_label


func _sync_player_debug_label() -> void:
	if _player_debug_label == null:
		return
	if not show_debug_status:
		_player_debug_label.visible = false
		return
	if _damage_receiver.stun_timer_sec > 0.0:
		_player_debug_label.visible = true
		_player_debug_label.text = "STUN %.2fs" % _damage_receiver.stun_timer_sec
		_player_debug_label.modulate = Color(1.0, 0.28, 0.22, 1.0)
	elif _damage_receiver.invuln_timer_sec > 0.0:
		_player_debug_label.visible = true
		_player_debug_label.text = "I-FRAMES %.2fs" % _damage_receiver.invuln_timer_sec
		_player_debug_label.modulate = Color(1.0, 0.85, 0.25, 1.0)
	else:
		_player_debug_label.visible = false


func _ensure_player_hp_hud() -> void:
	if Engine.is_editor_hint() or not show_player_hp_hud:
		return
	if _player_hp_hud == null:
		_player_hp_hud = GodotPlayerHealthHud.new()
		_player_hp_hud.name = "PlayerHealthHud"
	HudViewportHostHelper.attach_hud_layer(self, _player_hp_hud)
	_sync_player_hp_hud()


func _exit_tree() -> void:
	if _player_hp_hud != null:
		HudViewportHostHelper.detach_hud_layer(_player_hp_hud)
		_player_hp_hud = null


func _sync_player_hp_hud() -> void:
	if _player_hp_hud == null:
		return
	var stats: ClavatStatsCore = get_stats_core()
	_player_hp_hud.set_vitals(
		stats.get_current_hp(),
		stats.get_max_hp(),
		stats.get_current_sp(),
		stats.get_max_sp()
	)
	_player_hp_hud.set_hud_visible(show_player_hp_hud and not _ai_controlled)


func get_player_hp_hud() -> GodotPlayerHealthHud:
	return _player_hp_hud


func bind_stats_core(stats: ClavatStatsCore) -> void:
	_stats_core = stats
	_sync_player_hp_hud()


func get_stats_core() -> ClavatStatsCore:
	if _stats_core == null:
		_stats_core = ClavatStatsCore.new()
	return _stats_core


func is_invulnerable() -> bool:
	return _damage_receiver.is_invulnerable()


func get_invuln_timer_sec() -> float:
	return _damage_receiver.invuln_timer_sec


func is_player_stunned() -> bool:
	return _damage_receiver.is_stunned()


func get_stun_timer_sec() -> float:
	return _damage_receiver.stun_timer_sec


func set_has_active_party(active: bool) -> void:
	_damage_receiver.has_active_party = active


func is_player_alive() -> bool:
	return get_stats_core().is_alive()


func receive_enemy_hit(
	raw_damage: int,
	knockback_dir: Vector3,
	knockback_speed: float,
	swing_id: int = -1,
	invuln_sec: float = 0.8,
	stun_sec: float = 0.22
) -> int:
	if _combat_core != null and _combat_core.is_dash_invulnerable():
		return 0
	var stats: ClavatStatsCore = get_stats_core()
	var res: Dictionary = _damage_receiver.receive_hit(
		stats, raw_damage, knockback_dir, knockback_speed, swing_id, invuln_sec, stun_sec
	)
	if not bool(res.get("applied", false)):
		return 0

	var dealt: int = int(res.get("dealt", 0))
	player_hit.emit(dealt, int(res.get("current_hp", 0)), int(res.get("max_hp", 1)))
	_trigger_camera_shake(0.22, 0.24)
	if bool(res.get("defeated", false)):
		if _visual_core != null:
			_visual_core.trigger_death_sequence(not bool(res.get("auto_revived", false)))
		player_defeated.emit()
	_sync_player_hp_hud()
	_sync_player_debug_label()
	return dealt


func _trigger_camera_shake(intensity: float, duration_sec: float) -> void:
	if not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	for cam_node in tree.get_nodes_in_group("follow_camera"):
		if cam_node != null and cam_node.has_method("trigger_shake"):
			cam_node.trigger_shake(intensity, duration_sec)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if _visual_adapter != null:
			_visual_adapter.cleanup_visual_materials()
		return
	if not Engine.is_editor_hint():
		return
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		var top_ap := get_node_or_null("AnimationPlayer") as AnimationPlayer
		if top_ap != null:
			if top_ap.has_animation_library(""):
				top_ap.remove_animation_library("")
			top_ap.root_node = NodePath(".")
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		_bind_editor_top_animation_player()
		_sync_collision_capsule()


func enable_auto_physics_step(enabled: bool = true) -> void:
	auto_physics_step = enabled
	if not enabled:
		velocity = Vector3.ZERO
		if _visual_core != null:
			_visual_core.update_visuals(true, 0.0, false, position.y, 0.0, 0.0)


func cancel_active_actions_for_ui_pause() -> void:
	velocity = Vector3.ZERO
	if _combat_core != null:
		_combat_core.reset()
	if _magic_caster_core != null:
		_magic_caster_core.cancel_channeling()
	if _visual_core != null:
		_visual_core.update_visuals(true, 0.0, false, position.y, 0.0, 0.0)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		sync_editor_animation_preview()


func sync_editor_animation_preview() -> void:
	if _visual_adapter != null:
		_visual_adapter.sync_editor_animation_player_dock_preview(slash_trail_enabled)
	var ap := get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap == null and _visual_adapter != null:
		ap = _visual_adapter.get_animation_player()
	var anim_name: String = ""
	if ap != null:
		anim_name = String(ap.current_animation)
		if anim_name == "":
			anim_name = String(ap.assigned_animation)
	var is_jump_anim: bool = is_editor_jump_animation_name(anim_name)
	if is_jump_anim != _editor_anim_is_jump_preview:
		_editor_anim_is_jump_preview = is_jump_anim
		_sync_collision_capsule()


func is_editor_jump_animation_name(anim_name: String) -> bool:
	var lower: String = anim_name.to_lower()
	return lower == "jump" or lower.ends_with("_jump")


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if auto_physics_step:
		step_physics(delta)


func set_carrying_state(carrying: bool, speed_mult: float = 0.80) -> void:
	_is_carrying_object = carrying
	_carry_speed_multiplier = speed_mult if carrying else 1.0


func trigger_lift_throw_animation() -> void:
	if _visual_core != null:
		_visual_core.trigger_lift_throw()


func is_carrying_object() -> bool:
	return _is_carrying_object


func set_carryable_near(near: bool) -> void:
	_carryable_near = near


func is_carryable_near() -> bool:
	return _carryable_near


func is_push_box_active() -> bool:
	return _push_box_active


func set_interaction_suppresses_combat(suppressed: bool) -> void:
	_interaction_suppresses_combat = suppressed


func is_interaction_combat_suppressed() -> bool:
	return _interaction_suppresses_combat


func transform_dpad_to_world_xz(dpad: Vector2) -> Vector2:
	var mag: float = dpad.length()
	if mag <= 0.0001:
		return Vector2.ZERO
	if _locomotion_config != null:
		var world_dir: Vector2 = PlayerLocomotionConfig.resolve_direction_vector(
			dpad,
			0.01,
			false,
			_locomotion_config.camera_relative_axes,
			_locomotion_config.camera_yaw_offset_rad
		)
		return world_dir * minf(mag, 1.0)
	return dpad


func is_busy_for_push_box() -> bool:
	if _is_carrying_object:
		return true
	if _carryable_near and not _push_box_active:
		return true
	if _combat_core != null and _combat_core.get_state() != MeleeCombatCore.STATE_IDLE:
		return true
	if _magic_caster_core != null and _magic_caster_core.is_channeling():
		return true
	return false


func set_push_box_near(near: bool) -> void:
	_push_box_near = near


func apply_push_box_coupling(push_state: String, aligned_pos: Vector3, facing_dir: Vector3) -> void:
	_push_box_active = true
	_push_box_state = push_state
	_push_box_aligned_pos = aligned_pos
	_push_box_facing_dir = facing_dir


func clear_push_box_coupling() -> void:
	_push_box_active = false
	_push_box_state = ""


func set_simulate_walk_in_place(simulate: bool) -> void:
	simulate_walk_in_place = simulate


func get_input_adapter() -> GodotPlayerInputAdapter:
	return _input_adapter


var _ai_controlled: bool = false


func set_ai_controlled(enabled: bool) -> void:
	_ai_controlled = enabled
	if _input_adapter != null:
		_input_adapter.set_ignore_hardware_inputs(enabled)
	_sync_player_hp_hud()
	if _input_adapter != null:
		_input_adapter.set_ignore_hardware_inputs(enabled)


func is_ai_controlled() -> bool:
	return _ai_controlled


func apply_ai_drive(move_dir_xz: Vector2, trigger_attack: bool) -> void:
	if not _ai_controlled or _input_adapter == null:
		return
	_input_adapter.set_simulated_axis(JOY_AXIS_LEFT_X, move_dir_xz.x)
	_input_adapter.set_simulated_axis(JOY_AXIS_LEFT_Y, move_dir_xz.y)
	_input_adapter.set_simulated_button(JOY_BUTTON_B, trigger_attack)


func get_combat_config() -> MeleeCombatConfig:
	return _combat_config


func set_combat_arena(arena: Variant) -> void:
	_combat_arena_ref = arena


func _resolve_combat_arena() -> Variant:
	if _combat_arena_ref != null and is_instance_valid(_combat_arena_ref):
		return _combat_arena_ref
	var p := get_parent()
	if p != null:
		var parent_arena: Variant = p.get("_combat_arena")
		if parent_arena != null and is_instance_valid(parent_arena):
			_combat_arena_ref = parent_arena
			return _combat_arena_ref
		for child in p.get_children():
			if child.has_method("get_living_target_positions"):
				_combat_arena_ref = child
				return _combat_arena_ref
	return null


func setup(arena_config: ArenaLayoutConfig = null, height: float = -1.0, radius: float = -1.0) -> void:
	_arena_config = arena_config
	if height > 0.0:
		capsule_height = height
	if radius > 0.0:
		capsule_radius = radius

	if _locomotion_config == null:
		_locomotion_config = PlayerLocomotionConfig.new()
	if _input_adapter == null:
		_input_adapter = GodotPlayerInputAdapter.new()
	if _locomotion_core == null:
		_locomotion_core = PlayerLocomotionCore.new(_locomotion_config, _input_adapter)

	if _combat_config == null:
		_combat_config = MeleeCombatConfig.new()
	if _combat_core == null:
		_combat_core = MeleeCombatCore.new(_combat_config, _input_adapter)

	if _visual_config == null:
		_visual_config = CharacterVisualConfig.new()

	_sync_all_configs_from_exports()

	if _visual_adapter == null:
		_build_character_nodes(capsule_height, capsule_radius)
		_visual_adapter = GodotCharacterVisualAdapter.new(_visual_pivot, self, _visual_config)
		if weapon_visual_profile != null:
			_visual_adapter.set_weapon_visual_profile(weapon_visual_profile)
	else:
		_sync_collision_capsule()

	_bind_editor_top_animation_player()

	_visual_adapter.set_walk_animation_speed(walk_animation_speed)
	_visual_adapter.set_animation_blend_time(animation_blend_time)
	_visual_adapter.set_landing_squash_depth(landing_squash_depth)
	_visual_adapter.set_landing_recovery_speed(landing_recovery_speed)
	_visual_adapter.set_silhouette_enabled(silhouette_enabled)
	_visual_adapter.set_silhouette_color(silhouette_color)
	_visual_adapter.set_silhouette_occlusion_bias(silhouette_occlusion_bias)
	_visual_adapter.set_silhouette_min_height(silhouette_min_height)
	_visual_adapter.enable_painterly_shader = enable_painterly_shader
	_visual_adapter.painterly_brush_scale = painterly_brush_scale
	_visual_adapter.painterly_normal_strength = painterly_normal_strength
	_visual_adapter.painterly_paint_variation = painterly_paint_variation
	_visual_adapter.painterly_shadow_tint = painterly_shadow_tint
	_visual_adapter.painterly_lit_tint = painterly_lit_tint

	if _visual_core == null:
		_visual_core = CharacterVisualCore.new(_visual_config, _visual_adapter)
	_visual_core.update_visuals(true, 0.0, false, position.y, 0.0, 0.0)


func _recalculate_metric_jump() -> void:
	if not use_metric_jump:
		return
	var h: float = maxf(0.2, target_jump_height)
	var t: float = maxf(0.08, jump_time_to_apex)
	jump_velocity = (2.0 * h) / t
	gravity = (2.0 * h) / (t * t)


func _sync_all_configs_from_exports() -> void:
	if _locomotion_config != null:
		_locomotion_config.move_speed = move_speed
		_locomotion_config.use_metric_jump = use_metric_jump
		_locomotion_config.target_jump_height = target_jump_height
		_locomotion_config.jump_time_to_apex = jump_time_to_apex
		_locomotion_config.jump_velocity = jump_velocity
		_locomotion_config.gravity = gravity
		_locomotion_config.max_fall_speed = max_fall_speed
		_locomotion_config.dpad_deadzone = dpad_deadzone
		_locomotion_config.quantize_8_directions = quantize_8_directions
		_locomotion_config.camera_relative_axes = camera_relative_axes
		_locomotion_config.smooth_character_turn = smooth_character_turn
		_locomotion_config.turn_speed_rad_per_sec = turn_speed_rad_per_sec

	if _combat_config != null:
		_combat_config.attack_1_damage = attack_1_damage
		_combat_config.attack_2_damage = attack_2_damage
		_combat_config.attack_3_damage = attack_3_damage
		_combat_config.charge_attack_damage = charge_attack_damage
		_combat_config.jump_attack_damage = jump_attack_damage
		_combat_config.jump_attack_hangtime_frames = jump_attack_hangtime_frames
		_combat_config.jump_attack_use_natural_gravity = jump_attack_use_natural_gravity
		_combat_config.jump_attack_plunge_speed_fx32 = MeleeCombatConfig.mps_to_fx32_per_frame(jump_attack_plunge_speed_mps)
		_combat_config.melee_reach = melee_reach
		_combat_config.charge_attack_radius = charge_attack_radius
		_combat_config.attack_2_step_fx32 = attack_2_step_fx32
		_combat_config.attack_3_step_fx32 = attack_3_step_fx32
		_combat_config.attack_1_hitstop_frames = attack_1_hitstop_frames
		_combat_config.attack_2_hitstop_frames = attack_2_hitstop_frames
		_combat_config.attack_3_hitstop_frames = attack_3_hitstop_frames
		_combat_config.attack_1_knockback_fx32 = attack_1_knockback_fx32
		_combat_config.attack_2_knockback_fx32 = attack_2_knockback_fx32
		_combat_config.attack_3_knockback_fx32 = attack_3_knockback_fx32
		_combat_config.charge_attack_knockback_fx32 = charge_attack_knockback_fx32
		_combat_config.jump_attack_knockback_fx32 = jump_attack_knockback_fx32
		_combat_config.knockback_damping_per_frame = knockback_damping_per_frame

	if _visual_config != null:
		if character_model_path != "" and ResourceLoader.exists(character_model_path):
			_visual_config.model_resource_path = character_model_path
		_visual_config.durazno_model_scale = durazno_model_scale
		if _visual_adapter != null:
			_visual_adapter.set_durazno_model_scale(durazno_model_scale)
		_visual_config.walk_animation_speed = walk_animation_speed
		_visual_config.run_animation_speed = run_animation_speed
		_visual_config.walk_speed_threshold = walk_speed_threshold
		_visual_config.run_speed_threshold = run_speed_threshold
		_visual_config.animation_fps = animation_fps
		_visual_config.animation_blend_time = animation_blend_time
		_visual_config.landing_duration_sec = landing_duration_sec
		_visual_config.landing_blend_time = landing_blend_time
		_visual_config.landing_squash_depth = landing_squash_depth
		_visual_config.landing_recovery_speed = landing_recovery_speed
		_visual_config.show_debug_hitbox = show_debug_hitbox
		_visual_config.slash_trail_enabled = slash_trail_enabled
		_visual_config.slash_trail_color = slash_trail_color
		_visual_config.spin_disc_radius = spin_disc_radius
		_visual_config.spin_disc_color = spin_disc_color
		_visual_config.charge_vfx_enabled = charge_vfx_enabled
		_visual_config.charge_vfx_color = charge_vfx_color
		_visual_config.charge_sphere_max_radius = charge_sphere_max_radius
		_visual_config.charge_kinetic_line_count = charge_kinetic_line_count
		_visual_config.charge_kinetic_outer_radius = charge_kinetic_outer_radius
		_visual_config.charge_kinetic_speed = charge_kinetic_speed
		_visual_config.charge_pose_arm_back_deg = charge_pose_arm_back_deg
		_visual_config.charge_ready_shake_amp = charge_ready_shake_amp
		_visual_config.max_shadow_scale = max_shadow_scale
		_visual_config.min_shadow_scale = min_shadow_scale
		_visual_config.max_shadow_alpha = max_shadow_alpha
		_visual_config.min_shadow_alpha = min_shadow_alpha
		_visual_config.silhouette_enabled = silhouette_enabled
		_visual_config.silhouette_color = silhouette_color
		_visual_config.silhouette_occlusion_bias = silhouette_occlusion_bias
		_visual_config.silhouette_min_height = silhouette_min_height
		_visual_config.combat_config = _combat_config
		_visual_config.trail_max_samples = trail_max_samples
		_visual_config.blade_tip_length = blade_tip_length
		if attack_1_pose_profile != null:
			_visual_config.attack_1_pose_profile = attack_1_pose_profile
		if attack_2_pose_profile != null:
			_visual_config.attack_2_pose_profile = attack_2_pose_profile
		if attack_3_pose_profile != null:
			_visual_config.attack_3_pose_profile = attack_3_pose_profile
	_sync_combat_sfx_to_visual_adapter()
	_sync_combat_stance_to_visuals()


func step_physics(delta: float, already_polled: bool = false) -> void:
	if _input_adapter == null or _locomotion_core == null or _combat_core == null:
		return

	if not already_polled:
		_input_adapter.poll_frame()

	if _locomotion_config != null and _locomotion_config.camera_relative_axes:
		_sync_camera_yaw_from_viewport()

	var on_floor_before := is_on_floor() or _force_floor_for_testing or simulate_walk_in_place
	var suppress_actions: bool = _push_box_active or _interaction_suppresses_combat or _is_carrying_object
	var instant_magic: bool = _magic_caster_core != null and _magic_caster_core.is_instant_cast_mode()
	var holding_y := (not instant_magic) and on_floor_before and _input_adapter.is_button_y_held() and combat_enabled and not suppress_actions
	var next_facing_rad: float = _locomotion_core.get_facing_angle_rad()
	if combat_enabled and _combat_core != null and not suppress_actions:
		next_facing_rad = _combat_core.step_combat(
			on_floor_before,
			holding_y,
			_locomotion_core.get_facing_angle_rad(),
			_locomotion_config.dpad_deadzone,
			delta,
			_is_carrying_object,
			_locomotion_config.quantize_8_directions,
			_locomotion_config.camera_relative_axes,
			_locomotion_config.camera_yaw_offset_rad
		)
	else:
		if _combat_core != null and _combat_core.get_state() != MeleeCombatCore.STATE_IDLE:
			_combat_core.reset()

	# Si está canalizando magia con Target Ring activo, orientar al personaje hacia el centro del glifo
	if holding_y:
		var has_ring_pos: bool = false
		var ring_p := Vector3.ZERO
		if _magic_caster_core != null and _magic_caster_core.is_channeling() and _magic_caster_core.has_active_ring():
			ring_p = _magic_caster_core.get_active_ring_position()
			has_ring_pos = true
		elif _manual_target_ring_pos.x != INF:
			ring_p = _manual_target_ring_pos
			has_ring_pos = true

		if has_ring_pos:
			var player_p := global_position if is_inside_tree() else position
			var diff := ring_p - player_p
			if Vector2(diff.x, diff.z).length_squared() > 0.001:
				next_facing_rad = atan2(diff.x, diff.z)

	_locomotion_core.set_facing_angle_rad(next_facing_rad)

	var in_attack_lock: bool = _combat_core.is_in_attack_lock()
	var brake_step: bool = false
	if in_attack_lock and not _combat_core.is_dashing():
		var arena: Variant = _resolve_combat_arena()
		if arena != null and arena.has_method("get_living_target_positions"):
			var target_positions: Array[Vector3] = arena.get_living_target_positions()
			var self_pos: Vector3 = global_position if is_inside_tree() else position
			brake_step = _combat_core.should_brake_step_for_targets(self_pos, next_facing_rad, target_positions)
	var step_vel: Vector3 = _combat_core.get_step_forward_velocity(next_facing_rad, brake_step)
	var speed_mult: float = _combat_core.get_move_speed_multiplier() * _carry_speed_multiplier
	var is_hitstopped: bool = _combat_core.get_hitstop_frames_remaining() > 0
	var jump_cancelled: bool = _combat_core.consume_jump_cancel_request()
	var atk3_jump_imp: float = _combat_core.consume_attack_3_jump_impulse()
	var prev_horiz_vel := Vector2(velocity.x, velocity.z)

	velocity = _locomotion_core.compute_velocity(
		velocity,
		on_floor_before,
		delta,
		speed_mult,
		step_vel,
		in_attack_lock,
		in_attack_lock or holding_y or _push_box_active
	)
	if atk3_jump_imp > 0.0 and on_floor_before:
		velocity.y = atk3_jump_imp
	elif jump_cancelled and on_floor_before and _locomotion_config != null:
		velocity.y = _locomotion_config.jump_velocity

	if _combat_core != null:
		if _combat_core.is_jump_attack_hangtime():
			if prev_horiz_vel.length_squared() > 0.01:
				velocity.x = prev_horiz_vel.x
				velocity.z = prev_horiz_vel.y
			velocity.y = maxf(velocity.y * 0.80, -1.5)
		elif _combat_core.is_jump_attack_plunging():
			if not jump_attack_use_natural_gravity:
				var forward_speed: float = maxf(prev_horiz_vel.length(), step_vel.length())
				if forward_speed > 0.01 and step_vel.length_squared() > 0.001:
					var forward_norm := Vector2(step_vel.x, step_vel.z).normalized()
					velocity.x = forward_norm.x * forward_speed
					velocity.z = forward_norm.y * forward_speed
				var plunge_spd: float = _combat_core.get_jump_attack_plunge_speed()
				velocity.y = move_toward(velocity.y, -plunge_spd, plunge_spd * 14.0 * maxf(delta, 0.0166))
		elif _combat_core.is_jump_attack_landing():
			velocity.x *= 0.35
			velocity.z *= 0.35

	var raw_input_speed: float = Vector2(velocity.x, velocity.z).length()

	var dmg_step: Dictionary = _damage_receiver.step(delta)
	if bool(dmg_step.get("stunned", false)):
		velocity.x = 0.0
		velocity.z = 0.0
	_sync_player_hp_hud()
	_sync_player_debug_label()
	var kb_vel: Vector3 = dmg_step.get("knockback_velocity", Vector3.ZERO)
	if kb_vel.length_squared() > 0.001:
		velocity.x += kb_vel.x
		velocity.z += kb_vel.z
	var kb_up: float = float(dmg_step.get("up_impulse", 0.0))
	if kb_up > 0.0:
		velocity.y = maxf(velocity.y, kb_up)

	if lock_horizontal_movement:
		velocity.x = 0.0
		velocity.z = 0.0

	if _push_box_active:
		velocity.x = 0.0
		velocity.z = 0.0
		if _push_box_facing_dir.length_squared() > 0.001:
			_locomotion_core.set_facing_angle_rad(atan2(_push_box_facing_dir.x, _push_box_facing_dir.z))

	if not is_hitstopped and is_inside_tree():
		move_and_slide()

	if _push_box_active and not lock_horizontal_movement:
		if is_inside_tree():
			global_position.x = _push_box_aligned_pos.x
			global_position.z = _push_box_aligned_pos.z
		else:
			position.x = _push_box_aligned_pos.x
			position.z = _push_box_aligned_pos.z

	if lock_horizontal_movement:
		if is_inside_tree():
			global_position.x = 0.0
			global_position.z = 0.0
		else:
			position.x = 0.0
			position.z = 0.0

	if _arena_config != null:
		var current_p := global_position if is_inside_tree() else position
		var resolved_pos: Vector3 = _arena_config.resolve_wall_collisions(current_p, capsule_radius)
		if is_inside_tree():
			global_position.x = resolved_pos.x
			global_position.z = resolved_pos.z
		else:
			position.x = resolved_pos.x
			position.z = resolved_pos.z

	if _visual_pivot != null:
		var target_yaw: float = _locomotion_core.get_facing_angle_rad()
		if _locomotion_config != null and _locomotion_config.smooth_character_turn and delta > 0.0:
			var t_weight: float = clampf(1.0 - exp(-_locomotion_config.turn_speed_rad_per_sec * delta), 0.0, 1.0)
			_visual_pivot.rotation.y = lerp_angle(_visual_pivot.rotation.y, target_yaw, t_weight)
		else:
			_visual_pivot.rotation.y = target_yaw

	if _visual_adapter != null:
		_visual_adapter.update_motion_frame(delta)

	var current_on_floor := is_on_floor() or (_force_floor_for_testing and velocity.y <= 0.05) or simulate_walk_in_place
	if _was_airborne_prev and current_on_floor and not simulate_walk_in_place:
		if _visual_adapter != null and _prev_vertical_velocity < -0.5:
			_visual_adapter.trigger_landing_squash(_prev_vertical_velocity)
	_was_airborne_prev = not current_on_floor
	_prev_vertical_velocity = velocity.y

	_update_dynamic_jump_collider(current_on_floor, delta)

	if _visual_core != null and _visual_adapter != null:
		var horiz_speed := Vector2(velocity.x, velocity.z).length()
		if simulate_walk_in_place:
			horiz_speed = maxf(horiz_speed, 3.5)
		elif lock_horizontal_movement and raw_input_speed > 0.05:
			horiz_speed = raw_input_speed
		var ground_y := _visual_adapter.detect_ground_y(-9999.0)
		var has_center_ground: bool = ground_y > -9000.0
		var current_y := global_position.y if is_inside_tree() else position.y
		var is_edge_graze: bool = _was_airborne_prev and has_center_ground and (current_y - ground_y) > 0.30 and absf(velocity.y) < 1.5
		var is_airborne: bool = (not is_on_floor()) or velocity.y > 0.05 or is_edge_graze
		var on_floor_visual: bool = (not is_airborne) or (_force_floor_for_testing and velocity.y <= 0.05) or simulate_walk_in_place
		var shadow_ground_y: float = ground_y if has_center_ground else 0.0
		_visual_adapter.set_charge_progress(_combat_core.get_charge_progress())
		_visual_adapter.set_charge_move_speed(horiz_speed)
		_visual_adapter.set_jump_attack_landing(_combat_core.is_jump_attack_landing(), _combat_core.get_landing_recovery_frame())
		_visual_adapter.apply_hitstop_micro_shake(is_hitstopped, delta, hitstop_micro_shake_amp)
		_visual_core.set_combat_stance_enabled(combat_enabled)
		var override_visual_state: String = _combat_core.get_state()
		if _push_box_active:
			override_visual_state = CharacterVisualConfig.STATE_PULL if _push_box_state == PushBoxInteractionCore.STATE_PULLING else CharacterVisualConfig.STATE_PUSH
		var is_casting_visual: bool = _locomotion_core.is_target_ring_stance() and not (_push_box_active or _interaction_suppresses_combat or _is_carrying_object)
		if _magic_caster_core != null and _magic_caster_core.consume_cast_release_trigger():
			_visual_core.trigger_cast_release()
		_visual_core.update_visuals(
			on_floor_visual,
			horiz_speed,
			is_casting_visual,
			current_y,
			shadow_ground_y,
			delta,
			override_visual_state,
			is_hitstopped,
			is_player_stunned(),
			not is_player_alive(),
			_is_carrying_object
		)


func get_locomotion_core() -> PlayerLocomotionCore:
	return _locomotion_core


func get_combat_core() -> MeleeCombatCore:
	return _combat_core


func _sync_combat_sfx_to_visual_adapter() -> void:
	if _visual_adapter == null:
		return
	_visual_adapter.set_combat_sfx_streams({
		"swing_light": sfx_swing_light,
		"swing_heavy": sfx_swing_heavy,
		"hit_impact": sfx_hit_impact,
	}, sfx_pitch_min, sfx_pitch_max)


func get_visual_core() -> CharacterVisualCore:
	return _visual_core


func get_visual_adapter() -> GodotCharacterVisualAdapter:
	return _visual_adapter


func get_visual_config() -> CharacterVisualConfig:
	return _visual_config


func get_locomotion_config() -> PlayerLocomotionConfig:
	return _locomotion_config


func get_current_collider_tuck() -> float:
	return _current_collider_tuck


func _update_dynamic_jump_collider(on_floor_state: bool, _delta: float) -> void:
	if _locomotion_core == null:
		return
	var in_tree: bool = is_inside_tree()
	var current_y: float = global_position.y if in_tree else position.y
	var ground_y: float = -9999.0
	var has_ground: bool = false
	if _visual_adapter != null and in_tree:
		ground_y = _visual_adapter.detect_ground_y(-9999.0)
		has_ground = ground_y > -9000.0

	var step_res: Dictionary = _locomotion_core.compute_dynamic_collider_step(
		dynamic_jump_collider,
		jump_collider_tuck,
		capsule_height,
		_current_collider_tuck,
		on_floor_state,
		current_y,
		ground_y,
		has_ground,
		in_tree,
		snap_y_on_tuck_restore
	)
	var target_tuck: float = float(step_res.get("target_tuck", 0.0))
	var y_comp: float = float(step_res.get("y_compensation", 0.0))
	if y_comp > 0.0 and in_tree:
		global_position.y += y_comp
	if not is_equal_approx(_current_collider_tuck, target_tuck):
		_current_collider_tuck = target_tuck
		_sync_collision_capsule()


func _sync_collision_capsule() -> void:
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision == null:
		return
	var effective_tuck: float = 0.0
	if dynamic_jump_collider:
		if Engine.is_editor_hint() and (preview_jump_collider_in_editor or _editor_anim_is_jump_preview):
			effective_tuck = jump_collider_tuck
		else:
			effective_tuck = _current_collider_tuck
	effective_tuck = clampf(effective_tuck, 0.0, maxf(0.0, capsule_height - 0.5))
	var effective_height: float = maxf(0.5, capsule_height - effective_tuck)
	collision.position = Vector3(0.0, effective_tuck + (effective_height * 0.5), 0.0)
	var capsule := collision.shape as CapsuleShape3D
	if capsule != null:
		capsule.height = effective_height
		capsule.radius = capsule_radius


func _build_character_nodes(height: float, radius: float) -> void:
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision == null:
		collision = CollisionShape3D.new()
		collision.name = "CollisionShape3D"
		var capsule_shape := CapsuleShape3D.new()
		capsule_shape.height = height
		capsule_shape.radius = radius
		collision.shape = capsule_shape
		collision.position = Vector3(0.0, height * 0.5, 0.0)
		add_child(collision)
	else:
		collision.position = Vector3(0.0, height * 0.5, 0.0)
		var capsule := collision.shape as CapsuleShape3D
		if capsule == null:
			capsule = CapsuleShape3D.new()
			collision.shape = capsule
		capsule.height = height
		capsule.radius = radius

	if _visual_pivot == null:
		_visual_pivot = get_node_or_null("VisualPivot") as Node3D
	if _visual_pivot == null:
		_visual_pivot = Node3D.new()
		_visual_pivot.name = "VisualPivot"
		add_child(_visual_pivot)
	else:
		for child in _visual_pivot.get_children():
			_visual_pivot.remove_child(child)
			child.free()

	# Limpiar también cualquier VisualPivot duplicado residual en el árbol del jugador
	for p_child in get_children():
		if p_child != _visual_pivot and String(p_child.name).begins_with("VisualPivot"):
			remove_child(p_child)
			p_child.free()


func _bind_editor_top_animation_player() -> void:
	if _visual_adapter == null:
		return
	var top_ap := get_node_or_null("AnimationPlayer") as AnimationPlayer
	if top_ap == null:
		top_ap = AnimationPlayer.new()
		top_ap.name = "AnimationPlayer"
		add_child(top_ap)
	_visual_adapter.set_editor_top_animation_player(top_ap)


func _sync_camera_yaw_from_viewport() -> void:
	var cam := GodotFollowCameraAdapter.resolve_active_camera_for_node(self)
	if cam == null:
		return
	var basis_z := cam.global_transform.basis.z
	var horiz_sq := basis_z.x * basis_z.x + basis_z.z * basis_z.z
	if horiz_sq > 0.0001:
		_locomotion_config.camera_yaw_offset_rad = atan2(-basis_z.x, basis_z.z)
