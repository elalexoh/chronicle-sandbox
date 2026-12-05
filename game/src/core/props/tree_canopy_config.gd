class_name TreeCanopyConfig
extends RefCounted

## Configuración pura para validar y resolver parámetros de frondosidad de copa en árboles.

const MIN_LEAVES_SCALE: float = 0.3
const MAX_LEAVES_SCALE: float = 2.5
const DEFAULT_LEAVES_SCALE: float = 1.0

const MIN_ALPHA_CUTOUT: float = 0.1
const MAX_ALPHA_CUTOUT: float = 0.95
const DEFAULT_ALPHA_CUTOUT: float = 0.5

const MIN_LIGHT_STEPS: float = 1.0
const MAX_LIGHT_STEPS: float = 8.0
const DEFAULT_LIGHT_STEPS: float = 5.0

const MIN_LEAF_BEND: float = 0.0
const MAX_LEAF_BEND: float = 2.0
const DEFAULT_LEAF_BEND: float = 0.7


static func clamp_leaves_scale(value: float) -> float:
	return clampf(value, MIN_LEAVES_SCALE, MAX_LEAVES_SCALE)


static func clamp_alpha_cutout(value: float) -> float:
	return clampf(value, MIN_ALPHA_CUTOUT, MAX_ALPHA_CUTOUT)


static func clamp_light_steps(value: float) -> float:
	return clampf(value, MIN_LIGHT_STEPS, MAX_LIGHT_STEPS)


static func clamp_leaf_bend(value: float) -> float:
	return clampf(value, MIN_LEAF_BEND, MAX_LEAF_BEND)


static func resolve_params(
	override_enabled: bool,
	custom_scale: float,
	custom_cutout: float,
	base_scale: float = DEFAULT_LEAVES_SCALE,
	base_cutout: float = DEFAULT_ALPHA_CUTOUT
) -> Dictionary:
	if not override_enabled:
		return {
			"leaves_scale": clamp_leaves_scale(base_scale),
			"alpha_cutout": clamp_alpha_cutout(base_cutout),
		}
	return {
		"leaves_scale": clamp_leaves_scale(custom_scale),
		"alpha_cutout": clamp_alpha_cutout(custom_cutout),
	}


static func resolve_style_params(
	override_enabled: bool,
	custom_color: Color,
	custom_light_steps: float,
	custom_leaf_bend: float,
	base_color: Color = Color(0.365, 0.659, 0.176, 1.0),
	base_light_steps: float = DEFAULT_LIGHT_STEPS,
	base_leaf_bend: float = DEFAULT_LEAF_BEND
) -> Dictionary:
	if not override_enabled:
		return {
			"color": base_color,
			"light_steps": clamp_light_steps(base_light_steps),
			"leaf_bend_amount": clamp_leaf_bend(base_leaf_bend),
		}
	return {
		"color": custom_color,
		"light_steps": clamp_light_steps(custom_light_steps),
		"leaf_bend_amount": clamp_leaf_bend(custom_leaf_bend),
	}
