class_name GodotArenaBuilderAdapter
extends ArenaBuilderPort
## Adaptador concreto que materializa la geometría 3D de la arena en Godot 4:
## StaticBody3D con colisión BoxShape3D, suelos, muros y bloques dentro del nodo LevelGeometry.
## Conserva el jugador CharacterBody3D entre transiciones de nivel con rebuild_level().

const PATH_PSX_WALL_TEX: String = "res://assets/models/psx_dungeon/TEX_Wall_03.png"
const PATH_PSX_GROUND_TEX: String = "res://assets/models/psx_dungeon/TEX_Ground_04.png"

var _arena_root: Node3D
var _camera: Camera3D
var _hud_label: Label
var _layout_config: ArenaLayoutConfig
var _player_controller: GodotPlayerController

var _cached_ground_mat: StandardMaterial3D = null
var _cached_wall_mat: StandardMaterial3D = null


func _init(arena_root: Node3D, camera: Camera3D, hud_label: Label, layout_config: ArenaLayoutConfig = null) -> void:
	_arena_root = arena_root
	_camera = camera
	_hud_label = hud_label
	_layout_config = layout_config


func get_player_controller() -> GodotPlayerController:
	return _player_controller


func _get_or_create_level_geometry() -> Node3D:
	if _arena_root == null:
		return null
	var geom: Node3D = _arena_root.get_node_or_null("LevelGeometry") as Node3D
	if geom == null:
		geom = Node3D.new()
		geom.name = "LevelGeometry"
		_arena_root.add_child(geom)
	return geom


func clear_arena() -> void:
	clear_level()
	_player_controller = null
	if _arena_root == null:
		return
	for child in _arena_root.get_children():
		if child.name != "LevelGeometry":
			_arena_root.remove_child(child)
			child.free()


func clear_level() -> void:
	if _arena_root == null:
		return
	var geom: Node3D = _arena_root.get_node_or_null("LevelGeometry") as Node3D
	if geom != null:
		for child in geom.get_children():
			geom.remove_child(child)
			child.free()


func _is_cyclops_active() -> bool:
	if _layout_config != null and _layout_config.has_cyclops_geometry():
		return true
	if _arena_root != null:
		if _arena_root.find_child("CyclopsBlocks", true, false) != null:
			return true
		var p: Node = _arena_root.get_parent()
		while p != null:
			if p.find_child("CyclopsBlocks", true, false) != null:
				return true
			p = p.get_parent()
	return false


func build_floor(id: String, size: Vector3, position: Vector3, color: Color = Color.WHITE) -> void:
	var geom := _get_or_create_level_geometry()
	if geom == null:
		return

	var floor_body := StaticBody3D.new()
	floor_body.name = id if not id.is_empty() else "ArenaFloor"
	floor_body.position = position

	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	collision.shape = box_shape
	floor_body.add_child(collision)

	if not _is_cyclops_active():
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = "MeshInstance3D"
		var box_mesh := BoxMesh.new()
		box_mesh.size = size
		mesh_instance.mesh = box_mesh
		mesh_instance.material_override = _create_floor_material(color)
		floor_body.add_child(mesh_instance)

	geom.add_child(floor_body)


func build_wall(id: String, size: Vector3, position: Vector3, is_gate_blocker: bool = false) -> void:
	var geom := _get_or_create_level_geometry()
	if geom == null:
		return

	var wall_body := StaticBody3D.new()
	wall_body.name = id if not id.is_empty() else "ArenaWall"
	wall_body.position = position

	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	collision.shape = box_shape
	wall_body.add_child(collision)

	if not is_gate_blocker and not _is_cyclops_active():
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = "MeshInstance3D"
		var box_mesh := BoxMesh.new()
		box_mesh.size = size
		mesh_instance.mesh = box_mesh
		mesh_instance.material_override = _create_wall_material()
		wall_body.add_child(mesh_instance)

	geom.add_child(wall_body)


func build_elevation_block(id: String, size: Vector3, position: Vector3) -> void:
	var geom := _get_or_create_level_geometry()
	if geom == null:
		return

	var block_body := StaticBody3D.new()
	block_body.name = id if not id.is_empty() else "ElevationBlock"
	block_body.position = position

	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	collision.shape = box_shape
	block_body.add_child(collision)

	if not _is_cyclops_active():
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = "MeshInstance3D"
		var box_mesh := BoxMesh.new()
		box_mesh.size = size
		mesh_instance.mesh = box_mesh
		mesh_instance.material_override = _create_block_material(size.y)
		block_body.add_child(mesh_instance)

	geom.add_child(block_body)


func build_spawn_placeholder(position: Vector3, height: float, radius: float) -> void:
	if _arena_root == null:
		return

	# Reutilizar defensivamente instancia declarativa existente en la escena para prevenir duplicados
	var existing_player := _arena_root.find_child("PlayerCharacter", true, false) as GodotPlayerController
	if existing_player == null and _arena_root.get_parent() != null:
		existing_player = _arena_root.get_parent().find_child("PlayerCharacter", true, false) as GodotPlayerController
	if existing_player != null:
		_player_controller = existing_player
		_player_controller.position = position
		_player_controller.setup(_layout_config)
		return

	_player_controller = GodotPlayerController.new()
	_player_controller.name = "PlayerCharacter"
	_player_controller.position = position
	_player_controller.setup(_layout_config, height, radius)
	_arena_root.add_child(_player_controller)


func configure_camera(position: Vector3, target: Vector3, fov: float) -> void:
	if _camera == null:
		return
	_camera.fov = fov
	_camera.look_at_from_position(position, target, Vector3.UP)


func update_debug_hud(text: String) -> void:
	if _hud_label != null:
		_hud_label.text = text


func _create_floor_material(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	var ground_tex: Texture2D = null
	if ResourceLoader.exists(PATH_PSX_GROUND_TEX):
		ground_tex = load(PATH_PSX_GROUND_TEX) as Texture2D

	if ground_tex != null:
		mat.albedo_texture = ground_tex
		mat.albedo_color = tint
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	else:
		mat = _create_grid_material()
		mat.albedo_color = tint
	return mat


func _create_wall_material() -> StandardMaterial3D:
	if _cached_wall_mat != null:
		return _cached_wall_mat

	var mat := StandardMaterial3D.new()
	var wall_tex: Texture2D = null
	if ResourceLoader.exists(PATH_PSX_WALL_TEX):
		wall_tex = load(PATH_PSX_WALL_TEX) as Texture2D

	if wall_tex != null:
		mat.albedo_texture = wall_tex
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	else:
		mat.albedo_color = Color(0.4, 0.35, 0.32, 1.0)
	_cached_wall_mat = mat
	return mat


func _create_grid_material() -> StandardMaterial3D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var dark_tile := Color(0.22, 0.25, 0.30, 1.0)
	var light_tile := Color(0.30, 0.34, 0.40, 1.0)
	var border_color := Color(0.16, 0.18, 0.22, 1.0)

	for y in range(64):
		for x in range(64):
			var is_border: bool = (x == 0 or y == 0 or x == 32 or y == 32)
			if is_border:
				img.set_pixel(x, y, border_color)
			else:
				var quad_x: int = 0 if x < 32 else 1
				var quad_y: int = 0 if y < 32 else 1
				var use_light: bool = ((quad_x + quad_y) % 2 == 0)
				img.set_pixel(x, y, light_tile if use_light else dark_tile)

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	mat.roughness = 0.85
	return mat


func _create_block_material(height: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	if height <= 0.6:
		mat.albedo_color = Color(0.32, 0.68, 0.42)
	elif height <= 1.1:
		mat.albedo_color = Color(0.82, 0.62, 0.24)
	else:
		mat.albedo_color = Color(0.68, 0.34, 0.72)
	mat.roughness = 0.65
	return mat
