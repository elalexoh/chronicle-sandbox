extends GutTestLite
## Suite de pruebas unitarias para CombatMotionCurves y GodotCharacterVisualAdapter (Estelas y Spin Attack)
## (RN-01 a RN-04 de 43-sword-slash-trail-and-spin-vfx).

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


func test_whip_curve_anticipation_snap_and_damping() -> void:
	## 1. Inicio en 0.0 debe ser 0.0
	var w0: float = CombatMotionCurves.calculate_whip_curve(0.0)
	assert_almost_eq(w0, 0.0, 0.001, "En t=0.0 el latigazo debe iniciar en 0")

	## 2. Fase de anticipación (0.0 < t <= 0.20): tensión hacia atrás (valor negativo)
	var w_anticipation: float = CombatMotionCurves.calculate_whip_curve(0.10)
	assert_true(
		w_anticipation < 0.0,
		"En t=0.10 debe haber anticipación negativa (retroceso de espada), obtenido: %f" % w_anticipation
	)

	## 3. Fase de snap explosivo (0.20 < t <= 0.55): cruza velozmente y rebasa 1.0 (overshoot)
	var w_snap: float = CombatMotionCurves.calculate_whip_curve(0.55)
	assert_true(
		w_snap >= 1.0,
		"Al terminar el snap en t=0.55 debe rebasar el objetivo (overshoot >= 1.0), obtenido: %f" % w_snap
	)

	## 4. Fase final de asentamiento (t=1.0): converge a 1.0
	var w_final: float = CombatMotionCurves.calculate_whip_curve(1.0)
	assert_almost_eq(w_final, 1.0, 0.005, "En t=1.0 la pose debe estabilizarse en 1.0")


func test_slash_alpha_curve_timing() -> void:
	## 1. Antes del tajo activo (t <= 0.15) la estela debe ser invisible
	var a_early: float = CombatMotionCurves.calculate_slash_alpha(0.05)
	assert_almost_eq(a_early, 0.0, 0.001, "En fase de preparación t=0.05 el alfa debe ser 0.0")

	## 2. Al llegar a la fase activa (t=0.25) alcanza máxima luminosidad
	var a_peak: float = CombatMotionCurves.calculate_slash_alpha(0.25)
	assert_almost_eq(a_peak, 1.0, 0.001, "En t=0.25 la estela debe tener alfa máximo 1.0")

	## 3. En mitad del corte (t=0.50) permanece visible y brillante
	var a_mid: float = CombatMotionCurves.calculate_slash_alpha(0.50)
	assert_true(a_mid >= 0.70, "En t=0.50 la estela debe ser claramente visible (> 0.70)")

	## 4. Al concluir la animación (t=1.0) se disipa por completo a 0.0
	var a_end: float = CombatMotionCurves.calculate_slash_alpha(1.0)
	assert_almost_eq(a_end, 0.0, 0.001, "En t=1.0 la estela debe haberse disipado por completo")


func test_adapter_instantiates_slash_arc_and_spin_disc_meshes() -> void:
	var arc_mesh: MeshInstance3D = _adapter.get_slash_arc_mesh()
	assert_not_null(arc_mesh, "El adaptador debe crear e instanciar SlashArcMesh")
	assert_true(arc_mesh.mesh is ArrayMesh, "SlashArcMesh debe ser una malla generada ArrayMesh")

	var spin_mesh: MeshInstance3D = _adapter.get_spin_disc_mesh()
	assert_not_null(spin_mesh, "El adaptador debe crear e instanciar SpinAttackDiscMesh")
	assert_true(spin_mesh.mesh is ArrayMesh, "SpinAttackDiscMesh debe ser una malla generada ArrayMesh")

	## Inicialmente en reposo ambas deben estar ocultas
	assert_false(arc_mesh.visible, "SlashArcMesh debe iniciar invisible")
	assert_false(spin_mesh.visible, "SpinAttackDiscMesh debe iniciar invisible")


func test_attack_states_activate_and_orient_slash_arc() -> void:
	var arc_mesh: MeshInstance3D = _adapter.get_slash_arc_mesh()
	assert_not_null(arc_mesh, "SlashArcMesh no debe ser null")

	## 1. ATTACK_1 a mitad de recorrido activo activa el arco horizontal
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.15)
	assert_true(arc_mesh.visible, "En ATTACK_1 en frame activo la estela de arco debe ser visible")

	## 2. ATTACK_2 activa el arco invertido
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_2, 0.15)
	assert_true(arc_mesh.visible, "En ATTACK_2 la estela de arco debe ser visible")

	## 3. ATTACK_3 activa el arco orientado verticalmente descendente
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, 0.15)
	assert_true(arc_mesh.visible, "En ATTACK_3 la estela de arco debe ser visible")
	assert_almost_eq(
		arc_mesh.rotation.z,
		deg_to_rad(-90.0),
		0.01,
		"En ATTACK_3 el arco debe estar orientado verticalmente a -90 grados (descendente top-to-bottom)"
	)

	## 4. Retorno a IDLE oculta inmediatamente el arco
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.0)
	assert_false(arc_mesh.visible, "Al volver a IDLE la estela de arco debe ocultarse")


func test_spin_attack_activates_360_disc_mesh() -> void:
	var arc_mesh: MeshInstance3D = _adapter.get_slash_arc_mesh()
	var spin_mesh: MeshInstance3D = _adapter.get_spin_disc_mesh()

	_adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGE_ATTACK, 0.10)
	assert_true(spin_mesh.visible, "En CHARGE_ATTACK el disco torbellino 360° debe ser visible")
	assert_false(arc_mesh.visible, "En CHARGE_ATTACK el arco individual normal no debe verse")

	## Retorno a IDLE oculta el disco
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.0)
	assert_false(spin_mesh.visible, "Al terminar el ataque cargado el disco debe ocultarse")
