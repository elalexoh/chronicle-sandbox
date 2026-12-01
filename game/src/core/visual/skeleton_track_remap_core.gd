class_name SkeletonTrackRemapCore
extends RefCounted

## Utilidades puras para remapear rutas de pistas de Animation (`Skeleton3D:<hueso>`)
## hacia la ruta real de un Skeleton3D destino y normalizar separadores `:` / `_` en huesos Mixamo.


## Resuelve el nombre exacto del hueso en `available_bones`, probando coincidencia literal
## y equivalencias entre `:` y `_` (ej. `mixamorig_Hips` <-> `mixamorig:Hips`).
static func resolve_target_bone_name(bone_name: String, available_bones: PackedStringArray) -> String:
	if bone_name.is_empty() or available_bones.is_empty():
		return bone_name
	if available_bones.has(bone_name):
		return bone_name

	var colon_variant: String = bone_name.replace("mixamorig_", "mixamorig:")
	if colon_variant != bone_name and available_bones.has(colon_variant):
		return colon_variant

	var underscore_variant: String = bone_name.replace(":", "_")
	if underscore_variant != bone_name and available_bones.has(underscore_variant):
		return underscore_variant

	var first_underscore_idx: int = bone_name.find("_")
	if first_underscore_idx > 0:
		var generic_colon: String = (
			bone_name.substr(0, first_underscore_idx)
			+ ":"
			+ bone_name.substr(first_underscore_idx + 1)
		)
		if available_bones.has(generic_colon):
			return generic_colon

	return bone_name


## Remapea una ruta de pista de Animation hacia `target_skeleton_rel_path` y el hueso resuelto.
## Respeta pistas que no apuntan a un Skeleton3D o que no tienen subnombre (`:`).
static func build_remapped_track_path(
	orig_path: String,
	target_skeleton_rel_path: String,
	available_bones: PackedStringArray
) -> String:
	if orig_path.is_empty() or target_skeleton_rel_path.is_empty():
		return orig_path

	var colon_idx: int = orig_path.find(":")
	if colon_idx <= 0:
		return orig_path

	var node_part: String = orig_path.substr(0, colon_idx)
	var bone_part: String = orig_path.substr(colon_idx + 1)
	if not (node_part == "Skeleton3D" or node_part.ends_with("/Skeleton3D")):
		return orig_path

	var resolved_bone: String = resolve_target_bone_name(bone_part, available_bones)
	return "%s:%s" % [target_skeleton_rel_path, resolved_bone]
