@tool
class_name WeaponGripProfile
extends Resource
## Perfil de empuñadura y orientación de espada por familia de Rig (Editor-First).
## Permite que Durazno (MIXAMO) actúe como referencia principal de AttackPoseProfile
## y que los demás rigs (KENNEY, KAYKIT, FALLBACK) hereden las mismas poses aplicando
## únicamente el offset de socket/mano correspondiente.

const RIG_MIXAMO: String = "MIXAMO"
const RIG_KENNEY: String = "KENNEY"
const RIG_KAYKIT: String = "KAYKIT"
const RIG_FALLBACK: String = "FALLBACK"

@export_enum("MIXAMO", "KENNEY", "KAYKIT", "FALLBACK") var rig_family: String = RIG_MIXAMO:
	set(value):
		rig_family = value
		emit_changed()

@export_group("Hand Socket Offset")
@export var socket_local_position: Vector3 = Vector3.ZERO:
	set(value):
		socket_local_position = value
		emit_changed()
@export var socket_local_rotation_deg: Vector3 = Vector3.ZERO:
	set(value):
		socket_local_rotation_deg = value
		emit_changed()

@export_group("Weapon Model Transform in SwordPivot")
@export var weapon_local_position: Vector3 = Vector3(0.0, 0.04, 0.08):
	set(value):
		weapon_local_position = value
		emit_changed()
@export var weapon_local_rotation_deg: Vector3 = Vector3(65.0, -90.0, 0.0):
	set(value):
		weapon_local_rotation_deg = value
		emit_changed()
@export var weapon_local_scale: Vector3 = Vector3.ONE * 0.0022:
	set(value):
		weapon_local_scale = value
		emit_changed()

@export_group("Sword Pivot & Arm Calibration")
@export var sword_pivot_rest_offset_deg: Vector3 = Vector3.ZERO:
	set(value):
		sword_pivot_rest_offset_deg = value
		emit_changed()
@export var blade_base_local: Vector3 = Vector3(0.0, 0.04, 0.12):
	set(value):
		blade_base_local = value
		emit_changed()
@export var blade_tip_local: Vector3 = Vector3(0.0, 0.35, 1.12):
	set(value):
		blade_tip_local = value
		emit_changed()


static func for_rig(family: String) -> WeaponGripProfile:
	var p := WeaponGripProfile.new()
	match family:
		RIG_MIXAMO:
			p.rig_family = RIG_MIXAMO
			p.resource_name = "WeaponGrip_Mixamo"
			# En Mixamo el hueso mixamorig_RightHand o el driver de brazo coloca la mano frente al cuerpo;
			# la espada Executioner apunta a +X en su propio espacio local, que con rotation_degrees (65, -90, 0)
			# proyecta la hoja de la empuñadura (0, 0.04, 0.08) hacia adelante (+Z) y arriba (+Y).
			p.socket_local_position = Vector3(-0.22, -0.02, 0.08)
			p.socket_local_rotation_deg = Vector3(0.0, 0.0, -45.0)
			p.weapon_local_position = Vector3(0.0, 0.04, 0.08)
			p.weapon_local_rotation_deg = Vector3(65.0, -90.0, 0.0)
			p.weapon_local_scale = Vector3.ONE * 0.0022
			p.sword_pivot_rest_offset_deg = Vector3.ZERO
		RIG_KENNEY:
			p.rig_family = RIG_KENNEY
			p.resource_name = "WeaponGrip_Kenney"
			p.socket_local_position = Vector3(-0.26, -0.02, 0.06)
			p.socket_local_rotation_deg = Vector3(0.0, 0.0, -45.0)
			p.weapon_local_position = Vector3(0.0, 0.04, 0.08)
			p.weapon_local_rotation_deg = Vector3(65.0, -90.0, 0.0)
			p.weapon_local_scale = Vector3.ONE * 0.0022
			p.sword_pivot_rest_offset_deg = Vector3.ZERO
		RIG_KAYKIT:
			p.rig_family = RIG_KAYKIT
			p.resource_name = "WeaponGrip_KayKit"
			p.socket_local_position = Vector3.ZERO
			p.socket_local_rotation_deg = Vector3.ZERO
			p.weapon_local_position = Vector3(0.0, 0.04, 0.08)
			p.weapon_local_rotation_deg = Vector3(65.0, -90.0, 0.0)
			p.weapon_local_scale = Vector3.ONE * 0.0022
			p.sword_pivot_rest_offset_deg = Vector3.ZERO
		_:
			p.rig_family = RIG_FALLBACK
			p.resource_name = "WeaponGrip_Fallback"
			p.socket_local_position = Vector3.ZERO
			p.socket_local_rotation_deg = Vector3.ZERO
			p.weapon_local_position = Vector3(0.0, 0.04, 0.08)
			p.weapon_local_rotation_deg = Vector3(65.0, -90.0, 0.0)
			p.weapon_local_scale = Vector3.ONE * 0.0022
			p.sword_pivot_rest_offset_deg = Vector3.ZERO
	return p
