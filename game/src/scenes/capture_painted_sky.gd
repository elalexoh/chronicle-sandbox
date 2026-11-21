extends SceneTree

func _init() -> void:
	var out_dir: String = "C:/Users/alexa/.gemini/antigravity/brain/d19ce11a-32ec-4d16-bdca-79be55398bd7"
	var scene := load("res://src/scenes/sandbox_painted_sky.tscn") as PackedScene
	if scene == null:
		print("[ERROR] No se pudo cargar sandbox_painted_sky.tscn")
		quit(1)
		return

	var sandbox := scene.instantiate() as SandboxPaintedSky
	root.add_child(sandbox)
	for i in range(3):
		await process_frame
	sandbox.call("hide_hud")
	for i in range(3):
		await process_frame

	# Función auxiliar para esperar frames y capturar
	var capture = func(file_name: String) -> void:
		sandbox.call("hide_hud")
		for i in range(12):
			await process_frame
		var tex := root.get_texture()
		if tex != null:
			var img := tex.get_image()
			if img != null:
				var path := "%s/%s" % [out_dir, file_name]
				img.save_png(path)
				print("[SAVED] %s" % path)

	# 1. Captura Mediodía (Noon) con vista a la gran Torre Cúmulo
	sandbox.call("_apply_preset", 0) # Noon
	sandbox.call("_set_view_tower")
	await capture.call("painted_sky_noon.png")

	# 2. Captura Atardecer (Sunset) con vista a los Picos Nevados y Banco de Nubes
	sandbox.call("_apply_preset", 3) # Sunset
	sandbox.call("_set_view_peaks")
	await capture.call("painted_sky_sunset.png")

	# 3. Captura Gran Angular (Wide)
	sandbox.call("_apply_preset", 2) # Golden Hour
	sandbox.call("_set_view_wide")
	await capture.call("painted_sky_wide.png")

	sandbox.queue_free()
	quit(0)
