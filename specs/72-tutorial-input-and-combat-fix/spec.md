# Especificación: Corrección de Entrada, Salto y Ataque en Nivel Tutorial

- **ID**: `72-tutorial-input-and-combat-fix`
- **Estado**: Completado
- **Fecha**: 2026-11-15

## 1. Objetivo y Resumen
Resolver de raíz la imposibilidad de saltar y atacar con cualquier personaje en el mapa **Tutorial** (`tutorial_level.tscn` / `tutorial_level.gd`), garantizando paridad total 1:1 con el mapa Bosque (`forest_level.gd`) bajo la **Regla Innegociable de Arquitectura Agnóstica a la Escena**.

### Causa Raíz Diagnosticada
En `tutorial_level.gd`, `_physics_process()` ejecutaba `player.get_input_adapter().poll_frame()`. Dado que `player.auto_physics_step` está activo (`true`), el motor de Godot ejecuta secuencialmente `GodotPlayerController._physics_process(delta)` en el mismo tick de física, el cual invoca `step_physics(delta)` y llama a `_input_adapter.poll_frame()` por segunda vez. 
Esta doble invocación consecutiva limpiaba los flags de flanco (`_curr_a_just_pressed` y `_curr_b_just_pressed`), haciendo imposible que `MeleeCombatCore` y `PlayerLocomotionCore` detectaran las pulsaciones de ataque y salto.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01 (Erradicación del Doble Polling)**:
  - En `tutorial_level.gd`, se prohíbe invocar `player.get_input_adapter().poll_frame()` dentro de `_physics_process()`.
  - El ciclo de físicas de `GodotPlayerController` es 100% autosuficiente y ejecuta su propio `step_physics(delta)` una sola vez por frame de física a 60 Hz cuando `auto_physics_step == true`.

- **RN-02 (Referencia Canónica y Caching de `_player`)**:
  - `TutorialLevel` debe mantener una referencia interna `var _player: GodotPlayerController` inicializada en `_ready()` (priorizando `@export var player_node`, luego `_builder_adapter.get_player_controller()`, y finalmente `find_child("PlayerCharacter")`).
  - Todas las operaciones de interacción, magia, combate y cámara en `tutorial_level.gd` deben operar sobre `_player` de forma consistente sin búsquedas frágiles cada frame.

- **RN-03 (Mapeo Universal Estándar y Paridad 1:1 con Bosque)**:
  - Salto: Tecla `Espacio` en teclado / Botón Sur `(A)` de Xbox (`JOY_BUTTON_A`).
  - Ataque Melee (Combo 1-2-3): Teclas `J`, `Z`, `Enter`, `Clic Izquierdo` / Botón Este `(B)` de Xbox (`JOY_BUTTON_B`).
  - Magia (Target Ring): Teclas `Shift`, `U` / Botón Oeste `(X)` de Xbox (`JOY_BUTTON_X`).
  - Lift & Carry: Tecla `I` / Botón Norte `(Y)` de Xbox (`JOY_BUTTON_Y`).
  - Salto con Ataque (`Jump Attack`): En el aire, presionar ataque para ejecutar picada descendente con espada hacia abajo y estela visual.

- **RN-04 (Consistencia de Detección de Suelo `is_on_floor`)**:
  - Garantizar que el spawn del jugador y la geometría física de los 5 stages de mazmorra tutorial mantengan al personaje sobre suelo válido (`is_on_floor() == true`), habilitando tanto el salto reactivo como los combos terrestres.

---

## 3. Casos Borde y Consideraciones
1. **Menú START Abierto**: Si `_start_menu_core.is_open()` es verdadero, `player.enable_auto_physics_step(false)` debe pausar la física del jugador, reanudándose (`true`) al cerrar el menú.
2. **Cambio de Personaje en Sesión**: Si el usuario seleccionó otro personaje en el HUB (Durazno, Cubito, Annia, Orco), `_player.switch_model()` debe actualizar el rig visual sin reiniciar los controladores ni perder la capacidad de salto o combo.

---

## 4. Criterios de Aceptación (Definición de Done)
1. Al pulsar `Espacio` o `(A)` de Xbox en el mapa Tutorial con cualquiera de los 4 personajes (`durazno`, `cubito`, `annia`, `orc`), el personaje salta con impulso vertical determinista.
2. Al pulsar `J`, `Z`, `Enter` o `(B)` de Xbox en el mapa Tutorial con cualquiera de los 4 personajes, el personaje ejecuta el combo de 3 golpes con la animación y cinemática de espada.
3. Al saltar y presionar ataque en el aire, el personaje ejecuta el `Jump Attack` (picada con estela y choque contra el suelo).
4. La suite completa de pruebas unitarias (`.\test.cmd`) pasa al 100% en verde con 0 regresiones, incluyendo una prueba específica de simulación de inputs en `tutorial_level.tscn`.
