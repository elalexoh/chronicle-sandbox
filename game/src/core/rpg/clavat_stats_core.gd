class_name ClavatStatsCore
extends RefCounted
## Motor puro de estadísticas RPG y equipamiento activo de la tribu Clavat (FFCC: Ring of Fates).
## Calcula HP, SP, ATK, DEF, MAG y emite el perfil visual 3D a CharacterVisualPort al cambiar de equipo.

const TRIBE_NAME: String = "Clavat"
const TRIBE_PASSIVE: String = "Maestría en Espada/Escudo y Canalización Equilibrada"

var _level: int = 1
var _base_max_hp: int = 120
var _base_max_sp: int = 100
var _base_atk: int = 14
var _base_def: int = 8
var _base_mag: int = 12

var _current_hp: int = 120
var _current_sp: int = 100

var _equipped_weapon_id: String = ClavatEquipmentCatalog.WEAPON_BRONZE_SWORD
var _equipped_shield_id: String = ClavatEquipmentCatalog.SHIELD_WOODEN_BUCKLER
var _equipped_armor_id: String = ClavatEquipmentCatalog.ARMOR_TRAVELER_TUNIC
var _visual_port: CharacterVisualPort


func _init(visual_port: CharacterVisualPort = null) -> void:
	_visual_port = visual_port
	_current_hp = get_max_hp()
	_current_sp = get_max_sp()
	_notify_visual_port()


func set_visual_port(visual_port: CharacterVisualPort) -> void:
	_visual_port = visual_port
	_notify_visual_port()


func get_level() -> int:
	return _level


func get_max_hp() -> int:
	var w: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_weapon_id)
	var s: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_shield_id)
	var a: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_armor_id)
	return _base_max_hp + int(w.get("hp_bonus", 0)) + int(s.get("hp_bonus", 0)) + int(a.get("hp_bonus", 0))


func get_current_hp() -> int:
	return _current_hp


func get_max_sp() -> int:
	return _base_max_sp


func get_current_sp() -> int:
	return _current_sp


func get_total_atk() -> int:
	var w: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_weapon_id)
	var s: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_shield_id)
	var a: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_armor_id)
	return _base_atk + int(w.get("atk_bonus", 0)) + int(s.get("atk_bonus", 0)) + int(a.get("atk_bonus", 0))


func get_total_def() -> int:
	var w: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_weapon_id)
	var s: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_shield_id)
	var a: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_armor_id)
	return _base_def + int(w.get("def_bonus", 0)) + int(s.get("def_bonus", 0)) + int(a.get("def_bonus", 0))


func get_total_mag() -> int:
	var w: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_weapon_id)
	var s: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_shield_id)
	var a: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_armor_id)
	return _base_mag + int(w.get("mag_bonus", 0)) + int(s.get("mag_bonus", 0)) + int(a.get("mag_bonus", 0))


func get_bonus_melee_damage() -> int:
	return maxi(0, get_total_atk() - _base_atk)


func get_bonus_magic_damage() -> int:
	return maxi(0, get_total_mag() - _base_mag)


func equip_item(equip_id: String) -> bool:
	var data: Dictionary = ClavatEquipmentCatalog.get_item_data(equip_id)
	if str(data.get("id", "")) != equip_id:
		return false

	var slot: String = str(data.get("slot", ""))
	match slot:
		ClavatEquipmentCatalog.SLOT_WEAPON:
			_equipped_weapon_id = equip_id
		ClavatEquipmentCatalog.SLOT_SHIELD:
			_equipped_shield_id = equip_id
		ClavatEquipmentCatalog.SLOT_ARMOR:
			var old_max: int = get_max_hp()
			_equipped_armor_id = equip_id
			var new_max: int = get_max_hp()
			if new_max > old_max:
				_current_hp += (new_max - old_max)
			_current_hp = clampi(_current_hp, 1, new_max)
		_:
			return false

	_notify_visual_port()
	return true


func is_item_equipped(equip_id: String) -> bool:
	return (
		_equipped_weapon_id == equip_id
		or _equipped_shield_id == equip_id
		or _equipped_armor_id == equip_id
	)


func get_equipped_weapon_id() -> String:
	return _equipped_weapon_id


func get_equipped_shield_id() -> String:
	return _equipped_shield_id


func get_equipped_armor_id() -> String:
	return _equipped_armor_id


func heal_hp(amount: int) -> int:
	if amount <= 0:
		return 0
	var before: int = _current_hp
	_current_hp = clampi(_current_hp + amount, 0, get_max_hp())
	return _current_hp - before


func is_alive() -> bool:
	return _current_hp > 0


func reset_full_hp() -> void:
	_current_hp = get_max_hp()


func take_damage(raw_damage: int, allow_lethal: bool = false) -> int:
	if raw_damage <= 0:
		return 0
	var mitigated: int = maxi(1, raw_damage - int(get_total_def() / 3))
	var min_hp: int = 0 if allow_lethal else 1
	_current_hp = clampi(_current_hp - mitigated, min_hp, get_max_hp())
	return mitigated


func build_visual_profile() -> Dictionary:
	var w: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_weapon_id)
	var s: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_shield_id)
	var a: Dictionary = ClavatEquipmentCatalog.get_item_data(_equipped_armor_id)
	return {
		"weapon_id": _equipped_weapon_id,
		"shield_id": _equipped_shield_id,
		"armor_id": _equipped_armor_id,
		"blade_color": w.get("blade_color", Color(0.84, 0.68, 0.45, 1.0)),
		"guard_color": w.get("guard_color", Color(0.85, 0.72, 0.24, 1.0)),
		"blade_scale": w.get("blade_scale", Vector3.ONE),
		"shield_color": s.get("shield_color", Color(0.28, 0.45, 0.78, 1.0)),
		"shield_scale": s.get("shield_scale", Vector3.ONE),
		"show_helm": bool(a.get("show_helm", false)),
		"helm_color": a.get("helm_color", Color(0.95, 0.82, 0.28, 1.0))
	}


func _notify_visual_port() -> void:
	if _visual_port != null:
		_visual_port.apply_equipment_visuals(build_visual_profile())
