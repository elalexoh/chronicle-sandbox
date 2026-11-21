# Especificación: Atajos de Control D-Pad para Presets de Cámara y Desacoplamiento de Movimiento

- **ID**: `65-dpad-camera-preset-shortcuts`
- **Estado**: Completado
- **Fecha**: 2026-11-15

## 1. Objetivo y Resumen

Actualmente, la cruceta direccional del gamepad (D-Pad) comparte la entrada analógica del stick izquierdo para el desplazamiento del personaje. El objetivo de esta especificación es:
1. **Desacoplar la cruceta direccional (D-Pad) del movimiento del personaje** durante la jugabilidad normal, asignando el movimiento 100% al Stick analógico izquierdo en gamepad (y `WASD` en teclado).
2. **Asignar la cruceta (D-Pad) como selector de atajos rápidos de cámara en tiempo real**:
   - `D-Pad Derecha`: Avanza al siguiente preset de cámara (`DEFAULT` → `PANORAMIC` → `ACTION` → `DEFAULT`).
   - `D-Pad Izquierda`: Retrocede al preset de cámara anterior (`ACTION` → `PANORAMIC` → `DEFAULT` → `ACTION`).
3. **Preservar la navegación en menús**: Cuando el Menú START modal está abierto, el D-Pad mantiene su funcionamiento para navegar entre pestañas, filas y valores.
4. **Paridad en Teclado**: Proveer atajos equivalentes en teclado (teclas `C` / `Z`) para ciclar la cámara en tiempo real sin mando.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01: Exclusividad del Stick Analógico para Movimiento en Gamepad**:
  - En `GodotPlayerInputAdapter`, cuando no hay un menú abierto, `JOY_BUTTON_DPAD_*` no suma vector a `get_movement_vector()`.
  - El movimiento en gamepad se lee exclusivamente de `JOY_AXIS_LEFT_X` y `JOY_AXIS_LEFT_Y`.
  - En teclado, el movimiento sigue respondiendo a `KEY_W`, `KEY_A`, `KEY_S`, `KEY_D`.

- **RN-02: Atajos de Cámara en Tiempo Real (D-Pad / Teclas)**:
  - Al pulsar `JOY_BUTTON_DPAD_RIGHT` o `KEY_C` durante el juego:
    - La cámara activa transiciona al siguiente preset en orden cíclico.
  - Al pulsar `JOY_BUTTON_DPAD_LEFT` o `KEY_Z` durante el juego:
    - La cámara activa transiciona al preset anterior en orden cíclico.
  - Se utiliza la transición inercial continua existente en `FollowCameraCore`, garantizando movimientos elásticos y orgánicos sin saltos de frustum.

- **RN-03: Sincronización Bidireccional de Estado**:
  - El cambio de preset mediante D-Pad actualiza inmediatamente el estado en `StartMenuCore`, `GodotFollowCameraAdapter` y el inspector del nivel.
  - Al abrir el Menú START posteriormente, la opción "Tipo de Cámara" refleja fielmente el preset seleccionado mediante el D-Pad.

- **RN-04: Feedback y Ayudas en el HUD**:
  - El pie de controles adaptativo en el HUD actualiza su leyenda según el dispositivo:
    - Gamepad: `[D-Pad ◄/►] Cámara`
    - Teclado: `[Z/C] Cámara`

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Movimiento Exclusivo con Stick Analógico
- **Dado** el jugador controlando al personaje con Gamepad en cualquier escena jugable.
- **Cuando** mueve el Stick analógico izquierdo.
- **Entonces** el personaje se desplaza en la dirección indicada.
- **Y cuando** presiona `D-Pad Arriba` o `D-Pad Abajo`, el personaje no se mueve ni altera su vector de velocidad.

### Escenario 2: Cambio Rápido de Cámara con D-Pad Derecha
- **Dado** el jugador en gameplay con cámara en preset `DEFAULT`.
- **Cuando** presiona `D-Pad Derecha` una vez.
- **Entonces** la cámara transiciona suavemente hacia el preset `PANORAMIC` (FOV 38°, distancia 14.5m).
- **Y cuando** presiona `D-Pad Derecha` nuevamente, la cámara transiciona hacia `ACTION` (FOV 28°, distancia 6.5m).

### Escenario 3: Cambio Rápido de Cámara con D-Pad Izquierda
- **Dado** el jugador en gameplay con cámara en preset `DEFAULT`.
- **Cuando** presiona `D-Pad Izquierda`.
- **Entonces** la cámara transiciona hacia el preset `ACTION`.

### Escenario 4: Preservación de Navegación dentro del Menú START
- **Dado** el jugador pausando el juego abriendo el Menú START.
- **Cuando** presiona `D-Pad Arriba` o `D-Pad Abajo`.
- **Entonces** el cursor de opciones se desplaza verticalmente por la lista de configuración, sin cambiar el preset de cámara a menos que esté posicionado sobre esa fila.

---

## 4. Casos Borde y Manejo de Errores

1. **Pulsaciones Repetidas / Spamming**: Si el usuario pulsa repetidamente la cruceta en rápida sucesión, la transición no se reinicia ni congela; el objetivo de configuración se actualiza al nuevo preset y la interpolación matemática elástica fluye armónicamente hacia la nueva meta.
2. **Escenas sin Adaptador de Cámara**: Si se pulsa el atajo en una escena que no utiliza `GodotFollowCameraAdapter`, la entrada se ignora limpiamente sin advertencias en consola.

---

## 5. Fuera de Alcance (Out of Scope)

- Rotación analógica libre 360° con stick derecho.
- Remapeo dinámico de botones de usuario (re-binding) en pantalla de opciones (se mantendrá el perfil fijo canónico optimizado).
