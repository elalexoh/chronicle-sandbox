# Especificación: Bloqueo de Paredes al Jalar Cajas y Límite Vertical de Receptor Elemental

- **ID**: `187-fix-pull-box-wall-clip-and-receptor-height`
- **Estado**: Aprobado
- **Fecha**: 2026-12-07

## 1. Objetivo y Resumen
Corregir dos bugs de interacción y puzzle en mazmorras:
1. **Atravieso de paredes / softlock al jalar cajas (`Push & Pull`):** Cuando Durazno jala una caja empujable hacia atrás y hay una pared o colisionador físico detrás de él, el sistema debe detectar el obstáculo trasero, detener tanto la caja como a Durazno manteniendo el agarre y disparar el feedback visual de choque (*bump*).
2. **Activación indebida desde el suelo en receptores elevados (`Cristal_Crio`):** El receptor elemental (`ElementalReceptorCore`) actualmente permite activar hechizos hasta a `2.8 m` de diferencia vertical, permitiendo alcanzar desde el suelo el cristal elevado de `stage_04` (`y = 2.6`). Se debe restringir la tolerancia vertical por defecto (`1.25 m`) y exponerla en el editor (`@export`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Colisión Trasera Real al Jalar):** `PushableBoxCore.move_along_axis` (con `check_player_back = true`) debe consultar `player_world_blocker_fn` además de `arena_config` y `other_boxes` antes de aceptar el desplazamiento del jugador hacia atrás.
- **RN-02 (Mantener Agarre y Bump Visual):** Si el jugador está bloqueado por una pared trasera al jalar, la caja y el jugador permanecen detenidos, `is_grabbing` y `STATE_PULLING` / agarre se mantienen activos mientras se sostenga el botón, y `blocked = true` dispara `trigger_bump_feedback`.
- **RN-03 (Tolerancia Vertical de Receptor Elemental):** `ElementalReceptorCore` usa `max_vertical_dist: float = 1.25` (configurable vía `@export` en `GodotElementalReceptor`). Un hechizo lanzado desde el suelo (`y ≈ 0.0–0.5`) no puede activar un receptor elevado a `y = 2.6`, mientras que desde una repisa de `2.0 u` sí lo activa.

## 3. Escenarios y Criterios de Aceptación
### Escenario 1: Jalar caja con pared detrás
- **Dado** Durazno agarrando una caja en `STATE_PULLING` con una pared física (`world_blocker`) inmediatamente detrás de él.
- **Cuando** intenta retroceder jalando la caja.
- **Entonces** la caja no se mueve (`displacement == Vector3.ZERO`), `blocked == true`, Durazno no atraviesa la pared y mantiene el agarre activo.

### Escenario 2: Receptor elemental elevado (`Cristal_Crio`)
- **Dado** un `ElementalReceptorCore` elevado en `y = 2.6` con `max_vertical_dist = 1.25`.
- **Cuando** se lanza `CRIO` desde el suelo (`y = 0.15`), **entonces** `try_activate_by_spell` retorna `false`.
- **Cuando** se lanza `CRIO` desde la repisa (`y = 2.0`), **entonces** `try_activate_by_spell` retorna `true`.

## 4. Casos Borde y Manejo de Errores
- Si `player_world_blocker_fn` no es válido (`Callable()` vacío en tests unitarios sin mundo 3D), el comportamiento hace fallback seguro a `arena_config` y `other_boxes`.
- Si el jugador ya roza una pared al iniciar el agarre, la comprobación usa la posición candidata del siguiente paso (`next_player_pos`) con el radio del jugador (`player_radius`), evitando quedar atrapado si se mueve en sentido contrario (empujar).

## 5. Fuera de Alcance (Out of Scope)
- Modificar el sistema de `LiftAndCarryCore` (levantar/lanzar objetos).
- Cambiar el layout o alturas de `stage_04.tscn`.
