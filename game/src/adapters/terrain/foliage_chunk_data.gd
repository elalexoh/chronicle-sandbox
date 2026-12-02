@tool
class_name FoliageChunkData
extends Resource
## Recurso serializable (.tres) para almacenar instancias de follaje por chunk y preset.

@export var entries: Dictionary = {} ## String ("cx,cz|preset_id") -> Array[Transform3D]
