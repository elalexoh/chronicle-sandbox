# Plan Técnico: Scaffolding Inicial del Proyecto Godot 4

- **Spec Asociada**: `specs/01-project-scaffolding/spec.md`
- **Fecha**: 2026-10-25

## 1. Arquitectura y Diseño de Solución
El scaffolding inicial establece los cimientos del proyecto bajo dos principios clave:
1. **Arquitectura Hexagonal / Clean en GDScript (`game/src/`)**:
   - `game/src/core/`: Contiene clases puras (`RefCounted`) con tipado estático estricto. Para validar el patrón desde el día 1, se creará `GameSessionCore` junto con el contrato/puerto `TelemetryPort` (o `ClockPort`), que permite registrar ticks y estado de inicialización sin acoplarse a `Time` ni a `Node` de Godot.
   - `game/src/adapters/`: Contiene las implementaciones concretas que conectan con las APIs de Godot (`GodotClockAdapter`).
   - `game/src/scenes/`: Contiene la escena principal mínima (`main.tscn` y `main.gd`) que instancia el adaptador y el núcleo.
2. **Runner de Pruebas Unitarias y Compatibilidad GUT (`game/tests/`)**:
   - Se configura `.gutconfig.json` apuntando a `res://tests/unit` con prefijo `test_` y sufijo `.gd`.
   - Además de soportar el addon `addons/gut/` en el editor, se provee una clase base ligera compatible con la API de aserciones de GUT (`assert_eq`, `assert_true`, `assert_not_null`, `before_each`) y un script runner headless (`res://tests/run_tests.gd` que hereda de `SceneTree`) capaz de ejecutar toda la suite `res://tests/unit/test_*.gd` con `godot --headless -s res://tests/run_tests.gd` incluso antes de descargar recursos externos del AssetLib, o delegar a GUT si está instalado.
3. **Scripts Clean CLI (`status.cmd`, `test.cmd`)**:
   - Ambos scripts delegan la detección del binario de Godot a un helper corto o lógica autocontenida que consulta:
     1. Archivo `.godot_path` en la raíz del proyecto (si existe).
     2. Variable/comando `godot` o `godot4` en el `PATH` de Windows.
     3. Rutas habituales en Windows (`%LOCALAPPDATA%\Programs\Godot`, `C:\Program Files\Godot`, `%USERPROFILE%\Desktop`, `%USERPROFILE%\Downloads`, `E:\www\Deeply\godot`).

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `.gitignore` | Crear | Ignorar `.godot/`, `.godot_path`, archivos temporales e importaciones locales. |
| `status.cmd` | Crear | Diagnóstico en una línea del estado de Git, ruta detectada de Godot 4 y estructura del proyecto. |
| `test.cmd` | Crear | Ejecución en una línea de la suite de pruebas unitarias de Godot en modo headless. |
| `game/project.godot` | Crear | Archivo de configuración principal de Godot 4.x con escena principal y ajustes base. |
| `game/.gutconfig.json` | Crear | Configuración estándar de GUT para ejecución desde CLI/Editor. |
| `game/src/core/ports/clock_port.gd` | Crear | Contrato/puerto base para obtener tiempo delta y marca de tiempo actual sin depender del motor. |
| `game/src/core/game_bootstrap.gd` | Crear | Clase de dominio pura (`RefCounted`) que gestiona el estado de arranque y ciclo de tick usando `ClockPort`. |
| `game/src/adapters/godot_clock_adapter.gd` | Crear | Adaptador concreto que implementa `ClockPort` usando `Time.get_ticks_msec()` de Godot. |
| `game/src/scenes/main.gd` | Crear | Script de la escena principal que conecta `GodotClockAdapter` con `GameBootstrap`. |
| `game/src/scenes/main.tscn` | Crear | Escena principal mínima verificable en Godot 4. |
| `game/tests/test_case.gd` | Crear | Clase base de pruebas unitarias compatible con aserciones GUT (`assert_eq`, `assert_true`, etc.). |
| `game/tests/run_tests.gd` | Crear | Runner headless (`SceneTree`) que descubre y ejecuta todos los tests en `res://tests/unit/` y devuelve código de salida `0` o `1`. |
| `game/tests/fakes/fake_clock.gd` | Crear | Doble de prueba (`FakeClock`) que hereda de `ClockPort` permitiendo avanzar el tiempo manualmente en tests. |
| `game/tests/unit/test_game_bootstrap.gd` | Crear | Pruebas unitarias de `GameBootstrap` usando `FakeClock` para verificar RN-01 y RN-02. |

## 3. Contratos, Modelos e Interfaces
### `ClockPort` (`res://src/core/ports/clock_port.gd`)
```gdscript
class_name ClockPort
extends RefCounted

func now_msec() -> int:
    return 0
```

### `GameBootstrap` (`res://src/core/game_bootstrap.gd`)
```gdscript
class_name GameBootstrap
extends RefCounted

var _clock: ClockPort
var _is_initialized: bool = false
var _boot_timestamp_msec: int = 0
var _tick_count: int = 0

func _init(clock: ClockPort) -> void
func initialize() -> bool
func step() -> int
func is_initialized() -> bool
func get_uptime_msec() -> int
func get_tick_count() -> int
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `FakeClock` (`game/tests/fakes/fake_clock.gd`): Permite fijar y avanzar manualmente el reloj en milisegundos (`advance_msec(delta: int)`) y contabilizar cuántas veces fue consultado (`calls_count`), aislando totalmente `GameBootstrap` del reloj real del sistema.
- **Casos de prueba unitarios (`game/tests/unit/test_game_bootstrap.gd`)**:
  1. `test_initialize_records_boot_timestamp_and_marks_initialized`: Verifica que al inicializar se registre el tiempo exacto provisto por `FakeClock`.
  2. `test_step_increments_tick_count_when_initialized`: Verifica el conteo de ticks y el cálculo de `uptime_msec` al avanzar `FakeClock`.
  3. `test_step_fails_gracefully_before_initialize`: Verifica el caso borde donde se invoca `step()` antes de `initialize()`.
- **Verificación manual / integración**:
  - Ejecución de `.\status.cmd` y `.\test.cmd` desde la raíz del proyecto.

## 5. Riesgos y Consideraciones Técnicas
- **Ausencia de Godot en `PATH` por defecto en Windows**: Como Godot suele descargarse como un ejecutable portable sin instalador, el mecanismo de búsqueda + archivo `.godot_path` garantiza que el usuario pueda apuntar a su binario una sola vez sin modificar las variables de entorno del sistema.
