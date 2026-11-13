class_name CharacterVisualConfig
extends RefCounted
## Configuración inmutable/ajustable para la presentación visual estilo Nintendo DS:
## Animación cuantizada a 15 FPS (stepped), parámetros de Blob Shadow y rutas de recursos CC0.

const STATE_IDLE: String = "IDLE"
const STATE_RUN: String = "RUN"
const STATE_JUMP_FALL: String = "JUMP_FALL"
const STATE_CASTING_STANCE: String = "CASTING_STANCE"
const STATE_ATTACK_1: String = "ATTACK_1"
const STATE_ATTACK_2: String = "ATTACK_2"
const STATE_ATTACK_3: String = "ATTACK_3"
const STATE_CHARGING: String = "CHARGING"
const STATE_CHARGE_READY: String = "CHARGE_READY"
const STATE_CHARGE_ATTACK: String = "CHARGE_ATTACK"
const STATE_JUMP_ATTACK: String = "JUMP_ATTACK"

## Tasa de muestreo discreto de animación estilo NDS (15 FPS -> paso de ~0.0666s)
var animation_fps: float = 15.0

## Umbral mínimo de velocidad horizontal (m/s) para considerar que el personaje corre
var run_speed_threshold: float = 0.05

## Altura máxima sobre el suelo (m) a la que la Blob Shadow alcanza su escala y opacidad mínimas
var max_shadow_height: float = 3.0

## Escala del disco de sombra cuando los pies están en el suelo (height = 0) y a altura máxima
var max_shadow_scale: float = 1.0
var min_shadow_scale: float = 0.45

## Opacidad (alpha) de la sombra en el suelo y a altura máxima
var max_shadow_alpha: float = 0.65
var min_shadow_alpha: float = 0.18

## Pequeño desplazamiento vertical sobre el suelo para evitar z-fighting en la Blob Shadow
var shadow_ground_offset: float = 0.015

## Mostrar u ocultar el indicador visual de hitbox/alcance de ataque (desactivado por defecto para ver limpia la animación)
var show_debug_hitbox: bool = false

## Modelo principal CC0 de Kenney (`kenney_character.glb`) y modelo alternativo CC0 de KayKit (`kaykit_knight.glb`)
var model_resource_path: String = "res://assets/models/characters/kenney_character.glb"
var kaykit_model_resource_path: String = "res://assets/models/characters/kaykit_knight.glb"
var kenney_model_resource_path: String = "res://assets/models/characters/kenney_character.glb"
var knight_texture_path: String = "res://assets/models/characters/knight_texture.png"
var colormap_texture_path: String = "res://assets/models/characters/colormap.png"
var retro_shader_path: String = "res://assets/shaders/retro_nds.gdshader"


func get_step_duration() -> float:
	if animation_fps <= 0.0:
		return 1.0 / 15.0
	return 1.0 / animation_fps
