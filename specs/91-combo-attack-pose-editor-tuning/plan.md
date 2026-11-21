# Plan Técnico: Calibración Frontal del Combo de 3 Golpes, Espada por Rig y After Image Sincronizado (Editor-First)

- **Spec Asociada**: `specs/91-combo-attack-pose-editor-tuning/spec.md`
- **Fecha**: 2026-11-18

## 1. Arquitectura y Diseño de Solución

### 1.1 Diagnóstico Técnico y Separación Clean Core vs Adaptadores
Para cumplir con la Constitución del Proyecto (`src/core/` 100% libre de `Node3D`/`SceneTree`, testeable en modo headless con `.\test.cmd`, y `Editor-First` con `@tool` y `@export` en adaptadores), la solución se divide en 3 capas:

1. **Capa Core Pura (`game/src/core/combat/`)**:
   - `AttackPoseProfile` (`extends Resource`): Recurso serializable (`.tres`) editable en el Inspector de Godot que define las 3 poses clave en grados (**Anticipación**, **Impacto**, **Seguimiento**) para torso, hombro/brazo derecho, brazo izquierdo y pivote de espada, además de los tiempos normalizados (`impact_t`, `trail_start_t`, `trail_end_t`), el desplazamiento local de la hoja (`blade_base_offset`, `blade_tip_offset`) y un método puro `evaluate_pose(normalized_t: float) -> Dictionary` que interpola determinísticamente a 60 Hz usando `CombatMotionCurves`.
   - `WeaponGripProfile` (`extends Resource`): Recurso/catálogo puro que define los offsets de empuñadura (`grip_position`, `grip_rotation_deg`, `weapon_local_position`, `weapon_local_rotation_deg`, `arm_bone_rest_offset_deg`) para cada familia de rig (`MIXAMO`, `KENNEY`, `KAYKIT`, `FALLBACK`), tomando **Durazno (`MIXAMO`)** como referencia canónica y permitiendo que los demás rigs hereden exactamente los mismos `AttackPoseProfile`.
   - `SwordTrailBufferCore` (`extends RefCounted`): Buffer circular determinista de muestras `(base_pos: Vector3, tip_pos: Vector3, timestamp: float, alpha: float)` en espacio del mundo/pivote (desacoplado de la rotación del torso). Calcula el desvanecimiento de cabeza a cola, soporta congelamiento en *hitstop*, limpieza rápida al encadenar golpes (`fade_out_fast`) y construcción de arreglos geométricos (`build_ribbon_arrays() -> Dictionary`) sin depender de nodos 3D.

2. **Recursos `.tres` Canónicos (`game/assets/resources/combat/`)**:
   - `attack_1_pose.tres`: Golpe 1 horizontal de derecha a izquierda centrado al frente (`+Z`).
   - `attack_2_pose.tres`: Golpe 2 revés horizontal de izquierda a derecha centrado al frente (`+Z`).
   - `attack_3_pose.tres`: Golpe 3 finisher vertical de arriba hacia abajo en el plano sagital frontal (`X = 0`, `+Z`).

3. **Capa de Adaptadores y Previsualización `@tool` (`game/src/adapters/` y `scenes/showroom/`)**:
   - `GodotCharacterVisualAdapter`:
     - Consume los 3 `AttackPoseProfile` desde `CharacterVisualConfig` (con fallback automático a `AttackPoseProfile.create_default_attack_1/2/3()` si son `null`).
     - Lee las duraciones de `MeleeCombatConfig` (`attack_1/2/3_total_frames / 60.0`) eliminando el hardcodeo duplicado.
     - **Soporte Real de Brazo y Mano en Mixamo (Durazno / Annia)**: En `_attach_equipment_sockets()`, cuando detecta `Skeleton3D` Mixamo, además del `BoneAttachment3D` de `mixamorig_RightHand`, localiza los índices de huesos `mixamorig_RightArm` (o `RightArm`) y `mixamorig_RightForeArm`, y crea un nodo pivote controlador `_right_arm_node` (`MixamoRightArmDriver`) y `_left_arm_node` (`MixamoLeftArmDriver`). Durante estados de ataque (`STATE_ATTACK_1/2/3`), aplica la pose procedural del hombro/brazo directamente sobre la pose del `Skeleton3D` (`set_bone_pose_rotation`) combinada con la rotación base de Idle, y al volver a `STATE_IDLE` limpia el override suavemente en los 5 frames de recuperación inercial.
     - **After Image Sincronizado con la Punta (`SwordRibbonTrailMesh`)**: Instancia `_sword_ribbon_trail_mesh` como hijo directo de `_visual_pivot` (NO de `_character_root`, evitando que gire con el torso). En cada frame activo muestrea la posición de la base y la punta de la hoja en el espacio de `_visual_pivot`, alimenta `SwordTrailBufferCore` y actualiza el `ArrayMesh` de la cinta con gradiente de opacidad desde la punta actual hasta la cola. Mantiene `_slash_arc_mesh` sincronizado y disponible para `STATE_JUMP_ATTACK` y retrocompatibilidad de getters.
     - Método `preview_attack_at_normalized_time(state_name: String, normalized_t: float, rebuild_full_trail: bool = true) -> void`: Permite evaluar cualquier instante `t ∈ [0.0, 1.0]` reconstruyendo determinísticamente toda la estela acumulada desde `trail_start_t` hasta `t` para inspección cuadro a cuadro en el editor.
   - `GodotPlayerController`:
     - Expone `@export_group("Combo Attack Poses (3-Hit)")` con `attack_1_pose_profile`, `attack_2_pose_profile`, `attack_3_pose_profile`, `trail_max_samples` y `blade_tip_length`, sincronizados con `CharacterVisualConfig`.
   - `AnimationShowroomLevel` (`@tool`):
     - Expone `@export_group("Combo Attack Editor Preview (@tool)")`:
       - `preview_enabled: bool = false`
       - `preview_attack_index: int = 0` (`@export_enum("None:0", "Attack 1 (Right->Left):1", "Attack 2 (Left->Right):2", "Attack 3 (Vertical Finisher):3")`)
       - `preview_normalized_time: float = 0.45` (`@export_range(0.0, 1.0, 0.01)`)
       - `preview_autoplay: bool = false`
       - `preview_playback_speed: float = 0.5` (`@export_range(0.05, 2.0, 0.05)`)
       - `preview_show_forward_gizmo: bool = true`
     - Dibuja un gizmo visual opcional (`ForwardAndTipGizmo`: línea frontal `+Z` y marcador esférico en la punta de la espada) para verificar visualmente en el editor que el corte e impacto ocurren hacia el frente.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/combat/attack_pose_profile.gd` | Crear | Recurso `AttackPoseProfile` con poses clave en grados (Anticipación, Impacto, Seguimiento), tiempos de estela, evaluación determinista y presets de fábrica para Golpes 1, 2 y 3. |
| `game/src/core/combat/weapon_grip_profile.gd` | Crear | Recurso/catálogo `WeaponGripProfile` con offsets de socket y orientación de hoja para `MIXAMO` (Durazno/Annia), `KENNEY` (Cubito/Orco), `KAYKIT` y `FALLBACK`. |
| `game/src/core/combat/sword_trail_buffer_core.gd` | Crear | Núcleo puro `RefCounted` que almacena muestras `(base, tip)` de la hoja, gestiona ventana activa, desvanecimiento y generación de vértices/colores/índices de la cinta (ribbon). |
| `game/assets/resources/combat/attack_1_pose.tres` | Crear | Recurso serializado con la calibración frontal por defecto del Golpe 1 (horizontal derecha → izquierda). |
| `game/assets/resources/combat/attack_2_pose.tres` | Crear | Recurso serializado con la calibración frontal por defecto del Golpe 2 (revés izquierda → derecha). |
| `game/assets/resources/combat/attack_3_pose.tres` | Crear | Recurso serializado con la calibración frontal por defecto del Golpe 3 (tajo vertical descendente). |
| `game/src/core/character_visual_config.gd` | Modificar | Añadir referencias a `attack_1_pose_profile`, `attack_2_pose_profile`, `attack_3_pose_profile`, `combat_config: MeleeCombatConfig`, `trail_max_samples` y `blade_tip_length`. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Integrar `AttackPoseProfile`, `WeaponGripProfile`, articulación de brazo en `Skeleton3D` Mixamo, cinta de estela en `_visual_pivot` sincronizada con la punta real de la espada y `preview_attack_at_normalized_time()`. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Exponer `@export_group("Combo Attack Poses (3-Hit)")` en el Inspector y sincronizar perfiles y `MeleeCombatConfig` con `CharacterVisualConfig`. |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Modificar | Añadir `@export_group("Combo Attack Editor Preview (@tool)")` con deslizador `preview_normalized_time`, autoplay en editor y gizmo de eje frontal/punta de espada. |
| `game/tests/unit/test_combo_attack_pose_and_trail_sync.gd` | Crear | Suite de pruebas unitarias para `AttackPoseProfile`, `WeaponGripProfile`, `SwordTrailBufferCore`, orientación frontal en impacto (±10°), brazo de Durazno (≥20°), estela desacoplada del torso y previsualizador `@tool` en Showroom. |
| `docs/contexto_proyecto.md` | Modificar | Registrar `91-combo-attack-pose-editor-tuning` en la Matriz Canónica y en el Historial de Especificaciones. |

---

## 3. Contratos, Modelos e Interfaces

### 3.1 `AttackPoseProfile` (`game/src/core/combat/attack_pose_profile.gd`)
```gdscript
@tool
class_name AttackPoseProfile
extends Resource

@export_group("Timing & Trail Window")
@export_range(0.10, 0.90, 0.01) var anticipation_end_t: float = 0.20
@export_range(0.15, 0.95, 0.01) var impact_t: float = 0.45
@export_range(0.0, 1.0, 0.01) var trail_start_t: float = 0.16
@export_range(0.0, 1.0, 0.01) var trail_end_t: float = 0.78

@export_group("1. Anticipation Pose (Degrees)")
@export var anticipation_torso_rot_deg: Vector3 = Vector3.ZERO
@export var anticipation_right_arm_rot_deg: Vector3 = Vector3.ZERO
@export var anticipation_left_arm_rot_deg: Vector3 = Vector3.ZERO
@export var anticipation_sword_rot_deg: Vector3 = Vector3.ZERO

@export_group("2. Impact Pose — Front Slash (Degrees)")
@export var impact_torso_rot_deg: Vector3 = Vector3.ZERO
@export var impact_right_arm_rot_deg: Vector3 = Vector3.ZERO
@export var impact_left_arm_rot_deg: Vector3 = Vector3.ZERO
@export var impact_sword_rot_deg: Vector3 = Vector3.ZERO

@export_group("3. Follow-Through Pose (Degrees)")
@export var follow_torso_rot_deg: Vector3 = Vector3.ZERO
@export var follow_right_arm_rot_deg: Vector3 = Vector3.ZERO
@export var follow_left_arm_rot_deg: Vector3 = Vector3.ZERO
@export var follow_sword_rot_deg: Vector3 = Vector3.ZERO

func evaluate_pose_radians(normalized_t: float) -> Dictionary
func is_trail_active(normalized_t: float) -> bool
static func create_default_attack_1() -> AttackPoseProfile
static func create_default_attack_2() -> AttackPoseProfile
static func create_default_attack_3() -> AttackPoseProfile
```

### 3.2 `WeaponGripProfile` (`game/src/core/combat/weapon_grip_profile.gd`)
- Define constantes `RIG_MIXAMO = "MIXAMO"`, `RIG_KENNEY = "KENNEY"`, `RIG_KAYKIT = "KAYKIT"`, `RIG_FALLBACK = "FALLBACK"`.
- Provee `static func for_rig(rig_type: String) -> WeaponGripProfile`:
  - Calibra la orientación del arma en el socket y la conversión de rotación de brazo para que en `impact_t` la hoja apunte hacia el frente (`+Z` del personaje, con `dir.z > 0.85` y ángulo respecto a `+Z` dentro de `±10°`) en los 4 personajes jugables (`durazno`, `cubito`, `annia`, `orc`).

### 3.3 `SwordTrailBufferCore` (`game/src/core/combat/sword_trail_buffer_core.gd`)
```gdscript
class_name SwordTrailBufferCore
extends RefCounted

func push_sample(base_pos: Vector3, tip_pos: Vector3, normalized_t: float) -> void
func clear() -> void
func get_sample_count() -> int
func get_latest_tip_position() -> Vector3
func get_latest_base_position() -> Vector3
func build_ribbon_arrays(base_color: Color, overall_alpha: float = 1.0) -> Dictionary
```

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Dobles de prueba / Aislamiento**:
  - `AttackPoseProfile`, `WeaponGripProfile` y `SwordTrailBufferCore` se prueban de forma 100% unitaria sin nodos ni `SceneTree`.
  - `GodotCharacterVisualAdapter` se prueba instanciando `Node3D` en memoria para los 4 modelos del catálogo (`PlayerSessionCore.get_catalog()`) y el rig fallback.
- **Casos de prueba unitarios (`test_combo_attack_pose_and_trail_sync.gd`)**:
  1. **Escenario 1 (Golpes centrados al frente)**: En `t = impact_t` de Golpes 1, 2 y 3 con Durazno, el yaw del torso está dentro de `±5°` y la dirección horizontal de la hoja proyectada desde el pecho hacia la punta está dentro de `±10°` del eje frontal `+Z`.
  2. **Escenario 2 (Dirección del corte por golpe)**: Al muestrear la punta de `trail_start_t` a `trail_end_t`, en Golpe 1 `tip.x` va de derecha a izquierda (decrece), en Golpe 2 `tip.x` va de izquierda a derecha (crece), y en Golpe 3 `tip.y` va de arriba hacia abajo (decrece).
  3. **Escenario 3 (Espada orientada en los 4 rigs)**: Para `durazno`, `cubito`, `annia` y `orc`, en `impact_t` la punta está más lejos del torso que la empuñadura (`tip.z > base.z`) y orientada hacia el frente (`+Z`).
  4. **Escenario 4 (Brazo de Durazno acompaña el corte)**: En Durazno (`Skeleton3D` Mixamo), `_right_arm_node` no es `null` y la rotación del hueso del brazo derecho entre Anticipación e Impacto cambia en `≥ 20°` respecto a la pose Idle.
  5. **Escenario 5 (Estela sincronizada con la punta y desacoplada del torso)**: La malla de cinta `_sword_ribbon_trail_mesh` es hija de `_visual_pivot` (no descendiente de `_character_root`), y su muestra más reciente coincide con la posición de la punta de la espada (`distancia <= 0.01m`).
  6. **Escenario 6 (Previsualizador `@tool` en Showroom)**: Cambiar `preview_enabled = true`, `preview_attack_index = 3` y arrastrar `preview_normalized_time` actualiza al instante la pose del jugador, la espada y la estela acumulada sin ejecutar `_physics_process`.
  7. **Retrocompatibilidad**: Todas las suites previas (`test_sword_slash_trail.gd`, `test_attack_3_vertical_chop_alignment.gd`, `test_combat_animation_sync.gd`, `test_combat_polish_and_aerial_slam.gd`, `test_playable_characters_standardization.gd`) siguen pasando al 100% en verde.

---

## 5. Riesgos y Consideraciones Técnicas
- **Compatibilidad con tests existentes**: Varios tests existentes inspeccionan `_adapter.get_slash_arc_mesh()`, `_adapter.get_right_arm_node()` y rangos de rotación de `_right_arm_node` y `_sword_pivot`. Mantendremos `_slash_arc_mesh` sincronizado en visibilidad/orientación y calibraremos los keyframes de `AttackPoseProfile` para que satisfagan tanto las invariantes geométricas existentes como las nuevas tolerancias de centrado frontal (`±10°` en impacto) y seguimiento exacto de la punta con `_sword_ribbon_trail_mesh`.
- **Overrides de `Skeleton3D` en Mixamo**: `AnimationPlayer` actualiza `Skeleton3D` al hacer `seek()` o reproducir `Idle`. Aplicaremos la rotación procedural del brazo de Mixamo *después* de `_apply_gltf_animation()` para que el override esquelético prevalezca en cada frame de ataque y se limpie al volver a `IDLE`.
