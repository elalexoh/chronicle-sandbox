# Especificación: Sincronización de Collider de Salto y Recuperación de Aterrizaje

- **ID**: `93-jump-collider-and-landing-sync`
- **Estado**: Completado
- **Fecha**: 2026-11-18

## 1. Objetivo y Resumen
Corregir el desfase visual y físico al aterrizar tras un salto (en suelo plano y sobre bloques de cualquier altura), donde la recuperación (`STATE_LANDING` / `Durazno_Land` y `landing_squash`) se dispara de forma prematura mientras el modelo del personaje aún se encuentra visualmente en el aire.

Bajo el enfoque **Opción A**, se desacopla la recuperación visual del encogimiento temprano del collider (`jump_collider_tuck`): el collider dinámico mantiene su configuración en el aire sin restaurarse anticipadamente en medio del descenso y la transición visual hacia `STATE_LANDING` / `trigger_landing_squash` solo se ejecuta cuando el personaje alcanza el contacto real con el suelo.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Sin restauración prematura en el aire)**: Mientras el personaje se encuentra en el aire (`not is_on_floor()`), el `CollisionShape3D` dinámico (`dynamic_jump_collider`) mantiene su `jump_collider_tuck` sin extenderse anticipadamente antes del contacto real.
- **RN-02 (Sincronización de aterrizaje con contacto real)**: La transición a `STATE_LANDING` (y la activación de `trigger_landing_squash`) solo puede ocurrir cuando el personaje ha hecho contacto real con la superficie (`is_on_floor()` con `velocity.y <= 0.05`) y su distancia al suelo bajo los pies (`dist_to_ground`) está dentro de la tolerancia real de aterrizaje (sin dispararse a `0.36 m` en el aire).
- **RN-03 (Restauración limpia al aterrizar sin hundimiento ni rebote)**: Al pasar de aire a suelo (`current_on_floor == true`), si el collider estaba encogido (`_current_collider_tuck > 0.0`), se restaura a `0.0` de forma que la base de la cápsula y la posición vertical del personaje (`global_position.y`) queden exactamente sobre la superficie de apoyo (`ground_y`), evitando que el personaje se hunda o rebote en el frame de aterrizaje.
- **RN-04 (Agnóstico a la escena y compatible con bloques de cualquier altura)**: La lógica aplica por igual en suelo plano (`y = 0`) y sobre plataformas/bloques de `1u`, `2u`, `3u` o cualquier altura en todas las escenas (`Tutorial`, `Forest`, `Hub`, `Showroom`).
- **RN-05 (Parámetros Editor-First y retrocompatibilidad)**: Los parámetros existentes en `GodotPlayerController` (`dynamic_jump_collider`, `jump_collider_tuck`, `landing_duration_sec`, `landing_blend_time`) permanecen expuestos en el Inspector, y cualquier umbral de tolerancia nuevo necesario queda expuesto en el Inspector con valores por defecto seguros.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Descenso en el aire sin disparo prematuro de recuperación
- **Dado** que el jugador saltó y se encuentra descendiendo (`velocity.y < 0`) a una altura sobre el suelo donde antes se restauraba el collider (ej. `0.25 m` - `0.36 m` sobre `ground_y`)
- **Cuando** avanza el ciclo de física mientras el modelo visual aún está en el aire
- **Entonces** el collider mantiene `jump_collider_tuck` activo, `is_on_floor()` no fuerza la recuperación visual prematura y el personaje permanece en `STATE_JUMP_FALL`.

### Escenario 2: Aterrizaje exacto sobre suelo plano o bloque de altura arbitraria
- **Dado** que el jugador desciende hacia el suelo plano o hacia la cara superior de un bloque (`1u`, `2u`, `3u`)
- **Cuando** alcanza el contacto real con la superficie (`is_on_floor() == true`)
- **Entonces** el collider se restaura limpiamente a `tuck = 0.0` manteniendo los pies alineados con `ground_y` (sin hundirse ni quedar flotando) y se dispara `STATE_LANDING` junto con `trigger_landing_squash` en ese instante exacto.

### Escenario 3: Cancelación inmediata desde `STATE_LANDING` preservada
- **Dado** que el personaje acaba de entrar en `STATE_LANDING` al tocar el suelo
- **Cuando** el jugador se mueve, vuelve a saltar, ataca o canaliza magia
- **Entonces** `STATE_LANDING` se cancela de inmediato hacia el nuevo estado y el collider conserva su comportamiento esperado (`tuck = 0.0` en suelo, `tuck = jump_collider_tuck` si vuelve a saltar).

### Escenario 4: Desactivación de `dynamic_jump_collider`
- **Dado** que `dynamic_jump_collider = false` en el Inspector
- **Cuando** el jugador salta y aterriza
- **Entonces** `_current_collider_tuck` permanece siempre en `0.0` y el aterrizaje se comporta de manera estándar al tocar el suelo.

## 4. Casos Borde y Manejo de Errores
- **Aterrizaje en el borde de un bloque (ledge)**: Si la cápsula encogida toca el borde superior de un bloque, al restaurarse a `tuck = 0.0` no debe empujar al jugador hacia abajo dentro del bloque; si `global_position.y` quedó por debajo de `ground_y` por el desplazamiento previo del `tuck`, se compensa verticalmente o se ajusta mediante `move_and_slide` / snap limpio.
- **Sin suelo detectado bajo el jugador (vacío / fuera de mapa)**: Si `detect_ground_y` no detecta superficie (`ground_y <= -9000.0`), no debe disparar aterrizaje ni restaurar el collider en caída libre.
- **Modo `simulate_walk_in_place` o pruebas headless (`_force_floor_for_testing`)**: Mantener compatibilidad completa sin depender de colisiones físicas cuando el controlador corre fuera del árbol o con suelo simulado.

## 5. Fuera de Alcance (Out of Scope)
- Modificación de las curvas de animación internas (`keyframe` poses) de los archivos `.fbx` originales (`Durazno_Walking.fbx`, `Jumping.fbx`).
- Cambios en las velocidades de desplazamiento o altura métrica del salto (`target_jump_height`, `jump_time_to_apex`).
