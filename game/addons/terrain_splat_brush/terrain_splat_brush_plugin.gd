@tool
extends EditorPlugin
## Plugin exclusivo de editor para pintar Splatmaps Triplanar y Follaje sobre CyclopsBlock.

var _dock: TerrainSplatBrushDock = null
var _splat_manager: TerrainSplatManager = null
var _foliage_manager: TerrainFoliageManager = null

var _paint_mode_active: bool = false
var _active_mode: int = TerrainBrushConfig.PaintMode.TEXTURE
var _eraser_active: bool = false

var _selected_brush: int = TerrainBrushConfig.BrushType.DIRT_ROAD
var _selected_preset: String = "green_grass"

var _brush_radius: float = TerrainBrushConfig.DEFAULT_RADIUS
var _brush_strength: float = TerrainBrushConfig.DEFAULT_STRENGTH
var _brush_hardness: float = TerrainBrushConfig.DEFAULT_HARDNESS
var _foliage_spacing: float = TerrainBrushConfig.DEFAULT_FOLIAGE_SPACING
var _foliage_align: float = TerrainBrushConfig.DEFAULT_NORMAL_ALIGN

var _is_painting: bool = false
var _last_paint_xz: Vector2 = Vector2.ZERO
var _stroke_before_chunks: Dictionary = {}  # Vector2i -> Image (Modo Textura)
var _stroke_before_foliage: Dictionary = {} # String -> Array[Transform3D] (Modo Follaje)
var _stroke_modified: bool = false

var _cursor_ring: MeshInstance3D = null
var _cursor_material: StandardMaterial3D = null


func _enter_tree() -> void:
	_dock = TerrainSplatBrushDock.new()
	_dock.paint_mode_toggled.connect(_on_paint_mode_toggled)
	_dock.mode_switched.connect(_on_mode_switched)
	_dock.brush_selected.connect(_on_brush_selected)
	_dock.foliage_preset_selected.connect(_on_foliage_preset_selected)
	_dock.eraser_toggled.connect(func(v: bool) -> void: _eraser_active = v; _refresh_cursor_color())
	_dock.radius_changed.connect(func(v: float) -> void: _brush_radius = v; _update_cursor_scale())
	_dock.strength_changed.connect(func(v: float) -> void: _brush_strength = v)
	_dock.hardness_changed.connect(func(v: float) -> void: _brush_hardness = v)
	_dock.spacing_changed.connect(func(v: float) -> void: _foliage_spacing = v)
	_dock.normal_align_changed.connect(func(v: float) -> void: _foliage_align = v)
	_dock.save_requested.connect(_on_save_requested)
	_dock.reproject_foliage_requested.connect(_on_reproject_foliage_requested)
	_dock.clear_requested.connect(_on_clear_requested)
	_dock.grass_style_toggled.connect(_on_grass_style_toggled)
	add_control_to_bottom_panel(_dock, "Pincel Cyclops")
	_create_cursor_ring()


func _exit_tree() -> void:
	if _dock != null:
		remove_control_from_bottom_panel(_dock)
		_dock.queue_free()
		_dock = null
	if _cursor_ring != null:
		_cursor_ring.queue_free()
		_cursor_ring = null


func _handles(object: Object) -> bool:
	if object is TerrainSplatManager or object is TerrainFoliageManager:
		return true
	if _paint_mode_active:
		_resolve_managers()
		return _splat_manager != null or _foliage_manager != null
	return false


func _edit(object: Object) -> void:
	if object is TerrainSplatManager:
		_splat_manager = object as TerrainSplatManager
	elif object is TerrainFoliageManager:
		_foliage_manager = object as TerrainFoliageManager
	_resolve_managers()


func _forward_3d_gui_input(viewport_camera: Camera3D, event: InputEvent) -> int:
	if not _paint_mode_active:
		_hide_cursor()
		return EditorPlugin.AFTER_GUI_INPUT_PASS

	_resolve_managers()
	var world_3d: World3D = viewport_camera.get_world_3d() if viewport_camera != null else null
	if world_3d == null:
		_hide_cursor()
		return EditorPlugin.AFTER_GUI_INPUT_PASS

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var hit: Dictionary = _raycast_cyclops(viewport_camera, mm.position, world_3d)
		if not bool(hit.get("hit", false)):
			_hide_cursor()
			return EditorPlugin.AFTER_GUI_INPUT_PASS
		var hit_pos: Vector3 = hit["position"] as Vector3
		var hit_norm: Vector3 = hit["normal"] as Vector3
		_show_cursor_at(hit_pos, hit_norm)

		if _is_painting:
			var erase_now: bool = _eraser_active or mm.shift_pressed
			_apply_stroke_step(hit_pos, erase_now, world_3d)
			return EditorPlugin.AFTER_GUI_INPUT_STOP
		return EditorPlugin.AFTER_GUI_INPUT_PASS

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return EditorPlugin.AFTER_GUI_INPUT_PASS
		if mb.pressed:
			if mb.alt_pressed or mb.ctrl_pressed:
				return EditorPlugin.AFTER_GUI_INPUT_PASS
			var hit: Dictionary = _raycast_cyclops(viewport_camera, mb.position, world_3d)
			if not bool(hit.get("hit", false)):
				return EditorPlugin.AFTER_GUI_INPUT_PASS
			var hit_pos: Vector3 = hit["position"] as Vector3
			_is_painting = true
			_stroke_modified = false
			_stroke_before_chunks.clear()
			_stroke_before_foliage.clear()
			_last_paint_xz = Vector2(hit_pos.x, hit_pos.z)
			var erase_now: bool = _eraser_active or mb.shift_pressed
			_apply_stroke_step(hit_pos, erase_now, world_3d)
			return EditorPlugin.AFTER_GUI_INPUT_STOP
		elif _is_painting:
			_is_painting = false
			_commit_stroke_undo_redo()
			_stroke_before_chunks.clear()
			_stroke_before_foliage.clear()
			_stroke_modified = false
			return EditorPlugin.AFTER_GUI_INPUT_STOP

	return EditorPlugin.AFTER_GUI_INPUT_PASS


func _apply_stroke_step(hit_pos: Vector3, erase_now: bool, world_3d: World3D) -> void:
	var to_xz := Vector2(hit_pos.x, hit_pos.z)
	if _active_mode == TerrainBrushConfig.PaintMode.TEXTURE:
		if _splat_manager == null or not _splat_manager.is_height_in_range(hit_pos.y):
			return
		var brush: int = TerrainBrushConfig.BrushType.GRASS if erase_now else _selected_brush
		var touched: Array[Vector2i] = TerrainBrushCore.get_overlapping_chunk_coords(to_xz, _brush_radius, _splat_manager.chunk_size_m)
		var from_touched: Array[Vector2i] = TerrainBrushCore.get_overlapping_chunk_coords(_last_paint_xz, _brush_radius, _splat_manager.chunk_size_m)
		for c: Vector2i in touched + from_touched:
			if _splat_manager.is_chunk_in_grid(c) and not _stroke_before_chunks.has(c):
				_stroke_before_chunks[c] = _splat_manager.get_chunk_image(c).duplicate()

		var mod_coords: Array[Vector2i] = _splat_manager.paint_stroke_segment(
			_last_paint_xz, to_xz, brush, _brush_radius, _brush_strength, _brush_hardness
		)
		if not mod_coords.is_empty():
			_stroke_modified = true
		if brush == TerrainBrushConfig.BrushType.DIRT_ROAD and _foliage_manager != null:
			var f_coords: Array[Vector2i] = TerrainBrushCore.get_overlapping_chunk_coords(to_xz, _brush_radius, _foliage_manager.chunk_size_m)
			for fc: Vector2i in f_coords:
				for pid: String in TerrainBrushConfig.get_foliage_preset_ids():
					if not bool(TerrainBrushConfig.get_foliage_preset(pid).get("erase_on_road", true)):
						continue
					var fk: String = _foliage_manager.make_chunk_key(fc, pid)
					if not _stroke_before_foliage.has(fk):
						_stroke_before_foliage[fk] = _foliage_manager.get_chunk_transforms_by_key(fk).duplicate()
			var erased_keys: Array[String] = _foliage_manager.erase_foliage_dab(hit_pos, _brush_radius, "", true)
			if not erased_keys.is_empty():
				_stroke_modified = true
	else:
		if _foliage_manager == null:
			return
		var coords: Array[Vector2i] = TerrainBrushCore.get_overlapping_chunk_coords(to_xz, _brush_radius, _foliage_manager.chunk_size_m)
		var preset_ids: Array[String] = [_selected_preset]
		if erase_now:
			preset_ids = TerrainBrushConfig.get_foliage_preset_ids()
		for c: Vector2i in coords:
			for pid: String in preset_ids:
				var k: String = _foliage_manager.make_chunk_key(c, pid)
				if not _stroke_before_foliage.has(k):
					_stroke_before_foliage[k] = _foliage_manager.get_chunk_transforms_by_key(k).duplicate()

		var mod_keys: Array[String] = []
		if erase_now:
			mod_keys = _foliage_manager.erase_foliage_dab(hit_pos, _brush_radius)
		else:
			var preset: Dictionary = TerrainBrushConfig.get_foliage_preset(_selected_preset)
			var min_up: float = float(preset.get("min_up_dot", TerrainBrushConfig.DEFAULT_MIN_UP_DOT))
			var sampler := func(pt_xz: Vector2, ref_y: float) -> Dictionary:
				return _sample_cyclops_vertical(world_3d.direct_space_state, pt_xz, ref_y)
			mod_keys = _foliage_manager.paint_foliage_dab(
				hit_pos, _selected_preset, _brush_radius, _foliage_spacing, _foliage_align, min_up, sampler
			)
			if _selected_preset == "dry_grass" and _splat_manager != null and _splat_manager.is_height_in_range(hit_pos.y):
				var bleed_r: float = _brush_radius * 1.35
				var bleed_touched: Array[Vector2i] = TerrainBrushCore.get_overlapping_chunk_coords(to_xz, bleed_r, _splat_manager.chunk_size_m)
				var bleed_from: Array[Vector2i] = TerrainBrushCore.get_overlapping_chunk_coords(_last_paint_xz, bleed_r, _splat_manager.chunk_size_m)
				for bc: Vector2i in bleed_touched + bleed_from:
					if _splat_manager.is_chunk_in_grid(bc) and not _stroke_before_chunks.has(bc):
						_stroke_before_chunks[bc] = _splat_manager.get_chunk_image(bc).duplicate()
				var bleed_mods: Array[Vector2i] = _splat_manager.paint_stroke_segment(
					_last_paint_xz, to_xz, TerrainBrushConfig.BrushType.DRY_GRASS, bleed_r, _brush_strength * 0.45, 0.15
				)
				if not bleed_mods.is_empty():
					_stroke_modified = true
		if not mod_keys.is_empty():
			_stroke_modified = true
	_last_paint_xz = to_xz


func _commit_stroke_undo_redo() -> void:
	if not _stroke_modified:
		return
	var ur: EditorUndoRedoManager = get_undo_redo()
	if _active_mode == TerrainBrushConfig.PaintMode.TEXTURE and _splat_manager != null:
		var after_chunks: Dictionary = {}
		for c_key: Variant in _stroke_before_chunks.keys():
			var coord: Vector2i = c_key as Vector2i
			after_chunks[coord] = _splat_manager.get_chunk_image(coord).duplicate()
		ur.create_action("Pintar Splatmap Cyclops")
		ur.add_do_method(self, &"_apply_undo_redo_splat", _splat_manager, after_chunks)
		ur.add_undo_method(self, &"_apply_undo_redo_splat", _splat_manager, _stroke_before_chunks.duplicate())
		if not _stroke_before_foliage.is_empty() and _foliage_manager != null:
			var after_erased: Dictionary = {}
			for fk_var: Variant in _stroke_before_foliage.keys():
				var fk_str: String = str(fk_var)
				after_erased[fk_str] = _foliage_manager.get_chunk_transforms_by_key(fk_str).duplicate()
			ur.add_do_method(self, &"_apply_undo_redo_foliage", _foliage_manager, after_erased)
			ur.add_undo_method(self, &"_apply_undo_redo_foliage", _foliage_manager, _stroke_before_foliage.duplicate())
		ur.commit_action(false)
	elif _active_mode == TerrainBrushConfig.PaintMode.FOLIAGE and _foliage_manager != null:
		var after_foliage: Dictionary = {}
		for k_var: Variant in _stroke_before_foliage.keys():
			var k_str: String = str(k_var)
			after_foliage[k_str] = _foliage_manager.get_chunk_transforms_by_key(k_str).duplicate()
		ur.create_action("Pintar Follaje Cyclops")
		ur.add_do_method(self, &"_apply_undo_redo_foliage", _foliage_manager, after_foliage)
		ur.add_undo_method(self, &"_apply_undo_redo_foliage", _foliage_manager, _stroke_before_foliage.duplicate())
		if not _stroke_before_chunks.is_empty() and _splat_manager != null:
			var after_bleed: Dictionary = {}
			for bc_key: Variant in _stroke_before_chunks.keys():
				var b_coord: Vector2i = bc_key as Vector2i
				after_bleed[b_coord] = _splat_manager.get_chunk_image(b_coord).duplicate()
			ur.add_do_method(self, &"_apply_undo_redo_splat", _splat_manager, after_bleed)
			ur.add_undo_method(self, &"_apply_undo_redo_splat", _splat_manager, _stroke_before_chunks.duplicate())
		ur.commit_action(false)


func _apply_undo_redo_splat(mgr: TerrainSplatManager, chunks_map: Dictionary) -> void:
	if not is_instance_valid(mgr):
		return
	for c_key: Variant in chunks_map.keys():
		var coord: Vector2i = c_key as Vector2i
		mgr.set_chunk_image(coord, chunks_map[coord] as Image, false)
	mgr.apply_to_material()
	mgr._rebuild_texture_array()


func _apply_undo_redo_foliage(mgr: TerrainFoliageManager, foliage_map: Dictionary) -> void:
	if not is_instance_valid(mgr):
		return
	if foliage_map.is_empty():
		mgr.clear_all_foliage()
		return
	for k_var: Variant in foliage_map.keys():
		var k_str: String = str(k_var)
		var arr: Array[Transform3D] = []
		for t: Variant in (foliage_map[k_str] as Array):
			if t is Transform3D:
				arr.append(t as Transform3D)
		mgr.set_chunk_transforms_by_key(k_str, arr)


func _raycast_cyclops(cam: Camera3D, screen_pos: Vector2, world_3d: World3D) -> Dictionary:
	if cam == null or world_3d == null:
		return { "hit": false }
	var origin: Vector3 = cam.project_ray_origin(screen_pos)
	var dir: Vector3 = cam.project_ray_normal(screen_pos)
	var space: PhysicsDirectSpaceState3D = world_3d.direct_space_state
	var excludes: Array[RID] = []
	for _hop: int in range(8):
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 500.0)
		query.exclude = excludes
		var result: Dictionary = space.intersect_ray(query)
		if result.is_empty():
			return { "hit": false }
		var col: Object = result.get("collider")
		if col is Node and _is_cyclops_collider(col as Node):
			return {
				"hit": true,
				"position": result["position"],
				"normal": result["normal"],
				"block": (col as Node).get_parent(),
			}
		if col is CollisionObject3D:
			excludes.append((col as CollisionObject3D).get_rid())
		else:
			break
	return { "hit": false }


func _sample_cyclops_vertical(space: PhysicsDirectSpaceState3D, pt_xz: Vector2, ref_y: float) -> Dictionary:
	var from_p := Vector3(pt_xz.x, ref_y + 12.0, pt_xz.y)
	var to_p := Vector3(pt_xz.x, ref_y - 24.0, pt_xz.y)
	var excludes: Array[RID] = []
	for _hop: int in range(8):
		var query := PhysicsRayQueryParameters3D.create(from_p, to_p)
		query.exclude = excludes
		var result: Dictionary = space.intersect_ray(query)
		if result.is_empty():
			return { "hit": false }
		var col: Object = result.get("collider")
		if col is Node and _is_cyclops_collider(col as Node):
			return { "hit": true, "position": result["position"], "normal": result["normal"] }
		if col is CollisionObject3D:
			excludes.append((col as CollisionObject3D).get_rid())
		else:
			break
	return { "hit": false }


func _is_cyclops_collider(collider: Node) -> bool:
	var parent: Node = collider.get_parent()
	if parent == null:
		return false
	var script: Variant = parent.get_script()
	if script is Script and (script as Script).get_global_name() == "CyclopsBlock":
		return true
	return false


func _on_paint_mode_toggled(active: bool) -> void:
	_paint_mode_active = active
	if active:
		_resolve_managers()
		if _active_mode == TerrainBrushConfig.PaintMode.TEXTURE and _splat_manager != null:
			EditorInterface.edit_node(_splat_manager)
		elif _active_mode == TerrainBrushConfig.PaintMode.FOLIAGE and _foliage_manager != null:
			EditorInterface.edit_node(_foliage_manager)
	else:
		_is_painting = false
		_hide_cursor()


func _on_mode_switched(mode: int) -> void:
	_active_mode = mode
	_refresh_cursor_color()


func _on_brush_selected(brush_type: int) -> void:
	_selected_brush = brush_type
	_refresh_cursor_color()


func _on_foliage_preset_selected(preset_id: String) -> void:
	_selected_preset = preset_id
	_refresh_cursor_color()


func _on_save_requested() -> void:
	_resolve_managers()
	var saved_parts: Array[String] = []
	if _splat_manager != null and _splat_manager.save_all_chunks() == OK:
		saved_parts.append("Splatmap")
	if _foliage_manager != null and _foliage_manager.save_foliage_data() == OK:
		saved_parts.append("Follaje")
	if not saved_parts.is_empty():
		EditorInterface.get_resource_filesystem().scan()
		_dock.set_surface_status("Guardado: %s" % ", ".join(saved_parts))


func _on_reproject_foliage_requested() -> void:
	_resolve_managers()
	if _foliage_manager == null or not _foliage_manager.is_inside_tree():
		return
	var world_3d: World3D = _foliage_manager.get_world_3d()
	if world_3d == null:
		return
	var space: PhysicsDirectSpaceState3D = world_3d.direct_space_state
	var updated: int = _foliage_manager.reproject_with_sampler(
		func(pt_xz: Vector2, ref_y: float) -> Dictionary:
			return _sample_cyclops_vertical(space, pt_xz, ref_y)
	)
	_dock.set_surface_status("Re-proyectadas %d instancias" % updated)


func _on_clear_requested() -> void:
	_resolve_managers()
	if _active_mode == TerrainBrushConfig.PaintMode.TEXTURE and _splat_manager != null:
		var before_map: Dictionary = _splat_manager.clear_all_chunks()
		var after_map: Dictionary = {}
		for c_key: Variant in before_map.keys():
			var coord: Vector2i = c_key as Vector2i
			after_map[coord] = _splat_manager.get_chunk_image(coord).duplicate()
		var ur: EditorUndoRedoManager = get_undo_redo()
		ur.create_action("Limpiar Splatmap")
		ur.add_do_method(self, &"_apply_undo_redo_splat", _splat_manager, after_map)
		ur.add_undo_method(self, &"_apply_undo_redo_splat", _splat_manager, before_map)
		ur.commit_action(false)
	elif _active_mode == TerrainBrushConfig.PaintMode.FOLIAGE and _foliage_manager != null:
		var before_fol: Dictionary = _foliage_manager.clear_all_foliage()
		var ur: EditorUndoRedoManager = get_undo_redo()
		ur.create_action("Limpiar Follaje")
		ur.add_do_method(self, &"_apply_undo_redo_foliage", _foliage_manager, {})
		ur.add_undo_method(self, &"_apply_undo_redo_foliage", _foliage_manager, before_fol)
		ur.commit_action(false)


func _resolve_managers() -> void:
	var root: Node = EditorInterface.get_edited_scene_root()
	if root == null:
		_splat_manager = null
		_foliage_manager = null
		if _dock != null:
			_dock.set_surface_status("")
		return
	if not is_instance_valid(_splat_manager) or not _splat_manager.is_inside_tree():
		_splat_manager = _find_node_of_type(root, TerrainSplatManager) as TerrainSplatManager
	if not is_instance_valid(_foliage_manager) or not _foliage_manager.is_inside_tree():
		_foliage_manager = _find_node_of_type(root, TerrainFoliageManager) as TerrainFoliageManager
	if _dock != null:
		var parts: Array[String] = []
		if _splat_manager != null:
			parts.append("Splat: %s" % _splat_manager.name)
		if _foliage_manager != null:
			parts.append("Follaje: %s" % _foliage_manager.name)
			_dock.set_grass_style_enabled(_foliage_manager.cozy_toon_enabled)
		_dock.set_surface_status("\n".join(parts))


func _on_grass_style_toggled(cozy_enabled: bool) -> void:
	_resolve_managers()
	if _foliage_manager != null:
		_foliage_manager.cozy_toon_enabled = cozy_enabled
	if _dock != null:
		_dock.set_grass_style_enabled(_foliage_manager.cozy_toon_enabled if _foliage_manager != null else cozy_enabled)


func _find_node_of_type(node: Node, target_type: Variant) -> Node:
	if is_instance_of(node, target_type):
		return node
	for child: Node in node.get_children():
		var hit: Node = _find_node_of_type(child, target_type)
		if hit != null:
			return hit
	return null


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
	_cursor_ring.material_override = _cursor_material
	_cursor_ring.visible = false
	_cursor_ring.top_level = true
	add_child(_cursor_ring)
	_refresh_cursor_color()


func _refresh_cursor_color() -> void:
	if _cursor_material == null:
		return
	var c: Color = Color(0.95, 0.30, 0.30) if _eraser_active else (
		TerrainBrushConfig.get_brush_preview_color(_selected_brush)
		if _active_mode == TerrainBrushConfig.PaintMode.TEXTURE
		else (TerrainBrushConfig.get_foliage_preset(_selected_preset).get("preview_color", Color.GREEN) as Color)
	)
	_cursor_material.albedo_color = Color(c.r, c.g, c.b, 0.85)


func _show_cursor_at(world_pos: Vector3, normal: Vector3) -> void:
	if _cursor_ring == null:
		return
	_cursor_ring.visible = true
	var up: Vector3 = normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	var ref_fwd := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.99 else Vector3.RIGHT
	var right: Vector3 = up.cross(ref_fwd).normalized()
	var fwd: Vector3 = right.cross(up).normalized()
	_cursor_ring.global_transform = Transform3D(Basis(right, up, fwd), world_pos + up * 0.04)
	_update_cursor_scale()


func _update_cursor_scale() -> void:
	if _cursor_ring != null:
		_cursor_ring.scale = Vector3(_brush_radius, 0.25, _brush_radius)


func _hide_cursor() -> void:
	if _cursor_ring != null:
		_cursor_ring.visible = false
