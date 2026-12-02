class_name TestPocSandbox
extends GutTestLite
## Unit tests for Dedicated Cyclops Test Sandbox (Spec 120).

const PATH_SCENE: String = "res://levels/poc_sandbox/poc_sandbox.tscn"


func test_poc_sandbox_scene_loads_and_instantiates() -> void:
	assert_true(ResourceLoader.exists(PATH_SCENE), "poc_sandbox.tscn must exist")
	var packed := load(PATH_SCENE) as PackedScene
	assert_not_null(packed, "poc_sandbox.tscn must load as PackedScene")

	var level := packed.instantiate() as PocSandbox
	assert_not_null(level, "Must instantiate as PocSandbox")
	level._ready()

	assert_not_null(level.get_cyclops_root(), "CyclopsGeometry must exist")
	assert_not_null(level.get_stage_map_root(), "StageMapRoot must exist")
	assert_not_null(level.get_player(), "Universal PlayerCharacter must exist")
	assert_true(level.get_player() is GodotPlayerController, "Player must be GodotPlayerController")
	assert_not_null(level.get_camera(), "Camera3D must exist")
	assert_true(level.get_camera().current, "Camera3D must be current")

	level.free()


func test_poc_sandbox_universal_orchestrators_and_party_parity() -> void:
	PlayerSessionCore.reset_to_defaults()
	PlayerSessionCore.set_ally_enabled(true)
	var packed := load(PATH_SCENE) as PackedScene
	var level := packed.instantiate() as PocSandbox
	level._ready()

	assert_not_null(level.get_camera_adapter(), "GodotFollowCameraAdapter must exist")
	assert_not_null(level.get_ff_pause_menu(), "GodotFfPauseMenuAdapter must exist")
	assert_not_null(level.get_config_menu_adapter(), "GodotClassicConfigMenuAdapter must exist")
	assert_not_null(level.get_magic_orchestrator(), "GodotMagicSystemOrchestrator must exist")

	var party := level.get_party_orchestrator()
	assert_not_null(party, "GodotPartyOrchestrator must exist")
	assert_not_null(party.get_active_leader_node(), "Active party leader (Durazno) must exist")
	assert_not_null(party.get_ally_node(), "Ally (El Cruzado) must be spawned in scene")
	assert_true(party.switch_leader(), "Party leader switch between Durazno and El Cruzado must succeed")

	level.free()
	PlayerSessionCore.reset_to_defaults()


func test_poc_sandbox_has_cyclops_2x2_blocks() -> void:
	var packed := load(PATH_SCENE) as PackedScene
	var level := packed.instantiate() as PocSandbox
	level._ready()

	var cyclops_root := level.get_cyclops_root()
	assert_not_null(cyclops_root)
	var expected_blocks: Array[String] = ["Block_NW", "Block_NE", "Block_SW", "Block_SE"]
	for b_name: String in expected_blocks:
		var block_node := cyclops_root.get_node_or_null(b_name)
		assert_not_null(block_node, "Quadrant %s must exist" % b_name)
		assert_true(block_node is CyclopsBlock, "%s must be CyclopsBlock" % b_name)
		var cb := block_node as CyclopsBlock
		assert_eq(cb.collision_type, 0, "%s must have static collision enabled" % b_name)
		assert_not_null(cb.mesh_vector_data, "%s must contain MeshVectorData" % b_name)

	level.free()


func test_poc_sandbox_four_zones_are_wired() -> void:
	var packed := load(PATH_SCENE) as PackedScene
	var level := packed.instantiate() as PocSandbox
	level._ready()

	# Zone 1: Aldea (MedievalVillageCluster/HouseA + 3 GodotNpcInteractable NPCs)
	var zone1_node := level.get_node_or_null("Zone1_Aldea")
	assert_not_null(zone1_node, "Zone1_Aldea must exist")
	assert_true(
		level.get_node_or_null("Zone1_Aldea/HouseA") != null or level.get_node_or_null("Zone1_Aldea/MedievalVillageCluster") != null,
		"Zone 1 must have HouseA or MedievalVillageCluster"
	)
	var npcs := level.get_npcs()
	assert_eq(npcs.size(), 3, "Zone 1 must have 3 NPCs (Quest Giver, Shopkeeper, Blacksmith)")
	assert_not_null(level.get_dialogue_core(), "DialogueCore must be initialized")

	# Zone 2: Puzzles & Carryables
	var stage_root := level.get_stage_map_root()
	assert_not_null(stage_root.get_node_or_null("WeightSwitchMarker"), "Zone 2 must have WeightSwitchMarker")
	assert_not_null(stage_root.get_node_or_null("CrystalPedestalMarker"), "Zone 2 must have CrystalPedestalMarker")
	assert_not_null(stage_root.get_node_or_null("CarryableBarrel"), "Zone 2 must have CarryableBarrel")
	assert_not_null(stage_root.get_node_or_null("CarryableCrystalKey"), "Zone 2 must have CarryableCrystalKey")
	assert_not_null(level.get_node_or_null("Zone2_Puzzles/PushBoxSpot"), "Zone 2 must have PushBoxSpot")

	# Zone 3: Combat & Bestiary + Magic Altar
	var combat_arena := level.get_combat_arena_adapter()
	assert_not_null(combat_arena, "GodotCombatArenaAdapter must exist")
	assert_true(combat_arena.get_targets().size() >= 5, "Combat arena must register Zone 3 targets + Wyvern Boss")
	assert_not_null(stage_root.get_node_or_null("MagicAltarMarker"), "MagicAltarMarker must exist")

	# Zone 4: Boss Arena (GodotWyvernBoss + ReturnCrystalPortal)
	assert_not_null(level.get_wyvern_boss(), "Zone 4 must have GodotWyvernBoss")
	assert_not_null(level.get_return_portal(), "Zone 4 must have ReturnCrystalPortal")

	level.free()


func test_poc_sandbox_step_and_boot_selector_registration() -> void:
	var packed := load(PATH_SCENE) as PackedScene
	var level := packed.instantiate() as PocSandbox
	level._ready()

	level._physics_process(0.016)
	var key_evt := InputEventKey.new()
	key_evt.keycode = KEY_C
	key_evt.pressed = true
	level._unhandled_input(key_evt)
	level.free()

	var selector := BootSelector.new()
	selector._ready()
	assert_not_null(selector.get_poc_sandbox_button(), "BootSelector must expose PoC Sandbox button")
	selector.free()


func test_poc_sandbox_ally_isolation_magic_rebind_quest_and_shop() -> void:
	PlayerSessionCore.reset_to_defaults()
	PlayerSessionCore.set_ally_enabled(true)
	var packed := load(PATH_SCENE) as PackedScene
	var level := packed.instantiate() as PocSandbox
	level._ready()

	# 1. Ally AI must ignore hardware inputs and hide duplicate HUD
	var party := level.get_party_orchestrator()
	assert_not_null(party, "PartyOrchestrator must exist")
	var ally := party.get_ally_node()
	assert_not_null(ally, "El Cruzado ally node must be spawned")
	assert_true(ally.is_ai_controlled(), "Ally must start AI controlled")
	assert_true(ally.get_input_adapter()._ignore_hardware_inputs, "AI ally must ignore real keyboard/gamepad inputs")

	# Switching leader rebinds MagicSystemOrchestrator to new leader
	var switched: bool = party.switch_leader()
	assert_true(switched, "Leader switch must succeed")
	var new_leader := party.get_active_leader_node()
	assert_eq(level.get_player(), new_leader, "Sandbox active player must update on leader_changed")
	assert_false(new_leader.get_input_adapter()._ignore_hardware_inputs, "New leader must accept hardware inputs")
	assert_eq(new_leader.get_magic_caster(), level.get_magic_orchestrator().get_magic_caster_core(), "MagicCasterCore must rebind to new leader")

	# 2. Quest continuity: accept -> defeat Wyvern -> ready to turn in -> complete
	var journal := level.get_quest_journal()
	assert_not_null(journal, "QuestJournalCore must be wired")
	var dialogue := level.get_dialogue_core()
	dialogue.action_triggered.emit("accept_quest", {"quest_id": "main_wyvern"})
	assert_eq(journal.get_quest_state("main_wyvern"), QuestJournalCore.STATE_ACTIVE, "main_wyvern must be ACTIVE")

	var empty_drops: Array[Dictionary] = []
	level.get_wyvern_boss().defeated.emit(Vector3.ZERO, empty_drops)
	assert_eq(journal.get_quest_state("main_wyvern"), QuestJournalCore.STATE_READY_TO_TURN_IN, "Defeating Wyvern must mark main_wyvern READY_TO_TURN_IN")
	assert_true(bool(dialogue.get_context_flags().get("quest_main_wyvern_ready", false)), "Dialogue flag quest_main_wyvern_ready must update")

	dialogue.action_triggered.emit("complete_quest", {"quest_id": "main_wyvern"})
	assert_eq(journal.get_quest_state("main_wyvern"), QuestJournalCore.STATE_COMPLETED, "main_wyvern must be COMPLETED after turn-in")

	# 3. Shop & Blacksmith UI hooks
	var shop_ui := level.get_shop_ui()
	assert_not_null(shop_ui, "ShopBlacksmithUI must be wired")
	dialogue.action_triggered.emit("open_shop", {"shop_id": "poc_shop"})
	assert_true(shop_ui.is_open(), "Shop UI must be open")
	shop_ui.close()
	assert_false(shop_ui.is_open(), "Shop UI must close cleanly")

	level.free()
