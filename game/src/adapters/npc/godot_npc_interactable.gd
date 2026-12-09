@tool
class_name GodotNpcInteractable
extends Node3D
## Entidad NPC universal Editor-Friendly con modelo 3D, texto billboard superior e interacción.
## Se registra en el grupo "npc_interactable" para activar automáticamente la cámara ACTION al hablar.

signal interaction_started(npc: GodotNpcInteractable)
signal interaction_ended(npc: GodotNpcInteractable)

@export_group("Identidad y Diálogo")
@export var npc_id: String = "npc_cubito"
@export var npc_name: String = "GUÍA CUBITO":
	set(v):
		npc_name = v
		if is_inside_tree():
			_refresh_label()

@export var dialogue_lines: Array[String] = [
	"¡Bienvenido a la Plaza del Reino!",
	"Acércate a los portales para viajar a las zonas.",
]

@export_group("Modelo 3D y UI")
@export_file("*.glb", "*.fbx") var model_path: String = "res://assets/models/characters/kenney_character.glb":
	set(v):
		model_path = v
		if is_inside_tree():
			_rebuild_model()

@export var npc_scale: Vector3 = Vector3.ONE:
	set(v):
		npc_scale = v
		if _visual_pivot != null:
			_visual_pivot.scale = npc_scale

@export var label_offset_y: float = 1.95:
	set(v):
		label_offset_y = v
		if _npc_label != null:
			_npc_label.position = Vector3(0.0, label_offset_y, 0.0)

@export var label_color: Color = Color(0.95, 0.92, 0.55, 1.0):
	set(v):
		label_color = v
		if _npc_label != null and not _is_interacting:
			_npc_label.modulate = label_color

@export_group("Interacción")
@export_range(1.0, 8.0, 0.1) var interact_radius: float = 1.6
@export_range(1.5, 10.0, 0.1) var exit_radius: float = 2.4

@export_group("Cámara de Diálogo")
@export_range(-1.0, 3.0, 0.05) var focus_height_offset: float = 0.75
@export_range(0.0, 1.0, 0.05) var focus_player_blend: float = 0.25

var _visual_pivot: Node3D
var _model_instance: Node3D
var _npc_label: Label3D
var _static_body: StaticBody3D
var _is_player_near: bool = false
var _is_interacting: bool = false
var _dialogue_index: int = 0
var _dialogue_nodes: Array[Dictionary] = []
var _start_node_id: String = ""
var _active_dialogue_text: String = ""
var _active_choices: Array[Dictionary] = []
var _active_choice_cursor: int = 0


func _ready() -> void:
	if not Engine.is_editor_hint():
		if not is_in_group("npc_interactable"):
			add_to_group("npc_interactable")
		var shared_dev: InputDeviceCore = InputDeviceCore.get_shared()
		if not shared_dev.device_changed.is_connected(_on_input_device_changed):
			shared_dev.device_changed.connect(_on_input_device_changed)
	_ensure_structure()
	_refresh_label()


func _on_input_device_changed(_new_device: int) -> void:
	_refresh_label()


func _ensure_structure() -> void:
	_visual_pivot = get_node_or_null("VisualPivot") as Node3D
	if _visual_pivot == null:
		_visual_pivot = Node3D.new()
		_visual_pivot.name = "VisualPivot"
		add_child(_visual_pivot)
	_visual_pivot.scale = npc_scale

	if _visual_pivot.get_child_count() == 0 or _model_instance == null:
		_rebuild_model()

	_static_body = get_node_or_null("NpcCollider") as StaticBody3D
	if _static_body == null:
		_static_body = StaticBody3D.new()
		_static_body.name = "NpcCollider"
		var col := CollisionShape3D.new()
		col.name = "Shape"
		var cap := CapsuleShape3D.new()
		cap.radius = 0.35
		cap.height = 1.4
		col.shape = cap
		col.position = Vector3(0.0, 0.7, 0.0)
		_static_body.add_child(col)
		add_child(_static_body)

	_npc_label = get_node_or_null("NpcLabel") as Label3D
	if _npc_label == null:
		_npc_label = Label3D.new()
		_npc_label.name = "NpcLabel"
		_npc_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_npc_label.no_depth_test = true
		_npc_label.font_size = 22
		_npc_label.outline_size = 6
		_npc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_npc_label.width = 380.0
		_npc_label.modulate = label_color
		_npc_label.position = Vector3(0.0, label_offset_y, 0.0)
		add_child(_npc_label)


func _rebuild_model() -> void:
	if _visual_pivot == null:
		return
	for child in _visual_pivot.get_children():
		child.queue_free()
	_model_instance = null
	if model_path == "" or not ResourceLoader.exists(model_path):
		return
	var packed := load(model_path) as PackedScene
	if packed == null:
		return
	_model_instance = packed.instantiate() as Node3D
	if _model_instance != null:
		_model_instance.name = "Model"
		_visual_pivot.add_child(_model_instance)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var player: Node3D = tree.get_first_node_in_group("player") as Node3D
	if player == null or not player.is_inside_tree():
		_is_player_near = false
		if _is_interacting:
			end_interaction()
		return

	var ppos: Vector3 = player.global_position
	var npos: Vector3 = global_position
	var dist: float = Vector2(ppos.x - npos.x, ppos.z - npos.z).length()
	var was_near: bool = _is_player_near
	_is_player_near = dist <= interact_radius

	if _is_interacting:
		# Orientar suavemente hacia el jugador al hablar
		var to_p := Vector3(ppos.x - npos.x, 0.0, ppos.z - npos.z)
		if to_p.length_squared() > 0.001:
			rotation.y = atan2(to_p.x, to_p.z)
		if dist > exit_radius:
			end_interaction()
			return

	if was_near != _is_player_near:
		_refresh_label()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not _is_player_near:
		return
	if _is_interacting and (not _dialogue_nodes.is_empty() or not interaction_started.get_connections().is_empty()):
		return
	var triggered: bool = false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E or event.keycode == KEY_J or event.keycode == KEY_ENTER:
			triggered = true
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index in [UiControlProfileCore.JOY_CONFIRM, JOY_BUTTON_B, JOY_BUTTON_Y]:
			triggered = true
	if triggered:
		interact()
		get_viewport().set_input_as_handled()


func interact() -> void:
	if not _is_interacting:
		_is_interacting = true
		_dialogue_index = 0
		interaction_started.emit(self)
	else:
		_dialogue_index += 1
		if _dialogue_index >= dialogue_lines.size():
			end_interaction()
			return
	_refresh_label()


func end_interaction() -> void:
	if not _is_interacting:
		return
	_is_interacting = false
	_dialogue_index = 0
	_active_dialogue_text = ""
	_active_choices.clear()
	_active_choice_cursor = 0
	_refresh_label()
	interaction_ended.emit(self)


func set_dialogue_graph(nodes: Array[Dictionary], start_node_id: String = "") -> void:
	_dialogue_nodes = nodes.duplicate(true)
	_start_node_id = start_node_id


func has_dialogue_graph() -> bool:
	return not _dialogue_nodes.is_empty()


func get_dialogue_nodes() -> Array[Dictionary]:
	if not _dialogue_nodes.is_empty():
		return _dialogue_nodes.duplicate(true)
	var linear: Array[Dictionary] = []
	for i in range(dialogue_lines.size()):
		var next_id: String = "line_%d" % (i + 1) if i + 1 < dialogue_lines.size() else ""
		linear.append({
			"id": "line_%d" % i,
			"speaker": npc_name,
			"text": dialogue_lines[i],
			"next_id": next_id,
			"choices": [],
		})
	return linear


func get_start_node_id() -> String:
	if not _start_node_id.is_empty():
		return _start_node_id
	if not _dialogue_nodes.is_empty():
		return str(_dialogue_nodes[0].get("id", ""))
	return "line_0" if not dialogue_lines.is_empty() else ""


func set_active_dialogue_text(text: String) -> void:
	set_active_dialogue_view(text, [], 0)


func set_active_dialogue_view(text: String, choices: Array[Dictionary] = [], cursor_idx: int = 0) -> void:
	_active_dialogue_text = text
	_active_choices = choices.duplicate(true)
	_active_choice_cursor = cursor_idx
	_refresh_label()


func get_dialogue_anchor_world_pos() -> Vector3:
	return (global_position if is_inside_tree() else position) + Vector3(0.0, label_offset_y, 0.0)


func is_interacting() -> bool:
	return _is_interacting


func is_player_near() -> bool:
	return _is_player_near


func get_npc_label() -> Label3D:
	if _npc_label == null:
		_ensure_structure()
		_refresh_label()
	return _npc_label


func _refresh_label() -> void:
	if _npc_label == null:
		return
	var dev: InputDeviceCore = InputDeviceCore.get_shared()
	var continue_prompt: String = dev.format_action_prompt("confirm", "Continuar")
	var talk_prompt: String = dev.format_action_prompt("interact", "Hablar")
	if _is_interacting and not _active_dialogue_text.is_empty():
		if _active_choices.is_empty():
			_npc_label.text = "%s\n\"%s\"\n%s" % [npc_name, _active_dialogue_text, continue_prompt]
		else:
			var lines: PackedStringArray = [npc_name, "\"%s\"" % _active_dialogue_text]
			for i in range(_active_choices.size()):
				var prefix: String = "▶ " if i == _active_choice_cursor else "   "
				lines.append("%s%s" % [prefix, str(_active_choices[i].get("label", "..."))])
			_npc_label.text = "\n".join(lines)
		_npc_label.modulate = Color(0.55, 0.95, 1.0, 1.0)
	elif _is_interacting and not dialogue_lines.is_empty():
		var idx: int = clampi(_dialogue_index, 0, dialogue_lines.size() - 1)
		_npc_label.text = "%s\n\"%s\"\n%s" % [npc_name, dialogue_lines[idx], continue_prompt]
		_npc_label.modulate = Color(0.55, 0.95, 1.0, 1.0)
	elif _is_player_near:
		_npc_label.text = "%s\n%s" % [npc_name, talk_prompt]
		_npc_label.modulate = label_color
	else:
		_npc_label.text = npc_name
		_npc_label.modulate = label_color
