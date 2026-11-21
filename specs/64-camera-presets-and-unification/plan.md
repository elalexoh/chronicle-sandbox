# Plan Técnico: Sistema Universal de Presets de Cámara y Unificación de Escenas

- **Spec Asociada**: `specs/64-camera-presets-and-unification/spec.md`
- **Fecha**: 2026-11-15

## 1. Arquitectura y Diseño de Solución

La solución se divide estrictamente entre la capa **Core Pura (`RefCounted`)** y la capa de **Adaptadores Godot (`Node3D`)**, cumpliendo con la regla de *Scene-Agnostic Gameplay Architecture* y *Editor-First Architecture*:

1. **Capa Core Pura (`game/src/core/camera/`)**:
   - `FollowCameraConfig`: Encapsula la configuración de una vista de cámara (FOV, ángulos esféricos Yaw/Pitch, distancia, look_offset, amortiguaciones XZ/Y y ratio de elevación dinámica). Provee la fábrica de los presets canónicos (`DEFAULT`, `PANORAMIC`, `ACTION`, `CUSTOM`).
   - `FollowCameraCore`: Se actualiza para recibir y aplicar `FollowCameraConfig`, permitiendo transiciones suaves de zoom/FOV/ángulos mediante interpolación exponencial sin discontinuidades visuales.
2. **Capa de Adaptadores Reutilizables (`game/src/adapters/camera/`)**:
   - `GodotFollowCameraAdapter`: Nodo `Node3D` que actúa como puerto y vista para `FollowCameraCore`. Expone `@export` de selección de presets y parámetros tuning para el Inspector (`@tool` para Live Preview en tiempo de diseño). Provee un único método universal `step(delta, target_pos)` y `snap_to_target(target_pos)`.
3. **Capa de Escenas y Controladores**:
   - `main.gd`, `forest_level.gd` e `inicio_level.gd` consumen `GodotFollowCameraAdapter` o configuran su cámara usando `FollowCameraConfig.Preset.DEFAULT`, erradicando cualquier offset fijo manual (como el de Forest).
4. **Capa de Menú START y Opciones en Caliente**:
   - `StartMenuCore` y el adaptador de menú de configuración incorporan la selección del tipo de cámara (`DEFAULT`, `PANORAMIC`, `ACTION`) para alternar en vivo con transición inercial.

```mermaid
flowchart TD
    subgraph Core["game/src/core/camera/ (Puro RefCounted)"]
        FCC["FollowCameraConfig\n- Preset: DEFAULT, PANORAMIC, ACTION, CUSTOM\n- fov, yaw, pitch, distance, smooth_speed"]
        FCCORE["FollowCameraCore\n- step_camera(delta)\n- snap_to_target()\n- apply_config() / transition_to()"]
    end

    subgraph Adapters["game/src/adapters/camera/ (Godot 4 Node3D)"]
        GFCA["GodotFollowCameraAdapter (@tool)\n- Camera3D child or ref\n- @export preset: Preset\n- step(delta, target_pos)\n- snap_to_target()"]
    end

    subgraph Scenes["Escenas Unificadas (scenes/ & levels/)"]
        MAIN["main.gd (Tutorial Dungeon)"]
        FOREST["forest_level.gd (Forest Level)"]
        INICIO["inicio_level.gd (Inicio Prototyping)"]
        STARTMENU["StartMenuCore (Pestaña [Opciones])"]
    end

    FCC --> FCCORE
    FCCORE --> GFCA
    GFCA --> MAIN
    GFCA --> FOREST
    GFCA --> INICIO
    STARTMENU --> FCCORE
```

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/camera/follow_camera_config.gd` | **Crear** | Clase pura con enum de presets, propiedades y fábricas estáticas canónicas. |
| `game/src/core/camera/follow_camera_core.gd` | **Modificar** | Incorporar soporte para aplicar `FollowCameraConfig` e interpolar parámetros en caliente. |
| `game/src/adapters/camera/godot_follow_camera_adapter.gd` | **Crear** | Adaptador `Node3D` universal (@tool) para encapsular la cámara y su seguimiento. |
| `game/src/core/ui/start_menu_core.gd` | **Modificar** | Agregar opción de preset de cámara en la pestaña de Opciones. |
| `game/src/adapters/ui/godot_classic_config_menu_adapter.gd` | **Modificar** | Reflejar selector de preset de cámara en la interfaz de configuración clásica. |
| `game/levels/forest/forest_level.gd` | **Modificar** | Migrar al sistema universal de cámara con preset `DEFAULT`, eliminando el offset estático. |
| `game/levels/inicio/inicio_level.gd` | **Modificar** | Adoptar el adaptador unificado con preset `DEFAULT`. |
| `game/src/scenes/main.gd` | **Modificar** | Estandarizar la inicialización y snap con `FollowCameraConfig.Preset.DEFAULT`. |
| `game/tests/unit/test_follow_camera_config.gd` | **Crear** | Pruebas unitarias completas de presets, valores canónicos y transiciones. |
| `game/tests/unit/test_follow_camera_adapter.gd` | **Crear** | Pruebas unitarias del adaptador desacoplado (setup, presets, step y snap). |
| `docs/contexto_proyecto.md` | **Modificar** | Actualizar la matriz canónica y registro de la Spec 64. |

---

## 3. Contratos, Modelos e Interfaces

### 3.1 `FollowCameraConfig`
```gdscript
class_name FollowCameraConfig
extends RefCounted

enum Preset {
	DEFAULT = 0,
	PANORAMIC = 1,
	ACTION = 2,
	CUSTOM = 3,
}

var preset: Preset = Preset.DEFAULT
var fov: float = 32.0
var yaw_deg: float = -35.0
var pitch_deg: float = 45.0
var distance: float = 9.8
var look_offset: Vector3 = Vector3(0.0, 0.70, 0.0)
var smooth_speed_xz: float = 6.2
var smooth_speed_y: float = 4.8
var height_lift_ratio: float = 0.55

static func create_default() -> FollowCameraConfig
static func create_panoramic() -> FollowCameraConfig
static func create_action() -> FollowCameraConfig
static func for_preset(p: Preset) -> FollowCameraConfig
func clone() -> FollowCameraConfig
```

### 3.2 `GodotFollowCameraAdapter`
```gdscript
@tool
class_name GodotFollowCameraAdapter
extends Node3D

@export var camera_node: Camera3D
@export var preset: FollowCameraConfig.Preset = FollowCameraConfig.Preset.DEFAULT:
	set(value):
		preset = value
		_apply_preset(preset)

@export_group("Custom Tuning")
@export var custom_fov: float = 32.0
@export var custom_distance: float = 9.8
@export var custom_pitch_deg: float = 45.0
@export var custom_yaw_deg: float = -35.0
@export var custom_look_offset_y: float = 0.70

func setup(target: Node3D = null, camera: Camera3D = null) -> void
func set_target_node(target: Node3D) -> void
func step(delta: float, explicit_target_pos: Vector3 = Vector3.INF) -> Vector3
func snap_to_target(explicit_target_pos: Vector3 = Vector3.INF) -> void
func get_camera_core() -> FollowCameraCore
func get_camera() -> Camera3D
func apply_preset(p: FollowCameraConfig.Preset) -> void
```

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

### Pruebas Unitarias Headless (`game/tests/unit/` ejecutadas con `.\test.cmd`):
1. **`test_follow_camera_config.gd`**:
   - Validar valores exactos de cada preset (`DEFAULT`, `PANORAMIC`, `ACTION`).
   - Validar clonación profunda y aislamiento de modificaciones.
   - Validar que `for_preset(Preset.DEFAULT)` entrega idénticos parámetros al Tutorial NDS original.
   - Validar clamping y coherencia de límites.
2. **`test_follow_camera_adapter.gd`**:
   - Validar instanciación y enlace con `Camera3D` y `FollowCameraCore`.
   - Validar `step()` con target móvil, asegurando avance inercial hacia la posición esperada.
   - Validar `snap_to_target()` para corte instantáneo de posición.
   - Validar tolerancia ante target nulo, `delta <= 0.0` y transiciones en caliente entre presets.
3. **Pruebas de Regresión**:
   - `test_follow_camera.gd`, `test_forest_level.gd`, `test_inicio_level.gd`, `test_start_menu_and_equipment.gd`: Todas deben pasar en verde (mínimo 296 tests actuales + nuevos tests).

---

## 5. Riesgos y Consideraciones Técnicas

- **Modo `@tool` en Editor**: El adaptador debe proteger sus llamadas a `step` o lógica de física con `if not Engine.is_editor_hint():` para no alterar el árbol del editor sin control.
- **Sensación de Movimiento Relativo**: Como `PlayerLocomotionConfig` puede usar `camera_relative_axes = true` con `camera_yaw_offset_rad`, al cambiar de preset se debe mantener sincronizado el ángulo Yaw para que la cruceta de 8 direcciones siga sintiéndose perfectamente alineada.
- **Preservación de Pruebas Existentes**: Los tests existentes de `FollowCameraCore` deben seguir funcionando exactamente igual gracias a la retrocompatibilidad en el constructor y métodos existentes.
