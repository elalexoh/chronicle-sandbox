# Recetas Godot 4.x para Game Feel & Juice

Fragmentos de referencia listos para adaptar en `game/src/adapters/` y `game/assets/shaders/`.

## 1. Squash & Stretch Seguro en `VisualPivot`

```gdscript
var _squash_tween: Tween = null

func play_squash_stretch(target_scale: Vector3, duration: float = 0.16) -> void:
	if not is_inside_tree() or _visual_pivot == null:
		return
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_visual_pivot.scale = target_scale
	_squash_tween = create_tween()
	_squash_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(_visual_pivot, "scale", Vector3.ONE, duration)
```

Valores sugeridos:
- **Salto**: `Vector3(0.84, 1.24, 0.84)` en `0.14s`
- **Aterrizaje**: `Vector3(1.22, 0.76, 1.22)` en `0.16s`
- **Golpe recibido**: `Vector3(1.18, 0.85, 1.18)` en `0.12s`

---

## 2. Hit Flash en Shader Retro NDS (`.gdshader`)

```glsl
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 hit_flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	vec3 base_col = tex.rgb;
	// ... lógica vertex_lighting / saturation_boost ...
	ALBEDO = mix(base_col, hit_flash_color.rgb, hit_flash);
	EMISSION = hit_flash_color.rgb * hit_flash * 0.65;
}
```

Activación desde el adaptador (2-3 frames):
```gdscript
func trigger_hit_flash(duration: float = 0.05) -> void:
	if not is_inside_tree() or _shader_material == null:
		return
	_shader_material.set_shader_parameter("hit_flash", 1.0)
	var tw := create_tween()
	tw.tween_interval(duration)
	tw.tween_callback(func() -> void:
		if _shader_material != null:
			_shader_material.set_shader_parameter("hit_flash", 0.0)
	)
```

---

## 3. Camera Trauma Shake (3D)

```gdscript
@export_group("Camera Juice")
@export_range(0.0, 1.0) var max_shake_offset: float = 0.35
@export_range(0.5, 5.0) var trauma_decay: float = 2.2

var _trauma: float = 0.0
var _shake_time: float = 0.0

func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)

func _apply_camera_shake(delta: float, camera: Camera3D) -> void:
	if _trauma <= 0.001:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		return
	_trauma = maxf(0.0, _trauma - trauma_decay * delta)
	_shake_time += delta * 45.0
	var intensity: float = _trauma * _trauma * max_shake_offset
	camera.h_offset = sin(_shake_time * 1.7) * intensity
	camera.v_offset = cos(_shake_time * 2.3) * intensity
```

---

## 4. Ghost Health Bar (UI)

```gdscript
var _ghost_tween: Tween = null

func set_hp_animated(current: float, maximum: float, hp_bar: ProgressBar, ghost_bar: ProgressBar) -> void:
	var ratio: float = clampf(current / maxf(maximum, 1.0), 0.0, 1.0) * 100.0
	hp_bar.value = ratio
	if not is_inside_tree():
		ghost_bar.value = ratio
		return
	if _ghost_tween != null and _ghost_tween.is_valid():
		_ghost_tween.kill()
	_ghost_tween = create_tween()
	_ghost_tween.tween_interval(0.15)
	_ghost_tween.tween_property(ghost_bar, "value", ratio, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
```

---

## 5. Audio con Variación de Pitch

```gdscript
func play_sfx_varied(player: AudioStreamPlayer3D, min_pitch: float = 0.92, max_pitch: float = 1.08) -> void:
	if player == null or player.stream == null:
		return
	player.pitch_scale = randf_range(min_pitch, max_pitch)
	player.play()
```
