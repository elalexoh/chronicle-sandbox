extends GutTestLite
## Pruebas unitarias para StageBox, StageGeometryMath y StageDefinition (T01, T02, T04).


func test_stage_box_containment_and_clamping() -> void:
	var box := StageBox.new("test_floor", Vector3(0.0, 0.0, 0.0), Vector3(10.0, 0.5, 8.0))

	assert_true(box.contains_xz(Vector3(0.0, 0.0, 0.0)), "El centro debe estar contenido")
	assert_true(box.contains_xz(Vector3(5.0, 0.0, 4.0)), "El borde exacto debe estar contenido")
	assert_false(box.contains_xz(Vector3(5.1, 0.0, 0.0)), "Fuera en X debe retornar false")
	assert_false(box.contains_xz(Vector3(0.0, 0.0, -4.1)), "Fuera en Z debe retornar false")

	## Con margen
	assert_true(box.contains_xz(Vector3(4.0, 0.0, 3.0), 0.5), "Punto interior con margen")
	assert_false(box.contains_xz(Vector3(4.8, 0.0, 0.0), 0.5), "Cerca del borde con margen debe fallar")

	## Proyección
	var projected := box.closest_point_xz(Vector3(12.0, 1.5, -10.0), 0.5)
	assert_almost_eq(projected.x, 4.5, 0.001, "X proyectada al borde interior")
	assert_almost_eq(projected.y, 1.5, 0.001, "Y debe conservarse intacta")
	assert_almost_eq(projected.z, -3.5, 0.001, "Z proyectada al borde interior")


func test_snap_box_yaw_multiples_of_90_and_arbitrary_angles() -> void:
	var orig_size := Vector3(4.0, 2.0, 6.0)

	## 0 rad (0°)
	var snap_0 := StageGeometryMath.snap_box_yaw(orig_size, 0.0)
	assert_true(bool(snap_0.get("was_exact", false)), "0° es múltiplo exacto")
	assert_eq(int(snap_0.get("snapped_deg", -1)), 0, "snapped_deg debe ser 0")
	assert_eq(snap_0.get("size", Vector3.ZERO), orig_size, "A 0° size se mantiene igual")

	## 90° (PI/2 rad)
	var snap_90 := StageGeometryMath.snap_box_yaw(orig_size, PI * 0.5)
	assert_true(bool(snap_90.get("was_exact", false)), "90° es exacto")
	assert_eq(int(snap_90.get("snapped_deg", -1)), 90, "snapped_deg debe ser 90")
	var expected_90 := Vector3(6.0, 2.0, 4.0)
	assert_eq(snap_90.get("size", Vector3.ZERO), expected_90, "A 90° se intercambian X y Z")

	## 180° (PI rad)
	var snap_180 := StageGeometryMath.snap_box_yaw(orig_size, PI)
	assert_true(bool(snap_180.get("was_exact", false)), "180° es exacto")
	assert_eq(int(snap_180.get("snapped_deg", -1)), 180, "snapped_deg debe ser 180")
	assert_eq(snap_180.get("size", Vector3.ZERO), orig_size, "A 180° size se mantiene igual")

	## 37° (no múltiplo de 90°) -> debe redondearse a 0° con was_exact = false
	var snap_37 := StageGeometryMath.snap_box_yaw(orig_size, deg_to_rad(37.0))
	assert_false(bool(snap_37.get("was_exact", true)), "37° no es exacto")
	assert_eq(int(snap_37.get("snapped_deg", -1)), 0, "37° se redondea a 0°")
	assert_eq(snap_37.get("size", Vector3.ZERO), orig_size, "Size no intercambia ejes al redondear a 0°")

	## 72° -> redondea a 90° con was_exact = false
	var snap_72 := StageGeometryMath.snap_box_yaw(orig_size, deg_to_rad(72.0))
	assert_false(bool(snap_72.get("was_exact", true)), "72° no es exacto")
	assert_eq(int(snap_72.get("snapped_deg", -1)), 90, "72° se redondea a 90°")
	assert_eq(snap_72.get("size", Vector3.ZERO), expected_90, "Size intercambia ejes al redondear a 90°")


func test_union_rect_and_union_containment() -> void:
	## Dos suelos en "L": Box A de (0,0) a (10, 4) y Box B de (6, 4) a (10, 10)
	var box_a := StageBox.new("floor_a", Vector3(5.0, 0.0, 2.0), Vector3(10.0, 0.5, 4.0))
	var box_b := StageBox.new("floor_b", Vector3(8.0, 0.0, 7.0), Vector3(4.0, 0.5, 6.0))
	var floors: Array[StageBox] = [box_a, box_b]

	var u_rect := StageGeometryMath.union_rect(floors)
	assert_almost_eq(u_rect.position.x, 0.0, 0.01, "AABB min X debe ser 0")
	assert_almost_eq(u_rect.position.y, 0.0, 0.01, "AABB min Z debe ser 0")
	assert_almost_eq(u_rect.size.x, 10.0, 0.01, "AABB size X debe ser 10")
	assert_almost_eq(u_rect.size.y, 10.0, 0.01, "AABB size Z debe ser 10")

	## Probar is_inside_union
	assert_true(StageGeometryMath.is_inside_union(floors, Vector3(2.0, 0.0, 2.0)), "Dentro de box A")
	assert_true(StageGeometryMath.is_inside_union(floors, Vector3(8.0, 0.0, 8.0)), "Dentro de box B")
	## Punto en la juntura (x=8, z=4) debe estar contenido sin costuras
	assert_true(StageGeometryMath.is_inside_union(floors, Vector3(8.0, 0.0, 4.0)), "En la juntura entre A y B")
	## Punto en el hueco de la L (x=2, z=8) no debe estar contenido
	assert_false(StageGeometryMath.is_inside_union(floors, Vector3(2.0, 0.0, 8.0)), "En el hueco de la L no está contenido")

	## Probar clamp_to_union
	var inside_point := Vector3(2.0, 0.0, 2.0)
	assert_eq(StageGeometryMath.clamp_to_union(floors, inside_point), inside_point, "Punto interior queda intacto")
	var outside_point := Vector3(2.0, 0.0, 8.0)
	var clamped := StageGeometryMath.clamp_to_union(floors, outside_point, 0.0)
	assert_true(StageGeometryMath.is_inside_union(floors, clamped), "El punto clampeado debe quedar dentro de la unión")


func test_validator_handles_missing_elements_and_duplicates() -> void:
	var validator := StageDefinitionValidator.new()
	var def := StageDefinition.new()

	## Sin suelos, sin spawn, sin NorthGate (no terminal)
	def.challenge = StageChallengeConfig.new(StageChallengeConfig.TYPE_CAST_ON_ALTAR)
	var warnings := validator.validate(def, false)

	assert_true(warnings.size() >= 3, "Debe reportar múltiples advertencias")
	assert_eq(def.floors.size(), 1, "Debe proveer un suelo de fallback")
	assert_true(def.has_entry_spawn, "Debe generar spawn en base al suelo")
	assert_eq(def.challenge.challenge_type, StageChallengeConfig.TYPE_NONE, "Sin altar se degrada a TYPE_NONE")

	## Test duplicados de id
	var def2 := StageDefinition.new()
	def2.floors.append(StageBox.new("tile", Vector3.ZERO, Vector3(5, 0.5, 5)))
	def2.floors.append(StageBox.new("tile", Vector3(5, 0, 0), Vector3(5, 0.5, 5)))
	def2.combat_target_spawns.append({"id": "goblin", "max_hp": 50, "is_immortal": false, "is_stationary": false})
	def2.combat_target_spawns.append({"id": "goblin", "max_hp": 50, "is_immortal": false, "is_stationary": false})
	def2.challenge = StageChallengeConfig.new(StageChallengeConfig.TYPE_DEFEAT_ENEMIES, {"count": 10})
	def2.has_north_gate = true
	def2.has_entry_spawn = true
	def2.entry_spawn = Vector3(1, 0, 1)

	var w2 := validator.validate(def2, false)
	assert_eq(def2.floors[1].id, "tile_2", "Suelo duplicado renombrado con sufijo _2")
	assert_eq(str(def2.combat_target_spawns[1]["id"]), "goblin_2", "Objetivo duplicado renombrado con sufijo _2")
	assert_eq(def2.challenge.get_int_param("count"), 2, "Con 2 enemigos mortales count=10 se limita a 2")


func test_tutorial_stage_presets_validate_cleanly() -> void:
	var validator := StageDefinitionValidator.new()
	for i in range(5):
		var def: StageDefinition = StageDefinitionBuilder.tutorial_stage(i)
		assert_not_null(def, "Preset tutorial stage %d debe construirse" % i)
		var is_last: bool = (i == 4)
		var warnings := validator.validate(def, is_last)
		assert_eq(warnings.size(), 0, "Preset tutorial stage %d debe validar sin advertencias: %s" % [i, str(warnings)])


func test_l_shaped_room_bounds_and_wall_collisions() -> void:
	## Escenario 3: Sala en forma de "L" con 2 suelos y muros circundantes
	var builder := StageDefinitionBuilder.new()
	builder.with_id("l_shaped_stage").with_title("L SHAPED ROOM")
	## Suelo horizontal: (5, -0.25, 2), size (10, 0.5, 4) -> x: 0..10, z: 0..4
	builder.with_floor("floor_h", Vector3(5.0, -0.25, 2.0), Vector3(10.0, 0.5, 4.0))
	## Suelo vertical: (8, -0.25, 7), size (4, 0.5, 6) -> x: 6..10, z: 4..10
	builder.with_floor("floor_v", Vector3(8.0, -0.25, 7.0), Vector3(4.0, 0.5, 6.0))

	## Muro en la esquina interior del hueco (bloqueando x=6, z=4)
	builder.with_wall("inner_corner_wall", Vector3(5.5, 1.2, 4.5), Vector3(1.0, 2.4, 1.0))
	builder.with_spawns(Vector3(2.0, 0.0, 2.0))
	var def := builder.build()

	var cfg := ArenaLayoutConfig.new()
	cfg.apply_stage_definition(def, true)

	## Caminar dentro de la rama horizontal
	assert_true(cfg.is_within_bounds(Vector3(3.0, 0.0, 2.0)), "Dentro de rama horizontal")
	## Caminar dentro de la rama vertical
	assert_true(cfg.is_within_bounds(Vector3(8.0, 0.0, 8.0)), "Dentro de rama vertical")
	## Caminar por la juntura (x=8, z=4)
	assert_true(cfg.is_within_bounds(Vector3(8.0, 0.0, 4.0)), "En la juntura entre ambas ramas")
	## El hueco exterior no es caminable
	assert_false(cfg.is_within_bounds(Vector3(2.0, 0.0, 8.0)), "En el hueco exterior de la L")

	## Resolver colisión contra el muro interior
	var hit_pos := Vector3(5.8, 0.0, 4.2)
	var resolved := cfg.resolve_wall_collisions(hit_pos, 0.4)
	assert_ne(resolved, hit_pos, "El muro de la esquina interior debe desplazar al jugador fuera")


func test_union_seam_allows_walking_through_adjacent_hallway_with_margin() -> void:
	## Room_1 [-8..8] x [-5..5], Link [8..16] x [-1..1], Room2 [16..32] x [-8..8]
	var boxes: Array[StageBox] = [
		StageBox.new("room1", Vector3(0.0, -0.25, 0.0), Vector3(16.0, 0.5, 10.0)),
		StageBox.new("link", Vector3(12.0, -0.25, 0.0), Vector3(8.0, 0.5, 2.0)),
		StageBox.new("room2", Vector3(24.0, -0.25, 0.0), Vector3(16.0, 0.5, 16.0)),
	]
	var margin: float = 0.42

	## Cruce directo por la costura X = 8.0 y X = 16.0
	for test_x in [7.5, 7.8, 8.0, 8.2, 12.0, 15.8, 16.0, 16.2, 24.0]:
		var pt := Vector3(test_x, 0.0, 0.0)
		assert_true(StageGeometryMath.is_inside_union(boxes, pt, margin), "Debe permitir cruzar por X=%.2f" % test_x)
		var clamped := StageGeometryMath.clamp_to_union(boxes, pt, margin)
		assert_almost_eq(clamped.x, test_x, 0.001, "No debe frenar al jugador en X=%.2f" % test_x)

	## Rozar pared lateral del pasillo justo sobre la costura X=8.0 no debe empujar hacia atrás en X
	var edge_pt := Vector3(8.0, 0.0, 0.7)
	var edge_clamped := StageGeometryMath.clamp_to_union(boxes, edge_pt, margin)
	assert_almost_eq(edge_clamped.x, 8.0, 0.001, "No debe empujar hacia atrás en X=8.0")
	assert_almost_eq(edge_clamped.z, 0.58, 0.001, "Debe clamped en Z=0.58 dentro del pasillo")


