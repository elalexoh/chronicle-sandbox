@tool
class_name StageMarkerBase
extends Node3D
## Clase base para todos los marcadores editables de Stage.
## En modo editor (`Engine.is_editor_hint()`), genera automáticamente una ayuda visual
## (caja o cilindro translúcido) para facilitar su colocación en la vista 3D.
## En tiempo de ejecución del juego, no añade ningún nodo ni costo de renderizado.

var _editor_helper: MeshInstance3D = null


func _ready() -> void:
	if Engine.is_editor_hint():
		_refresh_editor_visual()


func get_marker_color() -> Color:
	return Color(0.8, 0.8, 0.8, 0.4)


func _refresh_editor_visual() -> void:
	if not Engine.is_editor_hint():
		return

	if _editor_helper != null and is_instance_valid(_editor_helper):
		_editor_helper.queue_free()
		_editor_helper = null

	var mesh_obj: Mesh = _create_helper_mesh()
	if mesh_obj == null:
		return

	_editor_helper = MeshInstance3D.new()
	_editor_helper.name = "__EditorGizmoHelper"
	_editor_helper.mesh = mesh_obj

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = get_marker_color()
	_editor_helper.material_override = mat

	add_child(_editor_helper)


func _create_helper_mesh() -> Mesh:
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 1.0, 1.0)
	return box
