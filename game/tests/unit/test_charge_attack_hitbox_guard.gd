class_name TestChargeAttackHitboxGuard
extends GutTestLite
## Pruebas unitarias para validar que el indicador cilíndrico morado de carga
## solo sea visible cuando 'show_debug_hitbox' esté activado.

var _visual_pivot: Node3D
var _parent_body: Node3D
var _config: CharacterVisualConfig


func before_each() -> void:
	_visual_pivot = Node3D.new()
	_parent_body = Node3D.new()
	_config = CharacterVisualConfig.new()
	_config.slash_trail_enabled = true
	_config.show_debug_hitbox = false


func after_each() -> void:
	if _visual_pivot != null:
		_visual_pivot.free()
		_visual_pivot = null
	if _parent_body != null:
		_parent_body.free()
		_parent_body = null


func test_charging_ring_hidden_by_default_in_gameplay() -> void:
	## RF-01 / RF-02: Con show_debug_hitbox = false, STATE_CHARGING no debe mostrar el mesh morado
	_config.show_debug_hitbox = false
	var adapter := GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)
	var slash_mesh := adapter.get_slash_effect_mesh()
	assert_not_null(slash_mesh, "El mesh de efecto de corte/hitbox debe existir")

	adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGING, 0.25)
	assert_false(
		slash_mesh.visible,
		"En gameplay normal (show_debug_hitbox=false), el mesh cilíndrico morado debe permanecer invisible en STATE_CHARGING"
	)


func test_charging_ring_visible_when_debug_hitbox_enabled() -> void:
	## RF-03: Con show_debug_hitbox = true, STATE_CHARGING debe mostrar el mesh morado pulsante
	_config.show_debug_hitbox = true
	var adapter := GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)
	var slash_mesh := adapter.get_slash_effect_mesh()
	assert_not_null(slash_mesh, "El mesh de efecto de corte/hitbox debe existir")

	adapter.apply_animation_state(CharacterVisualConfig.STATE_CHARGING, 0.25)
	assert_true(
		slash_mesh.visible,
		"Con show_debug_hitbox=true, el mesh cilíndrico morado debe ser visible en STATE_CHARGING para propósitos de debug"
	)
