@tool
class_name GodotWyvernBoss
extends Node3D
## Adaptador 3D Editor-Friendly para el Jefe Wyvern (`wyvern.glb`).
## Diseñado para modo @tool, permitiendo al Level Designer posicionarlo, rotarlo,
## escalarlo y ajustar sus físicas, IA y animaciones directamente en el viewport 3D de Godot.

signal defeated(boss_node: GodotWyvernBoss, world_pos: Vector3, gil_amount: int, magicite_count: int)

enum WyvernAnimation {
	IDLE,
	WALK,
	RUN,
	DEATH,
}

const WYVERN_ANIMATION_NAMES: Array[String] = [
	"Idle",
	"Walk",
	"Run",
	"Death",
]

@export_group("Modelo 3D")
@export_file("*.glb", "*.fbx") var model_path: String = "res://assets/models/enemies/wyvern.glb":
	set(v):
		model_path = v
		if is_inside_tree():
			_rebuild_model()

@export var boss_scale: Vector3 = Vector3(1.2, 1.2, 1.2):
	set(v):
		boss_scale = v
		if _visual_pivot != null:
			_visual_pivot.scale = boss_scale

@export_group("Animación")
@export var active_animation: WyvernAnimation = WyvernAnimation.IDLE:
	set(v):
		active_animation = v
		if is_inside_tree():
			_play_active_animation()

@export var play_in_editor: bool = true:
	set(v):
		play_in_editor = v
		if is_inside_tree():
			_play_active_animation()

@export_range(0.1, 3.0, 0.1) var animation_speed: float = 1.0:
	set(v):
		animation_speed = v
		if _anim_player != null:
			_anim_player.speed_scale = animation_speed

@export_group("Colisión y Físicas")
@export var enable_collision: bool = true:
	set(v):
		enable_collision = v
		if _collision_shape != null:
			_collision_shape.disabled = not enable_collision

@export_range(0.2, 5.0, 0.1) var collider_radius: float = 1.0:
	set(v):
		collider_radius = v
		_sync_collider()

@export_range(0.5, 8.0, 0.1) var collider_height: float = 2.4:
	set(v):
		collider_height = v
		_sync_collider()

@export var collider_offset_y: float = 1.2:
	set(v):
		collider_offset_y = v
		_sync_collider()

@export_group("Identidad y UI 3D")
@export var show_boss_label: bool = true:
	set(v):
		show_boss_label = v
		if _boss_label != null:
			_boss_label.visible = show_boss_label

@export var boss_name: String = "JEFE: WYVERN DRAGON":
	set(v):
		boss_name = v
		if _boss_label != null:
			_boss_label.text = boss_name

@export var label_color: Color = Color(1.0, 0.35, 0.25, 1.0):
	set(v):
		label_color = v
		if _boss_label != null:
			_boss_label.modulate = label_color

@export_range(10, 64, 1) var label_font_size: int = 28:
	set(v):
		label_font_size = v
		if _boss_label != null:
			_boss_label.font_size = label_font_size

@export var label_offset_y: float = 3.2:
	set(v):
		label_offset_y = v
		if _boss_label != null:
			_boss_label.position = Vector3(0.0, label_offset_y, 0.0)

@export_group("Combate y Jefe")
@export var enable_combat: bool = true
@export_range(1, 9999, 1) var max_hp: int = 120
@export_range(0, 999, 1) var defense: int = 2
@export var is_immortal: bool = false
@export var disable_collision_on_death: bool = true
@export var show_boss_hp_bar: bool = true
@export var hp_bar_only_when_aggro: bool = true

@export_group("Debug Visual")
@export var debug_overlay_enabled: bool = true:
	set(v):
		debug_overlay_enabled = v
		if is_inside_tree() and not Engine.is_editor_hint():
			_sync_debug_visibility()
@export var show_ai_state_debug: bool = true
@export var show_hp_numbers_debug: bool = true
@export var show_ability_timers_debug: bool = true
@export var show_reset_debug_panel: bool = true

@export_group("IA y Comportamiento")
@export var enable_ai: bool = true
@export_range(1.0, 40.0, 0.5) var aggro_radius: float = 8.0
@export_range(2.0, 60.0, 0.5) var leash_radius: float = 14.0
@export_range(0.5, 10.0, 0.1) var attack_range: float = 2.4
@export_range(0.5, 15.0, 0.1) var move_speed: float = 2.8
@export_range(1, 200, 1) var attack_damage: int = 12
@export_range(0.1, 3.0, 0.05) var windup_sec: float = 0.55
@export_range(0.1, 2.0, 0.05) var attack_duration_sec: float = 0.30
@export_range(0.1, 5.0, 0.05) var attack_cooldown_sec: float = 1.10
@export_range(0, 500, 5) var drop_gil_amount: int = 25
@export_range(0, 10, 1) var drop_magicite_count: int = 1

@export_group("Repertorio, Enrage y Stagger")
@export var show_telegraph_decals: bool = true
@export_range(1.0, 6.0, 0.1) var tail_sweep_radius: float = 2.8
@export_range(1, 100, 1) var tail_sweep_damage: int = 10
@export_range(4.0, 20.0, 0.5) var ranged_attack_max_dist: float = 9.0
@export_range(1.0, 10.0, 0.2) var ranged_cooldown_sec: float = 3.5
@export_range(2.0, 20.0, 0.5) var projectile_speed: float = 9.5
@export_range(1, 100, 1) var ranged_damage: int = 10
@export_range(0.1, 0.9, 0.05) var enrage_hp_ratio: float = 0.50
@export_range(0.5, 5.0, 0.1) var stagger_duration_sec: float = 1.5
@export_range(1.0, 3.0, 0.1) var stagger_damage_mult: float = 1.5

var _visual_pivot: Node3D
var _model_instance: Node3D
var _anim_player: AnimationPlayer
var _static_body: StaticBody3D
var _collision_shape: CollisionShape3D
var _boss_label: Label3D
var _boss_core: WyvernBossCore
var _health_bar: GodotBossHealthBar
var _reset_debug_layer: CanvasLayer
var _reset_debug_button: Button
var _debug_toggle_button: Button
var _ability_debug_label: Label3D
var _restore_collision_on_reset: bool = true
var _telegraph_decal: MeshInstance3D


func _ready() -> void:
	if not Engine.is_editor_hint() and not is_in_group("wyvern_boss"):
		add_to_group("wyvern_boss")
	_restore_collision_on_reset = enable_collision
	_ensure_structure()
	_apply_all_properties()
	if not Engine.is_editor_hint():
		_ensure_boss_core()
		_ensure_health_bar()
		_ensure_ability_debug_label()
		_ensure_reset_debug_panel()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _boss_core == null:
		return

	var current_pos: Vector3 = global_position if is_inside_tree() else position
	_boss_core.get_combat_target().set_current_position(current_pos)
	_boss_core.get_ai_core().set_current_position(current_pos)

	if enable_ai:
		_step_ai_runtime(delta, current_pos)
	else:
		_boss_core.tick(delta, false)

	_sync_health_bar()
	_sync_ability_debug_panel()
	_handle_death_state()


func _step_ai_runtime(delta: float, current_pos: Vector3) -> void:
	var player_node: Node3D = _find_player_node()
	var player_pos: Vector3 = player_node.global_position if (player_node != null and player_node.is_inside_tree()) else (player_node.position if player_node != null else current_pos)
	var player_alive: bool = false
	if player_node != null:
		player_alive = player_node.is_player_alive() if player_node.has_method("is_player_alive") else true

	var ai_result: Dictionary = _boss_core.tick_ai(delta, player_pos, player_alive, false)

	var desired_vel: Vector3 = ai_result.get("desired_velocity", Vector3.ZERO)
	if desired_vel.length_squared() > 0.0001 and delta > 0.0:
		if is_inside_tree():
			global_position += desired_vel * delta
		else:
			position += desired_vel * delta

	rotation.y = float(ai_result.get("facing_rad", rotation.y))

	var ai_state: int = int(ai_result.get("state", EnemyAICore.AIState.IDLE))
	var ai_pattern: int = int(ai_result.get("pattern", EnemyAICore.AttackPattern.FRONT_BITE))
	_sync_animation_for_ai_state(ai_state)
	_sync_telegraph_decal(ai_state, ai_pattern)

	if bool(ai_result.get("spawn_projectile", false)):
		_spawn_fire_projectile(ai_result)

	if bool(ai_result.get("hitbox_active", false)) and player_node != null and player_alive:
		var hitbox_center: Vector3 = ai_result.get("hitbox_center", current_pos)
		var hitbox_radius: float = float(ai_result.get("hitbox_radius", 1.5))
		var horiz_dist: float = Vector2(player_pos.x - hitbox_center.x, player_pos.z - hitbox_center.z).length()
		var vert_diff: float = absf(player_pos.y - current_pos.y)
		if horiz_dist <= (hitbox_radius + 0.45) and vert_diff <= 2.2:
			if player_node.has_method("receive_enemy_hit"):
				var kb_dir: Vector3 = Vector3(player_pos.x - current_pos.x, 0.0, player_pos.z - current_pos.z)
				if kb_dir.length_squared() <= 0.001:
					kb_dir = _boss_core.get_ai_core().get_forward_direction()
				player_node.receive_enemy_hit(
					int(ai_result.get("attack_damage", attack_damage)),
					kb_dir,
					float(ai_result.get("knockback_speed", 6.0)),
					int(ai_result.get("attack_swing_id", -1)),
					0.8
				)


func _sync_animation_for_ai_state(ai_state: int) -> void:
	match ai_state:
		EnemyAICore.AIState.IDLE, EnemyAICore.AIState.RECOVER:
			if active_animation != WyvernAnimation.IDLE:
				active_animation = WyvernAnimation.IDLE
			if _boss_label != null:
				_boss_label.modulate = label_color
		EnemyAICore.AIState.CHASE, EnemyAICore.AIState.RETURNING:
			if active_animation != WyvernAnimation.WALK:
				active_animation = WyvernAnimation.WALK
			if _boss_label != null:
				_boss_label.modulate = label_color
		EnemyAICore.AIState.WINDUP:
			if active_animation != WyvernAnimation.IDLE:
				active_animation = WyvernAnimation.IDLE
			if _boss_label != null:
				_boss_label.modulate = Color(1.0, 0.85, 0.15, 1.0)
		EnemyAICore.AIState.ATTACK:
			if active_animation != WyvernAnimation.RUN:
				active_animation = WyvernAnimation.RUN
			if _boss_label != null:
				_boss_label.modulate = Color(1.0, 0.15, 0.15, 1.0)
		EnemyAICore.AIState.STAGGERED:
			if active_animation != WyvernAnimation.IDLE:
				active_animation = WyvernAnimation.IDLE
			if _boss_label != null:
				_boss_label.modulate = Color(0.25, 0.85, 1.0, 1.0)
		EnemyAICore.AIState.DEAD:
			if active_animation != WyvernAnimation.DEATH:
				active_animation = WyvernAnimation.DEATH
			if _boss_label != null:
				_boss_label.modulate = label_color

	if _boss_label != null:
		if debug_overlay_enabled and show_ai_state_debug:
			var enrage_tag: String = " [ENRAGE]" if (_boss_core != null and _boss_core.is_enraged()) else ""
			_boss_label.text = "%s%s\n[%s]" % [boss_name, enrage_tag, _get_ai_state_debug_text(ai_state)]
		else:
			_boss_label.text = boss_name


func _get_ai_state_debug_text(ai_state: int) -> String:
	match ai_state:
		EnemyAICore.AIState.IDLE: return "IDLE"
		EnemyAICore.AIState.CHASE: return "RASTREANDO"
		EnemyAICore.AIState.WINDUP: return "VA A ATACAR!"
		EnemyAICore.AIState.ATTACK: return "ATACANDO!"
		EnemyAICore.AIState.RECOVER: return "RECUPERANDO"
		EnemyAICore.AIState.RETURNING: return "VOLVIENDO"
		EnemyAICore.AIState.STAGGERED: return "ATURDIDO!"
		EnemyAICore.AIState.DEAD: return "MUERTO"
		_: return "UNKNOWN"


func _handle_death_state() -> void:
	if _boss_core.get_state() == WyvernBossCore.BossState.DEAD:
		if active_animation != WyvernAnimation.DEATH:
			active_animation = WyvernAnimation.DEATH
		if disable_collision_on_death and enable_collision:
			enable_collision = false
		if _boss_core.consume_pending_death_drops():
			var drop_pos: Vector3 = global_position if is_inside_tree() else position
			defeated.emit(self, drop_pos, drop_gil_amount, drop_magicite_count)


func _find_player_node() -> Node3D:
	if not is_inside_tree():
		return null
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("player") as Node3D


func _ensure_health_bar() -> void:
	if Engine.is_editor_hint() or not enable_combat or not show_boss_hp_bar:
		return
	if _health_bar == null:
		_health_bar = GodotBossHealthBar.new()
		_health_bar.name = "BossHealthBar"
	HudViewportHostHelper.attach_hud_layer(self, _health_bar)
	_sync_health_bar()


func _exit_tree() -> void:
	if _health_bar != null:
		HudViewportHostHelper.detach_hud_layer(_health_bar)
		_health_bar = null
	if _reset_debug_layer != null:
		HudViewportHostHelper.detach_hud_layer(_reset_debug_layer)
		_reset_debug_layer = null


func _sync_health_bar() -> void:
	if _health_bar == null or _boss_core == null:
		return
	_health_bar.set_show_hp_numbers(debug_overlay_enabled and show_hp_numbers_debug)
	_health_bar.set_health(_boss_core.get_current_hp(), _boss_core.get_max_hp())
	var should_show: bool = show_boss_hp_bar and enable_combat and _boss_core.is_alive()
	if should_show and hp_bar_only_when_aggro:
		var st: int = _boss_core.get_ai_state()
		should_show = (
			st != EnemyAICore.AIState.IDLE
			and st != EnemyAICore.AIState.RETURNING
			and st != EnemyAICore.AIState.DEAD
		)
	_health_bar.set_bar_visible(should_show)


func get_health_bar() -> GodotBossHealthBar:
	return _health_bar


func get_reset_debug_button() -> Button:
	return _reset_debug_button


func reset_boss() -> void:
	if _boss_core == null:
		return
	_boss_core.reset_boss()
	var spawn_pos: Vector3 = _boss_core.get_ai_core().get_spawn_position()
	if is_inside_tree():
		global_position = spawn_pos
	else:
		position = spawn_pos
	rotation.y = _boss_core.get_ai_core().get_facing_rad()
	if _restore_collision_on_reset:
		enable_collision = true
	_sync_animation_for_ai_state(EnemyAICore.AIState.IDLE)
	_sync_telegraph_decal(EnemyAICore.AIState.IDLE, EnemyAICore.AttackPattern.FRONT_BITE)
	_sync_health_bar()


func get_telegraph_decal() -> MeshInstance3D:
	return _telegraph_decal


func _ensure_telegraph_decal() -> void:
	if _telegraph_decal != null:
		return
	_telegraph_decal = MeshInstance3D.new()
	_telegraph_decal.name = "TelegraphDecal"
	var quad := PlaneMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.95, 0.14, 0.12, 0.42)
	quad.material = mat
	_telegraph_decal.mesh = quad
	_telegraph_decal.position = Vector3(0.0, 0.04, 0.0)
	_telegraph_decal.visible = false
	add_child(_telegraph_decal)


func _sync_telegraph_decal(ai_state: int, pattern: int) -> void:
	if not show_telegraph_decals or Engine.is_editor_hint():
		if _telegraph_decal != null:
			_telegraph_decal.visible = false
		return
	_ensure_telegraph_decal()
	if _telegraph_decal == null:
		return
	if ai_state != EnemyAICore.AIState.WINDUP:
		_telegraph_decal.visible = false
		return

	_telegraph_decal.visible = true
	match pattern:
		EnemyAICore.AttackPattern.TAIL_SWEEP:
			var diam: float = tail_sweep_radius
			_telegraph_decal.position = Vector3(0.0, 0.04, 0.0)
			_telegraph_decal.scale = Vector3(diam, 1.0, diam)
		EnemyAICore.AttackPattern.FIRE_BREATH:
			_telegraph_decal.position = Vector3(0.0, 0.04, ranged_attack_max_dist * 0.5)
			_telegraph_decal.scale = Vector3(0.75, 1.0, ranged_attack_max_dist * 0.5)
		_:
			_telegraph_decal.position = Vector3(0.0, 0.04, 1.8)
			_telegraph_decal.scale = Vector3(1.4, 1.0, 1.8)


func _spawn_fire_projectile(ai_result: Dictionary) -> void:
	var proj := GodotWyvernProjectile.new()
	proj.setup(
		ai_result.get("projectile_origin", global_position + Vector3(0.0, 1.0, 0.0)),
		ai_result.get("projectile_dir", Vector3.BACK),
		float(ai_result.get("projectile_speed", projectile_speed)),
		int(ai_result.get("projectile_damage", ranged_damage)),
		int(ai_result.get("attack_swing_id", -1)),
		float(ai_result.get("knockback_speed", 5.5))
	)
	var host_parent: Node = get_parent() if (is_inside_tree() and get_parent() != null) else self
	host_parent.add_child(proj)


func get_ability_debug_label() -> Label3D:
	return _ability_debug_label


func is_debug_overlay_enabled() -> bool:
	return debug_overlay_enabled


func toggle_debug_overlay() -> void:
	debug_overlay_enabled = not debug_overlay_enabled
	_sync_debug_visibility()


func _sync_debug_visibility() -> void:
	if _reset_debug_button != null:
		_reset_debug_button.visible = debug_overlay_enabled and show_reset_debug_panel
	if _debug_toggle_button != null:
		_debug_toggle_button.text = "Debug: ON" if debug_overlay_enabled else "Debug: OFF"
	if _ability_debug_label != null:
		_ability_debug_label.visible = debug_overlay_enabled and show_ability_timers_debug
	var player_node: Node3D = _find_player_node()
	if player_node != null and "show_debug_status" in player_node:
		player_node.set("show_debug_status", debug_overlay_enabled)
	if _boss_core != null:
		_sync_health_bar()
		_sync_animation_for_ai_state(_boss_core.get_ai_state())


func _ensure_ability_debug_label() -> void:
	if Engine.is_editor_hint() or _ability_debug_label != null:
		return
	_ability_debug_label = Label3D.new()
	_ability_debug_label.name = "BossAbilityDebugLabel"
	_ability_debug_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_ability_debug_label.no_depth_test = true
	_ability_debug_label.font_size = 20
	_ability_debug_label.outline_size = 5
	_ability_debug_label.modulate = Color(0.95, 0.96, 1.0, 0.95)
	_ability_debug_label.position = Vector3(0.0, label_offset_y - 0.55, 0.0)
	_ability_debug_label.visible = debug_overlay_enabled and show_ability_timers_debug
	add_child(_ability_debug_label)


func _build_ascii_bar(ratio: float, width: int = 8) -> String:
	var filled: int = clampi(int(roundf(clampf(ratio, 0.0, 1.0) * float(width))), 0, width)
	return "[" + "█".repeat(filled) + "░".repeat(width - filled) + "]"


func _sync_ability_debug_panel() -> void:
	if _ability_debug_label == null or _boss_core == null:
		return
	_ability_debug_label.visible = debug_overlay_enabled and show_ability_timers_debug and _boss_core.is_alive()
	if not _ability_debug_label.visible:
		return

	var ai: EnemyAICore = _boss_core.get_ai_core()
	var st: int = ai.get_state()
	var pat_name: String = "BITE"
	match ai.get_active_pattern():
		EnemyAICore.AttackPattern.TAIL_SWEEP: pat_name = "TAIL 360"
		EnemyAICore.AttackPattern.FIRE_BREATH: pat_name = "FIRE"

	var dur: float = ai.get_state_duration_sec()
	var elapsed: float = ai.get_state_timer_sec()
	var line1: String = pat_name
	if dur > 0.0:
		line1 = "%s %s %.2f/%.2fs" % [pat_name, _build_ascii_bar(elapsed / dur), elapsed, dur]

	var ranged_cd: float = ai.get_ranged_cooldown_remaining()
	var line2: String = "Fire: %.1fs" % ranged_cd if ranged_cd > 0.0 else "Fire: LISTO"
	_ability_debug_label.position = Vector3(0.0, label_offset_y - 0.55, 0.0)
	_ability_debug_label.text = "%s\n%s" % [line1, line2]


func _ensure_reset_debug_panel() -> void:
	if Engine.is_editor_hint() or not enable_combat or not show_reset_debug_panel:
		return
	if _reset_debug_layer != null:
		HudViewportHostHelper.attach_hud_layer(self, _reset_debug_layer)
		return
	_reset_debug_layer = CanvasLayer.new()
	_reset_debug_layer.name = "BossResetDebugLayer"
	_reset_debug_layer.layer = 11
	HudViewportHostHelper.attach_hud_layer(self, _reset_debug_layer)

	var btn_row := HBoxContainer.new()
	btn_row.name = "BossDebugContainer"
	btn_row.anchor_left = 1.0
	btn_row.anchor_right = 1.0
	btn_row.anchor_top = 0.0
	btn_row.anchor_bottom = 0.0
	btn_row.offset_left = -220.0
	btn_row.offset_right = -14.0
	btn_row.offset_top = 14.0
	btn_row.offset_bottom = 48.0
	_reset_debug_layer.add_child(btn_row)

	_reset_debug_button = Button.new()
	_reset_debug_button.name = "ResetBossButton"
	_reset_debug_button.text = "Reset Boss"
	_reset_debug_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_debug_button.focus_mode = Control.FOCUS_NONE
	_reset_debug_button.pressed.connect(reset_boss)
	btn_row.add_child(_reset_debug_button)

	_debug_toggle_button = Button.new()
	_debug_toggle_button.name = "DebugToggleButton"
	_debug_toggle_button.text = "Debug: ON" if debug_overlay_enabled else "Debug: OFF"
	_debug_toggle_button.focus_mode = Control.FOCUS_NONE
	_debug_toggle_button.pressed.connect(toggle_debug_overlay)
	btn_row.add_child(_debug_toggle_button)

	_sync_debug_visibility()


func _ensure_boss_core() -> void:
	if not enable_combat:
		_boss_core = null
		return
	if _boss_core != null:
		return
	var target_id: String = "wyvern_%s_%d" % [name.to_snake_case(), get_instance_id()]
	var spawn_pos: Vector3 = global_position if is_inside_tree() else position
	var ai_cfg := EnemyAIConfig.new()
	ai_cfg.aggro_radius = aggro_radius
	ai_cfg.leash_radius = leash_radius
	ai_cfg.attack_range = attack_range
	ai_cfg.move_speed_mps = move_speed
	ai_cfg.attack_damage = attack_damage
	ai_cfg.windup_sec = windup_sec
	ai_cfg.attack_duration_sec = attack_duration_sec
	ai_cfg.attack_cooldown_sec = attack_cooldown_sec
	ai_cfg.tail_sweep_radius = tail_sweep_radius
	ai_cfg.tail_sweep_damage = tail_sweep_damage
	ai_cfg.ranged_attack_max_dist = ranged_attack_max_dist
	ai_cfg.ranged_cooldown_sec = ranged_cooldown_sec
	ai_cfg.projectile_speed_mps = projectile_speed
	ai_cfg.ranged_damage = ranged_damage
	ai_cfg.stagger_duration_sec = stagger_duration_sec
	_boss_core = WyvernBossCore.new(target_id, boss_name, max_hp, defense, is_immortal, spawn_pos, ai_cfg)
	_boss_core.set_enrage_hp_ratio(enrage_hp_ratio)
	_boss_core.set_stagger_damage_multiplier(stagger_damage_mult)


func get_boss_core() -> WyvernBossCore:
	if not Engine.is_editor_hint() and _boss_core == null and enable_combat:
		_ensure_boss_core()
	return _boss_core


func get_combat_target() -> CombatTargetCore:
	var core: WyvernBossCore = get_boss_core()
	return core.get_combat_target() if core != null else null


func get_visual_pivot() -> Node3D:
	return _visual_pivot


func get_static_body() -> StaticBody3D:
	return _static_body


func get_animation_player() -> AnimationPlayer:
	return _anim_player


func get_boss_label() -> Label3D:
	return _boss_label


func _ensure_structure() -> void:
	# 1. Visual Pivot
	_visual_pivot = get_node_or_null("VisualPivot") as Node3D
	if _visual_pivot == null:
		_visual_pivot = Node3D.new()
		_visual_pivot.name = "VisualPivot"
		add_child(_visual_pivot)

	# 2. Modelo 3D
	if _visual_pivot.get_child_count() == 0 or _model_instance == null:
		_rebuild_model()
	else:
		_model_instance = _visual_pivot.get_child(0) as Node3D
		_anim_player = _find_animation_player(_model_instance)

	# 3. Físicas
	_static_body = get_node_or_null("BossCollider") as StaticBody3D
	if _static_body == null:
		_static_body = StaticBody3D.new()
		_static_body.name = "BossCollider"
		add_child(_static_body)

	_collision_shape = _static_body.get_node_or_null("Shape") as CollisionShape3D
	if _collision_shape == null:
		_collision_shape = CollisionShape3D.new()
		_collision_shape.name = "Shape"
		var capsule := CapsuleShape3D.new()
		capsule.radius = collider_radius
		capsule.height = collider_height
		_collision_shape.shape = capsule
		_collision_shape.position = Vector3(0.0, collider_offset_y, 0.0)
		_static_body.add_child(_collision_shape)

	# 4. Etiqueta 3D Billboard
	_boss_label = get_node_or_null("BossLabel") as Label3D
	if _boss_label == null:
		_boss_label = Label3D.new()
		_boss_label.name = "BossLabel"
		_boss_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_boss_label.no_depth_test = true
		_boss_label.font_size = label_font_size
		_boss_label.modulate = label_color
		_boss_label.text = boss_name
		_boss_label.position = Vector3(0.0, label_offset_y, 0.0)
		add_child(_boss_label)


func _rebuild_model() -> void:
	if _visual_pivot == null:
		return

	# Limpiar modelo anterior
	for child in _visual_pivot.get_children():
		child.queue_free()

	_model_instance = null
	_anim_player = null

	if model_path == "" or not ResourceLoader.exists(model_path):
		return

	var packed := load(model_path) as PackedScene
	if packed == null:
		return

	_model_instance = packed.instantiate() as Node3D
	if _model_instance != null:
		_model_instance.name = "Model"
		_visual_pivot.add_child(_model_instance)
		_anim_player = _find_animation_player(_model_instance)
		_play_active_animation()


func _find_animation_player(root: Node) -> AnimationPlayer:
	if root == null:
		return null
	var ap: AnimationPlayer = root.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap == null:
		ap = root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	return ap


func get_active_animation_name() -> String:
	var idx := int(active_animation)
	if idx >= 0 and idx < WYVERN_ANIMATION_NAMES.size():
		return WYVERN_ANIMATION_NAMES[idx]
	return "Idle"


func set_animation_by_name(anim_name: String) -> void:
	match anim_name:
		"Idle": active_animation = WyvernAnimation.IDLE
		"Walk": active_animation = WyvernAnimation.WALK
		"Run": active_animation = WyvernAnimation.RUN
		"Death": active_animation = WyvernAnimation.DEATH
		_: push_warning("WyvernBoss: animación no reconocida: %s" % anim_name)


func _play_active_animation() -> void:
	if _anim_player == null:
		return

	var should_play: bool = play_in_editor if Engine.is_editor_hint() else true
	if not should_play:
		_anim_player.stop()
		return

	_anim_player.speed_scale = animation_speed

	var anim_name: String = get_active_animation_name()
	if _anim_player.has_animation(anim_name):
		var anim: Animation = _anim_player.get_animation(anim_name)
		if anim != null:
			anim.loop_mode = Animation.LOOP_NONE if active_animation == WyvernAnimation.DEATH else Animation.LOOP_LINEAR
		_anim_player.play(anim_name)
	elif active_animation == WyvernAnimation.IDLE:
		# Si el modelo aún no incluye clip "Idle", permanece de pie en su pose base.
		_anim_player.autoplay = ""
		_anim_player.stop(false)
	else:
		var anim_list: PackedStringArray = _anim_player.get_animation_list()
		if anim_list.size() > 0:
			var fallback_anim: String = anim_list[0]
			var anim: Animation = _anim_player.get_animation(fallback_anim)
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR
			_anim_player.play(fallback_anim)


func _sync_collider() -> void:
	if _collision_shape == null:
		return
	var capsule: CapsuleShape3D = _collision_shape.shape as CapsuleShape3D
	if capsule == null:
		capsule = CapsuleShape3D.new()
		_collision_shape.shape = capsule
	var safe_height: float = maxf(collider_height, collider_radius * 2.0)
	capsule.height = safe_height
	capsule.radius = collider_radius
	_collision_shape.position = Vector3(0.0, collider_offset_y, 0.0)
	_collision_shape.disabled = not enable_collision


func _apply_all_properties() -> void:
	if _visual_pivot != null:
		_visual_pivot.scale = boss_scale
	_sync_collider()
	if _boss_label != null:
		_boss_label.visible = show_boss_label
		_boss_label.text = boss_name
		_boss_label.modulate = label_color
		_boss_label.font_size = label_font_size
		_boss_label.position = Vector3(0.0, label_offset_y, 0.0)
	_play_active_animation()
