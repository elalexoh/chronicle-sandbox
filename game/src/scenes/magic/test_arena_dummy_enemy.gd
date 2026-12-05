class_name TestArenaDummyEnemy
extends Area3D
## Enemigo estático de prueba en el grupo "enemies" para TestArena.tscn.
## Registra el daño recibido y muestra retroalimentación visual inmediata.

@export var enemy_name: String = "Cristal Objetivo"
@export var base_color: Color = Color(0.85, 0.25, 0.35, 1.0)

var total_damage_taken: float = 0.0
var hit_count: int = 0
var _flash_timer: float = 0.0

@onready var _mesh: MeshInstance3D = $EnemyMesh
@onready var _label: Label3D = $DamageLabel


func _ready() -> void:
	if not is_in_group("enemies"):
		add_to_group("enemies")
	_apply_color(base_color)
	_refresh_label(0.0)


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_apply_color(base_color)


func take_damage(amount: float, hit_color: Color = Color.WHITE) -> void:
	total_damage_taken += amount
	hit_count += 1
	_flash_timer = 0.14
	_apply_color(hit_color)
	_refresh_label(amount)


func _apply_color(color: Color) -> void:
	if _mesh == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.4
	_mesh.material_override = mat


func _refresh_label(last_hit: float) -> void:
	if _label == null:
		return
	_label.text = "%s\nGolpes: %d | Último: %.0f | Total: %.0f" % [
		enemy_name,
		hit_count,
		last_hit,
		total_damage_taken
	]
