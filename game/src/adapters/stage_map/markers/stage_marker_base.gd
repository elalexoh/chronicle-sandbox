@tool
class_name StageMarkerBase
extends Node3D
## Clase base para todos los marcadores editables de Stage.
## En el editor de Godot (Engine.is_editor_hint()) genera una previsualización visual intuitiva
## para el diseñador de niveles mediante un nodo efímero __EditorPreview.
## En tiempo de ejecución (runtime), los helpers se limpian y el Core opera de forma puramente lógica.

const PREVIEW_NODE_NAME: String = "__EditorPreview"
var _editor_helper: Node3D = null


func _ready() -> void:
	if Engine.is_editor_hint():
		_refresh_editor_visual()
	else:
		_cleanup_editor_helpers()


func get_marker_color() -> Color:
	return Color(0.8, 0.8, 0.8, 0.5)


func _refresh_editor_visual() -> void:
	if not Engine.is_editor_hint():
		_cleanup_editor_helpers()
		return

	var existing: Node = get_node_or_null(PREVIEW_NODE_NAME)
	if existing != null and is_instance_valid(existing):
		remove_child(existing)
		existing.queue_free()
	_editor_helper = null

	var preview_node: Node3D = _create_editor_preview_node()
	if preview_node != null:
		preview_node.name = PREVIEW_NODE_NAME
		add_child(preview_node)
		_editor_helper = preview_node
		return

	var mesh: Mesh = _create_helper_mesh()
	if mesh == null:
		_cleanup_editor_helpers()
		return

	var helper_mesh := MeshInstance3D.new()
	helper_mesh.name = PREVIEW_NODE_NAME
	helper_mesh.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = get_marker_color()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	helper_mesh.material_override = mat
	add_child(helper_mesh)
	_editor_helper = helper_mesh


func _cleanup_editor_helpers() -> void:
	if _editor_helper != null and is_instance_valid(_editor_helper):
		_editor_helper.queue_free()
		_editor_helper = null

	var old_helper: Node = get_node_or_null(PREVIEW_NODE_NAME)
	if old_helper != null and is_instance_valid(old_helper):
		old_helper.queue_free()

	var legacy_helper: Node = get_node_or_null("__EditorGizmoHelper")
	if legacy_helper != null and is_instance_valid(legacy_helper):
		legacy_helper.queue_free()


func _create_helper_mesh() -> Mesh:
	return null


func _create_editor_preview_node() -> Node3D:
	return null


static func instantiate_preview_scene(scene_path: String, scale_vec: Vector3 = Vector3.ONE, offset: Vector3 = Vector3.ZERO) -> Node3D:
	if not ResourceLoader.exists(scene_path):
		return null
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		return null
	var instance: Node3D = packed.instantiate() as Node3D
	if instance == null:
		return null
	instance.scale = scale_vec
	instance.position = offset
	return instance
