class_name ContextualCameraCore
extends RefCounted
## Selector contextual puro de preset de cámara (sin SceneTree).
## Prioridad: Interacción con NPC (ACTION) > Pelea con Boss (PANORAMIC) > Defecto (DEFAULT).

var _last_preset: FollowCameraConfig.Preset = FollowCameraConfig.Preset.DEFAULT
var _has_initialized: bool = false


func resolve_preset(in_boss_combat: bool, in_npc_interaction: bool) -> FollowCameraConfig.Preset:
	if in_npc_interaction:
		return FollowCameraConfig.Preset.ACTION
	if in_boss_combat:
		return FollowCameraConfig.Preset.PANORAMIC
	return FollowCameraConfig.Preset.DEFAULT


func step_context(in_boss_combat: bool, in_npc_interaction: bool) -> Dictionary:
	var next_preset: FollowCameraConfig.Preset = resolve_preset(in_boss_combat, in_npc_interaction)
	var changed: bool = (not _has_initialized) or (next_preset != _last_preset)
	_has_initialized = true
	_last_preset = next_preset
	return {
		"changed": changed,
		"preset": next_preset,
	}


func get_last_preset() -> FollowCameraConfig.Preset:
	return _last_preset


func reset() -> void:
	_last_preset = FollowCameraConfig.Preset.DEFAULT
	_has_initialized = false
