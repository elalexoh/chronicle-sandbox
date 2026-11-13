# Plan Técnico: Shader Retro NDS y Modelo de Personaje Clavat

- **Spec Asociada**: `specs/04-retro-nds-shader-and-character-model/spec.md`
- **Fecha**: 2026-11-07

## 1. Arquitectura y Diseño de Solución
Siguiendo las skills `godot-headless-and-gdscript` y `nds-retro-3d-and-shaders`, se divide la solución en dos capas desacopladas:

1. **Capa de Dominio Pura (`game/src/core/`)**:
   - `CharacterVisualConfig` (`RefCounted`): Define parámetros retro inmutables/configurables: tasa de refresco de animación stepped (`target_fps = 15.0`, `step_delta = 1.0 / 15.0`), alturas máximas de proyección de *Blob Shadow* (`max_shadow_height = 3.0`), escalas mínima/máxima (`min_shadow_scale = 0.45`, `max_shadow_scale = 1.0`), opacidades (`min_shadow_alpha = 0.18`, `max_shadow_alpha = 0.65`) y ruta esperada del modelo Clavat (`res://assets/models/characters/clavat_knight.glb`).
   - `CharacterVisualPort` (`RefCounted`): Puerto abstracto que recibe del Core las órdenes visuales ya resueltas en cada tick (`apply_animation_state(state_name: String, stepped_time: float)`, `apply_blob_shadow(world_y: float, scale_factor: float, alpha: float)`).
   - `CharacterVisualCore` (`RefCounted`): Máquina de estados determinista que evalúa `(is_on_floor, horizontal_speed, is_holding_stance, player_y, ground_y, delta)`:
     - Resuelve el estado activo con prioridad: `CASTING_STANCE` > `JUMP_FALL` > `RUN` > `IDLE`.
     - Acumula tiempo y solo avanza `stepped_time` en múltiplos de `1.0 / 15.0` segundos (`RN-04`). Al cambiar de estado, reinicia el acumulador y notifica inmediatamente el frame `0.0`.
     - Calcula la altura sobre el suelo `height = maxf(0.0, player_y - ground_y)` y interpola linealmente la escala y opacidad del *Blob Shadow* (`RN-05`).

2. **Capa de Shaders y Adaptadores (`game/assets/shaders/` y `game/src/adapters/`)**:
   - `game/assets/shaders/retro_nds.gdshader`: Shader espacial Godot 4 con `render_mode vertex_lighting, cull_back;`, textura `filter_nearest` y cuantización de color `RGB555` (`32` niveles por canal, configurable) sin *vertex jitter* de PS1 (`RN-01`).
   - `GodotCharacterVisualAdapter` (`Node3D`): Implementa la vista 3D del personaje Clavat bajo `VisualPivot`:
     - Intenta cargar `res://assets/models/characters/clavat_knight.glb` si existe; en caso contrario (o en modo headless sin importación previa), construye el modelo **Chibi Low-Poly Articulado de Clavat** (cabeza con casco/pelo, torso con túnica pixel-art `64x64` Nearest, brazo derecho con **Espada** en `RightHandSocket` y brazo izquierdo con **Escudo** en `LeftHandSocket`) usando `retro_nds.gdshader` (`RN-02`).
     - Aplica poses procedimentales cuantizadas al `stepped_time` recibido desde `CharacterVisualCore` (balanceo de brazos/piernas en `RUN`, postura de guardia/canalización en `CASTING_STANCE`, pose aérea en `JUMP_FALL`, respiración en `IDLE`), además de reproducir `AnimationPlayer` en modo `discrete` si el `.glb` contiene clips nativos.
     - Administra el nodo `BlobShadowMesh` (disco plano con material transparente sobre `ground_y + 0.015`) y un `RayCast3D` vertical hacia abajo para detectar la superficie de las plataformas (`0.0m`, `0.5m`, `1.0m`, `1.5m`).
   - `GodotPlayerController` (`CharacterBody3D`): Integra `CharacterVisualCore` y `GodotCharacterVisualAdapter` reemplazando la antigua cápsula celeste placeholder.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/assets/shaders/retro_nds.gdshader` | Crear | Shader espacial NDS (`vertex_lighting`, `filter_nearest`, cuantización RGB555). |
| `game/src/core/character_visual_config.gd` | Crear | Configuración de animación stepped (15 FPS), Blob Shadow y ruta de modelo. |
| `game/src/core/character_visual_port.gd` | Crear | Contrato/puerto entre `CharacterVisualCore` y la vista 3D. |
| `game/src/core/character_visual_core.gd` | Crear | Máquina de estados (`IDLE`, `RUN`, `JUMP_FALL`, `CASTING_STANCE`), reloj stepped a 15 FPS y cálculo matemático de *Blob Shadow*. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Crear | Adaptador visual 3D que carga `.glb` o construye el Clavat Chibi articulado con Espada, Escudo, `retro_nds.gdshader` y `BlobShadow`. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Reemplazar cápsula placeholder por `CharacterVisualCore` + `GodotCharacterVisualAdapter` y actualizar en `step_physics(delta)`. |
| `game/tests/fakes/fake_character_visual.gd` | Crear | Doble de prueba (`FakeCharacterVisual`) que registra estados de animación, tiempos stepped y parámetros de *Blob Shadow*. |
| `game/tests/unit/test_character_visual.gd` | Crear | Suite de pruebas unitarias para `RN-01` a `RN-05` y casos borde. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar el estado de `04-retro-nds-shader-and-character-model` a Completado tras verificar `.\test.cmd`. |

## 3. Contratos, Modelos e Interfaces

### `CharacterVisualCore` (`game/src/core/character_visual_core.gd`)
```gdscript
class_name CharacterVisualCore
extends RefCounted

const STATE_IDLE: String = "IDLE"
const STATE_RUN: String = "RUN"
const STATE_JUMP_FALL: String = "JUMP_FALL"
const STATE_CASTING_STANCE: String = "CASTING_STANCE"

func _init(config: CharacterVisualConfig, visual_port: CharacterVisualPort = null) -> void
func update_visuals(
	is_on_floor: bool,
	horizontal_speed: float,
	is_holding_stance: bool,
	player_y: float,
	ground_y: float,
	delta: float
) -> void
func get_current_state() -> String
func get_stepped_time() -> float
func get_shadow_world_y() -> float
func get_shadow_scale() -> float
func get_shadow_alpha() -> float
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `FakeCharacterVisual` (`extends CharacterVisualPort`): Captura el historial de llamadas a `apply_animation_state` y `apply_blob_shadow` sin instanciar nodos 3D ni shaders en memoria de GPU.
- **Casos de prueba unitarios (`game/tests/unit/test_character_visual.gd`)**:
  1. Prioridad de estados: `IDLE` por defecto, transición a `RUN` con velocidad horizontal, prioridad de `JUMP_FALL` en aire y máxima prioridad de `CASTING_STANCE` al mantener `[Y]`.
  2. Cuantización temporal a `15 FPS`: Verificar que 3 ticks de `60 Hz` (`3 * 0.0166s = 0.05s < 0.0666s`) mantienen `stepped_time == 0.0`, y en el 4to tick (`0.0666s`) avanza exactamente un paso de `1/15s`.
  3. Reinicio de acumulador al cambiar de estado de animación.
  4. Cálculo de *Blob Shadow*: en el suelo (`player_y == ground_y`) escala = `1.0` y opacidad máxima; a mitad de altura y altura máxima la escala/opacidad se reducen hasta sus límites mínimos sin bajar de `min_shadow_scale` / `min_shadow_alpha`.
  5. Casos borde: `delta <= 0.0`, `ground_y` superior a `player_y` (clamp de altura a `0.0`) y carga del shader `retro_nds.gdshader` + construcción sin errores del adaptador `GodotCharacterVisualAdapter` con Espada, Escudo y *Blob Shadow*.
- **Verificación CLI**: Ejecución de `.\test.cmd` pasando todas las suites existentes y nuevas con `0 failed`.

## 5. Riesgos y Consideraciones Técnicas
- **Ejecución Headless de Shaders**: En modo `--headless` (Dummy renderer de Godot), los `ShaderMaterial` se cargan y asignan como recursos válidos sin compilar pipelines gráficos pesados, garantizando velocidad en `.\test.cmd`.
- **Escalones del Test Arena (`0.5m`, `1.0m`, `1.5m`)**: El `RayCast3D` del adaptador detecta la cara superior de cada escalón para que la *Blob Shadow* se pose sobre la plataforma cuando el jugador salta encima de un bloque.
