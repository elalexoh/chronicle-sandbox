@tool
class_name PlayerSpawnMarker
extends StageMarkerBase
## Marcador de punto de aparición del jugador.
## `spawn_kind` define si es el spawn de entrada (Norte anterior -> Sur actual) o de retorno (Sur posterior -> Norte actual).

@export_enum("ENTRY", "RETURN") var spawn_kind: String = "ENTRY":
	set(val):
		spawn_kind = val
		_refresh_editor_visual()


func get_marker_color() -> Color:
	return Color(0.2, 0.85, 0.35, 0.6) if spawn_kind == "ENTRY" else Color(0.95, 0.65, 0.15, 0.6)


func _create_helper_mesh() -> Mesh:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.4
	cylinder.bottom_radius = 0.4
	cylinder.height = 1.6
	if _editor_helper != null:
		_editor_helper.position = Vector3(0.0, 0.8, 0.0)
	return cylinder
