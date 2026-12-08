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



func test_return_crystal_portals_use_explicit_tscn_prefab() -> void:
	var portal_scenes: PackedStringArray = [
		"res://levels/forest/forest_level.tscn",
		"res://levels/hub_town_prototype/hub_town_prototype.tscn",
		"res://levels/poc_sandbox/poc_sandbox.tscn",
		"res://levels/tutorial/tutorial_level.tscn",
		"res://src/scenes/showroom/animation_showroom_level.tscn",
	]
	for scene_path: String in portal_scenes:
		var content: String = FileAccess.get_file_as_string(scene_path)
		assert_true(
			content.contains("res://src/scenes/props/return_crystal_portal.tscn"),
			"%s debe instanciar el prefab explícito return_crystal_portal.tscn" % scene_path
		)
		assert_false(
			content.contains("return_crystal_portal.gd"),
			"%s no debe instanciar return_crystal_portal.gd como nodo script-only" % scene_path
		)
	var showroom_gd: String = FileAccess.get_file_as_string("res://src/scenes/showroom/animation_showroom_level.gd")
	assert_false(
		showroom_gd.contains("ReturnCrystalPortal.new()"),
		"animation_showroom_level.gd no debe instanciar ReturnCrystalPortal.new() por código"
	)


func test_tutorial_stages_exist_and_avoid_bare_portal_scripts() -> void:
	var tutorial_stages: PackedStringArray = [
		"res://levels/tutorial/stage_01_movement.tscn",
		"res://levels/tutorial/stage_02_combat.tscn",
		"res://levels/tutorial/stage_03_loot.tscn",
		"res://levels/tutorial/stage_04_puzzles.tscn",
		"res://levels/tutorial/stage_05_magic.tscn",
	]
	for stage_path: String in tutorial_stages:
		assert_true(FileAccess.file_exists(stage_path), "Debe existir %s" % stage_path)
		var content: String = FileAccess.get_file_as_string(stage_path)
		assert_false(
			content.contains("return_crystal_portal.gd"),
			"%s no debe usar return_crystal_portal.gd sin prefab .tscn" % stage_path
		)


func test_all_interactive_markers_provide_real_3d_editor_previews() -> void:
	var combat := CombatTargetMarker.new()
	var orc_preview: Node3D = combat._create_editor_preview_node()
	assert_not_null(orc_preview, "CombatTargetMarker debe generar preview 3D real por defecto")
	if orc_preview != null:
		orc_preview.free()

	combat.archetype_id = "SHIELD_SKELETON"
	var skel_preview: Node3D = combat._create_editor_preview_node()
	assert_not_null(skel_preview, "CombatTargetMarker SHIELD_SKELETON debe generar preview 3D real")
	if skel_preview != null:
		skel_preview.free()

	combat.archetype_id = "NONE"
	combat.model_kind = "DUMMY"
	var dummy_preview: Node3D = combat._create_editor_preview_node()
	assert_not_null(dummy_preview, "CombatTargetMarker DUMMY debe generar preview 3D real")
	if dummy_preview != null:
		dummy_preview.free()
	combat.free()

	var carry_barrel := CarryableMarker.new()
	var barrel_preview: Node3D = carry_barrel._create_editor_preview_node()
	assert_not_null(barrel_preview, "CarryableMarker BARREL debe generar preview 3D real")
	if barrel_preview != null:
		barrel_preview.free()
	carry_barrel.kind = "CRYSTAL_KEY"
	var key_preview: Node3D = carry_barrel._create_editor_preview_node()
	assert_not_null(key_preview, "CarryableMarker CRYSTAL_KEY debe generar preview 3D real")
	if key_preview != null:
		key_preview.free()
	carry_barrel.free()

	var markers: Array[StageMarkerBase] = [
		WeightSwitchMarker.new(),
		CrystalPedestalMarker.new(),
		MagicAltarMarker.new(),
		GateMarker.new(),
	]
	for marker: StageMarkerBase in markers:
		var preview: Node3D = marker._create_editor_preview_node()
		assert_not_null(preview, "%s debe generar preview 3D real en editor" % marker.get_class())
		if preview != null:
			preview.free()
		marker.free()


func test_interactive_markers_match_runtime_colored_blockout_meshes() -> void:
	var barrel := CarryableMarker.new()
	barrel.use_blockout_only = true
	var barrel_prev: Node3D = barrel._create_editor_preview_node()
	var barrel_mesh := barrel_prev.get_node_or_null("BlockoutMesh") as MeshInstance3D
	assert_not_null(barrel_mesh, "Barril debe mostrar BlockoutMesh sólido incluso con use_blockout_only=true")
	assert_true(barrel_mesh.mesh is BoxMesh, "Barril debe usar BoxMesh igual que el runtime")
	assert_almost_eq(barrel_mesh.position.y, 0.375, 0.01, "Barril debe apoyarse al ras del suelo (y=0)")
	var barrel_mat := barrel_mesh.material_override as StandardMaterial3D
	assert_eq(barrel_mat.shading_mode, BaseMaterial3D.SHADING_MODE_PER_VERTEX)
	assert_almost_eq(barrel_mat.albedo_color.r, 0.85, 0.02, "Barril debe conservar su color ámbar")
	barrel_prev.free()
	barrel.free()

	var sw := WeightSwitchMarker.new()
	var sw_prev: Node3D = sw._create_editor_preview_node()
	var sw_mesh := sw_prev.get_node_or_null("BlockoutMesh") as MeshInstance3D
	assert_not_null(sw_mesh, "WeightSwitchMarker debe usar BlockoutMesh")
	assert_true(sw_mesh.mesh is BoxMesh)
	assert_almost_eq(sw_mesh.position.y, 0.07, 0.01, "Placa de peso debe apoyarse al ras del suelo")
	sw_prev.free()
	sw.free()

	var ped := CrystalPedestalMarker.new()
	var ped_prev: Node3D = ped._create_editor_preview_node()
	var ped_mesh := ped_prev.get_node_or_null("BlockoutMesh") as MeshInstance3D
	assert_not_null(ped_mesh, "CrystalPedestalMarker debe usar BlockoutMesh")
	assert_true(ped_mesh.mesh is BoxMesh)
	assert_almost_eq(ped_mesh.position.y, 0.325, 0.01, "Pedestal debe apoyarse al ras del suelo")
	ped_prev.free()
	ped.free()
