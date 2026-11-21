class_name TestAttack3VerticalChopAlignment
extends GutTestLite
## Pruebas unitarias para la alineación sagital y corrección angular del 3er golpe (Finisher vertical)

var _visual_pivot: Node3D
var _parent_body: Node3D
var _adapter: GodotCharacterVisualAdapter
var _config: CharacterVisualConfig


func before_each() -> void:
	_visual_pivot = Node3D.new()
	_parent_body = Node3D.new()
	_config = CharacterVisualConfig.new()
	_config.slash_trail_enabled = true
	_config.show_debug_hitbox = false
	_adapter = GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)


func after_each() -> void:
	if _visual_pivot != null:
		_visual_pivot.free()
		_visual_pivot = null
	if _parent_body != null:
		_parent_body.free()
		_parent_body = null


func test_attack_3_vertical_chop_roll_compensation() -> void:
	## RF-02: _sword_pivot debe compensar en Z (+45° / ~0.75 rad) para contrarrestar el roll del socket
	var sword := _adapter.get_sword_pivot()
	assert_not_null(sword, "El pivote de espada debe existir")

	var dur3: float = 38.0 / 60.0

	# 1. Al inicio / anticipación (t = 0.0)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, 0.0)
	assert_true(
		sword.rotation.z >= 0.35,
		"En anticipación, la espada ya debe tener compensación positiva en Z (obtenido: %f)" % sword.rotation.z
	)

	# 2. Al momento del impacto / tajo activo (t = dur3 * 0.45)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, dur3 * 0.45)
	assert_true(
		sword.rotation.z >= 0.60,
		"Al impactar el tajo vertical, Z debe alcanzar compensación completa para quedar recta (obtenido: %f)" % sword.rotation.z
	)
	assert_true(
		absf(sword.rotation.y) <= 0.10,
		"La espada no debe tener desvío lateral en Y (obtenido: %f)" % sword.rotation.y
	)


func test_attack_3_athletic_one_handed_left_arm_stance() -> void:
	## RF-03: El brazo izquierdo debe mantener guardia/equilibrio desacoplado (no espejo falso a 2 manos)
	var arm_r := _adapter.get_right_arm_node()
	var arm_l := _adapter.get_left_arm_node()
	assert_not_null(arm_r, "Brazo derecho presente")
	assert_not_null(arm_l, "Brazo izquierdo presente")

	var dur3: float = 38.0 / 60.0

	# Al momento del impacto frontal (t = dur3 * 0.45)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, dur3 * 0.45)

	# Brazo derecho debe estar hacia abajo/adelante (X > 0.0)
	assert_true(arm_r.rotation.x > 0.0, "Brazo derecho descendió al frente")

	# Brazo izquierdo NO debe ser espejo positivo en X, sino pose de equilibrio hacia atrás/lado (X < 0.0)
	assert_true(
		arm_l.rotation.x < -0.30,
		"Brazo izquierdo debe retrasarse para equilibrar la estocada a una mano (X < -0.30, obtenido: %f)" % arm_l.rotation.x
	)
	assert_true(
		arm_l.rotation.y > 0.20,
		"Brazo izquierdo debe abrirse hacia el costado (Y > 0.20, obtenido: %f)" % arm_l.rotation.y
	)


func test_attack_3_character_root_pitch_moderated() -> void:
	## RF-03: La inclinación de _character_root.rotation.x no debe ser excesiva para no levantar los pies
	var root := _adapter.get_character_root()
	assert_not_null(root, "Raíz del personaje presente")

	var dur3: float = 38.0 / 60.0
	for step in range(20):
		var t: float = float(step) * (dur3 / 20.0)
		_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, t)
		assert_true(
			root.rotation.x >= -0.20 and root.rotation.x <= 0.12,
			"La rotación en X del torso debe ser moderada [-0.20, 0.12], en t=%f fue %f" % [t, root.rotation.x]
		)


func test_attack_3_sagittal_slash_arc_alignment() -> void:
	## RF-04: La estela del 3er golpe debe ser sagital vertical descendente (Z = -90°, X = 0°)
	var arc_mesh := _adapter.get_slash_arc_mesh()
	assert_not_null(arc_mesh, "Malla de estela presente")

	var dur3: float = 38.0 / 60.0
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, dur3 * 0.35)

	assert_true(arc_mesh.visible, "Estela visible durante el tajo")
	assert_almost_eq(arc_mesh.rotation.x, 0.0, 0.001, "Rotación X de la estela debe ser 0")
	assert_almost_eq(arc_mesh.rotation.y, 0.0, 0.001, "Rotación Y de la estela debe ser 0")
	assert_almost_eq(arc_mesh.rotation.z, deg_to_rad(-90.0), 0.01, "Rotación Z de la estela debe ser -90 grados (plano sagital vertical descendente)")
	assert_almost_eq(arc_mesh.position.x, 0.0, 0.001, "Estela centrada en el eje medio sagital X = 0")


func test_attack_3_sword_blade_no_backward_inversion() -> void:
	## RF-02: La espada nunca debe invertirse hacia atrás en la mano (Z >= 0.0 siempre)
	var wep := _adapter.get_sword_model_instance()
	var char_root := _adapter.get_character_root()
	assert_not_null(wep, "Instancia del arma presente")

	var dur3: float = 38.0 / 60.0
	for step in range(20):
		var t: float = float(step) * (dur3 / 20.0)
		_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, t)

		var xform := Transform3D.IDENTITY
		var curr: Node = wep
		while curr != null and curr != char_root:
			if curr is Node3D:
				xform = (curr as Node3D).transform * xform
			curr = curr.get_parent()

		var tip_local := Vector3(300.0, 0.0, 0.0) * 0.0022
		var base_local := Vector3(0.0, 0.0, 0.0)

		var tip_in_root: Vector3 = xform * tip_local
		var base_in_root: Vector3 = xform * base_local
		var dir_in_root: Vector3 = (tip_in_root - base_in_root).normalized()

		assert_true(
			dir_in_root.z >= -0.05,
			"La hoja nunca debe apuntar hacia atrás en t=%.3f (obtenido Z=%.2f)" % [t, dir_in_root.z]
		)

	# En t = 0.0 (anticipación overhead), la espada debe apuntar hacia el cielo (Y > 0.85)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, 0.0)
	var xform_start := Transform3D.IDENTITY
	var curr_start: Node = wep
	while curr_start != null and curr_start != char_root:
		if curr_start is Node3D:
			xform_start = (curr_start as Node3D).transform * xform_start
		curr_start = curr_start.get_parent()

	var tip_start: Vector3 = xform_start * (Vector3(300.0, 0.0, 0.0) * 0.0022)
	var base_start: Vector3 = xform_start * Vector3.ZERO
	var dir_start: Vector3 = (tip_start - base_start).normalized()
	assert_true(
		dir_start.y > 0.85,
		"En anticipación la hoja debe apuntar hacia el cielo (Y > 0.85, obtenido Y=%.2f)" % dir_start.y
	)

