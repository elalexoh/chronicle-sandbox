extends GutTestLite

## Suite de pruebas unitarias para RetroVFXSprite3D.
## Valida avance determinista de frames, modos LOOP y ONESHOT,
## configuración en suelo horizontal (axis = AXIS_Y) y señal animation_finished.

var _vfx: RetroVFXSprite3D


func before_each() -> void:
	_vfx = RetroVFXSprite3D.new()


func after_each() -> void:
	if _vfx != null and is_instance_valid(_vfx) and not _vfx.is_queued_for_deletion():
		_vfx.free()


func test_retro_vfx_sprite_3d_defaults() -> void:
	assert_eq(_vfx.axis, Vector3.AXIS_Y, "Por defecto debe proyectarse plano sobre el suelo (AXIS_Y)")
	assert_false(_vfx.shaded, "Debe ser unshaded para luminosidad mágica")
	assert_true(_vfx.double_sided, "Debe ser visible desde ambos lados")
	assert_eq(_vfx.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST, "Debe preservar filtrado nearest retro")
	assert_eq(_vfx.render_priority, 1, "Render priority debe ser 1 para evitar z-fighting")


func test_retro_vfx_sprite_3d_loop_advance() -> void:
	# Crear 3 texturas dummy para la animación
	var dummy_frames: Array[Texture2D] = []
	for i in range(3):
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		dummy_frames.append(ImageTexture.create_from_image(img))

	_vfx.setup_frames(dummy_frames, 10.0, RetroVFXSprite3D.PlayMode.LOOP)
	assert_eq(_vfx.current_frame_idx, 0, "Debe iniciar en frame 0")

	# Avanzar 0.1s (1 frame a 10 FPS)
	_vfx.advance(0.1)
	assert_eq(_vfx.current_frame_idx, 1, "Debe avanzar a frame 1")

	# Avanzar 0.1s
	_vfx.advance(0.1)
	assert_eq(_vfx.current_frame_idx, 2, "Debe avanzar a frame 2")

	# Avanzar 0.1s (debe ciclar a 0 en modo LOOP)
	_vfx.advance(0.1)
	assert_eq(_vfx.current_frame_idx, 0, "Modo LOOP debe volver al frame 0")


func test_retro_vfx_sprite_3d_oneshot_finishes() -> void:
	var dummy_frames: Array[Texture2D] = []
	for i in range(2):
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		dummy_frames.append(ImageTexture.create_from_image(img))

	var state := {"finished": false}
	_vfx.animation_finished.connect(func() -> void:
		state["finished"] = true
	)

	_vfx.setup_frames(dummy_frames, 10.0, RetroVFXSprite3D.PlayMode.ONESHOT)
	_vfx.advance(0.1) # Frame 1
	assert_eq(_vfx.current_frame_idx, 1, "Debe estar en frame 1")
	assert_false(state["finished"], "No debe emitir antes del fin")

	_vfx.advance(0.1) # Alcanza el final
	assert_true(state["finished"], "Debe emitir animation_finished en ONESHOT al terminar")
	assert_true(_vfx.is_queued_for_deletion(), "Debe marcarse para queue_free al terminar")
