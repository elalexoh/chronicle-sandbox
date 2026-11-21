class_name TestComboAttackPoseAndTrailSync
extends GutTestLite
## Suite de pruebas unitarias para Spec 91:
## Calibración Frontal del Combo de 3 Golpes, Espada por Rig, After Image Sincronizado con la Punta
## y Previsualizador @tool en el Editor (Showroom).

var _visual_pivot: Node3D
var _parent_body: Node3D
var _adapter: GodotCharacterVisualAdapter
var _config: CharacterVisualConfig


func before_each() -> void:
	_visual_pivot = Node3D.new()
	_parent_body = Node3D.new()
	_config = CharacterVisualConfig.new()
	_config.model_resource_path = _config.durazno_model_resource_path
	_config.slash_trail_enabled = true
	_adapter = GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)


func after_each() -> void:
	if _visual_pivot != null:
		_visual_pivot.free()
		_visual_pivot = null
	if _parent_body != null:
		_parent_body.free()
		_parent_body = null


func test_escenario_1_golpes_centrados_hacia_el_frente_en_impacto() -> void:
	## Escenario 1 (RN-02): En el instante de Impacto (impact_t) de los 3 golpes con Durazno,
	## el yaw del torso está dentro de ±5° y la hoja apunta hacia el frente (+Z dentro de ±10°).
	var states: Array[String] = [
		CharacterVisualConfig.STATE_ATTACK_1,
		CharacterVisualConfig.STATE_ATTACK_2,
		CharacterVisualConfig.STATE_ATTACK_3
	]
	var char_root := _adapter.get_character_root()
	assert_not_null(char_root, "Raíz del personaje presente")

	for st in states:
		var prof := _adapter.get_attack_pose_profile(st)
		assert_not_null(prof, "El perfil de pose para %s debe existir" % st)

		_adapter.preview_attack_at_normalized_time(st, prof.impact_t, true)

		var torso_yaw_deg: float = absf(rad_to_deg(char_root.rotation.y))
		assert_true(
			torso_yaw_deg <= 5.0,
			"[%s] En impacto (t=%.2f) el yaw del torso debe estar centrado dentro de ±5° (obtenido: %.2f°)" % [st, prof.impact_t, torso_yaw_deg]
		)

		if _adapter._has_native_attack_anim(st):
			assert_almost_eq(
				_adapter.get_sword_pivot().rotation.length(),
				0.0,
				0.0001,
				"[%s] Con animación nativa + BoneAttachment3D, ClavatSwordPivot.rotation debe permanecer en cero" % st
			)
			continue

		var base_pos := _adapter.get_sword_blade_base_in_visual_pivot()
		var tip_pos := _adapter.get_sword_blade_tip_in_visual_pivot()
		var blade_dir_xz := Vector2(tip_pos.x - base_pos.x, tip_pos.z - base_pos.z).normalized()
		var forward_xz := Vector2(0.0, 1.0)
		var angle_deg: float = rad_to_deg(acos(clampf(blade_dir_xz.dot(forward_xz), -1.0, 1.0)))

		assert_true(
			angle_deg <= 10.0,
			"[%s] En impacto la hoja debe apuntar al frente +Z dentro de ±10° (obtenido: %.2f°, tip=%s, base=%s)" % [st, angle_deg, str(tip_pos), str(base_pos)]
		)


func test_escenario_2_direccion_de_corte_por_golpe() -> void:
	## Escenario 2 (RN-02):
	## - Golpe 1: horizontal de derecha a izquierda (rotation.y de brazo y espada barre de negativo a positivo
	##   y la punta de la espada recorre el arco de derecha (-X) a izquierda (+X)).
	## - Golpe 2: revés de izquierda a derecha (rotation.y de brazo y espada barre de positivo a negativo
	##   y la punta de la espada recorre el arco de izquierda (+X) a derecha (-X)).
	## - Golpe 3: vertical de arriba hacia abajo (Y en visual_pivot decrece de arriba hacia abajo).

	if _adapter._has_native_attack_anim(CharacterVisualConfig.STATE_ATTACK_1):
		var ap := _adapter.get_animation_player()
		_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_1, 0.12)
		assert_eq(ap.current_animation, "Durazno_Attack_1", "Golpe 1 en Durazno debe reproducir Durazno_Attack_1")
		_adapter.apply_animation_state(CharacterVisualConfig.STATE_ATTACK_2, 0.12)
		assert_eq(ap.current_animation, "Durazno_Attack_2", "Golpe 2 en Durazno debe reproducir Durazno_Attack_2")
		return

	# 1. Golpe 1 (Derecha -> Izquierda)
	var prof1 := _adapter.get_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_1)
	_adapter.preview_attack_at_normalized_time(CharacterVisualConfig.STATE_ATTACK_1, 0.10, false)
	var tip1_start := _adapter.get_sword_blade_tip_in_visual_pivot()
	var arm1_y_start: float = _adapter.get_right_arm_node().rotation.y
	var sword1_y_start: float = _adapter.get_sword_pivot().rotation.y
	_adapter.preview_attack_at_normalized_time(CharacterVisualConfig.STATE_ATTACK_1, prof1.trail_end_t, false)
	var tip1_end := _adapter.get_sword_blade_tip_in_visual_pivot()
	var arm1_y_end: float = _adapter.get_right_arm_node().rotation.y
	var sword1_y_end: float = _adapter.get_sword_pivot().rotation.y
	assert_true(
		arm1_y_end > arm1_y_start + 1.0 and sword1_y_end > sword1_y_start + 1.0,
		"En Golpe 1 brazo y espada deben barrer horizontalmente de derecha a izquierda (arm_y: %.2f -> %.2f, sword_y: %.2f -> %.2f)" % [arm1_y_start, arm1_y_end, sword1_y_start, sword1_y_end]
	)
	assert_true(
		tip1_start.distance_to(tip1_end) > 0.20,
		"En Golpe 1 la punta debe desplazarse significativamente durante el barrido (dist=%.2f)" % tip1_start.distance_to(tip1_end)
	)

	# 2. Golpe 2 (Revés Izquierda -> Derecha)
	var prof2 := _adapter.get_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_2)
	_adapter.preview_attack_at_normalized_time(CharacterVisualConfig.STATE_ATTACK_2, 0.10, false)
	var tip2_start := _adapter.get_sword_blade_tip_in_visual_pivot()
	var arm2_y_start: float = _adapter.get_right_arm_node().rotation.y
	var sword2_y_start: float = _adapter.get_sword_pivot().rotation.y
	_adapter.preview_attack_at_normalized_time(CharacterVisualConfig.STATE_ATTACK_2, prof2.trail_end_t, false)
	var tip2_end := _adapter.get_sword_blade_tip_in_visual_pivot()
	var arm2_y_end: float = _adapter.get_right_arm_node().rotation.y
	var sword2_y_end: float = _adapter.get_sword_pivot().rotation.y
	assert_true(
		arm2_y_end < arm2_y_start - 1.0 and sword2_y_end < sword2_y_start - 1.0,
		"En Golpe 2 brazo y espada deben barrer en revés de izquierda a derecha (arm_y: %.2f -> %.2f, sword_y: %.2f -> %.2f)" % [arm2_y_start, arm2_y_end, sword2_y_start, sword2_y_end]
	)
	assert_true(
		tip2_start.distance_to(tip2_end) > 0.20,
		"En Golpe 2 la punta debe desplazarse significativamente durante el revés (dist=%.2f)" % tip2_start.distance_to(tip2_end)
	)

	# 3. Golpe 3 (Vertical Arriba -> Abajo: de +Y alto hacia Y bajo frontal)
	var prof3 := _adapter.get_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_3)
	_adapter.preview_attack_at_normalized_time(CharacterVisualConfig.STATE_ATTACK_3, prof3.trail_start_t, false)
	var tip3_start := _adapter.get_sword_blade_tip_in_visual_pivot()
	_adapter.preview_attack_at_normalized_time(CharacterVisualConfig.STATE_ATTACK_3, prof3.trail_end_t, false)
	var tip3_end := _adapter.get_sword_blade_tip_in_visual_pivot()
	assert_true(
		tip3_end.y < tip3_start.y - 0.35,
		"En Golpe 3 la punta debe descender verticalmente de arriba (Y=%.2f) hacia abajo (Y=%.2f)" % [tip3_start.y, tip3_end.y]
	)


func test_escenario_3_espada_orientada_en_los_cuatro_personajes_jugables() -> void:
	## Escenario 3 (RN-03): Los 4 personajes jugables orientan la hoja hacia afuera y al frente en impacto.
	var catalog := PlayerSessionCore.get_catalog()
	assert_eq(catalog.size(), 4, "Catálogo de 4 personajes")

	for entry in catalog:
		var model_id: String = str(entry["id"])
		var model_path: String = str(entry["path"])
		_adapter.switch_model(model_path)

		var prof1 := _adapter.get_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_1)
		_adapter.preview_attack_at_normalized_time(CharacterVisualConfig.STATE_ATTACK_1, prof1.impact_t, true)

		if _adapter._has_native_attack_anim(CharacterVisualConfig.STATE_ATTACK_1):
			assert_not_null(_adapter.get_right_hand_bone_attachment(), "[%s] Debe usar BoneAttachment3D en mano derecha" % model_id)
			assert_almost_eq(_adapter.get_sword_pivot().rotation.length(), 0.0, 0.0001, "[%s] Sin override procedural sobre ClavatSwordPivot" % model_id)
			continue

		var base_pos := _adapter.get_sword_blade_base_in_visual_pivot()
		var tip_pos := _adapter.get_sword_blade_tip_in_visual_pivot()

		assert_true(
			tip_pos.z > base_pos.z + 0.25,
			"[%s] La punta de la espada (Z=%.2f) debe proyectarse hacia el frente más lejos que la empuñadura (Z=%.2f)" % [model_id, tip_pos.z, base_pos.z]
		)


func test_escenario_4_brazo_de_durazno_acompana_el_corte() -> void:
	## Escenario 4 (RN-04): En Durazno (Mixamo), _right_arm_node existe y el hueso del brazo derecho
	## rota más de 20° entre la pose de reposo / anticipación y el impacto.
	var arm_r := _adapter.get_right_arm_node()
	assert_not_null(arm_r, "Durazno debe contar con _right_arm_node articulado")

	var skel := _adapter.get_mixamo_skeleton()
	var bone_idx: int = _adapter.get_mixamo_right_arm_bone_idx()
	assert_not_null(skel, "Durazno debe tener Skeleton3D Mixamo")
	assert_true(bone_idx != -1, "Debe resolverse el hueso del brazo derecho en Mixamo")

	_adapter.apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.0)
	var idle_quat: Quaternion = skel.get_bone_pose_rotation(bone_idx)

	_adapter.preview_attack_at_normalized_time(CharacterVisualConfig.STATE_ATTACK_1, 0.0, false)
	var ant_quat: Quaternion = skel.get_bone_pose_rotation(bone_idx)
	var angle_deg: float = rad_to_deg(idle_quat.angle_to(ant_quat))

	assert_true(
		angle_deg >= 20.0,
		"El hueso del brazo derecho de Durazno debe rotar >= 20° respecto a Idle durante el ataque (obtenido: %.2f°)" % angle_deg
	)


func test_escenario_5_after_image_sincronizado_con_la_punta_y_desacoplado_del_torso() -> void:
	## Escenario 5 (RN-05):
	## 1. _sword_ribbon_trail_mesh es hijo de _visual_pivot (no descendiente de _character_root).
	## 2. Al avanzar dentro de la ventana activa, la muestra más reciente coincide con la punta real (<= 1 cm).
	var ribbon_mesh := _adapter.get_sword_ribbon_trail_mesh()
	var char_root := _adapter.get_character_root()
	assert_not_null(ribbon_mesh, "SwordRibbonTrailMesh debe estar instanciada")
	assert_eq(ribbon_mesh.get_parent(), _visual_pivot, "La estela debe ser hija directa de _visual_pivot")
	assert_false(char_root.is_ancestor_of(ribbon_mesh), "La estela NO debe ser descendiente de _character_root")

	var prof1 := _adapter.get_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_1)
	_adapter.preview_attack_at_normalized_time(CharacterVisualConfig.STATE_ATTACK_1, prof1.impact_t, true)

	assert_true(ribbon_mesh.visible, "La cinta de estela debe ser visible en el impacto")
	var current_tip := _adapter.get_sword_blade_tip_in_visual_pivot()
	var buffer_tip := _adapter.get_trail_buffer().get_latest_tip_position()
	var dist: float = current_tip.distance_to(buffer_tip)

	assert_true(
		dist <= 0.01,
		"La cabeza de la estela debe coincidir con la punta actual de la espada con tolerancia <= 1cm (dist=%.4fm)" % dist
	)


func test_escenario_6_previsualizador_tool_en_showroom_actualiza_pose_y_estela_en_vivo() -> void:
	## Escenario 6 (RN-06): En AnimationShowroomLevel, activar preview_enabled y mover preview_time
	## actualiza al instante la pose, la espada, la estela y el marcador de punta sin correr físicas.
	var packed := load("res://src/scenes/showroom/animation_showroom_level.tscn") as PackedScene
	var showroom := packed.instantiate() as AnimationShowroomLevel
	showroom._ready()

	showroom.preview_enabled = true
	showroom.preview_attack = 3
	showroom.preview_show_trail = true
	showroom.preview_show_forward_gizmo = true
	showroom.preview_time = 0.10

	var player := showroom.get_node_or_null("ShowroomPlayer") as GodotPlayerController
	assert_not_null(player, "ShowroomPlayer presente")
	var adapter := player.get_visual_adapter()
	assert_not_null(adapter, "VisualAdapter presente en Showroom")

	var tip_early := adapter.get_sword_blade_tip_in_visual_pivot()

	# Mover el deslizador preview_time al momento de impacto (0.42)
	showroom.preview_time = 0.42
	var tip_impact := adapter.get_sword_blade_tip_in_visual_pivot()

	if not adapter._has_native_attack_anim(CharacterVisualConfig.STATE_ATTACK_1):
		assert_true(
			tip_early.distance_to(tip_impact) > 0.25,
			"Arrastrar preview_time en el Inspector del Showroom debe mover la espada inmediatamente"
		)
	assert_true(
		adapter.get_sword_ribbon_trail_mesh().visible,
		"La estela debe previsualizarse en vivo al mover preview_time dentro de la ventana activa"
	)
	assert_not_null(showroom.get_forward_gizmo_root(), "El gizmo frontal de previsualización debe crearse")
	assert_true(showroom.get_forward_gizmo_root().visible, "El gizmo frontal debe estar visible")
	assert_almost_eq(
		showroom.get_sword_tip_marker_mesh().position.z,
		tip_impact.z,
		0.005,
		"El marcador del gizmo debe ubicarse exactamente en la punta de la espada"
	)

	showroom.free()


func test_durazno_tiene_exactamente_una_espada_sin_duplicados_ni_bone_attachment_viejo() -> void:
	## Verifica que en Durazno (y tras recargas o switch_model en modo @tool) solo exista
	## 1 instancia de ClavatSwordPivot / ExecutionerPSXWeapon y cero BoneAttachment3D viejos en Skeleton3D.
	var swords := _visual_pivot.find_children("ExecutionerPSXWeapon", "", true, false)
	var pivots := _visual_pivot.find_children("ClavatSwordPivot", "", true, false)
	assert_eq(swords.size(), 1, "Durazno debe tener exactamente 1 ExecutionerPSXWeapon (encontradas: %d)" % swords.size())
	assert_eq(pivots.size(), 1, "Durazno debe tener exactamente 1 ClavatSwordPivot (encontrados: %d)" % pivots.size())

	var skel := _adapter.get_mixamo_skeleton()
	assert_not_null(skel, "Skeleton3D de Durazno presente")
	var bone_attachments: Array[BoneAttachment3D] = []
	for child in skel.get_children():
		if child is BoneAttachment3D:
			bone_attachments.append(child as BoneAttachment3D)
	assert_eq(
		bone_attachments.size(),
		2,
		"Durazno debe tener exactamente 2 BoneAttachment3D gestionados (RightHandBoneAttachment y LeftHandBoneAttachment)"
	)

	# Simular recarga / switch_model repetido como hace el editor @tool
	_adapter.switch_model(_config.durazno_model_resource_path)
	var swords_after := _visual_pivot.find_children("ExecutionerPSXWeapon", "", true, false)
	assert_eq(swords_after.size(), 1, "Tras switch_model debe seguir existiendo exactamente 1 espada")


func test_longitud_3d_y_proyeccion_de_espada_permanecen_constantes_sin_encogerse() -> void:
	## Verifica que durante todo el recorrido (t = 0.0 -> 1.0) de los 3 golpes:
	## 1. La longitud 3D entre la base y la punta de la espada es invariante (~0.66m), jamás se encoge.
	## 2. En los golpes horizontales (Golpe 1 y Golpe 2), la extensión horizontal en el plano XZ
	##    permanece amplia (>= 0.55m) sin apuntar al suelo/cielo ni acortarse visualmente en cámara.
	var states: Array[String] = [
		CharacterVisualConfig.STATE_ATTACK_1,
		CharacterVisualConfig.STATE_ATTACK_2,
		CharacterVisualConfig.STATE_ATTACK_3
	]

	for st in states:
		var ref_len: float = -1.0
		for step in range(21):
			var t: float = float(step) / 20.0
			_adapter.preview_attack_at_normalized_time(st, t, false)
			var base_pos := _adapter.get_sword_blade_base_in_visual_pivot()
			var tip_pos := _adapter.get_sword_blade_tip_in_visual_pivot()
			var cur_len: float = base_pos.distance_to(tip_pos)

			if ref_len < 0.0:
				ref_len = cur_len
			assert_almost_eq(
				cur_len,
				ref_len,
				0.005,
				"[%s t=%.2f] La longitud 3D de la hoja no debe variar ni encogerse" % [st, t]
			)

			if not _adapter._has_native_attack_anim(st) and (st == CharacterVisualConfig.STATE_ATTACK_1 or st == CharacterVisualConfig.STATE_ATTACK_2):
				var horiz_len: float = Vector2(tip_pos.x - base_pos.x, tip_pos.z - base_pos.z).length()
				assert_true(
					horiz_len >= 0.55,
					"[%s t=%.2f] En tajo horizontal la hoja debe mantenerse extendida en el plano XZ (>= 0.55m, obtenido: %.3fm)" % [st, t, horiz_len]
				)


func test_animation_player_registra_clips_nativos_attack_1_2_3_para_panel_de_editor() -> void:
	## Opción A: Verifica que el AnimationPlayer del personaje contenga los clips reales
	## "Attack_1", "Attack_2" y "Attack_3" con pistas de rotación 3D para que puedan reproducirse
	## y editarse desde el panel inferior "Animation" del Editor de Godot.
	var ap := _adapter.get_animation_player()
	assert_not_null(ap, "AnimationPlayer debe existir en Durazno")

	for clip_name in ["Procedural_Attack_1", "Procedural_Attack_2", "Procedural_Attack_3"]:
		assert_true(
			ap.has_animation(clip_name),
			"El AnimationPlayer debe contener el clip nativo '%s' para el panel Animation de Godot" % clip_name
		)
		var anim := ap.get_animation(clip_name)
		assert_not_null(anim, "El recurso Animation '%s' no debe ser null" % clip_name)
		assert_true(anim.length > 0.30, "La duración de '%s' debe ser > 0.30s" % clip_name)
		assert_true(anim.get_track_count() >= 4, "El clip '%s' debe tener pistas reales de rotación 3D y estela" % clip_name)

	# Además, verificar que en la escena Showroom exista el nodo visible "ShowroomPlayer/AnimationPlayer"
	# directamente seleccionable en el árbol Scene del Editor de Godot con las mismas animaciones:
	var packed := load("res://src/scenes/showroom/animation_showroom_level.tscn") as PackedScene
	var showroom := packed.instantiate() as AnimationShowroomLevel
	showroom._ready()
	var top_ap := showroom.get_node_or_null("ShowroomPlayer/AnimationPlayer") as AnimationPlayer
	assert_not_null(top_ap, "ShowroomPlayer debe tener un hijo directo AnimationPlayer visible en el árbol Scene del Editor")
	for clip_name in ["Procedural_Attack_1", "Procedural_Attack_2", "Procedural_Attack_3", "Durazno_Idle", "Durazno_Walking", "Durazno_Jump"]:
		assert_true(
			top_ap.has_animation(clip_name),
			"El nodo ShowroomPlayer/AnimationPlayer debe tener la animación '%s' lista para reproducir en el editor" % clip_name
		)
	showroom.free()


func test_durazno_walking_preserva_animacion_original_sin_contaminarse_con_attack_1_entre_mapas() -> void:
	## Regresión crítica reportada por el usuario:
	## 1. Al instanciar Durazno múltiples veces o cambiar de mapa/escena, "Durazno_Walking" y "Walk"
	##    deben conservar el clip original de caminata Mixamo (29 pistas de esqueleto, jamás las 9 de Attack_1)
	##    y JAMÁS contaminarse ni reemplazarse por "Attack_1".
	## 2. Al caminar (STATE_WALK), los brazos y piernas del Skeleton3D se mueven con el ciclo original
	##    (sin que _reset_mixamo_arm_bone_overrides los congele ni haga ataques en el aire), y la espada
	##    acompaña el movimiento real de la mano (mixamorig_RightHand).
	var ap1 := _adapter.get_animation_player()
	var walk_anim_1 := ap1.get_animation("Durazno_Walking")
	assert_not_null(walk_anim_1, "Durazno_Walking debe existir en la primera instancia")
	assert_true(
		walk_anim_1.get_track_count() >= 25,
		"Durazno_Walking debe ser la animación esquelética Mixamo original (>= 25 pistas de huesos, obtenido: %d)" % walk_anim_1.get_track_count()
	)

	# Instanciar un segundo PlayerCharacter independiente (simulando otro mapa o recarga de escena)
	var player_packed := load("res://src/scenes/player/player_character.tscn") as PackedScene
	var player2 := player_packed.instantiate() as GodotPlayerController
	player2._ready()
	var adapter2 := player2.get_visual_adapter()
	var ap2 := adapter2.get_animation_player()
	var walk_anim_2 := ap2.get_animation("Durazno_Walking")
	var walk_alias_2 := ap2.get_animation("Walk")
	assert_not_null(walk_anim_2, "Durazno_Walking debe existir en la segunda instancia")
	assert_not_null(walk_alias_2, "Walk debe existir en la segunda instancia")
	assert_true(
		walk_anim_2.get_track_count() >= 25,
		"En el segundo mapa/instancia Durazno_Walking JAMÁS debe contaminarse con Attack_1 (pistas: %d)" % walk_anim_2.get_track_count()
	)
	assert_true(
		walk_alias_2.get_track_count() >= 25,
		"El alias Walk debe ser también el clip original de caminata (>= 25 pistas, obtenido: %d)" % walk_alias_2.get_track_count()
	)

	# Verificar que durante STATE_WALK el esqueleto Mixamo (piernas/caderas/brazos) oscila con su animación original
	# y que la espada sigue a la mano sin hacer ataques en el aire:
	var skel2 := adapter2.get_mixamo_skeleton()
	var r_leg_idx: int = skel2.find_bone("mixamorig_RightUpLeg")
	adapter2.apply_animation_state(CharacterVisualConfig.STATE_WALK, 0.05)
	var leg_quat_t0: Quaternion = skel2.get_bone_pose_rotation(r_leg_idx)
	var sword_tip_t0: Vector3 = adapter2.get_sword_blade_tip_in_visual_pivot()

	adapter2.apply_animation_state(CharacterVisualConfig.STATE_WALK, 0.35)
	var leg_quat_t1: Quaternion = skel2.get_bone_pose_rotation(r_leg_idx)
	var sword_tip_t1: Vector3 = adapter2.get_sword_blade_tip_in_visual_pivot()

	assert_true(
		rad_to_deg(leg_quat_t0.angle_to(leg_quat_t1)) > 5.0,
		"Durante STATE_WALK el esqueleto Mixamo debe ejecutar su ciclo original de caminata"
	)
	assert_almost_eq(
		adapter2.get_sword_pivot().rotation.length(),
		0.0,
		0.001,
		"Durante STATE_WALK ClavatSwordPivot.rotation debe permanecer en cero bajo BoneAttachment3D"
	)
	assert_almost_eq(
		adapter2.get_right_arm_node().rotation.length(),
		0.0,
		0.001,
		"Durante STATE_WALK el driver de ataque (MixamoRightArmDriver.rotation) debe permanecer en cero sin hacer ataques en el aire"
	)

	# Verificar que al reproducir "Durazno_Walking" desde el AnimationPlayer superior del Editor (Opción A),
	# sync_editor_animation_preview() en GodotPlayerController reproduce la caminata original en cualquier mapa:
	var top_ap2 := adapter2.get_editor_top_animation_player()
	assert_not_null(top_ap2, "PlayerCharacter debe tener su AnimationPlayer superior enlazado de forma descentralizada")
	top_ap2.play("Durazno_Walking")
	top_ap2.seek(0.25, true)
	player2.sync_editor_animation_preview()
	assert_eq(ap2.current_animation, "Durazno_Walking", "El AnimationPlayer interno debe sincronizarse con Durazno_Walking")
	assert_false(adapter2.get_sword_ribbon_trail_mesh().visible, "Al caminar en el editor la estela de ataque debe estar oculta")

	player2.free()





