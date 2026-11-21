extends GutTestLite
## Suite de pruebas unitarias para Geometría Cyclops Editor-Friendly (Spec 76).
## Valida que Tutorial Stage 01, Showroom y Hub Central contengan nodos CyclopsBlocks y CyclopsBlock
## serializados en la escena .tscn, sin mallas nativas procedurales (PlaneMesh, CylinderMesh, BoxMesh).

const TUTORIAL_STAGE_01_PATH: String = "res://levels/tutorial/stage_01_movement.tscn"
const TUTORIAL_STAGE_02_PATH: String = "res://levels/tutorial/stage_02_combat.tscn"
const TUTORIAL_STAGE_03_PATH: String = "res://levels/tutorial/stage_03_loot.tscn"
const TUTORIAL_STAGE_04_PATH: String = "res://levels/tutorial/stage_04_puzzles.tscn"
const TUTORIAL_STAGE_05_PATH: String = "res://levels/tutorial/stage_05_magic.tscn"
const SHOWROOM_SCENE_PATH: String = "res://src/scenes/showroom/animation_showroom_level.tscn"
const HUB_SCENE_PATH: String = "res://levels/hub/hub_level.tscn"


func test_tutorial_stage_01_contains_cyclops_blocks_for_all_terrain_elements() -> void:
	var packed := load(TUTORIAL_STAGE_01_PATH) as PackedScene
	assert_not_null(packed, "stage_01_movement.tscn debe ser un PackedScene válido")

	var stage := packed.instantiate() as Node3D
	assert_not_null(stage, "Debe instanciarse stage_01_movement")

	var decor := stage.get_node_or_null("Decor") as Node3D
	assert_not_null(decor, "Debe existir el nodo Decor")

	var cyclops_blocks := decor.get_node_or_null("CyclopsBlocks") as Node3D
	assert_not_null(cyclops_blocks, "Decor debe contener CyclopsBlocks")

	# Suelo y puente
	assert_not_null(cyclops_blocks.get_node_or_null("Block_Floor_Main"), "Debe existir Block_Floor_Main")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_South_Bridge"), "Debe existir Block_South_Bridge")

	# Escalones de elevación eliminados en favor de arena minimalista 4x4
	assert_null(cyclops_blocks.get_node_or_null("Block_Step_Low_05m"), "No debe existir Block_Step_Low_05m")
	assert_null(cyclops_blocks.get_node_or_null("Block_Step_Mid_10m"), "No debe existir Block_Step_Mid_10m")
	assert_null(cyclops_blocks.get_node_or_null("Block_Step_High_15m"), "No debe existir Block_Step_High_15m")

	# Marco de puerta norte modelado como bloques Cyclops puros
	assert_not_null(cyclops_blocks.get_node_or_null("Block_Door_Pillar_Left"), "Debe existir Block_Door_Pillar_Left")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_Door_Pillar_Right"), "Debe existir Block_Door_Pillar_Right")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_Door_Beam_Top"), "Debe existir Block_Door_Beam_Top")

	# Zona Este de Referencia de Escalas (1u -> 2u -> 3u) y Casa de 2 Pisos (6x6u, 8u altura total)
	assert_not_null(cyclops_blocks.get_node_or_null("Block_Floor_East_Patio"), "Debe existir Block_Floor_East_Patio")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_Crate_1u"), "Debe existir escalón de 1 unidad (Block_Crate_1u)")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_Awning_2u"), "Debe existir escalón de 2 unidades (Block_Awning_2u)")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_Balcony_3u"), "Debe existir balcón de 3 unidades (Block_Balcony_3u)")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_House_Door_Lintel_2u"), "Debe existir dintel de puerta de 2u (Block_House_Door_Lintel_2u)")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_House_Floor_2F"), "Debe existir forjado de 2do piso a 3u (Block_House_Floor_2F)")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_House_Wall_2F_Back"), "Debe existir cuerpo de 2do piso a 6u (Block_House_Wall_2F_Back)")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_House_Roof_Base_7u"), "Debe existir base de tejado a 7u (Block_House_Roof_Base_7u)")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_House_Roof_Ridge_8u"), "Debe existir cumbrera de tejado a 8u (Block_House_Roof_Ridge_8u)")

	# Arena minimalista: sin muros perimetrales ni curbs ni marcos nativos
	assert_null(cyclops_blocks.get_node_or_null("Block_Wall_West"), "No debe existir Block_Wall_West en arena minimalista")
	assert_null(cyclops_blocks.get_node_or_null("Block_Wall_East"), "No debe existir Block_Wall_East en arena minimalista")
	assert_null(cyclops_blocks.get_node_or_null("Block_Wall_North_Left"), "No debe existir Block_Wall_North_Left")
	assert_null(cyclops_blocks.get_node_or_null("Block_Wall_North_Right"), "No debe existir Block_Wall_North_Right")
	assert_null(cyclops_blocks.get_node_or_null("Block_Curb_South_Left"), "No debe existir Block_Curb_South_Left")
	assert_null(cyclops_blocks.get_node_or_null("Block_Curb_South_Right"), "No debe existir Block_Curb_South_Right")
	assert_null(decor.get_node_or_null("NorthDoorFrame"), "NO debe existir NorthDoorFrame nativo")

	# Ningún MeshInstance3D nativo de Godot fuera de los bloques internos de Cyclops
	var non_cyclops_meshes: Array[Node] = []
	for m in stage.find_children("*", "MeshInstance3D"):
		if not (m.get_parent() is CyclopsBlock):
			non_cyclops_meshes.append(m)
	assert_eq(non_cyclops_meshes.size(), 0, "Stage 1 no debe contener ningún MeshInstance3D nativo fuera de CyclopsBlock")

	# Validar que StageDefinitionReader reconoce has_cyclops_geometry y permite caminar hasta la casa en X=14 sin muro invisible
	var reader := GodotStageMapReader.new()
	var def := reader.read_stage(packed, false, 0)
	assert_not_null(def, "StageDefinition no debe ser nulo")
	assert_true(def.has_cyclops_geometry, "Stage 01 debe marcar has_cyclops_geometry = true")

	var layout := ArenaLayoutConfig.new()
	layout.apply_stage_definition(def, false)
	var test_east_pos := Vector3(13.5, 0.0, 0.0)
	var resolved_east := layout.resolve_wall_collisions(test_east_pos, 0.35)
	assert_almost_eq(resolved_east.x, 13.5, 0.01, "El jugador debe poder caminar hasta X=13.5 en la zona de la casa sin muro invisible")

	stage.free()


func test_tutorial_stage_02_contains_cyclops_blocks_8x8_and_no_native_meshes() -> void:
	var packed := load(TUTORIAL_STAGE_02_PATH) as PackedScene
	assert_not_null(packed, "stage_02_combat.tscn debe ser un PackedScene válido")

	var stage := packed.instantiate() as Node3D
	assert_not_null(stage, "Debe instanciarse stage_02_combat")

	var decor := stage.get_node_or_null("Decor") as Node3D
	assert_not_null(decor, "Debe existir el nodo Decor")

	var cyclops_blocks := decor.get_node_or_null("CyclopsBlocks") as Node3D
	assert_not_null(cyclops_blocks, "Decor debe contener CyclopsBlocks")

	# Suelo 8x8 y puente sur
	assert_not_null(cyclops_blocks.get_node_or_null("Block_Floor_Main"), "Debe existir Block_Floor_Main")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_South_Bridge"), "Debe existir Block_South_Bridge")

	# Marco de puerta norte modelado como bloques Cyclops puros
	assert_not_null(cyclops_blocks.get_node_or_null("Block_Door_Pillar_Left"), "Debe existir Block_Door_Pillar_Left")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_Door_Pillar_Right"), "Debe existir Block_Door_Pillar_Right")
	assert_not_null(cyclops_blocks.get_node_or_null("Block_Door_Beam_Top"), "Debe existir Block_Door_Beam_Top")

	# Arena minimalista 8x8: sin muros perimetrales ni curbs ni marcos nativos
	assert_null(cyclops_blocks.get_node_or_null("Block_Wall_West"), "No debe existir Block_Wall_West en arena abierta")
	assert_null(cyclops_blocks.get_node_or_null("Block_Wall_East"), "No debe existir Block_Wall_East en arena abierta")
	assert_null(cyclops_blocks.get_node_or_null("Block_Wall_North_Left"), "No debe existir Block_Wall_North_Left")
	assert_null(cyclops_blocks.get_node_or_null("Block_Wall_North_Right"), "No debe existir Block_Wall_North_Right")
	assert_null(cyclops_blocks.get_node_or_null("Block_Curb_South_Left"), "No debe existir Block_Curb_South_Left")
	assert_null(cyclops_blocks.get_node_or_null("Block_Curb_South_Right"), "No debe existir Block_Curb_South_Right")
	assert_null(decor.get_node_or_null("NorthDoorFrame"), "NO debe existir NorthDoorFrame nativo con BoxMesh")

	# Ningún MeshInstance3D nativo de Godot fuera de los bloques internos de Cyclops
	var non_cyclops_meshes: Array[Node] = []
	for m in stage.find_children("*", "MeshInstance3D"):
		if not (m.get_parent() is CyclopsBlock):
			non_cyclops_meshes.append(m)
	assert_eq(non_cyclops_meshes.size(), 0, "Stage 2 no debe contener ningún MeshInstance3D nativo fuera de CyclopsBlock")

	# Validar que StageDefinitionReader reconoce dimensiones 8x8 y has_cyclops_geometry
	var reader := GodotStageMapReader.new()
	var def := reader.read_stage(packed, false, 1)
	assert_not_null(def, "StageDefinition no debe ser nulo")
	assert_true(def.has_cyclops_geometry, "Stage 02 debe marcar has_cyclops_geometry = true")
	assert_eq(def.floors.size(), 1, "Stage 02 debe tener 1 floor marker")
	assert_almost_eq(def.floors[0].size.x, 8.0, 0.001, "El ancho del suelo debe ser 8.0m")
	assert_almost_eq(def.floors[0].size.z, 8.0, 0.001, "La profundidad del suelo debe ser 8.0m")

	stage.free()


func test_tutorial_stages_03_04_05_contain_cyclops_blocks_8x8_and_no_native_decor_meshes() -> void:
	var remaining_stages := [
		{"path": TUTORIAL_STAGE_03_PATH, "idx": 2, "name": "Stage 3"},
		{"path": TUTORIAL_STAGE_04_PATH, "idx": 3, "name": "Stage 4"},
		{"path": TUTORIAL_STAGE_05_PATH, "idx": 4, "name": "Stage 5"},
	]

	for item in remaining_stages:
		var packed := load(item.path) as PackedScene
		assert_not_null(packed, "%s debe ser un PackedScene válido" % item.name)

		var stage := packed.instantiate() as Node3D
		assert_not_null(stage, "Debe instanciarse %s" % item.name)

		var decor := stage.get_node_or_null("Decor") as Node3D
		assert_not_null(decor, "%s debe contener Decor" % item.name)

		var cyclops_blocks := decor.get_node_or_null("CyclopsBlocks") as Node3D
		assert_not_null(cyclops_blocks, "Decor debe contener CyclopsBlocks en %s" % item.name)

		# Suelo 8x8 y puente sur
		assert_not_null(cyclops_blocks.get_node_or_null("Block_Floor_Main"), "Debe existir Block_Floor_Main en %s" % item.name)
		assert_not_null(cyclops_blocks.get_node_or_null("Block_South_Bridge"), "Debe existir Block_South_Bridge en %s" % item.name)

		# Marco de puerta norte en Cyclops puro
		assert_not_null(cyclops_blocks.get_node_or_null("Block_Door_Pillar_Left"), "Debe existir Block_Door_Pillar_Left en %s" % item.name)
		assert_not_null(cyclops_blocks.get_node_or_null("Block_Door_Pillar_Right"), "Debe existir Block_Door_Pillar_Right en %s" % item.name)
		assert_not_null(cyclops_blocks.get_node_or_null("Block_Door_Beam_Top"), "Debe existir Block_Door_Beam_Top en %s" % item.name)

		# Sin muros perimetrales ni marcos nativos
		assert_null(cyclops_blocks.get_node_or_null("Block_Wall_West"), "No debe existir Block_Wall_West en %s" % item.name)
		assert_null(cyclops_blocks.get_node_or_null("Block_Wall_East"), "No debe existir Block_Wall_East en %s" % item.name)
		assert_null(decor.get_node_or_null("NorthDoorFrame"), "NO debe existir NorthDoorFrame nativo en %s" % item.name)

		# Cero mallas nativas persistidas en la escena fuera de los bloques de Cyclops y previews
		var non_cyclops_meshes: Array[Node] = []
		for m in stage.find_children("*", "MeshInstance3D"):
			if not (m.get_parent() is CyclopsBlock) and m.name != "__EditorPreview":
				non_cyclops_meshes.append(m)
		assert_eq(non_cyclops_meshes.size(), 0, "%s no debe contener mallas nativas fuera de CyclopsBlock" % item.name)

		# Validar lectura de 8x8m
		var reader := GodotStageMapReader.new()
		var def := reader.read_stage(packed, item.idx == 4, item.idx)
		assert_not_null(def, "StageDefinition no debe ser nulo para %s" % item.name)
		assert_true(def.has_cyclops_geometry, "%s debe tener has_cyclops_geometry = true" % item.name)
		assert_eq(def.floors.size(), 1, "%s debe tener 1 floor marker" % item.name)
		assert_almost_eq(def.floors[0].size.x, 8.0, 0.001, "Ancho del suelo debe ser 8.0m en %s" % item.name)
		assert_almost_eq(def.floors[0].size.z, 8.0, 0.001, "Profundidad del suelo debe ser 8.0m en %s" % item.name)

		stage.free()


func test_showroom_scene_contains_cyclops_blocks_and_no_procedural_platform() -> void:
	var packed := load(SHOWROOM_SCENE_PATH) as PackedScene
	assert_not_null(packed, "animation_showroom_level.tscn debe ser un PackedScene válido")

	var showroom := packed.instantiate() as AnimationShowroomLevel
	assert_not_null(showroom, "Debe instanciarse AnimationShowroomLevel")
	showroom._ready()

	# 1. Debe existir CyclopsBlocks y Block_0
	var cyclops_root := showroom.get_node_or_null("CyclopsBlocks") as Node3D
	assert_not_null(cyclops_root, "Debe existir CyclopsBlocks en AnimationShowroomLevel")

	var block_0 := cyclops_root.get_node_or_null("Block_0") as Node3D
	assert_not_null(block_0, "Debe existir Block_0 bajo CyclopsBlocks")

	# 2. NO debe existir la plataforma procedural de CylinderMesh
	var procedural_platform := showroom.get_node_or_null("ShowroomPlatform")
	assert_null(procedural_platform, "NO debe existir ShowroomPlatform procedural con CylinderMesh")

	showroom.free()


func test_hub_central_contains_cyclops_blocks_and_no_primitive_plane_mesh() -> void:
	var packed := load(HUB_SCENE_PATH) as PackedScene
	assert_not_null(packed, "hub_level.tscn debe ser un PackedScene válido")

	var hub := packed.instantiate() as CentralHubLevel
	assert_not_null(hub, "Debe instanciarse CentralHubLevel")
	hub._ready()

	var world := hub.find_child("World", true, false) as Node3D
	assert_not_null(world, "Debe existir el nodo World en HubLevel")

	# 1. Debe existir CyclopsBlocks y Block_Floor_Hub
	var cyclops_root := world.get_node_or_null("CyclopsBlocks") as Node3D
	assert_not_null(cyclops_root, "World debe contener CyclopsBlocks")

	var floor_block := cyclops_root.get_node_or_null("Block_Floor_Hub") as Node3D
	assert_not_null(floor_block, "CyclopsBlocks debe contener Block_Floor_Hub")

	# 2. NO debe existir Ground como MeshInstance3D nativo con PlaneMesh
	var legacy_ground := world.get_node_or_null("Ground") as MeshInstance3D
	assert_null(legacy_ground, "NO debe existir Ground con PlaneMesh procedural")

	hub.free()


func test_all_stages_cyclops_blocks_have_integer_unit_grid_and_exact_1_to_1_uv_texel_density() -> void:
	var stage_paths: Array[String] = [
		TUTORIAL_STAGE_01_PATH,
		TUTORIAL_STAGE_02_PATH,
		TUTORIAL_STAGE_03_PATH,
		TUTORIAL_STAGE_04_PATH,
		TUTORIAL_STAGE_05_PATH,
	]

	for path in stage_paths:
		var packed := load(path) as PackedScene
		assert_not_null(packed, "Debe cargar %s" % path)
		var stage := packed.instantiate() as Node3D
		var blocks := stage.find_children("*", "CyclopsBlock", true, false)
		assert_true(blocks.size() > 0, "%s debe tener al menos un CyclopsBlock" % path)

		for b_node in blocks:
			var block := b_node as CyclopsBlock
			assert_not_null(block, "Nodo debe ser CyclopsBlock")
			var pos := block.position
			assert_almost_eq(pos.x, roundf(pos.x), 0.001, "Posición X de %s en %s debe ser entera (1u grid)" % [block.name, path])
			assert_almost_eq(pos.y, roundf(pos.y), 0.001, "Posición Y de %s en %s debe ser entera (1u grid)" % [block.name, path])
			assert_almost_eq(pos.z, roundf(pos.z), 0.001, "Posición Z de %s en %s debe ser entera (1u grid)" % [block.name, path])

			var mvd := block.mesh_vector_data
			assert_not_null(mvd, "%s debe tener mesh_vector_data" % block.name)
			var v_pos_dv: DataVectorFloat = mvd.vertex_data.get("position") as DataVectorFloat
			var fv_uv_dv: DataVectorFloat = mvd.face_vertex_data.get("uv0") as DataVectorFloat
			var fv_vidx_dv: DataVectorInt = mvd.face_vertex_data.get("vertex_index") as DataVectorInt
			assert_not_null(v_pos_dv, "Debe existir position en vertex_data de %s" % block.name)
			assert_not_null(fv_uv_dv, "Debe existir uv0 en face_vertex_data de %s" % block.name)
			assert_not_null(fv_vidx_dv, "Debe existir vertex_index en face_vertex_data de %s" % block.name)

			# Verificar que todos los vértices estén en coordenadas enteras de 1 unidad
			for flt in v_pos_dv.data:
				assert_almost_eq(flt, roundf(flt), 0.001, "Vértice de %s en %s debe ser múltiplo entero de 1 unidad" % [block.name, path])

			var f_norm_dv: DataVectorFloat = mvd.face_data.get("normal") as DataVectorFloat

			# Verificar densidad UV 1:1 en las 6 caras (ninguna arista estirada respecto a la proyección triplanar de Cyclops)
			for face_i in range(6):
				var fn := Vector3.UP
				if f_norm_dv != null and f_norm_dv.data.size() >= (face_i + 1) * 3:
					fn = Vector3(f_norm_dv.data[face_i * 3], f_norm_dv.data[face_i * 3 + 1], f_norm_dv.data[face_i * 3 + 2])
				var abs_fn := fn.abs()
				var base_fv: int = face_i * 4
				for corner in range(4):
					var fv_a: int = base_fv + corner
					var fv_b: int = base_fv + ((corner + 1) % 4)
					var va_idx: int = fv_vidx_dv.data[fv_a]
					var vb_idx: int = fv_vidx_dv.data[fv_b]

					var pa := Vector3(v_pos_dv.data[va_idx * 3], v_pos_dv.data[va_idx * 3 + 1], v_pos_dv.data[va_idx * 3 + 2])
					var pb := Vector3(v_pos_dv.data[vb_idx * 3], v_pos_dv.data[vb_idx * 3 + 1], v_pos_dv.data[vb_idx * 3 + 2])
					var uva := Vector2(fv_uv_dv.data[fv_a * 2], fv_uv_dv.data[fv_a * 2 + 1])
					var uvb := Vector2(fv_uv_dv.data[fv_b * 2], fv_uv_dv.data[fv_b * 2 + 1])

					var proj_a: Vector2
					var proj_b: Vector2
					if abs_fn.x >= abs_fn.y and abs_fn.x >= abs_fn.z:
						proj_a = Vector2(-pa.z, -pa.y)
						proj_b = Vector2(-pb.z, -pb.y)
					elif abs_fn.y >= abs_fn.x and abs_fn.y >= abs_fn.z:
						proj_a = Vector2(-pa.x, -pa.z)
						proj_b = Vector2(-pb.x, -pb.z)
					else:
						proj_a = Vector2(-pa.x, -pa.y)
						proj_b = Vector2(-pb.x, -pb.y)

					var len_proj_3d: float = proj_a.distance_to(proj_b)
					var len_uv: float = uva.distance_to(uvb)
					assert_almost_eq(
						len_uv,
						len_proj_3d,
						0.001,
						"Arista %d de cara %d en %s (%s) debe tener escala UV 1:1 sin estiramiento" % [corner, face_i, block.name, path]
					)

		stage.free()
