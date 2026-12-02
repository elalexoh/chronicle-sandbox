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


## Radio actual de la esfera de energía en la mano durante la carga [0.0, 1.0].
## Crece desde un núcleo mínimo hasta max_radius y pulsa suavemente al estar lista.
static func calculate_charge_sphere_radius(progress: float, time_sec: float, max_radius: float, is_ready: bool) -> float:
	var p: float = clampf(progress, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - p, 2.0)
	var base_r: float = maxf(0.0, max_radius) * lerpf(0.18, 1.0, eased)
	if is_ready:
		base_r *= 1.0 + (0.12 * sin(time_sec * 14.0))
	return base_r


## Calcula posición radial y opacidad de una línea cinética convergente desde el exterior hacia la mano.
static func calculate_kinetic_line_sample(
	line_idx: int,
	line_count: int,
	time_sec: float,
	speed: float,
	outer_radius: float
) -> Dictionary:
	var count: int = maxi(1, line_count)
	var golden_angle: float = PI * (3.0 - sqrt(5.0))
	var y: float = 1.0 - ((float(line_idx) + 0.5) / float(count)) * 2.0
	var r_xz: float = sqrt(maxf(0.0, 1.0 - y * y))
	var theta: float = golden_angle * float(line_idx)
	var dir := Vector3(cos(theta) * r_xz, y, sin(theta) * r_xz).normalized()

	var phase: float = fposmod(time_sec * maxf(0.1, speed) + (float(line_idx) / float(count)), 1.0)
	var dist: float = lerpf(maxf(0.1, outer_radius), 0.04, phase)

	var alpha: float = 1.0
	if phase < 0.2:
		alpha = phase / 0.2
	elif phase > 0.78:
		alpha = (1.0 - phase) / 0.22

	var line_len: float = lerpf(0.10, 0.28, phase)
	return {
		"direction": dir,
		"distance": dist,
		"alpha": clampf(alpha, 0.0, 1.0),
		"length": line_len,
	}


## Evalúa la orientación objetivo (Basis) de la espada en espacio del personaje (CharacterRoot)
## siguiendo el principio Sword-First: planos horizontales puros para ATTACK_1/2 y CHARGE_ATTACK,
## y planos verticales sagitales puros para ATTACK_3 y JUMP_ATTACK.
static func evaluate_sword_target_basis(state_name: String, normalized_t: float) -> Basis:
	var t: float = clampf(normalized_t, 0.0, 1.0)
	var w: float = calculate_whip_curve(t)
	match state_name:
		"ATTACK_1":
			var yaw_rad: float = deg_to_rad(lerpf(-72.0, 78.0, w))
			return Basis.from_euler(Vector3(0.0, yaw_rad, deg_to_rad(-6.0)))
		"ATTACK_2":
			var yaw_rad: float = deg_to_rad(lerpf(78.0, -78.0, w))
			return Basis.from_euler(Vector3(0.0, yaw_rad, deg_to_rad(6.0)))
		"ATTACK_3":
			var pitch_rad: float = deg_to_rad(lerpf(-78.0, 22.0, clampf(w, 0.0, 1.0)))
			return Basis.from_euler(Vector3(pitch_rad, 0.0, 0.0))
		"CHARGE_ATTACK":
			return Basis.IDENTITY
		"JUMP_ATTACK":
			return Basis.from_euler(Vector3(deg_to_rad(38.0), 0.0, 0.0))
		_:
			return Basis.IDENTITY


## Dirección objetivo del brazo derecho en espacio de CharacterRoot para que el brazo
## recorra visiblemente todo el arco horizontal/vertical detrás de la espada.
static func evaluate_arm_target_direction(state_name: String, normalized_t: float) -> Vector3:
	var t: float = clampf(normalized_t, 0.0, 1.0)
	var w: float = calculate_whip_curve(t)
	match state_name:
		"ATTACK_1":
			var yaw: float = deg_to_rad(lerpf(-72.0, 78.0, w))
			return Vector3(sin(yaw), -0.10, cos(yaw)).normalized()
		"ATTACK_2":
			var yaw: float = deg_to_rad(lerpf(78.0, -78.0, w))
			return Vector3(sin(yaw), -0.10, cos(yaw)).normalized()
		"ATTACK_3":
			var pitch: float = deg_to_rad(lerpf(-78.0, 35.0, clampf(w, 0.0, 1.0)))
			return (Basis.from_euler(Vector3(pitch, 0.0, 0.0)) * Vector3.BACK).normalized()
		"CHARGE_ATTACK":
			return Vector3(0.15, -0.08, 0.98).normalized()
		"JUMP_ATTACK":
			return Vector3(0.0, -0.55, 0.83).normalized()
		_:
			return Vector3(0.0, -0.20, 0.98).normalized()


static func evaluate_torso_target_euler(state_name: String, normalized_t: float) -> Vector3:
	var t: float = clampf(normalized_t, 0.0, 1.0)
	var w: float = calculate_whip_curve(t)
	match state_name:
		"ATTACK_1":
			return Vector3(deg_to_rad(8.0), deg_to_rad(lerpf(-26.0, 28.0, w)), 0.0)
		"ATTACK_2":
			return Vector3(deg_to_rad(8.0), deg_to_rad(lerpf(28.0, -28.0, w)), 0.0)
		"ATTACK_3":
			return Vector3(deg_to_rad(lerpf(-16.0, 24.0, clampf(w, 0.0, 1.0))), 0.0, 0.0)
		_:
			return Vector3.ZERO
