class_name BootSelector
extends Control
## Selector inicial de escena para Clone FFCC.
## Permite al usuario elegir en el arranque entre la Mazmorra Tutorial, Sandbox Painted Valley
## o la Escena Original Completa del Demo de Vegetación 3D Pixel Art.

const PATH_MAIN_SCENE: String = "res://src/scenes/main.tscn"
const PATH_SANDBOX_SCENE: String = "res://src/scenes/sandbox_painted_valley.tscn"
const PATH_DEMO_FOREST: String = "res://vegetation_reference/Scenes/DemoForest.tscn"

var _btn_tutorial: Button
var _btn_sandbox: Button
var _btn_forest: Button


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	# Fondo oscuro estilizado
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.06, 0.08, 1.0)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(680.0, 460.0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.09, 0.11, 0.15, 0.95)
	card_style.border_color = Color(0.32, 0.38, 0.48, 1.0)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(10)
	card_style.content_margin_left = 28.0
	card_style.content_margin_top = 24.0
	card_style.content_margin_right = 28.0
	card_style.content_margin_bottom = 24.0
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	# Título
	var title_lbl := Label.new()
	title_lbl.text = "CLONE FFCC - SELECTOR DE ESCENAS"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.35))
	title_lbl.add_theme_font_size_override("font_size", 22)
	vbox.add_child(title_lbl)

	var subtitle_lbl := Label.new()
	subtitle_lbl.text = "Selecciona la escena que deseas cargar:"
	subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84))
	subtitle_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(subtitle_lbl)

	vbox.add_child(HSeparator.new())

	# Botón 1: Mazmorra Tutorial NDS
	_btn_tutorial = Button.new()
	_btn_tutorial.text = " [ 1 ]  ⚔️  Mazmorra Tutorial / Test Arena (Estilo Retro NDS)\n        Gameplay Action-RPG 60Hz FX32, Puzzles, Combate y Shader DS"
	_btn_tutorial.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_tutorial.custom_minimum_size = Vector2(0, 60)
	_btn_tutorial.pressed.connect(_on_select_tutorial)
	vbox.add_child(_btn_tutorial)

	# Botón 2: Sandbox Painted Valley
	_btn_sandbox = Button.new()
	_btn_sandbox.text = " [ 2 ]  🎨  Painted Valley Sandbox\n        Integración de shaders, suelo y personaje Wanderer"
	_btn_sandbox.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_sandbox.custom_minimum_size = Vector2(0, 60)
	_btn_sandbox.pressed.connect(_on_select_sandbox)
	vbox.add_child(_btn_sandbox)

	# Botón 3: Demo Forest Original de 3D Pixel Art Vegetation
	_btn_forest = Button.new()
	_btn_forest.text = " [ 3 ]  🌲  Demo Forest (3D Pixel Art Vegetation Original)\n        Proyecto de referencia 1:1 completo tal cual fue construido en Godot"
	_btn_forest.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_forest.custom_minimum_size = Vector2(0, 60)
	_btn_forest.pressed.connect(_on_select_forest)
	vbox.add_child(_btn_forest)

	vbox.add_child(HSeparator.new())

	# Pie de ayuda
	var footer_lbl := Label.new()
	footer_lbl.text = "Atajos: Presiona [1], [2] o [3] en el teclado | [F1] dentro del juego para volver aquí"
	footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_lbl.add_theme_color_override("font_color", Color(0.52, 0.55, 0.62))
	footer_lbl.add_theme_font_size_override("font_size", 11)
	vbox.add_child(footer_lbl)

	if is_inside_tree() and _btn_tutorial != null:
		_btn_tutorial.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1 or event.keycode == KEY_KP_1:
			_on_select_tutorial()
		elif event.keycode == KEY_2 or event.keycode == KEY_KP_2:
			_on_select_sandbox()
		elif event.keycode == KEY_3 or event.keycode == KEY_KP_3:
			_on_select_forest()


func _on_select_tutorial() -> void:
	get_tree().change_scene_to_file(PATH_MAIN_SCENE)


func _on_select_sandbox() -> void:
	get_tree().change_scene_to_file(PATH_SANDBOX_SCENE)


func _on_select_forest() -> void:
	get_tree().change_scene_to_file(PATH_DEMO_FOREST)


func get_tutorial_button() -> Button:
	return _btn_tutorial


func get_sandbox_button() -> Button:
	return _btn_sandbox


func get_forest_button() -> Button:
	return _btn_forest
