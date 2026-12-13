class_name CharacterVisualConfig
extends RefCounted
## Configuración inmutable/ajustable para la presentación visual estilo Nintendo DS:
## Animación cuantizada a 15 FPS (stepped), parámetros de Blob Shadow y rutas de recursos CC0.

const STATE_IDLE: String = "IDLE"
const STATE_WALK: String = "WALK"
const STATE_RUN: String = "RUN"
const STATE_JUMP_FALL: String = "JUMP_FALL"
const STATE_LANDING: String = "LANDING"
const STATE_CASTING_STANCE: String = "CASTING_STANCE"
const STATE_CAST_RELEASE: String = "CAST_RELEASE"
const STATE_ATTACK_1: String = "ATTACK_1"
const STATE_ATTACK_2: String = "ATTACK_2"
const STATE_ATTACK_3: String = "ATTACK_3"
const STATE_CHARGING: String = "CHARGING"
const STATE_CHARGE_READY: String = "CHARGE_READY"
const STATE_CHARGE_ATTACK: String = "CHARGE_ATTACK"
const STATE_JUMP_ATTACK: String = "JUMP_ATTACK"
const STATE_DASH: String = "DASH"
const STATE_PUSH: String = "PUSH"
const STATE_PULL: String = "PULL"
const STATE_CARRY_IDLE: String = "CARRY_IDLE"
const STATE_CARRY_WALK: String = "CARRY_WALK"
const STATE_LIFT_THROW: String = "LIFT_THROW"
const STATE_HURT: String = "HURT"
const STATE_DEATH: String = "DEATH"

## Tasa de muestreo discreto de animación estilo NDS (15 FPS -> paso de ~0.0666s)
var animation_fps: float = 15.0

## Tiempos de mezcla (cross-fade / blend) y amortiguación física de aterrizaje (Spec 63 & Spec 92)
var animation_blend_time: float = 0.10
var landing_duration_sec: float = 0.24
var landing_blend_time: float = 0.16
var landing_clip_start_t: float = 1.10
var landing_clip_end_t: float = 1.72
var landing_squash_depth: float = 0.04
var landing_recovery_speed: float = 24.0

## Duraciones de animaciones transitorias one-shot (Spec 205)
var cast_release_duration_sec: float = 0.35
var lift_throw_duration_sec: float = 0.40
var death_solo_sequence_sec: float = 0.85

## Umbral mínimo de velocidad horizontal (m/s) para considerar caminata
var walk_speed_threshold: float = 0.1

## Umbral mínimo de velocidad horizontal (m/s) para considerar carrera a plena velocidad
var run_speed_threshold: float = 3.5

## Activar Blob Shadow proyectada en el suelo (desactivada por defecto si el entorno usa sombras reales)
var blob_shadow_enabled: bool = false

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

## Configuración de estelas visuales de espada (Slash Trail) y torbellino 360° (Spin Attack)
var slash_trail_enabled: bool = true
var slash_trail_color: Color = Color(1.0, 1.0, 1.0, 0.95)
var spin_disc_radius: float = 1.8
var spin_disc_color: Color = Color(1.0, 1.0, 1.0, 0.90)
var trail_max_samples: int = 14
var blade_tip_length: float = 1.12

## Configuración de animación y feedback visual de Ataque Cargado (Spec 101)
var charge_vfx_enabled: bool = true
var charge_vfx_color: Color = Color(1.0, 1.0, 1.0, 0.92)
var charge_sphere_max_radius: float = 0.22
var charge_kinetic_line_count: int = 12
var charge_kinetic_outer_radius: float = 0.85
var charge_kinetic_speed: float = 2.6
var charge_pose_arm_back_deg: float = 55.0
var charge_ready_shake_amp: float = 0.025

## Perfiles editables de pose de combo de 3 golpes (Spec 91) y referencia a MeleeCombatConfig
var attack_1_pose_profile: AttackPoseProfile = null
var attack_2_pose_profile: AttackPoseProfile = null
var attack_3_pose_profile: AttackPoseProfile = null
var combat_config: MeleeCombatConfig = null

## Configuración de oclusión / silueta X-Ray (Spec 56)
var silhouette_enabled: bool = false
var silhouette_color: Color = Color(1.0, 1.0, 1.0, 1.0)
var silhouette_occlusion_bias: float = 0.85
var silhouette_min_height: float = 0.35
var silhouette_shader_path: String = "res://assets/shaders/occlusion_silhouette.gdshader"

## Modelo principal activo de Kenney (`kenney_character.glb`) y modelos alternativos
var model_resource_path: String = "res://assets/models/characters/kenney_character.glb"
var kenney_model_resource_path: String = "res://assets/models/characters/kenney_character.glb"
var annia_model_resource_path: String = "res://assets/models/characters/deeply/Annia.fbx"
var kaykit_model_resource_path: String = "res://assets/models/characters/kaykit_knight.glb"
var durazno_model_resource_path: String = "res://assets/models/characters/durazno/durazno_lowpoly.glb"
var durazno_model_scale: float = 1.0
var durazno_walk_animation_path: String = ""
var durazno_idle_animation_path: String = ""
var durazno_jump_animation_path: String = "res://assets/models/characters/deeply/Jumping.fbx"
var durazno_animations_path: String = "res://assets/models/characters/durazno/durazno_animations.fbx"
var durazno_combo_v2_path: String = "res://assets/models/characters/durazno/durazno_combo_v2.glb"
## Escalas de velocidad de reproducción para caminata y carrera
var walk_animation_speed: float = 0.85
var run_animation_speed: float = 1.25
var knight_texture_path: String = "res://assets/models/characters/knight_texture.png"
var colormap_texture_path: String = "res://assets/models/characters/colormap.png"
var retro_shader_path: String = "res://assets/shaders/retro_nds.gdshader"


func get_durazno_idle_path() -> String:
	if durazno_idle_animation_path != "" and ResourceLoader.exists(durazno_idle_animation_path):
		return durazno_idle_animation_path
	return ""


func get_durazno_jump_path() -> String:
	if ResourceLoader.exists(durazno_jump_animation_path):
		return durazno_jump_animation_path
	return ""


func get_durazno_animations_path() -> String:
	if ResourceLoader.exists(durazno_animations_path):
		return durazno_animations_path
	return ""


func get_durazno_combo_v2_path() -> String:
	if ResourceLoader.exists(durazno_combo_v2_path):
		return durazno_combo_v2_path
	return ""


func get_step_duration() -> float:
	if animation_fps <= 0.0:
		return 1.0 / 15.0
	return 1.0 / animation_fps
