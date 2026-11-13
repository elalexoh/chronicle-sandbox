class_name GodotStageLoader
extends RefCounted
## Adaptador responsable de cargar y limpiar el contenido decorativo (LevelDecor) de cada Stage.
## Recibe el nodo decorativo extraído por GodotStageMapReader y lo inserta en el árbol 3D.

const PATH_RETRO_SHADER: String = "res://assets/shaders/retro_nds.gdshader"

var _arena_root: Node3D


func _init(arena_root: Node3D) -> void:
	_arena_root = arena_root


func get_level_decor_node() -> Node3D:
	if _arena_root == null:
		return null
	var decor_root: Node3D = _arena_root.get_node_or_null("LevelDecor") as Node3D
	if decor_root == null:
		decor_root = Node3D.new()
		decor_root.name = "LevelDecor"
		_arena_root.add_child(decor_root)
	return decor_root


func clear_decor() -> void:
	if _arena_root == null:
		return
	var decor_root: Node3D = _arena_root.get_node_or_null("LevelDecor") as Node3D
	if decor_root != null:
		for child in decor_root.get_children():
			decor_root.remove_child(child)
			child.free()


func load_decor(decor_node: Node3D) -> void:
	clear_decor()
	if decor_node == null:
		return

	var decor_root := get_level_decor_node()
	if decor_root == null:
		decor_node.free()
		return

	decor_root.add_child(decor_node)
