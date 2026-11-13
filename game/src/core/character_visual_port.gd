class_name CharacterVisualPort
extends RefCounted
## Puerto abstracto que desacopla la lógica de animación y sombra (`CharacterVisualCore`)
## de los nodos 3D y materiales concretos de Godot (`GodotCharacterVisualAdapter`).


func apply_animation_state(_state_name: String, _stepped_time: float) -> void:
	pass


func apply_blob_shadow(_world_y: float, _scale_factor: float, _alpha: float) -> void:
	pass


func apply_equipment_visuals(_visual_profile: Dictionary) -> void:
	pass
