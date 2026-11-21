@tool
class_name GodotDryGrassPatchMarker
extends Node3D

## Marcador Editor-First para colocar parches circulares de pasto seco en 3D.
## Muestra un gizmo translúcido únicamente en el editor y notifica cambios en vivo a ForestLevel.

const GROUP_NAME: String = "dry_grass_patches"

@export_group("Parche de Pasto Seco")
@export var enabled: bool = true:
	set(value):
		enabled = value
		_update_editor_gizmo()
		_notify_forest_level()

@export_range(0.5, 40.0, 0.25) var radius: float = 5.0:
	set(value):
		radius = maxf(value, 0.1)
		_update_editor_gizmo()
		_notify_forest_level()

@export_range(0.0, 1.0, 0.05) var intensity: float = 1.0:
	set(value):
		intensity = clampf(value, 0.0, 1.0)
		_update_editor_gizmo()
		_notify_forest_level()

@export_range(0.05, 1.0, 0.05) var edge_softness: float = 0.45:
	set(value):
		edge_softness = clampf(value, 0.05, 1.0)
		_notify_forest_level()

@export var show_editor_gizmo: bool = true:
	set(value):
		show_editor_gizmo = value
		_update_editor_gizmo()

var _gizmo_mesh: MeshInstance3D = null


func _enter_tree() -> void:
	if not is_in_group(GROUP_NAME):
		add_to_group(GROUP_NAME)
	set_notify_transform(true)
	_ensure_editor_gizmo()
	_update_editor_gizmo()
	_notify_forest_level()


func _exit_tree() -> void:
	_notify_forest_level()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_notify_forest_level()


## Serializa el estado del marcador al contrato esperado por DryGrassPatchesCore.
func to_patch_dict() -> Dictionary:
	var pos: Vector3 = global_position if is_inside_tree() else position
	var active_radius: float = radius if enabled else 0.0
	return {
		"position_xz": Vector2(pos.x, pos.z),
		"radius": active_radius,
		"intensity": intensity,
		"softness": edge_softness,
	}


func _ensure_editor_gizmo() -> void:
	if not Engine.is_editor_hint():
		return
	if _gizmo_mesh != null and is_instance_valid(_gizmo_mesh):
		return

	_gizmo_mesh = MeshInstance3D.new()
	_gizmo_mesh.name = "_DryGrassGizmoPreview"
	_gizmo_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.04
	disc.radial_segments = 24
	_gizmo_mesh.mesh = disc

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.85, 0.65, 0.18, 0.25)
	_gizmo_mesh.material_override = mat

	add_child(_gizmo_mesh)


func _update_editor_gizmo() -> void:
	if _gizmo_mesh == null or not is_instance_valid(_gizmo_mesh):
		return
	var visible_in_editor: bool = Engine.is_editor_hint() and show_editor_gizmo and enabled
	_gizmo_mesh.visible = visible_in_editor
	_gizmo_mesh.scale = Vector3(radius, 1.0, radius)
	var mat := _gizmo_mesh.material_override as StandardMaterial3D
	if mat != null:
		mat.albedo_color = Color(0.85, 0.65, 0.18, 0.10 + intensity * 0.22)


func _notify_forest_level() -> void:
	if not is_inside_tree():
		return
	var current: Node = get_parent()
	while current != null:
		if current.has_method("sync_dry_grass_patches"):
			current.call_deferred("sync_dry_grass_patches")
			return
		current = current.get_parent()
