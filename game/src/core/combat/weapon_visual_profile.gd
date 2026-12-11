@tool
class_name WeaponVisualProfile
extends Resource
## Perfil modular de arma y moveset de animaciones (Editor-First).
## Permite definir la malla del arma, el hueso de anclaje (BoneAttachment3D),
## el offset fijo de empuñadura y el mapa de clips por estado visual sin tocar código.

const BONE_RIGHT_HAND: StringName = &"mixamorig_RightHand"
const BONE_LEFT_HAND: StringName = &"mixamorig_LeftHand"
const DEFAULT_SWORD_SCENE_PATH: String = "res://assets/models/weapon/Executioner/1C.WEP.gltf"
const DEFAULT_SWORD_PROFILE_PATH: String = "res://assets/resources/combat/executioner_sword_profile.tres"
const DEFAULT_FAE_DAGGERS_SCENE_PATH: String = "res://assets/models/weapon/Daggers/dagger_fae.glb"
const DEFAULT_FAE_DAGGERS_PROFILE_PATH: String = "res://assets/resources/combat/fae_daggers_profile.tres"

@export var weapon_id: String = "executioner_sword":
	set(value):
		weapon_id = value
		emit_changed()

@export var weapon_scene: PackedScene = null:
	set(value):
		weapon_scene = value
		emit_changed()

@export_enum("mixamorig_RightHand", "mixamorig_LeftHand") var attach_bone_name: String = "mixamorig_RightHand":
	set(value):
		attach_bone_name = value
		emit_changed()

@export_group("Hand Grip Offset (BoneAttachment3D)")
@export var grip_local_position: Vector3 = Vector3.ZERO:
	set(value):
		grip_local_position = value
		emit_changed()

@export var grip_local_rotation_deg: Vector3 = Vector3(0.0, 90.0, -20.0):
	set(value):
		grip_local_rotation_deg = value
		emit_changed()

@export var grip_local_scale: Vector3 = Vector3.ONE * 0.0022:
	set(value):
		grip_local_scale = value
		emit_changed()

@export_group("Dual Wield (Offhand)")
@export var dual_wield: bool = false:
	set(value):
		dual_wield = value
		emit_changed()

@export var offhand_weapon_scene: PackedScene = null:
	set(value):
		offhand_weapon_scene = value
		emit_changed()

@export_enum("mixamorig_LeftHand", "mixamorig_RightHand") var offhand_attach_bone_name: String = "mixamorig_LeftHand":
	set(value):
		offhand_attach_bone_name = value
		emit_changed()

@export var offhand_grip_local_position: Vector3 = Vector3.ZERO:
	set(value):
		offhand_grip_local_position = value
		emit_changed()

@export var offhand_grip_local_rotation_deg: Vector3 = Vector3.ZERO:
	set(value):
		offhand_grip_local_rotation_deg = value
		emit_changed()

@export var offhand_grip_local_scale: Vector3 = Vector3.ONE:
	set(value):
		offhand_grip_local_scale = value
		emit_changed()

@export_group("Trail & Impact VFX")
@export var use_directional_arc_trail: bool = false:
	set(value):
		use_directional_arc_trail = value
		emit_changed()

@export var enable_ground_impact_vfx: bool = true:
	set(value):
		enable_ground_impact_vfx = value
		emit_changed()

@export_group("Moveset Animation Clips")
## Mapa opcional { estado_visual: "NombreClip" | ["ClipA", "ClipB"] }.
## Los estados no definidos usan los clips por defecto del adaptador.
@export var moveset_clips: Dictionary = {}:
	set(value):
		moveset_clips = value
		emit_changed()


func get_clip_candidates(state_name: String) -> Array[String]:
	var result: Array[String] = []
	if not moveset_clips.has(state_name):
		return result
	var entry: Variant = moveset_clips[state_name]
	if entry is String or entry is StringName:
		var s := String(entry)
		if s != "":
			result.append(s)
	elif entry is Array:
		for item in entry:
			var s := String(item)
			if s != "":
				result.append(s)
	return result


static func create_default_sword() -> WeaponVisualProfile:
	if ResourceLoader.exists(DEFAULT_SWORD_PROFILE_PATH):
		var loaded := load(DEFAULT_SWORD_PROFILE_PATH) as WeaponVisualProfile
		if loaded != null:
			return loaded
	var profile := WeaponVisualProfile.new()
	profile.resource_name = "WeaponVisual_ExecutionerSword"
	profile.weapon_id = "executioner_sword"
	profile.attach_bone_name = String(BONE_RIGHT_HAND)
	profile.grip_local_position = Vector3(0.0, 0.07, 0.0)
	profile.grip_local_rotation_deg = Vector3(0.0, 90.0, -20.0)
	profile.grip_local_scale = Vector3.ONE * 0.0022
	if ResourceLoader.exists(DEFAULT_SWORD_SCENE_PATH):
		profile.weapon_scene = load(DEFAULT_SWORD_SCENE_PATH) as PackedScene
	return profile


static func create_default_fae_daggers() -> WeaponVisualProfile:
	if ResourceLoader.exists(DEFAULT_FAE_DAGGERS_PROFILE_PATH):
		var loaded := load(DEFAULT_FAE_DAGGERS_PROFILE_PATH) as WeaponVisualProfile
		if loaded != null:
			return loaded
	var profile := WeaponVisualProfile.new()
	profile.resource_name = "WeaponVisual_FaeDaggers"
	profile.weapon_id = "fae_daggers"
	profile.attach_bone_name = String(BONE_RIGHT_HAND)
	profile.grip_local_position = Vector3(-0.0192, 0.0959, 0.0139)
	profile.grip_local_rotation_deg = Vector3(38.95, -92.88, -6.29)
	profile.grip_local_scale = Vector3.ONE
	profile.dual_wield = true
	profile.offhand_attach_bone_name = String(BONE_LEFT_HAND)
	profile.offhand_grip_local_position = Vector3(0.0150, 0.1062, 0.0161)
	profile.offhand_grip_local_rotation_deg = Vector3(36.55, 82.80, 16.85)
	profile.offhand_grip_local_scale = Vector3.ONE
	profile.use_directional_arc_trail = true
	profile.enable_ground_impact_vfx = false
	if ResourceLoader.exists(DEFAULT_FAE_DAGGERS_SCENE_PATH):
		profile.weapon_scene = load(DEFAULT_FAE_DAGGERS_SCENE_PATH) as PackedScene
	return profile


static func create_default_for_model(model_path: String) -> WeaponVisualProfile:
	if model_path.to_lower().contains("durazno"):
		return create_default_fae_daggers()
	return create_default_sword()
