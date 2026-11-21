# Plan Técnico: Transiciones Modulares entre Stages y Escenas (`Modular Transitions`)

- **Spec Asociada**: `specs/26-modular-stage-transitions/spec.md`
- **Fecha**: 2026-11-13

---

## 1. Arquitectura y Diseño de Solución

La solución sigue la arquitectura hexagonal del proyecto separando de forma estricta la máquina de estados y cálculo temporal (`ScreenTransitionCore`) de la presentación gráfica sobre el motor (`GodotScreenTransitionAdapter`):

```mermaid
flowchart LR
    subgraph CapaCore["src/core/transition/ (100% RefCounted)"]
        STC["ScreenTransitionCore<br>(FSM: Idle -> FadeOut -> Covered -> FadeIn)"]
    end

    subgraph CapaAdaptador["src/adapters/ & scenes/ (Godot 4)"]
        GSTA["GodotScreenTransitionAdapter<br>(CanvasLayer 100 + ColorRect + Shader)"]
        SBX["SandboxTransitions<br>(sandbox_transitions.tscn)"]
        MAIN["MainScene (Tutorial Stages)"]
        BOOT["BootSelector"]
    end

    subgraph Shaders["src/shaders/transitions/"]
        SHD["transition.gdshader<br>(factor, aspect, shape, feathering)"]
    end

    GSTA -->|"Actualiza 60Hz"| STC
    GSTA -->|"Aplica Material"| SHD
    SBX --> GSTA
    MAIN --> GSTA
    BOOT --> GSTA
```

### Flujo de Ejecución Canónico
1. El llamador invoca `transition_to_scene(path, preset)` o `transition_action(callable, preset)`.
2. `ScreenTransitionCore` pasa a `STATE_FADING_OUT` y bloquea inputs (`is_input_blocked() == true`).
3. El adaptador actualiza el uniform `factor` del shader en cada cuadro en función del progreso.
4. Al alcanzar el 100% (`factor = 1.0`), entra en `STATE_COVERED` y se ejecuta la acción en pantalla oculta (cambio de Stage o carga de escena).
5. Tras el tiempo de espera (`hold_duration = 0.05s`), pasa a `STATE_FADING_IN`, reduciendo el `factor` a 0.0.
6. Al finalizar, retorna a `STATE_IDLE`, desbloquea inputs y emite `transition_finished`.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/shaders/transitions/transition.gdshader` | Crear | Shader de transición por canvas_item con soporte para factor, gradiente y texturas de forma. |
| `game/src/core/transition/screen_transition_core.gd` | Crear | Máquina de estados pura `RefCounted` con cálculo determinista de progreso y bloqueo de input. |
| `game/src/adapters/godot_screen_transition_adapter.gd` | Crear | Adaptador `CanvasLayer` con `ColorRect`, enlace de uniforms de shader y texturas de máscara procedurales/fallback. |
| `game/src/scenes/sandbox_transitions.tscn` y `.gd` | Crear | Escena interactiva de pruebas para previsualizar presets (Fade, Diamond, Iris) y ajustar tiempos en vivo. |
| `game/src/scenes/main.gd` | Modificar | Integración del adaptador en el cambio de salas de la Mazmorra Tutorial (`_on_stage_gate_entered`). |
| `game/src/scenes/boot_selector.gd` | Modificar | Adición de opción para acceder al sandbox de transiciones y transición suave al cargar niveles. |
| `game/tests/unit/test_screen_transition.gd` | Crear | Suite de pruebas unitarias headless (`GutTestLite`) para `ScreenTransitionCore` y ciclo del adaptador. |
| `game/tests/run_tests.gd` | Modificar | Registro de `test_screen_transition.gd` en la suite de pruebas. |
| `docs/contexto_proyecto.md` | Modificar | Registro del subsistema en la Matriz Canónica $O(1)$ y actualización del historial de specs. |

---

## 3. Contratos, Modelos e Interfaces

### 3.1 `ScreenTransitionCore` (`game/src/core/transition/screen_transition_core.gd`)
```gdscript
class_name ScreenTransitionCore
extends RefCounted

enum State { IDLE, FADING_OUT, COVERED, FADING_IN }
enum Preset { FADE_BLACK, DIAMOND_WIPE, CIRCLE_IRIS }

var state: int = State.IDLE
var current_preset: int = Preset.FADE_BLACK
var progress: float = 0.0 ## 0.0 (abierto/transparente) a 1.0 (pantalla completamente cubierta)

func start_transition(preset: int = Preset.FADE_BLACK, on_covered_callback: Callable = Callable()) -> bool:
func step(delta: float) -> void:
func is_input_blocked() -> bool:
func get_progress() -> float:
func get_state() -> int:
func is_active() -> bool:
```

### 3.2 `GodotScreenTransitionAdapter` (`game/src/adapters/godot_screen_transition_adapter.gd`)
```gdscript
class_name GodotScreenTransitionAdapter
extends CanvasLayer

@export var default_preset: ScreenTransitionCore.Preset = ScreenTransitionCore.Preset.FADE_BLACK
@export var fade_out_duration: float = 0.35
@export var hold_duration: float = 0.05
@export var fade_in_duration: float = 0.35
@export var base_color: Color = Color(0.04, 0.05, 0.08, 1.0)

func transition_to_scene(scene_path: String, preset: int = -1) -> void:
func transition_action(action: Callable, preset: int = -1) -> void:
func get_core() -> ScreenTransitionCore:
```

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Aislamiento en Modo Headless**: `ScreenTransitionCore` se prueba sin `SceneTree` ni GPU, alimentando valores de `delta` controlados para validar cada transición de estado y el clamping de `progress`.
- **Casos de Prueba en `test_screen_transition.gd`**:
  1. `test_initial_state_is_idle_and_unblocked`: Comprobar estado inicial y `is_input_blocked() == false`.
  2. `test_fading_out_advances_monotonically_and_blocks_input`: Avance continuo hacia 1.0 y bloqueo de control.
  3. `test_covered_triggers_callback_once_at_full_progress`: Verificación de que el callback se ejecuta exactamente con `progress = 1.0`.
  4. `test_fading_in_decreases_progress_to_zero_and_returns_to_idle`: Apertura completa y vuelta a IDLE.
  5. `test_concurrent_start_request_ignored_while_active`: Protección anti-parpadeo ante solicitudes solapadas.
  6. `test_adapter_headless_safety_without_gpu`: Instanciación y ejecución segura del adaptador sin render de pantalla activa.

---

## 5. Riesgos y Consideraciones Técnicas

- **Compatibilidad con `RendererDummy` (Headless)**: Los shaders de `canvas_item` no compilan ni ejecutan passes en modo dummy headless. El adaptador debe mantener el estado visual sincronizado mediante setters defensivos sin asumir llamadas nativas de GPU durante los tests.
- **Texturas de Máscara Procedurales**: En lugar de depender de rutas externas no importadas para los rombos o iris, el adaptador genera imágenes/texturas procedurales en memoria (`ImageTexture`) para cada preset si no se asignan texturas externas, evitando dependencias rotas.