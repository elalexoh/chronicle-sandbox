class_name MeadowPropFoliageConfig
extends RefCounted

## Configuración pura para validar y resolver parámetros de color y shader de hojas en props de prado.

const MIN_LEAVES_SCALE: float = 0.05
const MAX_LEAVES_SCALE: float = 2.5
const DEFAULT_LEAVES_SCALE: float = 0.22

const MIN_ALPHA_CUTOUT: float = 0.1
const MAX_ALPHA_CUTOUT: float = 0.95
const DEFAULT_ALPHA_CUTOUT: float = 0.5

const MIN_LEAF_BEND: float = 0.0
const MAX_LEAF_BEND: float = 2.0
const DEFAULT_LEAF_BEND: float = 0.45

const MIN_LIGHT_STEPS: float = 1.0
const MAX_LIGHT_STEPS: float = 8.0
const DEFAULT_LIGHT_STEPS: float = 4.0

const DEFAULT_COLOR: Color = Color(0.24, 0.36, 0.22, 1.0)


static func clamp_leaves_scale(value: float) -> float:
	return clampf(value, MIN_LEAVES_SCALE, MAX_LEAVES_SCALE)


static func clamp_alpha_cutout(value: float) -> float:
	return clampf(value, MIN_ALPHA_CUTOUT, MAX_ALPHA_CUTOUT)


static func clamp_leaf_bend(value: float) -> float:
	return clampf(value, MIN_LEAF_BEND, MAX_LEAF_BEND)


static func clamp_light_steps(value: float) -> float:
	return clampf(value, MIN_LIGHT_STEPS, MAX_LIGHT_STEPS)


static func resolve_params(
	override_enabled: bool,
	custom_color: Color,
	custom_leaves_scale: float,
	custom_alpha_cutout: float,
	custom_leaf_bend: float,
	custom_light_steps: float,
	base_color: Color = DEFAULT_COLOR,
	base_leaves_scale: float = DEFAULT_LEAVES_SCALE,
	base_alpha_cutout: float = DEFAULT_ALPHA_CUTOUT,
	base_leaf_bend: float = DEFAULT_LEAF_BEND,
	base_light_steps: float = DEFAULT_LIGHT_STEPS
) -> Dictionary:
	if not override_enabled:
		return {
			"color": base_color,
			"leaves_scale": clamp_leaves_scale(base_leaves_scale),
			"alpha_cutout": clamp_alpha_cutout(base_alpha_cutout),
			"leaf_bend_amount": clamp_leaf_bend(base_leaf_bend),
			"light_steps": clamp_light_steps(base_light_steps),
		}
	return {
		"color": custom_color,
		"leaves_scale": clamp_leaves_scale(custom_leaves_scale),
		"alpha_cutout": clamp_alpha_cutout(custom_alpha_cutout),
		"leaf_bend_amount": clamp_leaf_bend(custom_leaf_bend),
		"light_steps": clamp_light_steps(custom_light_steps),
	}
