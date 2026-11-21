# Especificación: Modos de Cámara por Gatillos y Ocultación de HUD en Showroom

- **ID**: `94-showroom-camera-modes-and-hud-hide`
- **Estado**: Completado
- **Fecha**: 2026-11-18

## 1. Objetivo y Resumen
Añadir modos de cámara cíclicos al **Showroom de Animaciones** (`AnimationShowroomLevel`) controlados con los gatillos izquierdo y derecho del mando (`LT` / `RT`) y sus equivalentes en teclado (`[` / `]`), permitiendo alternar entre vista **Libre**, **Perfil Derecho**, **Frente**, **Perfil Izquierdo** y **Espalda**. En los modos no libres el personaje permanece centrado en el mapa con movimiento horizontal bloqueado (`lock_horizontal_movement = true`, permitiendo caminar *in-place*, saltar en el sitio y atacar) y el zoom de cámara sigue habilitado. Adicionalmente, ocultar los elementos visuales del HUD del Showroom (`ModelBadgePanel` y `AdaptiveFooterPanel`) conservando el menú de pausa (`ESC`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Cinco Modos de Cámara Cíclicos)**:
  1. `FREE` (Libre, por defecto): Órbita 360° y zoom libres como hasta ahora.
  2. `PROFILE_RIGHT` (Perfil Derecho): Cámara alineada al lateral derecho (`yaw = -PI/2`, `pitch = 0.08`).
  3. `FRONT` (Frente): Cámara alineada al frente (`yaw = 0.0`, `pitch = 0.08`).
  4. `PROFILE_LEFT` (Perfil Izquierdo): Cámara alineada al lateral izquierdo (`yaw = +PI/2`, `pitch = 0.08`).
  5. `BACK` (Espalda): Cámara alineada por detrás (`yaw = PI`, `pitch = 0.08`).
- **RN-02 (Cambio de Modo con Gatillos `LT` / `RT` y Teclado)**:
  - Gatillo derecho (`JOY_AXIS_TRIGGER_RIGHT`) o tecla `]` avanza al siguiente modo de forma circular.
  - Gatillo izquierdo (`JOY_AXIS_TRIGGER_LEFT`) o tecla `[` retrocede al modo anterior de forma circular.
  - La detección de gatillos usa histéresis/flanco (*just pressed* al superar `0.55` y rearmado bajo `0.25`) para no disparar múltiples cambios por mantener presionado.
- **RN-03 (Bloqueo del Personaje en el Centro en Modos Fijos)**:
  - Al cambiar a cualquier modo distinto de `FREE`, el personaje se centra horizontalmente en `(0, 0)` (preservando su coordenada `Y` actual) y activa `lock_horizontal_movement = true`.
  - Al volver a `FREE`, se restaura `lock_horizontal_movement = false`.
- **RN-04 (Zoom Activo y Órbita Bloqueada en Modos Fijos)**:
  - En modos distintos de `FREE`, la órbita manual por ratón o stick derecho se ignora para mantener el encuadre fijo, pero el **zoom** (rueda del ratón y zoom con mando) permanece 100% operativo.
- **RN-05 (Ocultación del HUD del Showroom)**:
  - Ocultar `ModelBadgePanel` y `AdaptiveFooterPanel` del `ShowroomHUD` por defecto (expuesto como `@export var show_hud: bool = false` en `AnimationShowroomLevel`), manteniendo operativo el menú de pausa/configuración con `ESC`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Ciclo completo con gatillos derecho e izquierdo
- **Dado** que el Showroom inicia en modo `FREE`
- **Cuando** se pulsa el gatillo derecho (`RT` / `]`) sucesivamente
- **Entonces** avanza por `PROFILE_RIGHT -> FRONT -> PROFILE_LEFT -> BACK -> FREE`, y con `LT` / `[` retrocede en orden inverso.

### Escenario 2: Bloqueo en el centro al salir de modo Libre
- **Dado** que el jugador se desplazó a `(3.0, 0.0, 2.0)` en modo `FREE`
- **Cuando** cambia a `PROFILE_RIGHT`, `FRONT`, `PROFILE_LEFT` o `BACK`
- **Entonces** el jugador se posiciona en `X = 0.0, Z = 0.0` con `lock_horizontal_movement = true`, y al regresar a `FREE` recupera `lock_horizontal_movement = false`.

### Escenario 3: Zoom habilitado y órbita bloqueada en modos fijos
- **Dado** que el Showroom está en modo `FRONT`
- **Cuando** se intenta orbitar con ratón/stick derecho y hacer zoom con la rueda
- **Entonces** `yaw` y `pitch` permanecen en el ángulo fijo de `FRONT` y `distance` cambia normalmente dentro de `[min_distance, max_distance]`.

### Escenario 4: HUD oculto por defecto
- **Dado** que se instancia `AnimationShowroomLevel`
- **Cuando** termina `_ready()`
- **Entonces** `ModelBadgePanel` y `AdaptiveFooterPanel` están ocultos (`visible == false`) mientras el `ShowroomHUD` sigue disponible para el menú `ESC`.

## 4. Casos Borde y Manejo de Errores
- Mantener el gatillo presionado (`axis > 0.55` durante varios frames) solo debe ejecutar un único cambio de modo hasta soltarlo (`axis < 0.25`).
- Con el menú `ESC` abierto en el Showroom, los gatillos y teclas de cambio de cámara no deben alterar el modo detrás del menú.

## 5. Fuera de Alcance (Out of Scope)
- Modificar la cámara de juego principal (`FollowCameraCore`) fuera del Showroom.
