@tool
extends EditorPlugin
## Plugin exclusivo de editor para pintar Splatmaps de terreno en el Viewport 3D.

var _dock: TerrainSplatBrushDock = null
var _active_surface: GodotTerrainSplatSurface = null
var _paint_mode_active: bool = false
var _selected_brush: int = TerrainBrushConfig.BrushType.DIRT_ROAD
var _brush_radius: float = TerrainBrushConfig.DEFAULT_RADIUS
var _brush_strength: float = TerrainBrushConfig.DEFAULT_STRENGTH
var _brush_hardness: float = TerrainBrushConfig.DEFAULT_HARDNESS

var _is_painting: bool = false
var _last_paint_xz: Vector2 = Vector2.ZERO
var _stroke_before_image: Image = null
var _stroke_working_image: Image = null
var _stroke_modified: bool = false

var _cursor_ring: MeshInstance3D = null
var _cursor_material: StandardMaterial3D = null


func _enter_tree() -> void:
	_dock = TerrainSplatBrushDock.new()
	_dock.paint_mode_toggled.connect(_on_paint_mode_toggled)
	_dock.brush_selected.connect(_on_brush_selected)
	_dock.radius_changed.connect(func(v: float) -> void: _brush_radius = v; _update_cursor_scale())
	_dock.strength_changed.connect(func(v: float) -> void: _brush_strength = v)
	_dock.hardness_changed.connect(func(v: float) -> void: _brush_hardness = v)
	_dock.save_requested.connect(_on_save_requested)
	_dock.clear_requested.connect(_on_clear_requested)
	add_control_to_dock(DOCK_SLOT_LEFT_UL, _dock)
	_create_cursor_ring()


func _exit_tree() -> void:
	if _dock != null:
		remove_control_from_docks(_dock)
		_dock.queue_free()
		_dock = null
	if _cursor_ring != null:
		_cursor_ring.queue_free()
		_cursor_ring = null


func _handles(object: Object) -> bool:
	if object is GodotTerrainSplatSurface:
		return true
	return _paint_mode_active and _resolve_active_surface() != null


func _edit(object: Object) -> void:
	if object is GodotTerrainSplatSurface:
		_set_active_surface(object as GodotTerrainSplatSurface)
	else:
		_resolve_active_surface()


func _forward_3d_gui_input(viewport_camera: Camera3D, event: InputEvent) -> int:
	if not _paint_mode_active:
		_hide_cursor()
		return EditorPlugin.AFTER_GUI_INPUT_PASS

	var surface: GodotTerrainSplatSurface = _resolve_active_surface()
	if surface == null or not surface.is_inside_tree():
		_hide_cursor()
		return EditorPlugin.AFTER_GUI_INPUT_PASS

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var hit_pos: Variant = _raycast_surface(viewport_camera, mm.position, surface)
		if hit_pos == null:
			_hide_cursor()
			return EditorPlugin.AFTER_GUI_INPUT_PASS
		var hit_vec: Vector3 = hit_pos as Vector3
		_show_cursor_at(hit_vec)
		if _is_painting and _stroke_working_image != null:
			var to_xz := Vector2(hit_vec.x, hit_vec.z)
			if TerrainBrushCore.paint_stroke_segment(
				_stroke_working_image,
				_last_paint_xz,
				to_xz,
				surface.world_bounds,
				_selected_brush,
				_brush_radius,
				_brush_strength,
				_brush_hardness
			):
				_stroke_modified = true
				surface.apply_working_image(_stroke_working_image)
			_last_paint_xz = to_xz
			return EditorPlugin.AFTER_GUI_INPUT_STOP
		return EditorPlugin.AFTER_GUI_INPUT_PASS

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return EditorPlugin.AFTER_GUI_INPUT_PASS
		if mb.pressed:
			if mb.alt_pressed or mb.ctrl_pressed or mb.shift_pressed:
				return EditorPlugin.AFTER_GUI_INPUT_PASS
			var hit_pos: Variant = _raycast_surface(viewport_camera, mb.position, surface)
			if hit_pos == null:
				return EditorPlugin.AFTER_GUI_INPUT_PASS
			var hit_vec: Vector3 = hit_pos as Vector3
			_is_painting = true
			_stroke_before_image = surface.ensure_editable_image()
			_stroke_working_image = _stroke_before_image.duplicate() as Image
			_last_paint_xz = Vector2(hit_vec.x, hit_vec.z)
			_stroke_modified = TerrainBrushCore.paint_dab_on_image(
				_stroke_working_image,
				_last_paint_xz,
				surface.world_bounds,
				_selected_brush,
				_brush_radius,
				_brush_strength,
				_brush_hardness
			)
			if _stroke_modified:
				surface.apply_working_image(_stroke_working_image)
			return EditorPlugin.AFTER_GUI_INPUT_STOP
		elif _is_painting:
			_is_painting = false
			if _stroke_modified and _stroke_before_image != null and _stroke_working_image != null:
				_commit_image_undo_redo("Pintar Splatmap", surface, _stroke_before_image, _stroke_working_image)
			_stroke_before_image = null
			_stroke_working_image = null
			_stroke_modified = false
			return EditorPlugin.AFTER_GUI_INPUT_STOP

	return EditorPlugin.AFTER_GUI_INPUT_PASS


func _on_paint_mode_toggled(active: bool) -> void:
	_paint_mode_active = active
	if active:
		_resolve_active_surface()
	else:
		_is_painting = false
		_hide_cursor()


func _on_brush_selected(brush_type: int) -> void:
	_selected_brush = brush_type
	if _cursor_material != null:
		var c: Color = TerrainBrushConfig.get_brush_preview_color(brush_type)
		_cursor_material.albedo_color = Color(c.r, c.g, c.b, 0.85)


func _on_save_requested() -> void:
	var surface: GodotTerrainSplatSurface = _resolve_active_surface()
	if surface == null:
		return
	var img: Image = surface.ensure_editable_image()
	var err: Error = surface.save_splatmap_to_disk(img)
	if err == OK:
		EditorInterface.get_resource_filesystem().scan()
		_dock.set_surface_status("%s (Guardado)" % surface.name)
	else:
		push_warning("No se pudo guardar el Splatmap en '%s' (err=%d)." % [surface.splatmap_save_path, err])


func _on_clear_requested() -> void:
	var surface: GodotTerrainSplatSurface = _resolve_active_surface()
	if surface == null:
		return
	var before_img: Image = surface.ensure_editable_image()
	var after_img: Image = surface.reset_splatmap_to_blank()
	_commit_image_undo_redo("Limpiar Splatmap", surface, before_img, after_img)


func _commit_image_undo_redo(action_name: String, surface: GodotTerrainSplatSurface, before_img: Image, after_img: Image) -> void:
	var ur: EditorUndoRedoManager = get_undo_redo()
	ur.create_action(action_name)
	ur.add_do_method(self, &"_apply_undo_redo_image", surface, after_img.duplicate())
	ur.add_undo_method(self, &"_apply_undo_redo_image", surface, before_img.duplicate())
	ur.commit_action(false)


func _apply_undo_redo_image(surface: GodotTerrainSplatSurface, img: Image) -> void:
	if is_instance_valid(surface) and img != null:
		surface.apply_working_image(img)


func _resolve_active_surface() -> GodotTerrainSplatSurface:
	if is_instance_valid(_active_surface) and _active_surface.is_inside_tree():
		return _active_surface
	var root: Node = EditorInterface.get_edited_scene_root()
	if root == null:
		_set_active_surface(null)
		return null
	var found: GodotTerrainSplatSurface = _find_surface_recursive(root)
	_set_active_surface(found)
	return found


func _find_surface_recursive(node: Node) -> GodotTerrainSplatSurface:
	if node is GodotTerrainSplatSurface:
		return node as GodotTerrainSplatSurface
	for child: Node in node.get_children():
		var hit: GodotTerrainSplatSurface = _find_surface_recursive(child)
		if hit != null:
			return hit
	return null


func _set_active_surface(surface: GodotTerrainSplatSurface) -> void:
	_active_surface = surface
	if _dock != null:
		_dock.set_surface_status(surface.name if surface != null else "")


func _raycast_surface(cam: Camera3D, screen_pos: Vector2, surface: GodotTerrainSplatSurface) -> Variant:
	if cam == null:
		return null
	var origin: Vector3 = cam.project_ray_origin(screen_pos)
	var dir: Vector3 = cam.project_ray_normal(screen_pos)
	var world_3d: World3D = surface.get_world_3d()
	if world_3d != null:
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 500.0)
		var result: Dictionary = world_3d.direct_space_state.intersect_ray(query)
		if not result.is_empty():
			return result["position"]
	var plane := Plane(Vector3.UP, surface.global_position.y)
	return plane.intersects_ray(origin, dir)


func _create_cursor_ring() -> void:
	_cursor_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.94
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 8
	_cursor_ring.mesh = torus

	_cursor_material = StandardMaterial3D.new()
	_cursor_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cursor_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cursor_material.no_depth_test = true
	var c: Color = TerrainBrushConfig.get_brush_preview_color(_selected_brush)
	_cursor_material.albedo_color = Color(c.r, c.g, c.b, 0.85)
	_cursor_ring.material_override = _cursor_material
	_cursor_ring.visible = false
	_cursor_ring.top_level = true
	add_child(_cursor_ring)


func _show_cursor_at(world_pos: Vector3) -> void:
	if _cursor_ring == null:
		return
	_cursor_ring.visible = true
	_cursor_ring.global_position = world_pos + Vector3(0.0, 0.04, 0.0)
	_update_cursor_scale()


func _update_cursor_scale() -> void:
	if _cursor_ring != null:
		_cursor_ring.scale = Vector3(_brush_radius, 0.25, _brush_radius)


func _hide_cursor() -> void:
	if _cursor_ring != null:
		_cursor_ring.visible = false
