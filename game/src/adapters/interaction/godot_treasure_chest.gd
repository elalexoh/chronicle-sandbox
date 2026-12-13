@tool
class_name GodotTreasureChest
extends Node3D
## Adaptador Editor-First (@tool) para cofre reutilizable de zona oculta.
## Reutiliza `chest_ffcc.glb`, muestra prompt dinámico e ingresa la recompensa (ej. Poción) en InventoryCore.

signal chest_opened(chest_id: String, item_id: String, amount: int)

@export_group("Cofre y Recompensa")
@export var chest_id: String = "hidden_potion_chest"
@export var reward_title: String = "Poción":
	set(v):
		reward_title = v
		if is_inside_tree():
			_refresh_label()

@export var reward_category: String = LootDropConfig.CATEGORY_CONSUMABLE
@export var reward_item_id: String = LootDropConfig.ITEM_POTION
@export_range(1, 99, 1) var reward_amount: int = 1

@export_group("Interacción")
@export_range(0.8, 4.0, 0.05) var interact_radius: float = 1.65
@export var label_offset_y: float = 1.35:
	set(v):
		label_offset_y = v
		if _prompt_label != null:
			_prompt_label.position = Vector3(0.0, label_offset_y, 0.0)

var _core: TreasureChestCore
var _visual_pivot: Node3D
var _prompt_label: Label3D
var _is_player_near: bool = false
var _inventory_full_notice: bool = false
var _cached_player: GodotPlayerController
var _cached_bootstrap: GodotLevelGameplayBootstrap


func _ready() -> void:
	_ensure_nodes()
	_rebuild_core()
	_refresh_label()


func _rebuild_core() -> void:
	_core = TreasureChestCore.new(chest_id, reward_category, reward_item_id, reward_amount)


func get_core() -> TreasureChestCore:
	if _core == null:
		_rebuild_core()
	return _core


func _ensure_nodes() -> void:
	_visual_pivot = get_node_or_null("VisualPivot") as Node3D
	if _visual_pivot == null:
		_visual_pivot = Node3D.new()
		_visual_pivot.name = "VisualPivot"
		add_child(_visual_pivot)

	_prompt_label = get_node_or_null("PromptLabel") as Label3D
	if _prompt_label == null:
		_prompt_label = Label3D.new()
		_prompt_label.name = "PromptLabel"
		_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_prompt_label.no_depth_test = true
		_prompt_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_prompt_label.pixel_size = 0.005
		_prompt_label.font_size = 24
		_prompt_label.outline_size = 6
		add_child(_prompt_label)
	_prompt_label.position = Vector3(0.0, label_offset_y, 0.0)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var player: GodotPlayerController = _resolve_player()
	if player == null:
		_is_player_near = false
		return
	var dist_xz: float = Vector2(
		player.global_position.x - global_position.x,
		player.global_position.z - global_position.z
	).length()
	var near_now: bool = dist_xz <= interact_radius and absf(player.global_position.y - global_position.y) <= 1.8
	if near_now != _is_player_near:
		_is_player_near = near_now
		if not _is_player_near:
			_inventory_full_notice = false
		_refresh_label()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not _is_player_near:
		return
	if _core != null and _core.is_opened():
		return
	var triggered: bool = false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			triggered = true
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_Y:
			triggered = true
	if triggered:
		if try_open_chest():
			get_viewport().set_input_as_handled()


func try_open_chest() -> bool:
	var core: TreasureChestCore = get_core()
	var inventory: InventoryCore = _resolve_inventory()
	var res: Dictionary = core.try_open(inventory)
	if bool(res.get("opened", false)):
		_inventory_full_notice = false
		_play_open_juice()
		var bootstrap: GodotLevelGameplayBootstrap = _resolve_bootstrap()
		if bootstrap != null:
			bootstrap.play_sfx("sfx_loot_pickup")
		_refresh_label()
		chest_opened.emit(chest_id, reward_item_id, reward_amount)
		return true
	if bool(res.get("inventory_full", false)):
		_inventory_full_notice = true
		_refresh_label()
		return true
	return false


func _play_open_juice() -> void:
	if _visual_pivot == null or not is_inside_tree():
		return
	var tw: Tween = create_tween()
	_visual_pivot.scale = Vector3(1.18, 0.84, 1.18)
	tw.tween_property(_visual_pivot, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh_label() -> void:
	if _prompt_label == null:
		return
	if _core != null and _core.is_opened():
		_prompt_label.text = "Cofre [ABIERTO]\n+%d %s" % [reward_amount, reward_title]
		_prompt_label.modulate = Color(0.65, 0.88, 0.96, 1.0)
		_prompt_label.visible = true
		return
	if _inventory_full_notice:
		_prompt_label.text = "Inventario lleno"
		_prompt_label.modulate = Color(1.0, 0.45, 0.40, 1.0)
		_prompt_label.visible = true
		return
	if Engine.is_editor_hint() or _is_player_near:
		var prompt: String = InputDeviceCore.get_shared().format_action_prompt("interact", "ABRIR")
		_prompt_label.text = "Cofre (%s)\n(%s)" % [reward_title, prompt]
		_prompt_label.modulate = Color(0.45, 1.0, 0.55, 1.0)
		_prompt_label.visible = true
	else:
		_prompt_label.visible = false


func _resolve_inventory() -> InventoryCore:
	var bootstrap: GodotLevelGameplayBootstrap = _resolve_bootstrap()
	if bootstrap != null:
		var inv: InventoryCore = bootstrap.get("_inventory_core") as InventoryCore
		if inv != null:
			return inv
	if is_inside_tree():
		var tree: SceneTree = get_tree()
		if tree != null and tree.current_scene != null:
			var level_inv: InventoryCore = tree.current_scene.get("_inventory_core") as InventoryCore
			if level_inv != null:
				return level_inv
	return null


func _resolve_player() -> GodotPlayerController:
	if _cached_player != null and is_instance_valid(_cached_player):
		return _cached_player
	if not is_inside_tree():
		return null
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	for p in tree.get_nodes_in_group("player"):
		if p is GodotPlayerController:
			_cached_player = p as GodotPlayerController
			return _cached_player
	_cached_player = _find_player_recursive(tree.current_scene)
	return _cached_player


func _find_player_recursive(root: Node) -> GodotPlayerController:
	if root == null:
		return null
	if root is GodotPlayerController:
		return root as GodotPlayerController
	for child in root.get_children():
		var found: GodotPlayerController = _find_player_recursive(child)
		if found != null:
			return found
	return null


func _resolve_bootstrap() -> GodotLevelGameplayBootstrap:
	if _cached_bootstrap != null and is_instance_valid(_cached_bootstrap):
		return _cached_bootstrap
	if not is_inside_tree():
		return null
	var tree: SceneTree = get_tree()
	if tree == null or tree.current_scene == null:
		return null
	_cached_bootstrap = _find_bootstrap_recursive(tree.current_scene)
	return _cached_bootstrap


func _find_bootstrap_recursive(root: Node) -> GodotLevelGameplayBootstrap:
	if root == null:
		return null
	if root is GodotLevelGameplayBootstrap:
		return root as GodotLevelGameplayBootstrap
	for child in root.get_children():
		var found: GodotLevelGameplayBootstrap = _find_bootstrap_recursive(child)
		if found != null:
			return found
	return null
