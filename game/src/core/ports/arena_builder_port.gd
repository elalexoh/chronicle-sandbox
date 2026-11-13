class_name ArenaBuilderPort
extends RefCounted
## Contrato/Puerto para abstraer la construcción de nodos 3D de la arena de pruebas y su HUD.
## Permite que ArenaDirector en src/core/arena/ sea probado de forma unitaria con FakeArenaBuilder.


func clear_arena() -> void:
	pass


func clear_level() -> void:
	pass


func build_floor(_id: String, _size: Vector3, _position: Vector3, _color: Color = Color.WHITE) -> void:
	pass


func build_wall(_id: String, _size: Vector3, _position: Vector3, _is_gate_blocker: bool = false) -> void:
	pass


func build_elevation_block(_id: String, _size: Vector3, _position: Vector3) -> void:
	pass


func build_spawn_placeholder(_position: Vector3, _height: float, _radius: float) -> void:
	pass


func configure_camera(_position: Vector3, _target: Vector3, _fov: float) -> void:
	pass


func update_debug_hud(_text: String) -> void:
	pass
