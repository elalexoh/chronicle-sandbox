extends SceneTree
## Script generador de contenido editable (Fase 5: T19, T20, T21, T22).
## Ejecutar con: godot --headless -s tools/build_tutorial_levels.gd

func _init() -> void:
	print("[BUILDER] Generando props de niveles...")
	_ensure_dir("res://levels/props")
	_ensure_dir("res://levels/tutorial")

	var cliff_skirt_scene := _build_cliff_skirt()
	var south_bridge_scene := _build_south_bridge()
	var north_frame_scene := _build_north_frame()
	var stone_ramp_scene := _build_stone_ramp()
	var goal_beacon_scene := _build_goal_beacon()

	print("[BUILDER] Generando los 5 mapas tutorial...")
	var stage_scenes: Array[PackedScene] = []
	for i in range(5):
		var stage_scene := _build_stage_scene(i, cliff_skirt_scene, south_bridge_scene, north_frame_scene, stone_ramp_scene, goal_beacon_scene)
		stage_scenes.append(stage_scene)

	print("[BUILDER] Generando StageSequence (tutorial_dungeon.tres)...")
	var seq := StageSequence.new()
	seq.sequence_id = "tutorial_dungeon"
	seq.stages = stage_scenes
	var save_err := ResourceSaver.save(seq, "res://levels/tutorial/tutorial_dungeon.tres")
	if save_err == OK:
		print("[BUILDER] ¡Secuencia tutorial_dungeon.tres guardada exitosamente!")
	else:
		printerr("[ERROR] Falló guardado de tutorial_dungeon.tres: ", save_err)

	quit(0)


func _ensure_dir(path: String) -> void:
	var da := DirAccess.open("res://")
	if da != null and not da.dir_exists(path):
		da.make_dir_recursive(path)


func _set_owners(root: Node, node: Node) -> void:
	if node != root:
		node.owner = root
	for child in node.get_children():
		_set_owners(root, child)


func _save_packed(root: Node, path: String) -> PackedScene:
	_set_owners(root, root)
	var scene := PackedScene.new()
	scene.pack(root)
	ResourceSaver.save(scene, path)
	print("  -> Guardado: ", path)
	return scene


func _build_cliff_skirt() -> PackedScene:
	var root := Node3D.new()
	root.name = "CliffSkirt"

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "CliffSkirtMesh"
	var box := BoxMesh.new()
	box.size = Vector3(13.2, 3.2, 11.2)
	mesh_inst.mesh = box
	mesh_inst.position = Vector3(0.0, -1.62, 0.0)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.26, 0.28, 0.18, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mesh_inst.material_override = mat

	root.add_child(mesh_inst)
	var scene := _save_packed(root, "res://levels/props/cliff_skirt.tscn")
	root.free()
	return scene


func _build_south_bridge() -> PackedScene:
	var root := Node3D.new()
	root.name = "SouthBridge"

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "SouthBridgeMesh"
	var box := BoxMesh.new()
	box.size = Vector3(3.2, 1.4, 2.6)
	mesh_inst.mesh = box
	mesh_inst.position = Vector3(0.0, -0.68, 6.2)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.42, 0.24, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mesh_inst.material_override = mat

	root.add_child(mesh_inst)
	var scene := _save_packed(root, "res://levels/props/south_bridge.tscn")
	root.free()
	return scene


func _build_north_frame() -> PackedScene:
	var root := Node3D.new()
	root.name = "NorthDoorFrame"

	var left_pillar := MeshInstance3D.new()
	left_pillar.name = "LeftPillar"
	var pbox := BoxMesh.new()
	pbox.size = Vector3(0.5, 2.4, 0.5)
	left_pillar.mesh = pbox
	left_pillar.position = Vector3(-1.65, 1.2, -4.8)
	root.add_child(left_pillar)

	var right_pillar := MeshInstance3D.new()
	right_pillar.name = "RightPillar"
	right_pillar.mesh = pbox
	right_pillar.position = Vector3(1.65, 1.2, -4.8)
	root.add_child(right_pillar)

	var top_beam := MeshInstance3D.new()
	top_beam.name = "TopBeam"
	var tbox := BoxMesh.new()
	tbox.size = Vector3(3.8, 0.4, 0.5)
	top_beam.mesh = tbox
	top_beam.position = Vector3(0.0, 2.4, -4.8)
	root.add_child(top_beam)

	var scene := _save_packed(root, "res://levels/props/north_door_frame.tscn")
	root.free()
	return scene


func _build_stone_ramp() -> PackedScene:
	var root := StaticBody3D.new()
	root.name = "StoneRamp"
	root.position = Vector3(2.4, 0.24, 0.55)
	root.rotation.x = deg_to_rad(-18.0)

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var col_box := BoxShape3D.new()
	col_box.size = Vector3(1.5, 0.18, 2.1)
	col.shape = col_box
	root.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "MeshInstance3D"
	var rbox := BoxMesh.new()
	rbox.size = Vector3(1.5, 0.18, 2.1)
	mesh_inst.mesh = rbox

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.48, 0.60, 0.74, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mesh_inst.material_override = mat
	root.add_child(mesh_inst)

	var scene := _save_packed(root, "res://levels/props/stone_ramp.tscn")
	root.free()
	return scene


func _build_goal_beacon() -> PackedScene:
	var root := Node3D.new()
	root.name = "GoalBeacon"

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "BeaconMesh"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.05
	cyl.bottom_radius = 1.15
	cyl.height = 0.06
	mesh_inst.mesh = cyl
	mesh_inst.position = Vector3(0.0, 0.04, -2.0)

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.88, 0.28, 0.72)
	mesh_inst.material_override = mat

	root.add_child(mesh_inst)
	var scene := _save_packed(root, "res://levels/props/goal_beacon.tscn")
	root.free()
	return scene


func _build_stage_scene(
	stage_idx: int,
	cliff_scene: PackedScene,
	bridge_scene: PackedScene,
	frame_scene: PackedScene,
	ramp_scene: PackedScene,
	beacon_scene: PackedScene
) -> PackedScene:
	var root := StageMapRoot.new()

	## Common settings
	var wall_h: float = 2.4
	var wall_t: float = 0.50

	## FloorArea
	var floor_m := FloorAreaMarker.new()
	floor_m.name = "stage_floor_main"
	floor_m.size_xz = Vector2(13.0, 11.0)
	floor_m.thickness = 0.5
	floor_m.position = Vector3(0.0, 0.0, 0.0)
	root.add_child(floor_m)

	## Walls
	var walls_data: Array[Dictionary] = [
		{"name": "stage_west_wall", "pos": Vector3(-6.2, 0.0, 0.0), "size": Vector3(wall_t, wall_h, 11.0)},
		{"name": "stage_east_wall", "pos": Vector3(6.2, 0.0, 0.0), "size": Vector3(wall_t, wall_h, 11.0)},
		{"name": "stage_north_left_wall", "pos": Vector3(-3.9, 0.0, -5.0), "size": Vector3(4.6, wall_h, wall_t)},
		{"name": "stage_north_right_wall", "pos": Vector3(3.9, 0.0, -5.0), "size": Vector3(4.6, wall_h, wall_t)},
		{"name": "stage_south_left_curb", "pos": Vector3(-3.9, 0.0, 5.2), "size": Vector3(4.6, 0.70, wall_t)},
		{"name": "stage_south_right_curb", "pos": Vector3(3.9, 0.0, 5.2), "size": Vector3(4.6, 0.70, wall_t)}
	]
	for w_info in walls_data:
		var wm := WallMarker.new()
		wm.name = w_info["name"]
		wm.size = w_info["size"]
		wm.position = w_info["pos"]
		root.add_child(wm)

	## Gates
	var north_gate := GateMarker.new()
	north_gate.name = "NorthGate"
	north_gate.side = "NORTH"
	north_gate.position = Vector3(0.0, 0.0, -4.8)
	north_gate.gap_width = 3.5
	north_gate.trigger_margin = 0.45
	root.add_child(north_gate)

	var south_gate := GateMarker.new()
	south_gate.name = "SouthGate"
	south_gate.side = "SOUTH"
	south_gate.position = Vector3(0.0, 0.0, 5.2)
	south_gate.gap_width = 3.5
	south_gate.trigger_margin = 0.55
	root.add_child(south_gate)

	## Spawns
	var spawn_entry := PlayerSpawnMarker.new()
	spawn_entry.name = "PlayerSpawn_Entry"
	spawn_entry.spawn_kind = "ENTRY"
	spawn_entry.position = Vector3(0.0, 0.0, 3.8)
	root.add_child(spawn_entry)

	var spawn_return := PlayerSpawnMarker.new()
	spawn_return.name = "PlayerSpawn_Return"
	spawn_return.spawn_kind = "RETURN"
	spawn_return.position = Vector3(0.0, 0.0, -3.2)
	root.add_child(spawn_return)

	## Decor container
	var decor := Node3D.new()
	decor.name = "Decor"
	decor.add_child(cliff_scene.instantiate())
	decor.add_child(bridge_scene.instantiate())
	decor.add_child(frame_scene.instantiate())

	var out_path: String = ""

	match stage_idx:
		0:
			root.name = "Stage01Movement"
			root.stage_title = "STAGE 1/5: MOVIMIENTO Y SALTO"
			root.floor_color = Color(0.36, 0.42, 0.24, 1.0)
			root.objective_text = "Reto: Sube por la rampa de piedra o salta con [B] (Espacio / Botón A) y acércate a la Baliza Dorada."
			root.objective_progress_text = "Reto: ¡Muy bien! Acércate a la Baliza Dorada o a la Reja Norte (▲) para abrir la puerta."
			root.challenge_type = "REACH_ZONE"

			## Elevation blocks
			var blk_low := ElevationBlockMarker.new()
			blk_low.name = "step_low_05m"
			blk_low.size = Vector3(3.6, 0.55, 2.8)
			blk_low.position = Vector3(2.4, 0.0, -1.6)
			root.add_child(blk_low)

			var blk_mid := ElevationBlockMarker.new()
			blk_mid.name = "step_mid_10m"
			blk_mid.size = Vector3(2.4, 0.45, 2.2)
			blk_mid.position = Vector3(-2.6, 0.0, 0.8)
			root.add_child(blk_mid)

			var blk_high := ElevationBlockMarker.new()
			blk_high.name = "step_high_15m"
			blk_high.size = Vector3(2.4, 0.90, 2.2)
			blk_high.position = Vector3(-2.6, 0.0, -1.8)
			root.add_child(blk_high)

			## Goal Zones
			var gz_jump := GoalZoneMarker.new()
			gz_jump.name = "jump_advance_zone"
			gz_jump.position = Vector3(0.0, 0.0, -0.2)
			gz_jump.size_xz = Vector2(10.0, 2.8)
			gz_jump.require_jump = true
			root.add_child(gz_jump)

			var gz_beacon := GoalZoneMarker.new()
			gz_beacon.name = "north_terrace_beacon"
			gz_beacon.position = Vector3(0.0, 0.0, -2.6)
			gz_beacon.size_xz = Vector2(10.0, 2.0)
			gz_beacon.require_jump = false
			root.add_child(gz_beacon)

			decor.add_child(ramp_scene.instantiate())
			decor.add_child(beacon_scene.instantiate())
			out_path = "res://levels/tutorial/stage_01_movement.tscn"

		1:
			root.name = "Stage02Combat"
			root.stage_title = "STAGE 2/5: COMBATE CUERPO A CUERPO"
			root.floor_color = Color(0.42, 0.34, 0.24, 1.0)
			root.objective_text = "Reto: Derrota a los 2 Orcos con [A] (J/Z/Botón B en Xbox) o Ataque Cargado ({done} / {total} derrotados)."
			root.challenge_type = "DEFEAT_ENEMIES"
			root.challenge_enemy_count = 2

			var dummy := CombatTargetMarker.new()
			dummy.name = "dummy_immortal"
			dummy.target_id = "dummy_immortal"
			dummy.display_name = "Training Dummy"
			dummy.max_hp = 999
			dummy.defense = 0
			dummy.is_immortal = true
			dummy.position = Vector3(0.0, 0.0, 0.8)
			dummy.respawn_seconds = 0.0
			dummy.model_kind = "DUMMY"
			root.add_child(dummy)

			var orc_a := CombatTargetMarker.new()
			orc_a.name = "goblin_left"
			orc_a.target_id = "goblin_left"
			orc_a.display_name = "Orc Raider A"
			orc_a.max_hp = 50
			orc_a.defense = 2
			orc_a.position = Vector3(-2.6, 0.0, -1.4)
			orc_a.respawn_seconds = 999.0
			orc_a.model_kind = "ORC"
			root.add_child(orc_a)

			var orc_b := CombatTargetMarker.new()
			orc_b.name = "goblin_right"
			orc_b.target_id = "goblin_right"
			orc_b.display_name = "Orc Warrior B"
			orc_b.max_hp = 50
			orc_b.defense = 2
			orc_b.position = Vector3(2.6, 0.0, -1.4)
			orc_b.respawn_seconds = 999.0
			orc_b.model_kind = "ORC_LARGE"
			root.add_child(orc_b)

			out_path = "res://levels/tutorial/stage_02_combat.tscn"

		2:
			root.name = "Stage03Loot"
			root.stage_title = "STAGE 3/5: COFRE DEL TESORO Y BOTÍN"
			root.floor_color = Color(0.38, 0.40, 0.22, 1.0)
			root.objective_text = "Reto: Golpea el Cofre del Tesoro con [A] para abrirlo."
			root.objective_progress_text = "Reto: Acércate a los objetos que cayeron del cofre para recogerlos automáticamente."
			root.challenge_type = "OPEN_CHEST_AND_LOOT"
			root.challenge_chest_id = "treasure_chest_center"

			var chest := CombatTargetMarker.new()
			chest.name = "treasure_chest_center"
			chest.target_id = "treasure_chest_center"
			chest.display_name = "Treasure Chest"
			chest.max_hp = 15
			chest.defense = 0
			chest.is_stationary = true
			chest.position = Vector3(0.0, 0.0, -0.6)
			chest.respawn_seconds = 4.0
			chest.model_kind = "CHEST"
			root.add_child(chest)

			out_path = "res://levels/tutorial/stage_03_loot.tscn"

		3:
			root.name = "Stage04Puzzles"
			root.stage_title = "STAGE 4/5: LEVANTAR, APILAR Y PUZZLES [X]"
			root.floor_color = Color(0.28, 0.38, 0.30, 1.0)
			root.objective_text = "Reto: Usa [X] (I / Botón Y en Xbox) para poner un Barril en la Baldosa Derecha Y la Llave Azul en el Pedestal Izquierdo."
			root.challenge_type = "SOLVE_PUZZLES"
			root.challenge_require_switch = true
			root.challenge_require_pedestal = true

			var barrel_a := CarryableMarker.new()
			barrel_a.name = "barrel_1"
			barrel_a.entity_id = "barrel_1"
			barrel_a.display_name = "Wooden Barrel A"
			barrel_a.kind = "BARREL"
			barrel_a.position = Vector3(2.6, 0.0, 1.4)
			root.add_child(barrel_a)

			var barrel_b := CarryableMarker.new()
			barrel_b.name = "barrel_2"
			barrel_b.entity_id = "barrel_2"
			barrel_b.display_name = "Wooden Barrel B"
			barrel_b.kind = "BARREL"
			barrel_b.position = Vector3(4.2, 0.0, 1.4)
			root.add_child(barrel_b)

			var key := CarryableMarker.new()
			key.name = "crystal_key_orb"
			key.entity_id = "crystal_key_orb"
			key.display_name = "Crystal Key"
			key.kind = "CRYSTAL_KEY"
			key.position = Vector3(-2.6, 0.0, 1.4)
			root.add_child(key)

			var sw := WeightSwitchMarker.new()
			sw.name = "weight_switch"
			sw.position = Vector3(2.8, 0.0, -1.5)
			root.add_child(sw)

			var ped := CrystalPedestalMarker.new()
			ped.name = "crystal_pedestal"
			ped.position = Vector3(-2.8, 0.0, -1.5)
			root.add_child(ped)

			out_path = "res://levels/tutorial/stage_04_puzzles.tscn"

		4:
			root.name = "Stage05Magic"
			root.stage_title = "STAGE 5/5: ALTAR DE MAGIA Y SPELL STACKING [Y]"
			root.floor_color = Color(0.34, 0.30, 0.42, 1.0)
			root.objective_text = "Reto: Mantén [Y] (Shift/U / Botón X en Xbox) para mover el Target Ring y lanza un hechizo sobre el Altar Central."
			root.challenge_type = "CAST_ON_ALTAR"

			var guard_a := CombatTargetMarker.new()
			guard_a.name = "goblin_left"
			guard_a.target_id = "goblin_left"
			guard_a.display_name = "Crystal Guardian A"
			guard_a.max_hp = 60
			guard_a.defense = 2
			guard_a.position = Vector3(-2.8, 0.0, -1.8)
			guard_a.respawn_seconds = 6.0
			guard_a.model_kind = "ORC"
			root.add_child(guard_a)

			var guard_b := CombatTargetMarker.new()
			guard_b.name = "goblin_right"
			guard_b.target_id = "goblin_right"
			guard_b.display_name = "Crystal Guardian B"
			guard_b.max_hp = 60
			guard_b.defense = 2
			guard_b.position = Vector3(2.8, 0.0, -1.8)
			guard_b.respawn_seconds = 6.0
			guard_b.model_kind = "ORC"
			root.add_child(guard_b)

			var altar := MagicAltarMarker.new()
			altar.name = "magic_altar"
			altar.position = Vector3(0.0, 0.0, 0.0)
			root.add_child(altar)

			out_path = "res://levels/tutorial/stage_05_magic.tscn"

	root.add_child(decor)
	var scene := _save_packed(root, out_path)
	root.free()
	return scene
