class_name DryGrassPatchesCore
extends RefCounted

## Lógica pura de empaquetado, validación y evaluación determinista de parches de pasto seco.
## Cero dependencias de SceneTree o nodos de Godot para permitir pruebas headless rápidas.

const MAX_PATCHES: int = 16


## Empaqueta una lista de parches explícitos en arrays de tamaño fijo (MAX_PATCHES)
## listos para enviar como uniforms a los shaders de suelo y pasto.
## Cada diccionario debe contener:
## - "position_xz": Vector2
## - "radius": float (> 0.0; valores <= 0.0 se filtran)
## - "intensity": float (clamp 0.0..1.0)
## - "softness": float (clamp 0.001..1.0)
static func pack_patches(patches: Array[Dictionary]) -> Dictionary:
	var packed_zones := PackedVector4Array()
	packed_zones.resize(MAX_PATCHES)
	packed_zones.fill(Vector4.ZERO)

	var packed_softness := PackedFloat32Array()
	packed_softness.resize(MAX_PATCHES)
	packed_softness.fill(0.0)

	var valid_count: int = 0
	for patch in patches:
		if valid_count >= MAX_PATCHES:
			break
		var radius: float = float(patch.get("radius", 0.0))
		if radius <= 0.0:
			continue
		var pos_xz: Vector2 = patch.get("position_xz", Vector2.ZERO)
		var intensity: float = clampf(float(patch.get("intensity", 1.0)), 0.0, 1.0)
		var softness: float = clampf(float(patch.get("softness", 0.45)), 0.001, 1.0)

		packed_zones[valid_count] = Vector4(pos_xz.x, pos_xz.y, radius, intensity)
		packed_softness[valid_count] = softness
		valid_count += 1

	return {
		"count": valid_count,
		"patches": packed_zones,
		"softness": packed_softness,
	}


## Cuantiza el factor de sequedad en escalones discretos estilo retro NDS cuando steps >= 2.0.
## Si steps < 2.0, mantiene la transición suave continua en [0.0, 1.0].
static func quantize_dryness(value: float, steps: float) -> float:
	var clamped: float = clampf(value, 0.0, 1.0)
	if steps < 2.0:
		return clamped
	return clampf(floorf(clamped * steps + 0.5) / steps, 0.0, 1.0)


## Evalúa de forma determinista en CPU la contribución de un parche circular en world_xz,
## replicando la fórmula smoothstep del shader compartido.
static func evaluate_patch_dryness(
	world_xz: Vector2,
	center_xz: Vector2,
	radius: float,
	intensity: float,
	softness: float
) -> float:
	if radius <= 0.0 or intensity <= 0.0:
		return 0.0
	var clamped_intensity: float = clampf(intensity, 0.0, 1.0)
	var clamped_softness: float = clampf(softness, 0.001, 1.0)
	var dist: float = world_xz.distance_to(center_xz)
	if dist >= radius:
		return 0.0
	var soft_width: float = maxf(clamped_softness * radius, 0.001)
	var inner_edge: float = maxf(radius - soft_width, 0.0)
	var falloff: float = 1.0 - _smoothstep(inner_edge, radius, dist)
	return clampf(falloff * clamped_intensity, 0.0, 1.0)


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	if edge1 <= edge0:
		return 1.0 if x >= edge1 else 0.0
	var t: float = clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
