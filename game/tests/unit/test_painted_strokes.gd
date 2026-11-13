extends GutTestLite
## Suite de pruebas unitarias para PaintedStrokesGenerator (Painted Valley Art Pipeline).

func test_strokes_generator_dimensions_and_format() -> void:
	var img := PaintedStrokesGenerator.generate_image(128, 8128)
	assert_not_null(img, "La imagen generada no debe ser nula")
	assert_eq(img.get_width(), 128, "El ancho debe coincidir con el tamaño solicitado")
	assert_eq(img.get_height(), 128, "El alto debe coincidir con el tamaño solicitado")
	assert_eq(img.get_format(), Image.FORMAT_RGBA8, "El formato debe ser RGBA8")


func test_strokes_generator_is_deterministic() -> void:
	var img_a := PaintedStrokesGenerator.generate_image(64, 8128)
	var img_b := PaintedStrokesGenerator.generate_image(64, 8128)

	var data_a := img_a.get_data()
	var data_b := img_b.get_data()

	assert_eq(data_a, data_b, "Dos ejecuciones con la misma semilla deben producir bytes identicos")


func test_strokes_generator_different_seeds_produce_different_patterns() -> void:
	var img_a := PaintedStrokesGenerator.generate_image(64, 8128)
	var img_b := PaintedStrokesGenerator.generate_image(64, 9999)

	var data_a := img_a.get_data()
	var data_b := img_b.get_data()

	assert_ne(data_a, data_b, "Semillas distintas deben producir patrones distintos")


func test_strokes_generator_channel_distribution() -> void:
	var img := PaintedStrokesGenerator.generate_image(64, 8128)
	var found_stones: bool = false
	var has_red_variation: bool = false
	var base_red := 128.0 / 255.0

	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if absf(c.r - base_red) > 0.05:
				has_red_variation = true
			if c.b > 0.1:
				found_stones = true

	assert_true(has_red_variation, "El canal rojo debe presentar variacion tonal de pinceladas")
	assert_true(found_stones, "El canal azul debe contener trazos de piedras dispersas")
