class_name TestResponsiveUI
extends GutTestLite
## Pruebas unitarias para validar las buenas prácticas de UI Responsive en Godot 4.
## Verifica la configuración global de viewport en project.godot y la estructura adaptable de los HUDs.


func test_project_viewport_configuration() -> void:
	var width_setting: Variant = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height_setting: Variant = ProjectSettings.get_setting("display/window/size/viewport_height")
	var mode_setting: Variant = ProjectSettings.get_setting("display/window/stretch/mode")
	var aspect_setting: Variant = ProjectSettings.get_setting("display/window/stretch/aspect")

	assert_eq(int(width_setting), 1280, "La resolución virtual base de ancho debe ser 1280")
	assert_eq(int(height_setting), 720, "La resolución virtual base de alto debe ser 720")
	assert_eq(str(mode_setting), "canvas_items", "El modo de estiramiento debe ser 'canvas_items'")
	assert_eq(str(aspect_setting), "expand", "El aspecto de estiramiento debe ser 'expand'")


func test_sandbox_transitions_uses_flow_container_and_responsive_anchors() -> void:
	var scene := load("res://src/scenes/sandbox_transitions.tscn") as PackedScene
	assert_not_null(scene, "La escena sandbox_transitions.tscn debe existir")

	var inst := scene.instantiate() as SandboxTransitions
	assert_not_null(inst, "Debe instanciarse como SandboxTransitions")
	inst._ready()

	# Buscar HFlowContainer en la jerarquía
	var found_flow: bool = false
	var found_autowrap: bool = false

	for child in inst.get_children():
		if child is MarginContainer:
			for p in child.get_children():
				if p is PanelContainer:
					for vb in p.get_children():
						if vb is VBoxContainer:
							for elem in vb.get_children():
								if elem is HFlowContainer:
									found_flow = true
								elif elem is Label and elem.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART:
									found_autowrap = true

	assert_true(found_flow, "El Sandbox de Transiciones debe organizar sus botones con HFlowContainer")
	assert_true(found_autowrap, "El texto informativo debe tener activado AUTOWRAP_WORD_SMART")
	inst.free()


func test_forest_hud_uses_top_wide_and_autowrap() -> void:
	var forest := ForestLevel.new()
	forest._ready()

	var hud_container := forest.get_hud_container()
	assert_not_null(hud_container, "El contenedor de HUD del bosque debe existir")
	assert_eq(hud_container.anchors_preset, int(Control.PRESET_TOP_WIDE), "El HUD del bosque debe tener ancla PRESET_TOP_WIDE")
	assert_eq(forest.get_hud_label().autowrap_mode, TextServer.AUTOWRAP_WORD_SMART, "El HUD del bosque debe tener texto autowrap")

	forest.free()
