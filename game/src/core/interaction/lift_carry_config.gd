class_name LiftCarryConfig
extends RefCounted
## Configuración pura para la mecánica [X] Lift & Carry, Apilamiento en Torre
## e Interruptores de Puzzle estilo FFCC: Ring of Fates (Nintendo DS).

const FX32_ONE: int = 4096
const NDS_TICK_RATE: float = 60.0

## Tipos de Entidad Levantable
const KIND_BARREL: String = "BARREL"
const KIND_CRYSTAL_KEY: String = "CRYSTAL_KEY"
const KIND_ENEMY: String = "ENEMY"

## Estados de una Entidad Levantable
const STATE_GROUNDED: String = "GROUNDED"
const STATE_CARRIED: String = "CARRIED"
const STATE_STACKED: String = "STACKED"
const STATE_THROWN: String = "THROWN"

## Alcances de Selección y Apilamiento (metros)
var lift_reach: float = 1.75
var lift_arc_dot_threshold: float = 0.05
var stack_reach: float = 1.65
var max_stack_height: int = 3
var stack_vertical_step: float = 0.72
var carry_height_offset: float = 1.75

## Multiplicador de Velocidad al Cargar
var carry_move_speed_multiplier: float = 0.80

## Parámetros Físicos de Lanzamiento Parabólico a 60 Hz (FX32)
var throw_horizontal_fx32: int = 420
var throw_vertical_fx32: int = 360
var throw_gravity_per_frame_fx32: int = 34
var throw_impact_damage: int = 20
var throw_impact_knockback_fx32: int = 1843
var throw_impact_hitstop_frames: int = 4
var throw_hit_radius: float = 0.85

## Radios de Activación de Puzzles en la Arena
var weight_switch_radius: float = 0.95
var crystal_pedestal_radius: float = 1.15


static func fx32_per_frame_to_mps(fx32_step: int) -> float:
	return (float(fx32_step) / float(FX32_ONE)) * NDS_TICK_RATE
