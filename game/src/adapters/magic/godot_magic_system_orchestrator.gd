@tool
class_name GodotMagicSystemOrchestrator
extends Node3D
## Orquestador universal y agnóstico a la escena para el Sistema de Magia (FFCC).
## Encapsula MagicCasterCore, GodotMagicVisualAdapter, visibilidad del glifo y estilo de explosión
## configurable para que cualquier mapa funcione con paridad 1:1 sin duplicar cableado.

signal spell_cast_occurred(spell_data: Dictionary, position: Vector3, stacked_count: int)
signal magic_impact_detonated(pos: Vector3, stacked_count: int, element: String)

@export_group("Magic System")
@export var magic_enabled: bool = true
@export var infinite_magicite_for_testing: bool = true
@export var default_spell_deck: Array[SpellCard] = []
@export_range(0.2, 3.0, 0.02) var prototype_ring_radius: float = 0.48:
	set(value):
		prototype_ring_radius = value
		if _magic_visual_adapter != null:
			_magic_visual_adapter.prototype_ring_radius = prototype_ring_radius
@export var explosion_style: GodotMagicVisualAdapter.MagicExplosionStyle = GodotMagicVisualAdapter.MagicExplosionStyle.PROTOTYPE_WHITE_AURA:
	set(value):
		explosion_style = value
		if _magic_visual_adapter != null:
			_magic_visual_adapter.set_explosion_style(explosion_style)

var _magic_caster_core: MagicCasterCore
var _magic_visual_adapter: GodotMagicVisualAdapter
var _spell_spawner: SpellSpawner
var _player_input: PlayerInputPort
var _camera: Camera3D
var _combat_arena: GodotCombatArenaAdapter
var _fallback_inventory: InventoryCore
var _context_suppressed: bool = false
var _input_paused: bool = false


func set_input_paused(paused: bool) -> void:
	_input_paused = paused
	if _input_paused:
		if _magic_caster_core != null:
			_magic_caster_core.cancel_channeling()
		if _magic_visual_adapter != null:
			var ring_vfx: RetroVFXSprite3D = _magic_visual_adapter.get_active_ring_vfx()
			if ring_vfx != null:
				ring_vfx.visible = false


func set_context_suppressed(suppressed: bool) -> void:
	_context_suppressed = suppressed
	if _context_suppressed and _magic_caster_core != null and not _magic_caster_core.is_channeling():
		if _magic_visual_adapter != null:
			var ring_vfx: RetroVFXSprite3D = _magic_visual_adapter.get_active_ring_vfx()
			if ring_vfx != null:
				ring_vfx.visible = false


func setup(
	world_root: Node3D,
	player_input: PlayerInputPort,
	camera: Camera3D = null,
	combat_arena: GodotCombatArenaAdapter = null,
	enabled: bool = true,
	style: GodotMagicVisualAdapter.MagicExplosionStyle = GodotMagicVisualAdapter.MagicExplosionStyle.PROTOTYPE_WHITE_AURA,
	player: GodotPlayerController = null
) -> void:
	clean_up()
	magic_enabled = enabled
	explosion_style = style
	_player_input = player_input
	_camera = camera
	_combat_arena = combat_arena

	if not magic_enabled:
		if player != null:
			player.set_magic_caster(null)
		return

	var target_root: Node3D = world_root if world_root != null else self
	_magic_visual_adapter = GodotMagicVisualAdapter.new(target_root)
	_magic_visual_adapter.set_visibility_mode(
		PlayerSessionCore.get_glyph_visibility_mode() as GodotMagicVisualAdapter.GlyphVisibilityMode
	)
	_magic_visual_adapter.set_explosion_style(explosion_style)
	_magic_visual_adapter.prototype_ring_radius = prototype_ring_radius
	if _camera != null:
		_magic_visual_adapter.set_camera(_camera)

	_magic_caster_core = MagicCasterCore.new(
		MagicSpellConfig.new(),
		_player_input,
		_magic_visual_adapter,
		_combat_arena
	)
	if not default_spell_deck.is_empty():
		_magic_caster_core.set_spell_deck(default_spell_deck)
	_magic_visual_adapter.set_magic_caster(_magic_caster_core)

	_spell_spawner = SpellSpawner.new()
	_spell_spawner.name = "SpellSpawner"
	_spell_spawner.combat_arena = _combat_arena
	target_root.add_child(_spell_spawner)
	_magic_visual_adapter.modular_spell_cast_requested.connect(
		func(cast_state: CastState, origin_pos: Vector3, _target_pos: Vector3, aim_direction: Vector3) -> void:
			if _spell_spawner != null:
				_spell_spawner.spawn_cast_state(cast_state, origin_pos, aim_direction)
	)

	if player != null:
		player.set_magic_caster(_magic_caster_core)

	if _combat_arena != null:
		_combat_arena.set_magic_caster(_magic_caster_core)
		_combat_arena.set_magic_visual_adapter(_magic_visual_adapter)

	_magic_visual_adapter.spell_cast_occurred.connect(
		func(spell_data: Dictionary, pos: Vector3, stacked_count: int) -> void:
			spell_cast_occurred.emit(spell_data, pos, stacked_count)
	)
	_magic_visual_adapter.magic_impact_detonated.connect(
		func(pos: Vector3, stacked_count: int, element: String) -> void:
			magic_impact_detonated.emit(pos, stacked_count, element)
	)


func step_for_player(
	player: GodotPlayerController,
	delta: float,
	inventory: InventoryCore = null,
	stats: ClavatStatsCore = null,
	targets: Array[CombatTargetCore] = [],
	is_blocked: bool = false,
	is_carrying: bool = false
) -> void:
	if not magic_enabled or _context_suppressed or _input_paused or _magic_caster_core == null or player == null:
		return

	var eff_inv: InventoryCore = inventory
	if eff_inv == null:
		if _fallback_inventory == null:
			_fallback_inventory = InventoryCore.new()
			_fallback_inventory.ensure_minimum_magicite_for_testing(99, true)
		eff_inv = _fallback_inventory
	elif infinite_magicite_for_testing and not eff_inv.infinite_magicite:
		eff_inv.ensure_minimum_magicite_for_testing(99, true)

	var facing_rad: float = player.get_locomotion_core().get_facing_angle_rad() if player.get_locomotion_core() != null else 0.0
	var player_pos: Vector3 = player.global_position if player.is_inside_tree() else player.position
	var is_on_floor: bool = player.is_on_floor() if player.is_inside_tree() else true
	var loco_cfg: PlayerLocomotionConfig = player.get_locomotion_config()
	var quantize_8: bool = loco_cfg.quantize_8_directions if loco_cfg != null else false
	var cam_rel: bool = loco_cfg.camera_relative_axes if loco_cfg != null else true
	var cam_yaw: float = loco_cfg.camera_yaw_offset_rad if loco_cfg != null else 0.0

	var eff_carrying: bool = is_carrying or player.is_carrying_object()
	var eff_blocked: bool = is_blocked or player.is_interaction_combat_suppressed() or player.is_push_box_active()

	_magic_caster_core.step_magic(
		player_pos,
		facing_rad,
		is_on_floor,
		eff_carrying or eff_blocked,
		eff_inv,
		targets,
		delta,
		null,
		stats,
		quantize_8,
		cam_rel,
		cam_yaw
	)
	tick_visuals(delta)


func set_camera(camera: Camera3D) -> void:
	_camera = camera
	if _magic_visual_adapter != null:
		_magic_visual_adapter.set_camera(_camera)


func rebind_active_player(player: GodotPlayerController) -> void:
	if player == null:
		return
	_player_input = player.get_input_adapter()
	if _magic_caster_core != null:
		_magic_caster_core.set_input_port(_player_input)
		player.set_magic_caster(_magic_caster_core)


func tick_visuals(delta: float) -> void:
	if not magic_enabled or _input_paused or _magic_visual_adapter == null:
		return
	_magic_visual_adapter.sync_visuals(delta)


func get_magic_caster_core() -> MagicCasterCore:
	return _magic_caster_core


func get_magic_visual_adapter() -> GodotMagicVisualAdapter:
	return _magic_visual_adapter


func get_magic_rings_shader_data() -> Dictionary:
	if _magic_visual_adapter != null:
		return _magic_visual_adapter.get_magic_rings_shader_data()
	return {
		"count": 0,
		"positions": [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO],
		"colors": [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	}


func clean_up() -> void:
	if _spell_spawner != null and is_instance_valid(_spell_spawner):
		_spell_spawner.queue_free()
		_spell_spawner = null
	if _magic_visual_adapter != null:
		_magic_visual_adapter.clean_up()
		_magic_visual_adapter = null
	_magic_caster_core = null
