# Plan Técnico: Piloto de Integración de Juicee (Game Feel 3D)

- **Spec Asociada**: `specs/131-juicee-game-feel-pilot/spec.md`
- **Fecha**: 2026-12-01

## 1. Arquitectura y Diseño de Solución
La integración sigue estrictamente la arquitectura **Hexagonal / Clean Core** del proyecto:
1. **Capa Core (`game/src/core/`)**: Sin cambios invasivos ni dependencias externas. Se reutilizan los eventos/puertos existentes (`CombatFeedbackPort`, `CharacterVisualPort`) o, si se requiere desacoplar explícitamente secuencias nombradas de feedback, un puerto ligero `GameFeelPort` (`RefCounted`) con métodos semánticos (`play_melee_hit(intensity: float)`, `play_jump_land(intensity: float)`, `play_camera_shake(intensity: float)`).
2. **Capa de Addon (`game/addons/juicee/`)**: Instalación limpia desde la release oficial (MIT) de `Kelpekk/Juicee`, habilitada en `game/project.godot`. Ningún script de `src/core/` importa o referencia clases de este directorio.
3. **Capa de Adaptadores (`game/src/adapters/vfx/` o `game/src/adapters/juice/`)**:
   - **`GodotJuiceeFeedbackAdapter` (`Node`)**: Envuelve uno o más nodos `JuiceePlayer` configurables en el Inspector. Traduce llamadas semánticas del puerto/controlador (`melee_hit`, `jump_takeoff`, `jump_land`, `hit_flash`) a `juicee_player.play(&"...")`.
   - Expone `@export var enabled: bool = true` y `@export_group("Juicee Pilot")` para activar/desactivar rápidamente el feedback de Juicee frente al feedback legacy en el piloto y facilitar pruebas A/B en Editor.
   - Reemplaza progresivamente los tweens ad-hoc locales dentro de la escena piloto (ej. micro-squash de aterrizaje o shake de impacto) delegándolos a las secuencias del `JuiceePlayer`.
4. **Escena Piloto Aislada**:
   - Se utiliza `game/src/levels/poc_sandbox/` (o una subescena/variante piloto dedicada si se prefiere no ensuciar el PoC principal) con `GodotPlayerController`, `GodotFollowCameraAdapter`, un objetivo de combate y un nodo `GodotJuiceeFeedbackAdapter` + `JuiceePlayer` preconfigurado.

## 2. Archivos a Crear / Modificar (Cuando se apruebe implementar)
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/addons/juicee/` | Crear (Instalar) | Plugin Kelpekk/Juicee (MIT) sin modificaciones internas. |
| `game/project.godot` | Modificar | Habilitar `juicee` en `[editor_plugins]` y autoload si el plugin lo requiere. |
| `game/src/core/ports/game_feel_port.gd` | Crear | Contrato puro `RefCounted` para eventos de game feel sin acoplar al motor. |
| `game/src/adapters/vfx/godot_juicee_feedback_adapter.gd` | Crear | Adaptador `Node` que encapsula `JuiceePlayer` con `@export` Inspector-first y guards `is_instance_valid()`. |
| `game/src/scenes/sandbox_juicee_pilot.tscn` / `.gd` | Crear | Escena piloto aislada (Clavat + Dummy + Cámara 34° + `JuiceePlayer`) para validar 3D, shaders NDS/Painterly y reemplazo de tweens ad-hoc. |
| `game/tests/fakes/fake_game_feel_port.gd` | Crear | Doble de prueba que registra secuencias disparadas e intensidades para tests headless. |
| `game/tests/unit/test_juicee_pilot_adapter.gd` | Crear | Pruebas unitarias headless del puerto, degradación null-safe y verificación de no-dependencia en `src/core/`. |
| `docs/contexto_proyecto.md` | Modificar | Registrar el piloto en la Matriz Canónica y el historial de specs al finalizar. |

## 3. Contratos, Modelos e Interfaces
```gdscript
# game/src/core/ports/game_feel_port.gd
class_name GameFeelPort
extends RefCounted

func play_sequence(_sequence_name: StringName, _intensity: float = 1.0) -> void:
    pass

func stop_all() -> void:
    pass
```

```gdscript
# game/src/adapters/vfx/godot_juicee_feedback_adapter.gd
class_name GodotJuiceeFeedbackAdapter
extends Node

@export_group("Juicee Pilot")
@export var enabled: bool = true
@export var juicee_player: Node # Referencia tipada/duck-typed a JuiceePlayer para no romper si el plugin está deshabilitado
@export var warmup_shaders_on_ready: bool = false
```
*Nota técnica*: Referenciar `JuiceePlayer` de forma segura (o mediante `has_method(&"play")`) permite que los tests unitarios headless y escenas sin el plugin no fallen por errores de compilación cruzada si se desactiva temporalmente.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `FakeGameFeelPort` (hereda de `GameFeelPort`) que almacena `played_sequences: Array[Dictionary]` y `stopped_count: int`.
  - `FakeJuiceePlayer` (nodo o `RefCounted` stub con `play(name)` y `stop()`) para testear `GodotJuiceeFeedbackAdapter` en headless sin depender de animaciones reales.
- **Casos de prueba unitarios (`test_juicee_pilot_adapter.gd`)**:
  1. Verificar que `FakeGameFeelPort` registra secuencias e intensidades esperadas desde eventos simulados de combate/locomoción.
  2. Verificar que `GodotJuiceeFeedbackAdapter` degrada de forma segura (`enabled = false`, `juicee_player = null`, o nodo liberado) sin errores ni excepciones.
  3. Verificar que `.\test.cmd` completo pasa en verde con `addons/juicee/` habilitado y sin fugas de memoria.
- **Verificación manual / integración en Godot Editor**:
  - Probar `sandbox_juicee_pilot.tscn` ejecutando combo de 3 golpes, salto/aterrizaje y *Live Tuning* de intensidad en el Inspector de `JuiceePlayer`.
  - Inspeccionar visualmente que `retro_nds.gdshader` / `painterly_character.gdshader` restauran su color original tras `Flash` / `Shader Parameter` y que la cámara `FollowCameraCore` vuelve exactamente a su offset tras `Shake 3D`.
  - Documentar en un breve reporte de hallazgos qué efectos de Juicee reemplazan limpiamente a los tweens ad-hoc actuales para decidir la migración en `godot_character_visual_adapter.gd` y `godot_follow_camera_adapter.gd`.

## 5. Riesgos y Consideraciones Técnicas
- **Autoloads del plugin en modo headless**: Si `Juicee` registra un `Autoload` que accede a `RenderingServer` o `DisplayServer` en `_ready()`, podría emitir warnings o fallar en `.\test.cmd` headless. Se verificará en la primera tarea tras instalar el addon.
- **Conflicto de `ShaderMaterial` en Flash**: Los personajes usan `ShaderMaterial` custom (`retro_nds.gdshader`, `painterly_character.gdshader`), no `StandardMaterial3D`. Probablemente haya que usar el efecto `Shader Parameter` de Juicee en lugar de `Flash` genérico.
- **Conflicto de cámara**: `GodotFollowCameraAdapter` actualiza `Camera3D.global_position` cada frame desde `FollowCameraCore`. Un `Shake 3D` de Juicee que mueva directamente `Camera3D.position` puede ser sobrescrito por el adapter; conviene aplicarlo sobre un nodo pivote/hijo o sobre `h_offset`/`v_offset` de `Camera3D`.
