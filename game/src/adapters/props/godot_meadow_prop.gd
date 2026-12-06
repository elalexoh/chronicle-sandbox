@tool
class_name GodotMeadowProp
extends Node3D
## Adaptador @tool para props de prado que aplica tree_leaves.gdshader a las superficies con hojas (Spec 169, 180).

const MeadowPropFoliageConfigScript := preload("res://src/core/props/meadow_prop_foliage_config.gd")

const MAT_BUSH_PATH: String = "res://assets/materials/terrain_meadow_props/leaves_bush_mat.tres"
const MAT_LETTUCE_PATH: String = "res://assets/materials/terrain_meadow_props/leaves_lettuce_mat.tres"
const MAT_APPLE_PATH: String = "res://assets/materials/terrain_meadow_props/leaves_apple_mat.tres"

@export_group("Hojas (Tree Leaves Shader)")
@export var override_leaves_material: ShaderMaterial = null:
	set(value):
		override_leaves_material = value
		_instance_leaves_material = null
		apply_leaf_materials()

@export_group("Estilo de Follaje (Instancia)")
@export var override_foliage_style: bool = false:
	set(value):
		override_foliage_style = value
		if not override_foliage_style:
			_instance_leaves_material = null
		apply_leaf_materials()

@export var foliage_color: Color = MeadowPropFoliageConfigScript.DEFAULT_COLOR:
	set(value):
		foliage_color = value
		apply_leaf_materials()

@export var foliage_alpha_texture: Texture2D = null:
	set(value):
		foliage_alpha_texture = value
		apply_leaf_materials()

@export_range(0.05, 2.5, 0.01) var foliage_leaves_scale: float = MeadowPropFoliageConfigScript.DEFAULT_LEAVES_SCALE:
	set(value):
		foliage_leaves_scale = MeadowPropFoliageConfigScript.clamp_leaves_scale(value)
		apply_leaf_materials()

@export_range(0.1, 0.95, 0.01) var foliage_alpha_cutout: float = MeadowPropFoliageConfigScript.DEFAULT_ALPHA_CUTOUT:
	set(value):
		foliage_alpha_cutout = MeadowPropFoliageConfigScript.clamp_alpha_cutout(value)
		apply_leaf_materials()

@export_range(0.0, 2.0, 0.05) var foliage_leaf_bend_amount: float = MeadowPropFoliageConfigScript.DEFAULT_LEAF_BEND:
	set(value):
		foliage_leaf_bend_amount = MeadowPropFoliageConfigScript.clamp_leaf_bend(value)
		apply_leaf_materials()

@export_range(1.0, 8.0, 1.0) var foliage_light_steps: float = MeadowPropFoliageConfigScript.DEFAULT_LIGHT_STEPS:
	set(value):
		foliage_light_steps = MeadowPropFoliageConfigScript.clamp_light_steps(value)
		apply_leaf_materials()

var _instance_leaves_material: ShaderMaterial = null
var _instance_source_material: ShaderMaterial = null


func _ready() -> void:
	apply_leaf_materials()


func _resolve_target_material(base_mat: Material) -> Material:
	if base_mat == null:
		return null
	if not override_foliage_style:
		return base_mat
	var base_shader_mat := base_mat as ShaderMaterial
	if base_shader_mat == null:
		return base_mat
	if _instance_leaves_material == null or _instance_source_material != base_shader_mat:
		_instance_source_material = base_shader_mat
		_instance_leaves_material = base_shader_mat.duplicate() as ShaderMaterial
	if _instance_leaves_material == null:
		return base_mat
	var resolved: Dictionary = MeadowPropFoliageConfigScript.resolve_params(
		true,
		foliage_color,
		foliage_leaves_scale,
		foliage_alpha_cutout,
		foliage_leaf_bend_amount,
		foliage_light_steps
	)
	_instance_leaves_material.set_shader_parameter("color", resolved["color"])
	_instance_leaves_material.set_shader_parameter("leaves_scale", resolved["leaves_scale"])
	_instance_leaves_material.set_shader_parameter("alpha_cutout", resolved["alpha_cutout"])
	_instance_leaves_material.set_shader_parameter("leaf_bend_amount", resolved["leaf_bend_amount"])
	_instance_leaves_material.set_shader_parameter("light_steps", resolved["light_steps"])
	if foliage_alpha_texture != null:
		_instance_leaves_material.set_shader_parameter("alpha", foliage_alpha_texture)
	else:
		var base_alpha: Variant = base_shader_mat.get_shader_parameter("alpha")
		if base_alpha != null:
			_instance_leaves_material.set_shader_parameter("alpha", base_alpha)
	return _instance_leaves_material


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
					var base_mat: Material = null
					if m_name.begins_with("M_Leaves_Bush"):
						base_mat = override_leaves_material if override_leaves_material != null else bush_mat
					elif m_name.begins_with("M_Leaves_Lettuce"):
						base_mat = override_leaves_material if override_leaves_material != null else lettuce_mat
					elif m_name.begins_with("M_Leaves_Apple"):
						base_mat = override_leaves_material if override_leaves_material != null else apple_mat
					var target_mat: Material = _resolve_target_material(base_mat)
					if target_mat != null:
						mi.set_surface_override_material(s_idx, target_mat)
		for ch: Node in cur.get_children():
			stack.append(ch)
