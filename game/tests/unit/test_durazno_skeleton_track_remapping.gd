class_name TestDuraznoSkeletonTrackRemapping
extends GutTestLite
## Pruebas unitarias y de integración para el remapeo de pistas de esqueleto de Durazno (Spec 100).

var _visual_pivot: Node3D
var _parent_body: Node3D
var _config: CharacterVisualConfig
var _adapter: GodotCharacterVisualAdapter


func before_each() -> void:
	_visual_pivot = Node3D.new()
	_parent_body = Node3D.new()
	_config = CharacterVisualConfig.new()
	_config.model_resource_path = _config.durazno_model_resource_path
	_adapter = GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)


func after_each() -> void:
	_adapter = null
	_config = null
	if _visual_pivot != null:
		_visual_pivot.free()
		_visual_pivot = null
	if _parent_body != null:
		_parent_body.free()
		_parent_body = null


func test_core_remaps_skeleton_prefix_to_armature_skeleton_3d() -> void:
	var bones := PackedStringArray(["mixamorig_Hips", "mixamorig_Spine", "mixamorig_Head"])
	var remapped := SkeletonTrackRemapCore.build_remapped_track_path(
		"Skeleton3D:mixamorig_Hips",
		"Armature/Skeleton3D",
		bones
	)
	assert_eq(
		remapped,
		"Armature/Skeleton3D:mixamorig_Hips",
		"Debe remapear Skeleton3D: hacia la ruta relativa real Armature/Skeleton3D:"
	)


func test_core_normalizes_bone_separators_colon_and_underscore() -> void:
	var bones_colon := PackedStringArray(["mixamorig:Hips", "mixamorig:Head"])
	var remapped_to_colon := SkeletonTrackRemapCore.build_remapped_track_path(
		"Skeleton3D:mixamorig_Hips",
		"Armature/Skeleton3D",
		bones_colon
	)
	assert_eq(
		remapped_to_colon,
		"Armature/Skeleton3D:mixamorig:Hips",
		"Debe normalizar mixamorig_Hips -> mixamorig:Hips si el esqueleto usa ':'"
	)

	var bones_underscore := PackedStringArray(["mixamorig_Hips", "mixamorig_Head"])
	var remapped_to_underscore := SkeletonTrackRemapCore.build_remapped_track_path(
		"Armature/Skeleton3D:mixamorig:Head",
		"Skeleton3D",
		bones_underscore
	)
	assert_eq(
		remapped_to_underscore,
		"Skeleton3D:mixamorig_Head",
		"Debe normalizar mixamorig:Head -> mixamorig_Head si el esqueleto usa '_'"
	)


func test_core_ignores_non_skeleton_tracks() -> void:
	var bones := PackedStringArray(["mixamorig_Hips"])
	var untouched := SkeletonTrackRemapCore.build_remapped_track_path(
		"ClavatSwordPivot:rotation",
		"Armature/Skeleton3D",
		bones
	)
	assert_eq(untouched, "ClavatSwordPivot:rotation", "Pistas que no son de Skeleton3D no deben alterarse")


func test_durazno_idle_and_walking_tracks_resolve_against_actual_skeleton() -> void:
	var ap: AnimationPlayer = _adapter.get_animation_player()
	assert_not_null(ap, "Durazno debe tener AnimationPlayer activo")
	assert_true(ap.has_animation("Durazno_Idle"), "Durazno debe cargar Durazno_Idle")
	assert_true(ap.has_animation("Durazno_Walking"), "Durazno debe cargar Durazno_Walking")

	var skel: Skeleton3D = _adapter.get_mixamo_skeleton()
	assert_not_null(skel, "Durazno debe resolver su Skeleton3D")
	var anim_root: Node = ap.get_node_or_null(ap.root_node)
	assert_not_null(anim_root, "AnimationPlayer debe tener root_node válido")
	var expected_prefix: String = String(anim_root.get_path_to(skel))

	var idle_anim: Animation = ap.get_animation("Durazno_Idle")
	var resolved_hips := false
	var resolved_head := false
	for t in range(idle_anim.get_track_count()):
		var p_str := String(idle_anim.track_get_path(t))
		var colon_idx := p_str.find(":")
		if colon_idx <= 0:
			continue
		var node_part := p_str.substr(0, colon_idx)
		var bone_part := p_str.substr(colon_idx + 1)
		assert_eq(node_part, expected_prefix, "Cada pista de Durazno_Idle debe apuntar al Skeleton3D real")
		if bone_part.ends_with("Hips") and skel.find_bone(bone_part) != -1:
			resolved_hips = true
		if bone_part.ends_with("Head") and skel.find_bone(bone_part) != -1:
			resolved_head = true

	assert_true(resolved_hips, "Durazno_Idle debe resolver el hueso Hips en el Skeleton3D real")
	assert_true(resolved_head, "Durazno_Idle debe resolver el hueso Head en el Skeleton3D real")
