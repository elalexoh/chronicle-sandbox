# Especificación: Transición de Aterrizaje Cancelable (`STATE_LANDING`) entre Salto e Idle

- **ID**: `92-jump-landing-animation-transition`
- **Estado**: Completado
- **Fecha**: 2026-11-18

## 1. Objetivo y Resumen
Eliminar el corte visual brusco al finalizar la caída de un salto normal (`JUMP_FALL` -> `IDLE`) introduciendo un estado transitorio universal de aterrizaje (`STATE_LANDING`) en `CharacterVisualCore`, respaldado por el tramo real de absorción de caída de `Jumping.fbx` (`Durazno_Land` / `Annia_Land` / `Land`) en rigs Mixamo y por un `landing_blend_time` configurable en todos los personajes jugables. El estado de aterrizaje debe ser 100% cancelable de forma inmediata si el jugador se mueve, vuelve a saltar, canaliza magia o ataca, manteniendo la agilidad Action-RPG estilo *FFCC: Ring of Fates*.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Activación Exclusiva tras Salto Normal)**: Al pasar de `STATE_JUMP_FALL` a suelo (`is_on_floor = true`) en reposo (`horizontal_speed <= walk_speed_threshold`, sin postura mágica ni estado de combate), `CharacterVisualCore` entra en `STATE_LANDING` durante `landing_duration_sec` (por defecto `0.18s`).
- **RN-02 (Aislamiento respecto a Jump Attack)**: Aterrizar desde `STATE_JUMP_ATTACK` conserva su flujo de recuperación actual y NO dispara `STATE_LANDING`.
- **RN-03 (Cancelación Inmediata por Input del Jugador)**: Si durante `STATE_LANDING` el jugador inicia movimiento (`horizontal_speed > walk_speed_threshold`), salta (`is_on_floor = false`), activa la postura mágica (`is_holding_stance = true`) o ejecuta un ataque (`combat_state != IDLE`), `STATE_LANDING` se cancela en el mismo frame pasando al estado destino sin retrasar la respuesta.
- **RN-04 (Transición Fluida hacia Idle)**: Al completarse `landing_duration_sec`, `CharacterVisualCore` transiciona a `STATE_IDLE` utilizando `landing_blend_time` (por defecto `0.14s`) y evaluación continua a 60 Hz durante la fase de aterrizaje para evitar saltos bruscos de poses.
- **RN-05 (Paridad Universal y Editor-First)**: Todos los personajes jugables (`Durazno`, `Annia`, `Cubito`, `KayKit`, `Orc`) soportan `STATE_LANDING` (con clip `Durazno_Land` / `Annia_Land` / `Land` en Mixamo y blend suave + `landing_squash` en el resto). El clip queda listado y reproducible en el `AnimationPlayer` de `PlayerCharacter` en el Editor de Godot, y los parámetros `landing_duration_sec` y `landing_blend_time` quedan expuestos como `@export` en `GodotPlayerController`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Transición `JUMP_FALL -> LANDING -> IDLE` en reposo
- **Dado** un personaje en el aire en estado `STATE_JUMP_FALL`
- **Cuando** toca el suelo (`is_on_floor = true`) con `horizontal_speed = 0.0` y sin input de combate o magia
- **Entonces** el estado visual pasa a `STATE_LANDING`, permanece en él hasta cumplir `landing_duration_sec` y luego transiciona automáticamente a `STATE_IDLE`.

### Escenario 2: Cancelación inmediata al aterrizar en movimiento o ataque
- **Dado** un personaje en estado `STATE_LANDING`
- **Cuando** se aplica movimiento (`horizontal_speed > walk_speed_threshold`), salto (`is_on_floor = false`) o ataque (`combat_state = STATE_ATTACK_1`) antes de terminar `landing_duration_sec`
- **Entonces** `STATE_LANDING` se cancela en ese mismo tick y pasa de inmediato a `STATE_WALK`/`STATE_RUN`, `STATE_JUMP_FALL` o `STATE_ATTACK_1`.

### Escenario 3: Aislamiento de `STATE_JUMP_ATTACK`
- **Dado** un personaje cayendo en `STATE_JUMP_ATTACK`
- **Cuando** toca el suelo y finaliza el ataque aéreo hacia reposo
- **Entonces** NO entra en `STATE_LANDING`, manteniendo la transición directa de recuperación del ataque aéreo.

### Escenario 4: Clip `Durazno_Land` / `Land` inyectado y accesible en el Editor
- **Dado** `GodotCharacterVisualAdapter` inicializado con el modelo de Durazno
- **Cuando** se consultan los clips de `AnimationPlayer` y del `AnimationPlayer` superior de `PlayerCharacter`
- **Entonces** existe el clip `Durazno_Land` (y alias `Land`) con pistas esqueléticas válidas (sin contaminar `Durazno_Walking` ni tener `hips` desplazados), y `STATE_LANDING` resuelve a dicho clip.

## 4. Casos Borde y Manejo de Errores
- Si el archivo `Jumping.fbx` tuviera una duración menor o igual a `landing_clip_start_t` (`1.04s`), `_trim_animation` no debe fallar ni inyectar un clip vacío; en su lugar `STATE_LANDING` hace fallback limpio a `Durazno_Idle` con `landing_blend_time`.
- Si `landing_duration_sec <= 0.0`, `CharacterVisualCore` omite `STATE_LANDING` y pasa directo a `STATE_IDLE`.

## 5. Fuera de Alcance (Out of Scope)
- Migración de `AnimationPlayer` hacia `AnimationTree` completo.
- Creación de animaciones nuevas en Blender para Cubito/Orco (se apoya en `landing_blend_time` + `landing_squash`).
