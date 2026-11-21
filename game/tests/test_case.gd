class_name GutTestLite
extends RefCounted
## Clase base ligera compatible con las aserciones de GUT (Godot Unit Test).
## Permite ejecutar las suites en modo headless con run_tests.gd o migrar de forma transparente al addon GUT.

var _failures: Array[String] = []
var _assertions_count: int = 0


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func reset_state() -> void:
	_failures.clear()
	_assertions_count = 0


func get_failures() -> Array[String]:
	return _failures


func get_assertions_count() -> int:
	return _assertions_count


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	_assertions_count += 1
	if actual != expected:
		var detail := "Esperado: %s | Obtenido: %s" % [str(expected), str(actual)]
		if not message.is_empty():
			detail = "%s (%s)" % [message, detail]
		_failures.append(detail)


func assert_ne(actual: Variant, not_expected: Variant, message: String = "") -> void:
	_assertions_count += 1
	if actual == not_expected:
		var detail := "No se esperaba: %s" % [str(not_expected)]
		if not message.is_empty():
			detail = "%s (%s)" % [message, detail]
		_failures.append(detail)


func assert_true(actual: bool, message: String = "Se esperaba true") -> void:
	_assertions_count += 1
	if not actual:
		_failures.append(message)


func assert_false(actual: bool, message: String = "Se esperaba false") -> void:
	_assertions_count += 1
	if actual:
		_failures.append(message)


func assert_null(actual: Variant, message: String = "Se esperaba valor nulo") -> void:
	_assertions_count += 1
	if actual != null:
		_failures.append(message)


func assert_not_null(actual: Variant, message: String = "Se esperaba valor no nulo") -> void:
	_assertions_count += 1
	if actual == null:
		_failures.append(message)


func assert_almost_eq(actual: float, expected: float, tolerance: float = 0.01, message: String = "") -> void:
	_assertions_count += 1
	if absf(actual - expected) > tolerance:
		var detail := "Esperado: %.4f ± %.4f | Obtenido: %.4f" % [expected, tolerance, actual]
		if not message.is_empty():
			detail = "%s (%s)" % [message, detail]
		_failures.append(detail)
