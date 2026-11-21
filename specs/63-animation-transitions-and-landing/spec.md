# Especificación: Transiciones Suaves de Animación, Amortiguación de Aterrizaje y Ataque Aéreo Fluido

- **ID**: `63-animation-transitions-and-landing`
- **Estado**: Completado
- **Fecha**: 2026-11-15

## 1. Objetivo y Resumen
Eliminar la brusquedad y cortes secos de animación al cambiar de estado visual (reposo, caminata, carrera, salto, aterrizaje y ataque aéreo) tanto en Durazno como en los rigs humanoides de la arquitectura. Se implementa un sistema universal de mezcla (*cross-fade / animation blending*) de 0.10s a 0.12s calibrado a 60 Hz, micro-amortiguación física de aterrizaje en el eje vertical (*landing squash & recovery*) y transición continua durante el corte aéreo (*Jump Attack*), todo configurable directamente desde el Inspector de Godot.

## 2. Reglas de Negocio / Mecánicas

- **RN-01 (Cross-Fade / Blending Ágil 60 Hz)**:
  - Toda transición entre estados base (`STATE_IDLE` <-> `STATE_WALK` <-> `STATE_RUN` <-> `STATE_JUMP_FALL`) debe interpolarse mediante un tiempo de mezcla suave configurable (`default = 0.10s`).
  - No debe producirse corte instantáneo a pose neutra (0 frames) al cambiar de clip en `AnimationPlayer`.
- **RN-02 (Amortiguación Procedural de Aterrizaje - Landing Squash)**:
  - En el frame exacto de contacto con el suelo al aterrizar desde un salto (`is_on_floor() == true` con velocidad de caída previa negativa), se aplica una micro-compresión vertical en `_model_instance.position.y` de hasta `-0.05m`.
  - Dicha compresión se disipa suavemente mediante amortiguación exponencial (recuperación a `0.0m` en ~0.08s - 0.10s), simulando el peso e impacto físico sin retrasar el control del jugador.
- **RN-03 (Ataque Aéreo Fluido en Durazno - Jump Attack Transition)**:
  - Al ejecutar `STATE_JUMP_ATTACK` en el aire, se prohíbe el corte abrupto de `_anim_player.stop()`.
  - La transición hacia la pose del ataque aéreo debe realizar un cross-fade fluido y, al completar la ventana de ataque mientras continúa en el aire, reanudar mediante blend suave la pose de caída (`STATE_JUMP_FALL`) antes de tocar el suelo.
- **RN-04 (Editor-First & Parámetros en Inspector)**:
  - Los tiempos de mezcla y parámetros de impacto deben exponerse como `@export_range` en `GodotPlayerController`, `AnimationShowroomLevel` y `ForestLevel`:
    - `animation_blend_time`: Rango `0.05` a `0.30s` (por defecto `0.10s`).
    - `landing_squash_depth`: Rango `0.0` a `0.12m` (por defecto `0.04m`).
    - `landing_recovery_speed`: Rango `10.0` a `40.0` (por defecto `24.0`).
- **RN-05 (Scene-Agnostic & Invariabilidad)**:
  - El comportamiento de mezcla visual y respuesta al suelo debe ser 100% idéntico en Showroom, Bosque, Test Arena y niveles de mazmorra.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Transición Suave de Salto y Aterrizaje
- **Dado** que el jugador está corriendo y presiona el botón de salto `[B]`.
- **Cuando** pasa de `STATE_RUN` a `STATE_JUMP_FALL`.
- **Entonces** `AnimationPlayer` interpola suavemente en 0.10s hacia `Durazno_Jump` sin salto de pose.
- **Y cuando** el jugador hace contacto con el suelo tras caer.
- **Entonces** se activa una micro-compresión vertical en `_model_instance.position.y` de `-0.04m` que se recupera en ~0.08s mientras la animación hace cross-fade fluido hacia `STATE_IDLE` o `STATE_RUN`.

### Escenario 2: Corte Aéreo sin Interrupción Seca
- **Dado** que el jugador está en el aire en `STATE_JUMP_FALL`.
- **Cuando** presiona `[A]` para ejecutar un ataque aéreo (`STATE_JUMP_ATTACK`).
- **Entonces** la pose no se congela a cero bruscamente ni se interrumpe en seco.
- **Y cuando** el ataque aéreo concluye y el personaje sigue en el aire.
- **Entonces** la animación regresa suavemente a la pose de caída hasta hacer contacto con el suelo.

## 4. Casos Borde y Manejo de Errores
- Caídas desde alturas mínimas (< 0.1m, e.g. bajar una banqueta pequeña): no deben disparar un squash excesivo; la intensidad del squash debe ser proporcional a la velocidad de impacto vertical `clampf(abs(prev_fall_velocity) / 4.8, 0.2, 1.0)`.
- Si el modelo carece de `AnimationPlayer` (ej. rig procedural de cubito o fallback mesh), no debe haber errores ni llamadas a métodos nulos, manteniendo el comportamiento fluido existente.

## 5. Fuera de Alcance (Out of Scope)
- Re-importación o re-bake de archivos FBX de Mixamo fuera de los clips ya provistos en el proyecto.
- Modificación de las cajas de colisión física `CollisionShape3D` del jugador (la compresión es estrictamente visual y estética en el nodo de malla).
