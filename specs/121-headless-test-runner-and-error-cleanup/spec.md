# Especificación: Estabilización de Runner Headless y Limpieza de Errores de Runtime

- **ID**: `121-headless-test-runner-and-error-cleanup`
- **Estado**: Borrador
- **Fecha**: 2026-11-26

## 1. Objetivo y Resumen
Garantizar que la suite de pruebas headless (`.\test.cmd` + `game/tests/run_tests.gd`) sea 100% confiable y transparente:
1. Ningún archivo de prueba con `Parse Error` o `0` métodos ejecutados puede reportarse como exitoso.
2. Ningún `SCRIPT ERROR` o `ERROR:` de runtime en consola debe quedar oculto o sin corregir en los tests y adaptadores actuales.
3. `test.cmd` debe soportar ejecuciones paralelas sin colisión de archivos temporales y debe mostrar (sin ocultar) cualquier advertencia de fuga `ObjectDB` / `RID` en consola.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Detección estricta de Parse Errors y suites vacías)**: `game/tests/run_tests.gd` debe verificar que cada script cargado haya compilado correctamente (`can_instantiate()` / métodos `test_*` > 0) y fallar explícitamente (`failed_tests > 0`, código de salida != 0) si un archivo `.gd` falla al compilar o no ejecuta ningún método de prueba.
- **RN-02 (Visibilidad de fugas y fallo ante errores de compilación/script en `test.cmd`)**: `test.cmd` debe dejar visibles los mensajes `ObjectDB instances were leaked` y `RID allocations` (eliminando el filtrado que los ocultaba) y fallar el código de salida si aparecen `Parse Error`, `SCRIPT ERROR` o tests fallidos.
- **RN-03 (Aislamiento paralelo en `test.cmd`)**: `test.cmd` debe usar una ruta de archivo de log temporal única por ejecución (p. ej. con `%RANDOM%`) y limpiarla al finalizar.
- **RN-04 (Corrección de `Parse Error` y `SCRIPT ERROR` existentes)**:
  - Corregir `game/tests/unit/test_modular_weapon_attachment.gd` (llamadas a `apply_animation_state()` con firma actual de 2 argumentos) para que toda su suite se compile y ejecute.
  - Corregir el sombreado de variable `player_ctrl` en `game/src/scenes/main.gd` (`Parse Error`).
  - Corregir los `SCRIPT ERROR` en `test_jump_attack_arc_and_flat_impacts.gd`, `test_jump_attack_landing_feedback.gd`, `test_jump_attack_slash_arc.gd` y `test_magic_grass_interaction.gd`.
- **RN-05 (Guardas `is_inside_tree()` y material nulo en adaptadores/niveles)**:
  - Proteger accesos a `global_position`, `restart()`, partículas y shader parameters en `godot_character_visual_adapter.gd`, `godot_combat_arena_adapter.gd`, `godot_party_orchestrator.gd`, `godot_player_controller.gd`, `godot_follow_camera_adapter.gd` y `hub_town_prototype.gd` para que no emitan `ERROR:` en modo headless cuando los nodos no están dentro del `SceneTree` o el material es nulo.
- **RN-06 (Limpieza de archivos huérfanos en tests)**: Eliminar `game/tests/unit/test_demo_forest_scene.gd.uid` al no existir su script `.gd` correspondiente.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Detección de error de compilación o suite vacía en `run_tests.gd`
- **Dado** un archivo `test_*.gd` registrado en `run_tests.gd` que contiene un `Parse Error` o `0` métodos `test_*`
- **Cuando** se ejecuta `.\test.cmd`
- **Entonces** `run_tests.gd` reporta `[FAIL]` para ese archivo, incrementa `failed_tests` y finaliza con código de salida distinto de `0`.

### Escenario 2: Ejecución limpia y completa de la suite actual
- **Dado** el código corregido de tests, `main.gd` y adaptadores
- **Cuando** se ejecuta `.\test.cmd`
- **Entonces** todos los suites (incluyendo `test_modular_weapon_attachment.gd` y `test_chronicle_prop.gd`) compilan y ejecutan sus casos con `0` `Parse Error`, `0` `SCRIPT ERROR`, `0` `ERROR:` de `is_inside_tree()`/`material is null` y salida `0`.

### Escenario 3: Ejecución paralela segura y transparencia de fugas en `test.cmd`
- **Dado** dos invocaciones simultáneas de `.\test.cmd`
- **Cuando** ambas escriben su log temporal
- **Entonces** ninguna falla por acceso concurrente al archivo de log y ambas muestran sin censura cualquier línea de `ObjectDB` / `RID` en consola.

## 4. Casos Borde y Manejo de Errores
- Si un adaptador visual o de cámara recibe un `target_node` o `particles` que aún no está en el `SceneTree` (`not is_inside_tree()`), debe hacer retorno temprano seguro o usar posición local sin emitir `ERROR:` en consola.
- Si un `MeshInstance3D` no tiene `ShaderMaterial` en `surface_override_material` ni `material_override`, `_attach_equipment_sockets` debe omitir la lectura de parámetros de shader sin error.

## 5. Fuera de Alcance (Out of Scope)
- Refactorización de God-Objects (`godot_character_visual_adapter.gd`, `forest_level.gd`, etc.) o extracción del orquestador universal de niveles (se abordarán en la siguiente Spec SDD).
- Integración de niveles de Specs 113–120 en `poc_sandbox` o `hub_level`.
