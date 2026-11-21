# Plan Técnico: Showroom de Animaciones, Cámara Orbital y Filtro de Escenas en Boot

- **Spec Asociada**: `specs/44-animation-showroom-and-model-tester/spec.md`
- **Fecha**: 2026-11-13

## 1. Arquitectura y Diseño de Solución

1. **Lógica de Cámara Orbital Pura (`src/core/camera/orbit_inspection_camera_core.gd`)**:
   - Clase pura `RefCounted` que implementa coordenadas esféricas:
     $$x = \text{target.x} + d \cdot \cos(\text{pitch}) \cdot \sin(\text{yaw})$$
     $$y = \text{target.y} + d \cdot \sin(\text{pitch})$$
     $$z = \text{target.z} + d \cdot \cos(\text{pitch}) \cdot \cos(\text{yaw})$$
   - Control de zoom clamp entre $1.2\text{m}$ y $8.0\text{m}$.
   - Control de pitch acotado entre $-15^\circ$ y $+80^\circ$.
   - Determinista, sin dependencias de nodos de Godot, testeable unitariamente.

2. **Nivel Showroom (`src/scenes/showroom/animation_showroom_level.gd` y `.tscn`)**:
   - Escena con entorno del bosque: suelo circular con vegetación, iluminación cálida, shader retro NDS y post-proceso Kuwahara.
   - Personaje anclado en $(0, 0, 0)$: las entradas de movimiento no desplazan al personaje en el eje XZ, permitiendo que el jugador ataque ([A]), mantenga giro cargado ([A]), salte ([B]) o canalice magia ([Y]) permaneciendo siempre en el punto focal de la cámara.
   - Manejador de entrada para el mouse (`_unhandled_input`):
     - Arrastre con clic derecho o izquierdo $\to$ `orbit(delta_x, delta_y)`.
     - Rueda de scroll $\to$ `zoom(factor)`.
     - Stick derecho y gatillos de Gamepad.
   - Catálogo de modelos humanoides:
     1. `res://assets/models/characters/kenney_character.glb` (Cubito)
     2. `res://assets/models/characters/deeply/Annia.fbx` (Annia Mixamo)
     3. `res://assets/models/characters/kaykit_knight.glb` (Caballero KayKit)
     4. `res://assets/models/characters/kaykit_skeleton_warrior.glb` (Esqueleto Guerrero)
     5. `res://assets/models/characters/kaykit_skeleton_minion.glb` (Esqueleto Minion)
     6. `res://assets/models/characters/kenney_orc.glb` (Orco)
   - Controles de tiempo (Pausa, Slow Motion 0.25x / 1.0x).
   - Botón para volver al selector de arranque (`BootSelector`).

3. **Selector de Arranque (`BootSelector`)**:
   - Se ocultan los botones de sandboxes auxiliares.
   - Se exponen exactamente 3 botones principales:
     1. `[ 1 ] Mazmorra Tutorial / Test Arena`
     2. `[ 2 ] Nivel Bosque`
     3. `[ 3 ] Showroom de Animaciones y Modelos`
   - Navegación fluida con Teclado, Gamepad y Ratón.

## 2. Archivos a Crear / Modificar

| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/camera/orbit_inspection_camera_core.gd` | Crear | Lógica matemática pura para cámara orbital esférica y zoom con clamps. |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Crear | Controlador del showroom: anclaje de personaje, cámara orbital, cambio de modelo y HUD de tiempo. |
| `game/src/scenes/showroom/animation_showroom_level.tscn` | Crear | Escena Godot del showroom con ambiente bosque y plataforma central. |
| `game/src/scenes/boot_selector.gd` | Modificar | Limitar las opciones a 3 botones principales e integrar la ruta del showroom. |
| `game/tests/unit/test_orbit_inspection_camera.gd` | Crear | Pruebas unitarias de la cámara orbital y zoom. |
| `game/tests/unit/test_boot_selector.gd` | Modificar | Actualizar pruebas unitarias del selector de arranque para validar 3 botones principales. |
| `docs/contexto_proyecto.md` | Modificar | Registrar la especificación 44 y actualizar la Matriz Canónica. |

## 3. Contratos, Modelos e Interfaces

```gdscript
class_name OrbitInspectionCameraCore
extends RefCounted

var yaw: float = 0.0
var pitch: float = 0.35
var distance: float = 3.2
var min_distance: float = 1.2
var max_distance: float = 8.0
var min_pitch: float = deg_to_rad(-15.0)
var max_pitch: float = deg_to_rad(80.0)

func orbit(delta_yaw: float, delta_pitch: float) -> void
func zoom(delta_zoom: float) -> void
func get_camera_position(target: Vector3) -> Vector3
func get_look_at_target(target: Vector3) -> Vector3
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Mocks / Fakes**: `OrbitInspectionCameraCore` no requiere nodos externos, probado de forma 100% determinista.
- **Pruebas Unitarias (`test_orbit_inspection_camera.gd`)**:
  - Test 1: Comportamiento inicial y cálculo de posición esférica.
  - Test 2: Órbita horizontal (yaw continuo) y elevación vertical con clamp de pitch.
  - Test 3: Zoom in y zoom out con límites estrictos entre $1.2\text{m}$ y $8.0\text{m}$.
- **Pruebas Unitarias (`test_boot_selector.gd`)**:
  - Validar que `BootSelector` instancie los 3 botones principales y que al presionar [3] o invocar la acción del showroom se navegue a la nueva escena.
- **Ejecución**: `.\test.cmd` para verificar toda la suite.

## 5. Riesgos y Consideraciones Técnicas
- Al alternar modelos con distintas escalas (ej. Annia vs Kenney cubito), la escala relativa debe normalizarse en `GodotCharacterVisualAdapter` para mantener visibilidad constante sin desbordar el encuadre.
