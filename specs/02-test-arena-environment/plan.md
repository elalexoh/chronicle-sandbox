# Plan Técnico: Entorno de Pruebas 3D (Test Arena Sandbox)

- **Spec Asociada**: `specs/02-test-arena-environment/spec.md`
- **Fecha**: 2026-10-25

## 1. Arquitectura y Diseño de Solución
Siguiendo la separación entre dominio puro (`src/core/`) y motor (`src/adapters/`, `src/scenes/`):
1. **Modelos y Lógica de Dominio (`game/src/core/arena/`)**:
   - `ArenaLayoutConfig` (`RefCounted`): Define las dimensiones del suelo (`Vector3(20.0, 0.5, 20.0)`), posición y objetivo de la cámara (`Vector3(0.0, 11.0, 12.0)` mirando a `Vector3(0.0, 0.5, 0.0)`), posición de spawn (`Vector3(0.0, 0.0, 4.0)`) y la lista de bloques de elevación (`0.5m`, `1.0m`, `1.5m`). Incluye métodos puros `is_within_bounds(point: Vector3) -> bool` y `clamp_to_bounds(point: Vector3) -> Vector3`.
   - `ArenaDirector` (`RefCounted`): Orquesta la construcción del escenario a través de `ArenaBuilderPort` y genera el resumen de telemetría/estado para el HUD combinando `ClockPort` y métricas de FPS.
2. **Puerto de Construcción (`game/src/core/ports/arena_builder_port.gd`)**:
   - Define los métodos abstractos:
     - `clear_arena() -> void`
     - `build_floor(size: Vector3, position: Vector3) -> void`
     - `build_elevation_block(id: String, size: Vector3, position: Vector3) -> void`
     - `build_spawn_placeholder(position: Vector3, height: float, radius: float) -> void`
     - `configure_camera(position: Vector3, target: Vector3, fov: float) -> void`
     - `update_debug_hud(text: String) -> void`
3. **Adaptador Godot 3D (`game/src/adapters/godot_arena_builder_adapter.gd`)**:
   - Implementa `ArenaBuilderPort` instanciando nodos reales de Godot 4 dentro de la escena:
     - Suelo: `StaticBody3D` + `CollisionShape3D` (`BoxShape3D`) + `MeshInstance3D` (`BoxMesh`) con un `StandardMaterial3D` y textura procedural tipo damero/grilla (`NoiseTexture2D` / `Gradient` o patrón visual limpio) con `uv1_triplanar = true` para percibir escala en metros.
     - Bloques de elevación: `StaticBody3D` + `BoxShape3D` + `BoxMesh` con colores diferenciados por altura (`0.5m` verde, `1.0m` ámbar, `1.5m` azul cristal).
     - Spawn Placeholder: `Node3D` (`SpawnPlaceholder`) con `MeshInstance3D` (`CapsuleMesh`) posicionado exactamente sobre la superficie en `spawn_position`.
     - Cámara y HUD: Posiciona el nodo `Camera3D` de la escena y actualiza el texto del nodo `Label` en el `CanvasLayer`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ports/arena_builder_port.gd` | Crear | Contrato para construir geometría de la arena, cámara y actualizar HUD. |
| `game/src/core/arena/arena_layout_config.gd` | Crear | Configuración espacial de la arena, bloques de altura y validación de límites (`is_within_bounds`, `clamp_to_bounds`). |
| `game/src/core/arena/arena_director.gd` | Crear | Orquestador puro que construye la arena vía `ArenaBuilderPort` y formatea el texto del HUD. |
| `game/src/adapters/godot_arena_builder_adapter.gd` | Crear | Adaptador que crea nodos `StaticBody3D`, `CollisionShape3D`, `MeshInstance3D`, ajusta `Camera3D` y actualiza `Label`. |
| `game/src/scenes/main.gd` | Modificar | Integrar `ArenaDirector` y `GodotArenaBuilderAdapter` para construir la arena al iniciar y refrescar el HUD. |
| `game/src/scenes/main.tscn` | Modificar | Agregar `WorldEnvironment`, `DirectionalLight3D`, `Camera3D`, `ArenaGeometry` (`Node3D`) y `DebugHud` (`CanvasLayer`/`Label`). |
| `game/tests/fakes/fake_arena_builder.gd` | Crear | Doble de prueba (`FakeArenaBuilder`) que registra todas las llamadas de construcción y actualizaciones del HUD. |
| `game/tests/unit/test_arena_environment.gd` | Crear | Suite de pruebas unitarias para `ArenaLayoutConfig` y `ArenaDirector` usando `FakeArenaBuilder` y `FakeClock`. |

## 3. Contratos, Modelos e Interfaces
### `ArenaBuilderPort` (`res://src/core/ports/arena_builder_port.gd`)
```gdscript
class_name ArenaBuilderPort
extends RefCounted

func clear_arena() -> void: pass
func build_floor(size: Vector3, position: Vector3) -> void: pass
func build_elevation_block(id: String, size: Vector3, position: Vector3) -> void: pass
func build_spawn_placeholder(position: Vector3, height: float, radius: float) -> void: pass
func configure_camera(position: Vector3, target: Vector3, fov: float) -> void: pass
func update_debug_hud(text: String) -> void: pass
```

### `ArenaLayoutConfig` (`res://src/core/arena/arena_layout_config.gd`)
```gdscript
class_name ArenaLayoutConfig
extends RefCounted

var arena_name: String = "FFCC Test Arena"
var floor_size: Vector3 = Vector3(20.0, 0.5, 20.0)
var spawn_position: Vector3 = Vector3(0.0, 0.0, 4.0)
var camera_position: Vector3 = Vector3(0.0, 11.0, 12.0)
var camera_target: Vector3 = Vector3(0.0, 0.5, 0.0)
var camera_fov: float = 45.0

func get_elevation_blocks() -> Array[Dictionary]
func is_within_bounds(point: Vector3) -> bool
func clamp_to_bounds(point: Vector3, margin: float = 0.5) -> Vector3
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `FakeArenaBuilder` (`game/tests/fakes/fake_arena_builder.gd`): Almacena en memoria `floor_built`, `blocks_built` (`Array[Dictionary]`), `spawn_placeholder_data`, `camera_data` y `last_hud_text`.
  - `FakeClock` (`game/tests/fakes/fake_clock.gd`): Reutilizado para simular el tiempo activo en el HUD.
- **Casos de prueba unitarios (`game/tests/unit/test_arena_environment.gd`)**:
  1. `test_layout_config_bounds_validation_and_clamping`: Comprueba `is_within_bounds` y `clamp_to_bounds` en el centro, bordes y fuera del suelo de `20x20`.
  2. `test_director_builds_floor_three_elevation_blocks_spawn_and_camera`: Verifica que `ArenaDirector.build_arena()` invoque todos los pasos en `FakeArenaBuilder` con las alturas `0.5`, `1.0` y `1.5`.
  3. `test_director_clamps_out_of_bounds_spawn_before_building`: Verifica que si `spawn_position` está fuera del suelo, la cápsula se cree dentro del límite permitido.
  4. `test_director_updates_debug_hud_with_arena_metrics`: Verifica que el HUD incluya el nombre de la arena, cantidad de bloques, FPS y uptime.
  5. `test_director_fails_gracefully_with_null_dependencies`: Verifica manejo seguro ante dependencias nulas.

## 5. Riesgos y Consideraciones Técnicas
- **Compatibilidad Headless**: Todos los materiales y mallas creados en `GodotArenaBuilderAdapter` usan recursos nativos (`BoxMesh`, `CapsuleMesh`, `StandardMaterial3D`) que funcionan tanto en el renderizador `Forward+` del editor como en modo `--headless`.
