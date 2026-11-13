class_name DemoForestScene
extends Node3D
## Controlador de la escena DemoForest (3D Pixel Art Vegetation).
## Incorpora el personaje jugable del tutorial (GodotPlayerController - Clavat Knight),
## suelo con colisión física, seguimiento suave de la cámara ortográfica y retorno con [F1].

@onready var _subviewport: SubViewport = get_node_or_null("SubViewportContainer/SubViewport")
@onready var _world: Node3D = get_node_or_null("SubViewportContainer/SubViewport/World")
@onready var _camera: Camera3D = get_node_or_null("SubViewportContainer/SubViewport/Camera3D")
@onready var _ground: MeshInstance3D = get_node_or_null("SubViewportContainer/SubViewport/World/Ground")

var _player: GodotPlayerController
var _camera_offset: Vector3 = Vector3(-17.845371, 14.001045, 0.19153976)
var _hud_layer: CanvasLayer


func _ready() -> void:
	_setup_ground_collision()
	_setup_player()
	_setup_camera()
	_setup_hud()


func _setup_ground_collision() -> void:
	if _ground == null:
		return
	var static_body := StaticBody3D.new()
	static_body.name = "GroundStaticBody"
	var col_shape := CollisionShape3D.new()
	col_shape.name = "GroundCollisionShape"
	var box := BoxShape3D.new()
	box.size = Vector3(120.0, 1.0, 120.0)
	col_shape.shape = box
	col_shape.position = Vector3(0.0, -0.5, 0.0)
	static_body.add_child(col_shape)
	_ground.add_child(static_body)


func _setup_player() -> void:
	_player = GodotPlayerController.new()
	_player.name = "PlayerCharacter"
	_player.position = Vector3(0.0, 0.1, 0.0)
	_player.setup(null, 1.2, 0.35)
	_player.enable_auto_physics_step(true)

	if _world != null:
		_world.add_child(_player)
	else:
		add_child(_player)


func _setup_camera() -> void:
	if _camera != null:
		_camera_offset = _camera.global_position if is_inside_tree() else _camera.position


func _setup_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "DemoForestHUD"

	var margin := MarginContainer.new()
	margin.offset_left = 20.0
	margin.offset_top = 20.0
	margin.offset_right = 720.0
	margin.offset_bottom = 120.0

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.12, 0.85)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14.0
	style.content_margin_top = 10.0
	style.content_margin_right = 14.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", style)

	var label := Label.new()
	label.text = "[DEMO FOREST - 3D PIXEL ART VEGETATION]\n" + \
		"Personaje Tutorial: Clavat Knight (Animación cuantizada 15 FPS + Sombra Blob)\n" + \
		"Controles: WASD / Stick: Moverse | Espacio / B: Saltar | J / Z / A: Combo Espada\n" + \
		"[F1]: Volver al Selector de Escena"
	panel.add_child(label)
	margin.add_child(panel)
	_hud_layer.add_child(margin)
	add_child(_hud_layer)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			get_tree().change_scene_to_file("res://src/scenes/boot_selector.tscn")


func _process(delta: float) -> void:
	if _player != null and _camera != null:
		var desired_pos := _player.global_position + _camera_offset
		_camera.global_position = _camera.global_position.lerp(desired_pos, 8.0 * delta)


func get_player() -> GodotPlayerController:
	return _player
