class_name FakeCharacterVisual
extends CharacterVisualPort
## Doble de prueba que captura las llamadas de animación stepped y Blob Shadow
## emitidas por CharacterVisualCore sin instanciar nodos 3D ni shaders.

var last_state_name: String = ""
var last_stepped_time: float = 0.0
var animation_call_count: int = 0
var state_history: Array[String] = []

var last_shadow_world_y: float = 0.0
var last_shadow_scale: float = 0.0
var last_shadow_alpha: float = 0.0
var shadow_call_count: int = 0
var last_equipment_profile: Dictionary = {}
var equipment_call_count: int = 0
var last_combat_stance_enabled: bool = true
var combat_stance_call_count: int = 0


func apply_animation_state(state_name: String, stepped_time: float) -> void:
	last_state_name = state_name
	last_stepped_time = stepped_time
	animation_call_count += 1
	state_history.append(state_name)


func apply_blob_shadow(world_y: float, scale_factor: float, alpha: float) -> void:
	last_shadow_world_y = world_y
	last_shadow_scale = scale_factor
	last_shadow_alpha = alpha
	shadow_call_count += 1


func apply_equipment_visuals(visual_profile: Dictionary) -> void:
	last_equipment_profile = visual_profile.duplicate(true)
	equipment_call_count += 1


func apply_combat_stance_mode(enabled: bool) -> void:
	last_combat_stance_enabled = enabled
	combat_stance_call_count += 1
