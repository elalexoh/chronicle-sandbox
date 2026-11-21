# Especificación: Controlador de Personaje y Magia Agnósticos a la Escena

- **ID**: `21-scene-agnostic-character-controller`
- **Estado**: Completado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
El objetivo de esta especificación es resolver definitivamente las disparidades de control, salto y magia entre escenas, implementando la **Regla Innegociable de Arquitectura Agnóstica a la Escena** (`AGENTS.md` y `docs/contexto_proyecto.md`):
1. **Controlador Universal del Personaje (`GodotPlayerController` / Orquestación Limpia)**:
   - Centralizar el bucle de entrada en un único punto seguro (`step_physics`), eliminando la doble invocación de `poll_frame()` en el mismo tick de física que anulaba el salto y los inputs `just_pressed` en el Nivel Bosque.
   - Restringir el salto en teclado exclusivamente a la tecla `Espacio` (`KEY_SPACE`).
   - Mapeo ergonómico universal en Gamepad (estándar Xbox / PC):
     - **Gameplay**: `(A)` / `Espacio`: Salto | `(B)` / `J` / Clic Izq: Ataque Melee y combos | `(X)` / `Shift` / `U`: Canalizar Magia / Target Ring | `(Y)` / `I`: Lift & Carry / Lanzar.
     - **Menús / UI**: `(A)` / `Enter`: Confirmar / Activar | `(B)` / `ESC`: Cancelar / Cerrar Menú.
2. **Adaptador Visual Universal de Magia (`GodotMagicVisualAdapter`)**:
   - Encapsular la representación visual completa de la magia (haz de luz vertical translúcido, anillo exterior giratorio a 2.8 rad/s, etiqueta 3D con nombre de hechizo y multiplicador de stack, anillos fijados con `[L]` / `LB` y columna de explosión elemental `SpellBurstEffect` con texto flotante de impacto).
   - El adaptador es 100% desacoplado y reutilizable: puede ser instanciado por el jugador principal Clavat, por futuros aliados IA de la Party (Yuke, Selkie, Lilty) o enemigos magos, en cualquier escena (Bosque, Tutorial, Aldea, Mazmorra).
3. **Paridad de Movimiento de Cámara y Target Ring**:
   - Garantizar que el desplazamiento del *Target Ring* siempre respete los ejes de la cámara activa en cualquier mapa (`camera_relative_axes = true` y orientación yaw de la cámara), moviéndose de forma idéntica e intuitiva en todas las escenas.
4. **Erradicación de Código Duplicado en Escenas**:
   - Limpiar `forest_level.gd` y `main.gd` para que deleguen el ciclo completo del jugador y de la magia en el controlador y adaptador universal, prohibiendo duplicar llamadas de física o de renderizado ad-hoc en los scripts de nivel.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01 (Salto Determinista en Espacio y Botón Sur)**:
  - En teclado, el salto se dispara únicamente con `KEY_SPACE`. Se retira `KEY_X` para evitar colisiones con atajos o combinaciones.
  - En Gamepad, el salto se dispara con `JOY_BUTTON_A` (botón Sur de Xbox / Cruz en PlayStation).
  - El buffer de entrada (`_curr_b_just_pressed`) se evalúa estrictamente una sola vez por frame de física a 60 Hz dentro de `step_physics`. Ningún script de nivel puede llamar a `poll_frame()` directamente.
  - El salto produce una aceleración vertical instantánea determinista (`jump_velocity_mps = 5.2 m/s`) respetando la física de `PlayerLocomotionCore`.

- **RN-02 (Paridad de Gamepad Xbox en Menús: Confirmar A / Cancelar B)**:
  - En interfaces modales (`StartMenuCore`, `boot_selector.gd`), el botón `(A)` de Xbox (`JOY_BUTTON_A`) y `Enter` ejecutan `activate_current_selection()`.
  - El botón `(B)` de Xbox (`JOY_BUTTON_B`) y `ESC` ejecutan la acción de cancelar o cerrar el menú.
  - Presionar `(B)` en el menú nunca activará la opción bajo el cursor ni cambiará la escala de resolución.

- **RN-03 (Adaptador Universal de Magia `GodotMagicVisualAdapter`)**:
  - Clase adaptadora que implementa `MagicFeedbackPort` y administra la vista 3D del sistema de magia para cualquier lanzador.
  - Genera automáticamente:
    - **Active Ring**: Cilindro/haz de luz con alpha suave (`0.25`), toroide/anillo giratorio continuo (`2.8 rad/s`), material con color según el elemento activo (Fuego rojo/naranja, Hielo cian, Trueno amarillo, Cura verde), y etiqueta 3D con nombre de hechizo y stack.
    - **Locked Rings**: Anillos secundarios fijos en el suelo cuando se pulsa `[L]` / `LB` / `Q` para *Spell Stacking*.
    - **Spell Burst**: Al soltar el botón de casteo, genera una columna de energía elemental cilíndrica tridimensional durante 0.35s con desvanecimiento alfa y texto flotante.
  - El adaptador es agnóstico a la escena: se vincula a cualquier nodo raíz 3D (`Node3D` o contenedor del mundo).

- **RN-04 (Alineación de Cámara para Target Ring en Todas las Escenas)**:
  - En cualquier nivel donde se canalice magia, `step_magic` recibe la rotación de cámara activa en el viewport (`camera_relative = true`, `camera_yaw_offset_rad`).
  - Mover la palanca o cruceta hacia adelante siempre desplaza el anillo en la dirección en la que la cámara está apuntando.

---

## 3. Criterios de Aceptación (Definición de Done)
1. En el Nivel Bosque, el jugador salta de forma reactiva e inmediata al presionar `Espacio` en teclado o `(A)` en gamepad.
2. Al presionar `(B)` en gamepad o `ESC` dentro del Menú START del Bosque, el menú se cierra limpiamente sin alterar la escala de resolución ni ninguna opción.
3. Al canalizar magia en el Bosque:
   - El Clavat adopta la postura de canalización.
   - El *Target Ring* se proyecta en el césped con haz de luz vertical, giro dinámico continuo y etiqueta 3D informativa.
   - El anillo se desplaza exactamente hacia la dirección de la cámara al mover el stick o WASD.
   - Al soltar `(X)` / `Shift`, se genera la columna de explosión elemental (`SpellBurstEffect`) y el texto flotante de lanzamiento.
4. El adaptador visual de magia (`GodotMagicVisualAdapter`) es desacoplado, modular y reutilizable para el jugador o cualquier otro personaje.
5. La suite completa de pruebas unitarias pasa al 100% en verde mediante `.\test.cmd` sin regresiones en la Mazmorra Tutorial ni en el Bosque.
