# Especificación: Sistema Integral de Animaciones de Durazno (Idle, Walk, Run, Jump y Combate)

- **ID**: `62-durazno-complete-animation-system`
- **Estado**: Aprobado
- **Fecha**: 2026-11-15

---

## 1. Objetivo y Resumen

Resolver de forma definitiva las fallas en el ciclo de animaciones del personaje **Durazno**:
1. **Salto**: Integrar la animación de salto Mixamo (`Jumping.fbx`) como `Durazno_Jump` para que el personaje adopte la postura aérea real en `STATE_JUMP_FALL` y no caiga en reposo (`Idle`).
2. **Caminata vs Carrera**: Diferenciar `STATE_WALK` (velocidad moderada < 3.5 m/s, cadencia 0.70x) y `STATE_RUN` (velocidad plena >= 3.5 m/s, cadencia 1.15x) en `CharacterVisualCore`.
3. **Reproducción Fluida del AnimationPlayer**: Eliminar el congelamiento por `speed_scale = 0.0`, permitiendo que el reproductor de Godot anime los huesos esqueléticos de forma natural y reactiva a la velocidad de movimiento, manteniendo el rebote armónico de pisadas (bobbing) retro.
4. **Desacoplamiento de Controles en Showroom**: Permitir movimiento libre y salto natural en la plataforma sin que `KEY_SPACE` congele el juego en pausa ni que el avatar empiece anclado sin poder desplazarse.

---

## 2. Reglas de Negocio y Requerimientos

- **RN-01 (Integración de Salto para Durazno)**:
  - Cargar `res://assets/models/characters/deeply/Jumping.fbx` en `CharacterVisualAdapter` e inyectar el clip en el `AnimationPlayer` como `"Durazno_Jump"` y `"Jump"` con `LOOP_NONE`.
  - En `_resolve_clip_name(STATE_JUMP_FALL)`, priorizar `"Durazno_Jump"` y `"Jump"` antes de cualquier fallback.
  - Asegurar que durante el salto (`is_on_floor == false`) el personaje ejecute la animación de salto y NUNCA `Durazno_Idle`.

- **RN-02 (Diferenciación de Caminar y Correr en Core)**:
  - En `CharacterVisualConfig`:
    - `walk_speed_threshold = 0.1`
    - `run_speed_threshold = 3.5`
  - En `CharacterVisualCore._resolve_target_state`:
    - Si `horizontal_speed > run_speed_threshold` -> `STATE_RUN`.
    - Si `horizontal_speed > walk_speed_threshold` -> `STATE_WALK`.
    - En caso contrario -> `STATE_IDLE`.

- **RN-03 (Cadencia y Velocidad en AnimationPlayer)**:
  - `STATE_WALK`: `speed_scale = 0.75` (paso moderado).
  - `STATE_RUN`: `speed_scale = 1.15` (carrera dinámica).
  - `STATE_IDLE`: `speed_scale = 1.0` (respiración natural en reposo).
  - `STATE_JUMP_FALL`: `speed_scale = 1.0` (salto).

- **RN-04 (Corrección de Teclas en Showroom)**:
  - `KEY_SPACE` reservado para Salto (`is_button_b_just_pressed`).
  - Pausa reasignada a `KEY_P` (evitando colisión con salto).
  - `lock_horizontal_movement` desactivado por defecto en Showroom para permitir libre exploración y prueba de físicas en la plataforma.

---

## 3. Criterios de Aceptación (BDD)

### Escenario 1: Salto en el Aire
- **Dado** el personaje Durazno en el Showroom o cualquier nivel.
- **Cuando** el jugador presiona `[B]` o `SPACE`.
- **Entonces** el personaje se eleva en el aire y ejecuta la animación `"Durazno_Jump"` / `"Jump"`.
- **Y** no se reproduce la animación de `Idle`.

### Escenario 2: Caminata Moderada
- **Dado** el personaje con velocidad horizontal entre 0.1 y 3.5 m/s.
- **Cuando** se actualiza la visual.
- **Entonces** el estado es `STATE_WALK` y la animación reproduce `"Durazno_Walking"` con escala 0.75x.

### Escenario 3: Carrera a Plena Velocidad
- **Dado** el personaje desplazándose a velocidad >= 3.5 m/s.
- **Cuando** se actualiza la visual.
- **Entonces** el estado es `STATE_RUN` y la animación reproduce `"Durazno_Walking"` con escala 1.15x.

### Escenario 4: Aislamiento Total en Combate y Magia
- **Dado** el personaje atacando o canalizando magia.
- **Entonces** ninguna animación de marcha o carrera se filtra.
