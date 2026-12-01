class_name GodotShopBlacksmithUI
extends Control
## Adaptador UI nítido para Tienda de Consumibles (ShopCore) y Forja (BlacksmithCore).
## Monta su CanvasLayer mediante HudViewportHostHelper fuera del SubViewport de pixelado
## y responde a hooks de acción de DialogueCore ("open_shop", "open_forge").

signal session_opened(mode: int)
signal session_closed()

enum Mode {
	NONE,
	SHOP,
	BLACKSMITH,
}

const ACTION_OPEN_SHOP: String = "open_shop"
const ACTION_OPEN_FORGE: String = "open_forge"

var _shop_core: ShopCore
var _blacksmith_core: BlacksmithCore
var _active_mode: Mode = Mode.NONE
var _stick_nav_y: bool = false

var _hud_layer: CanvasLayer
var _backdrop: ColorRect
var _panel: PanelContainer
var _title_label: Label
var _resources_label: Label
var _member_label: Label
var _list_vbox: VBoxContainer
var _detail_label: Label
var _feedback_label: Label
var _footer_label: Label


func _init() -> void:
	name = "ShopBlacksmithUI"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()


func _ready() -> void:
	_attach_layer()


func _exit_tree() -> void:
	if _hud_layer != null:
		HudViewportHostHelper.detach_hud_layer(_hud_layer)
		_hud_layer = null


func setup(shop_core: ShopCore, blacksmith_core: BlacksmithCore) -> void:
	_shop_core = shop_core
	_blacksmith_core = blacksmith_core
	if _shop_core != null:
		if not _shop_core.catalog_changed.is_connected(_refresh_ui):
			_shop_core.catalog_changed.connect(_refresh_ui)
		if not _shop_core.cursor_changed.is_connected(_on_cursor_changed):
			_shop_core.cursor_changed.connect(_on_cursor_changed)
	if _blacksmith_core != null:
		if not _blacksmith_core.target_member_changed.is_connected(_on_member_changed):
			_blacksmith_core.target_member_changed.connect(_on_member_changed)
		if not _blacksmith_core.cursor_changed.is_connected(_on_cursor_changed):
			_blacksmith_core.cursor_changed.connect(_on_cursor_changed)
	_attach_layer()
	_refresh_ui()


func connect_dialogue_core(dialogue_core: DialogueCore) -> void:
	if dialogue_core == null:
		return
	if not dialogue_core.action_triggered.is_connected(handle_dialogue_action):
		dialogue_core.action_triggered.connect(handle_dialogue_action)


func handle_dialogue_action(action_id: String, payload: Dictionary = {}) -> bool:
	match action_id:
		ACTION_OPEN_SHOP:
			return open_shop(payload)
		ACTION_OPEN_FORGE:
			return open_forge(payload)
		_:
			return false


func open_shop(_payload: Dictionary = {}) -> bool:
	if _shop_core == null:
		return false
	_active_mode = Mode.SHOP
	_attach_layer()
	if _hud_layer != null:
		_hud_layer.visible = true
	_set_feedback("Selecciona un objeto para comprar.")
	_refresh_ui()
	session_opened.emit(_active_mode)
	return true


func open_forge(_payload: Dictionary = {}) -> bool:
	if _blacksmith_core == null:
		return false
	_active_mode = Mode.BLACKSMITH
	_attach_layer()
	if _hud_layer != null:
		_hud_layer.visible = true
	_set_feedback("Elige personaje [Q/E o L/R] y equipo a forjar.")
	_refresh_ui()
	session_opened.emit(_active_mode)
	return true


func close() -> void:
	if _active_mode == Mode.NONE:
		return
	_active_mode = Mode.NONE
	_stick_nav_y = false
	if _hud_layer != null:
		_hud_layer.visible = false
	session_closed.emit()


func is_open() -> bool:
	return _active_mode != Mode.NONE


func get_active_mode() -> Mode:
	return _active_mode


func get_hud_layer() -> CanvasLayer:
	return _hud_layer


func handle_input(event: InputEvent) -> bool:
	if not is_open():
		return false

	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP:
				_move_cursor(-1)
			JOY_BUTTON_DPAD_DOWN:
				_move_cursor(1)
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT:
				_toggle_member_if_blacksmith()
			JOY_BUTTON_B:
				_confirm_selection()
			JOY_BUTTON_A:
				close()
		return true

	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_Y:
		if event.axis_value >= 0.55 and not _stick_nav_y:
			_stick_nav_y = true
			_move_cursor(1)
		elif event.axis_value <= -0.55 and not _stick_nav_y:
			_stick_nav_y = true
			_move_cursor(-1)
		elif absf(event.axis_value) <= 0.25:
			_stick_nav_y = false
		return true

	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP, KEY_W:
				_move_cursor(-1)
			KEY_DOWN, KEY_S:
				_move_cursor(1)
			KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D, KEY_Q, KEY_TAB:
				_toggle_member_if_blacksmith()
			KEY_E, KEY_J, KEY_ENTER, KEY_KP_ENTER:
				_confirm_selection()
			KEY_ESCAPE:
				close()
		return true

	return false


func _attach_layer() -> void:
	if _hud_layer == null or get_parent() == null:
		return
	HudViewportHostHelper.attach_hud_layer(self, _hud_layer)


func _build_ui() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "ShopBlacksmithCanvasLayer"
	_hud_layer.layer = 65
	_hud_layer.visible = false

	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.04, 0.1, 0.62)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_layer.add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_layer.add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(680, 400)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.28, 0.96)
	style.border_color = Color(0.78, 0.85, 0.98, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	_panel.add_child(root_vbox)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 20)
	_title_label.modulate = Color(1.0, 0.92, 0.55, 1.0)
	root_vbox.add_child(_title_label)

	_resources_label = Label.new()
	_resources_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_resources_label.modulate = Color(0.82, 0.95, 1.0, 1.0)
	root_vbox.add_child(_resources_label)

	_member_label = Label.new()
	_member_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_member_label.modulate = Color(0.65, 1.0, 0.72, 1.0)
	root_vbox.add_child(_member_label)

	root_vbox.add_child(HSeparator.new())

	_list_vbox = VBoxContainer.new()
	_list_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 6)
	root_vbox.add_child(_list_vbox)

	root_vbox.add_child(HSeparator.new())

	_detail_label = Label.new()
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_vbox.add_child(_detail_label)

	_feedback_label = Label.new()
	_feedback_label.modulate = Color(1.0, 0.88, 0.45, 1.0)
	root_vbox.add_child(_feedback_label)

	_footer_label = Label.new()
	_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_label.modulate = Color(0.75, 0.8, 0.9, 1.0)
	root_vbox.add_child(_footer_label)


func _move_cursor(step_dir: int) -> void:
	if _active_mode == Mode.SHOP and _shop_core != null:
		_shop_core.move_cursor(step_dir)
	elif _active_mode == Mode.BLACKSMITH and _blacksmith_core != null:
		_blacksmith_core.move_cursor(step_dir)


func _toggle_member_if_blacksmith() -> void:
	if _active_mode == Mode.BLACKSMITH and _blacksmith_core != null:
		_blacksmith_core.toggle_target_member()


func _confirm_selection() -> void:
	if _active_mode == Mode.SHOP and _shop_core != null:
		var item: Dictionary = _shop_core.get_selected_item()
		if item.is_empty():
			return
		var item_id: String = str(item.get("id", ""))
		var res: Dictionary = _shop_core.buy_item(item_id, 1)
		if bool(res.get("ok", false)):
			_set_feedback("¡Comprado: %s (-%d Gil)!" % [str(item.get("display_name", item_id)), int(res.get("total_cost", 0))])
		else:
			_set_feedback(_format_failure_reason(str(res.get("reason", ""))))
		_refresh_ui()
	elif _active_mode == Mode.BLACKSMITH and _blacksmith_core != null:
		var recipe: Dictionary = _blacksmith_core.get_selected_recipe()
		if recipe.is_empty():
			return
		var equip_id: String = str(recipe.get("equip_id", ""))
		var item_data: Dictionary = recipe.get("item_data", {})
		var disp_name: String = str(item_data.get("display_name", equip_id))
		var member_id: String = _blacksmith_core.get_target_member_id()
		if _blacksmith_core.is_owned_by_member(equip_id, member_id):
			var eq_res: Dictionary = _blacksmith_core.equip_owned(equip_id, member_id)
			if bool(eq_res.get("ok", false)):
				_set_feedback("Equipado: %s en %s." % [disp_name, _format_member_name(member_id)])
			else:
				_set_feedback(_format_failure_reason(str(eq_res.get("reason", ""))))
		else:
			var res: Dictionary = _blacksmith_core.craft_and_equip(equip_id, member_id, true)
			if bool(res.get("ok", false)):
				_set_feedback("¡Forjado y equipado: %s para %s!" % [disp_name, _format_member_name(member_id)])
			else:
				_set_feedback(_format_failure_reason(str(res.get("reason", ""))))
		_refresh_ui()


func _on_cursor_changed(_idx: int) -> void:
	_refresh_ui()


func _on_member_changed(_member_id: String) -> void:
	_refresh_ui()


func _set_feedback(msg: String) -> void:
	if _feedback_label != null:
		_feedback_label.text = msg


func _refresh_ui() -> void:
	if _list_vbox == null or _active_mode == Mode.NONE:
		return

	for child in _list_vbox.get_children():
		_list_vbox.remove_child(child)
		child.queue_free()

	var inv: InventoryCore = _shop_core.get_inventory() if _active_mode == Mode.SHOP and _shop_core != null else (_blacksmith_core.get_inventory() if _blacksmith_core != null else null)
	if inv != null:
		var gil: int = inv.get_gil()
		var brz: int = inv.get_item_count(LootDropConfig.ITEM_BRONZE_SHARD)
		var cry: int = inv.get_item_count(LootDropConfig.ITEM_CRYSTAL_ORE)
		_resources_label.text = "Guiles: %d G  |  Esquirla Bronce: %d  |  Mineral Cristal: %d" % [gil, brz, cry]
	else:
		_resources_label.text = "Guiles: 0 G"

	if _active_mode == Mode.SHOP and _shop_core != null:
		_title_label.text = "TIENDA DE CONSUMIBLES"
		_member_label.visible = false
		var catalog: Array[Dictionary] = _shop_core.get_catalog()
		var cursor: int = _shop_core.get_cursor_index()
		for i in range(catalog.size()):
			var entry: Dictionary = catalog[i]
			var prefix: String = "▶ " if i == cursor else "   "
			var stock: int = int(entry.get("stock", -1))
			var stock_txt: String = "∞" if stock < 0 else str(stock)
			var owned: int = inv.get_item_count(str(entry.get("id", ""))) if inv != null else 0
			var lbl := Label.new()
			lbl.text = "%s%s — %d G  [Stock: %s | En bolsa: %d]" % [
				prefix,
				str(entry.get("display_name", "")),
				int(entry.get("price_gil", 0)),
				stock_txt,
				owned,
			]
			lbl.modulate = Color(1.0, 0.95, 0.5, 1.0) if i == cursor else Color(0.92, 0.94, 1.0, 1.0)
			_list_vbox.add_child(lbl)

		var sel: Dictionary = _shop_core.get_selected_item()
		_detail_label.text = str(sel.get("description", ""))
		_footer_label.text = "[W/S] Navegar  |  [Enter/E] Comprar  |  [Esc] Cerrar"

	elif _active_mode == Mode.BLACKSMITH and _blacksmith_core != null:
		_title_label.text = "FORJA DEL HERRERO"
		var member_id: String = _blacksmith_core.get_target_member_id()
		_member_label.visible = true
		_member_label.text = "Destinatario: ◀ %s ▶  ([Q/E] o [L/R] cambiar)" % _format_member_name(member_id)

		var recipes: Array[Dictionary] = _blacksmith_core.get_recipes()
		var cursor: int = _blacksmith_core.get_cursor_index()
		for i in range(recipes.size()):
			var rec: Dictionary = recipes[i]
			var equip_id: String = str(rec.get("equip_id", ""))
			var item_data: Dictionary = rec.get("item_data", {})
			var prefix: String = "▶ " if i == cursor else "   "
			var status_txt: String = ""
			if _blacksmith_core.is_equipped_by_member(equip_id, member_id):
				status_txt = "[EQUIPADO]"
			elif _blacksmith_core.is_owned_by_member(equip_id, member_id):
				status_txt = "[POSEÍDO - Equipar]"
			else:
				status_txt = "%d G | %s" % [int(rec.get("price_gil", 0)), _format_materials(rec.get("materials", {}))]
			var lbl := Label.new()
			lbl.text = "%s%s — %s" % [prefix, str(item_data.get("display_name", equip_id)), status_txt]
			lbl.modulate = Color(1.0, 0.95, 0.5, 1.0) if i == cursor else Color(0.92, 0.94, 1.0, 1.0)
			_list_vbox.add_child(lbl)

		var sel_rec: Dictionary = _blacksmith_core.get_selected_recipe()
		var sel_data: Dictionary = sel_rec.get("item_data", {})
		_detail_label.text = str(sel_data.get("description", ""))
		_footer_label.text = "[W/S] Navegar  |  [Q/E] Personaje  |  [Enter] Forjar/Equipar  |  [Esc] Cerrar"


func _format_materials(materials: Dictionary) -> String:
	var parts: Array[String] = []
	for mat_id_var in materials.keys():
		var mat_id: String = str(mat_id_var)
		var qty: int = int(materials[mat_id_var])
		var short_name: String = mat_id.replace("_", " ").capitalize()
		if mat_id == LootDropConfig.ITEM_BRONZE_SHARD:
			short_name = "Fragmento de Bronce"
		elif mat_id == LootDropConfig.ITEM_CRYSTAL_ORE:
			short_name = "Mineral de Cristal"
		parts.append("%dx %s" % [qty, short_name])
	return ", ".join(parts)


func _format_member_name(member_id: String) -> String:
	var profile: Dictionary = PlayerSessionCore.get_poc_character_profile(member_id)
	return str(profile.get("name", member_id))


func _format_failure_reason(reason: String) -> String:
	match reason:
		ShopCore.REASON_INSUFFICIENT_GIL, BlacksmithCore.REASON_INSUFFICIENT_GIL:
			return "No tienes suficientes Guiles."
		ShopCore.REASON_OUT_OF_STOCK:
			return "Artículo agotado."
		ShopCore.REASON_BAG_FULL:
			return "La bolsa está llena para este objeto."
		BlacksmithCore.REASON_INSUFFICIENT_MATERIALS:
			return "Faltan materiales de forja."
		BlacksmithCore.REASON_ALREADY_OWNED:
			return "Este personaje ya posee el equipo."
		_:
			return "Operación no disponible (%s)." % reason
