# Plan Técnico: Corrección de Entrada, Salto y Ataque en Nivel Tutorial

- **Spec**: `specs/72-tutorial-input-and-combat-fix/spec.md`

## 1. Arquitectura y Diagnóstico

### 1.1 Doble Polling en Bucle de Físicas
En `tutorial_level.gd`:
```gdscript
# Código defectuoso en _physics_process:
if player != null:
    if player.get_input_adapter() != null:
        player.get_input_adapter().poll_frame() # <--- PRIMER POLL
```
Dado que `player.auto_physics_step == true`, el motor Godot invoca:
```gdscript
# GodotPlayerController._physics_process -> step_physics:
if not already_polled:
    _input_adapter.poll_frame() # <--- SEGUNDO POLL EN EL MISMO TICK
```
El segundo poll limpia `_curr_a_just_pressed` y `_curr_b_just_pressed`.

### 1.2 Solución
1. Eliminar `player.get_input_adapter().poll_frame()` de `tutorial_level.gd._physics_process()`.
2. Cachear `_player: GodotPlayerController` como miembro de clase en `TutorialLevel`.
3. Conectar explícitamente `player_node` en `tutorial_level.tscn` apuntando al nodo serializado `PlayerCharacter`.
4. Añadir suite de pruebas `test_tutorial_input_and_combat.gd` que simule inputs físicos en `TutorialLevel` y verifique salto y ataque en runtime.

---

## 2. Archivos Afectados
- `game/levels/tutorial/tutorial_level.gd`: Eliminación del doble polling, caching de `_player`, gestión de pausa con START.
- `game/levels/tutorial/tutorial_level.tscn`: Conexión de `@export var player_node`.
- `game/tests/unit/test_tutorial_input_and_combat.gd`: Nueva suite de pruebas unitarias automatizadas.
- `docs/contexto_proyecto.md`: Actualización de la matriz canónica y registro de la especificación.

---

## 3. Estrategia de Pruebas
- Simular pulsación de tecla `KEY_SPACE` a través de `_player.get_input_adapter().set_simulated_key(KEY_SPACE, true)`.
- Ejecutar un tick de física (`_physics_process`) y verificar que `_player.get_locomotion_core().is_airborne()` o `_player.velocity.y > 0`.
- Simular pulsación de tecla `KEY_J` y verificar que `_player.get_combat_core().get_state()` pasa a `STATE_ATTACK_1`.
- Probar que el flujo funciona con los 4 modelos de sesión (`durazno`, `cubito`, `annia`, `orc`).
- Ejecutar `.\test.cmd` para verificar 0 regresiones.
