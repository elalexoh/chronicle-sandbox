@tool
class_name GodotMeadowProp
extends Node3D
## Adaptador @tool para props de prado que aplica tree_leaves.gdshader a las superficies con hojas (Spec 169).

const MAT_BUSH_PATH: String = "res://assets/materials/terrain_meadow_props/leaves_bush_mat.tres"
const MAT_LETTUCE_PATH: String = "res://assets/materials/terrain_meadow_props/leaves_lettuce_mat.tres"
const MAT_APPLE_PATH: String = "res://assets/materials/terrain_meadow_props/leaves_apple_mat.tres"

@export_group("Hojas (Tree Leaves Shader)")
@export var override_leaves_material: ShaderMaterial = null:
	set(value):
		override_leaves_material = value
		apply_leaf_materials()


func _ready() -> void:
	apply_leaf_materials()


func apply_leaf_materials() -> void:
	var bush_mat: Material = ResourceLoader.load(MAT_BUSH_PATH) as Material if ResourceLoader.exists(MAT_BUSH_PATH) else null
	var lettuce_mat: Material = ResourceLoader.load(MAT_LETTUCE_PATH) as Material if ResourceLoader.exists(MAT_LETTUCE_PATH) else null
	var apple_mat: Material = ResourceLoader.load(MAT_APPLE_PATH) as Material if ResourceLoader.exists(MAT_APPLE_PATH) else null

	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				for s_idx: int in range(mi.mesh.get_surface_count()):
					var surf_mat: Material = mi.mesh.surface_get_material(s_idx)
					if surf_mat == null:
						continue
					var m_name: String = surf_mat.resource_name
					var target_mat: Material = null
					if m_name.begins_with("M_Leaves_Bush"):
						target_mat = override_leaves_material if override_leaves_material != null else bush_mat
					elif m_name.begins_with("M_Leaves_Lettuce"):
						target_mat = override_leaves_material if override_leaves_material != null else lettuce_mat
					elif m_name.begins_with("M_Leaves_Apple"):
						target_mat = override_leaves_material if override_leaves_material != null else apple_mat
					if target_mat != null:
						mi.set_surface_override_material(s_idx, target_mat)
		for ch: Node in cur.get_children():
			stack.append(ch)
