class_name TestDuraznoPainterlyShader
extends GutTestLite
## Pruebas unitarias para el shader painterly con normal map de pinceladas en Durazno (Spec 100).

var _visual_pivot: Node3D
var _parent_body: Node3D
var _config: CharacterVisualConfig


func before_each() -> void:
	_visual_pivot = Node3D.new()
	_parent_body = Node3D.new()
	_config = CharacterVisualConfig.new()


func after_each() -> void:
	if _visual_pivot != null:
		_visual_pivot.free()
		_visual_pivot = null
	if _parent_body != null:
		_parent_body.free()
		_parent_body = null


func test_painterly_shader_and_normal_map_exist() -> void:
	var shader_path := "res://assets/shaders/painterly_character.gdshader"
	var normal_path := "res://assets/models/characters/durazno/tex_painterly_brush_normal.png"
	assert_true(ResourceLoader.exists(shader_path), "Debe existir painterly_character.gdshader")
	assert_true(ResourceLoader.exists(normal_path), "Debe existir tex_painterly_brush_normal.png")

	var shader := load(shader_path) as Shader
	var normal_tex := load(normal_path) as Texture2D
	assert_not_null(shader, "El shader painterly debe cargarse como Shader")
	assert_not_null(normal_tex, "El mapa de normales debe cargarse como Texture2D")


func test_durazno_defaults_to_retro_shader() -> void:
	_config.model_resource_path = _config.durazno_model_resource_path
	var adapter := GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)
	assert_false(adapter.enable_painterly_shader, "enable_painterly_shader debe estar desactivado por defecto")
	assert_eq(adapter._painterly_materials.size(), 0, "Durazno debe usar el shader retro por defecto")


func test_durazno_uses_painterly_shader_with_silhouette() -> void:
	_config.model_resource_path = _config.durazno_model_resource_path
	var adapter := GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)
	adapter.enable_painterly_shader = true

	assert_true(adapter._painterly_materials.size() > 0, "Durazno debe registrar materiales painterly al activarlo")
	var expected_shader := load("res://assets/shaders/painterly_character.gdshader") as Shader
	for entry in adapter._painterly_materials:
		var sm: ShaderMaterial = entry.get("mat") as ShaderMaterial
		assert_not_null(sm, "Cada entrada painterly debe tener un ShaderMaterial")
		assert_eq(sm.shader, expected_shader, "El material debe usar painterly_character.gdshader")
		assert_not_null(sm.get_shader_parameter("brush_normal_map"), "Debe tener brush_normal_map asignado")
		assert_eq(sm.next_pass, adapter.get_silhouette_material(), "Debe conservar next_pass de silueta X-Ray")


func test_painterly_export_live_preview_updates_uniforms() -> void:
	_config.model_resource_path = _config.durazno_model_resource_path
	var adapter := GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)
	adapter.enable_painterly_shader = true

	adapter.painterly_brush_scale = 3.8
	adapter.painterly_normal_strength = 3.0
	adapter.painterly_paint_variation = 0.40
	adapter.painterly_shadow_tint = Color(0.50, 0.40, 0.65, 1.0)
	adapter.painterly_lit_tint = Color(1.08, 1.04, 0.96, 1.0)

	var first_entry: Dictionary = adapter._painterly_materials[0]
	var sm: ShaderMaterial = first_entry.get("mat") as ShaderMaterial
	var is_body: bool = bool(first_entry.get("is_body", false))
	var expected_strength: float = 3.0 * (0.72 if is_body else 1.0)
	var expected_var: float = 0.40 * (0.65 if is_body else 1.0)

	assert_almost_eq(float(sm.get_shader_parameter("brush_scale")), 3.8, 0.01, "brush_scale debe actualizarse en vivo")
	assert_almost_eq(float(sm.get_shader_parameter("normal_strength")), expected_strength, 0.01, "normal_strength debe actualizarse en vivo")
	assert_almost_eq(float(sm.get_shader_parameter("paint_variation")), expected_var, 0.01, "paint_variation debe actualizarse en vivo")
	assert_eq(sm.get_shader_parameter("shadow_tint"), Color(0.50, 0.40, 0.65, 1.0), "shadow_tint debe actualizarse en vivo")
	assert_eq(sm.get_shader_parameter("lit_tint"), Color(1.08, 1.04, 0.96, 1.0), "lit_tint debe actualizarse en vivo")


func test_non_durazno_uses_retro_shader() -> void:
	var adapter := GodotCharacterVisualAdapter.new(_visual_pivot, _parent_body, _config)
	assert_eq(adapter._painterly_materials.size(), 0, "Modelos que no son Durazno no deben usar el shader painterly")
