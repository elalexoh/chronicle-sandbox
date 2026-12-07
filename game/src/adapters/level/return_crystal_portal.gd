@tool
class_name ReturnCrystalPortal
extends Node3D
## Puerta con Cristal Mágico editable en Inspector que permite transicionar a otra escena (por defecto el HUB Central).
## Incorpora marco de arco luminoso, cristal flotante, cartel 3D billboard y sensor Area3D.

signal return_requested()

const PATH_HUB_SCENE: String = PlayerSessionCore.SCENE_HUB

@export_group("Portal Config")
@export_file("*.tscn") var target_scene_path: String = PlayerSessionCore.SCENE_HUB
@export_multiline var prompt_text: String = "🌀 PUERTA AL REINO (HUB) 🌀\n[Presiona E / Enter / (B)] para volver al HUB usando el Cristal"
@export var label_text: String = "PUERTA AL REINO (HUB)\n[Cristal de Retorno]":
	set(value):
		label_text = value
		_sync_visuals_live()
@export_range(0.5, 6.0, 0.1) var trigger_radius: float = 2.4:
	set(value):
		trigger_radius = clampf(value, 0.5, 6.0)
		_sync_trigger_radius()

@export_group("Visual")
@export_enum("Arco y Cristal", "Baldosa Suelo") var portal_style: int = 0:
	set(value):
		portal_style = value
		_apply_portal_style()
@export var portal_color: Color = Color(0.3, 0.75, 1.0, 1.0):
	set(value):
		portal_color = value
		_sync_visuals_live()
@export var crystal_color: Color = Color(0.6, 0.9, 1.0, 0.9):
	set(value):
		crystal_color = value
		_sync_visuals_live()

var _area: Area3D
var _trigger_shape: SphereShape3D
var _label: Label3D
var _frame_mesh: MeshInstance3D
var _crystal_mesh: MeshInstance3D
var _frame_mat: StandardMaterial3D
var _crystal_mat: StandardMaterial3D
var _screen_transition: GodotScreenTransitionAdapter
var _is_player_near: bool = false
var _float_time: float = 0.0
var _near_player_body: Node3D = null
var _saved_combat_enabled: bool = true


func set_portal_enabled(enabled: bool) -> void:
	visible = enabled
	set_process(enabled)
	set_process_unhandled_input(enabled)
	if _area != null:
		_area.monitoring = enabled
		_area.monitorable = enabled
	if not enabled:
		_is_player_near = false
		_near_player_body = null


func _ready() -> void:
	_build_portal_visuals()
	_apply_portal_style()
	if not Engine.is_editor_hint():
		_build_trigger_area()
		_ensure_screen_transition()
	_sync_visuals_live()


func _build_portal_visuals() -> void:
	_frame_mesh = get_node_or_null("ArchMesh") as MeshInstance3D
	if _frame_mesh == null:
		_frame_mesh = MeshInstance3D.new()
		_frame_mesh.name = "ArchMesh"
		var torus := TorusMesh.new()
		torus.inner_radius = 1.1
		torus.outer_radius = 1.45
		_frame_mesh.mesh = torus
		_frame_mesh.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		_frame_mesh.position = Vector3(0.0, 1.4, 0.0)
		_frame_mat = StandardMaterial3D.new()
		_frame_mat.emission_enabled = true
		_frame_mat.emission_energy_multiplier = 1.0
		_frame_mesh.material_override = _frame_mat
		add_child(_frame_mesh)
	else:
		_frame_mat = _frame_mesh.material_override as StandardMaterial3D

	_crystal_mesh = get_node_or_null("FloatingCrystal") as MeshInstance3D
	if _crystal_mesh == null:
		_crystal_mesh = MeshInstance3D.new()
		_crystal_mesh.name = "FloatingCrystal"
		var prism := BoxMesh.new()
		prism.size = Vector3(0.35, 0.7, 0.35)
		_crystal_mesh.mesh = prism
		_crystal_mesh.position = Vector3(0.0, 1.3, 0.0)
		_crystal_mat = StandardMaterial3D.new()
		_crystal_mat.emission_enabled = true
		_crystal_mat.emission_energy_multiplier = 1.8
		_crystal_mesh.material_override = _crystal_mat
		add_child(_crystal_mesh)
	else:
		_crystal_mat = _crystal_mesh.material_override as StandardMaterial3D

	_label = get_node_or_null("PortalLabel") as Label3D
	if _label == null:
		_label = Label3D.new()
		_label.name = "PortalLabel"
		_label.position = Vector3(0.0, 2.7, 0.0)
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.font_size = 24
		add_child(_label)


func _apply_portal_style() -> void:
	if _frame_mesh != null:
		if portal_style == 1:
			var tile := BoxMesh.new()
			tile.size = Vector3(1.1, 0.06, 1.1)
			_frame_mesh.mesh = tile
			_frame_mesh.rotation = Vector3.ZERO
			_frame_mesh.position = Vector3(0.0, 0.03, 0.0)
		else:
			var torus := TorusMesh.new()
			torus.inner_radius = 1.1
			torus.outer_radius = 1.45
			_frame_mesh.mesh = torus
			_frame_mesh.rotation = Vector3(PI * 0.5, 0.0, 0.0)
			_frame_mesh.position = Vector3(0.0, 1.4, 0.0)
	if _crystal_mesh != null:
		if portal_style == 1:
			var disc := CylinderMesh.new()
			disc.top_radius = 0.36
			disc.bottom_radius = 0.42
			disc.height = 0.04
			_crystal_mesh.mesh = disc
			_crystal_mesh.position = Vector3(0.0, 0.07, 0.0)
		else:
			var prism := BoxMesh.new()
			prism.size = Vector3(0.35, 0.7, 0.35)
			_crystal_mesh.mesh = prism
			_crystal_mesh.position = Vector3(0.0, 1.3, 0.0)
	if _label != null:
		_label.position = Vector3(0.0, 1.35, 0.0) if portal_style == 1 else Vector3(0.0, 2.7, 0.0)
		_label.font_size = 18 if portal_style == 1 else 24


func _sync_visuals_live() -> void:
	if _frame_mat != null:
		_frame_mat.albedo_color = portal_color
		_frame_mat.emission = portal_color
	if _crystal_mat != null:
		_crystal_mat.albedo_color = crystal_color
		_crystal_mat.emission = portal_color
	if _label != null:
		_label.modulate = portal_color
		_label.text = label_text


func _sync_trigger_radius() -> void:
	if _trigger_shape != null:
		_trigger_shape.radius = trigger_radius


func _build_trigger_area() -> void:
	_area = get_node_or_null("PortalTrigger") as Area3D
	if _area != null:
		return
	_area = Area3D.new()
	_area.name = "PortalTrigger"
	var col := CollisionShape3D.new()
	col.name = "Shape"
	_trigger_shape = SphereShape3D.new()
	_trigger_shape.radius = trigger_radius
	col.shape = _trigger_shape
	col.position = Vector3(0.0, 0.5, 0.0)
	_area.add_child(col)

	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)
	add_child(_area)


func _ensure_screen_transition() -> void:
	if _screen_transition == null:
		_screen_transition = GodotScreenTransitionAdapter.new()
		_screen_transition.name = "PortalScreenTransition"
		add_child(_screen_transition)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_float_time += delta * 2.0
	if _crystal_mesh != null:
		if portal_style == 1:
			_crystal_mesh.position.y = 0.07
			_crystal_mesh.rotation.y += delta * 0.8
		else:
			_crystal_mesh.position.y = 1.3 + sin(_float_time) * 0.08
			_crystal_mesh.rotation.y += delta * 1.2


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not _is_player_near:
		return
	var triggered: bool = false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_E, KEY_ENTER, KEY_J]:
			triggered = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		triggered = true
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index in [JOY_BUTTON_B, JOY_BUTTON_X]:
			triggered = true
	if triggered:
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		trigger_return()


func _on_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D or body.name == "Player" or body.name == "PlayerCharacter":
		_is_player_near = true
		_near_player_body = body
		if "combat_enabled" in body:
			_saved_combat_enabled = bool(body.get("combat_enabled"))
			if body.has_method("set_combat_enabled"):
				body.set_combat_enabled(false)
		if _label != null:
			_label.text = "Pulsa %s\n-> HUB" % InputDeviceCore.get_shared().format_action_prompt("interact", "").strip_edges()
		if _crystal_mat != null:
			_crystal_mat.emission_energy_multiplier = 3.2


func _on_body_exited(body: Node3D) -> void:
	if body is CharacterBody3D or body.name == "Player" or body.name == "PlayerCharacter":
		_is_player_near = false
		if _near_player_body == body:
			if body.has_method("set_combat_enabled"):
				body.set_combat_enabled(_saved_combat_enabled)
			_near_player_body = null
		if _label != null:
			_label.text = label_text
		if _crystal_mat != null:
			_crystal_mat.emission_energy_multiplier = 1.8


func is_player_near() -> bool:
	return _is_player_near


func trigger_return() -> void:
	return_requested.emit()
	var dest: String = target_scene_path if not target_scene_path.is_empty() else PATH_HUB_SCENE
	if _screen_transition != null and _screen_transition.is_inside_tree():
		_screen_transition.transition_to_scene(dest)
	else:
		var tree := get_tree()
		if tree != null:
			tree.change_scene_to_file(dest)
