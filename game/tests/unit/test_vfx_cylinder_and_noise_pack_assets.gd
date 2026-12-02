extends GutTestLite
## Suite de verificación de assets importados para VFX (Spec 153).

const CYLINDER_OBJ_PATH := "res://assets/models/vfx/sm_cylinder.obj"
const NOISE_PACK_DIR := "res://assets/textures/noise/lelu_noise_pack"
const ALLOWED_EXTENSIONS: Array[String] = ["png", "tga", "exr", "jpg"]


func test_sm_cylinder_obj_exists_and_non_empty() -> void:
	assert_true(FileAccess.file_exists(CYLINDER_OBJ_PATH), "Debe existir sm_cylinder.obj en res://assets/models/vfx/")
	var file := FileAccess.open(CYLINDER_OBJ_PATH, FileAccess.READ)
	assert_not_null(file, "Debe poder abrirse sm_cylinder.obj en lectura")
	if file != null:
		assert_true(file.get_length() > 0, "sm_cylinder.obj no debe estar vacío")
		file.close()


func test_lelu_noise_pack_textures_imported_without_non_texture_files() -> void:
	var dir := DirAccess.open(NOISE_PACK_DIR)
	assert_not_null(dir, "Debe existir el directorio res://assets/textures/noise/lelu_noise_pack")
	if dir == null:
		return

	var texture_count: int = 0
	var non_texture_files: Array[String] = []

	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while entry != "":
		if not dir.current_is_dir():
			var ext: String = entry.get_extension().to_lower()
			if ext == "import":
				entry = dir.get_next()
				continue
			if ext in ALLOWED_EXTENSIONS:
				texture_count += 1
				var full_path: String = "%s/%s" % [NOISE_PACK_DIR, entry]
				var file := FileAccess.open(full_path, FileAccess.READ)
				assert_not_null(file, "Debe poder abrirse la textura: %s" % entry)
				if file != null:
					assert_true(file.get_length() > 0, "La textura no debe estar vacía: %s" % entry)
					file.close()
			else:
				non_texture_files.append(entry)
		entry = dir.get_next()
	dir.list_dir_end()

	assert_eq(non_texture_files.size(), 0, "No deben existir archivos no-textura (ej. .txt): %s" % str(non_texture_files))
	assert_eq(texture_count, 49, "Deben existir exactamente las 49 texturas de LeLu's Noise Pack")
