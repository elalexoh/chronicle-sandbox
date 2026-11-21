@tool
class_name GodotWyvernBoss
extends Node3D
## Adaptador 3D Editor-Friendly para el Jefe Wyvern (`wyvern.glb`).
## Diseñado para modo @tool, permitiendo al Level Designer posicionarlo, rotarlo,
## escalarlo y ajustar sus físicas y animaciones directamente en el viewport 3D de Godot.

enum WyvernAnimation {
	WALK,
	RUN,
	DEATH,
}

const WYVERN_ANIMATION_NAMES: Array[String] = [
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
@export var active_animation: WyvernAnimation = WyvernAnimation.WALK:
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

var _visual_pivot: Node3D
var _model_instance: Node3D
var _anim_player: AnimationPlayer
var _static_body: StaticBody3D
var _collision_shape: CollisionShape3D
var _boss_label: Label3D


func _ready() -> void:
	_ensure_structure()
	_apply_all_properties()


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
	return "Walk"


func set_animation_by_name(anim_name: String) -> void:
	match anim_name:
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
			anim.loop_mode = Animation.LOOP_LINEAR
		_anim_player.play(anim_name)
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
