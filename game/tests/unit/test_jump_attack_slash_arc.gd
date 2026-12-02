extends GutTestLite
## Suite de pruebas unitarias para Realineación Sagital del After Image en Ataque Aéreo (Spec 51).

var _visual_pivot: Node3D
var _parent_body: Node3D
var _adapter: GodotCharacterVisualAdapter
var _config: CharacterVisualConfig


func before_each() -> void:
	_visual_pivot = Node3D.new()
	_parent_body = Node3D.new()
	_config = CharacterVisualConfig.new()
	_config.slash_trail_enabled = true
	_adapter = GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)


func after_each() -> void:
	if _visual_pivot != null:
		_visual_pivot.free()
	if _parent_body != null:
		_parent_body.free()


func test_jump_attack_slash_arc_invisible_during_hangtime() -> void:
	## RF-03: Cuando hay hangtime opcional (5 frames ~0.083s), el after-image está oculto durante la anticipación
	if _config.combat_config == null:
		_config.combat_config = MeleeCombatConfig.new()
	_config.combat_config.jump_attack_hangtime_frames = 5
	var arc_mesh := _adapter.get_slash_arc_mesh()
	assert_not_null(arc_mesh, "SlashArcMesh presente")

	# Frame 0 (t = 0.0s)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_JUMP_ATTACK, 0.0)
	assert_false(arc_mesh.visible, "Estela invisible en el primer frame de salto")

	# Frame 3 (t = 0.05s, dentro de hangtime tj < 0.18)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_JUMP_ATTACK, 0.05)
	assert_false(arc_mesh.visible, "Estela invisible durante la anticipación con espada alzada")


func test_jump_attack_slash_arc_active_sagittal_during_plunge() -> void:
	## RF-01 / RF-02: Durante la picada, el arco está alineado verticalmente en el plano sagital de la espada
	var arc_mesh := _adapter.get_slash_arc_mesh()
	assert_not_null(arc_mesh, "SlashArcMesh presente")

	# Fase activa de picada (t = 0.25s)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_JUMP_ATTACK, 0.25)
	assert_true(arc_mesh.visible, "Estela visible durante el descenso cortante hacia el suelo")

	# Orientación sagital vertical top-to-bottom: Z = -90 deg, X = 0 deg (plano de corte de la espada)
	assert_almost_eq(arc_mesh.rotation.z, deg_to_rad(-90.0), 0.01, "Rotación Z debe ser -90 grados (plano sagital vertical descendente)")
	assert_almost_eq(arc_mesh.rotation.x, 0.0, 0.01, "Rotación X debe ser 0.0 (no transversal ni atravesada en el pecho)")

	# Posición proyectada frente a la hoja de la espada
	assert_true(arc_mesh.position.z >= 0.40, "El arco debe proyectarse frente al cuerpo (Z >= 0.40m)")
	assert_true(arc_mesh.position.y >= 0.50, "El arco debe cubrir la altura de la espada (Y >= 0.50m)")
