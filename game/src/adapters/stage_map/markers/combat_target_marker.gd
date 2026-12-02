@tool
class_name CombatTargetMarker
extends StageMarkerBase
## Marcador de objetivo de combate o enemigo en el mapa.

@export var target_id: String = ""
@export var display_name: String = "Enemigo"
@export var max_hp: int = 100
@export var defense: int = 0
@export var is_immortal: bool = false
@export var is_stationary: bool = false
@export_range(0.0, 3.0, 0.05) var knockback_multiplier: float = 1.0:
	set(val):
		knockback_multiplier = clampf(val, 0.0, 3.0)

@export_range(0.10, 0.98, 0.02) var knockback_damping: float = 0.80:
	set(val):
		knockback_damping = clampf(val, 0.10, 0.98)

@export var respawn_seconds: float = 3.0
@export_enum("NONE", "GOBLIN_MELEE", "GOBLIN_MAGE", "SHIELD_SKELETON") var archetype_id: String = "NONE"
@export_enum("AUTO", "ORC", "ORC_LARGE", "DUMMY", "CHEST") var model_kind: String = "AUTO":
	set(val):
		model_kind = val
		_refresh_editor_visual()


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		notify_property_list_changed()


func get_marker_color() -> Color:
	if model_kind == "CHEST":
		return Color(0.9, 0.7, 0.2, 0.6)
	if model_kind == "DUMMY" or is_immortal:
		return Color(0.65, 0.55, 0.45, 0.6)
	if model_kind == "ORC_LARGE":
		return Color(0.85, 0.2, 0.2, 0.6)
	return Color(0.3, 0.75, 0.35, 0.6)


func _create_helper_mesh() -> Mesh:
	if model_kind == "CHEST":
		var box := BoxMesh.new()
		box.size = Vector3(0.9, 0.7, 0.7)
		if _editor_helper != null:
			_editor_helper.position = Vector3(0.0, 0.35, 0.0)
		return box

	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.4
	cylinder.bottom_radius = 0.4
	cylinder.height = 1.4
	if _editor_helper != null:
		_editor_helper.position = Vector3(0.0, 0.7, 0.0)
	return cylinder


func to_dict() -> Dictionary:
	var effective_id: String = target_id.strip_edges()
	if effective_id.is_empty():
		effective_id = String(name).to_snake_case()
	return {
		"id": effective_id,
		"display_name": display_name,
		"max_hp": max_hp,
		"defense": defense,
		"is_immortal": is_immortal,
		"is_stationary": is_stationary,
		"knockback_multiplier": knockback_multiplier,
		"knockback_damping": knockback_damping,
		"position": position,
		"respawn_seconds": respawn_seconds,
		"archetype_id": "" if archetype_id == "NONE" else archetype_id,
		"model_kind": model_kind,
	}


func _create_editor_preview_node() -> Node3D:
	var scene_path: String = "res://assets/models/kenney_dungeon/character-orc.glb"
	var scale_vec: Vector3 = Vector3.ONE
	if archetype_id == "SHIELD_SKELETON":
		scene_path = "res://assets/models/characters/kaykit_skeleton_warrior.glb"
	elif archetype_id == "GOBLIN_MELEE" or archetype_id == "GOBLIN_MAGE":
		scene_path = "res://assets/models/kenney_dungeon/character-orc.glb"
	else:
		match model_kind:
			"DUMMY":
				scene_path = "res://assets/models/props/kaykit_barrel_dummy.glb"
			"CHEST":
				scene_path = "res://assets/models/kenney_dungeon/chest.glb"
			"ORC_LARGE":
				scene_path = "res://assets/models/kenney_dungeon/character-orc.glb"
				scale_vec = Vector3(1.35, 1.35, 1.35)
			_:
				scene_path = "res://assets/models/kenney_dungeon/character-orc.glb"
	return instantiate_preview_scene(scene_path, scale_vec)
