# Especificación: Sistema Universal de Presets de Cámara y Unificación de Escenas

- **ID**: `64-camera-presets-and-unification`
- **Estado**: Completado
- **Fecha**: 2026-11-15

## 1. Objetivo y Resumen

Actualmente, las distintas escenas del proyecto (`main.tscn`, `forest_level.tscn`, `inicio_level.tscn`) gestionan la cámara de forma fragmentada:
- `main.gd` utiliza `FollowCameraCore` con encuadre teleobjetivo isométrico NDS (Yaw `-35°`, Pitch `45°`, Distancia `9.8m`, FOV `32°`, elevación dinámica e inercia orgánica).
- `forest_level.gd` utiliza un offset fijo hardcodeado `Vector3(-17.84, 14.00, 0.19)` con `lerp` simple a `5.0`.
- `inicio_level.gd` instancia `FollowCameraCore` localmente pero duplica el ciclo de seguimiento en `_physics_process`.

El objetivo de esta especificación es crear un **sistema universal, desacoplado y agnóstico a la escena de presets y seguimiento de cámara**, respaldado por `FollowCameraCore`, un recurso tipado `FollowCameraConfig` con catálogo canónico de tipos de cámara agnósticos a los mapas, y un adaptador reutilizable `GodotFollowCameraAdapter` (`Node3D` / componente de nodo) que estandarice el encuadre **DEFAULT como estándar por defecto** en todas las escenas, exponiendo opciones en el Inspector de Godot (`@export`), en la pestaña `[Opciones]` del Menú START modal y en los HUDs de depuración.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01: Arquitectura Limpia y Configuración Serializable (`FollowCameraConfig`)**:
  - `FollowCameraConfig` encapsula los parámetros de cámara: `preset_id`, `fov`, `yaw_deg`, `pitch_deg`, `distance`, `look_offset`, `smooth_speed_xz`, `smooth_speed_y`, `height_lift_ratio`.
  - Debe poder instanciarse como `Resource` o clase pura en `src/core/camera/` y admitir serialización/guardado o presets fijos.

- **RN-02: Catálogo Canónico de Tipos de Cámara (Agnóstico a Escenas)**:
  - Los identificadores de presets describen la naturaleza y perspectiva de la cámara, sin vincularse a nombres de escenas o mapas:
    - `Preset.DEFAULT` (Estándar por defecto / Isométrica teleobjetivo NDS): FOV 32°, Yaw -35°, Pitch 45°, Distancia 9.8m, Look Offset (0, 0.70, 0), amortiguación XZ 6.2 / Y 4.8, lift ratio 0.55.
    - `Preset.PANORAMIC` (Panorámica / Vista Amplia): FOV 38°, Yaw -40°, Pitch 40°, Distancia 14.5m, Look Offset (0, 0.85, 0), amortiguación XZ 5.5 / Y 4.2, lift ratio 0.50.
    - `Preset.ACTION` (Cercana / Enfoque de Acción Chibi): FOV 28°, Yaw -30°, Pitch 35°, Distancia 6.5m, Look Offset (0, 0.60, 0), amortiguación XZ 7.5 / Y 5.5, lift ratio 0.60.
    - `Preset.CUSTOM` (Ajuste Libre en Inspector): Permite sobrescribir individualmente cada propiedad sin alterar los valores canónicos de los presets predefinidos.

- **RN-03: Adaptador Universal de Cámara (`GodotFollowCameraAdapter`)**:
  - Nodo adaptador en `src/adapters/camera/` que encapsula el nodo `Camera3D`, enlaza con `FollowCameraCore`, e implementa los métodos `step(delta: float, target_pos: Vector3)` y `snap_to_target(target_pos: Vector3)`.
  - Opera en modo `@tool` y en tiempo de ejecución, sincronizando la orientación y frustum tanto en el editor como en el juego.
  - Permite configurar el objetivo a seguir (`target_node` o `target_position: Vector3`).

- **RN-04: Unificación 1:1 en Escenas Jugables**:
  - `main.gd` (Mazmorra Tutorial / Arena): Utiliza el preset `DEFAULT` a través del sistema unificado.
  - `forest_level.gd` (Bosque): Erradica el offset fijo y adopta `DEFAULT` por defecto con soporte para alternar a `PANORAMIC` o `CUSTOM` desde el Inspector.
  - `inicio_level.gd` (Prototipado Inicio): Adopta el adaptador unificado con `DEFAULT` por defecto.

- **RN-05: Integración en Menú START Modal y HUDs**:
  - La pestaña `[Opciones]` de `StartMenuCore` incluye un selector interactivo para alternar el tipo de cámara (`DEFAULT`, `PANORAMIC`, `ACTION`).
  - Al cambiar de preset en el menú o en caliente, la cámara transiciona suavemente a la nueva pose usando la inercia orgánica existente de `FollowCameraCore`.

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Inicialización con Preset DEFAULT
- **Dado** una escena de juego cualquiera (`main.tscn`, `forest_level.tscn`, o `inicio_level.tscn`) recién cargada.
- **Cuando** se inicializa la cámara.
- **Entonces** la cámara adopta el preset `DEFAULT` con FOV de 32°, Yaw de -35°, Pitch de 45° y distancia de 9.8m, apuntando con look_offset en Y de 0.70m y elevación reactiva.

### Escenario 2: Cambio de Preset en Tiempo de Ejecución a PANORAMIC
- **Dado** el personaje moviéndose en cualquier nivel con preset `DEFAULT`.
- **Cuando** el usuario abre el Menú START y cambia el tipo de cámara a `PANORAMIC`.
- **Entonces** el `FollowCameraConfig` activo actualiza sus parámetros objetivo a FOV 38° y distancia 14.5m, y `FollowCameraCore` guía suavemente la posición de la cámara hacia la nueva distancia sin saltos bruscos ni teletransportes.

### Escenario 3: Configuración Manual en Inspector con Modo CUSTOM
- **Dado** un Level Designer editando una escena en el Inspector de Godot.
- **Cuando** selecciona `preset = CUSTOM` y ajusta `distance = 12.0` y `fov = 35.0`.
- **Entonces** el adaptador respeta los valores personalizados y actualiza la previsualización en el viewport 3D del editor.

### Escenario 4: Paridad de Seguimiento con Retardo Inercial y Elevación Dinámica
- **Dado** el jugador saltando sobre un bloque elevado de 1.5m de altura en cualquier nivel unificado.
- **Cuando** transcurre el tick de física a 60 Hz.
- **Entonces** la cámara eleva su componente vertical proporcionalmente a `height_lift_ratio = 0.55` manteniendo amortiguación elástica XZ (6.2) y vertical (4.8).

---

## 4. Casos Borde y Manejo de Errores

1. **Target Nulo o Destruido**: Si el nodo del jugador no está presente o se libera, el adaptador debe mantener la última posición válida de la cámara sin arrojar errores ni bloquear el proceso de renderizado.
2. **Delta Cero o Negativo**: Si se invoca `step` con `delta <= 0.0` (ej. durante pausas o congelamientos de frame), la cámara conserva su posición exacta actual sin interpolaciones corruptas.
3. **Valores Extremos de Pitch/Distancia**: El sistema clampéa el Pitch entre 20° y 75° y la distancia mínima a no menos de 2.0m para evitar inversiones de matriz o clipping con el suelo.

---

## 5. Fuera de Alcance (Out of Scope)

- Rotación libre 360° en tercera persona con el stick derecho (las escenas siguen la convención NDS de ángulo fijo / snap isométrico en pasos de 5° o 45°).
- Cámara en primera persona o modo foto libre.
- Modificación de la cámara orbital de inspección del Showroom (`OrbitInspectionCameraCore`), la cual se mantiene especializada para rotación libre 360° de modelos.
