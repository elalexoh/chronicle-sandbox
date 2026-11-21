class_name SandboxGhibliClouds3D
extends Node3D
## Escena sandbox para evaluar la Opción B: Cúmulos 3D de Mallas Cel-Shaded sobre el nivel de bosque real.

@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _camera: Camera3D = $CameraPivot/Camera3D
@onready var _cloud_tower: GhibliCloudMesh = $CloudsContainer/CloudTower
@onready var _cloud_left: GhibliCloudMesh = $CloudsContainer/CloudLeft
@onready var _cloud_right: GhibliCloudMesh = $CloudsContainer/CloudRight
@onready var _env_node: WorldEnvironment = $WorldEnvironment

var _hud_layer: CanvasLayer
var _lbl_info: Label
var _current_preset: GhibliCloudMesh.Preset = GhibliCloudMesh.Preset.DAY
var _is_dragging: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	_setup_forest_integration()
	_build_ui()
	_update_hud()
	_set_view_overview()
	apply_preset(GhibliCloudMesh.Preset.DAY)


func _setup_forest_integration() -> void:
	var forest: Node = get_node_or_null("ForestLevel")
	if forest != null:
		forest.set_physics_process(false)
		var forest_hud: Node = forest.get_node_or_null("ForestHUD")
		if forest_hud != null:
			forest_hud.queue_free()

		var subvp: SubViewport = forest.get_node_or_null("SubViewportContainer/SubViewport") as SubViewport
		if subvp != null:
			var old_cam: Camera3D = subvp.get_node_or_null("Camera3D") as Camera3D
			if old_cam != null:
				old_cam.current = false

			if _camera_pivot != null and _camera_pivot.get_parent() != subvp:
				_camera_pivot.get_parent().remove_child(_camera_pivot)
				subvp.add_child(_camera_pivot)
				_camera_pivot.position = Vector3(0.0, 4.0, 16.0)
				_camera.far = 500.0
				_camera.current = true

			var world: Node3D = subvp.get_node_or_null("World") as Node3D
			var clouds_container: Node3D = get_node_or_null("CloudsContainer") as Node3D
			if world != null and clouds_container != null and clouds_container.get_parent() != world:
				clouds_container.get_parent().remove_child(clouds_container)
				world.add_child(clouds_container)

			if _cloud_tower != null:
				_cloud_tower.position = Vector3(12.0, 15.0, -90.0)
				_cloud_tower.cluster_radius = 26.0
				_cloud_tower.update_cloud_center()
			if _cloud_left != null:
				_cloud_left.position = Vector3(-58.0, 16.0, -85.0)
				_cloud_left.cluster_radius = 22.0
				_cloud_left.update_cloud_center()
			if _cloud_right != null:
				_cloud_right.position = Vector3(65.0, 18.0, -80.0)
				_cloud_right.cluster_radius = 24.0
				_cloud_right.update_cloud_center()

			var forest_env: WorldEnvironment = subvp.get_node_or_null("WorldEnvironment") as WorldEnvironment
			if forest_env != null and _env_node != null:
				forest_env.environment = _env_node.environment
				_env_node = forest_env


func _build_ui() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "CanvasLayer"
	add_child(_hud_layer)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	margin.offset_left = 24.0
	margin.offset_top = -140.0
	margin.offset_right = -24.0
	margin.offset_bottom = -16.0
	_hud_layer.add_child(margin)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.11, 0.18, 0.90)
	style.border_color = Color(0.38, 0.50, 0.72, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 18.0
	style.content_margin_top = 10.0
	style.content_margin_right = 18.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", style)
	margin.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "OPCIÓN B: CÚMULOS 3D DE MALLAS (Estilo Lightning Boy / Ghibli)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	vbox.add_child(title)

	_lbl_info = Label.new()
	_lbl_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_lbl_info)

	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 8)
	vbox.add_child(flow)

	_create_btn(flow, "[1] Día (Noon)", func(): apply_preset(GhibliCloudMesh.Preset.DAY))
	_create_btn(flow, "[2] Atardecer (Sunset)", func(): apply_preset(GhibliCloudMesh.Preset.SUNSET))
	_create_btn(flow, "[V] Vista General", func(): _set_view_overview())
	_create_btn(flow, "[T] Vista Torre Central", func(): _set_view_tower())
	_create_btn(flow, "[S] Vista Panorámica Alta", func(): _set_view_high())

	var btn_return := Button.new()
	btn_return.text = "[ESC] Volver al Selector"
	btn_return.pressed.connect(func(): get_tree().change_scene_to_file("res://src/scenes/boot_selector.tscn"))
	flow.add_child(btn_return)


func _create_btn(parent: Control, txt: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.pressed.connect(cb)
	parent.add_child(btn)
	return btn


func _set_view_overview() -> void:
	if _camera_pivot != null and _camera != null:
		_camera_pivot.position = Vector3(0.0, 4.0, 16.0)
		_camera_pivot.rotation = Vector3(deg_to_rad(-12.0), deg_to_rad(0.0), 0.0)
		_camera.fov = 65.0


func _set_view_tower() -> void:
	if _camera_pivot != null and _camera != null:
		_camera_pivot.position = Vector3(0.0, 4.0, 16.0)
		_camera_pivot.rotation = Vector3(deg_to_rad(-16.0), deg_to_rad(0.0), 0.0)
		_camera.fov = 55.0


func _set_view_high() -> void:
	if _camera_pivot != null and _camera != null:
		_camera_pivot.position = Vector3(0.0, 4.0, 16.0)
		_camera_pivot.rotation = Vector3(deg_to_rad(-26.0), deg_to_rad(20.0), 0.0)
		_camera.fov = 75.0


func hide_hud() -> void:
	if _hud_layer != null:
		_hud_layer.queue_free()
		_hud_layer = null
	for child in get_children():
		if child is CanvasLayer:
			child.queue_free()
	var forest: Node = get_node_or_null("ForestLevel")
	if forest != null:
		var forest_hud: Node = forest.get_node_or_null("ForestHUD")
		if forest_hud != null:
			forest_hud.queue_free()


func apply_preset(p: GhibliCloudMesh.Preset) -> void:
	_current_preset = p
	if _cloud_tower != null: _cloud_tower.apply_preset(p)
	if _cloud_left != null: _cloud_left.apply_preset(p)
	if _cloud_right != null: _cloud_right.apply_preset(p)

	# Actualizar el gradiente celeste de fondo en WorldEnvironment
	if _env_node != null and _env_node.environment != null:
		var env := _env_node.environment
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var mat: ProceduralSkyMaterial = env.sky.sky_material
			if p == GhibliCloudMesh.Preset.DAY:
				mat.sky_top_color = Color(0.12, 0.42, 0.85)
				mat.sky_horizon_color = Color(0.55, 0.78, 0.95)
				mat.ground_bottom_color = Color(0.18, 0.45, 0.18)
				mat.ground_horizon_color = Color(0.55, 0.78, 0.95)
			else:
				mat.sky_top_color = Color(0.35, 0.22, 0.55)
				mat.sky_horizon_color = Color(0.95, 0.55, 0.28)
				mat.ground_bottom_color = Color(0.15, 0.25, 0.12)
				mat.ground_horizon_color = Color(0.95, 0.55, 0.28)

	var forest: Node = get_node_or_null("ForestLevel")
	if forest != null and forest.has_method("apply_preset"):
		forest.call("apply_preset", 0 if p == GhibliCloudMesh.Preset.DAY else 3)

	_update_hud()


func _update_hud() -> void:
	if _lbl_info == null:
		return
	var p_name: String = "Día (Noon)" if _current_preset == GhibliCloudMesh.Preset.DAY else "Atardecer (Sunset)"
	_lbl_info.text = "Preset: %s | Cúmulos 3D con Normales Radiales Unificadas | Arrastrar Ratón 360°" % [p_name]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_is_dragging = event.pressed
			_last_mouse_pos = event.position
	elif event is InputEventMouseMotion and _is_dragging:
		var delta: Vector2 = event.position - _last_mouse_pos
		_last_mouse_pos = event.position
		if _camera_pivot != null:
			_camera_pivot.rotation.y -= delta.x * 0.005
			_camera_pivot.rotation.x = clampf(_camera_pivot.rotation.x - delta.y * 0.005, deg_to_rad(-60.0), deg_to_rad(30.0))

	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		match event.keycode:
			KEY_1: apply_preset(GhibliCloudMesh.Preset.DAY)
			KEY_2: apply_preset(GhibliCloudMesh.Preset.SUNSET)
			KEY_V: _set_view_overview()
			KEY_T: _set_view_tower()
			KEY_S: _set_view_high()
			KEY_ESCAPE:
				get_tree().change_scene_to_file("res://src/scenes/boot_selector.tscn")
