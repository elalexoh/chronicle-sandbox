extends SceneTree
## Runner headless de pruebas unitarias para Godot 4.
## Descubre y ejecuta todos los archivos res://tests/unit/test_*.gd.


func _init() -> void:
	var test_dirs: Array[String] = ["res://tests/unit", "res://tests/integration"]
	var test_files: Array[String] = []
	for d in test_dirs:
		test_files.append_array(_discover_test_files(d))
	var total_tests: int = 0
	var passed_tests: int = 0
	var failed_tests: int = 0

	print("==================================================")
	print(" Clone FFCC - Suite de Pruebas Unitarias (GUT/CLI)")
	print("==================================================")

	for file_path in test_files:
		var script: Script = load(file_path)
		if script == null or not script.can_instantiate():
			print("[ERROR] No se pudo compilar/instanciar el script: %s" % file_path)
			failed_tests += 1
			continue

		print("\nSuite: %s" % file_path)
		var suite_tests_run: int = 0
		var methods := script.get_script_method_list()
		for method_info in methods:
			var method_name: String = method_info["name"]
			if not method_name.begins_with("test_"):
				continue

			suite_tests_run += 1
			total_tests += 1
			var instance: Object = script.new()
			if instance.has_method("reset_state"):
				instance.call("reset_state")
			if instance.has_method("before_each"):
				instance.call("before_each")

			instance.call(method_name)

			if instance.has_method("after_each"):
				instance.call("after_each")

			var failures: Array = []
			if instance.has_method("get_failures"):
				failures = instance.call("get_failures")

			for child in root.get_children():
				root.remove_child(child)
				child.free()

			if failures.is_empty():
				passed_tests += 1
				print("  [PASS] %s" % method_name)
			else:
				failed_tests += 1
				print("  [FAIL] %s" % method_name)
				for failure_msg in failures:
					print("         -> %s" % str(failure_msg))

		if suite_tests_run == 0:
			print("[ERROR] Suite sin métodos test_* ejecutados: %s" % file_path)
			failed_tests += 1

	print("\n--------------------------------------------------")
	print("Resumen: %d ejecutados | %d exitosos | %d fallidos" % [total_tests, passed_tests, failed_tests])
	print("--------------------------------------------------")

	if failed_tests > 0 or total_tests == 0:
		quit(1)
	else:
		quit(0)


func _discover_test_files(dir_path: String) -> Array[String]:
	var results: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return results

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			if file_name.begins_with("test_") and file_name.ends_with(".gd"):
				results.append("%s/%s" % [dir_path, file_name])
		file_name = dir.get_next()
	dir.list_dir_end()
	results.sort()
	return results
