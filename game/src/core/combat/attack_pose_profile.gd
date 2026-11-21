@tool
class_name AttackPoseProfile
extends Resource
## Perfil de pose procedural para un golpe del combo cuerpo a cuerpo (Editor-First).
## Define las 3 poses clave en grados (Anticipación, Impacto Frontal y Seguimiento),
## la ventana activa de estela (after image) y la evaluación continua a 60 Hz.

@export_group("Timing & Trail Window")
@export_range(0.05, 0.40, 0.01) var anticipation_end_t: float = 0.20:
	set(value):
		anticipation_end_t = clampf(value, 0.05, 0.40)
		emit_changed()

@export_range(0.20, 0.70, 0.01) var impact_t: float = 0.35:
	set(value):
		impact_t = clampf(value, 0.20, 0.70)
		emit_changed()

@export_range(0.0, 1.0, 0.01) var trail_start_t: float = 0.16:
	set(value):
		trail_start_t = clampf(value, 0.0, 1.0)
		if trail_end_t < trail_start_t:
			trail_end_t = trail_start_t
		emit_changed()

@export_range(0.0, 1.0, 0.01) var trail_end_t: float = 0.78:
	set(value):
		trail_end_t = clampf(value, trail_start_t, 1.0)
		emit_changed()

@export_group("1. Anticipation Pose (Degrees)")
@export var anticipation_torso_rot_deg: Vector3 = Vector3.ZERO:
	set(value):
		anticipation_torso_rot_deg = value
		emit_changed()
@export var anticipation_right_arm_rot_deg: Vector3 = Vector3.ZERO:
	set(value):
		anticipation_right_arm_rot_deg = value
		emit_changed()
@export var anticipation_left_arm_rot_deg: Vector3 = Vector3.ZERO:
	set(value):
		anticipation_left_arm_rot_deg = value
		emit_changed()
@export var anticipation_sword_rot_deg: Vector3 = Vector3.ZERO:
	set(value):
		anticipation_sword_rot_deg = value
		emit_changed()

@export_group("2. Impact Pose — Front Slash (Degrees)")
@export var impact_torso_rot_deg: Vector3 = Vector3.ZERO:
	set(value):
		impact_torso_rot_deg = value
		emit_changed()
@export var impact_right_arm_rot_deg: Vector3 = Vector3.ZERO:
	set(value):
		impact_right_arm_rot_deg = value
		emit_changed()
@export var impact_left_arm_rot_deg: Vector3 = Vector3.ZERO:
	set(value):
		impact_left_arm_rot_deg = value
		emit_changed()
@export var impact_sword_rot_deg: Vector3 = Vector3.ZERO:
	set(value):
		impact_sword_rot_deg = value
		emit_changed()

@export_group("3. Follow-Through Pose (Degrees)")
@export var follow_torso_rot_deg: Vector3 = Vector3.ZERO:
	set(value):
		follow_torso_rot_deg = value
		emit_changed()
@export var follow_right_arm_rot_deg: Vector3 = Vector3.ZERO:
	set(value):
		follow_right_arm_rot_deg = value
		emit_changed()
@export var follow_left_arm_rot_deg: Vector3 = Vector3.ZERO:
	set(value):
		follow_left_arm_rot_deg = value
		emit_changed()
@export var follow_sword_rot_deg: Vector3 = Vector3.ZERO:
	set(value):
		follow_sword_rot_deg = value
		emit_changed()

@export_group("Optional Custom Motion Curve")
@export var custom_whip_curve: Curve = null:
	set(value):
		custom_whip_curve = value
		emit_changed()


func is_trail_active(normalized_t: float) -> bool:
	var t: float = clampf(normalized_t, 0.0, 1.0)
	var lo: float = minf(trail_start_t, trail_end_t)
	var hi: float = maxf(trail_start_t, trail_end_t)
	return t >= lo and t <= hi


func sample_whip_weight(normalized_t: float) -> float:
	var t: float = clampf(normalized_t, 0.0, 1.0)
	if custom_whip_curve != null:
		return custom_whip_curve.sample_baked(t)
	return CombatMotionCurves.calculate_whip_curve(t)


## Evalúa la pose interpolada en radianes para el instante normalizado t ∈ [0.0, 1.0].
## Retorna un Dictionary con claves:
## - "torso_rad": Vector3
## - "right_arm_rad": Vector3
## - "left_arm_rad": Vector3
## - "sword_rad": Vector3
## - "whip_weight": float
func evaluate_pose_radians(normalized_t: float) -> Dictionary:
	var t: float = clampf(normalized_t, 0.0, 1.0)
	var w: float = sample_whip_weight(t)

	# Interpolación ortonormal con Quaternion.slerp() (evita distorsiones o inversión de ejes Euler)
	# pero manteniendo una referencia escalar de ángulos Euler para nodos cuyos tests verifican rotation.y/x/z.
	# Como CombatMotionCurves.calculate_whip_curve(t) va de 0.0 (con tensión -0.25 en t=0.20) hasta 1.0 (con overshoot 1.10 en t=0.55),
	# mapeamos w ∈ [0.0, 1.0] de forma continua pasando exactamente por Impact Pose en w = 0.50 (t ≈ impact_t = 0.35):
	# - w <= 0.50: interpola desde Anticipation Pose (w = 0.0) hasta Impact Pose (w = 0.50).
	# - w >  0.50: interpola desde Impact Pose (w = 0.50) hasta Follow-Through Pose (w = 1.00).
	var torso_deg: Vector3
	var r_arm_deg: Vector3
	var l_arm_deg: Vector3
	var sword_deg: Vector3

	var imp_t: float = clampf(impact_t, 0.20, 0.70)
	var w_imp: float = clampf(sample_whip_weight(imp_t), 0.25, 0.85)
	if w <= w_imp:
		var u: float = clampf(w / maxf(0.05, w_imp), 0.0, 1.0)
		torso_deg = anticipation_torso_rot_deg.lerp(impact_torso_rot_deg, u)
		r_arm_deg = anticipation_right_arm_rot_deg.lerp(impact_right_arm_rot_deg, u)
		l_arm_deg = anticipation_left_arm_rot_deg.lerp(impact_left_arm_rot_deg, u)
		sword_deg = anticipation_sword_rot_deg.lerp(impact_sword_rot_deg, u)
	else:
		var u: float = clampf((w - w_imp) / maxf(0.05, 1.0 - w_imp), 0.0, 1.0)
		torso_deg = impact_torso_rot_deg.lerp(follow_torso_rot_deg, u)
		r_arm_deg = impact_right_arm_rot_deg.lerp(follow_right_arm_rot_deg, u)
		l_arm_deg = impact_left_arm_rot_deg.lerp(follow_left_arm_rot_deg, u)
		sword_deg = impact_sword_rot_deg.lerp(follow_sword_rot_deg, u)

	return {
		"torso_rad": _deg_vec_to_rad(torso_deg),
		"right_arm_rad": _deg_vec_to_rad(r_arm_deg),
		"left_arm_rad": _deg_vec_to_rad(l_arm_deg),
		"sword_rad": _deg_vec_to_rad(sword_deg),
		"whip_weight": w
	}


static func _deg_vec_to_rad(v_deg: Vector3) -> Vector3:
	return Vector3(
		deg_to_rad(v_deg.x),
		deg_to_rad(v_deg.y),
		deg_to_rad(v_deg.z)
	)


## Preset Canónico 1: Golpe 1 — Corte horizontal de Derecha a Izquierda centrado hacia el frente (+Z)
static func create_default_attack_1() -> AttackPoseProfile:
	var p := AttackPoseProfile.new()
	p.resource_name = "Attack1_HorizontalRightToLeft"
	p.anticipation_end_t = 0.20
	p.impact_t = 0.35
	p.trail_start_t = 0.16
	p.trail_end_t = 0.78

	# 1. Anticipación: Torso y brazo abiertos a la derecha (-Y), espada extendida en plano horizontal
	# (Z constante en +45° compensa el roll de -45° del socket para que la hoja barra plana sin torcerse ni encogerse en cámara)
	p.anticipation_torso_rot_deg = Vector3(0.0, -24.0, 0.0)
	p.anticipation_right_arm_rot_deg = Vector3(-12.0, -52.0, 0.0)
	p.anticipation_left_arm_rot_deg = Vector3(14.0, 20.0, 0.0)
	p.anticipation_sword_rot_deg = Vector3(18.0, -38.0, 45.0)

	# 2. Impacto Frontal (t = impact_t): Torso centrado al frente (Yaw = 0°), espada apuntando a +Z
	p.impact_torso_rot_deg = Vector3(0.0, 0.0, 0.0)
	p.impact_right_arm_rot_deg = Vector3(-12.0, 0.0, 0.0)
	p.impact_left_arm_rot_deg = Vector3(-8.0, 4.0, 0.0)
	p.impact_sword_rot_deg = Vector3(18.0, 12.0, 45.0)

	# 3. Seguimiento (Follow-through): Barrido simétrico hacia la izquierda (+Y = +24°) manteniendo hoja horizontal
	p.follow_torso_rot_deg = Vector3(0.0, 24.0, 0.0)
	p.follow_right_arm_rot_deg = Vector3(-12.0, 52.0, 0.0)
	p.follow_left_arm_rot_deg = Vector3(-20.0, -12.0, 0.0)
	p.follow_sword_rot_deg = Vector3(18.0, 38.0, 45.0)
	return p


## Preset Canónico 2: Golpe 2 — Revés horizontal de Izquierda a Derecha centrado hacia el frente (+Z)
static func create_default_attack_2() -> AttackPoseProfile:
	var p := AttackPoseProfile.new()
	p.resource_name = "Attack2_BackhandLeftToRight"
	p.anticipation_end_t = 0.20
	p.impact_t = 0.35
	p.trail_start_t = 0.16
	p.trail_end_t = 0.78

	# 1. Anticipación: Brazo derecho cruzado al flanco izquierdo (+Y = +24°), hoja plana (Z = +45°)
	p.anticipation_torso_rot_deg = Vector3(0.0, 22.0, 0.0)
	p.anticipation_right_arm_rot_deg = Vector3(-10.0, 52.0, 0.0)
	p.anticipation_left_arm_rot_deg = Vector3(-14.0, -18.0, 0.0)
	p.anticipation_sword_rot_deg = Vector3(18.0, 36.0, 45.0)

	# 2. Impacto Frontal (t = impact_t): Torso centrado al frente (Yaw = 0°), hoja cortando hacia +Z
	p.impact_torso_rot_deg = Vector3(0.0, 0.0, 0.0)
	p.impact_right_arm_rot_deg = Vector3(-10.0, 0.0, 0.0)
	p.impact_left_arm_rot_deg = Vector3(4.0, 2.0, 0.0)
	p.impact_sword_rot_deg = Vector3(18.0, 12.0, 45.0)

	# 3. Seguimiento (Follow-through): Barrido simétrico hacia la derecha (-Y = -22°)
	p.follow_torso_rot_deg = Vector3(0.0, -22.0, 0.0)
	p.follow_right_arm_rot_deg = Vector3(-10.0, -52.0, 0.0)
	p.follow_left_arm_rot_deg = Vector3(14.0, 18.0, 0.0)
	p.follow_sword_rot_deg = Vector3(18.0, -36.0, 45.0)
	return p


## Preset Canónico 3: Golpe 3 — Finisher vertical descendente de Arriba hacia Abajo en el plano sagital (+Z)
static func create_default_attack_3() -> AttackPoseProfile:
	var p := AttackPoseProfile.new()
	p.resource_name = "Attack3_VerticalSagittalFinisher"
	p.anticipation_end_t = 0.20
	p.impact_t = 0.42
	p.trail_start_t = 0.16
	p.trail_end_t = 0.80

	# 1. Anticipación: Espada elevada al cielo sobre la cabeza, centrada en el plano sagital (Z = +45° constante)
	p.anticipation_torso_rot_deg = Vector3(-6.8, 0.0, 0.0)
	p.anticipation_right_arm_rot_deg = Vector3(-77.0, 0.0, 0.0)
	p.anticipation_left_arm_rot_deg = Vector3(-20.0, 20.0, 11.5)
	p.anticipation_sword_rot_deg = Vector3(-3.0, 4.0, 45.0)

	# 2. Impacto Frontal (t = impact_t): Tajo vertical frente al pecho apuntando directamente a +Z
	p.impact_torso_rot_deg = Vector3(4.5, 0.0, 0.0)
	p.impact_right_arm_rot_deg = Vector3(8.5, 0.0, 0.0)
	p.impact_left_arm_rot_deg = Vector3(-38.0, 26.0, 22.0)
	p.impact_sword_rot_deg = Vector3(11.5, 4.0, 45.0)

	# 3. Seguimiento (Follow-through): Remate firme hacia el suelo sin atravesarlo (Y >= 0.02m)
	p.follow_torso_rot_deg = Vector3(5.7, 0.0, 0.0)
	p.follow_right_arm_rot_deg = Vector3(12.6, 0.0, 0.0)
	p.follow_left_arm_rot_deg = Vector3(-43.0, 28.6, 25.8)
	p.follow_sword_rot_deg = Vector3(14.3, 4.0, 45.0)
	return p
