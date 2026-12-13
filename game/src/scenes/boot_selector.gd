class_name BootSelector
extends Control
## Selector inicial de escena para Clone FFCC.
## Permite al usuario elegir en el arranque entre la Mazmorra Tutorial o el Nivel Bosque.
## Soporta paridad completa de navegación tanto en Teclado como en Gamepad con pie adaptativo.

const PATH_MAIN_SCENE: String = PlayerSessionCore.SCENE_MAIN
const PATH_TUTORIAL_SCENE: String = PlayerSessionCore.SCENE_TUTORIAL_DUNGEON
const PATH_HUB_SCENE: String = PlayerSessionCore.SCENE_HUB
const PATH_FOREST_LEVEL: String = PlayerSessionCore.SCENE_FOREST
const PATH_SHOWROOM_SCENE: String = PlayerSessionCore.SCENE_SHOWROOM
const PATH_TRANSITIONS_SANDBOX: String = "res://src/scenes/sandbox_transitions.tscn"
const PATH_SKY_SANDBOX: String = "res://src/scenes/sandbox_sky.tscn"
const PATH_PAINTED_SKY_SANDBOX: String = "res://src/scenes/sandbox_painted_sky.tscn"
const PATH_ANIME_SKY_2D: String = "res://src/scenes/sandbox_anime_sky_2d.tscn"
const PATH_GHIBLI_CLOUDS_3D: String = "res://src/scenes/sandbox_ghibli_clouds_3d.tscn"
const PATH_HUB_TOWN_LEVEL: String = PlayerSessionCore.SCENE_HUB_TOWN_PROTOTYPE
const PATH_INICIO_LEVEL: String = PATH_HUB_TOWN_LEVEL
const PATH_TOON_HATCHING_SANDBOX: String = "res://src/scenes/sandbox_toon_hatching.tscn"
const PATH_POC_SANDBOX: String = PlayerSessionCore.SCENE_POC_SANDBOX
const PATH_VILLAGE_DIORAMA: String = PlayerSessionCore.SCENE_VILLAGE_DIORAMA
const PATH_FOREST_SPLAT_SANDBOX: String = "res://levels/forest_splat/forest_splat_sandbox.tscn"
const PATH_POC_DUNGEON: String = "res://levels/poc_dungeon/poc_dungeon_level.tscn"
const PATH_DEMO_TITLE: String = "res://src/scenes/demo_title_screen.tscn"

var _btn_hub: Button
var _btn_tutorial: Button
var _btn_sandbox: Button
var _btn_forest: Button
var _btn_showroom: Button
var _btn_inicio: Button
var _btn_toon_hatching: Button
var _btn_poc_sandbox: Button
var _btn_village_diorama: Button
var _btn_forest_splat_sandbox: Button
var _btn_poc_dungeon: Button
var _btn_demo_title: Button
var _btn_transitions: Button
var _btn_sky: Button
var _btn_painted_sky: Button
var _btn_anime_2d: Button
var _btn_ghibli_3d: Button
var _footer_lbl: Label
var _input_device: InputDeviceCore = InputDeviceCore.new()
var _screen_transition: GodotScreenTransitionAdapter
var _focused_index: int = 0
var _nav_buttons: Array[Button] = []


func _ready() -> void:
	_build_ui()
	_input_device.device_changed.connect(_on_device_changed)
	_update_footer_text()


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
	card.custom_minimum_size = Vector2(680.0, 360.0)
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
	vbox.add_theme_constant_override("separation", 14)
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

	# Botón 0: Plaza Central 3D (HUB Recomendado)
	_btn_hub = Button.new()
	_btn_hub.text = " [ H / 0 ]  🏛️  Plaza Central (HUB 3D) [Recomendado]\n        Selección de Avatar 3D en Pedestal y Portales de Viaje a Todos los Mundos"
	_btn_hub.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_hub.custom_minimum_size = Vector2(0, 60)
	_btn_hub.focus_mode = FOCUS_ALL
	_btn_hub.pressed.connect(_on_select_hub)
	vbox.add_child(_btn_hub)

	# Botón 1: Mazmorra Tutorial NDS
	_btn_tutorial = Button.new()
	_btn_tutorial.text = " [ 1 ]  ⚔️  Mazmorra Tutorial / Test Arena (Mecánicas de Juego)\n        Gameplay Action-RPG 60Hz FX32, Puzzles, Combate y Control de Resolución"
	_btn_tutorial.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_tutorial.custom_minimum_size = Vector2(0, 60)
	_btn_tutorial.focus_mode = FOCUS_ALL
	_btn_tutorial.pressed.connect(_on_select_tutorial)
	vbox.add_child(_btn_tutorial)

	# Botón 2: Nivel Bosque (Conceptos Artísticos y Shaders)
	_btn_forest = Button.new()
	_btn_forest.text = " [ 2 ]  🌲  Nivel Bosque (Conceptos Artísticos y Shaders)\n        Vegetación 3D, Shaders de Hojas/Troncos, MultiMesh y Pixel Art (Default 2x)"
	_btn_forest.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_forest.custom_minimum_size = Vector2(0, 60)
	_btn_forest.focus_mode = FOCUS_ALL
	_btn_forest.pressed.connect(_on_select_forest)
	vbox.add_child(_btn_forest)
	_btn_sandbox = _btn_forest

	# Botón 3: Showroom de Animaciones y Modelos
	_btn_showroom = Button.new()
	_btn_showroom.text = " [ 3 ]  🔍  Showroom de Animaciones y Modelos (Inspección 3D)\n        Vista 360°, Zoom In/Out, Selector de 6 Modelos Humanoides y Control de Tiempo"
	_btn_showroom.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_showroom.custom_minimum_size = Vector2(0, 60)
	_btn_showroom.focus_mode = FOCUS_ALL
	_btn_showroom.pressed.connect(_on_select_showroom)
	vbox.add_child(_btn_showroom)

	# Botón 4: Hub Town Prototype (Cyclops 2x2 Canvas)
	_btn_inicio = Button.new()
	_btn_inicio.text = " [ 4 ]  🧱  Hub Town Prototype (Cyclops 2x2 Canvas)\n        Modular 2x2 Blockout Canvas for Level Design with Clavat Player & NDS Camera"
	_btn_inicio.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_inicio.custom_minimum_size = Vector2(0, 60)
	_btn_inicio.focus_mode = FOCUS_ALL
	_btn_inicio.pressed.connect(_on_select_inicio)
	vbox.add_child(_btn_inicio)

	# Botón 5: Sala Toon Hatching Shader (Blanco y Negro)
	_btn_toon_hatching = Button.new()
	_btn_toon_hatching.text = " [ 5 / T ]  🖊️  Sala Toon Hatching Shader (Blanco y Negro)\n        Cubo 3D con Cross-Hatching Triplanar: Stick Izq rota Cubo, Stick Der rota Luz"
	_btn_toon_hatching.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_toon_hatching.custom_minimum_size = Vector2(0, 60)
	_btn_toon_hatching.focus_mode = FOCUS_ALL
	_btn_toon_hatching.pressed.connect(_on_select_toon_hatching)
	vbox.add_child(_btn_toon_hatching)

	# Botón 6: PoC Cyclops Sandbox (Todas las Mecánicas)
	_btn_poc_sandbox = Button.new()
	_btn_poc_sandbox.text = " [ 6 ]  🧪  PoC Cyclops Sandbox (Todas las Mecánicas)\n        Aldea NPCs, Puzzles/Cajas, Combate/Bestiario, Magia, Party Dual y Jefe Wyvern"
	_btn_poc_sandbox.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_poc_sandbox.custom_minimum_size = Vector2(0, 60)
	_btn_poc_sandbox.focus_mode = FOCUS_ALL
	_btn_poc_sandbox.pressed.connect(_on_select_poc_sandbox)
	vbox.add_child(_btn_poc_sandbox)

	# Botón 7: Village Diorama (Blender Diorama + Durazno)
	_btn_village_diorama = Button.new()
	_btn_village_diorama.text = " [ 7 ]  🏘️  Village Diorama (Escena Blender + Durazno)\n        Diorama completo con iluminación de Bosque, Cámara Isométrica y Colisiones"
	_btn_village_diorama.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_village_diorama.custom_minimum_size = Vector2(0, 60)
	_btn_village_diorama.focus_mode = FOCUS_ALL
	_btn_village_diorama.pressed.connect(_on_select_village_diorama)
	vbox.add_child(_btn_village_diorama)

	# Botón 8: Forest Splat Sandbox (Terreno Splatmap + Follaje Block_0)
	_btn_forest_splat_sandbox = Button.new()
	_btn_forest_splat_sandbox.text = " [ 8 ]  🌿  Forest Splat Sandbox (Pincel Cyclops & Follaje)\n        Escena de prueba aislada con Block_0, TerrainSplatManager y TerrainFoliageManager"
	_btn_forest_splat_sandbox.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_forest_splat_sandbox.custom_minimum_size = Vector2(0, 60)
	_btn_forest_splat_sandbox.focus_mode = FOCUS_ALL
	_btn_forest_splat_sandbox.pressed.connect(_on_select_forest_splat_sandbox)
	vbox.add_child(_btn_forest_splat_sandbox)

	# Botón 9: PoC Dungeon (Maqueta 4 Stages Puzzles Cyclops)
	_btn_poc_dungeon = Button.new()
	_btn_poc_dungeon.text = " [ 9 ]  🧩  PoC Dungeon (Maqueta Puzzles 4 Stages)\n        Salas enlazadas Cyclops: Receptores Elementales, Cajas, Salto 2u y Llave de Cristal"
	_btn_poc_dungeon.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_poc_dungeon.custom_minimum_size = Vector2(0, 60)
	_btn_poc_dungeon.focus_mode = FOCUS_ALL
	_btn_poc_dungeon.pressed.connect(_on_select_poc_dungeon)
	vbox.add_child(_btn_poc_dungeon)

	# Botón 10: Pantalla de Título (Demo Técnica)
	_btn_demo_title = Button.new()
	_btn_demo_title.text = " [ 0 ]  🎬  Pantalla de Título (Demo Técnica)\n        Arranque oficial de la demo: Empezar partida, Opciones y Salir"
	_btn_demo_title.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_demo_title.custom_minimum_size = Vector2(0, 60)
	_btn_demo_title.focus_mode = FOCUS_ALL
	_btn_demo_title.pressed.connect(_on_select_demo_title)
	vbox.add_child(_btn_demo_title)

	_nav_buttons = [
		_btn_hub,
		_btn_tutorial,
		_btn_forest,
		_btn_showroom,
		_btn_inicio,
		_btn_toon_hatching,
		_btn_poc_sandbox,
		_btn_village_diorama,
		_btn_forest_splat_sandbox,
		_btn_poc_dungeon,
		_btn_demo_title,
	]
	for idx_nav in range(_nav_buttons.size()):
		var nav_btn: Button = _nav_buttons[idx_nav]
		if nav_btn != null:
			var captured_idx: int = idx_nav
			nav_btn.focus_entered.connect(func() -> void: _focused_index = captured_idx)

	# Sandboxes auxiliares ocultos (preservados para compatibilidad)
	_btn_transitions = Button.new()
	_btn_transitions.visible = false
	_btn_sky = Button.new()
	_btn_sky.visible = false
	_btn_painted_sky = Button.new()
	_btn_painted_sky.visible = false
	_btn_anime_2d = Button.new()
	_btn_anime_2d.visible = false
	_btn_ghibli_3d = Button.new()
	_btn_ghibli_3d.visible = false

	# Adaptador de transición de pantalla
	if not Engine.is_editor_hint():
		_screen_transition = GodotScreenTransitionAdapter.new()
		add_child(_screen_transition)

	# Configurar navegación de foco circular entre todos los botones principales
	if is_inside_tree() and _nav_buttons.size() > 1:
		var count: int = _nav_buttons.size()
		for i_btn in range(count):
			var cur_btn: Button = _nav_buttons[i_btn]
			var prev_btn: Button = _nav_buttons[posmod(i_btn - 1, count)]
			var next_btn: Button = _nav_buttons[posmod(i_btn + 1, count)]
			if cur_btn != null and prev_btn != null and next_btn != null:
				cur_btn.focus_neighbor_top = cur_btn.get_path_to(prev_btn)
				cur_btn.focus_neighbor_bottom = cur_btn.get_path_to(next_btn)

	vbox.add_child(HSeparator.new())

	# Pie de ayuda adaptativo
	_footer_lbl = Label.new()
	_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_lbl.add_theme_color_override("font_color", Color(0.52, 0.55, 0.62))
	_footer_lbl.add_theme_font_size_override("font_size", 11)
	vbox.add_child(_footer_lbl)

	if is_inside_tree() and _btn_tutorial != null:
		_btn_tutorial.grab_focus()


func _on_device_changed(_new_device: int) -> void:
	_update_footer_text()


func _update_footer_text() -> void:
	if _footer_lbl == null:
		return
	_footer_lbl.text = "%s | [ESC] o [Start] dentro del juego para volver aquí" % _input_device.format_boot_shortcuts()


func _unhandled_input(event: InputEvent) -> void:
	_input_device.process_input_event(event)

	# Teclado
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_H or event.keycode == KEY_0 or event.keycode == KEY_KP_0:
			_on_select_hub()
		elif event.keycode == KEY_1 or event.keycode == KEY_KP_1:
			_on_select_tutorial()
		elif event.keycode == KEY_2 or event.keycode == KEY_KP_2:
			_on_select_forest()
		elif event.keycode == KEY_3 or event.keycode == KEY_KP_3:
			_on_select_showroom()
		elif event.keycode == KEY_4 or event.keycode == KEY_KP_4:
			_on_select_inicio()
		elif event.keycode == KEY_5 or event.keycode == KEY_KP_5 or event.keycode == KEY_T:
			_on_select_toon_hatching()
		elif event.keycode == KEY_6 or event.keycode == KEY_KP_6:
			_on_select_poc_sandbox()
		elif event.keycode == KEY_UP:
			focus_button(_focused_index - 1)
		elif event.keycode == KEY_DOWN:
			focus_button(_focused_index + 1)
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			confirm_focused_button()

	# Gamepad
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP:
				focus_button(_focused_index - 1)
			JOY_BUTTON_DPAD_DOWN:
				focus_button(_focused_index + 1)
			JOY_BUTTON_A:
				confirm_focused_button()
			JOY_BUTTON_START:
				confirm_focused_button()

	elif event is InputEventJoypadMotion and absf(event.axis_value) >= 0.5:
		if event.axis == JOY_AXIS_LEFT_Y:
			if event.axis_value < -0.5:
				focus_button(_focused_index - 1)
			elif event.axis_value > 0.5:
				focus_button(_focused_index + 1)


func focus_button(index: int) -> void:
	if _nav_buttons.is_empty():
		return
	_focused_index = posmod(index, _nav_buttons.size())
	if is_inside_tree() and _focused_index >= 0 and _focused_index < _nav_buttons.size():
		var btn: Button = _nav_buttons[_focused_index]
		if btn != null:
			btn.grab_focus()


func confirm_focused_button() -> void:
	if _focused_index >= 0 and _focused_index < _nav_buttons.size():
		var btn: Button = _nav_buttons[_focused_index]
		if btn != null:
			btn.emit_signal("pressed")


func _on_select_inicio() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_INICIO_LEVEL, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_INICIO_LEVEL)


func _on_select_showroom() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_SHOWROOM_SCENE, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_SHOWROOM_SCENE)


func _on_select_tutorial() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_TUTORIAL_SCENE, ScreenTransitionCore.Preset.FADE_BLACK)
	else:
		get_tree().change_scene_to_file(PATH_TUTORIAL_SCENE)


func _on_select_sandbox() -> void:
	_on_select_forest()


func _on_select_forest() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_FOREST_LEVEL, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_FOREST_LEVEL)


func _on_select_transitions() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_TRANSITIONS_SANDBOX, ScreenTransitionCore.Preset.DIAMOND_WIPE)
	else:
		get_tree().change_scene_to_file(PATH_TRANSITIONS_SANDBOX)


func _on_select_forest_splat_sandbox() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_FOREST_SPLAT_SANDBOX, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_FOREST_SPLAT_SANDBOX)


func _on_select_poc_dungeon() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_POC_DUNGEON, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_POC_DUNGEON)


func _on_select_sky() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_SKY_SANDBOX, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_SKY_SANDBOX)


func _on_select_painted_sky() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_PAINTED_SKY_SANDBOX, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_PAINTED_SKY_SANDBOX)


func _on_select_anime_2d() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_ANIME_SKY_2D, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_ANIME_SKY_2D)


func _on_select_ghibli_3d() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_GHIBLI_CLOUDS_3D, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_GHIBLI_CLOUDS_3D)


func get_anime_2d_button() -> Button:
	return _btn_anime_2d


func get_ghibli_3d_button() -> Button:
	return _btn_ghibli_3d


func get_transitions_button() -> Button:
	return _btn_transitions


func get_sky_button() -> Button:
	return _btn_sky


func get_painted_sky_button() -> Button:
	return _btn_painted_sky


func get_tutorial_button() -> Button:
	return _btn_tutorial


func get_sandbox_button() -> Button:
	return _btn_sandbox


func get_forest_button() -> Button:
	return _btn_forest


func get_showroom_button() -> Button:
	return _btn_showroom


func get_inicio_button() -> Button:
	return _btn_inicio


func get_hub_town_button() -> Button:
	return _btn_inicio


func get_focused_index() -> int:
	return _focused_index


func get_input_device() -> InputDeviceCore:
	return _input_device


func get_footer_label() -> Label:
	return _footer_lbl


func _on_select_hub() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_HUB_SCENE, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_HUB_SCENE)


func get_hub_button() -> Button:
	return _btn_hub


func _on_select_toon_hatching() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_TOON_HATCHING_SANDBOX, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_TOON_HATCHING_SANDBOX)


func get_toon_hatching_button() -> Button:
	return _btn_toon_hatching


func _on_select_poc_sandbox() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_POC_SANDBOX, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_POC_SANDBOX)


func get_poc_sandbox_button() -> Button:
	return _btn_poc_sandbox


func _on_select_village_diorama() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_VILLAGE_DIORAMA, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_VILLAGE_DIORAMA)


func get_village_diorama_button() -> Button:
	return _btn_village_diorama


func _on_select_demo_title() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_DEMO_TITLE, ScreenTransitionCore.Preset.CIRCLE_IRIS)
	else:
		get_tree().change_scene_to_file(PATH_DEMO_TITLE)


