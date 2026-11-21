class_name EnemyAIConfig
extends RefCounted
## Configuración pura (sin SceneTree) para la máquina de estados de IA de enemigos melee y jefes.

var aggro_radius: float = 8.0
var leash_radius: float = 14.0
var attack_range: float = 2.4
var move_speed_mps: float = 2.8
var turn_speed_rad: float = 8.0
var windup_sec: float = 0.55
var attack_duration_sec: float = 0.30
var attack_lunge_speed_mps: float = 5.5
var attack_cooldown_sec: float = 1.10
var attack_reach: float = 1.8
var attack_hitbox_radius: float = 1.5
var attack_damage: int = 12
var knockback_speed_mps: float = 8.5
var tail_sweep_knockback_mps: float = 11.5
var ranged_knockback_mps: float = 7.0
var spawn_return_tolerance: float = 0.35

## Repertorio avanzado (Spec 99)
var tail_sweep_radius: float = 2.8
var tail_sweep_damage: int = 10
var ranged_attack_max_dist: float = 9.0
var ranged_cooldown_sec: float = 3.5
var projectile_speed_mps: float = 9.5
var ranged_damage: int = 10

## Fase 2 / Enrage y Stagger (Spec 99)
var enrage_speed_mult: float = 1.30
var enrage_windup_mult: float = 0.75
var enrage_cooldown_mult: float = 0.70
var enrage_combo_count: int = 2
var stagger_duration_sec: float = 1.5
