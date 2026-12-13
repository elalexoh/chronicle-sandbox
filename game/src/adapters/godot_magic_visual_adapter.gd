class_name GodotMagicVisualAdapter
extends MagicFeedbackPort
## Adaptador visual universal y desacoplado para el Sistema de Magia (FFCC: Ring of Fates).
## Gestiona los efectos visuales retro (flipbooks/spritesheets):
## - Aura rúnica animada en los pies del Clavat mientras canaliza [Y].
## - Glifo móvil de selección plano en el suelo (Target Ring) con escala 1.0x.
## - Anillos fijados en el suelo (Ring Lock) con escala aumentada a 1.25x.
## - Estallidos y detonaciones de hechizo animadas (SpellBurstEffect) en ONESHOT.
## Reutilizable por el jugador o cualquier otro personaje/lanzador en cualquier escena.

signal spell_cast_occurred(spell_data: Dictionary, position: Vector3, stacked_count: int)
signal magic_impact_detonated(pos: Vector3, stacked_count: int, element: String)
signal modular_spell_cast_requested(cast_state: CastState, origin_pos: Vector3, target_pos: Vector3, aim_direction: Vector3)

enum GlyphVisibilityMode {
	OVERLAY = 0,
	LEVITATING = 1,
	LIGHT_BEAM = 2,
	GRASS_FLATTEN = 3,
	ALL_COMBINED = 4
}

enum MagicExplosionStyle {
	PROTOTYPE_WHITE_AURA = 0,
	VOLUMETRIC_BURST = 1
}

static var _cached_aura_frames: Array[Texture2D] = []
static var _cached_glyph_frames: Array[Texture2D] = []
static var _cached_burst_frames: Array[Texture2D] = []

var visibility_mode: GlyphVisibilityMode = GlyphVisibilityMode.GRASS_FLATTEN
var explosion_style: MagicExplosionStyle = MagicExplosionStyle.VOLUMETRIC_BURST
var prototype_ring_radius: float = 0.48
var ring_max_step_height: float = 2.05
var _levitate_timer: float = 0.0

var _world_root: Node3D
var _magic_caster_ref: WeakRef
var _magic_root: Node3D

const FUSION_STACK_COLOR: Color = Color(0.88, 0.42, 1.0, 1.0)

var _player_aura_vfx: RetroVFXSprite3D
var _player_aura_ring_mesh: MeshInstance3D
var _player_aura_ring_mat: StandardMaterial3D
var _active_ring_root: Node3D
var _active_ring_vfx: RetroVFXSprite3D
var _active_floor_ring_mesh: MeshInstance3D
var _active_floor_ring_mat: StandardMaterial3D
var _active_beam_inst: MeshInstance3D
var _active_beam_mat: StandardMaterial3D
var _active_label: Label3D

var _locked_ring_views: Array[Dictionary] = []
var _spell_bursts: Array[Dictionary] = []
var _floating_texts: Array[Dictionary] = []

var _hud_layer: CanvasLayer
var _active_hud_label: Label
var _locked_hud_labels: Array[Label] = []
var _custom_camera: Camera3D = null

var _impact_frame_rect: ColorRect
var _impact_flash_rect: ColorRect
var _impact_frame_timer: float = 0.0
var _hitstop_timer: float = 0.0


func _init(world_root: Node3D = null, magic_caster: MagicCasterCore = null) -> void:
	if world_root != null:
		setup(world_root, magic_caster)


func setup(world_root: Node3D, magic_caster: MagicCasterCore) -> void:
	_world_root = world_root
	set_magic_caster(magic_caster)
	_build_visual_nodes()


func set_magic_caster(magic_caster: MagicCasterCore) -> void:
	_magic_caster_ref = weakref(magic_caster) if magic_caster != null else null


func set_visibility_mode(mode: GlyphVisibilityMode) -> void:
	visibility_mode = mode
	_apply_visibility_mode()


func get_visibility_mode() -> GlyphVisibilityMode:
	return visibility_mode


func cycle_visibility_mode() -> void:
	set_visibility_mode(((int(visibility_mode) + 1) % 5) as GlyphVisibilityMode)


func prev_visibility_mode() -> void:
	set_visibility_mode(((int(visibility_mode) - 1 + 5) % 5) as GlyphVisibilityMode)


static func get_visibility_mode_name(mode: GlyphVisibilityMode) -> String:
	match mode:
		GlyphVisibilityMode.GRASS_FLATTEN:
			return "Pasto e Iluminación (Estándar)"
		GlyphVisibilityMode.OVERLAY:
			return "Rayos X (Encima)"
		GlyphVisibilityMode.LEVITATING:
			return "Disco Levitante"
		GlyphVisibilityMode.LIGHT_BEAM:
			return "Haz Vertical FFCC"
		GlyphVisibilityMode.ALL_COMBINED:
			return "Completo (Todos)"
		_:
			return "Estándar"


func _apply_visibility_mode() -> void:
	var is_overlay: bool = (visibility_mode == GlyphVisibilityMode.OVERLAY or visibility_mode == GlyphVisibilityMode.ALL_COMBINED)
	if _player_aura_vfx != null:
		_player_aura_vfx.set_overlay_mode(is_overlay)
	if _active_ring_vfx != null:
		_active_ring_vfx.set_overlay_mode(is_overlay)

	for v in _locked_ring_views:
		var lvfx: RetroVFXSprite3D = v.get("vfx") as RetroVFXSprite3D
		if lvfx != null:
			lvfx.set_overlay_mode(is_overlay)

	var show_beam: bool = (visibility_mode == GlyphVisibilityMode.LIGHT_BEAM or visibility_mode == GlyphVisibilityMode.ALL_COMBINED)
	if _active_beam_inst != null:
		_active_beam_inst.visible = show_beam
	for v in _locked_ring_views:
		var lbeam: MeshInstance3D = v.get("beam_inst") as MeshInstance3D
		if lbeam != null:
			lbeam.visible = show_beam


func get_magic_caster() -> MagicCasterCore:
	return _magic_caster_ref.get_ref() as MagicCasterCore if _magic_caster_ref != null else null


func get_player_aura_vfx() -> RetroVFXSprite3D:
	return _player_aura_vfx


func get_active_ring_vfx() -> RetroVFXSprite3D:
	return _active_ring_vfx


func get_locked_ring_vfx(index: int) -> RetroVFXSprite3D:
	if index >= 0 and index < _locked_ring_views.size():
		return _locked_ring_views[index].get("vfx") as RetroVFXSprite3D
	return null


func get_active_bursts() -> Array[Dictionary]:
	return _spell_bursts


func set_camera(camera: Camera3D) -> void:
	_custom_camera = camera


func get_active_hud_label() -> Label:
	return _active_hud_label


func get_locked_hud_label(index: int) -> Label:
	if index >= 0 and index < _locked_hud_labels.size():
		return _locked_hud_labels[index]
	return null


func get_hud_layer() -> CanvasLayer:
	return _hud_layer


func set_explosion_style(style: MagicExplosionStyle) -> void:
	explosion_style = style


func get_explosion_style() -> MagicExplosionStyle:
	return explosion_style


func get_impact_frame_rect() -> ColorRect:
	return _impact_frame_rect


func is_impact_frame_active() -> bool:
	return _impact_frame_timer > 0.0


func is_hitstop_active() -> bool:
	return _hitstop_timer > 0.0


func _get_active_camera() -> Camera3D:
	if _custom_camera != null and is_instance_valid(_custom_camera):
		return _custom_camera
	return GodotFollowCameraAdapter.resolve_active_camera_for_node(_world_root)


## Retorna los datos estructurados de anillos (activo + fijados) para shaders de interacción (pasto, agua, etc.)
func get_magic_rings_shader_data() -> Dictionary:
	var mc := get_magic_caster()
	var positions: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var colors: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var count: int = 0

	if mc == null:
		return {
			"count": 0,
			"positions": positions,
			"colors": colors
		}

	# 1. Anillo Activo si se está canalizando
	if mc.has_active_ring():
		var rpos: Vector3 = mc.get_active_ring_position()
		var preview: Dictionary = mc.get_preview_spell_data()
		var elem: String = str(preview.get("element", "PYRA"))
		var radius: float = float(preview.get("radius", 2.2))
		var col: Color = resolve_fusion_color() if mc.get_locked_rings().size() >= 1 else resolve_element_color(elem)
		positions[count] = Vector4(rpos.x, rpos.y, rpos.z, radius)
		colors[count] = Vector4(col.r, col.g, col.b, 1.0)
		count += 1

	# 2. Anillos Fijados (Ring Lock)
	var locked_list: Array[Dictionary] = mc.get_locked_rings()
	for linfo in locked_list:
		if count >= 4:
			break
		var lpos: Vector3 = linfo.get("position", Vector3.ZERO)
		var lid: String = str(linfo.get("item_id", ""))
		var lradius: float = float(linfo.get("radius", 2.2))
		var lcol: Color = resolve_element_color(lid)
		positions[count] = Vector4(lpos.x, lpos.y, lpos.z, lradius)
		colors[count] = Vector4(lcol.r, lcol.g, lcol.b, 0.9)
		count += 1

	return {
		"count": count,
		"positions": positions,
		"colors": colors
	}


static func get_aura_frames() -> Array[Texture2D]:
	if _cached_aura_frames.is_empty():
		_cached_aura_frames = _load_frames_sequence("res://assets/vfx/aura_constellation", "Effect_Constellation_1", 60)
	return _cached_aura_frames


static func get_glyph_frames() -> Array[Texture2D]:
	if _cached_glyph_frames.is_empty():
		_cached_glyph_frames = _load_frames_sequence("res://assets/vfx/glyph_elden_ring", "Effect_EldenRing_1", 60)
	return _cached_glyph_frames


static func get_burst_frames() -> Array[Texture2D]:
	if _cached_burst_frames.is_empty():
		_cached_burst_frames = _load_frames_sequence("res://assets/vfx/burst_explosion", "Effect_Explosion2_1", 60)
	return _cached_burst_frames


static func _load_frames_sequence(base_dir: String, prefix: String, count: int) -> Array[Texture2D]:
	var list: Array[Texture2D] = []
	for i in range(count):
		var p := "%s/%s_%03d.png" % [base_dir, prefix, i]
		if ResourceLoader.exists(p):
			var tex := load(p) as Texture2D
			if tex != null:
				list.append(tex)
	return list


func sync_visuals(delta: float) -> void:
	var mc := get_magic_caster()
	if mc == null or _magic_root == null:
		return

	_levitate_timer += delta
	var is_levitating: bool = (visibility_mode == GlyphVisibilityMode.LEVITATING or visibility_mode == GlyphVisibilityMode.ALL_COMBINED)
	var active_y: float = (0.60 + sin(_levitate_timer * 3.5) * 0.09) if is_levitating else 0.05
	var aura_y: float = (0.35 + sin(_levitate_timer * 3.5) * 0.05) if is_levitating else 0.06

	var is_channeling: bool = mc.is_channeling()
	var has_active: bool = mc.has_active_ring()

	var cpos: Vector3 = mc.get_caster_position()
	var preview: Dictionary = mc.get_preview_spell_data()
	var elem: String = str(preview.get("element", "PYRA"))
	var locked_c: int = mc.get_locked_rings().size()
	var active_col: Color = resolve_fusion_color() if locked_c >= 1 else resolve_element_color(elem)

	# 1. Aura Simplificada bajo los pies del Clavat (anillo limpio con pulso y color elemental/fusión)
	if _player_aura_vfx != null:
		_player_aura_vfx.visible = is_channeling
		if is_channeling:
			_player_aura_vfx.position = Vector3(cpos.x, cpos.y + aura_y, cpos.z)
			if _player_aura_ring_mesh != null and _player_aura_ring_mat != null:
				var aura_pulse: float = 0.62 + 0.04 * sin(_levitate_timer * 5.0)
				_player_aura_ring_mesh.scale = Vector3(aura_pulse, 0.20, aura_pulse)
				_player_aura_ring_mesh.rotation.y = fmod(_player_aura_ring_mesh.rotation.y + (delta * 1.6), TAU)
				_player_aura_ring_mat.albedo_color = Color(active_col.r, active_col.g, active_col.b, 0.85)

	# 2. Glifo Móvil Activo (Target Ring)
	if _active_ring_root != null:
		_active_ring_root.visible = has_active
		if has_active:
			var rpos: Vector3 = mc.get_active_ring_position()
			var ring_ground_y: float = _resolve_ring_ground_y(rpos, cpos.y)
			_active_ring_root.position = Vector3(rpos.x, ring_ground_y + active_y, rpos.z)
			_active_ring_root.rotation.y = fmod(_active_ring_root.rotation.y + (delta * 2.8), TAU)

			if _active_ring_vfx != null:
				_active_ring_vfx.visible = false # Retiro del sprite VFX en el suelo

			var col: Color = active_col
			var sname: String = str(preview.get("display_name", "Pyra"))
			var spell_text: String = "TARGET RING: %s (Stack %dx)" % [sname.to_upper(), locked_c + 1]

			if _active_beam_mat != null:
				_active_beam_mat.albedo_color = Color(col.r, col.g, col.b, 0.45)
			if _active_floor_ring_mesh != null and _active_floor_ring_mat != null:
				var ring_rad: float = prototype_ring_radius if explosion_style == MagicExplosionStyle.PROTOTYPE_WHITE_AURA else float(preview.get("radius", 2.2))
				var pulse: float = 1.0 + 0.04 * sin(_levitate_timer * 6.0)
				_active_floor_ring_mesh.scale = Vector3(ring_rad * pulse, 0.20, ring_rad * pulse)
				_active_floor_ring_mat.albedo_color = Color(col.r, col.g, col.b, 0.88)
			if _active_label != null:
				_active_label.text = spell_text
				_active_label.modulate = col.lightened(0.35)
				_active_label.visible = false # Ocultamos Label3D pixelado

			# Proyección 2D Nítida sobre el anillo (inmune al pixelado)
			var cam := _get_active_camera()
			if _active_hud_label != null:
				_active_hud_label.visible = true
				_active_hud_label.text = spell_text
				_active_hud_label.modulate = col.lightened(0.35)
				_active_hud_label.reset_size()
				if cam != null and is_instance_valid(cam) and cam.is_inside_tree():
					var world_anchor := _active_ring_root.global_position if _active_ring_root.is_inside_tree() else _active_ring_root.position
					world_anchor += Vector3(0.0, 1.8, 0.0)
					if cam.is_position_behind(world_anchor):
						_active_hud_label.visible = false
					else:
						var screen_pos := cam.unproject_position(world_anchor)
						_active_hud_label.position = screen_pos - Vector2(_active_hud_label.size.x * 0.5, _active_hud_label.size.y * 0.5)
		else:
			if _active_hud_label != null:
				_active_hud_label.visible = false

	# 3. Anillos Fijados (Ring Lock) con Escala 1.25x
	var locked_list: Array[Dictionary] = mc.get_locked_rings()
	for i in range(_locked_ring_views.size()):
		var v: Dictionary = _locked_ring_views[i]
		var lroot: Node3D = v.get("root") as Node3D
		if lroot == null:
			continue
		if i < locked_list.size():
			var linfo: Dictionary = locked_list[i]
			var lid: String = str(linfo.get("item_id", ""))
			var lpos: Vector3 = linfo.get("position", Vector3.ZERO)
			var lcol: Color = resolve_element_color(lid)

			var locked_y: float = (0.58 + sin(_levitate_timer * 3.5 + float(i)) * 0.09) if is_levitating else 0.04
			var locked_ground_y: float = _resolve_ring_ground_y(lpos, cpos.y)
			lroot.visible = true
			lroot.position = Vector3(lpos.x, locked_ground_y + locked_y, lpos.z)

			var lbmat: StandardMaterial3D = v.get("beam_mat") as StandardMaterial3D
			if lbmat != null:
				lbmat.albedo_color = Color(lcol.r, lcol.g, lcol.b, 0.45)
			var lfloor_mesh := v.get("floor_ring_mesh") as MeshInstance3D
			var lfloor_mat := v.get("floor_ring_mat") as StandardMaterial3D
			if lfloor_mesh != null and lfloor_mat != null:
				var lrad: float = (prototype_ring_radius * 1.15) if explosion_style == MagicExplosionStyle.PROTOTYPE_WHITE_AURA else (float(linfo.get("radius", 2.2)) * 1.1)
				lfloor_mesh.scale = Vector3(lrad, 0.20, lrad)
				lfloor_mat.albedo_color = Color(lcol.r, lcol.g, lcol.b, 0.75)

			var lvfx: RetroVFXSprite3D = v.get("vfx") as RetroVFXSprite3D
			if lvfx != null:
				lvfx.visible = false # Retiro del sprite VFX en el suelo

			var llabel: Label3D = v.get("label") as Label3D
			var l_text := "ANILLO FIJADO #%d [%s]" % [i + 1, MagicSpellConfig.get_magicite_short_name(lid)]
			if llabel != null:
				llabel.text = l_text
				llabel.modulate = lcol.lightened(0.30)
				llabel.visible = false # Ocultamos Label3D pixelado

			var cam := _get_active_camera()
			if i < _locked_hud_labels.size():
				var l_hud: Label = _locked_hud_labels[i]
				l_hud.visible = true
				l_hud.text = l_text
				l_hud.modulate = lcol.lightened(0.30)
				l_hud.reset_size()
				if cam != null and is_instance_valid(cam) and cam.is_inside_tree():
					var l_world := lroot.global_position if lroot.is_inside_tree() else lroot.position
					l_world += Vector3(0.0, 1.4, 0.0)
					if cam.is_position_behind(l_world):
						l_hud.visible = false
					else:
						var screen_pos := cam.unproject_position(l_world)
						l_hud.position = screen_pos - Vector2(l_hud.size.x * 0.5, l_hud.size.y * 0.5)
		else:
			lroot.visible = false
			if i < _locked_hud_labels.size():
				_locked_hud_labels[i].visible = false

	# 4. Impact Frame de Anime y Hitstop
	if _impact_frame_timer > 0.0:
		_impact_frame_timer -= delta
		if _impact_frame_rect != null:
			_impact_frame_rect.visible = (_impact_frame_timer > 0.0)
	elif _impact_frame_rect != null and _impact_frame_rect.visible:
		_impact_frame_rect.visible = false

	if _hitstop_timer > 0.0:
		_hitstop_timer -= delta

	# 5. Actualizar Detonaciones Mágicas (Spell Bursts Volumétricos 3D Contenidos)
	var bursts_alive: Array[Dictionary] = []
	for b in _spell_bursts:
		var broot: Node3D = b.get("root") as Node3D
		var bvfx: RetroVFXSprite3D = b.get("vfx") as RetroVFXSprite3D
		var t: float = float(b.get("timer", 0.0)) + delta
		var dur: float = float(b.get("duration", 0.65))

		if t < dur and broot != null and is_instance_valid(broot):
			b["timer"] = t
			if bvfx != null and is_instance_valid(bvfx):
				bvfx.advance(delta)
			var ring_mesh := b.get("ring_mesh") as MeshInstance3D
			var ring_mat := b.get("ring_mat") as StandardMaterial3D
			if ring_mesh != null and is_instance_valid(ring_mesh) and ring_mat != null:
				var prog: float = clampf(t / maxf(dur, 0.001), 0.0, 1.0)
				var ease_out: float = 1.0 - pow(1.0 - prog, 2.5)
				var target_scale: float = float(b.get("target_radius", 2.2))
				var s: float = lerpf(0.30, target_scale, ease_out)
				ring_mesh.scale = Vector3(s, 1.0, s)
				ring_mat.albedo_color.a = lerpf(0.92, 0.0, prog)
				var inner_mesh := b.get("inner_mesh") as MeshInstance3D
				var inner_mat := b.get("inner_mat") as StandardMaterial3D
				if inner_mesh != null and is_instance_valid(inner_mesh) and inner_mat != null:
					var s_in: float = lerpf(0.20, target_scale * 0.85, ease_out)
					inner_mesh.scale = Vector3(s_in, 1.0, s_in)
					inner_mat.albedo_color.a = lerpf(0.32, 0.0, prog)
			bursts_alive.append(b)
		else:
			if broot != null and is_instance_valid(broot):
				broot.queue_free()
	_spell_bursts = bursts_alive

	# 5. Textos Flotantes
	var texts_alive: Array[Dictionary] = []
	for txt in _floating_texts:
		var lbl: Label3D = txt.get("node") as Label3D
		var time_left: float = float(txt.get("time_left", 0.0)) - delta
		if time_left > 0.0 and lbl != null and is_instance_valid(lbl):
			txt["time_left"] = time_left
			lbl.position.y += delta * 1.2
			var frac: float = time_left / float(txt.get("total_time", 1.2))
			lbl.modulate.a = clampf(frac * 1.5, 0.0, 1.0)
			texts_alive.append(txt)
		else:
			if lbl != null and is_instance_valid(lbl):
				lbl.queue_free()
	_floating_texts = texts_alive


func on_ring_locked(item_id: String, pos: Vector3, locked_index: int) -> void:
	var c: Color = resolve_element_color(item_id)
	spawn_floating_text(
		"RING LOCK #%d [%s]" % [locked_index, MagicSpellConfig.get_magicite_short_name(item_id)],
		pos + Vector3(0.0, 1.25, 0.0),
		c
	)


func _resolve_ring_ground_y(pos_xz: Vector3, base_y: float) -> float:
	if _world_root == null or not _world_root.is_inside_tree():
		return base_y
	var world_3d: World3D = _world_root.get_world_3d()
	if world_3d == null:
		return base_y
	var space: PhysicsDirectSpaceState3D = world_3d.direct_space_state
	if space == null:
		return base_y

	var max_step_height: float = maxf(0.1, ring_max_step_height)
	var exclude_rids: Array[RID] = []
	for _attempt in range(8):
		var ray_q := PhysicsRayQueryParameters3D.create(
			Vector3(pos_xz.x, base_y + max_step_height, pos_xz.z),
			Vector3(pos_xz.x, base_y - 6.0, pos_xz.z)
		)
		ray_q.exclude = exclude_rids
		var hit: Dictionary = space.intersect_ray(ray_q)
		if hit.is_empty():
			return base_y
		var collider: Object = hit.get("collider", null)
		if collider is CharacterBody3D or _should_ignore_ring_snap_collider(collider):
			if collider is CollisionObject3D:
				exclude_rids.append((collider as CollisionObject3D).get_rid())
				continue
			return base_y
		var hit_y: float = float((hit["position"] as Vector3).y)
		if hit_y <= (base_y + max_step_height):
			return hit_y
		return base_y
	return base_y


static func _should_ignore_ring_snap_collider(collider: Object) -> bool:
	if collider == null or not (collider is Node):
		return false
	var curr: Node = collider as Node
	for _depth in range(3):
		if curr == null:
			break
		if curr.has_meta("allow_target_ring_snap_on_top") and not bool(curr.get_meta("allow_target_ring_snap_on_top", true)):
			return true
		var prop_val: Variant = curr.get("allow_target_ring_snap_on_top")
		if prop_val is bool and not bool(prop_val):
			return true
		curr = curr.get_parent()
	return false


func on_empty_magicite_feedback(selected_name: String, world_pos: Vector3) -> void:
	spawn_floating_text(
		"¡Sin %s Magicite!" % selected_name,
		world_pos + Vector3(0.0, 1.75, 0.0),
		Color(1.0, 0.42, 0.42, 1.0)
	)


func on_spell_cast(spell_data: Dictionary, pos: Vector3, stacked_count: int) -> void:
	var base_y: float = pos.y
	if _magic_caster_ref != null:
		var mc: MagicCasterCore = _magic_caster_ref.get_ref() as MagicCasterCore
		if mc != null:
			base_y = mc.get_caster_position().y
	var resolved_pos := Vector3(pos.x, _resolve_ring_ground_y(pos, base_y), pos.z)
	spell_cast_occurred.emit(spell_data, resolved_pos, stacked_count)
	var sname: String = str(spell_data.get("display_name", "Fire"))
	var elem: String = str(spell_data.get("element", "FIRE"))
	var col: Color = resolve_fusion_color() if stacked_count >= 2 else resolve_element_color(elem)

	var tag: String = ("¡SPELL STACK x%d: %s!" % [stacked_count, sname.to_upper()]) if stacked_count >= 2 else ("¡%s!" % sname.to_upper())
	spawn_floating_text(tag, resolved_pos + Vector3(0.0, 1.85, 0.0), col.lightened(0.25))

	# Señal dedicada para screen shake y onda de choque en niveles/entorno
	magic_impact_detonated.emit(resolved_pos, stacked_count, elem)

	# Impact Frame de Anime y micro-hitstop en Stack máximo (Stack 3x+)
	if stacked_count >= 3:
		_impact_frame_timer = 0.045 # ~2 frames a 60 FPS
		_hitstop_timer = 0.05       # ~3 frames de micro-congelación
		if _impact_frame_rect != null:
			_impact_frame_rect.visible = true
			if _impact_flash_rect != null and _impact_flash_rect.material is ShaderMaterial:
				var cam := _get_active_camera()
				var center_uv := Vector2(0.5, 0.5)
				if cam != null and is_instance_valid(cam) and cam.is_inside_tree():
					var vp := cam.get_viewport()
					if vp != null:
						var vp_sz: Vector2 = vp.get_visible_rect().size
						if vp_sz.x > 0.0 and vp_sz.y > 0.0:
							var screen_pos: Vector2 = cam.unproject_position(pos + Vector3(0.0, 0.8, 0.0))
							center_uv = Vector2(screen_pos.x / vp_sz.x, screen_pos.y / vp_sz.y)
				(_impact_flash_rect.material as ShaderMaterial).set_shader_parameter("u_center", center_uv)

	if _magic_root == null:
		return

	if explosion_style == MagicExplosionStyle.PROTOTYPE_WHITE_AURA:
		_spawn_prototype_white_aura_burst(spell_data, resolved_pos, stacked_count)
		return

	# Instanciar detonación mágica 3D contenida estilo FFCC (Billboard Vertical + Chispas Radiales 3D sin pilar)
	var burst_root := Node3D.new()
	burst_root.name = "SpellBurstEffect"
	burst_root.position = resolved_pos

	# Escala progresiva contenida: 1x (~1.0m), 2x (~1.6m), 3x+ (~2.4m)
	var p_size: float = 0.009
	var y_pos: float = 0.55
	var spark_count: int = 14
	var spark_speed_min: float = 3.5
	var spark_speed_max: float = 5.5
	var spark_box_size: float = 0.05
	if stacked_count == 2:
		p_size = 0.013
		y_pos = 0.80
		spark_count = 24
		spark_speed_min = 4.5
		spark_speed_max = 7.0
		spark_box_size = 0.065
	elif stacked_count >= 3:
		p_size = 0.018
		y_pos = 1.15
		spark_count = 44
		spark_speed_min = 6.0
		spark_speed_max = 9.0
		spark_box_size = 0.08

	# 1. Sprite Billboard Vertical modulado con color elemental (sin halo cilíndrico)
	var burst_vfx := RetroVFXSprite3D.new()
	burst_vfx.name = "SpellBurstVFX"
	burst_vfx.auto_advance = false
	burst_vfx.setup_frames(get_burst_frames(), 45.0, RetroVFXSprite3D.PlayMode.ONESHOT)
	burst_vfx.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	burst_vfx.axis = Vector3.AXIS_Z
	burst_vfx.modulate = col.lightened(0.20)
	burst_vfx.pixel_size = p_size
	burst_vfx.position = Vector3(0.0, y_pos, 0.0)
	burst_root.add_child(burst_vfx)

	# 2. Chispas Radiales 3D con Gravedad Física (CPUParticles3D) escaladas con el stack
	var sparks := CPUParticles3D.new()
	sparks.name = "SpellBurstSparks"
	sparks.emitting = true
	sparks.one_shot = true
	sparks.explosiveness = 0.95
	sparks.amount = spark_count
	sparks.lifetime = 0.55
	sparks.direction = Vector3(0.0, 1.0, 0.0)
	sparks.spread = 75.0
	sparks.initial_velocity_min = spark_speed_min
	sparks.initial_velocity_max = spark_speed_max
	sparks.gravity = Vector3(0.0, -11.0, 0.0)
	sparks.color = col.lightened(0.35)

	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(spark_box_size, spark_box_size, spark_box_size)
	var s_mat := StandardMaterial3D.new()
	s_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s_mat.albedo_color = col.lightened(0.35)
	spark_mesh.material = s_mat
	sparks.mesh = spark_mesh
	sparks.position = Vector3(0.0, 0.20, 0.0)
	burst_root.add_child(sparks)

	_magic_root.add_child(burst_root)

	_spell_bursts.append({
		"root": burst_root,
		"vfx": burst_vfx,
		"sparks": sparks,
		"timer": 0.0,
		"duration": 0.55
	})


func _spawn_prototype_white_aura_burst(spell_data: Dictionary, pos: Vector3, stacked_count: int) -> void:
	var elem: String = str(spell_data.get("element", "PYRA"))
	var burst_col: Color = resolve_fusion_color() if stacked_count >= 2 else resolve_element_color(elem)
	var burst_root := Node3D.new()
	burst_root.name = "PrototypeWhiteAuraBurst"
	burst_root.position = Vector3(pos.x, pos.y + 0.05, pos.z)

	var base_radius: float = prototype_ring_radius
	var target_radius: float = base_radius * (1.35 + 0.20 * float(maxi(0, stacked_count - 1)))

	var ring_mesh := MeshInstance3D.new()
	ring_mesh.name = "WhiteAuraRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.0
	torus.rings = 24
	torus.ring_segments = 8
	ring_mesh.mesh = torus
	ring_mesh.scale = Vector3(0.30, 0.25, 0.30)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.no_depth_test = true
	ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_mat.albedo_color = Color(burst_col.r, burst_col.g, burst_col.b, 0.92)
	ring_mesh.material_override = ring_mat
	burst_root.add_child(ring_mesh)

	var inner_mesh := MeshInstance3D.new()
	inner_mesh.name = "WhiteAuraDisc"
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.01
	disc.radial_segments = 24
	inner_mesh.mesh = disc
	inner_mesh.scale = Vector3(0.20, 1.0, 0.20)

	var inner_mat := StandardMaterial3D.new()
	inner_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inner_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	inner_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	inner_mat.no_depth_test = true
	inner_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	inner_mat.albedo_color = Color(burst_col.r, burst_col.g, burst_col.b, 0.32)
	inner_mesh.material_override = inner_mat
	burst_root.add_child(inner_mesh)

	_magic_root.add_child(burst_root)
	_spell_bursts.append({
		"root": burst_root,
		"ring_mesh": ring_mesh,
		"ring_mat": ring_mat,
		"inner_mesh": inner_mesh,
		"inner_mat": inner_mat,
		"target_radius": target_radius,
		"timer": 0.0,
		"duration": 0.45
	})


func spawn_floating_text(text: String, world_pos: Vector3, color: Color) -> void:
	if _magic_root == null:
		return

	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = color
	lbl.font_size = 28
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	lbl.position = world_pos
	_magic_root.add_child(lbl)
	_floating_texts.append({
		"node": lbl,
		"time_left": 1.1,
		"total_time": 1.1
	})


static func resolve_fusion_color() -> Color:
	return FUSION_STACK_COLOR


static func resolve_element_color(element_or_id: String) -> Color:
	match element_or_id.to_upper():
		"PYRA", "FIRE", LootDropConfig.ITEM_MAGICITE_PYRA:
			return Color(1.0, 0.35, 0.18, 1.0)
		"CRIO", "BLIZZARD", LootDropConfig.ITEM_MAGICITE_CRIO:
			return Color(0.28, 0.80, 1.0, 1.0)
		"FULGOR", "THUNDER", LootDropConfig.ITEM_MAGICITE_FULGOR:
			return Color(1.0, 0.88, 0.28, 1.0)
		"CEFIRO", "CLEAR", LootDropConfig.ITEM_MAGICITE_CEFIRO:
			return Color(0.50, 0.95, 0.72, 1.0)
		"VITA", "CURE", LootDropConfig.ITEM_MAGICITE_VITA:
			return Color(0.38, 0.96, 0.52, 1.0)
		"GRAVITAS", "GRAVITY", LootDropConfig.ITEM_MAGICITE_GRAVITAS:
			return Color(0.72, 0.35, 0.95, 1.0)
		"LUMEN", "HOLY", LootDropConfig.ITEM_MAGICITE_LUMEN:
			return Color(1.0, 0.98, 0.65, 1.0)
		_:
			return Color(0.95, 0.95, 0.95, 1.0)


func clean_up() -> void:
	if _magic_root != null and is_instance_valid(_magic_root):
		_magic_root.queue_free()
		_magic_root = null
	if _hud_layer != null and is_instance_valid(_hud_layer):
		_hud_layer.queue_free()
		_hud_layer = null
	if _impact_frame_rect != null and is_instance_valid(_impact_frame_rect):
		_impact_frame_rect.queue_free()
		_impact_frame_rect = null
	_impact_flash_rect = null
	_active_hud_label = null
	_locked_hud_labels.clear()
	_locked_ring_views.clear()
	_spell_bursts.clear()
	_floating_texts.clear()


func _build_visual_nodes() -> void:
	if _world_root == null:
		return

	_magic_root = Node3D.new()
	_magic_root.name = "MagicVisualAdapterRoot"
	_world_root.add_child(_magic_root)

	# 1. Aura Rúnica Simplificada en los pies del Clavat (anillo limpio elemental)
	_player_aura_vfx = RetroVFXSprite3D.new()
	_player_aura_vfx.name = "PlayerAuraGlyph"
	_player_aura_vfx.auto_advance = false
	_player_aura_vfx.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_player_aura_vfx.visible = false
	_player_aura_ring_mesh = _create_floor_ring_mesh("PlayerAuraRingMesh", Color(1.0, 0.35, 0.18, 0.85))
	_player_aura_ring_mesh.position = Vector3.ZERO
	_player_aura_ring_mesh.scale = Vector3(0.62, 0.20, 0.62)
	_player_aura_ring_mat = _player_aura_ring_mesh.material_override as StandardMaterial3D
	_player_aura_vfx.add_child(_player_aura_ring_mesh)
	_magic_root.add_child(_player_aura_vfx)

	# 2. Glifo Móvil Activo (Target Ring - Effect_EldenRing)
	_active_ring_root = Node3D.new()
	_active_ring_root.name = "ActiveTargetRing"
	_active_ring_root.visible = false

	_active_ring_vfx = RetroVFXSprite3D.new()
	_active_ring_vfx.name = "ActiveRingVFX"
	_active_ring_vfx.auto_advance = false
	_active_ring_vfx.setup_frames(get_glyph_frames(), 30.0, RetroVFXSprite3D.PlayMode.LOOP)
	_active_ring_vfx.pixel_size = 0.008
	_active_ring_vfx.scale = Vector3.ONE
	_active_ring_vfx.visible = false # Retiro de sprite plano en suelo
	_active_ring_root.add_child(_active_ring_vfx)

	var beam_inst := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.7
	cyl.bottom_radius = 1.7
	cyl.height = 3.2
	cyl.radial_segments = 16
	beam_inst.mesh = cyl
	_active_beam_mat = StandardMaterial3D.new()
	_active_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_active_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_active_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_active_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_active_beam_mat.albedo_color = Color(1.0, 0.32, 0.12, 0.45)
	beam_inst.material_override = _active_beam_mat
	beam_inst.position = Vector3(0.0, 1.6, 0.0)
	_active_beam_inst = beam_inst
	_active_ring_root.add_child(beam_inst)

	_active_floor_ring_mesh = _create_floor_ring_mesh("ActiveFloorRingMesh", Color(1.0, 1.0, 1.0, 0.88))
	_active_floor_ring_mat = _active_floor_ring_mesh.material_override as StandardMaterial3D
	_active_ring_root.add_child(_active_floor_ring_mesh)

	_active_label = Label3D.new()
	_active_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_active_label.position = Vector3(0.0, 3.4, 0.0)
	_active_label.font_size = 24
	_active_label.outline_size = 6
	_active_label.outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
	_active_label.visible = false # Ocultamos Label3D (reemplazado por Label 2D en HUD nativo)
	_active_ring_root.add_child(_active_label)
	_magic_root.add_child(_active_ring_root)

	# 3. Vistas de Anillos Fijados (Ring Lock - hasta 3) con Escala 1.25x
	_locked_ring_views.clear()
	for i in range(3):
		var lroot := Node3D.new()
		lroot.name = "LockedRing_%d" % i
		lroot.visible = false

		var lvfx := RetroVFXSprite3D.new()
		lvfx.name = "LockedRingVFX_%d" % i
		lvfx.auto_advance = false
		lvfx.setup_frames(get_glyph_frames(), 30.0, RetroVFXSprite3D.PlayMode.LOOP)
		lvfx.pixel_size = 0.008
		lvfx.scale = Vector3(1.25, 1.25, 1.25)
		lvfx.visible = false # Retiro de sprite plano en suelo
		lroot.add_child(lvfx)

		var lbeam := MeshInstance3D.new()
		var lcyl := CylinderMesh.new()
		lcyl.top_radius = 2.0
		lcyl.bottom_radius = 2.0
		lcyl.height = 2.4
		lcyl.radial_segments = 12
		lbeam.mesh = lcyl
		var lbmat := StandardMaterial3D.new()
		lbmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lbmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lbmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		lbmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		lbmat.albedo_color = Color(0.2, 0.7, 1.0, 0.45)
		lbeam.material_override = lbmat
		lbeam.position = Vector3(0.0, 1.2, 0.0)
		lroot.add_child(lbeam)

		var lfloor_mesh := _create_floor_ring_mesh("LockedFloorRingMesh_%d" % i, Color(1.0, 1.0, 1.0, 0.75))
		var lfloor_mat := lfloor_mesh.material_override as StandardMaterial3D
		lroot.add_child(lfloor_mesh)

		var l_lbl := Label3D.new()
		l_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l_lbl.position = Vector3(0.0, 2.6, 0.0)
		l_lbl.font_size = 20
		l_lbl.outline_size = 5
		l_lbl.visible = false # Ocultamos Label3D (reemplazado por Label 2D en HUD nativo)
		lroot.add_child(l_lbl)

		_magic_root.add_child(lroot)
		_locked_ring_views.append({
			"root": lroot,
			"vfx": lvfx,
			"beam_inst": lbeam,
			"beam_mat": lbmat,
			"floor_ring_mesh": lfloor_mesh,
			"floor_ring_mat": lfloor_mat,
			"label": l_lbl
		})

	# 4. Capa 2D Nativa para textos nítidos de hechizos (inmunes a la escala de pixelado de viewport)
	if _hud_layer == null:
		_hud_layer = CanvasLayer.new()
		_hud_layer.name = "MagicHUDLayer"
		_hud_layer.layer = 95
		_world_root.add_child(_hud_layer)

		_active_hud_label = Label.new()
		_active_hud_label.name = "ActiveSpellHUDLabel"
		_active_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_active_hud_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_active_hud_label.add_theme_font_size_override("font_size", 16)
		_active_hud_label.add_theme_constant_override("outline_size", 4)
		_active_hud_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.95))
		_active_hud_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
		_active_hud_label.add_theme_constant_override("shadow_offset_x", 1)
		_active_hud_label.add_theme_constant_override("shadow_offset_y", 1)
		_active_hud_label.visible = false
		_hud_layer.add_child(_active_hud_label)

		_locked_hud_labels.clear()
		for i in range(3):
			var l_lbl := Label.new()
			l_lbl.name = "LockedSpellHUDLabel_%d" % i
			l_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l_lbl.add_theme_font_size_override("font_size", 14)
			l_lbl.add_theme_constant_override("outline_size", 4)
			l_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.95))
			l_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
			l_lbl.add_theme_constant_override("shadow_offset_x", 1)
			l_lbl.add_theme_constant_override("shadow_offset_y", 1)
			l_lbl.visible = false
			_hud_layer.add_child(l_lbl)
			_locked_hud_labels.append(l_lbl)

		# 5. Impact Frame estilo Anime para detonaciones máximas (Stack 3x+)
		_impact_frame_rect = ColorRect.new()
		_impact_frame_rect.name = "AnimeImpactFrame"
		_impact_frame_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_impact_frame_rect.color = Color(0.02, 0.02, 0.03, 0.98) # Fondo negro casi puro de alto contraste
		_impact_frame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_impact_frame_rect.visible = false
		_hud_layer.add_child(_impact_frame_rect)

		var flash_mat := ShaderMaterial.new()
		var flash_shader := Shader.new()
		flash_shader.code = """shader_type canvas_item;
uniform vec2 u_center = vec2(0.5, 0.5);
void fragment() {
	vec2 uv = UV - u_center;
	float dist = length(uv);
	float angle = atan(uv.y, uv.x);
	float rays = abs(sin(angle * 6.0));
	float star = pow(rays, 4.0) * exp(-dist * 4.5);
	float core = exp(-dist * 12.0);
	float flash = clamp(star * 1.8 + core * 2.2, 0.0, 1.0);
	COLOR = vec4(1.0, 1.0, 1.0, flash);
}"""
		flash_mat.shader = flash_shader
		flash_mat.set_shader_parameter("u_center", Vector2(0.5, 0.5))

		_impact_flash_rect = ColorRect.new()
		_impact_flash_rect.name = "AnimeImpactFlash"
		_impact_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_impact_flash_rect.material = flash_mat
		_impact_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_impact_frame_rect.add_child(_impact_flash_rect)

	_apply_visibility_mode()


func _create_floor_ring_mesh(ring_name: String, color: Color) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.name = ring_name
	var torus := TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.0
	torus.rings = 24
	torus.ring_segments = 8
	inst.mesh = torus
	inst.position = Vector3(0.0, 0.02, 0.0)
	inst.scale = Vector3(2.2, 0.20, 2.2)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	inst.material_override = mat
	return inst


func on_modular_spell_cast(
	cast_state: CastState,
	origin_pos: Vector3,
	target_pos: Vector3,
	aim_direction: Vector3
) -> void:
	modular_spell_cast_requested.emit(cast_state, origin_pos, target_pos, aim_direction)
