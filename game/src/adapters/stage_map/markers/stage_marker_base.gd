@tool
class_name StageMarkerBase
extends Node3D
## Clase base para todos los marcadores editables de Stage.
## En el editor de Godot (Engine.is_editor_hint()) genera una previsualización visual intuitiva
## para el diseñador de niveles mediante un nodo efímero __EditorPreview.
## En tiempo de ejecución (runtime), los helpers se limpian y el Core opera de forma puramente lógica.

const PREVIEW_NODE_NAME: String = "__EditorPreview"
var _editor_helper: MeshInstance3D = null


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

	if _editor_helper == null or not is_instance_valid(_editor_helper):
		_editor_helper = get_node_or_null(PREVIEW_NODE_NAME) as MeshInstance3D
		if _editor_helper == null:
			_editor_helper = MeshInstance3D.new()
			_editor_helper.name = PREVIEW_NODE_NAME
			add_child(_editor_helper)

	var mesh: Mesh = _create_helper_mesh()
	if mesh == null:
		_cleanup_editor_helpers()
		return

	_editor_helper.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = get_marker_color()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_editor_helper.material_override = mat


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
