extends GutTestLite
## Suite de pruebas unitarias para Spec 139:
## PushableBoxCore (4 ejes, pull, snap a switch, reset) y PushBoxInteractionCore (umbral 0.18s, agarre [X], acople 1:1).

var _tick_60hz: float = 1.0 / 60.0


func test_box_does_not_move_without_grab_button_by_default() -> void:
	var box := PushableBoxCore.new("box_1", "Caja", Vector3(0.0, 0.0, 0.0), 0.45, 128)
	var boxes: Array[PushableBoxCore] = [box]
	var interaction := PushBoxInteractionCore.new()

	var player_pos := Vector3(0.0, 0.0, 0.84) # Cara Sur (+Z), empujando hacia Norte (-Z)
	var move_north := Vector2(0.0, -1.0)

	# Sin mantener el botón de interacción, la caja NO debe moverse aunque camine contra ella
	for _i in range(20):
		var res: Dictionary = interaction.step(player_pos, move_north, false, true, false, boxes, _tick_60hz)
		assert_eq(str(res.get("state", "")), PushBoxInteractionCore.STATE_IDLE, "Sin botón debe permanecer en IDLE")
	assert_eq(box.get_position(), Vector3.ZERO, "La caja no se mueve sin pulsar el botón de interacción")

	# Con allow_contact_push = true explícito, respeta el umbral de 0.18s
	interaction.allow_contact_push = true
	interaction.push_engage_delay_sec = 0.18
	for _i in range(9):
		var res_early: Dictionary = interaction.step(player_pos, move_north, false, true, false, boxes, _tick_60hz)
		assert_eq(str(res_early.get("state", "")), PushBoxInteractionCore.STATE_ENGAGING, "Debe estar en ENGAGING antes del umbral")
	var moved_after_delay: bool = false
	for _j in range(4):
		var res_push: Dictionary = interaction.step(player_pos, move_north, false, true, false, boxes, _tick_60hz)
		if str(res_push.get("state", "")) == PushBoxInteractionCore.STATE_PUSHING:
			moved_after_delay = true
			player_pos = res_push.get("aligned_player_pos", player_pos) as Vector3
	assert_true(moved_after_delay, "Con allow_contact_push=true debe pasar a PUSHING tras 0.18s")
	assert_true(box.get_position().z < -0.01, "La caja debe desplazarse hacia el Norte (-Z)")


func test_grab_with_x_allows_immediate_pull_and_1_to_1_coupling() -> void:
	var box := PushableBoxCore.new("box_pull", "Caja", Vector3(0.0, 0.0, -2.0), 0.45, 128)
	var boxes: Array[PushableBoxCore] = [box]
	var interaction := PushBoxInteractionCore.new()

	var player_pos := Vector3(0.0, 0.0, -1.16) # Cara Sur (+Z) de la caja
	var pull_south := Vector2(0.0, 1.0)

	# Con [X] sostenido, el agarre y pull es inmediato sin esperar 0.18s
	for _i in range(15):
		var res: Dictionary = interaction.step(player_pos, pull_south, true, true, false, boxes, _tick_60hz)
		assert_eq(str(res.get("state", "")), PushBoxInteractionCore.STATE_PULLING, "Debe entrar en PULLING inmediatamente con [X]")
		player_pos = res.get("aligned_player_pos", player_pos) as Vector3

	assert_true(box.get_position().z > -1.9, "La caja fue jalada hacia el Sur (+Z)")
	var dist_z: float = player_pos.z - box.get_position().z
	assert_almost_eq(dist_z, 0.45 + 0.35 + 0.04, 0.02, "Jugador y caja mantienen distancia 1:1 constante al jalar")


func test_pull_stops_when_player_has_wall_behind() -> void:
	var arena := ArenaLayoutConfig.new()
	var bounds: Rect2 = arena.get_bounds_rect()
	var south_wall_z: float = bounds.position.y + bounds.size.y

	# Caja cerca del muro sur; jugador entre la caja y el muro sur
	var box := PushableBoxCore.new("box_wall", "Caja", Vector3(0.0, 0.0, south_wall_z - 1.30), 0.45, 128)
	var boxes: Array[PushableBoxCore] = [box]
	var interaction := PushBoxInteractionCore.new()
	var player_pos := Vector3(0.0, 0.0, south_wall_z - 0.40)

	var any_blocked: bool = false
	for _i in range(10):
		var res: Dictionary = interaction.step(player_pos, Vector2(0.0, 1.0), true, true, false, boxes, _tick_60hz, arena)
		if bool(res.get("blocked", false)):
			any_blocked = true
		player_pos = res.get("aligned_player_pos", player_pos) as Vector3

	assert_true(any_blocked, "El jale debe bloquearse si hay un muro detrás del jugador")
	assert_true(player_pos.z <= south_wall_z - 0.34, "El jugador no debe atravesar el muro trasero")


func test_switch_magnetic_snap_and_reset_to_spawn() -> void:
	var switch_pos := Vector3(2.0, 0.0, -1.0)
	var box := PushableBoxCore.new("box_sw", "Caja", Vector3(1.75, 0.0, -1.0), 0.45, 128)
	var switches: Array[Vector3] = [switch_pos]

	var snapped: bool = false
	for _i in range(20):
		var snap_res: Dictionary = box.step_switch_snap(switches, 0.65, _tick_60hz, 4.0)
		if bool(snap_res.get("snapped_now", false)):
			snapped = true
			break

	assert_true(snapped, "La caja debe completar el snap magnético hacia el centro del switch")
	assert_almost_eq(box.get_position().x, switch_pos.x, 0.02, "Caja centrada en X sobre switch")
	assert_almost_eq(box.get_position().z, switch_pos.z, 0.02, "Caja centrada en Z sobre switch")

	# Validar reset_to_spawn
	box.reset_to_spawn()
	assert_eq(box.get_position(), Vector3(1.75, 0.0, -1.0), "reset_to_spawn() devuelve la caja a su origen")
	assert_false(box.is_snapped_to_switch(), "reset_to_spawn() limpia el estado de snap")


func test_interaction_cancels_when_airborne_or_busy() -> void:
	var box := PushableBoxCore.new("box_air", "Caja", Vector3(0.0, 0.0, 0.0), 0.45, 128)
	var boxes: Array[PushableBoxCore] = [box]
	var interaction := PushBoxInteractionCore.new()

	var res_air: Dictionary = interaction.step(Vector3(0.0, 0.0, 0.84), Vector2(0.0, -1.0), true, false, false, boxes, _tick_60hz)
	assert_eq(str(res_air.get("state", "")), PushBoxInteractionCore.STATE_IDLE, "No puede agarrar/empujar en el aire")

	var res_busy: Dictionary = interaction.step(Vector3(0.0, 0.0, 0.84), Vector2(0.0, -1.0), true, true, true, boxes, _tick_60hz)
	assert_eq(str(res_busy.get("state", "")), PushBoxInteractionCore.STATE_IDLE, "No puede agarrar/empujar mientras ataca o canaliza")


func test_grab_ignores_stick_drift_and_perpendicular_input() -> void:
	var box := PushableBoxCore.new("box_drift", "Caja", Vector3(0.0, 0.0, 0.0), 0.45, 128)
	var boxes: Array[PushableBoxCore] = [box]
	var interaction := PushBoxInteractionCore.new()
	var player_pos := Vector3(0.0, 0.0, 0.84) # Cara Sur (+Z)

	# Micro-drift del stick (< 0.35) no debe mover la caja
	var res_drift: Dictionary = interaction.step(player_pos, Vector2(0.0, 0.20), true, true, false, boxes, _tick_60hz)
	assert_eq(str(res_drift.get("state", "")), PushBoxInteractionCore.STATE_ENGAGING, "Con drift pequeño debe quedarse en ENGAGING")
	assert_eq(box.get_position(), Vector3.ZERO, "La caja no debe moverse con drift del stick")

	# Input perpendicular al eje de la caja (hacia +X) tampoco debe mover la caja
	var res_perp: Dictionary = interaction.step(player_pos, Vector2(1.0, 0.15), true, true, false, boxes, _tick_60hz)
	assert_eq(str(res_perp.get("state", "")), PushBoxInteractionCore.STATE_ENGAGING, "Input perpendicular no debe empujar ni jalar")
	assert_eq(box.get_position(), Vector3.ZERO, "La caja sigue inmóvil ante input lateral")


func test_box_falls_with_gravity_from_2m_platform_and_releases_grab() -> void:
	var box := PushableBoxCore.new("box_high", "Caja Alta", Vector3(0.0, 2.0, 0.0), 0.55, 128)
	var boxes: Array[PushableBoxCore] = [box]
	var interaction := PushBoxInteractionCore.new()
	var player_pos := Vector3(0.0, 2.0, 0.94)

	# Empujar la caja en la plataforma de 2.0m mantiene y == 2.0 mientras haya soporte
	var res_push: Dictionary = interaction.step(player_pos, Vector2(0.0, -1.0), true, true, false, boxes, _tick_60hz)
	assert_eq(str(res_push.get("state", "")), PushBoxInteractionCore.STATE_PUSHING)
	var grav_supported: Dictionary = box.step_gravity(_tick_60hz, 2.0)
	assert_false(bool(grav_supported.get("falling", true)), "No debe caer mientras tenga soporte en y = 2.0")
	assert_almost_eq(box.get_position().y, 2.0, 0.001, "Permanece a 2.0m sobre la plataforma")

	# Al salir del borde (support_ground_y pasa a 0.0), cae por gravedad y suelta el agarre
	var landed: bool = false
	for _i in range(60):
		var g_res: Dictionary = box.step_gravity(_tick_60hz, 0.0)
		if box.is_falling():
			var step_while_falling: Dictionary = interaction.step(player_pos, Vector2(0.0, -1.0), true, true, false, boxes, _tick_60hz)
			assert_eq(str(step_while_falling.get("state", "")), PushBoxInteractionCore.STATE_IDLE, "Debe liberar al jugador mientras la caja cae")
		if bool(g_res.get("landed_now", false)):
			landed = true
			break

	assert_true(landed, "La caja debe aterrizar en y = 0.0 tras caer desde 2.0m")
	assert_almost_eq(box.get_position().y, 0.0, 0.001, "La caja queda exactamente en y = 0.0")
	assert_false(box.is_falling(), "Al aterrizar deja de estar cayendo")

	# Reset devuelve la caja a su plataforma elevada (y = 2.0)
	box.reset_to_spawn()
	assert_almost_eq(box.get_position().y, 2.0, 0.001, "reset_to_spawn() restaura la altura inicial de 2.0m")


func test_world_blocker_callback_stops_box_against_3d_walls() -> void:
	var box := PushableBoxCore.new("box_blk", "Caja", Vector3(0.0, 0.0, 0.0), 0.45, 128)
	var boxes: Array[PushableBoxCore] = [box]
	var interaction := PushBoxInteractionCore.new()
	var player_pos := Vector3(0.0, 0.0, 0.84)
	var wall_blocker := func(pos: Vector3) -> bool:
		return pos.z <= -0.25

	var any_blocked: bool = false
	for _i in range(20):
		var res: Dictionary = interaction.step(player_pos, Vector2(0.0, -1.0), true, true, false, boxes, _tick_60hz, null, wall_blocker)
		if bool(res.get("blocked", false)):
			any_blocked = true
		player_pos = res.get("aligned_player_pos", player_pos) as Vector3

	assert_true(any_blocked, "El callback de colisión 3D debe bloquear la caja contra muros interiores")
	assert_true(box.get_position().z > -0.26, "La caja no debe atravesar el muro en z = -0.25")


func test_pull_blocked_when_player_has_wall_behind_keeps_grab() -> void:
	var box := PushableBoxCore.new("box_pull_wall", "Caja", Vector3(0.0, 0.0, 0.0), 0.45, 128)
	var boxes: Array[PushableBoxCore] = [box]
	var interaction := PushBoxInteractionCore.new()
	var player_pos := Vector3(0.0, 0.0, 0.84)
	var box_blocker := func(_pos: Vector3) -> bool:
		return false
	var player_back_wall := func(cand_player_pos: Vector3) -> bool:
		return cand_player_pos.z >= 1.05

	var any_blocked: bool = false
	var last_res: Dictionary = {}
	for _i in range(25):
		last_res = interaction.step(
			player_pos, Vector2(0.0, 1.0), true, true, false, boxes, _tick_60hz, null, box_blocker, player_back_wall
		)
		if bool(last_res.get("blocked", false)):
			any_blocked = true
		player_pos = last_res.get("aligned_player_pos", player_pos) as Vector3

	assert_true(any_blocked, "Debe bloquearse al jalar si hay una pared detrás de Durazno")
	assert_true(player_pos.z < 1.05, "Durazno no debe atravesar la pared trasera en z = 1.05")
	assert_true(bool(last_res.get("is_grabbing", false)), "Debe mantener el agarre activo mientras sostiene el botón")
	assert_eq(str(last_res.get("state", "")), PushBoxInteractionCore.STATE_PULLING, "Mantiene estado PULLING con feedback de bump")


func test_toggle_grab_mode_engages_moves_and_releases_on_second_press() -> void:
	var box := PushableBoxCore.new("box_tgl", "Caja Toggle", Vector3(0.0, 0.0, 0.0), 0.45, 128)
	var boxes: Array[PushableBoxCore] = [box]
	var interaction := PushBoxInteractionCore.new()
	assert_true(interaction.toggle_grab_mode, "toggle_grab_mode debe iniciar activado para la prueba ergonómica")

	var player_pos := Vector3(0.0, 0.0, 0.84)

	# 1. Pulsar E una vez para engancharse
	var res_engage: Dictionary = interaction.step(player_pos, Vector2.ZERO, true, true, false, boxes, _tick_60hz)
	assert_true(bool(res_engage.get("is_grabbing", false)), "Primer pulso de E debe enganchar al jugador")
	assert_eq(str(res_engage.get("state", "")), PushBoxInteractionCore.STATE_ENGAGING)
	player_pos = res_engage.get("aligned_player_pos", player_pos) as Vector3

	# 2. Soltar E y moverse para empujar/jalar sin mantener E
	for _i in range(10):
		var res_move: Dictionary = interaction.step(player_pos, Vector2(0.0, -1.0), false, true, false, boxes, _tick_60hz)
		assert_true(bool(res_move.get("is_grabbing", false)), "Al soltar E debe permanecer enganchado")
		assert_eq(str(res_move.get("state", "")), PushBoxInteractionCore.STATE_PUSHING, "Debe empujar sin mantener E")
		player_pos = res_move.get("aligned_player_pos", player_pos) as Vector3
	assert_true(box.get_position().z < -0.05, "La caja debe haberse movido en modo toggle")

	# 3. Pulsar E por segunda vez para salir de la interacción
	var res_release: Dictionary = interaction.step(player_pos, Vector2.ZERO, true, true, false, boxes, _tick_60hz)
	assert_false(bool(res_release.get("is_grabbing", true)), "Segundo pulso de E debe liberar al jugador")
	assert_eq(str(res_release.get("state", "")), PushBoxInteractionCore.STATE_IDLE, "Debe volver a IDLE al soltar")
