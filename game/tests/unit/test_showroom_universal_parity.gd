extends GutTestLite
## Suite de pruebas unitarias para Paridad Universal en el Showroom de Animaciones (Spec 74).
## Valida menú modal clásico, filas deshabilitadas, etiqueta "Volver al Hub",
## y desacoplamiento de clics de ratón (botón central para órbita, izq/der para combate y lift).

const SHOWROOM_SCENE_PATH: String = "res://src/scenes/showroom/animation_showroom_level.tscn"

var _showroom: AnimationShowroomLevel


func before_each() -> void:
	var packed: PackedScene = load(SHOWROOM_SCENE_PATH) as PackedScene
	if packed != null:
		_showroom = packed.instantiate() as AnimationShowroomLevel
	else:
		_showroom = AnimationShowroomLevel.new()
	_showroom._ready()


func after_each() -> void:
	if _showroom != null:
		_showroom.free()


func test_showroom_opens_start_menu_on_escape_and_pauses_player() -> void:
	assert_not_null(_showroom, "El Showroom debe haberse instanciado correctamente")
	var player := _showroom.get_node_or_null("ShowroomPlayer") as GodotPlayerController
	assert_not_null(player, "Debe existir ShowroomPlayer")

	assert_false(_showroom.is_start_menu_open(), "El menú START debe iniciar cerrado")
	assert_true(player.auto_physics_step, "La física del jugador debe estar activa inicialmente")

	# 1. Simular pulsación de KEY_ESCAPE
	var esc_event := InputEventKey.new()
	esc_event.keycode = KEY_ESCAPE
	esc_event.pressed = true
	_showroom._unhandled_input(esc_event)

	assert_true(_showroom.is_start_menu_open(), "Pulsar ESC debe abrir el menú modal de configuración")
	assert_false(player.auto_physics_step, "Abrir el menú debe pausar la física del jugador")
	assert_not_null(_showroom.get_start_menu_panel(), "El panel del menú de configuración debe existir")
	assert_true(_showroom.get_start_menu_panel().visible, "El panel de configuración debe ser visible al abrir el menú")
	assert_true(_showroom._start_menu_backdrop.visible, "El backdrop oscuro debe ser visible al abrir el menú")

	# 2. Simular pulsación de KEY_ESCAPE nuevamente para cerrar
	_showroom._unhandled_input(esc_event)
	assert_false(_showroom.is_start_menu_open(), "Pulsar ESC con menú abierto debe cerrarlo")
	assert_true(player.auto_physics_step, "Cerrar el menú debe reanudar la física del jugador")
	assert_false(_showroom.get_start_menu_panel().visible, "El panel de configuración debe ocultarse al cerrar")
	assert_false(_showroom._start_menu_backdrop.visible, "El backdrop oscuro debe ocultarse al cerrar")


func test_showroom_menu_contains_disabled_rows_and_return_to_hub() -> void:
	var options: Array[Dictionary] = _showroom._get_config_options()
	assert_eq(options.size(), 11, "El menú debe contar con exactamente 11 opciones estandarizadas (0 a 10)")

	# Fila 1: Colorimetría deshabilitada en Showroom
	assert_eq(options[1]["title"], "Colorimetría (Hora del Sol)", "Fila 1 debe ser Colorimetría")
	assert_true(options[1]["disabled"], "Colorimetría debe estar disabled en Showroom")
	assert_eq(options[1]["value"], "[No disponible]", "Valor debe indicar [No disponible]")

	# Fila 2: Viento deshabilitado en Showroom
	assert_eq(options[2]["title"], "Intensidad del Viento", "Fila 2 debe ser Viento")
	assert_true(options[2]["disabled"], "Viento debe estar disabled en Showroom")
	assert_eq(options[2]["value"], "[No disponible]", "Valor debe indicar [No disponible]")

	# Fila 3: Glifo deshabilitado en Showroom
	assert_eq(options[3]["title"], "Visibilidad del Glifo", "Fila 3 debe ser Visibilidad del Glifo")
	assert_true(options[3]["disabled"], "Glifo debe estar disabled en Showroom")
	assert_eq(options[3]["value"], "[No disponible]", "Valor debe indicar [No disponible]")

	# Fila 10: Volver al Hub
	assert_eq(options[10]["title"], "Volver al Hub", "Fila 10 debe titularse exactamente 'Volver al Hub'")
	assert_true(options[10]["is_action"], "Fila 10 debe ser una acción ejecutable")
	assert_false(options[10]["disabled"], "Fila 10 debe estar habilitada")


func test_showroom_mouse_orbit_middle_button_frees_left_right() -> void:
	assert_false(_showroom._mouse_orbiting, "_mouse_orbiting debe iniciar en false")

	# 1. Clic Izquierdo (Ataque melee) NO debe activar órbita de cámara
	var left_click := InputEventMouseButton.new()
	left_click.button_index = MOUSE_BUTTON_LEFT
	left_click.pressed = true
	_showroom._unhandled_input(left_click)
	assert_false(_showroom._mouse_orbiting, "Clic izquierdo NO debe activar órbita de cámara (reservado a Melee)")

	# 2. Clic Derecho (Lift & Carry) NO debe activar órbita de cámara
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	_showroom._unhandled_input(right_click)
	assert_false(_showroom._mouse_orbiting, "Clic derecho NO debe activar órbita de cámara (reservado a Lift & Carry)")

	# 3. Clic Central (Botón medio / rueda pulsada) SÍ debe activar órbita
	var middle_press := InputEventMouseButton.new()
	middle_press.button_index = MOUSE_BUTTON_MIDDLE
	middle_press.pressed = true
	_showroom._unhandled_input(middle_press)
	assert_true(_showroom._mouse_orbiting, "Clic central SÍ debe activar la órbita de cámara 360°")

	# 4. Soltar Clic Central desactiva órbita
	var middle_release := InputEventMouseButton.new()
	middle_release.button_index = MOUSE_BUTTON_MIDDLE
	middle_release.pressed = false
	_showroom._unhandled_input(middle_release)
	assert_false(_showroom._mouse_orbiting, "Soltar clic central debe desactivar órbita")


func test_showroom_ui_elements_and_badge() -> void:
	var hud := _showroom.get_node_or_null("ShowroomHUD") as CanvasLayer
	assert_not_null(hud, "Debe existir el nodo ShowroomHUD")

	var badge := hud.get_node_or_null("ModelBadgePanel")
	assert_not_null(badge, "Debe existir el panel badge ModelBadgePanel en la interfaz")

	var footer := hud.get_node_or_null("AdaptiveFooterPanel")
	assert_not_null(footer, "Debe existir el panel footer AdaptiveFooterPanel en la interfaz")
