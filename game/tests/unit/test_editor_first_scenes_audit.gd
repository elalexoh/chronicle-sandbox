extends GutTestLite
## Prueba de Auditoría Editor-First (Spec 141):
## Recorre todos los escenarios jugables (.gd + .tscn) buscando elementos, modelos 3D,
## NPCs, cajas o enemigos instanciados por código en lugar de existir explícitamente en el .tscn.

const PLAYABLE_LEVEL_SCRIPTS: Array[Dictionary] = [
	{"name": "poc_sandbox", "gd": "res://levels/poc_sandbox/poc_sandbox.gd", "tscn": "res://levels/poc_sandbox/poc_sandbox.tscn"},
	{"name": "hub_level", "gd": "res://levels/hub/hub_level.gd", "tscn": "res://levels/hub/hub_level.tscn"},
	{"name": "hub_town_prototype", "gd": "res://levels/hub_town_prototype/hub_town_prototype.gd", "tscn": "res://levels/hub_town_prototype/hub_town_prototype.tscn"},
	{"name": "forest_level", "gd": "res://levels/forest/forest_level.gd", "tscn": "res://levels/forest/forest_level.tscn"},
	{"name": "tutorial_level", "gd": "res://levels/tutorial/tutorial_level.gd", "tscn": "res://levels/tutorial/tutorial_level.tscn"},
]

const FORBIDDEN_PATTERNS: Array[String] = [
	"MeshInstance3D.new()",
	"BoxMesh.new()",
	"CylinderMesh.new()",
	"SphereMesh.new()",
	"PlaneMesh.new()",
	"GodotNpcInteractable.new()",
	"GodotPushableBox.new()",
	"ReturnCrystalPortal.new()",
	"GodotChronicleProp.new()",
	"spawn_bestiary_enemy(",
	".glb\"",
]


func _scan_script_for_violations(gd_path: String) -> Array[String]:
	var violations: Array[String] = []
	var f := FileAccess.open(gd_path, FileAccess.READ)
	if f == null:
		violations.append("No se pudo abrir el script: %s" % gd_path)
		return violations

	var line_num: int = 0
	while not f.eof_reached():
		line_num += 1
		var raw_line: String = f.get_line()
		var trimmed: String = raw_line.strip_edges()
		if trimmed.is_empty() or trimmed.begins_with("#") or trimmed.begins_with("const ") or trimmed.begins_with("@export") or trimmed.begins_with("PlayerModelChoice."):
			continue
		for pattern in FORBIDDEN_PATTERNS:
			if trimmed.contains(pattern):
				violations.append("%s:%d -> contiene '%s'" % [gd_path, line_num, pattern])
	f.close()
	return violations


func test_all_playable_levels_are_strictly_editor_first() -> void:
	var all_violations: Array[String] = []
	for entry in PLAYABLE_LEVEL_SCRIPTS:
		var lvl_name: String = str(entry["name"])
		var gd_path: String = str(entry["gd"])
		var tscn_path: String = str(entry["tscn"])
		assert_true(ResourceLoader.exists(tscn_path), "Debe existir la escena %s" % tscn_path)
		var v: Array[String] = _scan_script_for_violations(gd_path)
		for item in v:
			all_violations.append("[%s] %s" % [lvl_name, item])

	assert_eq(
		all_violations.size(),
		0,
		"Se encontraron elementos no Editor-First instanciados en código:\n  - " + "\n  - ".join(all_violations)
	)
