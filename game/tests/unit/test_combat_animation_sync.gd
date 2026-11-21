extends GutTestLite
## Suite de pruebas unitarias para Sincronización de Animaciones de Combate,
## Giro 360° Fluido y Alineación de Suelo Showroom (Spec 45).

class MockVisualPort:
	extends CharacterVisualPort

	var apply_call_count: int = 0
	var last_state: String = ""
	var last_time: float = 0.0

	func apply_animation_state(state_name: String, stepped_time: float) -> void:
		apply_call_count += 1
		last_state = state_name
		last_time = stepped_time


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


func test_combat_state_continuous_60hz_vs_locomotion_stepped_15fps() -> void:
	var port := MockVisualPort.new()
	var core := CharacterVisualCore.new(null, port)

	## 1. En locomoción (RUN), actualización a 60 Hz (delta = 0.0166s) debe cuantizarse a 15 FPS
	## Primera llamada inicializa
	core.update_visuals(true, 4.0, false, 0.0, 0.0, 0.0)
	assert_eq(port.last_state, CharacterVisualConfig.STATE_RUN)
	var initial_calls := port.apply_call_count

	# Segundo tick a 1/60s (0.0166s < step_duration 0.0666s): NO debe emitir nuevo apply
	core.update_visuals(true, 4.0, false, 0.0, 0.0, 0.0166)
	assert_eq(port.apply_call_count, initial_calls, "En RUN no debe emitir cada tick de 60 Hz")

	## 2. En combate (ATTACK_1 o CHARGE_ATTACK), cada tick de 60 Hz debe emitir pose continua
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.0, CharacterVisualConfig.STATE_CHARGE_ATTACK)
	assert_eq(port.last_state, CharacterVisualConfig.STATE_CHARGE_ATTACK)
	var combat_init_calls := port.apply_call_count

	# Avanzar 1 tick a 60 Hz (0.0166s): DEBE emitir inmediatamente
	core.update_visuals(true, 0.0, false, 0.0, 0.0, 0.0166, CharacterVisualConfig.STATE_CHARGE_ATTACK)
	assert_eq(port.apply_call_count, combat_init_calls + 1, "En CHARGE_ATTACK debe emitir cada tick de 60 Hz")
	assert_almost_eq(port.last_time, 0.0166, 0.001, "El tiempo debe ser continuo sin saltos de 15 FPS")


func test_procedural_arm_and_sword_sweep_attack_1() -> void:
	var arm_r := _adapter.get_right_arm_node()
	var sword := _adapter.get_sword_pivot()
	var arc_mesh := _adapter.get_slash_arc_mesh()

	assert_not_null(arm_r, "El brazo derecho debe estar disponible para cinemática procedural")
	assert_not_null(sword, "El pivote de espada debe estar disponible")
	assert_not_null(arc_mesh, "La malla de estela debe estar instanciada")

	# Pose inicial de ataque 1 (anticipación / preparación)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.0)
	var arm_y_start: float = arm_r.rotation.y
	var sword_y_start: float = sword.rotation.y

	# Pose a mitad del barrido activo (~0.15s)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.15)
	var arm_y_active: float = arm_r.rotation.y
	var sword_y_active: float = sword.rotation.y

	assert_true(
		sword_y_active > sword_y_start,
		"La espada debe barrer ampliamente de derecha a izquierda (Y pasó de %f a %f)" % [sword_y_start, sword_y_active]
	)
	assert_true(
		arm_y_active > arm_y_start,
		"El brazo derecho debe rotar en sincronía con el barrido de espada (Y pasó de %f a %f)" % [arm_y_start, arm_y_active]
	)
	assert_true(arc_mesh.visible, "La estela blanca de corte debe estar visible durante el barrido activo")


func test_procedural_overhead_chop_attack_3() -> void:
	var arm_r := _adapter.get_right_arm_node()
	var sword := _adapter.get_sword_pivot()

	assert_not_null(arm_r, "El brazo derecho debe estar disponible")
	assert_not_null(sword, "La espada debe estar disponible")

	# Anticipación con espada levantada sobre la cabeza (X negativo alto)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, 0.0)
	var arm_x_prep: float = arm_r.rotation.x
	var sword_x_prep: float = sword.rotation.x

	assert_true(
		arm_x_prep < -1.0,
		"En la preparación del golpe vertical, el brazo debe elevarse sobre la cabeza (X < -1.0), obtenido: %f" % arm_x_prep
	)

	# Remate descendente (X positivo hacia abajo)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_3, 0.25)
	var arm_x_chop: float = arm_r.rotation.x
	var sword_x_chop: float = sword.rotation.x

	assert_true(
		arm_x_chop > 0.0,
		"Al impactar el golpe vertical, el brazo debe descender hacia adelante/abajo (X > 0.0), obtenido: %f" % arm_x_chop
	)
	assert_true(
		sword_x_chop > sword_x_prep,
		"La espada debe rotar hacia abajo desde la pose levantada"
	)


func test_spin_attack_fluid_geometry_and_extended_blade() -> void:
	var arm_r := _adapter.get_right_arm_node()
	var sword := _adapter.get_sword_pivot()
	var disc_mesh := _adapter.get_spin_disc_mesh()

	assert_not_null(disc_mesh, "El disco de ataque giratorio debe existir")

	# Pose activa de Spin Attack (0.10s)
	_adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGE_ATTACK, 0.10)

	assert_true(disc_mesh.visible, "El disco de corte 360° debe ser visible en el giro activo")
	assert_true(
		arm_r.rotation.z < -0.8,
		"El brazo derecho debe extenderse horizontalmente hacia afuera estilo Link (Z < -0.8), obtenido: %f" % arm_r.rotation.z
	)
	assert_true(
		sword.rotation.z < -1.0,
		"La hoja de la espada debe estar horizontalmente extendida hacia afuera (Z < -1.0), obtenido: %f" % sword.rotation.z
	)

	# Geometría multicapa nítida del disco
	var array_mesh := disc_mesh.mesh as ArrayMesh
	assert_not_null(array_mesh, "La malla del disco debe ser un ArrayMesh válido")
	var surface_arrays := array_mesh.surface_get_arrays(0)
	var verts := surface_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var colors := surface_arrays[Mesh.ARRAY_COLOR] as PackedColorArray
	var indices := surface_arrays[Mesh.ARRAY_INDEX] as PackedInt32Array

	# 36 segmentos x 4 anillos de vértices = 148 vértices; 36 segmentos x 3 quads x 6 = 648 índices de triángulos
	assert_eq(verts.size(), 148, "El disco debe tener 148 vértices para un círculo perfectamente suave sin polígonos toscos")
	assert_eq(indices.size(), 648, "El disco debe tener 648 índices triangulares conectando los 3 anillos")

	# El centro (anillo 0) debe ser transparente y el filo cortante (anillo 2) debe ser altamente opaco/brillante
	assert_almost_eq(colors[0].a, 0.0, 0.01, "El anillo interno junto al cuerpo debe tener alfa 0 para no cortar bruscamente")
	assert_true(colors[2].a >= 0.70, "El filo cortante exterior debe tener alta luminosidad (alfa >= 0.70), obtenido: %f" % colors[2].a)


func test_showroom_floor_collision_alignment_exact_zero() -> void:
	var packed: PackedScene = load("res://src/scenes/showroom/animation_showroom_level.tscn") as PackedScene
	var showroom: AnimationShowroomLevel = packed.instantiate() as AnimationShowroomLevel
	showroom._ready()
	var cyclops := showroom.find_child("CyclopsBlocks", true, false) as Node3D
	assert_not_null(cyclops, "CyclopsBlocks debe existir en la escena del Showroom")

	var block_0 := cyclops.find_child("Block_0", true, false) as Node3D
	assert_not_null(block_0, "Block_0 debe existir bajo CyclopsBlocks")
	assert_almost_eq(block_0.position.y, 0.0, 0.001, "La posición Y del bloque Cyclops debe alinearse en Y = 0.0")

	showroom.free()
