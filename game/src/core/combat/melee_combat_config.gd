class_name MeleeCombatConfig
extends RefCounted
## Configuración numérica pura para el combate cuerpo a cuerpo estilo FFCC: Ring of Fates (NDS).
## Tiempos expresados en frames de 60 Hz y velocidades/impulsos en punto fijo FX32 (1.0 = 4096).

const FX32_ONE: int = 4096
const NDS_TICK_RATE: float = 60.0

## Eslabón 1: Slash 1 (Derecha -> Izquierda) — Estático en el sitio (sin impulso)
var attack_1_total_frames: int = 26
var attack_1_active_start: int = 6
var attack_1_active_end: int = 16
var attack_1_combo_cancel_frame: int = 16
var attack_1_step_frames: int = 0
var attack_1_step_fx32: int = 0
var attack_1_damage: int = 15
var attack_1_knockback_fx32: int = 1228
var attack_1_hitstop_frames: int = 3

## Eslabón 2: Slash 2 (Izquierda -> Derecha) — Paso corto y controlado hacia adelante al encadenar
var attack_2_total_frames: int = 28
var attack_2_active_start: int = 6
var attack_2_active_end: int = 17
var attack_2_combo_cancel_frame: int = 17
var attack_2_step_frames: int = 10
var attack_2_step_fx32: int = 450
var attack_2_damage: int = 18
var attack_2_knockback_fx32: int = 1433
var attack_2_hitstop_frames: int = 3

## Eslabón 3: Finisher (Corte vertical potente) — Paso firme de avance proporcionado
var attack_3_total_frames: int = 38
var attack_3_active_start: int = 8
var attack_3_active_end: int = 22
var attack_3_step_frames: int = 12
var attack_3_step_fx32: int = 950
var attack_3_damage: int = 30
var attack_3_knockback_fx32: int = 2457
var attack_3_hitstop_frames: int = 5

## Ataque Cargado Clavat (Spin Slash 360°)
var charge_threshold_frames: int = 14
var charge_ready_frames: int = 30
var charge_move_speed_multiplier: float = 0.50
var charge_attack_total_frames: int = 36
var charge_attack_active_start: int = 4
var charge_attack_active_end: int = 26
var charge_attack_damage: int = 42
var charge_attack_knockback_fx32: int = 2867
var charge_attack_hitstop_frames: int = 5
var charge_attack_radius: float = 2.4

## Ataque Aéreo ([B] -> [A] Jump Attack / Plunging Slam con Hangtime)
var jump_attack_total_frames: int = 28
var jump_attack_hangtime_frames: int = 5
var jump_attack_active_start: int = 6
var jump_attack_active_end: int = 24
var jump_attack_damage: int = 24
var jump_attack_knockback_fx32: int = 1800
var jump_attack_hitstop_frames: int = 4
var jump_attack_plunge_speed_fx32: int = 330
var jump_attack_forward_step_fx32: int = 170
var jump_attack_landing_recovery_frames: int = 8

## Geometría de Hitbox y Física de Knockback / Parpadeo
var melee_reach: float = 1.95
var melee_arc_dot_threshold: float = 0.15
var target_flash_frames: int = 8
var knockback_damping_per_frame: float = 0.80


static func fx32_per_frame_to_mps(fx32_step: int) -> float:
	return (float(fx32_step) / float(FX32_ONE)) * NDS_TICK_RATE
