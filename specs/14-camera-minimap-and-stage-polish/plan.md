# Plan Técnico: Ajuste de Cámara Dinámica NDS, Orientación de Minimapa y Altura de Muros

- **Spec Asociada**: `specs/14-camera-minimap-and-stage-polish/spec.md`
- **Fecha**: 2026-11-12

---

## 1. Arquitectura y Diseño de Solución

El diseño respeta estrictamente la arquitectura limpia del proyecto: toda la matemática y lógica pura reside en `src/core/`, manteniéndose 100% testeable sin depender de `SceneTree` ni de nodos 3D de Godot.

```
                           ┌─────────────────────────┐
                           │   Player / Target Pos   │
                           └────────────┬────────────┘
                                        │
                    ┌───────────────────┴───────────────────┐
                    ▼                                       ▼
       ┌────────────────────────┐              ┌────────────────────────┐
       │    MinimapCore (Nuevo) │              │    FollowCameraCore    │
       │  (Cálculo 2D / Yaw /   │              │ (Altura dinámica Y,    │
       │   Bounds Normalizados) │              │  Delay inercial sutil) │
       └────────────┬───────────┘              └────────────┬───────────┘
                    │                                       │
                    ▼                                       ▼
       ┌────────────────────────┐              ┌────────────────────────┐
       │   HUD Minimap View     │              │ Camera3D / Arena View  │
       │   (en main.gd)         │              │ (GodotArenaBuilder)    │
       └────────────────────────┘              └────────────────────────┘
```

### 1.1 MinimapCore (`src/core/ui/minimap_core.gd`)
- Se extrae la lógica matemática del minimapa a un `MinimapCore` desacoplado (`RefCounted`).
- Corrige la orientación del minimapa:
  - Calcula la rotación del pivote del mapa en base al `camera_yaw_deg`.
  - Mapea las coordenadas mundiales $(X, Z)$ del jugador al espacio 2D del minimapa $(-1.0 \dots 1.0)$ respetando la orientación visual real del escenario.
  - Asegura que avanzar hacia el Norte proyecte el punto hacia la puerta Norte en el minimapa, sin desfase invertido.

### 1.2 FollowCameraCore (`src/core/camera/follow_camera_core.gd`)
- **Adaptación por altura del personaje (`target_y`)**:
  - Incorpora `height_elevation_factor`: a medida que el personaje sube a plataformas o pisos elevados ($Y > 0$), la cámara eleva su punto de mira y su altura relativa proporcionalmente, preservando el encuadre isométrico NDS y el horizonte de juego.
- **Inercia y delay orgánico (*Human-like smoothing*)**:
  - Sustituye el lerp rígido instantáneo por un amortiguador inercial calibrado:
    - Seguimiento horizontal ($X/Z$) con ligera latencia elástica (`smooth_speed_xz = 6.5`), simulando el retardo sutil de un operador humano.
    - Amortiguación vertical ($Y$) diferenciada (`smooth_speed_y = 5.0`), absorbiendo la brusquedad de saltos instantáneos sin perder el objetivo en cambios de piso.

### 1.3 Altura de Muros y Escenario (`levels/tutorial/stage_01_movement.tscn` y `WallMarker`)
- Se eleva la altura por defecto de `WallMarker` de `2.4m` a `5.5m`.
- En `stage_01_movement.tscn`, se actualizan los muros perimetrales (`stage_west_wall`, `stage_east_wall`, `stage_north_left_wall`, `stage_north_right_wall`) a `size.y = 5.5m`.
- Los bordillos del Sur (`stage_south_left_curb`, `stage_south_right_curb`) se mantienen bajos (`0.7m`) para garantizar campo de visión despejado desde la cámara isométrica Sur.
- Se actualizan los UV y materiales en `GodotArenaBuilderAdapter` para que la textura PSX escale sin estiramiento con la nueva altura de 5.5m.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ui/minimap_core.gd` | **Crear** | Lógica pura de proyección y rotación del minimapa en diamante. |
| `game/src/core/camera/follow_camera_core.gd` | **Modificar** | Soporte de elevación dinámica por altura y amortiguación inercial sutil (*human-like delay*). |
| `game/src/adapters/stage_map/markers/wall_marker.gd` | **Modificar** | Ajuste de altura por defecto a `5.5m`. |
| `game/src/adapters/godot_arena_builder_adapter.gd` | **Modificar** | Ajuste de escala UV de texturas de muros altos. |
| `game/levels/tutorial/stage_01_movement.tscn` | **Modificar** | Muros perimetrales Norte, Este y Oeste elevados a `5.5m`. |
| `game/src/scenes/main.gd` | **Modificar** | Integración de `MinimapCore` y consumo de la nueva cámara suave. |
| `game/tests/unit/test_minimap_core.gd` | **Crear** | Pruebas unitarias de orientación, rotación y proyección del minimapa. |
| `game/tests/unit/test_follow_camera.gd` | **Modificar** | Pruebas de elevación dinámica por altura y amortiguación inercial. |

---

## 3. Contratos, Modelos e Interfaces

### 3.1 `MinimapCore` (Nuevo)
```gdscript
class_name MinimapCore
extends RefCounted

var map_radius_px: float = 38.0
var camera_yaw_deg: float = -35.0
var world_bounds: Rect2 = Rect2(-10.0, -10.0, 20.0, 20.0)

func set_world_bounds(bounds: Rect2) -> void
func set_camera_yaw(yaw_deg: float) -> void
func get_minimap_rotation_rad() -> float
func world_to_minimap_offset(world_pos: Vector3) -> Vector2
```

### 3.2 Nuevos Parámetros en `FollowCameraCore`
```gdscript
var height_pitch_factor: float = 2.0
var height_lift_factor: float = 0.5
var smooth_speed_xz: float = 6.5
var smooth_speed_y: float = 5.0

func step_camera(current_cam_pos: Vector3, target_pos: Vector3, delta: float) -> Vector3
func get_dynamic_pitch_deg(target_y: float) -> float
```

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

### Pruebas Unitarias Automatizadas (`.\test.cmd`)
1. **`test_minimap_core.gd`**:
   - `test_minimap_rotation_matches_camera_yaw`: Verifica que la rotación 2D acompaña la rotación de cámara en el sentido correcto.
   - `test_world_to_minimap_offset_moves_north_towards_north_portal`: Comprueba que desplazarse en $+Z$ / $-Z$ y $+X$ / $-X$ traduce la posición de forma coherente con la escena.
   - `test_minimap_clamps_outside_bounds`: Verifica que si el jugador sale momentáneamente del stage no se rompe la proyección 2D.
2. **`test_follow_camera.gd`**:
   - `test_dynamic_elevation_scales_with_target_y`: Verifica que subir a una plataforma ($Y = 1.5$) incrementa la altura calculada de cámara.
   - `test_human_like_delay_smoothly_damps_sudden_target_displacement`: Verifica que una sacudida instantánea del target converge con amortiguamiento suave sin cortes abruptos.
   - `test_camera_y_axis_filters_jump_spikes`: Verifica que el movimiento vertical $Y$ amortigua los saltos rápidos.
3. **Verificación de Regresión**:
   - Ejecutar la suite completa (`93/93` actuales) para garantizar 0 regresiones.

---

## 5. Riesgos y Consideraciones Técnicas
- **Preservación del FOV y Ángulo NDS**: El ajuste dinámico por altura no debe alterar bruscamente el FOV (`32°`), únicamente su posición $Y$ y pequeño tilt para mantener el encuadre isométrico de *Ring of Fates*.
- **Compatibilidad con Stages 02 a 05**: Las pruebas deben verificar que el nuevo `WallMarker` por defecto (`5.5m`) no rompa la navegación ni la lectura de los stages existentes en `test_stage_map_reader.gd`.
