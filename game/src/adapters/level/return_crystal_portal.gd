class_name ReturnCrystalPortal
extends Node3D
## Puerta con Cristal Mágico que permite regresar al HUB Central (Plaza del Reino).
## Incorpora marco de arco luminoso, cristal flotante con animación sutil de levitación,
## cartel 3D billboard y sensor Area3D de proximidad e interacción.

signal return_requested()

const PATH_HUB_SCENE: String = "res://levels/hub/hub_level.tscn"

@export var portal_color: Color = Color(0.3, 0.75, 1.0, 1.0)
@export var prompt_text: String = "🌀 PUERTA AL REINO (HUB) 🌀\n[Presiona E / Enter / (B)] para volver al HUB usando el Cristal"

var _area: Area3D
var _label: Label3D
var _crystal_mesh: MeshInstance3D
var _is_player_near: bool = false
var _float_time: float = 0.0


func _ready() -> void:
	_build_portal_visuals()
	_build_trigger_area()


func _build_portal_visuals() -> void:
	var frame_mesh := MeshInstance3D.new()
	frame_mesh.name = "ArchMesh"
	var torus := TorusMesh.new()
	torus.inner_radius = 1.1
	torus.outer_radius = 1.45
	frame_mesh.mesh = torus
	frame_mesh.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	frame_mesh.position = Vector3(0.0, 1.4, 0.0)

	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = portal_color
	fmat.emission_enabled = true
	fmat.emission = portal_color
	fmat.emission_energy_multiplier = 1.0
	frame_mesh.material_override = fmat
	add_child(frame_mesh)

	_crystal_mesh = MeshInstance3D.new()
	_crystal_mesh.name = "FloatingCrystal"
	var prism := BoxMesh.new()
	prism.size = Vector3(0.35, 0.7, 0.35)
	_crystal_mesh.mesh = prism
	_crystal_mesh.position = Vector3(0.0, 1.3, 0.0)

	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.6, 0.9, 1.0, 0.9)
	cmat.emission_enabled = true
	cmat.emission = Color(0.3, 0.8, 1.0, 1.0)
	cmat.emission_energy_multiplier = 1.8
	_crystal_mesh.material_override = cmat
	add_child(_crystal_mesh)

	_label = Label3D.new()
	_label.name = "PortalLabel"
	_label.position = Vector3(0.0, 2.7, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.modulate = portal_color
	_label.font_size = 24
	_label.text = "PUERTA AL REINO (HUB)\n[Cristal de Retorno]"
	add_child(_label)


func _build_trigger_area() -> void:
	_area = Area3D.new()
	_area.name = "PortalTrigger"
	var col := CollisionShape3D.new()
	col.name = "Shape"
	var sphere := SphereShape3D.new()
	sphere.radius = 2.4
	col.shape = sphere
	col.position = Vector3(0.0, 1.0, 0.0)
	_area.add_child(col)

	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)
	add_child(_area)


func _process(delta: float) -> void:
	_float_time += delta * 2.0
	if _crystal_mesh != null:
		_crystal_mesh.position.y = 1.3 + sin(_float_time) * 0.08
		_crystal_mesh.rotation.y += delta * 1.2


func _on_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D or body.name == "Player" or body.name == "PlayerCharacter":
		_is_player_near = true


func _on_body_exited(body: Node3D) -> void:
	if body is CharacterBody3D or body.name == "Player" or body.name == "PlayerCharacter":
		_is_player_near = false


func is_player_near() -> bool:
	return _is_player_near


func trigger_return() -> void:
	return_requested.emit()
	var tree := get_tree()
	if tree != null:
		tree.change_scene_to_file(PATH_HUB_SCENE)
