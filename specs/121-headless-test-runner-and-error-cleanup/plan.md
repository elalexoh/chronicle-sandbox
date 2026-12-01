# Plan Técnico: Estabilización de Runner Headless y Limpieza de Errores de Runtime

- **Spec Asociada**: `specs/121-headless-test-runner-and-error-cleanup/spec.md`
- **Fecha**: 2026-11-26

## 1. Arquitectura y Diseño de Solución

### 1.1 Endurecimiento de `run_tests.gd` y `test.cmd`
- **`game/tests/run_tests.gd`**:
  - Tras `load(file_path)`, verificar `if script == null or not script.can_instantiate():` para atrapar `Parse Error` en tiempo de carga, imprimir `[ERROR] Script no compilable o inválido: %s`, incrementar `failed_tests` y continuar.
  - Contar `suite_tests_run` dentro del bucle de métodos `test_*`. Si `suite_tests_run == 0`, imprimir `[ERROR] Suite sin métodos test_* ejecutados: %s` e incrementar `failed_tests`.
- **`test.cmd`**:
  - Generar un nombre de log único por ejecución: `set "TEST_LOG=%TEMP%\clone_ffcc_test_%RANDOM%_%RANDOM%.log"`.
  - Imprimir el log completo con `type "%TEST_LOG%"` (sin `findstr /v` que oculte `ObjectDB instances were leaked` o `RID allocations`).
  - Tras imprimir el log, verificar con `findstr /c:"Parse Error" /c:"SCRIPT ERROR"` sobre `"%TEST_LOG%"` (si `TEST_EXIT == 0` pero hay `Parse Error` o `SCRIPT ERROR`, forzar `set "TEST_EXIT=1"` y reportar `[FAIL] Se detectaron Parse Error o SCRIPT ERROR en la salida headless.`).
  - Eliminar `"%TEST_LOG%"` al final y retornar `%TEST_EXIT%`.

### 1.2 Corrección de `Parse Error` y `SCRIPT ERROR` en Tests y `main.gd`
- **`game/src/scenes/main.gd:153`**: Renombrar o reasignar la variable local sombreada `player_ctrl` (ya declarada en `L105`) para eliminar el `Parse Error`.
- **`game/tests/unit/test_modular_weapon_attachment.gd:86,99`**: Actualizar las llamadas a `apply_animation_state()` a la firma vigente de 2 argumentos.
- **`test_jump_attack_arc_and_flat_impacts.gd`**, **`test_jump_attack_landing_feedback.gd`**, **`test_jump_attack_slash_arc.gd`**, **`test_magic_grass_interaction.gd`**: Inspeccionar y corregir las propiedades/métodos faltantes o bases `Nil` en los mocks/fakes o llamadas de test que generan `SCRIPT ERROR`.

### 1.3 Guardas `is_inside_tree()` y Material Nulo en Adaptadores y Niveles
- **`game/src/adapters/godot_character_visual_adapter.gd`**:
  - `_attach_equipment_sockets` (`L1992`): Verificar `material != null` (y tipo `ShaderMaterial`) antes de leer parámetros de shader.
  - `emit_slash_sparks` (`L2539`) y `trigger_grass_wind_gust` (`L2790-2792`): Añadir guarda `is_inside_tree()` antes de llamar `restart()` o leer `global_position`.
- **`game/src/adapters/godot_combat_arena_adapter.gd` (`L591`)**: Añadir guarda `is_inside_tree()` en `spawn_metal_sparks`.
- **`game/src/adapters/party/godot_party_orchestrator.gd` (`L143-148`)**: Proteger lectura/escritura de `global_position` de `ally_node` y `leader_node` con `is_inside_tree()`.
- **`game/src/adapters/godot_player_controller.gd` (`L1170`)**: Usar `global_position if is_inside_tree() else position` al llamar `should_brake_step_for_targets()`.
- **`game/src/adapters/camera/godot_follow_camera_adapter.gd` (`L87,98`)**: Verificar `target_node.is_inside_tree()` además de `self.is_inside_tree()`.
- **`game/levels/hub_town_prototype/hub_town_prototype.gd` (`L145-149`)**: Proteger acceso a `_player_spawn.global_position` con `is_inside_tree()`.

### 1.4 Limpieza de Archivo Huérfano
- Eliminar `game/tests/unit/test_demo_forest_scene.gd.uid`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/tests/run_tests.gd` | Modificar | Detectar scripts no compilables (`can_instantiate()`) y suites con 0 tests |
| `test.cmd` | Modificar | Log único `%RANDOM%`, mostrar leaks sin filtrar y fallar ante `Parse Error`/`SCRIPT ERROR` |
| `game/src/scenes/main.gd` | Modificar | Corregir variable sombreada `player_ctrl` |
| `game/tests/unit/test_modular_weapon_attachment.gd` | Modificar | Corregir firma de `apply_animation_state()` |
| `game/tests/unit/test_jump_attack_arc_and_flat_impacts.gd` | Modificar | Corregir `SCRIPT ERROR` (`button_a_just_pressed`) |
| `game/tests/unit/test_jump_attack_landing_feedback.gd` | Modificar | Corregir `SCRIPT ERROR` (`step_frame`, `button_a_just_pressed`) |
| `game/tests/unit/test_jump_attack_slash_arc.gd` | Modificar | Corregir `SCRIPT ERROR` (base `Nil`) |
| `game/tests/unit/test_magic_grass_interaction.gd` | Modificar | Corregir `SCRIPT ERROR` (`button_x_pressed`) |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Guardas `is_inside_tree()` y `material != null` |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Guarda `is_inside_tree()` en `spawn_metal_sparks` |
| `game/src/adapters/party/godot_party_orchestrator.gd` | Modificar | Guardas `is_inside_tree()` en `step_party()` |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Guarda `is_inside_tree()` en `should_brake_step_for_targets` |
| `game/src/adapters/camera/godot_follow_camera_adapter.gd` | Modificar | Guarda `target_node.is_inside_tree()` |
| `game/levels/hub_town_prototype/hub_town_prototype.gd` | Modificar | Guarda `is_inside_tree()` en `_player_spawn` |
| `game/tests/unit/test_demo_forest_scene.gd.uid` | Eliminar | Limpiar `.uid` huérfano sin `.gd` |

## 3. Contratos, Modelos e Interfaces
- No se modifican interfaces públicas ni contratos `Port` de `game/src/core/`.
- Se añade validación unitaria en `game/tests/unit/test_run_tests_validation.gd` (o verificación directa) usando un script dummy/fake en memoria o comprobación del contrato de `run_tests.gd` sin romper la suite.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**: Se reutilizan `FakePlayerInput`, `FakeCharacterVisual` y `FakeCombatFeedback` existentes, asegurando que los tests de salto/magia usen correctamente sus métodos y propiedades sin `SCRIPT ERROR`.
- **Casos de prueba unitarios**:
  - Ejecutar `.\test.cmd` completo y verificar que `test_modular_weapon_attachment.gd` ejecuta sus casos en `[PASS]` (antes 0 casos).
  - Verificar que la salida completa de `.\test.cmd` contiene `0` líneas con `Parse Error`, `0` líneas con `SCRIPT ERROR` y `0` líneas `ERROR: Condition "!is_inside_tree()" is true` / `ERROR: Parameter "material" is null`.
- **Verificación de integración**: Ejecutar dos veces `.\test.cmd` de forma concurrente para confirmar ausencia de colisión de logs.

## 5. Riesgos y Consideraciones Técnicas
- **Posibles leaks ocultos**: Al dejar de ocultar `ObjectDB instances were leaked` y `RID allocations` en `test.cmd`, pueden hacerse visibles advertencias previas de Godot al salir; según lo acordado en `spec.md`, se mostrarán en consola sin fallar el exit code mientras no haya `Parse Error`, `SCRIPT ERROR` o `[FAIL]`.
- **Corrección de `test_modular_weapon_attachment.gd`**: Al volver a compilar y ejecutarse por primera vez tras quedar oculto, sus aserciones pueden revelar desajustes reales en el acoplamiento de armas; deberán validarse o ajustarse a la API vigente sin relajar las aserciones.
