extends GutTestLite

## Pruebas unitarias para WindControllerCore.
## Valida los 5 niveles de intensidad de viento, ciclado circular y vector de dirección.

func test_default_level_is_normal() -> void:
	var wind := WindControllerCore.new()
	assert_eq(wind.get_level_count(), 5, "Debe tener 5 niveles de intensidad")
	assert_eq(wind.get_current_level_index(), 2, "Por defecto debe iniciar en índice 2 (Normal)")
	assert_almost_eq(wind.get_current_strength(), 0.40, 0.001, "La fuerza por defecto debe ser 0.40")
	assert_true(wind.get_current_level_name().contains("Normal"), "El nombre debe indicar 'Normal'")


func test_cycle_strength_full_loop() -> void:
	var wind := WindControllerCore.new()
	assert_eq(wind.get_current_level_index(), 2, "Inicio en Normal (2)")

	# De Normal (2) pasa a Fuerte (3)
	var l3 := wind.cycle_strength()
	assert_eq(wind.get_current_level_index(), 3)
	assert_almost_eq(float(l3["strength"]), 0.80, 0.001)

	# De Fuerte (3) pasa a Vendaval (4)
	var l4 := wind.cycle_strength()
	assert_eq(wind.get_current_level_index(), 4)
	assert_almost_eq(float(l4["strength"]), 1.50, 0.001)

	# De Vendaval (4) pasa a Calma (0)
	var l0 := wind.cycle_strength()
	assert_eq(wind.get_current_level_index(), 0)
	assert_almost_eq(float(l0["strength"]), 0.00, 0.001)

	# De Calma (0) pasa a Brisa (1)
	var l1 := wind.cycle_strength()
	assert_eq(wind.get_current_level_index(), 1)
	assert_almost_eq(float(l1["strength"]), 0.15, 0.001)

	# De Brisa (1) regresa a Normal (2)
	var l2 := wind.cycle_strength()
	assert_eq(wind.get_current_level_index(), 2)
	assert_almost_eq(float(l2["strength"]), 0.40, 0.001)


func test_set_level_index_clamping() -> void:
	var wind := WindControllerCore.new()

	wind.set_level_index(-10)
	assert_eq(wind.get_current_level_index(), 0, "Índice negativo debe acotarse a 0")

	wind.set_level_index(100)
	assert_eq(wind.get_current_level_index(), 4, "Índice excesivo debe acotarse al máximo (4)")


func test_wind_direction_vector() -> void:
	var wind := WindControllerCore.new()
	assert_eq(wind.get_wind_direction(), Vector3(0.0, 0.0, 1.0), "Dirección por defecto es Vector3(0, 0, 1)")

	wind.set_wind_direction(Vector3(10.0, 0.0, 0.0))
	assert_almost_eq(wind.get_wind_direction().x, 1.0, 0.001, "Debe normalizar el vector de dirección")
	assert_almost_eq(wind.get_wind_direction().length(), 1.0, 0.001, "Longitud normalizada debe ser 1.0")

	wind.set_wind_direction(Vector3.ZERO)
	assert_eq(wind.get_wind_direction(), Vector3(0.0, 0.0, 1.0), "Vector cero debe hacer fallback seguro")
