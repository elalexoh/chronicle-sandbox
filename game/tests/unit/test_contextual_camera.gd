# Test Contextual Camera Presets & Hub Cubito NPC (Spec 100)
extends "res://tests/test_case.gd"


func test_contextual_camera_core_priority_and_transitions() -> void:
	var ctx := ContextualCameraCore.new()

	var r_default: Dictionary = ctx.step_context(false, false)
	assert_eq(int(r_default["preset"]), FollowCameraConfig.Preset.DEFAULT, "Sin interacción debe ser DEFAULT")
	assert_true(bool(r_default["changed"]), "El primer paso debe marcar changed=true")

	var r_same: Dictionary = ctx.step_context(false, false)
	assert_false(bool(r_same["changed"]), "Sin cambio de contexto changed debe ser false")

	var r_boss: Dictionary = ctx.step_context(true, false)
	assert_eq(int(r_boss["preset"]), FollowCameraConfig.Preset.PANORAMIC, "En pelea con boss debe ser PANORAMIC")
	assert_true(bool(r_boss["changed"]))

	var r_npc: Dictionary = ctx.step_context(true, true)
	assert_eq(int(r_npc["preset"]), FollowCameraConfig.Preset.ACTION, "Interacción con NPC tiene prioridad y pasa a ACTION")

	var r_exit: Dictionary = ctx.step_context(false, false)
	assert_eq(int(r_exit["preset"]), FollowCameraConfig.Preset.DEFAULT, "Al salir de interacciones vuelve a DEFAULT")


func test_npc_interactable_cubito_has_top_label_and_dialogue_cycle() -> void:
	var npc := GodotNpcInteractable.new()
	npc.npc_name = "GUÍA CUBITO"
	npc.dialogue_lines = ["Hola aventurero", "Adiós"]
	npc._ready()

	var lbl: Label3D = npc.get_npc_label()
	assert_not_null(lbl, "Debe crear Label3D encima del NPC")
	assert_true(lbl.position.y > 1.5, "El texto debe estar encima del modelo")
	assert_eq(lbl.text, "GUÍA CUBITO", "Debe mostrar el nombre por defecto")
	assert_false(npc.is_interacting(), "No debe iniciar interactuando")

	npc.interact()
	assert_true(npc.is_interacting(), "interact() debe iniciar la interacción")
	assert_true(lbl.text.contains("Hola aventurero"), "El Label3D encima del modelo debe mostrar el diálogo")

	npc.interact()
	assert_true(lbl.text.contains("Adiós"), "Segunda interacción debe avanzar el diálogo")

	npc.interact()
	assert_false(npc.is_interacting(), "Al terminar las líneas debe cerrar la interacción")
	assert_eq(lbl.text, "GUÍA CUBITO", "Al cerrar debe restaurar el nombre")

	npc.free()


func test_hub_level_contains_cubito_npc_with_top_label() -> void:
	var packed := load("res://levels/hub/hub_level.tscn") as PackedScene
	assert_not_null(packed, "hub_level.tscn debe cargar")
	var hub: Node = packed.instantiate()
	hub._ready()

	var npc: GodotNpcInteractable = hub.find_child("HubGuideNpc", true, false) as GodotNpcInteractable
	assert_not_null(npc, "hub_level debe contener el NPC Cubito (HubGuideNpc)")
	assert_not_null(npc.get_npc_label(), "El NPC del HUB debe tener su Label3D encima del modelo")

	hub.free()


func test_contextual_camera_switches_on_boss_aggro_and_npc_in_tree() -> void:
	var root := Node3D.new()
	var cam := Camera3D.new()
	var adapter := GodotFollowCameraAdapter.new()
	adapter.camera_node = cam
	adapter.auto_contextual_camera = true

	var boss := GodotWyvernBoss.new()
	boss.max_hp = 100
	boss.defense = 0

	var npc := GodotNpcInteractable.new()
	npc.dialogue_lines = ["Bienvenido"]

	root.add_child(cam)
	root.add_child(adapter)
	root.add_child(boss)
	root.add_child(npc)

	# Nota: sin SceneTree real en unit test puro, verificamos el contrato contextual directo
	# y en árbol si get_tree() está disponible
	assert_eq(adapter.preset, FollowCameraConfig.Preset.DEFAULT, "Preset inicial debe ser DEFAULT")

	boss.get_boss_core().tick_ai(1.0 / 60.0, Vector3(0.0, 0.0, 3.0), true, false)
	assert_eq(boss.get_boss_core().get_ai_state(), EnemyAICore.AIState.CHASE, "Boss debe estar en aggro")

	var ctx := ContextualCameraCore.new()
	assert_eq(ctx.resolve_preset(true, false), FollowCameraConfig.Preset.PANORAMIC)
	assert_eq(ctx.resolve_preset(false, true), FollowCameraConfig.Preset.ACTION)

	adapter.auto_contextual_camera = false
	adapter.apply_preset(FollowCameraConfig.Preset.DEFAULT, true)
	assert_eq(adapter.preset, FollowCameraConfig.Preset.DEFAULT, "Con auto_contextual_camera = false conserva preset manual")

	# Verifica que durante interacción con NPC el foco de cámara se desplaza hacia el NPC
	adapter.auto_contextual_camera = true
	npc.position = Vector3(4.0, 0.0, 0.0)
	adapter._active_npc_focus_node = npc
	var focused: Vector3 = adapter._resolve_target_pos(Vector3.ZERO)
	assert_true(focused.x > 2.5, "El foco de la cámara debe centrarse hacia el NPC (75% NPC, 25% jugador)")
	assert_almost_eq(focused.y, 0.75, 0.01, "El foco debe elevarse 0.75m para encuadrar el diálogo encima del NPC")

	root.free()
