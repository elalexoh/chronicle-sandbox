class_name CombatMotionCurves
extends RefCounted
## Curvas matemáticas puras para animación de combate Action-RPG estilo anime/retro:
## Proporciona cálculo de latigazo elástico (anticipación, corte explosivo y amortiguación inercial)
## y perfiles de opacidad para estelas de espada (slash trails) sin acoplamiento a nodos.


## Curva de latigazo elástico normalizada:
## - [0.0, 0.20]: Anticipación elástica hacia atrás (tensión previa, valor negativo hasta -0.25).
## - [0.20, 0.55]: Tajo explosivo a máxima velocidad que rebasa levemente el objetivo (hasta 1.10).
## - [0.55, 1.00]: Freno con amortiguación inercial y retorno elástico a la postura de reposo (1.00).
static func calculate_whip_curve(progress: float) -> float:
	var p: float = clampf(progress, 0.0, 1.0)
	if p < 0.20:
		var u: float = p / 0.20
		return -0.25 * sin(u * PI * 0.5)
	elif p < 0.55:
		var u: float = (p - 0.20) / 0.35
		var t_snap: float = 1.0 - pow(1.0 - u, 3.0)
		return lerpf(-0.25, 1.10, t_snap)
	else:
		var u: float = (p - 0.55) / 0.45
		var damping: float = cos(u * PI * 0.5)
		return 1.00 + (0.10 * damping)


## Curva de opacidad (alpha) de la estela del corte:
## - [0.0, 0.15]: Invisible durante el inicio de la preparación (0.0).
## - [0.15, 0.25]: Aparición instantánea y nítida en el momento del tajo (0.0 -> 1.0).
## - [0.25, 0.60]: Meseta de máxima luminosidad con ligero declive (1.0 -> 0.75).
## - [0.60, 1.00]: Desvanecimiento suave de la estela residual (0.75 -> 0.0).
static func calculate_slash_alpha(progress: float) -> float:
	var p: float = clampf(progress, 0.0, 1.0)
	if p < 0.15:
		return 0.0
	elif p < 0.25:
		var u: float = (p - 0.15) / 0.10
		return u
	elif p < 0.60:
		var u: float = (p - 0.25) / 0.35
		return lerpf(1.0, 0.75, u)
	else:
		var u: float = (p - 0.60) / 0.40
		return lerpf(0.75, 0.0, u)
