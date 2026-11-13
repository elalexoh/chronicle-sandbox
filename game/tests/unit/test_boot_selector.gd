extends GutTestLite
## Suite de pruebas unitarias para BootSelector.

func test_boot_selector_instantiates_and_has_buttons() -> void:
	var scene := load("res://src/scenes/boot_selector.tscn") as PackedScene
	assert_not_null(scene, "La escena boot_selector.tscn debe existir")

	var selector := scene.instantiate() as BootSelector
	assert_not_null(selector, "Debe instanciarse como BootSelector")

	selector._ready()

	assert_not_null(selector.get_tutorial_button(), "El botón de Mazmorra Tutorial debe existir")
	assert_not_null(selector.get_sandbox_button(), "El botón de Painted Valley debe existir")

	selector.free()
