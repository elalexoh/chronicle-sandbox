extends GutTestLite

## Pruebas unitarias y de integración para la Spec 75:
## Menús centrados simétricos (680x420), navegación completa 0-10, ausencia de freeze en Tutorial y geometría Cyclops.

func test_start_menu_core_options_range() -> void:
	var menu := StartMenuCore.new()
	assert_eq(menu.get_active_tab(), StartMenuCore.TAB_EQUIPMENT, "Por defecto el menú activo puro inicia en TAB_EQUIPMENT")

	# Sincronización al activar pestaña de Opciones con 11 opciones clásicas
	menu.set_active_tab(StartMenuCore.TAB_OPTIONS)
	menu.set_custom_options_count(11)
	assert_eq(menu.get_tab_item_count(StartMenuCore.TAB_OPTIONS), 11, "TAB_OPTIONS debe soportar las 11 opciones")

	# Navegación del cursor del 0 al 10
	for i in range(11):
		menu.set_cursor_index(i)
		assert_eq(menu.get_cursor_index(), i, "El cursor debe poder posicionarse exactamente en la opción %d" % i)

	# Ciclo wrap-around
	menu.set_cursor_index(11)
	assert_eq(menu.get_cursor_index(), 0, "Al sobrepasar la opción 10, debe volver al inicio (0)")


func test_tutorial_level_menu_centering_and_dimensions() -> void:
	var scene := load("res://levels/tutorial/tutorial_level.tscn") as PackedScene
	assert_not_null(scene, "La escena tutorial_level.tscn debe existir")

	var tut := scene.instantiate() as Node
	assert_not_null(tut, "TutorialLevel debe instanciarse")

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(tut)
	else:
		tut._ready()

	tut.set_start_menu_open(true)
	assert_true(tut.is_start_menu_open(), "El menú START de TutorialLevel debe abrirse")

	var panel: Control = tut.get_start_menu_panel()
	assert_not_null(panel, "TutorialLevel debe proveer panel del menú START")

	assert_eq(panel.anchor_left, 0.5, "anchor_left debe ser 0.5 (centrado)")
	assert_eq(panel.anchor_right, 0.5, "anchor_right debe ser 0.5 (centrado)")
	assert_eq(panel.anchor_top, 0.5, "anchor_top debe ser 0.5 (centrado)")
	assert_eq(panel.anchor_bottom, 0.5, "anchor_bottom debe ser 0.5 (centrado)")

	assert_eq(panel.offset_left, -340.0, "offset_left debe ser -340.0 para ventana simétrica de 680px")
	assert_eq(panel.offset_right, 340.0, "offset_right debe ser 340.0 para ventana simétrica de 680px")
	assert_eq(panel.offset_top, -210.0, "offset_top debe ser -210.0 para ventana simétrica de 420px")
	assert_eq(panel.offset_bottom, 210.0, "offset_bottom debe ser 210.0 para ventana simétrica de 420px")

	tut.set_start_menu_open(false)
	if tut.has_method("clean_up"):
		tut.clean_up()
	if tree != null and tree.root != null and tut.get_parent() == tree.root:
		tree.root.remove_child(tut)
	tut.free()


func test_tutorial_level_menu_no_freeze_and_navigation() -> void:
	var scene := load("res://levels/tutorial/tutorial_level.tscn") as PackedScene
	var tut := scene.instantiate() as Node

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(tut)
	else:
		tut._ready()

	# 1. Abrir menú
	tut.set_start_menu_open(true)
	assert_true(tut.is_start_menu_open(), "El menú debe estar abierto")

	# 2. Physics process durante pausa no debe congelar el sistema
	tut._physics_process(1.0 / 60.0)
	tut._physics_process(1.0 / 60.0)
	assert_true(tut.is_start_menu_open(), "El menú debe seguir abierto sin bloquear el bucle")

	# 3. Navegar con InputEventKey (Flecha Abajo)
	var ev_down := InputEventKey.new()
	ev_down.keycode = KEY_DOWN
	ev_down.pressed = true
	tut._unhandled_input(ev_down)

	assert_eq(tut.get_start_menu_core().get_root_cursor_index(), 1, "Flecha Abajo debe mover el cursor a la opción 1")

	# 4. Cerrar menú con ESC
	var ev_esc := InputEventKey.new()
	ev_esc.keycode = KEY_ESCAPE
	ev_esc.pressed = true
	tut._unhandled_input(ev_esc)

	assert_false(tut.is_start_menu_open(), "Al presionar ESC el menú debe cerrarse sin freeze")

	if tut.has_method("clean_up"):
		tut.clean_up()
	if tree != null and tree.root != null and tut.get_parent() == tree.root:
		tree.root.remove_child(tut)
	tut.free()


func test_hub_level_menu_centering_and_parity() -> void:
	var scene := load("res://levels/hub/hub_level.tscn") as PackedScene
	assert_not_null(scene, "La escena hub_level.tscn debe existir")

	var hub := scene.instantiate() as Node
	assert_not_null(hub, "HubLevel debe instanciarse")

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(hub)
	else:
		hub._ready()

	hub.set_start_menu_open(true)
	assert_true(hub.is_start_menu_open(), "El menú START de HubLevel debe abrirse")

	var panel: Control = hub.get_node_or_null("HubHUD/StartMenuPanel") as Control
	assert_not_null(panel, "HubLevel debe contar con StartMenuPanel")

	assert_eq(panel.anchor_left, 0.5, "anchor_left de HubLevel debe ser 0.5")
	assert_eq(panel.anchor_right, 0.5, "anchor_right de HubLevel debe ser 0.5")
	assert_eq(panel.offset_left, -340.0, "offset_left de HubLevel debe ser -340.0")
	assert_eq(panel.offset_right, 340.0, "offset_right de HubLevel debe ser 340.0")
	assert_eq(panel.offset_top, -210.0, "offset_top de HubLevel debe ser -210.0")
	assert_eq(panel.offset_bottom, 210.0, "offset_bottom de HubLevel debe ser 210.0")

	hub.set_start_menu_open(false)
	if tree != null and tree.root != null and hub.get_parent() == tree.root:
		tree.root.remove_child(hub)
	hub.free()


func test_cyclops_blocks_integration_in_tutorial() -> void:
	var scene := load("res://levels/tutorial/stage_01_movement.tscn") as PackedScene
	assert_not_null(scene, "stage_01_movement.tscn debe existir y ser válida")

	var reader := GodotStageMapReader.new()
	var def: StageDefinition = reader.read_stage(scene)
	assert_not_null(def, "read_stage debe retornar StageDefinition")
	assert_true(def.has_cyclops_geometry, "stage_01_movement debe ser detectado con geometría Cyclops")

	# Verificar que GodotArenaBuilderAdapter respeta has_cyclops_geometry y no genera mallas de caja duplicadas
	var layout := ArenaLayoutConfig.new()
	layout.apply_stage_definition(def, false)
	assert_true(layout.has_cyclops_geometry(), "ArenaLayoutConfig debe reflejar has_cyclops_geometry")

	var arena_root := Node3D.new()
	var builder := GodotArenaBuilderAdapter.new(arena_root, null, null, layout)
	builder.build_floor("FloorTest", Vector3(10, 0.5, 10), Vector3.ZERO)

	var floor_body := arena_root.find_child("FloorTest", true, false) as StaticBody3D
	assert_not_null(floor_body, "Debe construirse el StaticBody3D para físicas")

	var mesh_inst := floor_body.find_child("MeshInstance3D", true, false)
	assert_null(mesh_inst, "Con Cyclops activo, NO debe generarse MeshInstance3D nativo de caja duplicado")

	arena_root.free()
