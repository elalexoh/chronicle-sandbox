extends SceneTree
## Script automatizado para capturar capturas de pantalla de alta resolución
## comparando Opción A (Shader 2D Anime) y Opción B (Cúmulos 3D Ghibli).

func _init() -> void:
	var out_dir: String = "C:/Users/alexa/.gemini/antigravity/brain/d19ce11a-32ec-4d16-bdca-79be55398bd7"

	var capture = func(file_name: String) -> void:
		for i in range(12):
			await process_frame
		var tex := root.get_texture()
		if tex != null:
			var img := tex.get_image()
			if img != null:
				var path := "%s/%s" % [out_dir, file_name]
				img.save_png(path)
				print("[SAVED] %s" % path)

	# ========================================================
	# 1. Capturar Opción A: Shader de Cielo Anime 2D
	# ========================================================
	var scene_a := load("res://src/scenes/sandbox_anime_sky_2d.tscn") as PackedScene
	if scene_a == null:
		print("[ERROR] No se pudo cargar sandbox_anime_sky_2d.tscn")
		quit(1)
		return

	var sandbox_a := scene_a.instantiate() as SandboxAnimeSky2D
	root.add_child(sandbox_a)
	for i in range(5):
		await process_frame
	sandbox_a.call("hide_hud")
	for i in range(5):
		await process_frame

	# Opción A - Mediodía
	sandbox_a.call("_apply_preset", AnimeSky2DAdapter.Preset.DAY)
	sandbox_a.call("_set_view_overview")
	await capture.call("anime_sky_2d_noon.png")

	# Opción A - Atardecer
	sandbox_a.call("_apply_preset", AnimeSky2DAdapter.Preset.SUNSET)
	await capture.call("anime_sky_2d_sunset.png")

	sandbox_a.queue_free()
	for i in range(5):
		await process_frame

	# ========================================================
	# 2. Capturar Opción B: Cúmulos 3D de Mallas Cel-Shaded
	# ========================================================
	var scene_b := load("res://src/scenes/sandbox_ghibli_clouds_3d.tscn") as PackedScene
	if scene_b == null:
		print("[ERROR] No se pudo cargar sandbox_ghibli_clouds_3d.tscn")
		quit(1)
		return

	var sandbox_b := scene_b.instantiate() as SandboxGhibliClouds3D
	root.add_child(sandbox_b)
	for i in range(5):
		await process_frame
	sandbox_b.call("hide_hud")
	for i in range(5):
		await process_frame

	# Opción B - Mediodía
	sandbox_b.call("apply_preset", GhibliCloudMesh.Preset.DAY)
	sandbox_b.call("_set_view_overview")
	await capture.call("ghibli_clouds_3d_noon.png")

	# Opción B - Atardecer
	sandbox_b.call("apply_preset", GhibliCloudMesh.Preset.SUNSET)
	sandbox_b.call("_set_view_tower")
	await capture.call("ghibli_clouds_3d_sunset.png")

	sandbox_b.queue_free()
	for i in range(3):
		await process_frame

	print("[SUCCESS] Todas las capturas de comparación fueron generadas.")
	quit(0)
